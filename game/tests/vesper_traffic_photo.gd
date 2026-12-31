extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --script res://tests/vesper_traffic_photo.gd -- review before
func _run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="review" or args[1] not in ["before","after","probe","v2street"]:
		quit(1)
		return
	slot=args[1]
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/"+slot+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	city.hud.visible=false
	city.visits.get_parent().hide()
	p.actor.hide()
	var lens:=Camera3D.new()
	lens.near=.023
	lens.far=1500.
	city.add_child(lens)
	lens.current=true
	for v in [
		["market",Vector3(6.3,1.66,64.),Vector3(.8,2.8,39.),59.],
		["taxi",Vector3(-3.02,1.23,32.51),Vector3(-6.6,.81,36.94),39.],
		["bay",Vector3(-3.28,1.25,40.83),Vector3(-6.65,.88,37.45),42.],
		["crossing",Vector3(7.35,2.72,15.),Vector3(-4.2,1.86,-3.),57.],
		["rail",Vector3(-5.42,1.38,7.17),Vector3(13.78,3.8,.88),57.],
		["avenue",Vector3(6.51,1.3,88.7),Vector3(-.72,1.65,62.1),36.],
		["slip",Vector3(100.,2.05,199.),Vector3(144.,5.,192.),40.],
		["over",Vector3(186.,18.,225.),Vector3(199.,5.,187.),54.],
		["arch",Vector3(191.,2.4,166.),Vector3(196.,7.9,192.),50.],
		["approach",Vector3(342.,2.25,189.25),Vector3(300.,5.22,189.25),42.],
		["under",Vector3(198.72,1.59,214.6),Vector3(191.,3.12,189.),54.],
		["deck",Vector3(201.,8.12,195.98),Vector3(170.,6.48,192.5),48.],
		["junction",Vector3(195.2,28.,189.),Vector3(192.,0.,192.),71.],
		["beam",Vector3(-185.28,2.19,-545.),Vector3(-195.,4.,-572.),47.],
		["cable",Vector3(187.,18.,231.),Vector3(199.,8.,190.),50.],
	]:
		if args.size()>2 and not v[0] in args[2].split(","):continue
		if v[0]=="cable":
			city.arrive(Plan.STOPS[1])
			await _settle()
		var position:Vector3=v[1]
		var observer:=Vector3(6.2,.004,position.z) if position.z<140. else Vector3(position.x,.004,198.5)
		if v[0]=="beam":observer.x=-185.5
		_look(observer,0.,0.)
		lens.fov=v[3]
		lens.look_at_from_position(position,v[2])
		lens.make_current()
		await _settle()
		await _snap(v[0])
	city.queue_free()
	for j in 10: await process_frame
	quit()
