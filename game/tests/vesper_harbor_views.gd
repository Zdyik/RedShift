extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_harbor_views.gd -- review
var lens := Camera3D.new()
var failed := false
func _run() -> void:
	slot = "before" if "before" in OS.get_cmdline_user_args() else "after"
	output = ProjectSettings.globalize_path("res://../qa/liquids3/vesper/"+slot+"/")
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city = load("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	p = city.player
	await _settle()
	city.arrive(Vector2i(Plan.LIMIT-1,3))
	await _settle()
	_key(KEY_H)
	_look(Vector3(189.2,.01,28.),90.,-18.)
	await _settle()
	city.add_child(lens)
	lens.fov=56.
	lens.far=1500.
	lens.current=true
	print("SLOT ",slot," origin ",city.origin," player ",p.position," sea ",city.weather.water.visible)
	if not city.weather.water.visible: failed=true
	await shot("harbor",Vector3(196.22,-1.39,31.79),Vector3(192.44,-2.53,26.99))
	await shot("breakwater",Vector3(194.63,1.37,35.45),Vector3(194.68,-2.87,26.88))
	city.queue_free()
	for i in 12: await process_frame
	quit(int(failed))

func shot(id:String,eye:Vector3,target:Vector3) -> void:
	var path := output+id+"/"
	if DirAccess.make_dir_recursive_absolute(path)!=OK:
		failed=true
		return
	lens.look_at_from_position(eye,target)
	for i in 31: await process_frame
	var times := []
	for i in 120:
		if "bench" in OS.get_cmdline_user_args():
			await process_frame
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			continue
		await RenderingServer.frame_post_draw
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		if root.get_texture().get_image().save_jpg(path+str(i)+".jpg",.95)!=OK:
			failed=true
			break
	times.sort()
	if times.size()<120: return
	print("SHOT ",id," GPU ms p50 ",snappedf(times[60],.01)," p95 ",snappedf(times[114],.01)," calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
