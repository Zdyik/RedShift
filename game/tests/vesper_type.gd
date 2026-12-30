extends "res://tests/vesper_optics.gd"
## Live, district-zero walk-through. Both passes use the same wet-night exposure.
var lens := Camera3D.new()
var failures := 0

func _plate(id: String, eye: Vector3, mark: Vector3, focal := 43., space := Transform3D.IDENTITY) -> void:
	lens.position = space*eye
	lens.look_at(space*mark)
	lens.fov = focal
	lens.current = true
	for k in 12: await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(output+id+".png")
	if result != OK: failures += 1
	print(id," ",error_string(result))

func _run() -> void:
	slot = "before" if "before" in OS.get_cmdline_user_args() else "after"
	output = ProjectSettings.globalize_path("res://../qa/evidence/type/vesper/")+slot+"/"
	DirAccess.make_dir_recursive_absolute(output)
	city = load("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	p = city.player
	await _settle()
	city.hud.hide_hud = true
	city.hud.queue_redraw()
	root.add_child(lens)
	lens.near = .035
	lens.far = 3800.
	_look(Vector3(9.,.14,57.),-90.,0.)
	await _settle()
	await _plate("gate",Vector3(5.8,4.52,47.91),Vector3(0,13.1,34.),29.)
	await _plate("entry",Vector3(6.72,2.47,54.75),Vector3(11.81,4.06,52.5),39.)
	await _plate("number",Vector3(11.90,1.83,54.70),Vector3(13.68,1.94,55.26),37.)
	await _plate("fascia",Vector3(7.3,2.76,71.2),Vector3(12.32,4.32,74.37),37.)
	await _plate("traffic",Vector3(4.,1.71,70.),Vector3(14.,4.66,68.05),54.)
	await _plate("screen",Vector3(4.,1.71,38.),Vector3(-10.,26.,1.6),48.)
	_look(Vector3(97.8,.14,58.3),-91.,-3.)
	await _settle()
	await _plate("poster",Vector3(97.6,1.73,58.22),Vector3(100.,1.68,58.31),42.)
	_look(Vector3(96,.15,-58.),0.,1.)
	await _settle()
	await _plate("plaza",Vector3(94.6,1.65,-74.),Vector3(96,1.53,-84.68),36.)
	_look(Vector3(10.61,.14,52.5),-90.,5.)
	await _settle()
	_key(KEY_F)
	for i in 34: await process_frame
	if not city.visits.storey:
		printerr("Cannot enter")
		quit(1)
		return
	_look(Vector3(21.,.14,52.5),-90.,3.)
	await _settle()
	var s: Transform3D = city.visits.storey.global_transform
	await _plate("desk",Vector3(4.1,1.37,-2.23),Vector3(5.42,.82,-5.16),39.,s)
	await _plate("lobby",Vector3(2.6,1.69,-6.91),Vector3(0,3.3,-15.56),40.,s)
	await _plate("lift",Vector3(-1.9,1.64,-16.82),Vector3(0,3.48,-22.),52.,s)
	await _plate("gallery",Vector3(5.2,1.67,-11.63),Vector3(10.78,3.76,-11.),37.,s)
	await _plate("suite",Vector3(14.78,1.81,-12.39),Vector3(15.5,2.94,-9.17),39.,s)
	await _plate("index",Vector3(6.8,.89,-12.46),Vector3(6.28,.521,-14.83),31.,s)
	if slot == "after":
		output = ProjectSettings.globalize_path("res://../qa/evidence/type/vesper/extra/")
		DirAccess.make_dir_recursive_absolute(output)
		var desk := s*Transform3D(Basis(Vector3.UP,-.69),Vector3(5.89,0.,-5.42))
		await _plate("directory",Vector3(.62,1.426,.49),Vector3(.76,1.394,-.113),37.,desk)
		await _plate("poster_case",Vector3(-8.37,1.43,-3.42),Vector3(-10.722,1.865,-4.76),67.,s)
		await _plate("lift_front",Vector3(0,2.14,-17.262),Vector3(0,4.695,-22.),47.,s)
		var count := 0
		for line: Label3D in city.find_children("*","Label3D",true,false):
			if not line.has_meta(&"type_finish"): continue
			if not line.has_meta(&"type_pages") or line.get_meta(&"type_pages").is_empty():
				printerr("Unbound legend ",line.text)
				failures += 1
			count += 1
		if count < 45: failures += 1
		print("Bound legends checked ",count)
		_look(Vector3(33.8,.14,52.5),-90.,0.)
		for i in 10: await process_frame
		_key(KEY_F)
		_key(KEY_END)
		_key(KEY_ENTER)
		for i in 43: await process_frame
		if city.visits.level != city.visits.top: failures += 1
		var upstairs: Transform3D = city.visits.storey.global_transform
		await _plate("level",Vector3(.24,1.62,-19.96),Vector3(0,1.84,-21.912),76.,upstairs)
		await _plate("ret",Vector3(-1.31,1.69,-30.17),Vector3(0,3.04,-26.5),39.,upstairs)
		city.visits.reset(city)
		_look(Vector3(-4.6,.01,37.),-5.,-13.)
		await _settle()
		await _plate("taxi",Vector3(-6.17,1.99,38.14),Vector3(-6.7,1.605,37.17),28.)
	city.queue_free()
	for i in 10: await process_frame
	print("VESPER TYPE ",failures," errors")
	quit(int(failures>0))
