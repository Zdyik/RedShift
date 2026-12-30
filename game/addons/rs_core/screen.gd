@tool
extends CompositorEffect
## One resource per camera. Forward+ / mono / RGBA16F.
const GPU = preload("res://addons/rs_core/gpu.gd")
var _rd: RenderingDevice
var _resolve: Array[RID] = []
var _finish: Array[RID] = []
var _fixed: Array[RID] = []
var _images: Array[RID] = []
var _size := Vector2i.ZERO
var _internal := Vector2i.ZERO
var _phase := 0
# Optional rigid reference frame, fixed before the compositor is activated.
var reference := Transform3D.IDENTITY
# Optional discriminator for kernels that share their history across locations.
var context_id := 0
var _prev := Transform3D.IDENTITY
var _last_frame := -1
var _source := RID()
var _failed := false
var _reset := true
var _is_reflection := false
var _kernel := ""
var _published: Texture2DRD
var _published_rid := RID()


func _init() -> void:
	access_resolved_color = true
	access_resolved_depth = true
	needs_motion_vectors = true
	needs_normal_roughness = true
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT


func reset_history() -> void:
	RenderingServer.call_on_render_thread(_request_reset)


func _request_reset() -> void:
	_reset = true


func _target(size: Vector2i) -> Vector2i:
	return size


func _parameters() -> Vector4:
	return Vector4.ZERO


func _extra() -> RID:
	return RID()


func _boot() -> void:
	_rd = RenderingServer.get_rendering_device()
	if not _rd:
		_failed = true
		return
	_resolve = GPU.kernel(_rd, HEADER + _kernel, "RS resolve")
	_finish = GPU.kernel(_rd, FINISH, "RS compose")
	_fixed.append(_rd.sampler_create(RDSamplerState.new()))
	var linear := RDSamplerState.new()
	linear.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	linear.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_fixed.append(_rd.sampler_create(linear))
	_fixed.append(_rd.uniform_buffer_create(256))
	_failed = _resolve.is_empty() or _finish.is_empty() or _fixed.has(RID())


func _mat(a: PackedFloat32Array, m: Projection) -> void:
	for v in [m.x, m.y, m.z, m.w]:
		a.append_array(PackedFloat32Array([v.x, v.y, v.z, v.w]))


