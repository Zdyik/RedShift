extends "res://tests/vesper_optics.gd"
## Observer at the wheel, an opposite-lane rear view and engineering
## inspection angles under the directional and original bridge spans.
const SHOTS:=[
	["lead",Vector3(344.,1.83,186.9),Vector3(310.,5.3,188.3),35.],
	["board",Vector3(321.1,3.1,188.3),Vector3(310.55,5.94,188.3),29.],
	["backs",Vector3(299.,5.34,191.9),Vector3(310.48,5.64,189.2),34.],
	["westboard",Vector3(62.,4.41,200.6),Vector3(73.5,5.9,195.7),33.],
	["height",Vector3(195.51,2.2,212.8),Vector3(195.8,5.92,199.7),33.],
	["slung",Vector3(194.,2.4,170.),Vector3(195.7,6.04,183.85),34.],
	["web",Vector3(264.,19.42,202.02),Vector3(271.95,21.75,196.1),31.],
	["joint",Vector3(251.,21.03,185.),Vector3(257.8,21.32,187.72),37.],
	["tray",Vector3(227.,25.4,188.64),Vector3(241.7,27.76,187.47),47.],
	["girder",Vector3(250.,15.2,192.1),Vector3(260.,20.01,192.1),47.],
	["fitting",Vector3(259.,17.61,192.2),Vector3(262.,19.62,192.),49.],
	["inlet",Vector3(216.,26.28,202.66),Vector3(226.,28.7,199.94),41.]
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
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	city.visits.get_parent().hide()
	p.actor.hide()
	var lens:=Camera3D.new()
	city.add_child(lens)
	lens.near=.029
	lens.far=1500.
	for v in SHOTS:
		if args.size()>2 and not v[0] in args[2].split(","):continue
		_look(Vector3(216.,.13,214.),0.,0.)
		lens.fov=v[3]
		lens.look_at_from_position(v[1],v[2])
		lens.make_current()
		await _settle()
		await _snap(v[0])
	city.queue_free()
	for j in 10:await process_frame
	quit()
