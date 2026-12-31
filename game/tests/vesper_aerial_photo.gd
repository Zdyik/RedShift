extends "res://tests/vesper_air.gd"
## Fixed anchors around all six concourses for repeatable screen and hardware checks.
func _view(key:String,pos:Vector3,aim:Vector3,fov:float,motion:=false) -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size() <= 2 or key in args:
		await super._view(key,pos,aim,fov,motion)

func _run() -> void:
	seed(83041)
	Engine.max_fps=0
	var args:=OS.get_cmdline_user_args()
	var folder:=args[1].validate_filename()
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/"+folder+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	for zone in [0,3,2,1,4,5]:
		if args.size()>2 and not Array(args.slice(2)).any(func(k):return k.ends_with(str(zone))):continue
		await _district(zone)
		await _view("high"+str(zone),Vector3(15,255,0),Vector3(112,224,-228),59)
		await _view("row"+str(zone),Vector3(192,232,286),Vector3(163,193,-119),48)
		await _view("summit"+str(zone),Vector3(186,344,-179),Vector3(-50,361,-49),53)
		await _view("terrace"+str(zone),Vector3(59,201,-14),Vector3(137,181,-203),57)
		await _view("airway"+str(zone),Vector3(178,153,-129),Vector3(28,209,36),56)
		await _view("peak"+str(zone),Vector3(115,377,-91),Vector3(-14,411,-51),58)
		await _view("rooftop"+str(zone),Vector3(144,306,-25),Vector3(-27,282,-174),48)
		await _view("gallery"+str(zone),Vector3(50,181,-85),Vector3(217,220,-124),59)
		await _view("rim"+str(zone),Vector3(183,135,-93),Vector3(50,182,-226),60)
		await _view("level"+str(zone),Vector3(4,88,-8),Vector3(82,120,-201),55)
		await _view("street"+str(zone),Vector3(4,1.8,43),Vector3(16,70,-36),63)
		await _view("cross"+str(zone),Vector3(192,62,275),Vector3(135,96,-170),55)
		await _view("ring"+str(zone),Vector3(189,97,74),Vector3(70,105,-115),63)
		await _view("wide"+str(zone),Vector3(10,141,14),Vector3(203,117,-260),62)
		await _view("blvd"+str(zone),Vector3(0,94,125),Vector3(5,115,-335),52)
		await _view("west"+str(zone),Vector3(110,119,-100),Vector3(-18,178,-53),57)
		var close: Array=[
			[Vector3(95,56,-99), Vector3(52,86,-213),46],
			[Vector3(119,73,-47),Vector3(95,89,-213),45],
			[Vector3(103,142,-102),Vector3(-20,170,-139),54],
			[Vector3(110,70,-106),Vector3(211,119,-139),54],
			[Vector3(78,104,-102),Vector3(140,158,23),54],
			[Vector3(72,55,-74),Vector3(214,76,-97),46]][zone]
		await _view("close"+str(zone),close[0],close[1],close[2])
		await _view("vista"+str(zone),Vector3(0.,186.,0.),Vector3(250.,55.,-381.),42.)
		await _view("rise"+str(zone),Vector3(0.,69.,0.),Vector3(72.,119.,-98.),67.)
		await _view("walk"+str(zone),Vector3(4.,1.76,43.),Vector3(16.,51.,-36.),66.)
		var rig: Array=[
			[Vector3(72,147,-87),Vector3(-14,172,-52.5)],
			[Vector3(107,72,-115),Vector3(139,95,-208)],
			[Vector3(63,108,-119),Vector3(-13,131,-53)],
			[Vector3(79,80,-143),Vector3(117,106,-213)],
			[Vector3(123,86,-74),Vector3(207,112,-49.5)],
			[Vector3(23,110,-119),Vector3(49.5,133,-205)]][zone]
		await _view("rig"+str(zone),rig[0],rig[1],46.)
		await _view("gate"+str(zone),Vector3(63.,39.,-54.),Vector3(102.,96.,-213.),54.)
		await _view("sweep"+str(zone),Vector3(160.,51.,-187.),Vector3(53.,85.,12.),64.)
		await _view("pass"+str(zone),Vector3(185.,52.,54.),Vector3(120.,89.,-192.),48.)
		await _view("avenue"+str(zone),Vector3(5.,1.75,-12.),Vector3(61.,75.,-210.),55.)
		if zone==0:
			await _view("curve0",Vector3(73.,81.,-127.),Vector3(132.,86.,-213.),42.)
			await _view("stay0",Vector3(-8.,197.,-73.),Vector3(-16.,194.5,-63.),56.)
			await _view("catwalk0",Vector3(-4.,147.,-32.),Vector3(-16.,151.,-45.),46.)
		match zone:
			0: await _view("hero0",Vector3(14.,60.,-14.),Vector3(111.,105.,-126.),43.)
			1: await _view("hero1",Vector3(32.,65.,-123.),Vector3(56.,88.,-217.),48.)
			2: await _view("hero2",Vector3(24.,124.,-75.),Vector3(103.,137.,-165.),57.)
			3: await _view("hero3",Vector3(82.,67.,-32.),Vector3(111.,85.,-183.),48.)
			4: await _view("hero4",Vector3(24.,40.,-32.),Vector3(92.,78.,-166.),50.)
			5: await _view("hero5",Vector3(12.,24.,-48.),Vector3(90.,78.,-143.),47.)
	await process_frame
	RenderingServer.viewport_set_measure_render_time(vp,false)
	city.queue_free()
	city=null
	p=null
	for i in 8:await process_frame
	print("AIR failures ",failures)
	quit(int(failures>0))