func _render_callback(mode: int, data: RenderData) -> void:
	if mode != effect_callback_type or _failed:
		return
	var b := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not b or b.get_view_count() != 1 or not b.has_texture(&"forward_clustered", &"normal_roughness"):
		return
	var sz := b.get_internal_size()
	if sz.x < 1 or sz.y < 1:
		return
	if not _rd:
		_boot()
	if _failed:
		return
	var dst := _target(sz)
	var color := b.get_color_layer(0)
	var normal := b.get_texture_slice(&"forward_clustered", &"normal_roughness", 0, 0, 1, 1)
	var depth := b.get_depth_layer(0)
	var motion := b.get_velocity_layer(0)
	if not (motion.is_valid() and normal.is_valid() and color.is_valid() and depth.is_valid()):
		return
	if _size != dst or _internal != sz:
		_detach()
		GPU.release(_rd, _images)
		_size = dst
		_internal = sz
		for i in 4:
			_images.append(GPU.surface(_rd, dst, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT))
		if _images.has(RID()):
			_failed = true
			return
		_reset = true
	var scene := data.get_render_scene_data()
	var cam := reference * scene.get_cam_transform()
	var proj := scene.get_cam_projection()
	var frame := Engine.get_frames_drawn()
	var cut := (
		_reset
		or _source != color
		or frame > _last_frame + 1
		or cam.origin.distance_to(_prev.origin) > 4.0
		or cam.basis.z.dot(_prev.basis.z) < 0.75
	)
	var buf := PackedFloat32Array()
	_mat(buf, proj)
	_mat(buf, proj.inverse())
	_mat(buf, Projection(cam))
	_mat(buf, Projection(_prev.affine_inverse()))
	_rd.buffer_update(_fixed[2], 0, 256, buf.to_byte_array())
	var sky := _extra()
	var read := 1 - _phase
	var u: Array[RDUniform] = [
		GPU.sample_at(0, color, _fixed[1]),
		GPU.sample_at(1, depth, _fixed[0]),
		GPU.sample_at(2, normal, _fixed[0]),
		GPU.sample_at(3, motion, _fixed[0]),
		GPU.sample_at(4, _images[read], _fixed[1]),
		GPU.sample_at(5, _images[2 + read], _fixed[0]),
		GPU.image(6, _images[_phase]),
		GPU.image(7, _images[2 + _phase]),
		GPU.bind(8, RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, _fixed[2]),
		GPU.sample_at(9, sky if sky.is_valid() else color, _fixed[1])
	]
	var p := _parameters()
	var push := PackedFloat32Array([p.x, p.y, p.z, p.w, float(not cut), float(sky.is_valid()), frame % 64, float(context_id)])
	if not GPU.launch(_rd, _resolve, u, Vector3i(ceili(dst.x / 8.0), ceili(dst.y / 8.0), 1), push):
		return
	var output: Array[RDUniform] = [GPU.image(0, color), GPU.sample_at(1, _images[_phase], _fixed[1])]
	GPU.launch(
		_rd,
		_finish,
		output,
		Vector3i(ceili(sz.x / 8.0), ceili(sz.y / 8.0), 1),
		PackedFloat32Array([float(_is_reflection), 0, 0, 0])
	)
	if _published != null:
		# Keep a stable texture binding on the CanvasItem across ping-pong swaps.
		if not _published_rid.is_valid():
			_published_rid = GPU.surface(_rd, dst, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
			_published.texture_rd_rid = _published_rid
		if _published_rid.is_valid():
			_rd.texture_copy(
				_images[_phase],
				_published_rid,
				Vector3.ZERO,
				Vector3.ZERO,
				Vector3(dst.x, dst.y, 1),
				0,
				0,
				0,
				0
			)
	_source = color
	_last_frame = frame
	_prev = cam
	_reset = false
	_phase = read


func _detach() -> void:
	if _published != null and _published_rid.is_valid():
		_published.texture_rd_rid = RID()
		RenderingServer.call_on_render_thread(_rd.free_rid.bind(_published_rid))
		_published_rid = RID()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		# Godot 4.8 can no longer dispatch _detach during PREDELETE.
		var owned := _fixed + _images + _resolve + _finish
		if _published_rid.is_valid():
			if _published != null:
				_published.texture_rd_rid = RID()
			owned.append(_published_rid)
			_published_rid = RID()
		RenderingServer.call_on_render_thread(GPU.release.bind(_rd, owned))


const FINISH = """#version 450
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0,rgba16f) uniform image2D scene;
layout(set=0,binding=1) uniform sampler2D filtered;
layout(push_constant,std430) uniform Flags { vec4 options; };
void main(){
	ivec2 p=ivec2(gl_GlobalInvocationID.xy), sz=imageSize(scene);
	if(any(greaterThanEqual(p,sz))) return;
	vec4 c=imageLoad(scene,p);
	vec3 f=textureLod(filtered,(vec2(p)+0.5)/vec2(sz),0.0).rgb;
	imageStore(scene,p,vec4(f+c.rgb*options.x,c.a));
}
"""

const HEADER = """#version 450
layout(local_size_x=8,local_size_y=8) in;
layout(set=0,binding=0) uniform sampler2D scene;
layout(set=0,binding=1) uniform sampler2D depthTex;
layout(set=0,binding=2) uniform sampler2D nr;
layout(set=0,binding=3) uniform sampler2D velocity;
layout(set=0,binding=4) uniform sampler2D history;
layout(set=0,binding=5) uniform sampler2D metadata;
layout(set=0,binding=6,rgba16f) uniform writeonly image2D result;
layout(set=0,binding=7,rgba16f) uniform writeonly image2D metaOut;
layout(std140,set=0,binding=8) uniform Matrices { mat4 P; mat4 invP; mat4 world; mat4 lastView; };
layout(set=0,binding=9) uniform sampler2D environmentMap;
layout(push_constant,std430) uniform Control { vec4 cfg; vec4 flags; };
bool inside(vec2 u){return all(greaterThanEqual(u,vec2(0)))&&all(lessThan(u,vec2(1)));}
vec3 positionAt(vec2 uv,float d){
	vec4 p=invP*vec4(uv*2.-1.,d,1.);
	return p.xyz/max(p.w,1e-7);
}
vec3 unitNormal(vec4 r){vec3 v=r.xyz*2.-1.;return v*inversesqrt(max(dot(v,v),1e-8));}
vec2 oct(vec3 n){
	n/=max(dot(abs(n),vec3(1)),1e-6);
	return n.z>=0.?n.xy:(1.-abs(n.yx))*mix(vec2(-1),vec2(1),greaterThanEqual(n.xy,vec2(0)));
}
float validHistory(vec2 h,vec2 motion,vec3 pos,vec2 on){
	if(flags.x<.5||!inside(h)) return 0.;
	ivec2 k=ivec2(h*vec2(textureSize(history,0)));
	vec4 m=texelFetch(metadata,k,0);
	float expected=-(lastView*world*vec4(pos,1)).z;
	float dz=abs(expected-texelFetch(history,k,0).a);
	float mismatch=length((motion-m.zw)*vec2(textureSize(scene,0)));
	return (1.-smoothstep(.01,.045,dz/max(.3,expected)))*
		(1.-smoothstep(.07,.28,length(m.xy-on)))*(1.-smoothstep(.8,6.,mismatch));
}
void savePixel(ivec2 p,vec3 rgb,float z,vec2 n,vec2 v){
	imageStore(result,p,vec4(clamp(rgb,vec3(0),vec3(65000)),clamp(z,0.,65000.)));
	imageStore(metaOut,p,vec4(n,v));
}
"""
