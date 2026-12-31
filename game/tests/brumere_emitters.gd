extends "res://tests/brumere_nature.gd"
## Matched views under normal station lighting. Keep the engine on a
## surveyed point and aim in its own coordinates for the final exposures.
func run() -> void:
	if not RenderingServer.get_rendering_device():
		quit(1)
		return
	var pass_name := "fine" if "fine" in args else ("before" if "before" in args else "after")
	output_dir = "res://../qa/emitters/brume_"+pass_name+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near = .041
	lens.far = 4500.
	root.add_child(lens)
	await site(0)
	await photo("avenue",Vector3(39.5,2.1,88),Vector3(40,6,38),58.)
	await photo("street",Vector3(45.74,4.85,81.52),Vector3(47.15,5.12,80),39.)
	await photo("parlour",Vector3(42.12,5.1,95.79),Vector3(50.,5.51,94.86),40.)
	await photo("teashop",Vector3(47.97,1.6,95.28),Vector3(49.78,1.76,94.81),49.)
	await photo("plaza",Vector3(-25,5,51),Vector3(0,8,23),65.)
	await photo("mantle",Vector3(-10.38,5.47,52.46),Vector3(-10.42,5.36,51),55.)
	await photo("trolley",Vector3(-17.12,1.404,68.12),Vector3(-17.61,1.172,67.28),39.)
	world.set_process(false)
	world.traffic.chainage[0] = world.atlas.closest(Atlas.CITIES[0]).y
	world.traffic.advance(world.at(),0.)
	var loco: Transform3D = world.traffic.fleet[0].cars[0].global_transform
	await train_view("headlamp",loco,Vector3(.35,4.31,-8.37),Vector3(0,4.47,-6.41),38.)
	await train_view("platform",loco,Vector3(3.46,1.88,-12.43),Vector3(0,3.51,-5.99),60.)
	await train_view("inspection",loco,Vector3(3.21,3.01,-4.93),Vector3(1.33,3.24,-3.83),40.)
	world.queue_free()
	for i in 12: await process_frame
	print("BRUMERE EMITTERS ",pass_name," ",failures," failures")
	quit(1 if failures else 0)

func train_view(label: String, loco: Transform3D, eye: Vector3, target: Vector3, fov: float) -> void:
	lens.position = loco*eye
	lens.look_at(loco*target)
	lens.fov = fov
	world.sky.track(world.offset,world.atlas,lens)
	world.fixtures.tick_scene(world,lens,.3,world.sky.quality)
	await grab(label)

func save_frame(label: String) -> void:
	if label=="loading": return
	var frame := root.get_texture().get_image()
	var error := frame.save_png(ProjectSettings.globalize_path(output_dir+label+".png"))
	print(label," ",error_string(error)," ",frame.get_size())
	if error!=OK: failures+=1
