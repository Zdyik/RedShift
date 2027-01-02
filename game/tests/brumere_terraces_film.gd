extends "res://tests/brumere_drive_film.gd"
## Thirty seconds of in-engine motion from the rain-wet arcade to the broken skyline.
## --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy
func run() -> void:
	output_dir=ARCHIVE+"terraces/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(4,Vector3(19,12,102),Vector3(24,14.3,97),Vector3(54,15.3,79),Vector3(53,15.9,76),54.)
	await shot(3,Vector3(94,2.38,119),Vector3(89,2.02,119.47),Vector3(78,6.,109),Vector3(79,5.,109),55.)
	await shot(5,Vector3(42.7,1.77,77.62),Vector3(51.21,1.77,79.75),Vector3(50,4.21,79.07),Vector3(63,2.93,79.64),63.)
	await shot(3,Vector3(53.1,1.75,79.76),Vector3(59.29,1.75,79.37),Vector3(69,3.14,80.35),Vector3(74,2.67,81.03),61.)
	await shot(4,Vector3(39,33.36,71),Vector3(41,35.87,78),Vector3(50,33.94,92),Vector3(50,35.1,94),46.)
	await shot(3,Vector3(46,45.87,90),Vector3(46.6,45.41,86.3),Vector3(61,41.5,75),Vector3(61,41.4,71),42.)
	await shot(4,Vector3(41.5,40.7,101.5),Vector3(42,39.5,96),Vector3(55,37,65),Vector3(50,35.2,61),39.)
	await shot(4,Vector3(32.3,47,111),Vector3(28,49,119),Vector3(67,34,78),Vector3(68,31,78),50.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit(int(frames!=900))
