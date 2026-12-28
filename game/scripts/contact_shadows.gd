class_name ContactShadows
extends CompositorEffect
## Compositor extension: screen-space contact shadows (see shaders/compute/contact_shadows.glsl).

var rd: RenderingDevice
var shader: RID
var pipeline: RID
var gather_shader: RID
var gather_pipeline: RID
const CONTEXT:=&"redshift_contacts"
const RESPONSE:=&"near_field"
var sampler: RID
var light: DirectionalLight3D
var strength := 0.55
var max_dist := 1.2
var thickness := 0.45
var _logged := false
var cam_near := 0.05
var cam_far := 4000.0

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_OPAQUE
	rd = RenderingServer.get_rendering_device()
	RenderingServer.call_on_render_thread(_setup)

func _setup() -> void:
	if rd == null: return
	var f: RDShaderFile = load("res://shaders/compute/contact_shadows.glsl")
	if f == null: return
	shader = rd.shader_create_from_spirv(f.get_spirv())
	if not shader.is_valid(): return
	pipeline = rd.compute_pipeline_create(shader)
	var near_field: RDShaderFile = load("res://shaders/compute/contact_near.glsl")
	if near_field == null: return
	gather_shader = rd.shader_create_from_spirv(near_field.get_spirv())
	if not gather_shader.is_valid(): return
	gather_pipeline = rd.compute_pipeline_create(gather_shader)
	var ss := RDSamplerState.new()
	ss.min_filter = RenderingDevice.SAMPLER_FILTER_NEAREST; ss.mag_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	ss.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE; ss.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	sampler = rd.sampler_create(ss)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and rd:
		if gather_pipeline.is_valid(): rd.free_rid(gather_pipeline)
		if gather_shader.is_valid(): rd.free_rid(gather_shader)
		if pipeline.is_valid(): rd.free_rid(pipeline)
		if shader.is_valid(): rd.free_rid(shader)
		if sampler.is_valid(): rd.free_rid(sampler)

func _render_callback(t: int, data: RenderData) -> void:
	if rd == null or not pipeline.is_valid() or not gather_pipeline.is_valid() or t != EFFECT_CALLBACK_TYPE_POST_OPAQUE: return
	if not is_instance_valid(light): return
	var buf: RenderSceneBuffersRD = data.get_render_scene_buffers()
	var sd: RenderSceneData = data.get_render_scene_data()
	if buf == null or sd == null: return
	var size := buf.get_internal_size()
	if size.x == 0: return
	var proj: Projection = sd.get_cam_projection()
	var cam_t: Transform3D = sd.get_cam_transform()
	# recover near/far and fov from the projection (OpenGL-style matrix from Camera3D)
	var near_p := cam_near; var far_p := cam_far
	var tan_half_y := absf(1.0 / proj.y.y)
	var aspect := absf(proj.y.y / proj.x.x)
	var ldir := cam_t.basis.inverse() * light.global_transform.basis.z.normalized()
	var key_strength:=strength if light.visible and light.light_energy>0. else 0.
	var pc := PackedFloat32Array([size.x, size.y, near_p, far_p, ldir.x, ldir.y, ldir.z, key_strength, tan_half_y, aspect, max_dist, thickness])
	var gx := (size.x - 1) / 8 + 1; var gy := (size.y - 1) / 8 + 1
	# Viewport-owned scratch storage is released on resize. Avoid races
	# between neighbouring groups reading and updating the HDR colour.
	if not buf.has_texture(CONTEXT, RESPONSE):
		buf.create_texture(CONTEXT, RESPONSE, RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM,
			RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, RenderingDevice.TEXTURE_SAMPLES_1,
			size, buf.get_view_count(), 1, true, false)
	for v in buf.get_view_count():
		var u0 := RDUniform.new(); u0.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u0.binding = 0; u0.add_id(buf.get_color_layer(v))
		var u1 := RDUniform.new(); u1.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; u1.binding = 1; u1.add_id(sampler); u1.add_id(buf.get_depth_layer(v))
		var u2 := RDUniform.new()
		u2.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		u2.binding = 2
		u2.add_id(buf.get_texture_slice(CONTEXT, RESPONSE, v, 0, 1, 1))
		var local_set := UniformSetCacheRD.get_cache(gather_shader, 0, [u0, u1, u2])
		var us := UniformSetCacheRD.get_cache(shader, 0, [u0, u1, u2])
		var cl := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(cl, gather_pipeline)
		rd.compute_list_bind_uniform_set(cl, local_set, 0)
		rd.compute_list_set_push_constant(cl, pc.to_byte_array(), pc.size() * 4)
		rd.compute_list_dispatch(cl, gx, gy, 1)
		rd.compute_list_add_barrier(cl)
		rd.compute_list_bind_compute_pipeline(cl, pipeline)
		rd.compute_list_bind_uniform_set(cl, us, 0)
		rd.compute_list_set_push_constant(cl, pc.to_byte_array(), pc.size() * 4)
		rd.compute_list_dispatch(cl, gx, gy, 1)
		rd.compute_list_end()
