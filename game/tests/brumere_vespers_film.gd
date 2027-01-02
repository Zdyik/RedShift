extends "res://tests/brumere_drive_film.gd"
## Render the live station without the interface. Use --fixed-fps 30.
func run() -> void:
	output_dir = ARCHIVE+"vespers/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream = FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.05
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(5,Vector3(-2.3,1.75,86),Vector3(.4,1.84,70),Vector3(0,23,0),Vector3(0,22,0),55.)
	await shot(4,Vector3(6.5,2.15,31.19),Vector3(8.44,2.88,29.35),Vector3(9.7,3.55,25.65),Vector3(9.7,4.17,25.88),43.)
	await shot(4,Vector3(40.5,1.91,116.2),Vector3(43.2,2.72,113.21),Vector3(49.4,4.21,110.5),Vector3(49.22,5.44,110.7),49.)
	await shot(5,Vector3(13,1.77,7.46),Vector3(3.7,1.77,7.46),Vector3(-25,6.,7.3),Vector3(-24,8.2,6.1),54.)
	await shot(4,Vector3(-15,16,37),Vector3(-8,19,34),Vector3(-3,18,23),Vector3(0,20.7,23),43.)
	await shot(5,Vector3(-36,38,45),Vector3(-22,45,47),Vector3(0,39,-11),Vector3(0,50,-12),37.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	await process_frame
	await process_frame
	quit()
