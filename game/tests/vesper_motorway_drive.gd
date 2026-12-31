extends "res://tests/vesper_meridian_drive.gd"
## Timed passes along live routes. All offsets use the district arrival datum.
func _run():
	if not OS.get_cmdline_user_args().has("review"):
		cam.free()
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/motorway_take/")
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
	await _tilt(Vector3(246.,92.,347.),Vector3(214.,68.,329.),Vector3(182.,34.,165.),Vector3(185.,44.,150.),52.,118)
	await _tilt(Vector3(192.,58.,334.),Vector3(194.,51.,292.),Vector3(192.,45.,242.),Vector3(198.,47.,172.),49.,115)
	await _arch(132)
	await _tilt(Vector3(209.,3.,209.),Vector3(214.,2.4,221.),Vector3(232.,29.,214.),Vector3(199.,29.,180.),62.,118)
	_look(Vector3(53.,.13,6.),0.,0.)
	cam.make_current()
	await _settle()
	await _local(104)
	_look(Vector3(288.,.12,285.),0.,0.)
	cam.make_current()
	await _settle()
	await _meridian(126)
	city.arrive(Plan.STOPS[5])
	await _settle()
	_look(Vector3(6.,.12,55.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(6.88,6.42,67.28),Vector3(6.37,8.53,62.34),Vector3(9.26,8.33,52.),Vector3(9.26,9.36,56.47),54.,120)
	city.arrive(Plan.STOPS[2])
	await _settle()
	_look(Vector3(212.,.13,228.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(64.,56.,288.),Vector3(84.,65.,318.),Vector3(196.,41.,202.),Vector3(202.,40.,202.),56.,97)
	await _tilt(Vector3(274.,82.,358.),Vector3(311.,128.,345.),Vector3(194.,36.,192.),Vector3(187.,35.,188.),62.,120)
	city.queue_free()
	for i in 10:await process_frame
	print("SEQUENCE ",count)
	quit()

func _arch(n:int):
	var turn:Express.Trunk=Express.Trunk.path(15)
	cam.fov=57.
	for i in range(-9,n):
		var d:=6.+i*.758
		var eye:=turn.sample(d)+Vector3(192.,6.42-.023*i,0.)
		cam.look_at_from_position(eye,turn.sample(d+35.)+Vector3(192.,1.85,0.))
		await process_frame
		if i>=0:await _frame()

func _local(n:int):
	cam.fov=42.
	for j in 520:
		if fposmod(city.transit._elapsed*24.-17.,352.)<1.:break
		await process_frame
	for i in range(-5,n):
		await RenderingServer.frame_pre_draw
		var t:=float(i)/n
		var x:=fposmod(city.transit._elapsed*24.-17.,352.)
		var cab:=Vector3(x,13.56,0.)
		cam.look_at_from_position(cab+Vector3(17.-6.*t,3.4-t,9.8),cab+Vector3(4.,1.24,0.))
		if i>=0:await _frame()

func _meridian(n:int):
	var path:=Rail.line(1)
	var s0:float=path.chain[Rail.L+1]
	await _await_train(1,95.)
	cam.fov=41.
	for i in range(-6,n):
		await RenderingServer.frame_pre_draw
		var s:float=city.transit._elapsed*16.8+153.23+174.8+4.5*Rail.PITCH-s0
		var cab:=Rail.pose(path,s0+fposmod(s,Rail.HEADWAY),Rail.GAUGE)
		cab.origin+=Vector3(.0,1.29,192.)
		var t:=float(i)/n
		cam.look_at_from_position(cab*Vector3(18.+4.*t,3.8+4.5*t,8.9+5.*t),cab*Vector3(4.,1.33,.0))
		if i>=0:await _frame()
