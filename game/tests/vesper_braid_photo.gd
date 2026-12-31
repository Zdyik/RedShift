extends "res://tests/vesper_optics.gd"
## Same road, weather and lens settings in engineering and final captures.
const SHOTS:=[
 ["shield",0,Vector3(199.,49.8,353.),Vector3(198.,52.5,335.),45.],
 ["seal",0,Vector3(198.,52.1,342.),Vector3(198.,52.6,335.),39.],
 ["hardware",0,Vector3(202.,51.7,328.),Vector3(198.,52.6,335.),47.],
 ["turnoff",0,Vector3(198.,49.1,469.),Vector3(199.,52.1,452.),45.],
 ["southbound",0,Vector3(186.,49.4,-86.),Vector3(186.,52.5,-68.),46.],
 ["eastbound",0,Vector3(473.,34.8,187.6),Vector3(462.,35.4,187.),43.],
 ["arm",0,Vector3(274.,27.,183.),Vector3(237.,25.,200.),51.],
 ["vaulted",0,Vector3(188.,46.5,150.),Vector3(194.,55.,114.),58.],
 ["keel",0,Vector3(210.,18.,154.),Vector3(208.,44.,112.),54.],
 ["portal",0,Vector3(202.,49.,304.),Vector3(192.,54.,222.),59.],
 ["braided",0,Vector3(281.,89.,111.),Vector3(192.,35.,202.),62.],
 ["crown",0,Vector3(216.,56.,80.),Vector3(190.,54.,184.),54.],
 ["upperfork",0,Vector3(211.,61.,320.),Vector3(195.,49.,206.),56.],
 ["throat",0,Vector3(171.,58.,85.),Vector3(189.,51.,172.),51.],
 ["level",0,Vector3(289.,44.,202.),Vector3(212.,43.,171.),54.],
 ["curl",0,Vector3(266.,43.,157.),Vector3(183.,35.,228.),57.],
 ["northsign",0,Vector3(199.,49.3,286.),Vector3(198.,52.,268.),48.],
 ["back",0,Vector3(200.,52.,254.),Vector3(198.,52.,268.),42.],
 ["localboard",0,Vector3(194.,38.4,273.),Vector3(193.,42.,259.),49.],
 ["ceiling",0,Vector3(216.,23.95,194.),Vector3(228.,26.4,192.),48.],
 ["exit",0,Vector3(478.,32.,187.),Vector3(462.,35.,188.),46.],
 ["splitleft",0,Vector3(186.,50.,83.),Vector3(184.,46.,177.),49.],
 ["canyon",0,Vector3(219.,21.,156.),Vector3(163.,34.,199.),61.],
 ["delta",0,Vector3(142.,69.,168.),Vector3(201.,34.,211.),58.],
 ["above",0,Vector3(182.,122.,153.),Vector3(211.,28.,234.),74.],
 ["fly",0,Vector3(179.,68.,66.),Vector3(203.,34.,218.),61.],
 ["rake",0,Vector3(169.,18.,225.),Vector3(208.,34.,151.),52.],
 ["junction",0,Vector3(196.,1.69,157.),Vector3(180.,31.,210.),59.],
 ["crossing",0,Vector3(185.,5.,141.),Vector3(212.,38.,208.),62.],
 ["corridor",0,Vector3(178.,18.,242.),Vector3(201.,34.,205.),48.],
 ["column",0,Vector3(207.,4.,231.),Vector3(201.,23.,248.),56.],
 ["steel",0,Vector3(216.,26.,239.),Vector3(203.,33.,250.),52.],
 ["stay",0,Vector3(202.,44.,275.),Vector3(232.,48.,229.),53.],
 ["girder",0,Vector3(242.,13.,206.),Vector3(267.,25.,193.),42.],
 ["fan",0,Vector3(272.,36.,151.),Vector3(172.,44.,235.),62.],
 ["view",0,Vector3(238.,61.,174.),Vector3(158.,42.,183.),60.],
 ["edge01",0,Vector3(221.,1.68,203.),Vector3(239.,20.76,195.),52.],
 ["edge02",0,Vector3(220.,12.,207.),Vector3(242.,20.8,194.),41.],
 ["edge03",0,Vector3(198.,1.7,218.),Vector3(192.,34.,253.),58.],
 ["edge04",0,Vector3(210.,23.,281.),Vector3(194.,34.,251.),43.],
 ["soffit01",0,Vector3(227.,1.7,193.),Vector3(239.,20.,192.),52.],
 ["soffit02",0,Vector3(219.,7.53,192.),Vector3(257.,20.,192.),41.],
 ["soffit03",0,Vector3(192.,1.72,265.),Vector3(192.,34.,240.),48.],
 ["soffit04",0,Vector3(289.,1.7,194.),Vector3(274.,19.,192.),47.],
 ["guard03",0,Vector3(262.,23.1,183.),Vector3(272.,23.,187.29),39.],
 ["elbow",0,Vector3(208.,1.7,211.),Vector3(222.,32.,215.),64.],
 ["drain",0,Vector3(252.,1.68,213.),Vector3(267.,23.,210.),49.],
 ["curb",0,Vector3(223.,1.7,248.),Vector3(206.,35.,265.),58.],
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
 ["quay",6,Vector3(267.,61.,103.),Vector3(279.,19.,.0),56.],
 ["advisory",6,Vector3(196.,31.8,6.),Vector3(214.,31.1,9.4),46.],
 ["bend",6,Vector3(276.,31.8,35.8),Vector3(304.,30.,31.),51.],
 ["sea",6,Vector3(335.,54.,-92.),Vector3(262.,20.,.0),58.],
 ["coastal",6,Vector3(273.,39.,65.),Vector3(302.,26.,-5.),58.],
 ["return",6,Vector3(225.,36.,17.),Vector3(288.,26.,32.),52.],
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
