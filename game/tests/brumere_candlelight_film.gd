extends "res://tests/brumere_interiors_film.gd"
## A continuous approach to each entrance, with live door motion.
## --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy
func run() -> void:
	output_dir=ARCHIVE+"candlelight/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await take(6,Vector3(.76,3.61,146.31),Vector3(.08,3.39,145.07),Vector3(0,3.49,141),Vector3(0,3.26,140),63.,"minster")
	await take(5,Vector3(.73,3.514,137.09),Vector3(-.11,3.111,136.65),Vector3(-.14,4.378,142),Vector3(0,3.26,141),67.,"minster")
	await take(5,Vector3(10.05,3.498,155.27),Vector3(10.949,3.427,156.586),Vector3(11.797,3.083,156.206),Vector3(11.637,3.157,156.19),54.)
	await take(4,Vector3(11.043,3.262,155.623),Vector3(11.166,3.201,155.782),Vector3(11.66,3.101,156.093),Vector3(11.656,3.051,156.085),30.)
	await take(3,Vector3(-9.789,4.317,162.185),Vector3(-10.444,4.337,163.497),Vector3(-11.416,4.155,163.272),Vector3(-11.46,4.217,163.307),49.)
	await take(5,Vector3(.482,3.144,156.04),Vector3(.962,2.75,155.621),Vector3(1.766,2.606,155.285),Vector3(1.774,2.69,155.106),56.)
	await take(4,Vector3(-.997,3.23,149.589),Vector3(-.711,3.677,151.531),Vector3(2.335,2.91,152.187),Vector3(.19,6.933,170),65.)
	await take(3,Vector3(54.282,1.556,96.741),Vector3(53.352,1.364,96.43),Vector3(50.1,1.36,96.81),Vector3(50.1,1.28,96.81),58.,"shop")
	await take(3,Vector3(-54.183,1.41,93.621),Vector3(-54.622,1.079,92.61),Vector3(-56.307,.812,92.129),Vector3(-56.204,.882,92.478),47.)
	await take(4,Vector3(-55.552,1.398,91.64),Vector3(-55.719,1.312,91.34),Vector3(-56.135,1.21,91.182),Vector3(-56.143,1.206,91.153),41.)
	await take(3,Vector3(-53.425,1.488,93.467),Vector3(-53.994,1.6,93.789),Vector3(-54.329,1.398,89.798),Vector3(-55.859,1.17,91.313),63.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit(int(frames!=1350))
