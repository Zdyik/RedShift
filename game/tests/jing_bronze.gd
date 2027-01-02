extends "res://tests/jinglan_photo.gd"

func run()->void:
	seed(80641)
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.headless=true
	world.photo="base" not in OS.get_cmdline_user_args()
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.overlay.hide()
	world.set_process(false)
	root.add_child(camera)
	camera.far=5100.
	camera.near=.06
	camera.current=true
	timing=true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var label:="before" if "before" in OS.get_cmdline_user_args() else "after"
	if not world.photo:label+="_base"
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/bronze/"+label+"/")
	DirAccess.make_dir_recursive_absolute(d)
	for item in [
		["urn",0,Vector3(8.51,1.62,483.72),Vector3(6.4,1.52,479.),42.,0],
		["urn_side",0,Vector3(8.97,1.95,480.18),Vector3(6.4,1.77,479.),44.,0],
		["cast",0,Vector3(10.69,1.33,486.45),Vector3(9.5,.865,484),44.,0],
		["mask",0,Vector3(9.89,.87,485.46),Vector3(9.5,.73,484),36.,0],
		["ear",0,Vector3(10.93,1.28,484.72),Vector3(10.14,.99,484),41.,1],
		["dusk",0,Vector3(8.16,1.44,486.59),Vector3(9.5,.87,484),40.,2],
		["legs",0,Vector3(8.61,.47,485.66),Vector3(9.5,.52,484),42.,0],
		["gate",0,Vector3(8.73,1.73,486.11),Vector3(9.5,1.17,484),47.,1],
		["close",0,Vector3(9.66,1.61,485.44),Vector3(9.5,1.46,484),45.,2],
		["day",0,Vector3(10.54,1.64,485.99),Vector3(9.5,1.22,484),46.,0],
		["above",0,Vector3(9.6,2.92,484.7),Vector3(9.5,1.11,484),49.,2],
		["square",0,Vector3(2.3,1.59,491.),Vector3(7.,2.22,484),52.,2],
		["grove",5,Vector3(-131.06,1.72,161.98),Vector3(-130,1.22,160),49.,2]]:
		var args:=OS.get_cmdline_user_args()
		if "pick" in args and not item[0] in args:continue
		await shoot("fire",item)
		for i in 26:await RenderingServer.frame_post_draw
		if "motion" not in args and root.get_texture().get_image().save_png(d+item[0]+".png")!=OK:faults+=1
		if "motion" in args and item[0] in ["gate","day"]:
			faults+=await preload("res://tests/fire_frames.gd").heat_clip(root,item[0],d)
	world.queue_free()
	for i in 10:await process_frame
	print("BRONZE ",faults," failures")
	quit(int(faults>0))
