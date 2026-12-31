extends CompositorEffect
## Godot 4.8 Forward+ native-resolution FSR2. Alpha is the reactive-mask
## channel for opaque viewports. Surface history never changes that channel.
const GPU = preload("res://addons/rs_core/gpu.gd")
const CONTEXT := &"redshift_sun"
const FIELD := [&"luma_depth_a",&"luma_depth_b"]
const HISTORY := [&"distant_light_a",&"distant_light_b"]
# RenderSceneDataRD returns a Y-flipped, reversed [0,1] clip volume.
# micro_response.glsl reprojects in upright NDC with depth 1 - 2*d.
const TO_HISTORY := Projection(Vector4(1.,0.,0.,0.),Vector4(0.,-1.,0.,0.),
	Vector4(0.,0.,-2.,0.),Vector4(0.,0.,1.,1.))
var _rd: RenderingDevice
var _measure: Array[RID] = []
var _respond: Array[RID] = []
var _stable: Array[RID] = []
var _samplers: Array[RID] = []
var _previous := Transform3D.IDENTITY
var _projection := Projection.IDENTITY
var _last := -1
var _source := RID()
var _write := 0
var history_weight:=.79

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	needs_motion_vectors = true
	access_resolved_color = true
	access_resolved_depth = true

func _kernel(path: String) -> Array[RID]:
	var code: RDShaderFile = load(path)
	if not code: return []
	var binary:=code.get_spirv()
	if not binary.compile_error_compute.is_empty():
		push_error(path+" "+binary.compile_error_compute)
		return []
	var shader := _rd.shader_create_from_spirv(binary)
	if not shader.is_valid(): return []
	return [shader,_rd.compute_pipeline_create(shader)]

func _boot() -> void:
	_rd = RenderingServer.get_rendering_device()
	_measure = _kernel("res://shaders/compute/micro_luma.glsl")
	_respond = _kernel("res://shaders/compute/micro_response.glsl")
	_stable = GPU.kernel(_rd,preload("res://scripts/horizon_history.gd").CODE,"Distant light history")
	var s := RDSamplerState.new()
	s.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	s.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	_samplers.append(_rd.sampler_create(s))
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_samplers.append(_rd.sampler_create(s))

func _render_callback(mode: int, data: RenderData) -> void:
	if mode != effect_callback_type: return
	var b := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not b or b.get_view_count() != 1: return
	var size := b.get_internal_size()
	if size.x < 1 or size.y < 1: return
	if not _rd: _boot()
	if _measure.is_empty() or _respond.is_empty() or _measure.has(RID()) or _respond.has(RID()): return
	var color := b.get_color_layer(0)
	var motion := b.get_velocity_layer(0)
	if not motion.is_valid(): return
	var fresh := not b.has_texture(CONTEXT, FIELD[0])
	if fresh:
		for name in FIELD:
			b.create_texture(CONTEXT,name,RenderingDevice.DATA_FORMAT_R16G16_SFLOAT,
				RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT,
				RenderingDevice.TEXTURE_SAMPLES_1,size,1,1,true,false)
		for name in HISTORY:
			b.create_texture(CONTEXT,name,RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,
				RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT,
				RenderingDevice.TEXTURE_SAMPLES_1,size,1,1,true,false)
	var field := b.get_texture(CONTEXT,FIELD[_write])
	var old := b.get_texture(CONTEXT,FIELD[1-_write])
	var groups := Vector3i((size.x+7)/8,(size.y+7)/8,1)
	var extract: Array[RDUniform] = [
		GPU.sample_at(0,color,_samplers[0]), GPU.sample_at(1,b.get_depth_layer(0),_samplers[0]),
		GPU.image(2,field)]
	if not GPU.launch(_rd,_measure,extract,groups): return
	var frame := Engine.get_frames_drawn()
	var scene := data.get_render_scene_data()
	var cam := scene.get_cam_transform()
	var raw := scene.get_cam_projection()
	var proj := TO_HISTORY*raw
	# Cut the history on a teleport, origin shift, missed frame or camera cut.
	var reuse:=not fresh and _source == color and frame == _last+1 and cam.origin.distance_squared_to(_previous.origin)<4. and cam.basis.z.dot(_previous.basis.z)>.94 and absf(proj.y.y-_projection.y.y)<.04*absf(proj.y.y)
	# Subtract world positions before applying the previous basis. Composing
	# two world matrices first loses precision on the far side of the ring.
	var back:=Projection.IDENTITY
	var jitter:=Vector2.ZERO
	if reuse:
		var inv:=_previous.basis.inverse()
		var relative:=Transform3D(inv*cam.basis,inv*(cam.origin-_previous.origin))
		back=_projection*Projection(relative)*proj.inverse()
		# Forward+ supplies raster projections including jitter, but writes
		# unjittered velocities. Convert them to previous raster UV here.
		jitter=Vector2(proj.z.x-_projection.z.x,_projection.z.y-proj.z.y)*.5
	var pc := PackedFloat32Array()
	for v in [back.x,back.y,back.z,back.w]:
		pc.append_array(PackedFloat32Array([v.x,v.y,v.z,v.w]))
	var near_m:=raw.w.z/(1.+raw.z.z)
	if not _stable.is_empty():
		var params:=pc.duplicate()
		params.append_array(PackedFloat32Array([1./size.x,1./size.y,0.,history_weight if reuse else 0.]))
		params.append_array(PackedFloat32Array([jitter.x,jitter.y,raw.z.z,raw.w.z]))
		var fixed:Array[RDUniform]=[
			GPU.image(0,color),GPU.sample_at(1,motion,_samplers[0]),GPU.sample_at(2,field,_samplers[1]),
			GPU.sample_at(3,b.get_texture(CONTEXT,HISTORY[1-_write]),_samplers[1]),
			GPU.image(4,b.get_texture(CONTEXT,HISTORY[_write]))]
		if not GPU.launch(_rd,_stable,fixed,groups,params):
			_last=-1
			return
	if reuse:
		# Scale the mask by angular resolution.
		var optical:=clampf(absf(raw.y.y)*size.y/1080.,1.,11.)
		pc.append_array(PackedFloat32Array([1./size.x,1./size.y,near_m/minf(2.5,sqrt(optical)),.88,jitter.x,jitter.y,0.,0.]))
		var args: Array[RDUniform] = [
			GPU.image(0,color),GPU.sample_at(1,motion,_samplers[0]),
			GPU.sample_at(2,field,_samplers[1]),GPU.sample_at(3,old,_samplers[1])]
		GPU.launch(_rd,_respond,args,groups,pc)
	_source = color
	_write = 1-_write
	_projection = proj
	_previous = cam
	_last = frame

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		var owned := _samplers + _respond + _measure + _stable
		RenderingServer.call_on_render_thread(GPU.release.bind(_rd,owned))
