extends "res://tests/brumere_drive_film.gd"
## Silent continuous ticks within each shot. No retiming or postprocessing.
func run() -> void:
	output_dir = ARCHIVE+"industrial/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream = FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	root.add_child(lens)
	lens.near=.041
	lens.far=4500.
	await start_fixture(0)
	await shot(4,Vector3(36.7,1.84,163),Vector3(38.9,1.88,151),Vector3(49,11,98),Vector3(48,10,92),48.)
	world.walker.position=Vector3(116.-world.offset.x,46.,9.-world.offset.y)
	world._physics_process(0.)
	world._stream(2000000)
	position_engine(34.)
	await shot(5,Vector3(180,14.,3.1),Vector3(146,9.,4.1),Vector3(10,9.1,0),Vector3(21,8.,0),41.)
	await shot(5,Vector3(100,2.36,18.6),Vector3(105,2.43,15.37),Vector3(61,6.16,3.),Vector3(104,2.87,2.4),48.)
	await shot(4,Vector3(110,1.34,6.1),Vector3(104,1.46,6.05),Vector3(99,2.34,2.4),Vector3(98,2.02,2.4),46.)
	await shot(3,Vector3(142,1.46,-10.41),Vector3(138.6,1.6,-10.1),Vector3(136,1.09,-14),Vector3(136,1.02,-14),46.)
	await start_fixture(6)
	await shot(4,Vector3(28,2.55,-6.6),Vector3(32,3.6,-5.1),Vector3(37,4.83,9.),Vector3(37,5.,9.),44.)
	await start_fixture(5)
	position_engine(-46.)
	await shot(6,Vector3(63,-10,59),Vector3(47,-6,62),Vector3(-11,-8,-5),Vector3(16,-6,-5),33.)
	stream.close()
	print("Recorded ",frames," frames")
	quit()

func position_engine(distance_m: float) -> void:
	world.traffic.chainage[0]=world.atlas.closest(world.atlas.stops[world.stop]).y+distance_m
	world.traffic.pace[0]=7. if world.stop==0 else 19.
	world.traffic.advance(world.at(),0.)
