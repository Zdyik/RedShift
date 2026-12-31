extends "res://tests/vesper_meridian_drive.gd"
## Camera paths use the production scene, streaming and traffic. Record
## at 30 Hz, then play the numbered frames at the same rate.
func _run():
	if not OS.get_cmdline_user_args().has("review"):
		cam.free()
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/soffit_take/")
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
	cam.near=.042
	cam.far=1500.
	_look(Vector3(217.,.123,213.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(204.4,1.67,200.2),Vector3(204.4,1.67,193.5),Vector3(196.,4.6,192.),Vector3(200.3,5.7,191.),63.,135)
	await _tilt(Vector3(185.,1.67,189.),Vector3(187.5,1.67,194.3),Vector3(191.,5.6,191.),Vector3(192.,5.4,194.),70.,110)
	await _tilt(Vector3(215.,11.,206.),Vector3(225.,13.,204.),Vector3(242.,20.8,194.),Vector3(235.,20.,193.),49.,131)
	await _tilt(Vector3(259.,23.68,183.2),Vector3(270.,23.42,184.5),Vector3(271.,22.65,187.),Vector3(282.,22.15,187.),43.,114)
	await _tilt(Vector3(259.,24.23,188.52),Vector3(271.,24.23,188.56),Vector3(268.,23.36,187.91),Vector3(282.,23.65,188.65),54.,110)
	await _tilt(Vector3(208.,1.7,211.),Vector3(211.,1.7,218.),Vector3(222.,32.,215.),Vector3(233.,31.,226.),67.,123)
	_look(Vector3(309.,.12,281.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(315.,29.,289.),Vector3(308.,31.,282.),Vector3(286.,54.,291.),Vector3(288.,54.,294.),49.,105)
	city.queue_free()
	for j in 10:await process_frame
	print("SEQUENCE ",count)
	quit()
