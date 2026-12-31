extends "res://tests/vesper_meridian_drive.gd"
## Seven continuous moves through live production geometry. 30 Hz playback.
func _run():
	if not OS.get_cmdline_user_args().has("review"):
		cam.free()
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/verge_take/")
	DirAccess.make_dir_recursive_absolute(output)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	city.visits.get_parent().hide()
	p.actor.hide()
	city.add_child(cam)
	cam.near=.034
	cam.far=1500.
	cam.make_current()
	_look(Vector3(216.,.13,214.),0.,0.)
	await _settle()
	await _tilt(Vector3(257.,24.18,188.66),Vector3(265.,24.12,188.79),Vector3(267.,23.41,187.31),Vector3(273.,23.55,187.51),51.,124)
	await _tilt(Vector3(228.,7.51,203.35),Vector3(237.,6.98,202.67),Vector3(239.,6.,199.7),Vector3(251.,4.6,199.79),42.,106)
	await _tilt(Vector3(263.5,24.14,185.32),Vector3(269.,24.29,185.88),Vector3(268.,23.94,186.95),Vector3(272.,23.81,187.),43.,112)
	_look(Vector3(288.,.12,285.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(267.,63.,298.),Vector3(264.,64.5,289.),Vector3(290.,63.,287.),Vector3(286.,61.,290.),51.,140)
	_look(Vector3(6.,.12,55.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(31.,13.72,11.),Vector3(40.,15.28,8.),Vector3(51.,17.23,1.88),Vector3(49.,17.11,2.),46.,108)
	city.arrive(Plan.STOPS[5])
	await _settle()
	_look(Vector3(6.,.12,55.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(5.42,1.72,45.2),Vector3(6.27,1.72,54.47),Vector3(9.48,4.37,65.),Vector3(9.48,9.,59.),66.,122)
	await _tilt(Vector3(6.48,6.76,67.84),Vector3(6.12,7.85,61.85),Vector3(9.48,8.14,52.2),Vector3(9.48,8.67,55.76),56.,149)
	city.queue_free()
	for j in 10:await process_frame
	print("SEQUENCE ",count)
	quit()
