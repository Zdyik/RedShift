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
	var views: Array = [SHOTS[0],SHOTS[2],
		["prow",1,Vector3(12.2,-2.75,670.35),Vector3(8.43,-3.96,669.66),56.,0],
		["posts",1,Vector3(94.36,-3.34,624.23),Vector3(96.98,-4.06,621.71),51.,0],
		["near",1,Vector3(15,-2.58,671),Vector3(5,-3.46,667),55.,0],
		["sundown",1,Vector3(27,-1.86,667),Vector3(-3,-1.01,641),58.,1],
		["moon",1,Vector3(107.,-2.23,653.),Vector3(119.,-2.,634.),54.,2],
		["fog",1,Vector3(30,1.5,694),Vector3(-13,5.8,640),54.,3],
		["brook",0,Vector3(-133,SKY_DECK+5,337),Vector3(-125,SKY_DECK,326),48.,0]]
	for row in views:
		if "focus" in OS.get_cmdline_user_args() and not row[0] in OS.get_cmdline_user_args(): continue
		world.bounce.suspend()
		await RenderingServer.frame_post_draw
		await shoot("base",row)
		if not world.daylight.environment.sdfgi_enabled:
			printerr("FAIL missing bounce")
			quit(1)
			return
		faults+=await preload("water_gi_compare.gd").capture(root,world.daylight.environment,world.realm.mist if row[0]=="brook" else world.ground.water.mesh.material,row[0])
	world.queue_free()
	await process_frame
	await process_frame
	quit(faults)
