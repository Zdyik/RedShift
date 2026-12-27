extends "res://tests/brumere_views.gd"
## Inspect at traveller eye level, in each real streamed sector.
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .045
	root.add_child(lens)
	if audit_forms and "train" in OS.get_cmdline_user_args():
		await start_fixture(5)
		lens.near = .12
		world.traffic.chainage[0] = world.atlas.closest(world.atlas.stops[5]).y
		await photo("express",Vector3(14,3.7,14),Vector3(0,2.4,2.4),56.)
		lens.near = .045
		await footplate()
		quit()
		return
	await start_fixture(0)
	await photo("booking",Vector3(-22.42,1.79,60.93),Vector3(-23,1.65,59.09),47.)
	await photo("booking_wide",Vector3(-22.42,1.79,60.93),Vector3(-23,1.755,59.09),51.)
	await photo("driver",Vector3(-28.83,2.08,65.03),Vector3(-29.92,1.6,64.19),44.)
	await photo("driver_wide",Vector3(-28.83,2.08,65.03),Vector3(-29.92,1.66,64.19),48.)
	await photo("cargo",Vector3(28.05,1.75,86.4),Vector3(29.87,1.45,86.92),54.)
	await photo("boiler",Vector3(-28.98,1.82,69.54),Vector3(-30,1.57,67.91),48.)
	await photo("paving",Vector3(2.4,1.67,69.7),Vector3(-.1,.06,65.5),53.)
	await photo("teashop",Vector3(47.97,1.6,95.28),Vector3(49.78,1.36,94.81),49.)
	await photo("pendulum",Vector3(-32.40,1.55,141.24),Vector3(-30.24,1.36,140.56),49.)
	await photo("ironmonger",Vector3(-48.42,1.55,100.92),Vector3(-50.52,1.34,101.45),48.)
	await photo("apothecary",Vector3(59.48,1.55,32.37),Vector3(59.15,1.37,30.47),48.)
	await photo("books",Vector3(112.66,1.5,100.95),Vector3(111.0,1.36,101.38),51.)
	await photo("postbox",Vector3(110.92,1.33,54.34),Vector3(112.93,1.01,53.96),51.)
	await photo("evening_paper",Vector3(48.72,1.57,95.98),Vector3(46.84,.78,96.42),47.)
	await photo("hardware",Vector3(47.12,1.7,97.80),Vector3(49.93,1.54,98.09),62.)
	await photo("telegraph",Vector3(31.98,1.57,143.34),Vector3(30.22,1.32,143.78),50.)
	await photo("gasworks",Vector3(-8.42,1.21,77.79),Vector3(-9,.87,76.31),41.)
	await photo("drain",Vector3(10.75,1.52,78.98),Vector3(12.02,.12,77.4),48.)
	if "short" in OS.get_cmdline_user_args():
		quit()
		return
	await start_fixture(1)
	await photo("pressure",Vector3(5.32,1.76,54.14),Vector3(7.11,1.85,53.21),49.)
	await photo("pressure_wide",Vector3(5.32,1.76,54.14),Vector3(7.11,1.985,53.45),51.)
	await start_fixture(2)
	await photo("tea",Vector3(-23.44,1.78,94.10),Vector3(-23,1.61,95.92),47.)
	await photo("tea_wide",Vector3(-23.44,1.78,94.10),Vector3(-23.07,1.715,95.92),54.)
	await start_fixture(3)
	await photo("cases",Vector3(14.72,1.85,-7.62),Vector3(14,1.02,-9.59),47.)
	await photo("cases_wide",Vector3(14.72,1.85,-7.62),Vector3(14,1.24,-9.59),51.)
	await start_fixture(4)
	await photo("post",Vector3(22.45,1.77,60.91),Vector3(23,1.63,59.05),48.)
	await photo("post_wide",Vector3(22.45,1.77,60.91),Vector3(23,1.735,59.05),51.)
	await start_fixture(6)
	await photo("switchboard",Vector3(37.37,1.86,2.86),Vector3(35.65,1.28,5.46),49.)
	await start_fixture(8)
	await photo("ledger",Vector3(-1.98,2.20,31.19),Vector3(-3.77,1.44,31.68),45.)
	await photo("hawser",Vector3(.41,1.88,71.53),Vector3(3.42,1.04,73.23),54.)
	await photo("inlet",Vector3(4.5,1.7,32.),Vector3(5.5,-3.9,39.),58.)
	await photo("tideline",Vector3(8.2,-2.53,32.2),Vector3(4.61,-3.76,36.),54.)
	await start_fixture(5)
	await footplate()
	quit()

func footplate() -> void:
	world.traffic.chainage[0] = world.atlas.closest(world.atlas.stops[5]).y
	world.traffic.advance(world.at(),0.)
	world.set_process(false)
	world.walker.visible = false
	world.overlay.visible = false
	var engine: Transform3D = world.traffic.fleet[0].cars[0].global_transform
	lens.position = engine*Vector3(4.14,1.90,-4.7)
	lens.look_at(engine*Vector3(1.14,2.5,-3.89))
	lens.fov = 48.
	lens.current = true
	world.fixtures.tick_scene(world,lens,.3,world.sky.quality)
	await grab("footplate",lens.position.distance_to(engine*Vector3(1.14,2.5,-3.89)))
