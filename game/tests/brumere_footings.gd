extends "res://tests/brumere_machinery.gd"
## Keep the survey camera and quality presets independent of street generation.
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var tag:="before" if "baseline" in args else ("low" if "quality=low" in args else "after")
	output_dir=ARCHIVE+"footings/"+tag+"/"
	if tag=="before" and FileAccess.file_exists(output_dir+"bolts.png"):
		printerr("Baseline already captured. Choose a new comparison directory.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near=.035
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	if "profile" in args:
		for i in 3:await sample_frames()
		world.queue_free()
		for i in 3:await process_frame
		quit()
		return
	if "postern" in args:
		await postern()
		world.queue_free()
		for i in 3:await process_frame
		quit()
		return

	await photo("bolts",Vector3(46.04,.493,160.873),Vector3(47.154,.26,159.98),43.)
	await photo("post",Vector3(48.52,.48,160.31),Vector3(47.16,.26,159.89),43.)
	await photo("west",Vector3(-45.58,.714,164.42),Vector3(-47.15,.35,163.52),44.)
	await photo("sleeve",Vector3(47.77,.52,84.52),Vector3(47.19,.36,83.45),42.)
	await photo("terminal",Vector3(-7.71,.65,76.82),Vector3(-9,.29,76),49.)
	await photo("spire",Vector3(28.33,.83,161.51),Vector3(29.9,.35,162.31),51.)
	await photo("along",Vector3(43.77,1.31,164),Vector3(47.22,.73,158.53),48.)
	await photo("ashlar",Vector3(-48.49,.56,151.46),Vector3(-49.68,.395,150.77),48.)
	await photo("flute",Vector3(-48.83,.411,143.25),Vector3(-49.7,.32,144.09),45.)
	await photo("iron",Vector3(49.12,.5,64.81),Vector3(50.42,.45,63.95),46.)
	await photo("shop",Vector3(55.68,.662,110.96),Vector3(56.76,.43,109.77),45.)
	await photo("respond",Vector3(49.35,.77,78.94),Vector3(50.48,.41,77.43),47.)
	await photo("arcade",Vector3(-48.17,1.46,153.81),Vector3(-49.21,.77,148.19),48.)
	await photo("corner",Vector3(48.38,.73,110.47),Vector3(50.23,.51,109.66),50.)
	await photo("rail",Vector3(-48.11,.466,146.03),Vector3(-46.94,.326,145.57),43.)
	await photo("pier",Vector3(-48.12,.49,148.43),Vector3(-46.97,.29,147.68),47.)
	await photo("bars",Vector3(-45.58,.59,146.19),Vector3(-46.91,.56,147.42),46.)
	await photo("foot",Vector3(-48.29,.52,155.84),Vector3(-47.05,.33,155.23),49.)
	await photo("row",Vector3(-48.07,.479,153.6),Vector3(-46.79,.46,150.16),44.)
	await photo("garden",Vector3(32.39,.625,163.6),Vector3(30.9,.52,162.32),48.)
	await photo("trace",Vector3(-49.3,1.54,150.1),Vector3(-47.64,.17,146.96),54.)
	if "quick" not in args:await sample_frames()
	await photo("shoe",Vector3(49.07,.56,80.95),Vector3(49.85,.29,82.02),48.)
	await photo("outlet",Vector3(48.9,.49,78.29),Vector3(49.98,.33,77.7),49.)
	await photo("bend",Vector3(49.29,.43,110.99),Vector3(49.86,.24,110.06),54.)
	await photo("slabs",Vector3(47,1.56,82),Vector3(49.3,.15,79),49.)
	await photo("pipe",Vector3(-48.58,.56,158.78),Vector3(-49.31,.35,157.75),47.)
	await photo("collar",Vector3(46.48,.67,159.57),Vector3(47.136,.28,159.958),48.)
	await photo("caster",Vector3(1.45,.513,131.),Vector3(2.49,.196,132.68),44.)
	await photo("swing",Vector3(-1.82,1.32,130.41),Vector3(-1.94,.22,132.33),55.)
	await photo("landing_pad",Vector3(9.59,.694,131.48),Vector3(10.28,.392,132.91),49.)
	await photo("grate",Vector3(48.81,.824,81.68),Vector3(49.87,.225,82.003),49.)
	await photo("cleat",Vector3(-46.32,1.061,146.39),Vector3(-46.97,.713,146.95),37.)
	await photo("runoff",Vector3(-49.01,.74,161.42),Vector3(-49.77,.39,162.18),48.)
	await postern()
	await photo("tread",Vector3(-2.21,.61,131.83),Vector3(-1.31,.24,133.21),49.)
	await photo("nosing",Vector3(5.07,.476,132.12),Vector3(3.74,.241,133.25),47.)
	await photo("plinth",Vector3(4.13,.672,128.42),Vector3(5.76,.39,129),42.)
	await photo("westgate",Vector3(-6.87,.544,127.19),Vector3(-5.71,.44,129.15),47.)
	await photo("landing",Vector3(10.35,2.3,131.26),Vector3(5,1.46,138),48.)
	await photo("column",Vector3(21.8,.85,144),Vector3(17.9,.56,151),46.)
	await photo("chapel",Vector3(6,1.63,126),Vector3(2,2.51,138),49.)
	if "quick" not in args:
		for city in range(1,5):
			await start_fixture(city)
			var label:=str(Atlas.NAMES[city]).to_lower()
			await photo(label,Vector3(45.89,.64,114.18),Vector3(47.15,.393,112.85),45.)
			await photo(label+"_rail",Vector3(-48.17,.534,145.31),Vector3(-46.96,.437,144.12),48.)
			await photo(label+"_steps",Vector3(3.35,.588,131.42),Vector3(1.17,.36,133.27),47.)
	world.queue_free()
	for i in 3: await process_frame
	quit()

func postern()->void:
	await photo("bed",Vector3(53.62,.53,78.73),Vector3(54.52,.32,77.55),46.)
	await photo("cellar",Vector3(54.37,.39,78.42),Vector3(55.97,.35,77.46),45.)
	await photo("wainscot",Vector3(53.55,.82,79.37),Vector3(57.2,.75,77.4),47.)
	await photo("entry",Vector3(56.08,.71,80.62),Vector3(56.68,.35,82.11),52.)
	await photo("sill",Vector3(61.62,.52,78.78),Vector3(62.53,.29,77.44),54.)
	await photo("shopfront",Vector3(48.09,.64,87.38),Vector3(50.12,.36,84.91),51.)
	await photo("turn",Vector3(51.71,1.44,79.65),Vector3(58.61,1.15,79.81),54.)
