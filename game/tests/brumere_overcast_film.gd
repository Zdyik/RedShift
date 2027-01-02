extends "res://tests/brumere_iron_film.gd"
## Thirty seconds of in-engine motion under a single passing front.
## --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy
func run() -> void:
	output_dir=ARCHIVE+"overcast/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(5,Vector3(39.6,1.73,77.6),Vector3(41.79,1.71,71.83),Vector3(48.4,5.26,48.5),Vector3(49.3,4.04,50.42),51.)
	await shot(4,Vector3(58.1,1.65,116.7),Vector3(53.37,1.73,116.2),Vector3(46,2.74,108),Vector3(46.6,2.9,108.72),51.)
	await shot(4,Vector3(45.67,5.72,51.93),Vector3(46.86,5.39,53.96),Vector3(48.47,5.11,55.69),Vector3(48.46,5.07,53.97),47.)
	await shot(4,Vector3(11.12,1.52,83.46),Vector3(11.69,1.45,81.18),Vector3(12.56,.9,78.79),Vector3(12.5,1.04,80.37),46.)
	await shot(5,Vector3(-6.4,1.78,85.9),Vector3(-3.42,1.74,80.43),Vector3(.62,21.,-9.),Vector3(.6,22.64,-7.),54.)
	# Move the observer to the garden as well as the lens. This selects
	# the same street stock and exposure that a walking player receives.
	var park:=Vector3(80,0,160)
	world.walker.position=park+Vector3(5.-world.offset.x,world.atlas.grade(160.)+.13,19.-world.offset.y)
	world._physics_process(0.)
	world._stream(2000000)
	await shot(4,park+Vector3(5.41,1.7,29.62),park+Vector3(10.16,1.62,29.49),park+Vector3(17,1.47,26.45),park+Vector3(16,1.41,26.85),52.)
	await shot(4,park+Vector3(9.17,1.62,28.81),park+Vector3(10.87,1.54,28.29),park+Vector3(10.22,1.5,27.07),park+Vector3(11.44,1.48,27.02),46.)
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit(int(frames!=900))
