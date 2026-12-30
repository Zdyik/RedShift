extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_runoff.gd -- review tag=before
## Keep one camera fixed over each route while real movement input drives
## the player. Labelling a take never changes the production shader state.
var lens := Camera3D.new()
var failed := false

func _run() -> void:
	slot="before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	output=ProjectSettings.globalize_path("res://../qa/evidence/live/vesper/"+slot+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	city.add_child(lens)
	lens.fov=58.
	lens.far=1500.
	lens.current=true
	await _route("paving",Vector3(8.49,.14,17.45),Vector3(6.94,2.21,22.65),Vector3(8.51,.12,20.94))
	await _route("gutter",Vector3(7.44,.01,16.92),Vector3(6.67,1.59,21.88),Vector3(7.62,.0,20.31))
	_look(Vector3(98.49,.14,65.87),-91.,-41.)
	lens.look_at_from_position(Vector3(98.56,1.48,66.59),Vector3(100.46,.20,65.79))
	await _settle()
	await _snap("feeder")
	var snapshot:PackedFloat32Array=city.water.front.duplicate()
	var moisture:PackedFloat32Array=city.water.retained.duplicate()
	var oxide:PackedFloat32Array=city.water.solids.duplicate()
	for i in 34: await process_frame
	await _snap("release")
	var delta:=Vector3.ZERO
	for i in snapshot.size():
		delta.x=maxf(delta.x,absf(snapshot[i]-city.water.front[i]))
		delta.y=maxf(delta.y,absf(moisture[i]-city.water.retained[i]))
		delta.z=maxf(delta.z,absf(oxide[i]-city.water.solids[i]))
	print("FLOW peak changes in depth, humidity and deposit ",delta)
	if delta.x<=.001 or delta.y<=.001 or delta.z<=.001:
		printerr("Water state did not evolve")
		failed=true
	city.queue_free()
	for i in 12: await process_frame
	quit(int(failed))

func _route(id:String,at:Vector3,eye:Vector3,target:Vector3) -> void:
	_look(at,0.,-45.)
	lens.look_at_from_position(eye,target)
	await _settle()
	await _snap(id+"_before")
	var last:=p.step_t
	var contacts:=0
	Input.action_press("b")
	for i in 60:
		await process_frame
		if p.step_t<last and p.is_on_floor():
			contacts+=1
			if p.position.z-at.z>2.72: break
		last=p.step_t
	Input.action_release("b")
	print("WALK ",id," feet=",contacts," end=",p.position)
	if contacts<1 or p.position.z-at.z<2.7:
		printerr("Route blocked ",id)
		failed=true
	# The normal 36-frame timing window would miss the moving crest.
	var sample: Array[float]=[]
	for i in 5:
		await process_frame
		sample.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	sample.sort()
	if not city.street.deck.get_shader_parameter("has_steps") or not city.water.splashes.visible:
		printerr("Expected a wet impact ",id)
		failed=true
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(output+id+"_impact.jpg",.97)!=OK: failed=true
	print("VIEW ",id,"_impact   ",snappedf(sample[2],.01)," ms   ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," calls   ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," primitives")
	await _snap(id+"_trail")
	if not city.street.deck.get_shader_parameter("has_steps") or city.water.splashes.visible:
		printerr("Splash and wet trace should have distinct lifetimes ",id)
		failed=true
	for i in 127: await process_frame
	await _snap(id+"_clear")
	if city.street.deck.get_shader_parameter("has_steps"):
		printerr("Uncleared wet tread ",id)
		failed=true
