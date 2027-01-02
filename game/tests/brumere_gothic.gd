extends "res://tests/brumere_machinery.gd"
## Architectural survey in the playable world. Unmodified framebuffer.
func run() -> void:
	var opts := OS.get_cmdline_user_args()
	var stage := "before" if "baseline" in opts else "after"
	if "quality=low" in opts: stage = "low"
	output_dir = ARCHIVE+("vespers/" if "vespers" in opts else "gothic/")+stage+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .045
	root.add_child(lens)
	await start_fixture(0)
	await photo("front",Vector3(-8,1.8,86),Vector3(1,22,-9),53.)
	if "vespers" in opts:
		await photo("watch",Vector3(7.4,1.87,30.24),Vector3(9.717,3.48,25.75),47.)
		await photo("cowl",Vector3(-8.9,3.28,28.87),Vector3(-9.65,4.36,25.9),40.)
		await photo("warden",Vector3(-4.6,1.81,28.7),Vector3(-9.61,4.1,25.6),48.)
		await photo("corbel",Vector3(42.7,2.76,113.45),Vector3(49.28,5.25,110.64),43.)
		await photo("arcade",Vector3(59,1.74,116.9),Vector3(46.,2.74,108.),53.)
		await photo("spire",Vector3(17,53,46),Vector3(0,64,-22),37.)
		await photo("gate",Vector3(2.3,1.79,47),Vector3(0,11.8,21),57.)
		await photo("steps",Vector3(0,1.82,76),Vector3(0,21,0),58.)
		await photo("crest",Vector3(-12,18,34),Vector3(-2,20,23),41.)
		await photo("shrine",Vector3(7.25,2.8,32.66),Vector3(9.717,4.76,25.81),54.)
	await photo("close",Vector3(-6,1.7,41),Vector3(0,10,22),51.)
	await photo("porch",Vector3(17.6,2.1,39),Vector3(7.,10,24.),55.)
	await photo("tracery",Vector3(13,14,31),Vector3(5,14,24),42.)
	await photo("lantern",Vector3(9.67,3.18,28.5),Vector3(11.82,4.49,23.98),54.)
	await photo("raven",Vector3(-17.34,2.53,27.8),Vector3(-19.03,3.51,22.97),55.)
	await photo("rose",Vector3(25,3.12,32.7),Vector3(17.93,5.4,22.97),52.)
	await photo("procession",Vector3(0,1.72,108),Vector3(0,25.,-10),55.)
	await photo("needle",Vector3(41,43,104),Vector3(0,46.,-12),39.)
	await photo("tower",Vector3(33,31,84),Vector3(0,37,-10),44.)
	await photo("dial",Vector3(-30,38,44),Vector3(0,38,-11),34.)
	await photo("side",Vector3(59,2.34,42),Vector3(11,25,4),59.)
	await photo("plaza",Vector3(12,2,94),Vector3(0,18,-7),54.)
	if "quick" not in opts: await sample_frames()
	await photo("street",Vector3(36.7,1.8,163),Vector3(49,11,98),48.)
	await photo("avenue",Vector3(39,1.75,135),Vector3(54,12,84),47.)
	await photo("row",Vector3(39.5,2.1,88),Vector3(40,6,38),58.)
	await photo("tenements",Vector3(39,13,182),Vector3(57,18,48),32.)
	await photo("windows",Vector3(33,13,76),Vector3(51,15,95),38.)
	await photo("oriel",Vector3(42.12,5.1,95.79),Vector3(50.,5.51,94.86),40.)
	await photo("corner",Vector3(36,2.05,116),Vector3(55,21,103),68.)
	await photo("roofs",Vector3(79,48,215),Vector3(-32,16,-23),36.)
	await photo("roofline",Vector3(32,33,153),Vector3(57,29,81),38.)
	await photo("arch",Vector3(48,5.5,-8),Vector3(28,12,0),46.)
	await photo("platform",Vector3(19,2,7),Vector3(0,9,-2),61.)
	await photo("line",Vector3(140,5.,1.2),Vector3(21,13.,0.),45.)
	await photo("approach",Vector3(114,2.51,-15.01),Vector3(37,12.,-6.07),49.)
	if "vespers" in opts:
		await photo("axis",Vector3(4,1.74,74),Vector3(0,24,10),61.)
		await photo("nave",Vector3(0,1.69,30),Vector3(0,5.94,0),49.)
		await photo("hall",Vector3(-4,1.75,17),Vector3(4,9,-2),55.)
		await photo("aisle",Vector3(13,1.74,7.5),Vector3(-25,6.,7.4),51.)
		await photo("threshold",Vector3(-17,1.83,39),Vector3(3,8.55,18),54.)
		await photo("alley",Vector3(41,1.76,116),Vector3(108,6.,122),56.)
		await photo("kerb",Vector3(42,1.3,89),Vector3(49,3.7,71),54.)
		await photo("spires",Vector3(35,22,149),Vector3(5,43,-6),41.)
		await photo("crown",Vector3(21,51,33),Vector3(0,50,-10),39.)
		await photo("rain",Vector3(41,.78,156),Vector3(49,2.83,113),50.)
		await photo("station",Vector3(98,1.95,9.8),Vector3(12,14.,2),49.)
	if "quick" in opts:
		await _finish()
		return
	for i in range(1,5):
		await start_fixture(i)
		var title := str(Atlas.NAMES[i]).to_lower()
		await photo(title,Vector3(15,2,98),Vector3(0,21,-7),54.)
		await photo(title+"_row",Vector3(39,1.82,136),Vector3(56,14,78),51.)
		await photo(title+"_high",Vector3(40,44,163),Vector3(3,27,-11),42.)
	if "rural" in opts:
		await start_fixture(5)
		await photo("rook",Vector3(66,-10,66),Vector3(0,-8,0),32.)
		await start_fixture(6)
		await photo("signal",Vector3(27,2.55,-6.6),Vector3(37,4.83,9.),43.)
	await _finish()

func _finish() -> void:
	world.queue_free()
	await process_frame
	await process_frame
	quit()
