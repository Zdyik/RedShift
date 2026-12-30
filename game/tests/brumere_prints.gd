extends "res://tests/brumere_views.gd"
## Visit the actual displays after streaming. Leave earlier audits untouched.
const Notices = preload("res://worlds/brumere/notices.gd")
var failed := 0

func run() -> void:
	output_dir = ARCHIVE+"prints/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	if not RenderingServer.get_rendering_device():
		printerr("A rendering device is required for the print review.")
		quit(1)
		return
	for city in 5:
		var editions := {}
		for board in 6:
			for slot in 4:
				var id := Notices.bill(city,board,slot)
				editions[id] = true
				if id<0 or id>=Notices.BILLS.size()*3: failed += 1
		if editions.size()!=24 or Notices.bill(city,0,0)!=city*3: failed += 1
		print(Atlas.NAMES[city]," distinct posters ",editions.size())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .041
	root.add_child(lens)
	await start_fixture(0)
	await photo("bill",Vector3(-7.42,1.7,64.3),Vector3(-9.32,1.68,61.4),47.)
	await photo("bill_reverse",Vector3(-10.42,1.7,58.4),Vector3(-9.25,1.8,61.4),44.)
	await photo("banner",Vector3(-9.,1.7,80.),Vector3(-10.37,2.7,76.),50.)
	await photo("wing",Vector3(12.4,1.6,33.3),Vector3(12.87,2.65,29.),47.)
	await photo("platform_ad",Vector3(-12.6,2.32,5.45),Vector3(-14.,3.49,10.7),56.)
	await photo("north_bill",Vector3(26.,1.79,-7.68),Vector3(25.2,1.87,-10.72),44.)
	await photo("clock",Vector3(9.,34.,18.),Vector3(0,40.,-14.),35.)
	await photo("fascia",Vector3(44.5,2.8,97.35),Vector3(49.7,3.44,98.15),42.)
	await photo("trade",Vector3(62.,2.4,35.8),Vector3(62.3,3.48,30.46),42.)
	await photo("awning",Vector3(44.4,4.6,98.67),Vector3(48.9,2.64,97.84),43.)
	await photo("apothecary",Vector3(59.48,1.55,32.37),Vector3(59.15,1.37,30.47),48.)
	await photo("books",Vector3(112.66,1.5,100.95),Vector3(111.,1.36,101.38),51.)
	await photo("evening_paper",Vector3(48.72,1.57,95.98),Vector3(46.84,.78,96.42),47.)
	await photo("teashop",Vector3(47.97,1.6,95.28),Vector3(49.78,1.36,94.81),49.)
	await photo("glazier",Vector3(47.55,1.58,99.7),Vector3(49.93,1.26,101.34),53.)
	await photo("telegraph",Vector3(31.98,1.57,143.34),Vector3(30.22,1.32,143.78),50.)
	await photo("hardware",Vector3(47.12,1.7,97.8),Vector3(49.93,1.54,98.09),62.)
	await photo("booking",Vector3(-22.42,1.79,60.93),Vector3(-23.,1.65,59.09),47.)
	await photo("platen",Vector3(-23.07,1.71,59.98),Vector3(-23.48,1.65,59.19),43.)
	await photo("brass",Vector3(-23.56,1.57,59.98),Vector3(-23.89,1.39,59.33),40.)
	if "short" not in OS.get_cmdline_user_args():
		for i in range(1,5):
			await start_fixture(i)
			var at := Vector3(-10.52,1.8,59.18) if i==3 else Vector3(-9.25,1.8,61.4)
			await photo("poster_%d"%i,at+Vector3(1.25,-.07,2.95),at,44.)
			await photo("cloth_%d"%i,Vector3(16.,1.88,83.4),Vector3(16.17,2.71,79.),46.)
			await photo("window_%d"%i,Vector3(-22.42,1.79,60.93),Vector3(-23.,1.65,59.09),47.)
		await photo("post",Vector3(22.45,1.77,60.91),Vector3(23.,1.63,59.05),48.)
	print("BRUMERE PRINTS ",failed," failures")
	quit(1 if failed else 0)
