extends "res://tests/vesper_optics.gd"
## Same lens on the bridge, crest, approach tie-in and downhill return.
const SHOTS:=[
	["west",Vector3(94.,4.2,197.67),Vector3(122.,3.95,198.12),51.],
	["rise",Vector3(114.,6.7,197.47),Vector3(139.,4.94,198.33),48.],
	["drain",Vector3(121.,4.54,197.9),Vector3(127.,4.04,198.9),48.],
	["crest",Vector3(174.,8.62,197.46),Vector3(193.,6.52,197.57),51.],
	["lane",Vector3(190.,11.5,192.25),Vector3(219.,6.27,192.52),56.],
	["return",Vector3(253.,7.69,197.63),Vector3(275.,2.52,197.55),53.],
	["portal",Vector3(54.,3.89,197.47),Vector3(77.,.1,198.67),48.],
	["taper",Vector3(67.,11.3,196.35),Vector3(70.,.2,196.52),73.],
	["entry",Vector3(52.,8.91,198.69),Vector3(72.,.61,198.93),48.],
	["arch",Vector3(199.,9.95,196.21),Vector3(211.,6.04,198.51),46.]
]
func _run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="review":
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
	lens.near=.034
	lens.far=1500.
	_look(Vector3(162.,.13,201.),0.,0.)
	lens.make_current()
	await _settle()
	for v in SHOTS:
		lens.fov=v[3]
		lens.look_at_from_position(v[1],v[2])
		await _snap(v[0])
	city.queue_free()
	for i in 10:await process_frame
	quit()
