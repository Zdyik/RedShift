extends "res://tests/brumere_drive_film.gd"
## Thirty seconds of in-engine motion at the street and minster thresholds.
## --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy
func run() -> void:
	output_dir=ARCHIVE+"footings/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(3,Vector3(43.88,1.33,163.41),Vector3(45.69,.872,161.14),Vector3(47.15,.77,159.93),Vector3(47.15,.46,159.98),50.)
	await shot(4,Vector3(45.91,.48,160.85),Vector3(46.45,.653,161.18),Vector3(47.15,.29,159.98),Vector3(47.15,.288,159.98),43.)
	await shot(4,Vector3(-48.67,.493,143.23),Vector3(-48.67,.562,144.82),Vector3(-49.7,.344,144.09),Vector3(-49.7,.405,144.09),48.)
	await shot(4,Vector3(-45.92,.923,146.04),Vector3(-46.28,1.08,146.58),Vector3(-46.95,.57,147.53),Vector3(-46.98,.686,147.11),45.)
	await shot(4,Vector3(53.37,.621,79.12),Vector3(56.41,.491,78.44),Vector3(55.06,.35,77.55),Vector3(58.7,.42,77.48),48.)
	await shot(4,Vector3(48.69,.841,81.7),Vector3(49.43,.535,80.78),Vector3(49.85,.238,82.02),Vector3(49.84,.31,82.02),51.)
	await shot(3,Vector3(1.31,.568,130.84),Vector3(1.99,.467,131.52),Vector3(2.52,.22,132.58),Vector3(2.51,.28,132.72),46.)
	await shot(4,Vector3(-.96,.57,131.47),Vector3(.35,1.61,132.51),Vector3(.94,.27,133.65),Vector3(0,5.64,140.21),55.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit(int(frames!=900))
