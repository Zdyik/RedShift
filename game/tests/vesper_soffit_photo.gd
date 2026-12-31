extends "res://tests/vesper_optics.gd"
## Matching street/inspection views. Eye position, aim, field of view.
const SHOTS:=[
 ["low01",Vector3(191.,1.65,207.),Vector3(193.,5.46,187.),64.],
 ["low02",Vector3(186.,1.67,192.),Vector3(191.,5.37,192.),68.],
 ["low03",Vector3(204.4,1.67,198.),Vector3(197.,5.,192.),62.],
 ["haunch",Vector3(203.5,1.67,202.),Vector3(209.,5.,198.),58.],
 ["rib01",Vector3(214.,1.69,204.),Vector3(192.,5.87,199.6),48.],
 ["rib02",Vector3(185.,7.91,198.2),Vector3(201.,7.51,199.36),48.],
 ["edge01",Vector3(221.,1.68,203.),Vector3(239.,20.76,195.),52.],
 ["edge02",Vector3(220.,12.,207.),Vector3(242.,20.8,194.),41.],
 ["edge03",Vector3(198.,1.7,218.),Vector3(192.,34.,253.),58.],
 ["edge04",Vector3(210.,23.,281.),Vector3(194.,34.,251.),43.],
 ["soffit01",Vector3(227.,1.7,193.),Vector3(239.,20.,192.),52.],
 ["soffit02",Vector3(219.,7.53,192.),Vector3(257.,20.,192.),41.],
 ["soffit03",Vector3(192.,1.72,265.),Vector3(192.,34.,240.),48.],
 ["soffit04",Vector3(289.,1.7,194.),Vector3(274.,19.,192.),47.],
 ["guard01",Vector3(264.,24.16,188.8),Vector3(276.,23.31,187.32),49.],
 ["guard02",Vector3(188.6,38.18,310.),Vector3(187.36,37.3,300.),44.],
 ["guard03",Vector3(262.,23.1,183.),Vector3(272.,23.,187.29),39.],
 ["elbow",Vector3(208.,1.7,211.),Vector3(222.,32.,215.),64.],
 ["drain",Vector3(252.,1.68,213.),Vector3(267.,23.,210.),49.],
 ["inside",Vector3(236.,8.,270.),Vector3(257.,27.,287.),50.],
 ["outer",Vector3(222.,21.,311.),Vector3(246.,30.,289.),44.],
 ["curb",Vector3(223.,1.7,248.),Vector3(206.,35.,265.),58.],
 ["rail01",Vector3(20.,1.68,1.6),Vector3(33.,11.,.2),48.],
 ["rail02",Vector3(79.,1.7,7.1),Vector3(97.,11.48,0.),45.],
 ["rail03",Vector3(295.,1.74,303.),Vector3(283.,54.,301.),47.],
 ["rail04",Vector3(312.,28.,287.),Vector3(286.,54.,291.),44.],
 ["rail05",Vector3(279.,59.6,292.),Vector3(295.,58.27,273.),57.],
 ["market",Vector3(181.,1.7,228.),Vector3(202.,15.,191.),58.],
 ["inside2",Vector3(209.,2.1,208.),Vector3(237.,20.,237.),71.],
 ["crown",Vector3(208.,44.,347.),Vector3(226.,35.,217.),47.],
 ["return",Vector3(-909.,1.72,254.),Vector3(-918.,13.,268.),68.],
 ["retail",Vector3(-929.,1.68,215.),Vector3(-907.,16.,211.),50.],
 ["split",Vector3(238.,1.68,225.),Vector3(223.,26.,221.),57.,1],
 ["helix",Vector3(216.,1.68,226.),Vector3(249.,27.,202.),62.,2],
 ["coil",Vector3(226.,22.,265.),Vector3(249.,27.,289.),48.,2],
 ["under",Vector3(197.,1.72,220.),Vector3(191.,9.,189.),61.,2],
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
	lens.near=.038
	lens.far=1500.
	var district:=0
	for v in SHOTS:
		if args.size()>2 and not v[0] in args[2].split(","):continue
		var target:int=v[4] if v.size()>4 else 0
		if district!=target:
			district=target
			city.arrive(Plan.STOPS[district])
			await _settle()
		var eye:Vector3=v[1]
		var anchor:=Vector3(clampf(eye.x,211.,365.),.125,clampf(eye.z,212.,359.))
		if eye.x<0.:anchor.x=clampf(eye.x,-935.,-602.)
		if eye.z<50.:anchor=Vector3(68.,.12,10.)
		_look(anchor,0.,0.)
		lens.fov=v[3]
		lens.look_at_from_position(eye,v[2])
		lens.make_current()
		await _settle()
		await _snap(v[0])
	city.queue_free()
	for j in 10:await process_frame
	quit()
