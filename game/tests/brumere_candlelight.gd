extends "res://tests/brumere_interiors.gd"
## Compare from the same eye positions with the actual street behind each leaf.
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var stage:="before" if "baseline" in args else ("low" if "quality=low" in args else "after")
	output_dir=ARCHIVE+"candlelight/"+stage+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far=4500.
	lens.near=.025
	root.add_child(lens)
	await start_fixture(0)
	for item in [["closed",0.],["crack",.325],["spill",.509],["wide",1.]]:
		pose(item[1])
		await photo(item[0],Vector3(.91,3.66,146.73),Vector3(0,3.87,141),58.)
	await photo("edge",Vector3(.685,3.48,145.16),Vector3(2.68,3.675,142.88),65.)
	await photo("porch",Vector3(-.56,3.48,137.74),Vector3(.41,4.17,146),64.)
	await photo("votives",Vector3(10.08,3.341,155.27),Vector3(11.798,3.058,156.29),53.)
	await photo("tallow",Vector3(11.067,3.26,155.633),Vector3(11.66,3.101,156.093),32.)
	await photo("wick",Vector3(11.204,3.311,155.858),Vector3(11.705,3.08,156.148),38.)
	await photo("crown",Vector3(-9.789,4.317,162.185),Vector3(-11.416,4.155,163.272),42.)
	await photo("altar",Vector3(0,3.54,168.716),Vector3(0,7.144,177),75.)
	await photo("nave",Vector3(0,3.57,146.39),Vector3(0,7.62,161),73.)
	await photo("pews",Vector3(-1.125,3.53,150.12),Vector3(3.56,3.06,154),55.)
	await photo("carving",Vector3(-1.05,2.977,149.638),Vector3(-1.806,2.695,148.06),55.)
	await photo("detail",Vector3(-1.05,2.94,152.36),Vector3(-2.19,2.596,150.824),57.)
	await photo("scroll",Vector3(.99,2.891,155.616),Vector3(1.73,2.749,155.246),47.)
	await photo("kneeler",Vector3(-.63,2.38,156.21),Vector3(-2.49,2.236,155.449),49.)
	await photo("armchair",Vector3(-54.129,1.31,93.647),Vector3(-56.334,.841,92.198),42.)
	await photo("parlour",Vector3(-50.66,1.694,93.33),Vector3(-56.35,1.53,93.39),70.)
	await photo("velvet",Vector3(-54.789,.978,93.449),Vector3(-56.159,.939,92.66),42.)
	await photo("table",Vector3(-55.63,1.448,91.73),Vector3(-56.139,1.193,91.15),47.)
	await photo("hearth",Vector3(-53.45,1.51,93.73),Vector3(-54.41,1.36,89.73),66.)
	for item in [["street",1.],["shop",.55],["shut",0.]]:
		pose(item[1])
		await photo(item[0],Vector3(54.281,1.618,96.57),Vector3(50.1,1.344,96.81),53.)
	world.queue_free()
	for i in 3:await process_frame
	quit()
