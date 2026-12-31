extends "res://tests/jinglan_photo.gd"
## Same streamed city and riverside trees as the normal player.
func run()->void:
	seed(80641)
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.headless=true
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	world.set_process(false)
	root.add_child(camera)
	camera.far=5100.
	camera.near=.06
	camera.current=true
	timing=true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for row in [SHOTS[4],SHOTS[7],SHOTS[0],DETAILS[1],preload("reach_jing.gd").ANGLES[0],preload("reach_jing.gd").ANGLES[6]]:
		world.bounce.suspend()
		await RenderingServer.frame_post_draw
		nature_folder="forest" if row[0] in ["inner","hackberry"] else ""
		await shoot("base",row)
		if not world.daylight.environment.sdfgi_enabled:
			printerr("FAIL missing bounce")
			quit(1)
			return
		faults+=await preload("bounce_compare.gd").pair(root,world.daylight.environment,"jing_"+row[0])
	world.queue_free()
	await process_frame
	await process_frame
	quit(faults)
