extends "res://tests/brumere_ironwork.gd"
## Match the architectural and ironwork surveys. All shots are raw game frames.
func run() -> void:
	var opts:=OS.get_cmdline_user_args()
	var stage:="before" if "baseline" in opts else "after"
	if "quality=low" in opts: stage="low"
	output_dir=ARCHIVE+"overcast/"+stage+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	print("Brumere front ",world.sky.weather_cycle.front)
	await photo("avenue",Vector3(39,1.75,135),Vector3(54,12,84),47.)
	await photo("street",Vector3(36.7,1.8,163),Vector3(49,11,98),48.)
	await photo("passage",Vector3(41,1.76,116),Vector3(108,6.,122),56.)
	await photo("kerb",Vector3(42,1.3,89),Vector3(49,3.7,71),54.)
	await photo("arcade",Vector3(59,1.74,116.9),Vector3(46.,2.74,108.),53.)
	await photo("terrace",Vector3(40.53,1.65,75.65),Vector3(48.62,5.37,48.5),51.)
	await photo("lamps",Vector3(41,.78,156),Vector3(49,2.83,113),50.)
	await photo("arch",Vector3(2.3,1.79,47),Vector3(0,11.8,21),57.)
	await photo("gate",Vector3(-6,1.7,41),Vector3(0,10,22),51.)
	await photo("steps",Vector3(0,1.82,76),Vector3(0,21,0),58.)
	await photo("roof",Vector3(35,22,149),Vector3(5,43,-6),41.)
	await photo("canopy",Vector3(13,1.74,7.5),Vector3(-25,6.,7.4),51.)
	await photo("watch",Vector3(7.4,1.87,30.24),Vector3(9.717,3.48,25.75),47.)
	await photo("return",Vector3(19.92,1.71,89.6),Vector3(7.6,1.47,72.9),53.)
	await square()
	if "quick" not in opts: await sample_frames()
	await balconies()
	await photo("box",Vector3(46.7,5.64,53.48),Vector3(48.47,5.18,53.56),44.)
	await garden()
	if "quick" not in opts:
		for i in range(1,5):
			await start_fixture(i)
			var name:=str(Atlas.NAMES[i]).to_lower()
			await photo(name,Vector3(15,2,98),Vector3(0,21,-7),54.)
			await photo(name+"_street",Vector3(39,1.82,136),Vector3(56,14,78),51.)
		await start_fixture(5)
		await bridge()
		await start_fixture(8)
		await pier()
	world.queue_free()
	for i in 3: await process_frame
	quit()
