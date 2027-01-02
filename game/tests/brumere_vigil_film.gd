extends "res://tests/brumere_drive_film.gd"
## Thirty seconds of in-engine motion from the iron gates to the roof lanterns.
## --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy
func run() -> void:
	output_dir=ARCHIVE+"vigil/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(4,Vector3(-3.23,1.67,118.27),Vector3(-.52,1.67,122.61),Vector3(0,7.14,139.84),Vector3(0,5.16,139.86),54.)
	await shot(4,Vector3(.38,1.58,132.86),Vector3(1.04,1.49,132.16),Vector3(4.07,1.65,130.69),Vector3(3.31,1.49,131.37),54.)
	await shot(4,Vector3(.51,1.73,126.5),Vector3(-.4,1.78,131.83),Vector3(0,4.33,140.2),Vector3(0,7.34,141),58.)
	await shot(4,Vector3(-10.4,2.89,132.48),Vector3(-7.29,3.6,133.72),Vector3(-2.63,6.14,140.12),Vector3(-3.22,6.05,139.77),54.)
	await shot(4,Vector3(8.56,3.8,134.42),Vector3(6.53,4.47,134.97),Vector3(4.31,5.72,139.92),Vector3(4.87,5.82,139.76),52.)
	await shot(3,Vector3(6.9,21.43,125.5),Vector3(3.17,23.8,124.51),Vector3(0,20.7,141),Vector3(0,22.51,141),53.)
	await shot(3,Vector3(-58.8,42.85,165.1),Vector3(-60.2,42.56,163.17),Vector3(-54.1,40.2,172.9),Vector3(-53.3,39.41,173.34),43.)
	await shot(4,Vector3(-46,40,137),Vector3(-41,41.23,131),Vector3(-65,35,187),Vector3(-68,33,188),41.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit(int(frames!=900))
