extends "res://tests/brumere_views.gd"
## Identical camera and railway coordinates for the loading-art study.
var opts := OS.get_cmdline_user_args()

func run() -> void:
	var pass_name := "before" if "baseline" in opts else "after"
	if "quality=low" in opts: pass_name = "low"
	output_dir = ARCHIVE+"industrial/"+pass_name+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near = .038
	lens.far = 4500.
	root.add_child(lens)
	if "survey" in opts:
		await start_fixture(0)
		await lineside()
		await start_fixture(6)
		await boxes()
		quit()
		return
	if "banks" in opts:
		await start_fixture(0)
		await banks()
		quit()
		return
	if "rail" not in opts:
		await belford()
	if "city" not in opts:
		await gorge()
		await junction()
	quit()

func belford() -> void:
	await start_fixture(0)
	await photo("avenue",Vector3(39,1.75,135),Vector3(54,12,84),47.)
	await photo("windows",Vector3(33,13,76),Vector3(51,15,95),38.)
	await photo("block",Vector3(1,12,94),Vector3(59,15,78),35.)
	await photo("tenements",Vector3(39,13,182),Vector3(57,18,48),32.)
	await photo("oriel",Vector3(42.12,5.1,95.79),Vector3(50.,5.51,94.86),40.)
	await photo("row",Vector3(39.5,2.1,88),Vector3(40,6,38),58.)
	await photo("terrace",Vector3(79,48,215),Vector3(-32,16,-23),36.)
	await photo("docks",Vector3(95,54,196),Vector3(-146,12,-94),15.)
	await photo("workshops",Vector3(-52,3.4,41.5),Vector3(-143,13.,24.),41.)
	await photo("plaza",Vector3(12,2,94),Vector3(0,18,-7),54.)
	await measure("Belford")
	await lineside()
	await photo("trackside",Vector3(118,.83,2.77),Vector3(63,1.,2.3),53.)
	await photo("chair",Vector3(112.71,.57,3.83),Vector3(112,.118,3.17),47.)
	await photo("ballast",Vector3(111.6,1.31,2.45),Vector3(109.5,.03,2.99),55.)
	await photo("telegraph",Vector3(169,4.3,11.),Vector3(159.,5.48,4.),48.)
	await photo("railway",Vector3(176,1.67,4.63),Vector3(76,2.87,3.1),45.)
	await photo("streetview",Vector3(36.7,1.8,163),Vector3(49,11,98),48.)
	await photo("home",Vector3(118,2.5,190),Vector3(137,10,118),48.)
	park(0,0.)
	await car("platform",0,Vector3(4.02,1.85,-11.25),Vector3(0,2.62,-5.27),56.)
	await car("drivers",0,Vector3(4.53,1.23,-1.73),Vector3(1.03,1.32,.32),49.)
	await car("train",0,Vector3(7.01,2.14,-5.56),Vector3(0,2.1,-.5),54.)
	await car("inspection",0,Vector3(3.21,3.01,-4.93),Vector3(1.33,3.24,-3.83),40.)
	await car("tender",1,Vector3(5.6,3.95,-4.8),Vector3(0,2.3,-.28),48.)
	await car("carriage",2,Vector3(4.25,2.03,-4.85),Vector3(1.2,2.29,-1.6),50.)
	park(0,128.)
	await car("express",0,Vector3(-8.1,2.3,-12.96),Vector3(0,2.29,-1.64),38.)
	await car("boiler",0,Vector3(3.5,2.4,-9.7),Vector3(0,2.6,-5.94),47.)
	await car("coach",2,Vector3(11.5,2.41,-7.21),Vector3(0,2.27,.12),43.)
	await car("wheelset",2,Vector3(3.8,.78,-5.55),Vector3(.87,.73,-5.19),45.)
	park(0,94.)
	await car("engine",0,Vector3(-8.4,2.4,-13),Vector3(0,2.28,-1.65),37.)
	await car("coupler",0,Vector3(3.5,2.4,-9.7),Vector3(0,2.6,-5.94),47.)
	await banks()

func banks() -> void:
	# Keep streaming and contact lighting at the actual walking position
	# for the reverse angles and the close shots of the work party.
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.set_process(true)
	world.walker.position=Vector3(118.-world.offset.x,46.,9.35-world.offset.y)
	world._physics_process(0.)
	world._stream(2000000)
	await photo("east",Vector3(295,9,6),Vector3(465,4,0),44.)
	await photo("walk",Vector3(102,1.68,9.5),Vector3(71,2.25,8.81),51.)
	await photo("stores",Vector3(77,1.78,9.81),Vector3(72,.89,14),45.)
	await photo("supplies",Vector3(141,1.78,-9.81),Vector3(136,.89,-14),45.)
	await photo("drain",Vector3(113.3,.95,5.25),Vector3(115.86,.06,6.79),46.)
	await photo("yardcart",Vector3(173,1.78,9.81),Vector3(168,.89,14),45.)
	await photo("outbound",Vector3(48,17,0),Vector3(282,6,0),45.)
	park(0,73.)
	await photo("reserve",Vector3(195,14.,1.2),Vector3(0,8.5,0),39.)
	await photo("berm",Vector3(136,2,16),Vector3(10,4,0),45.)
	await photo("slope",Vector3(96,2.16,18.6),Vector3(60,6.77,3.),49.)
	await photo("verge",Vector3(98,2.35,10.92),Vector3(62,5.54,4.08),41.)
	await photo("linesman",Vector3(88,1.46,8.04),Vector3(67,3.49,4.53),42.)
	await photo("embankment",Vector3(124,8.2,-20),Vector3(72,5.87,1.2),38.)
	await photo("throat",Vector3(139,5.4,1.2),Vector3(21,10.,0.),41.)
	await photo("fir",Vector3(105,1.71,-15.01),Vector3(63,3.87,-6.07),40.)

