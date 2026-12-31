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
	var angles:=preload("reach_jing.gd").ANGLES
	var picks:=OS.get_cmdline_user_args()
	world.district.woodland.root_contacts.baking="bake_roots" in picks
	for row in [angles[0],angles[1],angles[6],angles[8],
		["root",0,Vector3(40.85,1.,904.91),Vector3(42.53,.15,906.33),56.,0],
		["soil",0,Vector3(44.91,.5,907.74),Vector3(43.43,.08,907.13),46.,0],
		["buttress",0,Vector3(44.65,.78,905.3),Vector3(43.,.15,907.),53.,0]]:
		if "pick" in picks and row[0] not in picks:continue
		world.bounce.suspend()
		await RenderingServer.frame_post_draw
		nature_folder="forest"
		await shoot("base",row)
		faults+=await preload("grove_compare.gd").pair(root,world,true,"jing_"+row[0],row[0] in ["root","buttress","soil"])
	world.queue_free()
	for i in 6:await process_frame
	quit(faults)
