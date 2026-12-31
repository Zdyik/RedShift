extends "res://tests/brumere_views.gd"
## Repeatable art comparison, without the player, HUD or post-capture edits.
func run() -> void:
	var opts := OS.get_cmdline_user_args()
	var stage := "before" if "baseline" in opts else "after"
	if "quality=low" in opts: stage = "low"
	output_dir = ARCHIVE+"machinery/"+stage+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .055
	root.add_child(lens)
	if "hoist" in opts:
		await start_fixture(1)
		await cranes()
		quit()
		return
	await start_fixture(0)
	await photo("portal",Vector3(4,9,36),Vector3(0,11.96,24.07),42.)
	await photo("hub",Vector3(4,13.5,28),Vector3(1.4,12,24),40.)
	await photo("teeth",Vector3(3.4,13,25.6),Vector3(2.4,12,24),39.)
	await photo("street",Vector3(-6,1.7,41),Vector3(0,10,22),51.)
	await photo("belfry",Vector3(20,29,-2),Vector3(16,25.35,-17),37.)
	await photo("crank",Vector3(21,23,-12),Vector3(16,24,-17),45.)
	await photo("tower",Vector3(29,38,64),Vector3(0,31,-6),39.)
	if "quick" in opts:
		quit()
		return
	await photo("platform",Vector3(19,2,7),Vector3(0,9,-2),61.)
	await photo("arches",Vector3(-26,11,9),Vector3(0,15,-3),47.)
	await photo("glass",Vector3(35,28,12),Vector3(-5,19,0),38.)
	await photo("court",Vector3(46,45,104),Vector3(63,39,63),36.)
	await photo("ridge",Vector3(45,39,184),Vector3(8,29,145),31.)
	await photo("terrace",Vector3(79,48,215),Vector3(-32,16,-23),36.)
	await photo("docks",Vector3(95,54,196),Vector3(-146,12,-94),15.)
	await photo("approach",Vector3(12,2,94),Vector3(0,18,-7),54.)
	await sample_frames()
	await photo("rose",Vector3(48,5.5,-8),Vector3(28,12,0),46.)
	await photo("gauge",Vector3(17.55,22.3,-13.9),Vector3(17.14,21.7,-15.48),43.)
	await photo("cistern",Vector3(-145,53,171),Vector3(-175,49,143),39.)
	await photo("reservoir",Vector3(14,48,-121),Vector3(-14,44,-142),41.)
	await start_fixture(1)
	await photo("foundry",Vector3(14,36,18),Vector3(0,36,-12),52.)
	await photo("mill",Vector3(17,36,-1),Vector3(7,33,-12),41.)
	await photo("boiler",Vector3(-28,36,-5),Vector3(-12,30,-21),54.)
	await photo("stack",Vector3(22,57,4),Vector3(0,48,-24),59.)
	await photo("works",Vector3(47,40,100),Vector3(0,30,-4),39.)
	await photo("service",Vector3(28,22,30),Vector3(11,37,-17),38.)
	await cranes()
	quit()

func cranes() -> void:
	await photo("derrick",Vector3(-49,48,119),Vector3(-62.885,44.9,97.11),40.)
	await photo("tackle",Vector3(-50,44.1,102.8),Vector3(-54,42.8,97.11),57.)
	await photo("hoist",Vector3(-50.2,41,105.7),Vector3(-54,43.3,98.16),58.)
	await photo("hook",Vector3(-52.8,39.57,100.3),Vector3(-53.965,38.59,98.16),46.)
	await photo("cable",Vector3(-52.64,48.68,100.37),Vector3(-54.42,47.18,98.16),46.)

func sample_frames() -> void:
	for i in 45: await RenderingServer.frame_post_draw
	var times := PackedFloat64Array()
	var t := Time.get_ticks_usec()
	for i in 180:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-t)*.001)
		t = now
	times.sort()
	print("Approach 180 frames ms median ",times[90]," p95 ",times[170])
