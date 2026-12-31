extends CompositorEffect
## QA only. This one-frame diagnostic intentionally waits for the GPU.
var frames := 0
var measured := 0.
var ground := 0.
var response := 0.
var target := 36
var displaced := 0

func _init():
	effect_callback_type=EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	needs_motion_vectors=true
	access_resolved_color=true

func _render_callback(_type: int,data: RenderData) -> void:
	frames+=1
	if frames!=target: return
	var b: RenderSceneBuffersRD=data.get_render_scene_buffers()
	var rd := RenderingServer.get_rendering_device()
	var program:RDShaderFile=load("res://tests/micro_readback.glsl")
	var shader:=rd.shader_create_from_spirv(program.get_spirv())
	var pipeline:=rd.compute_pipeline_create(shader)
	var sampler:=rd.sampler_create(RDSamplerState.new())
	var storage:=rd.storage_buffer_create(20,PackedInt32Array([0,0,0,0,0]).to_byte_array())
	var args:Array[RDUniform]=[]
	for tex in [b.get_velocity_layer(0),b.get_color_layer(0)]:
		var u:=RDUniform.new()
		u.binding=args.size()
		u.uniform_type=RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		u.add_id(sampler)
		u.add_id(tex)
		args.append(u)
	var out_buffer:=RDUniform.new()
	out_buffer.binding=2
	out_buffer.uniform_type=RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	out_buffer.add_id(storage)
	args.append(out_buffer)
	var bindings:=rd.uniform_set_create(args,shader,0)
	var size:=b.get_internal_size()
	var cl:=rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl,pipeline)
	rd.compute_list_bind_uniform_set(cl,bindings,0)
	rd.compute_list_dispatch(cl,(size.x+23)/24,(size.y+23)/24,1)
	rd.compute_list_end()
	var counts:=rd.buffer_get_data(storage).to_int32_array()
	measured=counts[0]*.001
	ground=counts[1]*.001
	response=counts[2]*.001
	displaced=counts[3]
	print("Velocity px moving ",measured," stationary ",ground," max reactive alpha ",response," displaced ",displaced," of ",counts[4])
	for rid in [bindings,pipeline,shader,storage,sampler]: rd.free_rid(rid)
