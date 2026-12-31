extends "res://tests/brumere_views.gd"
## Matched cameras for the station, shops, mail, printed sheets and clock tower.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "moulds" in args:
		var shop = preload("res://worlds/brumere/rail_type.gd")
		var failures := 0
		var checked := 0
		for face: Font in [shop.ROMAN,shop.BOOK,shop.TITLE,shop.STAMP,shop.ITALIC]:
			for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789./•&abcdefghijklmnopqrstuvwxyz":
				var mesh: TextMesh = shop.mould(c,face,face!=shop.STAMP)
				checked += 1
				if not face.has_char(c.unicode_at(0)) or mesh.get_aabb().size.x<=0.:
					printerr("FAIL missing ",c," in ",face.resource_path)
					failures += 1
		lens.free()
		print("BRUMERE TYPE MOULDS ",checked," punches, ",failures," failures")
		quit(1 if failures>0 else 0)
		return
	var folder := "before" if "baseline" in args else "after"
	var series := "lettering/final" if "lettering" in args else "type"
	output_dir = "res://../qa/evidence/"+series+"/brumere/"+folder+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	if not RenderingServer.get_rendering_device():
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .041
	root.add_child(lens)
	if "coast" in args:
		await shore()
		quit()
		return
	await start_fixture(0)
	world._toggle_map()
	world.overlay.mark(1)
	await grab("map")
	world._toggle_map()
	await photo("portal",Vector3(6.4,5.61,37.3),Vector3(0.,8.,23.6),40.)
	await photo("platform",Vector3(-7.5,4.12,12.7),Vector3(-10.,5.6,8.),37.)
	await photo("clock",Vector3(9.,34.,18.),Vector3(0,40.,-14.),35.)
	await photo("fascia",Vector3(44.5,2.8,97.35),Vector3(49.7,3.44,98.15),42.)
	await photo("trade",Vector3(62.,2.4,35.8),Vector3(62.3,3.48,30.46),42.)
	await photo("bill",Vector3(-7.42,1.7,64.3),Vector3(-9.32,1.68,61.4),47.)
	await photo("booking",Vector3(-22.42,1.79,60.93),Vector3(-23.,1.65,59.09),47.)
	await photo("timetable",Vector3(-22.6,1.893,59.446),Vector3(-22.605,1.291,59.218),42.)
	await photo("kiosk",Vector3(-19.82,2.41,65.16),Vector3(-23.,3.66,59.43),37.)
	await photo("destination",Vector3(-21.817,1.631,59.63),Vector3(-22.03,1.505,58.998),43.)
	await photo("platen",Vector3(-23.07,1.71,59.98),Vector3(-23.48,1.65,59.19),43.)
	await photo("brass",Vector3(-23.56,1.57,59.98),Vector3(-23.89,1.39,59.33),40.)
	await photo("baggage",Vector3(-17.12,1.404,68.12),Vector3(-17.61,1.172,67.28),39.)
	await photo("pharmacy",Vector3(59.48,1.55,32.37),Vector3(59.15,1.37,30.47),48.)
	await photo("tea",Vector3(47.97,1.6,95.28),Vector3(49.78,1.36,94.81),49.)
	if "quick" not in args:
		await start_fixture(6)
		await photo("signal",Vector3(23.5,3.21,6.4),Vector3(30.485,4.45,9.),46.)
		await shore()
	print("BRUMERE TYPE complete")
	quit()

func shore() -> void:
	await start_fixture(8)
	await photo("coast",Vector3(-1.7,2.78,100.6),Vector3(0,4.536,106.35),32.)
