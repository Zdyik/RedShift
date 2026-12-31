extends "res://tests/jinglan_photo.gd"
const REVIEW = preload("res://tests/monsoon_review.gd")
const ANGLES := [
	["inner",0,Vector3(40.1,5.13,905.5),Vector3(42.7,8.39,907.),49.,0],
	["east",0,Vector3(44.,6.5,910.),Vector3(44.7,8.9,908.3),46.,0],
	["outer",0,Vector3(49.21,6.28,902.6),Vector3(45.,8.,905.),34.,0],
	["banyan12",0,Vector3(32.2,5.14,901.),Vector3(43.,8.,907.),34.,0],
	["banyan25",0,Vector3(21.,5.,894.3),Vector3(43.,8.4,907.),24.,0],
	["banyan44",0,Vector3(8.,5.,879.),Vector3(43.,8.4,907.),17.,0],
	["hackberry",0,Vector3(-45.3,4.7,807.9),Vector3(-49.83,6.55,805.87),41.,0],
	["twigs",0,Vector3(-46.9,6.,807.2),Vector3(-49.7,6.5,805.),36.,0],
	["park",0,Vector3(-38.8,4.2,814.),Vector3(-49.83,6.55,805.87),24.,0],
	["gilt",0,Vector3(-27.,6.2,827.),Vector3(-49.83,6.55,805.87),13.,0],
	["sun",0,Vector3(-56.,5.4,804.),Vector3(-49.83,6.55,805.87),36.,0],
	["shieldside",0,Vector3(36.3,1.71,904.8),Vector3(37.42,1.,904.9),43.,0],
]
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var entry := preload("res://worlds/jing/jinglan.tscn")
	if "fp" in args: entry=preload("res://worlds/jing/jinglan_photo.tscn")
	world=entry.instantiate()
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
	var tag := "before" if "old" in args else "after"
	var folder := "reach"
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/"+folder+"/"+tag+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	nature_folder="monsoon"
	var frames := ANGLES.duplicate()
	for row in REVIEW.MONSOON+REVIEW.LAMINA+REVIEW.STAND:
		if row[0] in ["branch","shoot","hardwood","arch","calathea","paddle","grove"]: frames.append(row)
	var motion := preload("micro_probe.gd").new()
	var passes: Array[CompositorEffect] = world.daylight.compositor.compositor_effects
	passes.append(motion)
	world.daylight.compositor.compositor_effects=passes
	for view in frames:
		if "pick" in args and view[0] not in args: continue
		motion.target=motion.frames+15
		await shoot(tag,view)
		if view[0] == "arch" and not motion.displaced:
			printerr("FAIL no canopy velocity")
			faults+=1
		if "timing" in args: continue
		var err:=root.get_texture().get_image().save_jpg(dir+view[0]+".jpg",.97)
		if err: faults+=1
	world.queue_free()
	await process_frame
	await process_frame
	quit(faults)