func gorge() -> void:
	await start_fixture(5)
	await photo("under",Vector3(18,-8,15),Vector3(4,-5,5.6),52.)
	await photo("deck",Vector3(-7,1.6,5.11),Vector3(29,1.61,5.2),46.)
	await photo("feet",Vector3(44,-27,48),Vector3(-7,-17,0),46.)
	await photo("rivets",Vector3(4,-3.3,10.),Vector3(.4,-2.7,5.57),45.)
	await measure("Rook")
	await photo("pole",Vector3(10,7.2,10),Vector3(4,7.7,5),43.)
	await photo("kestrel",Vector3(4.57,1.65,3.88),Vector3(5.95,1.24,6.72),52.)
	await photo("bracket",Vector3(.5,-1.94,11.4),Vector3(5.9,.05,6.81),42.)
	park(5,14.)
	await photo("viaduct",Vector3(66,-10,66),Vector3(0,-8,0),32.)
	await photo("valley",Vector3(-80,12,146),Vector3(0,-12,0),49.)
	await photo("overpass",Vector3(46,6,22),Vector3(-8,-2,1),37.)
	await photo("trestle",Vector3(26,-18,29),Vector3(-5,-8,0),46.)

func junction() -> void:
	await start_fixture(6)
	await boxes()
	await photo("points",Vector3(23,1.48,-.87),Vector3(106,1.18,-5.),44.)
	await photo("crossing",Vector3(116,8,15),Vector3(41,0,-4),27.)
	await photo("yard",Vector3(-29,2.1,3),Vector3(71,2.3,-5),34.)
	await photo("cabin",Vector3(53,3.5,-5),Vector3(37,5,9),41.)
	await photo("box_front",Vector3(27,2.55,-6.6),Vector3(37,4.83,9.),43.)
	await photo("lever",Vector3(18.1,1.25,3.1),Vector3(21,.58,.41),46.)

func lineside() -> void:
	await photo("semaphore",Vector3(142,4.42,9),Vector3(136,4.91,5.52),46.)
	await photo("wires",Vector3(155,6.32,8.),Vector3(143.99,6.9,5.),32.)
	await photo("corridor",Vector3(117,1.59,4.53),Vector3(75,5.45,9.37),47.)
	await photo("arcade",Vector3(129,1.76,9.24),Vector3(171,10.,13.2),55.)
	await photo("running",Vector3(131,.54,2.43),Vector3(108,1.94,2.32),45.)
	await photo("alley",Vector3(161,2.4,7.),Vector3(191,10,16.),49.)
	await photo("approach",Vector3(168,21.,28),Vector3(0,15.8,2),36.)

func boxes() -> void:
	await photo("box",Vector3(18,3.1,-4.),Vector3(37,5.,9.),42.)
	await photo("sash",Vector3(27,6.84,2.),Vector3(33,5.9,7),43.)
	await photo("stair",Vector3(53,3.6,22.),Vector3(37,4.4,9),46.)
	await photo("gantry",Vector3(9,5.2,-2),Vector3(25,7.66,-7),52.)
	await photo("turnout",Vector3(49,.84,1.52),Vector3(109,1.2,-3.),47.)
	await photo("blade",Vector3(64,2.,-1.),Vector3(67,.18,-4.),49.)

func park(id: int, offset_m: float) -> void:
	world.set_process(false)
	world.traffic.chainage[0] = world.atlas.closest(Atlas.CITIES[0] if id==0 else world.atlas.stops[id]).y+offset_m
	world.traffic.advance(world.at(),0.)

func grab(label: String, target_m := 0.) -> void:
	if not world.is_processing():
		world.sky.track(world.offset,world.atlas,lens)
		world.fixtures.tick_scene(world,lens,.3,world.sky.quality)
	await super.grab(label,target_m)

func car(label: String, index: int, eye: Vector3, target: Vector3, fov: float) -> void:
	var frame: Transform3D = world.traffic.fleet[0].cars[index].global_transform
	lens.position = frame*eye
	lens.look_at(frame*target)
	lens.fov = fov
	await grab(label)

func measure(label: String) -> void:
	for i in 40: await RenderingServer.frame_post_draw
	var series := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	for i in 150:
		await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec()
		series.append((t-start)*.001)
		start=t
	series.sort()
	print("Timing ",label," ms median ",series[75]," p95 ",series[142])
