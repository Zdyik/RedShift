extends "res://tests/brumere_drive_film.gd"
## Thirty seconds of in-engine motion across the station square and cathedral close.
## --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy
func run() -> void:
	output_dir=ARCHIVE+"minster/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(5,Vector3(-7.51,1.78,60.),Vector3(-4.42,1.78,65.51),Vector3(0,31.,146),Vector3(0,32.,146),54.)
	await shot(4,Vector3(26.79,1.47,126.94),Vector3(23.34,1.55,126.76),Vector3(21.41,1.43,129.91),Vector3(19.69,1.61,129.34),48.)
	await shot(4,Vector3(4.79,1.78,126.38),Vector3(1.78,1.84,130.42),Vector3(0,7.6,141),Vector3(0,8.83,141),58.)
	await shot(4,Vector3(7.9,17.93,124.),Vector3(3.21,21.39,126.71),Vector3(0,20.54,141),Vector3(0,22.03,141),52.)
	await shot(4,Vector3(30.26,36.81,121.55),Vector3(37.98,38.49,118.32),Vector3(68,29,84),Vector3(65,30,81),44.)
	await shot(4,Vector3(33.66,44.8,122),Vector3(26.77,49.43,124),Vector3(14,44,145),Vector3(12,49.83,146),48.)
	await shot(5,Vector3(-38,27,91),Vector3(-47,32,77),Vector3(2,37.2,152),Vector3(1,34,152),63.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit(int(frames!=900))
