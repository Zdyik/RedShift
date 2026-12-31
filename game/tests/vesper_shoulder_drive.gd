extends "res://tests/vesper_braid_drive.gd"
## Shoulder inspection at the road edge, split and emergency recess.
func _run():
	if not OS.get_cmdline_user_args().has("review"):
		cam.free()
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/shoulder_take/")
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
	cam.near=.038
	cam.far=1500.
	cam.make_current()
	_look(Vector3(216.,.13,214.),0.,0.)
	await _settle()
	await _tilt(Vector3(202.68,48.45,322.),Vector3(202.56,48.34,289.),Vector3(202.,46.87,305.),Vector3(202.55,46.87,270.),58.,90)
	await _crossover(120)
	await _tilt(Vector3(269.,33.72,197.6),Vector3(316.,31.82,198.18),Vector3(300.,29.74,196.4),Vector3(341.,29.78,198.),56.,90)
	_look(Vector3(202.,.13,864.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(199.,57.68,957.),Vector3(203.,49.3,865.),Vector3(204.,46.68,916.),Vector3(205.8,47.21,840.),54.,150)
	await _tilt(Vector3(205.,49.,868.),Vector3(205.9,49.1,855.),Vector3(207.,48.46,845.),Vector3(206.6,49.83,847.),51.,75)
	city.arrive(Vector2i(Plan.LIMIT-1,1))
	await _settle()
	_look(Vector3(165.,.11,3.),0.,0.)
	cam.make_current()
	await _settle()
	await _seawall(105)
	city.queue_free()
	for j in 10:await process_frame
	print("SEQUENCE ",count)
	quit()
