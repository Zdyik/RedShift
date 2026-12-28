extends "res://tests/jinglan_photo.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/jing_joints.gd -- tag=after
## Capture the same exterior interfaces from pedestrian and boat height.
const JOINTS := ["threshold","gutter","landing","pier","mooring","boulder"]
const RIVER_EYE := [
	["pier",1,Vector3(15.4,-2.13,664.3),Vector3(5.2,-2.67,669.5),53.,0]
]

func run() -> void:
	var tag := "before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	var dir := ProjectSettings.globalize_path("res://../qa/evidence/joints/jing_"+tag+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .08
	timing = true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless = true
	world.photo = true
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	world.set_process(false)
	camera.current = true
	var count := 0
	for id in JOINTS:
		for request in TOUR + DETAILS + CRAFT + RIVER_EYE:
			if request[0] != id: continue
			var prior := faults
			await shoot(tag,request)
			if faults!=prior: break
			var err := root.get_texture().get_image().save_jpg(dir+id+".jpg",.97)
			if err: faults += 1
			print("PHOTO ",id," ",error_string(err)," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				" tris ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			count += 1
			break
	world.queue_free()
	await process_frame
	await process_frame
	quit(0 if count==JOINTS.size() and faults==0 else 1)
