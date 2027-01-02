extends "res://tests/brumere_drive_film.gd"
## Thirty seconds of in-engine motion from the station shops to the minster.
## --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy
func run() -> void:
	output_dir=ARCHIVE+"lanes/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(4,Vector3(19,12,102),Vector3(25,11,96),Vector3(54,15.3,79),Vector3(53,15.9,76),54.)
	await shot(4,Vector3(43.8,1.78,90.42),Vector3(45.34,1.72,85.56),Vector3(50.8,2.66,86.8),Vector3(50.1,1.95,83.64),55.)
	await shot(4,Vector3(43.52,1.74,79.76),Vector3(51.71,1.77,79.64),Vector3(53,4.24,79.1),Vector3(63,3.28,79.88),64.)
	await shot(3,Vector3(94,2.34,119),Vector3(89,1.98,119.4),Vector3(78,6,109),Vector3(79,4.25,109),55.)
	await shot(4,Vector3(-40,1.53,117),Vector3(-39.9,1.65,130),Vector3(-40,1.3,178),Vector3(-40,4.8,188),44.)
	await shot(4,Vector3(36,1.8,110),Vector3(29.8,1.88,113),Vector3(0,22,149),Vector3(0,23,150),68.)
	await shot(4,Vector3(-10.4,2.89,132.48),Vector3(-6.25,2.48,131.12),Vector3(-2.63,6.14,140.12),Vector3(.21,9.08,140),59.)
	await shot(3,Vector3(9.6,18.29,125),Vector3(5.34,21.59,121),Vector3(0,20,141),Vector3(0,21.4,141),52.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit(int(frames!=900))
