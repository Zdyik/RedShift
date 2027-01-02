extends "res://tests/brumere_machinery.gd"
## Walkable interior survey. No replacement rooms or changes to illumination.
func run()->void:
	var args:=OS.get_cmdline_user_args()
	output_dir=ARCHIVE+"interiors/"+("low" if "quality=low" in args else "high")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far=4500.
	lens.near=.05
	root.add_child(lens)
	await start_fixture(0)
	await photo("steps",Vector3(0,2.01,132),Vector3(0,6.53,141),57.)
	await photo("gate",Vector3(0,3.62,136.75),Vector3(0,4.32,141),61.)
	await photo("latch",Vector3(1.09,3.68,139.5),Vector3(.38,3.427,141),48.)
	pose(.433)
	await photo("ajar",Vector3(-.34,3.54,136.979),Vector3(0,3.925,141),64.)
	pose(1.)
	await photo("open",Vector3(0,3.59,137.76),Vector3(0,4.134,149),59.)
	await photo("entry",Vector3(0,3.6,141.87),Vector3(0,5.81,158),67.)
	await photo("nave",Vector3(0,3.57,146.39),Vector3(0,7.62,161),73.)
	await photo("choir",Vector3(0,3.56,151.671),Vector3(0,8.55,169.031),67.)
	await photo("votives",Vector3(10.08,3.341,155.27),Vector3(11.798,3.058,156.29),53.)
	await photo("vault",Vector3(1.5,4.8,151),Vector3(0,23,160),89.)
	await photo("pews",Vector3(-1.125,3.53,150.12),Vector3(3.56,3.06,154),55.)
	await photo("aisle",Vector3(8.72,3.52,151),Vector3(5.33,4.53,164),63.)
	await photo("crossing",Vector3(-3.1,3.66,158),Vector3(3.62,7.11,170),66.)
	await photo("organ",Vector3(-1.6,3.782,164.81),Vector3(6,8.91,171),59.)
	await photo("altar",Vector3(0,3.54,168.716),Vector3(0,7.144,177),75.)
	await photo("shrine",Vector3(2.519,4.27,173.98),Vector3(-.123,5.24,177.91),61.)
	await photo("rose",Vector3(0,5.74,164.91),Vector3(0,17.49,180),52.)
	await photo("chapel",Vector3(13.24,3.58,162.33),Vector3(17.54,4.05,165.88),69.)
	await photo("returning",Vector3(-.21,3.51,150.96),Vector3(.37,4.95,141),66.)
	await photo("gold",Vector3(-.76,3.28,148.62),Vector3(-1.96,3.04,149.66),49.)
	await photo("aisleview",Vector3(-9.52,3.56,170.06),Vector3(-5.58,5.23,158.92),71.)
	await photo("detail",Vector3(-1.171,3.225,152.211),Vector3(-1.678,2.975,154.012),44.)
	pose(0.)
	await photo("closed_in",Vector3(1.03,3.37,146.28),Vector3(-.24,4.37,141),61.)
	await photo("shopfront",Vector3(46.89,1.71,97.107),Vector3(50.35,1.74,96.806),61.)
	await photo("parlourfront",Vector3(-46.19,1.63,94.62),Vector3(-50.027,1.71,93.36),61.)
	pose(1.)
	await photo("shopopen",Vector3(47.77,1.56,96.982),Vector3(52.06,1.43,96.8),58.)
	await photo("homeopen",Vector3(-47.852,1.57,93.033),Vector3(-51.77,1.413,93.38),58.)
	await photo("shop",Vector3(50.41,1.724,96.81),Vector3(56.55,1.57,96.86),70.)
	await photo("parlour",Vector3(-50.66,1.694,93.33),Vector3(-56.35,1.53,93.39),70.)
	await photo("shopreverse",Vector3(56.91,1.694,96.81),Vector3(50.1,1.58,96.81),66.)
	await photo("homereverse",Vector3(-56.91,1.673,93.362),Vector3(-50.14,1.441,93.362),66.)
	await photo("clockshop",Vector3(54.44,1.61,95.74),Vector3(56.84,1.43,99.72),60.)
	await photo("window",Vector3(-54.41,1.71,94.768),Vector3(-57.779,1.562,93.143),66.)
	await photo("clockwall",Vector3(-53.45,1.335,92.97),Vector3(-53.8,1.686,97.33),62.)
	await photo("hearth",Vector3(-53.45,1.51,93.73),Vector3(-54.41,1.36,89.73),66.)
	await photo("clock",Vector3(52.968,1.44,97.966),Vector3(54.48,1.473,93.301),57.)
	await photo("drawer",Vector3(54.62,1.437,96.274),Vector3(55.61,1.31,100.649),55.)
	world.queue_free()
	for i in 3:await process_frame
	quit()

func pose(f:float)->void:
	for door in get_nodes_in_group(&"brumere_thresholds"):
		door.target=f>.0
		door.fraction=f
		door.set_physics_process(false)
