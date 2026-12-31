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
	var picks:=OS.get_cmdline_user_args()
	for row in [
		["arch",1,Vector3(10.,-1.45,661.8),Vector3(6.48,.96,658.4),47.,0],
		["keystone",1,Vector3(8.32,.31,656.9),Vector3(6.52,1.32,656.),47.,0],
		["span",1,Vector3(22.4,-1.,671.),Vector3(5.9,.83,657.),49.,0],
		["rail",1,Vector3(4.53,3.75,659.56),Vector3(6.2,3.28,657.57),48.,0],
		["cap",1,Vector3(5.37,4.31,661.04),Vector3(6.2,3.69,660.),47.,0],
		["grazing",1,Vector3(5.37,4.31,661.04),Vector3(6.2,3.69,660.),47.,1],
		DETAILS[5],CRAFT[0],CRAFT[1],CRAFT[5],ARTISAN[0],DETAILS[12],
		ESCARPMENT[0],DISTANCE[6],MICRO[5],MICRO[6],
		["voussoir",1,Vector3(10.5,-.93,666.8),Vector3(6.5,.42,662.2),41.,0],
		["soffit",1,Vector3(8.1,-.46,663.6),Vector3(6.46,.37,662.8),45.,0],
		["pagoda",0,Vector3(38.7,24.03,456.13),Vector3(29.2,23.48,450.5),42.,0],
		["gallery",0,Vector3(-13.67,5.81,395.56),Vector3(-17.5,5.68,390.42),47.,0],
		["ridge",0,Vector3(15.36,18.83,482.),Vector3(7.1,16.81,473.85),38.,0],
		["pan",0,Vector3(13.,17.3,474.17),Vector3(9.,16.2,473.86),46.,0],
		JOINTS[5]]:
		if "pick" in picks and row[0] not in picks:continue
		world.bounce.suspend()
		await RenderingServer.frame_post_draw
		nature_folder="forest" if row in ESCARPMENT or row in DISTANCE or row in MICRO else ""
		await shoot("base",row)
		# When inspecting only this roof, let the crossing kite pass
		# normally, matching the four preceding viewpoints of the survey.
		if row[0]=="ridge" and "roof_wait" in picks:
			for i in 196:await RenderingServer.frame_post_draw
		if not world.daylight.environment.sdfgi_enabled:
			printerr("FAIL high quality SDFGI required")
			quit(1)
			return
		faults+=await preload("relief_capture.gd").save(root,"jing_"+row[0])
	world.queue_free()
	for i in 6:await process_frame
	quit(faults)
