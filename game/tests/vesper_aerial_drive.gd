extends "res://tests/vesper_meridian_drive.gd"
## Continuous in-game broadcasts and traffic, recorded at 30 fps.
func _run():
	seed(83041)
	if not OS.get_cmdline_user_args().has("review"):
		cam.free()
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/span_take/")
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
	# Same six districts. Start at the roofline, then descend to the roads.
	await _tilt(Vector3(168.,344.,-163.),Vector3(111.,373.,-94.),Vector3(-38.,383.,-58.),Vector3(-14.,412.,-52.),51.,105)
	await _tilt(Vector3(14.,93.,-16.),Vector3(50.,77.,-66.),Vector3(99.,108.,-171.),Vector3(118.,87.,-196.),61.,96)
	await _tilt(Vector3(56.,68.,-108.),Vector3(115.,84.,-143.),Vector3(123.,80.,-204.),Vector3(135.,86.,-218.),52.,84)
	await _stop(1)
	await _tilt(Vector3(15.,241.,-14.),Vector3(72.,191.,-22.),Vector3(143.,192.,-261.),Vector3(147.,137.,-246.),54.,99)
	await _stop(3)
	await _tilt(Vector3(185.,53.,49.),Vector3(192.,59.,-27.),Vector3(139.,90.,-204.),Vector3(86.,92.,-189.),57.,96)
	await _stop(4)
	await _tilt(Vector3(44.,74.,-114.),Vector3(83.,86.,-118.),Vector3(203.,117.,-70.),Vector3(215.,115.,-40.),55.,93)
	await _stop(5)
	await _tilt(Vector3(3.,62.,-9.),Vector3(27.,96.,-34.),Vector3(76.,114.,-164.),Vector3(104.,124.,-171.),58.,96)
	await _stop(2)
	await _tilt(Vector3(146.,209.,-148.),Vector3(165.,227.,-103.),Vector3(22.,211.,-11.),Vector3(47.,210.,21.),63.,90)
	await _tilt(Vector3(13.,254.,4.),Vector3(38.,207.,-11.),Vector3(110.,220.,-225.),Vector3(115.,181.,-204.),60.,111)
	city.queue_free()
	for i in 10:await process_frame
	print("SEQUENCE ",count)
	quit()

func _stop(index:int) -> void:
	city.arrive(Plan.STOPS[index])
	await _settle()
	cam.make_current()
