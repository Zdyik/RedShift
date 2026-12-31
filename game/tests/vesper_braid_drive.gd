extends "res://tests/vesper_motorway_drive.gd"
## Capture a continuous pass over the upper crossover, then switch to the quay.
func _run():
	if not OS.get_cmdline_user_args().has("review"):
		cam.free()
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/braid_take/")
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
	await _tilt(Vector3(281.,89.,111.),Vector3(256.,79.,141.),Vector3(192.,35.,202.),Vector3(191.,38.,190.),62.,120)
	await _tilt(Vector3(194.,52.,323.),Vector3(194.,52.,285.),Vector3(192.,46.,175.),Vector3(191.,47.,141.),53.,105)
	await _crossover(180)
	await _tilt(Vector3(196.,1.72,159.),Vector3(196.,1.72,149.),Vector3(186.,18.,210.),Vector3(181.,39.,201.),59.,90)
	await _tilt(Vector3(221.,6.,192.),Vector3(232.,8.,192.),Vector3(254.,20.,192.),Vector3(258.,21.,191.),49.,90)
	_look(Vector3(472.,.13,214.),0.,0.)
	cam.make_current()
	await _settle()
	await _tilt(Vector3(484.,34.4,187.),Vector3(472.,34.8,187.6),Vector3(462.,35.4,187.),Vector3(462.,35.4,187.),43.,90)
	_look(Vector3(288.,.12,285.),0.,0.)
	cam.make_current()
	await _settle()
	await _window(120)
	city.arrive(Vector2i(Plan.LIMIT-1,1))
	await _settle()
	_look(Vector3(165.,.11,3.),0.,0.)
	cam.make_current()
	await _settle()
	await _seawall(105)
	await _tilt(Vector3(335.,54.,-92.),Vector3(362.,77.,-44.),Vector3(262.,20.,.0),Vector3(223.,18.,.0),58.,120)
	city.queue_free()
	for j in 10:await process_frame
	print("SEQUENCE ",count)
	quit()

func _crossover(n:int):
	var turn:Express.Trunk=Express.Trunk.path(20)
	cam.fov=58.
	for i in range(-8,n):
		var s:=44.+i*.78
		var eye:=turn.sample(s)+Vector3(192.,4.35,192.)
		cam.look_at_from_position(eye,turn.sample(s+30.)+Vector3(192.,2.45,192.))
		await process_frame
		if i>=0:await _frame()

func _seawall(n:int):
	var bend:Express.Trunk=Express.Trunk.path(26)
	cam.fov=57.
	for i in range(-8,n):
		var s:=48.+i*.68
		var eye:=bend.sample(s)+Vector3.UP*(6.6-.027*i)
		cam.look_at_from_position(eye,bend.sample(s+26.)+Vector3.UP*1.26)
		await process_frame
		if i>=0:await _frame()

func _window(n:int):
	var path:=Rail.line(1)
	var s0:float=path.chain[Rail.L+1]
	await _await_train(1,95.)
	cam.fov=38.
	for i in range(-6,n):
		await RenderingServer.frame_pre_draw
		var s:float=city.transit._elapsed*16.8+153.23+174.8+4.5*Rail.PITCH-s0
		var cab:=Rail.pose(path,s0+fposmod(s,Rail.HEADWAY),Rail.GAUGE)
		cab.origin+=Vector3(.0,1.29,192.)
		var t:=float(i)/n
		cam.look_at_from_position(cab*Vector3(4.+1.55*t,2.,7.9),cab*Vector3(.0,1.4,1.65))
		if i>=0:await _frame()
