extends "res://tests/vesper_stack_drive.gd"
## Look up from the kerb, then pick up the next eastbound train. The
## running timetable, traffic signals, rain, crowds and player LODs stay on.
const Rail=preload("res://scripts/vesper/skyrail.gd")

func _run():
	if not OS.get_cmdline_user_args().has("review"):
		cam.free()
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/meridian_take/")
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
	cam.near=.045
	cam.far=1500.
	cam.make_current()
	_look(Vector3(209.,.128,212.),0.,0.)
	await _settle()
	await _tilt(Vector3(183.7,1.72,241.),Vector3(183.7,1.74,225.),Vector3(195.,6.,192.),Vector3(212.,18.,192.),61.,126)
	await _tilt(Vector3(207.,1.77,206.),Vector3(205.,1.74,218.),Vector3(247.,19.,247.),Vector3(247.,52.,247.),73.,111)
	await _tilt(Vector3(194.,43.,348.),Vector3(215.,47.,341.),Vector3(228.,32.,218.),Vector3(233.,38.,224.),46.,123)
	await _express_view()
	_look(Vector3(-884.,.13,271.),0.,0.)
	await _settle()
	await _await_train(-5,116.)
	await _tilt(Vector3(-781.,68.,356.),Vector3(-796.,71.,351.),Vector3(-868.,63.,278.),Vector3(-891.,62.,293.),52.,104)
	city.arrive(Plan.STOPS[2])
	await _settle()
	_look(Vector3(220.,.13,250.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(246.,40.,320.),Vector3(224.,51.,329.),Vector3(224.,39.,222.),Vector3(239.,54.,228.),54.,116)
	await _tilt(Vector3(190.,70.,347.),Vector3(195.,104.,353.),Vector3(239.,42.,235.),Vector3(240.,59.,239.),55.,128)
	city.queue_free()
	for j in 10:await process_frame
	print("SEQUENCE ",count)
	quit()

func _tilt(a:Vector3,b:Vector3,c:Vector3,d:Vector3,fov:float,n:int):
	print("Shot ",count)
	cam.fov=fov
	cam.look_at_from_position(a,c)
	for j in 9:await process_frame
	for i in n:
		var u:=float(i)/(n-1)
		cam.look_at_from_position(a.lerp(b,u),c.lerp(d,smoothstep(0.,1.,u)))
		await _frame()

func _await_train(column:int,entry:float):
	var path:=Rail.line(1)
	var s0:float=path.chain[Rail.L+column]
	var travel:=0.
	for j in 950:
		var s:float=city.transit._elapsed*16.8+153.23+174.8+4.5*Rail.PITCH-s0
		travel=fposmod(s,Rail.HEADWAY)
		if travel>=entry and travel<=entry+2.:break
		await process_frame
	print("Eastbound ",count," at ",travel)

func _express_view():
	var path:=Rail.line(1)
	var s0:float=path.chain[Rail.L+1]
	await _await_train(1,82.)
	cam.fov=49.
	for i in range(-7,138):
		await RenderingServer.frame_pre_draw
		var s:float=city.transit._elapsed*16.8+153.23+174.8+4.5*Rail.PITCH-s0
		var cab:=Rail.pose(path,s0+fposmod(s,Rail.HEADWAY),Rail.GAUGE)
		var subject:=cab.origin+Vector3(0.,2.1,192.)
		var u:=clampf(i/137.,0.,1.)
		var eye:=subject+cab.basis.z*(32.+u*16.)+cab.basis.x*17.+Vector3.UP*(7.+u*11.)
		cam.look_at_from_position(eye,subject-cab.basis.x*(4.+u*7.))
		if i>=0:await _frame()
