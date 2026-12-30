extends "res://tests/brumere_views.gd"
## Low raking angles and arm's-length details. No exposure or light overrides.
func run() -> void:
	if not RenderingServer.get_rendering_device():
		quit(1)
		return
	if not audit_forms: output_dir = ARCHIVE+"craft/"
	if "archive" in OS.get_cmdline_user_args(): output_dir += "reference/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .028
	root.add_child(lens)
	await start_fixture(0)
	await photo("brass",Vector3(-23.56,1.57,59.98),Vector3(-23.89,1.39,59.33),40.)
	await photo("file",Vector3(-22.78,2.01,59.53),Vector3(-22.52,1.91,58.52),41.)
	await photo("platen",Vector3(-23.07,1.71,59.98),Vector3(-23.48,1.65,59.19),43.)
	await photo("sill",Vector3(-22.15,1.54,60.21),Vector3(-23.12,1.27,59.47),41.)
	await photo("bench",Vector3(26.49,1.39,51.65),Vector3(27.84,.81,49.99),46.)
	await photo("bench_end",Vector3(26.26,1.09,50.87),Vector3(26.9,.79,49.88),36.)
	await photo("axle",Vector3(-28.04,.72,64.08),Vector3(-29.7,.71,64.74),44.)
	await photo("skin",Vector3(-29.29,1.54,69.33),Vector3(-29.93,1.6,68.12),43.)
	await photo("badge",Vector3(-29.56,1.98,64.81),Vector3(-29.99,1.58,64.12),47.)
	await photo("rail",Vector3(28.48,1.62,86.37),Vector3(29.02,1.46,87.12),47.)
	await photo("rim",Vector3(48.62,1.55,97.13),Vector3(49.76,1.31,97.82),39.)
	await photo("flank",Vector3(-16.26,1.35,68.96),Vector3(-17.98,.831,67.3),44.)
	if "short" not in OS.get_cmdline_user_args():
		for distance: float in [11.,14.,17.]:
			await photo("seat_%d"%int(distance),Vector3(28.,1.54,50.+distance),Vector3(28.,.84,50.),12.)
		await start_fixture(2)
		await photo("tea_rim",Vector3(-22.85,1.91,95.12),Vector3(-23.04,1.34,95.73),45.)
		await start_fixture(6)
		await photo("lever",Vector3(36.12,1.48,4.44),Vector3(35.66,1.23,5.32),42.)
		await photo("lever_base",Vector3(36.98,1.41,4.65),Vector3(36.78,1.04,5.31),47.)
	quit()
