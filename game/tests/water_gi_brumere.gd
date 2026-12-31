extends "res://tests/brumere_views.gd"
var views:=preload("brumere_fidelity.gd").VIEWS.duplicate()
func run()->void:
	seed(80641)
	var faults:=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .04
	root.add_child(lens)
	views["foot"]=[Atlas.PIER,Vector3(5.84,.91,25.73),Vector3(4.77,.03,24.02),56.]
	for label: String in views:
		if "focus" in OS.get_cmdline_user_args() and not label in OS.get_cmdline_user_args():continue
		var view: Array = views[label]
		world = preload("res://worlds/brumere/brumere.tscn").instantiate()
		world.headless = true
		world.stop = 8
		world.atlas.stops[8] = view[0]-Vector2(0.,4.)
		root.add_child(world)
		while world.arriving: world._stream(60000)
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.walker.visible = false
		world.overlay.visible = false
		var p: Vector2 = view[0]-world.offset
		var origin := Vector3(p.x,0.,p.y)
		lens.position = origin+view[1]
		lens.look_at(origin+view[2])
		lens.fov = view[3]
		lens.current = true
		for i in 72: await RenderingServer.frame_post_draw
		faults+=await preload("water_gi_compare.gd").capture(root,world.sky.environment,world.ground.lake.mesh.material,label)
		world.queue_free()
		for i in 6: await process_frame
	lens.queue_free()
	await process_frame
	quit(faults)
