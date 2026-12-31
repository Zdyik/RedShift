extends "res://tests/vesper_optics.gd"
## Same road, weather and lens settings in engineering and final captures.
const SHOTS:=[
 ["north",0,Vector3(194.,48.2,345.),Vector3(197.,47.6,252.),61.],
 ["front",0,Vector3(194.,52.,315.),Vector3(192.,46.,141.),53.],
 ["six",0,Vector3(192.,59.,343.),Vector3(191.,44.,254.),54.],
 ["lower",0,Vector3(189.,37.96,267.),Vector3(188.,37.2,314.),51.],
 ["east",0,Vector3(271.,31.1,197.),Vector3(366.,30.,194.),55.],
 ["local",0,Vector3(265.,24.14,188.52),Vector3(296.,23.,187.8),51.],
 ["avenue",0,Vector3(192.,1.72,221.),Vector3(196.,25.,191.),63.],
 ["river",0,Vector3(207.,1.7,206.),Vector3(239.,34.,243.),67.],
 ["look",0,Vector3(196.,1.7,218.),Vector3(198.,34.,250.),56.],
 ["balcony",0,Vector3(211.,24.,266.),Vector3(185.,39.,204.),58.],
 ["base",0,Vector3(182.,1.7,238.),Vector3(202.,14.,192.),54.],
 ["stack",0,Vector3(286.,62.,346.),Vector3(190.,38.,178.),54.],
 ["ring",0,Vector3(334.,90.,345.),Vector3(190.,33.,192.),64.],
 ["rise",0,Vector3(235.,81.,346.),Vector3(175.,41.,148.),52.],
 ["tower",0,Vector3(194.,92.,402.),Vector3(191.,33.,182.),60.],
 ["web",0,Vector3(302.,181.,300.),Vector3(210.,33.,203.),65.],
 ["map",0,Vector3(197.,304.,214.),Vector3(191.,.0,192.),72.],
 ["eastfork",0,Vector3(380.,36.,182.),Vector3(321.,31.,172.),55.],
 ["civic",0,Vector3(336.,54.,84.),Vector3(212.,37.,172.),54.],
 ["arc",0,Vector3(295.,19.,78.),Vector3(221.,40.,142.),53.],
 ["hairpin",0,Vector3(322.,70.,160.),Vector3(218.,31.,132.),61.],
 ["feeder",0,Vector3(50.,38.,181.),Vector3(125.,36.,221.),59.],
 ["horizon",0,Vector3(61.,64.,307.),Vector3(215.,37.,205.),57.],
 ["lift",0,Vector3(115.,1.72,318.),Vector3(144.,37.,244.),62.],
 ["network",0,Vector3(51.,115.,343.),Vector3(186.,41.,193.),63.],
 ["under",0,Vector3(215.,12.,206.),Vector3(255.,32.,189.),58.],
 ["train",0,Vector3(264.,63.,299.),Vector3(290.,62.,287.),51.],
 ["turn",0,Vector3(332.,38.,176.),Vector3(287.,38.,147.),53.],
 ["vault",0,Vector3(304.,4.,146.),Vector3(253.,45.,115.),64.],
 ["peak",0,Vector3(367.,68.,133.),Vector3(244.,43.,141.),59.],
 ["arcade",0,Vector3(102.,2.,317.),Vector3(129.,33.,253.),65.],
 ["gate",0,Vector3(467.,31.,187.),Vector3(426.,30.,187.),50.],
 ["split",0,Vector3(-566.,32.8,199.),Vector3(-517.,29.,204.),46.],
 ["shift",0,Vector3(-571.,43.,244.),Vector3(-458.,25.,186.),50.],
 ["weave",0,Vector3(-409.,49.,274.),Vector3(-365.,23.,175.),60.],
 ["climb",0,Vector3(-380.,25.,194.),Vector3(-337.,24.,204.),51.],
 ["down",0,Vector3(-505.,25.,222.),Vector3(-433.,26.,195.),48.],
 ["north2",2,Vector3(203.,63.,345.),Vector3(191.,41.,182.),59.],
 ["hub",2,Vector3(297.,81.,357.),Vector3(197.,42.,191.),63.],
 ["axial",2,Vector3(187.,86.,203.),Vector3(238.,26.,240.),58.],
 ["panorama",2,Vector3(310.,164.,353.),Vector3(190.,34.,188.),70.],
 ["orb",2,Vector3(218.,3.5,229.),Vector3(238.,40.,234.),68.],
 ["west",2,Vector3(65.,63.,301.),Vector3(182.,38.,192.),55.],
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
			city.arrive(Plan.STOPS[district])
			await _settle()
		var eye:Vector3=v[2]
		var at:=Vector3(216.,.13,214.) if eye.z>65. else Vector3(6.,.02,55.)
		if eye.x<0. or eye.x>410.:at.x=eye.x
		_look(at,0.,0.)
		lens.fov=v[4]
		lens.look_at_from_position(eye,v[3])
		lens.make_current()
		await _settle()
		await _snap(v[0])
	city.queue_free()
	for j in 10:await process_frame
	quit()
