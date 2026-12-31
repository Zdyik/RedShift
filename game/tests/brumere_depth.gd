extends CompositorEffect
## Optional test-only readback. Colour and depth belong to the same draw.
## No substitute lighting or material pass. L8 stores quarter metres of camera Z.
const SOURCE := """#version 450
layout(local_size_x=8, local_size_y=8) in;
layout(set=0, binding=0) uniform sampler2D depth_tex;
layout(set=0, binding=1, std430) writeonly buffer Output { uint pixels[]; };
layout(push_constant, std430) uniform Params { ivec2 size; float near_z; float far_z; };
float read_z(ivec2 xy) {
	vec4 sample_data=texelFetch(depth_tex,min(size-1,xy),0);
	// Optional Forward+ material check. Decode the packed roughness
	// without treating the hemisphere flag as a polished surface.
	if (near_z<0.) return min(sample_data.a,1.-sample_data.a)*(255./127.);
	float raw=sample_data.r;
	return near_z*far_z/(near_z+raw*(far_z-near_z));
}
void main() {
	ivec2 xy = ivec2(gl_GlobalInvocationID.xy) * ivec2(4,1);
	if (any(greaterThanEqual(xy,size))) return;
	vec4 metres=vec4(read_z(xy),read_z(xy+ivec2(1,0)),read_z(xy+ivec2(2,0)),read_z(xy+ivec2(3,0)));
	pixels[xy.y*((size.x+3)/4)+xy.x/4]=packUnorm4x8(near_z<0. ? metres : metres*(4./255.));
}"""
var clip := Vector2.ZERO
var result: Image
var failed := false
var _shader: RID
var _pipeline: RID
var _sampler: RID

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_depth = true

func _notification(what: int) -> void:
	if what==NOTIFICATION_PREDELETE and _shader.is_valid():
		var rd := RenderingServer.get_rendering_device()
		if rd:
			if _pipeline.is_valid(): rd.free_rid(_pipeline)
			rd.free_rid(_shader)
			if _sampler.is_valid(): rd.free_rid(_sampler)

func _render_callback(stage: int, data: RenderData) -> void:
	if stage!=effect_callback_type or clip.x<=0. or failed: return
	var frame := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not frame or frame.get_view_count()!=1: return
	var size := frame.get_internal_size()
	var rd := RenderingServer.get_rendering_device()
	if not _shader.is_valid():
		var src := RDShaderSource.new()
		src.source_compute = SOURCE
		var code := rd.shader_compile_spirv_from_source(src)
		if code.compile_error_compute:
			push_error(code.compile_error_compute)
			failed = true
			return
		_shader = rd.shader_create_from_spirv(code)
		_pipeline = rd.compute_pipeline_create(_shader)
		_sampler = rd.sampler_create(RDSamplerState.new())
	var stride := (size.x+3)&~3
	var output := rd.storage_buffer_create(stride*size.y)
	var tex := RDUniform.new()
	tex.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	tex.binding = 0
	tex.add_id(_sampler)
	tex.add_id(frame.get_texture("forward_clustered","normal_roughness") if needs_normal_roughness else frame.get_depth_layer(0))
	var buf := RDUniform.new()
	buf.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	buf.binding = 1
	buf.add_id(output)
	var uniforms := rd.uniform_set_create([tex,buf],_shader,0)
	var pc := PackedInt32Array([size.x,size.y]).to_byte_array()
	pc.append_array(PackedFloat32Array([-clip.x if needs_normal_roughness else clip.x,clip.y]).to_byte_array())
	clip = Vector2.ZERO
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl,_pipeline)
	rd.compute_list_bind_uniform_set(cl,uniforms,0)
	rd.compute_list_set_push_constant(cl,pc,pc.size())
	rd.compute_list_dispatch(cl,ceili(size.x/32.),ceili(size.y/8.),1)
	rd.compute_list_end()
	var bytes := rd.buffer_get_data(output)
	rd.free_rid(uniforms)
	rd.free_rid(output)
	result = Image.create_from_data(stride,size.y,false,Image.FORMAT_L8,bytes)
	if stride!=size.x: result.crop(size.x,size.y)
