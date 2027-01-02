extends "res://tests/brumere_machinery.gd"
## In-world shots at the same rail, bolt, balcony and anchor coordinates.
func run() -> void:
	var opts:=OS.get_cmdline_user_args()
	var stage:="before" if "baseline" in opts else "after"
	if "quality=low" in opts: stage="low"
	output_dir=ARCHIVE+"ironwork/"+stage+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near=.023
	lens.far=4500.
	root.add_child(lens)
	if "away" not in opts:
		await start_fixture(0)
		await square()
		if "quick" not in opts:
			await sample_frames()
		await balconies()
		await garden()
	if "quick" not in opts and "town" not in opts:
		await start_fixture(5)
		await bridge()
		await start_fixture(8)
		await pier()
	world.queue_free()
	for i in 3: await process_frame
	quit()

func square() -> void:
	await photo("bracket",Vector3(11.86,1.26,79.52),Vector3(12.5,1.046,79.96),46.)
	await photo("needle",Vector3(11.68,1.37,80.97),Vector3(12.5,1.33,80.4),37.)
	await photo("iron",Vector3(-13.5,1.34,65.27),Vector3(-12.2,1.14,62.66),52.)
	await photo("sunken",Vector3(11.58,.725,81.82),Vector3(12.46,.382,80.42),38.)
	await photo("walk",Vector3(10.94,1.52,83.79),Vector3(12.5,.98,78.81),49.)
	await photo("panel",Vector3(10.43,1.02,77.72),Vector3(12.5,.76,77.7),44.)
	await photo("post",Vector3(11.82,1.45,80.99),Vector3(12.5,1.04,80.4),48.)
	await photo("collar",Vector3(12.088,1.256,80.11),Vector3(12.5,1.06,80.34),36.)
	await photo("bolt",Vector3(12.021,.401,80.726),Vector3(12.5,.265,80.4),43.)
	await photo("latch",Vector3(12.02,.886,77.94),Vector3(12.5,.746,77.7),47.)
	await photo("shoes",Vector3(11.71,.52,81.92),Vector3(12.5,.32,80.32),50.)
	await photo("scroll",Vector3(-13.68,.867,76.29),Vector3(-12.5,.78,75.93),42.)
	await photo("tickets",Vector3(-9.5,1.59,57.29),Vector3(-12.5,1.04,60.63),50.)
	await photo("afternoon",Vector3(-13.53,1.34,65.35),Vector3(-12.5,1.07,61.19),46.)
	await photo("outside",Vector3(14.78,1.43,82.47),Vector3(11.4,.95,79.1),52.)
	await photo("silhouette",Vector3(-10.8,.74,99.),Vector3(-12.5,1.062,100.37),43.)
	await photo("station",Vector3(-14.5,1.49,84.8),Vector3(-3.,14.,8.),51.)
	await photo("queue",Vector3(6.7,1.61,73.29),Vector3(13,.92,79.95),42.)
	await photo("square",Vector3(-8,1.8,86),Vector3(1,22,-9),53.)

func balconies() -> void:
	await photo("hand",Vector3(47.28,5.54,53.98),Vector3(48.47,5.22,54.76),45.)
	await photo("court",Vector3(45.64,5.74,52.14),Vector3(48.47,5.08,55.89),45.)
	await photo("across",Vector3(39.12,1.79,59.4),Vector3(48.61,6.83,55.8),45.)
	await photo("corner",Vector3(35.4,4.78,132.2),Vector3(31.13,5.27,136.8),49.)

func garden() -> void:
	var cell:=Vector2i.ZERO
	var nearest:=INF
	for z in range(-5,6):
		for x in range(-5,6):
			var block:=Vector2i(x,z)
			if z==0 or block.length()<=2. or not world.atlas.occupied(block,0): continue
			if hash(Vector3i(x,361,z))%11>=2: continue
			var distance:=Vector2(block*80).distance_to(Vector2(0,85))
			if distance<nearest:
				nearest=distance
				cell=block
	var at:=Vector3(cell.x*80,0,cell.y*80)
	print("Garden ",at)
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.position=at+Vector3(5.-world.offset.x,46.13,19.-world.offset.y)
	world._physics_process(0.)
	world._stream(2000000)
	await photo("park",at+Vector3(6.3,1.67,29.65),at+Vector3(17,1.63,26.72),51.)
	await photo("bed",at+Vector3(9.36,1.52,28.68),at+Vector3(10.11,1.47,27.073),46.)
	await photo("row",at+Vector3(28.5,1.74,29.46),at+Vector3(9,1.55,26.295),44.)
	await photo("trees",at+Vector3(-3.,1.8,39.7),at+Vector3(6.,4.,19.),51.)
	await photo("leaves",at+Vector3(26.16,1.38,25.52),at+Vector3(24.89,1.86,26.92),45.)
	await photo("points",at+Vector3(-24.41,1.78,9.37),at+Vector3(-23.3,1.825,10.886),45.)

func bridge() -> void:
	await photo("crown",Vector3(2.35,1.35,6.24),Vector3(2.,1.12,5.67),43.)
	await photo("weld",Vector3(2.48,1.35,6.33),Vector3(2.,.91,5.67),47.)
	await photo("span",Vector3(3.75,1.33,4.1),Vector3(2.95,.62,5.67),51.)
	await photo("deck",Vector3(-7,1.6,5.11),Vector3(29,1.61,5.2),46.)
	await photo("landing",Vector3(4.57,1.65,3.88),Vector3(5.95,1.24,6.72),52.)
	await photo("truss",Vector3(1.7,1.8,10),Vector3(6.49,.27,6.66),43.)
	await photo("valley",Vector3(25,4.,18),Vector3(-6,0.,5.25),34.)

func pier() -> void:
	await photo("salt",Vector3(4.67,1.41,24.98),Vector3(5.31,1.105,24.333),41.)
	await photo("foot",Vector3(4.65,.48,24.78),Vector3(5.3,.21,24.36),42.)
	await photo("ring",Vector3(2.63,1.52,26.3),Vector3(5.31,.81,22.9),49.)
	await photo("bay",Vector3(4.15,1.48,9.2),Vector3(5.31,1.07,22.7),49.)
	await photo("quay",Vector3(-1.5,1.8,8.2),Vector3(1.24,2.3,42.6),52.)
	await photo("lamp",Vector3(6.37,1.29,27.24),Vector3(4.81,1.05,25),47.)
	await photo("lightwalk",Vector3(2.61,34.41,122.81),Vector3(.79,33.97,121.56),45.)
