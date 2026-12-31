extends "res://tests/vesper_optics.gd"
## Same road, weather and lens settings in engineering and final captures.
const SHOTS:=[
 ["north_lane",0,Vector3(201.4,48.58,319.),Vector3(201.4,46.95,294.),58.],
 ["shoulder",0,Vector3(202.4,48.13,307.),Vector3(202.9,46.73,298.),54.],
 ["north_deck",0,Vector3(197.65,56.84,318.),Vector3(198.,46.64,301.),54.],
 ["north_rail",0,Vector3(203.23,48.1,313.),Vector3(200.7,46.8,302.),55.],
 ["north_inner",0,Vector3(194.2,48.3,319.),Vector3(193.56,46.7,304.),52.],
 ["east_lane",0,Vector3(284.,31.52,197.41),Vector3(305.,30.,197.5),56.],
 ["east_median",0,Vector3(285.,32.,193.44),Vector3(305.,30.,193.87),50.],
 ["east_deck",0,Vector3(264.,36.,196.1),Vector3(272.,29.5,195.91),55.],
 ["west_lane",0,Vector3(485.,31.9,186.46),Vector3(460.,29.5,185.3),56.],
 ["lower_road",0,Vector3(194.27,38.62,297.),Vector3(194.2,36.87,277.),56.],
 ["local_lane",0,Vector3(274.,24.6,194.2),Vector3(297.,22.6,194.8),55.],
 ["slip",0,Vector3(204.5,50.,347.),Vector3(206.,48.,325.),52.],
 ["south_split",0,Vector3(178.4,50.,44.),Vector3(178.,47.6,58.),52.],
 ["fork",0,Vector3(201.84,53.8,403.),Vector3(201.8,46.6,368.),58.],
 ["cross",0,Vector3(206.,52.8,317.),Vector3(205.3,51.5,303.),55.],
 ["ramp",0,Vector3(442.,39.2,204.32),Vector3(460.,34.8,204.5),58.],
 ["drop",0,Vector3(494.,35.,204.5),Vector3(515.,29.6,204.4),57.],
 ["refuge",0,Vector3(202.,49.5,901.),Vector3(204.,46.68,874.),54.],
 ["refuge_approach",0,Vector3(202.7,51.72,931.),Vector3(204.,46.65,886.),50.],
 ["emergency",0,Vector3(205.3,48.9,861.),Vector3(207.2,49.47,847.),42.],
 ["apron",0,Vector3(205.3,49.6,862.),Vector3(205.9,46.65,841.),52.],
 ["refuge_above",0,Vector3(195.,65.52,910.),Vector3(198.9,46.65,883.),55.],
 ["reverse",0,Vector3(179.,49.98,842.),Vector3(179.,46.65,864.),54.],
 ["return_lane",6,Vector3(232.,31.73,16.5),Vector3(251.,29.61,26.),58.],
 ["bend",6,Vector3(276.,31.8,35.8),Vector3(304.,30.,31.),51.],
 ["quay",6,Vector3(284.,36.,35.8),Vector3(291.,29.55,36.),54.],
]
func _run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="review":
		quit(2)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/"+args[1].validate_filename()+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	if city.get_script()==null or not city.get_script().can_instantiate():
		quit(3)
		return
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	city.visits.get_parent().hide()
	p.actor.hide()
	var lens:=Camera3D.new()
	city.add_child(lens)
	lens.near=.032
	lens.far=1500.
	var district:=0
	for v in SHOTS:
		if args.size()>2 and not v[0] in args[2].split(","):continue
		if district!=v[1]:
			district=v[1]
			city.arrive(Plan.STOPS[district] if district<6 else Vector2i(Plan.LIMIT-1,1))
			await _settle()
		var eye:Vector3=v[2]
		var at:=Vector3(216.,.13,214.) if eye.z>65. else Vector3(6.,.02,55.)
		if eye.x<0. or eye.x>410.:at.x=eye.x
		if eye.z<0. or eye.z>420.:at.z=eye.z
		if district==6:at=Vector3(165.,.11,3.)
		_look(at,0.,0.)
		lens.fov=v[4]
		lens.look_at_from_position(eye,v[3])
		lens.make_current()
		await _settle()
		await _snap(v[0])
	city.queue_free()
	for j in 10:await process_frame
	quit()
