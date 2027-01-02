extends "res://tests/brumere_drive_film.gd"
## Run at 30 fixed ticks per second. Close passes use the real world lights.
func run() -> void:
	output_dir=ARCHIVE+"ironwork/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.024
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(4,Vector3(10.53,1.57,83.62),Vector3(11.28,1.35,81.94),Vector3(12.17,1.21,78.7),Vector3(12.47,1.1,79.71),48.)
	await shot(4,Vector3(11.79,1.3,80.8),Vector3(12.03,1.23,80.06),Vector3(12.5,1.09,80.56),Vector3(12.5,1.07,80.29),42.)
	await shot(3,Vector3(11.69,.45,80.98),Vector3(11.86,.436,80.38),Vector3(12.5,.293,80.54),Vector3(12.5,.29,80.28),42.)
	await shot(4,Vector3(46.05,5.52,52.11),Vector3(47.06,5.34,54.96),Vector3(48.4,5.12,55.1),Vector3(48.4,5.03,56.76),46.)
	await start_fixture(5)
	await shot(4,Vector3(2.52,1.42,6.45),Vector3(1.88,1.31,6.24),Vector3(2.21,1.06,5.67),Vector3(1.94,1.09,5.67),47.)
	await shot(3,Vector3(1.6,1.84,10.51),Vector3(-.7,2.4,12.6),Vector3(6.84,.9,6.66),Vector3(7.41,1.21,5.8),46.)
	await start_fixture(8)
	await shot(4,Vector3(4.53,1.48,25.05),Vector3(4.52,1.24,24.02),Vector3(5.31,1.12,24.44),Vector3(5.31,1.02,24.08),43.)
	await shot(4,Vector3(2.67,1.56,26.55),Vector3(2.83,1.54,23.72),Vector3(5.31,.86,22.84),Vector3(4.18,1.64,16.35),52.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit()

# Match the survey's bridge centreline and the pier's independent datum.
func shot(seconds:int,from:Vector3,to:Vector3,first:Vector3,last:Vector3,angle:float) -> void:
	var offset:=Vector3.ZERO
	if world.stop==5: offset.z=-5.
	if world.stop==8: offset.y=world.walker.position.y-world.atlas.grade(Atlas.PIER.y)
	await super.shot(seconds,from+offset,to+offset,first+offset,last+offset,angle)
