extends "res://tests/jinglan_photo.gd"
## Direct-light review in the normal world. No replacement sun or material.
const REVIEW = preload("res://tests/monsoon_review.gd")
const ANGLES := [
	["lace",1,Vector3(79.42,2.25,614.16),Vector3(79.20,2.36,612.934),40.,0],
	["bamboo",1,Vector3(60.81,2.70,609.446),Vector3(59.88,2.70,607.896),46.,0],
	["blinds",1,Vector3(93.94,3.34,611.55),Vector3(93.01,3.34,610.),49.,0],
	["wire",1,Vector3(101.2,1.6,607.6),Vector3(102.5,.73,605.9),55.,0],
	["basket",1,Vector3(83.56,1.49,620.80),Vector3(84.06,.46,619.25),50.,0],
	["basket_close",1,Vector3(83.99,.81,619.96),Vector3(84.31,.43,619.27),48.,0],
	["reeds",1,Vector3(67.22,-1.78,641.9),Vector3(67.59,-2.89,640.97),50.,0],
	["net",1,Vector3(69.2,-1.3,646.2),Vector3(70.,-2.25,649.0),53.,0],
	["net_deck",1,Vector3(70.2,-1.4,646.8),Vector3(69.2,-3.0,647.81),51.,0],
	["mat",0,Vector3(43.26,1.29,904.41),Vector3(43.01,.1,906.13),47.,0],
	["loam",0,Vector3(38.5,1.65,901.96),Vector3(39.8,.08,904.57),54.,0],
	["under",0,Vector3(49.,1.32,905.),Vector3(48.,.1,906.),60.,0],
	["grass",0,Vector3(29.,1.33,904.2),Vector3(30.,.2,902.),52.,0],
	["quay_paving",1,Vector3(87.,1.54,611.),Vector3(85.,.1,613.),55.,0],
	["sun_street",0,Vector3(-12.,1.54,400.),Vector3(-15.,.2,398.),55.,0],
	["gate_shadow",0,Vector3(2.2,1.62,478.),Vector3(4.,.05,476.),54.,0],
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
	var tag := "after"
	var folder := "micro"
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/"+folder+"/"+tag+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	nature_folder="monsoon"
	var frames := ANGLES.duplicate()
	for row in REVIEW.MONSOON+REVIEW.LAMINA+REVIEW.STAND:
		if row[0] in ["road","fronds","trunk","paddle","calathea","stream","grove","arch"]: frames.append(row)
	var motion := preload("micro_probe.gd").new()
	var passes: Array[CompositorEffect] = world.daylight.compositor.compositor_effects
	passes.append(motion)
	world.daylight.compositor.compositor_effects=passes
	for view in frames:
		if "pick" in args and view[0] not in args: continue
		nature_folder="" if view[0] in ["lace","bamboo","blinds","wire","basket","basket_close","net","net_deck","reeds","quay_paving","sun_street","gate_shadow"] else "monsoon"
		motion.target=motion.frames+15
		await shoot(tag,view)
		if view[0] == "arch" and not motion.displaced:
			printerr("FAIL no canopy velocity")
			faults+=1
		if "motion" in args:
			var clips := ProjectSettings.globalize_path("res://../qa/evidence/micro/motion/"+view[0]+"/")
			DirAccess.make_dir_recursive_absolute(clips)
			var base := camera.position
			for n in 90:
				if view[0]=="net_deck":
					camera.position=base+camera.basis.x*(.11*sin(n*TAU/90.))
				await RenderingServer.frame_post_draw
				var origin := Vector2i(480,270)
				if view[0]=="sun_street": origin=Vector2i(147,143)
				if view[0]=="net_deck": origin=Vector2i(336,92)
				if view[0]=="loam": origin=Vector2i(430,403)
				var frame := root.get_texture().get_image().get_region(Rect2i(origin,Vector2i(960,540)))
				if frame.save_jpg(clips+"%03d.jpg"%n,.965)!=OK: faults+=1
			camera.position=base
			continue
		if "timing" in args: continue
		var err:=root.get_texture().get_image().save_jpg(dir+view[0]+".jpg",.97)
		if err: faults+=1
	world.queue_free()
	await process_frame
	await process_frame
	quit(faults)
