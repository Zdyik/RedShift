extends "res://tests/vesper_optics.gd"
## High and street-level views of three signed transfer districts.
const CAMERAS:=[
	["spine",0,Vector3(189.,3.6,234.),Vector3(198.,17.,192.),66.],
	["rise",0,Vector3(209.,2.1,208.),Vector3(237.,20.,237.),71.],
	["signal",0,Vector3(207.,12.,218.),Vector3(192.,14.,199.),56.],
	["loop",0,Vector3(338.,69.,328.),Vector3(230.,19.,222.),56.],
	["orbit",0,Vector3(226.,65.,218.),Vector3(244.,14.,251.),76.],
	["north",0,Vector3(179.,51.,203.),Vector3(249.,21.,251.),66.],
	["branch",0,Vector3(211.,43.,359.),Vector3(219.,27.,255.),49.],
	["guide",0,Vector3(194.,38.1,348.),Vector3(214.,35.,268.),50.],
	["ring",0,Vector3(318.,36.,210.),Vector3(256.,30.,245.),48.],
	["merge",0,Vector3(340.,32.,220.),Vector3(242.,21.,198.),43.],
	["canopy",0,Vector3(328.,2.,364.),Vector3(328.,10.,317.),53.],
	["yard",0,Vector3(341.,1.04,345.),Vector3(323.,2.35,333.),44.],
	["night",0,Vector3(247.,2.,363.),Vector3(247.,4.,352.),54.],
	["loopside",0,Vector3(272.,35.,314.),Vector3(224.,30.,216.),46.],
	["saw",0,Vector3(291.,48.,186.),Vector3(217.,23.,218.),46.],
	["lift",0,Vector3(299.,1.64,325.),Vector3(249.,25.,245.),53.],
	["court",0,Vector3(368.,30.,364.),Vector3(263.,22.,273.),52.],
	["on",0,Vector3(-957.,1.56,371.),Vector3(-948.,2.91,301.),35.],
	["entry",0,Vector3(-872.,42.,326.),Vector3(-946.,10.,239.),49.],
	["exit",0,Vector3(-621.,38.,290.),Vector3(-652.,12.,238.),70.],
	["feeder",0,Vector3(-768.,98.,376.),Vector3(-770.,9.,237.),73.],
	["ramps",1,Vector3(314.,68.,333.),Vector3(224.,16.,214.),52.],
	["port",1,Vector3(242.,18.,233.),Vector3(190.,20.,192.),53.],
	["double",2,Vector3(355.,64.,317.),Vector3(230.,21.,226.),48.],
	["helix",2,Vector3(317.,19.,310.),Vector3(240.,27.,246.),43.],
	["under",2,Vector3(197.,1.72,220.),Vector3(191.,9.,189.),61.],
	["rainline",0,Vector3(330.,1.72,318.),Vector3(247.,49.,247.),72.],
	["crosswalk",0,Vector3(199.5,1.68,256.),Vector3(211.,23.,194.),64.],
	["below",0,Vector3(211.,1.64,312.),Vector3(250.,42.,246.),71.],
	["trunk",0,Vector3(266.,1.72,352.),Vector3(235.,36.,234.),58.],
	["valley",0,Vector3(360.,108.,341.),Vector3(234.,47.,226.),55.],
	["approach",0,Vector3(196.,39.,358.),Vector3(218.,48.,216.),48.],
	["gantry",0,Vector3(307.,29.,311.),Vector3(234.,47.,220.),62.],
	["crossrail",0,Vector3(351.,69.,320.),Vector3(231.,43.,251.),48.],
	["arcade",0,Vector3(-873.,21.,329.),Vector3(-959.,45.,202.),45.],
	["kiln",1,Vector3(232.,1.72,297.),Vector3(197.,24.,192.),62.],
	["canyon",1,Vector3(331.,64.,312.),Vector3(225.,44.,227.),53.],
	["mast",2,Vector3(341.,1.68,333.),Vector3(250.,58.,245.),58.],
	["coils",2,Vector3(253.,42.,328.),Vector3(231.,48.,224.),59.],
	["highpass",2,Vector3(344.,108.,320.),Vector3(236.,59.,239.),61.],
	["stride",0,Vector3(183.,1.7,306.),Vector3(205.,29.,195.),52.],
	["cables",0,Vector3(204.,1.68,268.),Vector3(245.,46.,241.),74.],
	["district",0,Vector3(213.,1.68,215.),Vector3(245.,43.,247.),83.],
	["trains",0,Vector3(200.,68.,339.),Vector3(242.,43.,243.),53.],
	["braids",0,Vector3(191.,61.,321.),Vector3(239.,31.,242.),45.],
	["haze",0,Vector3(219.,1.7,244.),Vector3(219.,22.,190.),69.],
	["dusk",0,Vector3(181.,1.7,228.),Vector3(202.,15.,191.),58.],
	["arch",0,Vector3(-786.,68.,363.),Vector3(-863.,64.,282.),56.],
	["cliff",0,Vector3(295.,1.7,298.),Vector3(251.,45.,250.),75.],
	["traffic",0,Vector3(194.,38.4,270.),Vector3(200.,36.,156.),37.],
	["lanes",0,Vector3(192.,7.5,382.),Vector3(192.,3.,196.),31.],
	["spire",2,Vector3(204.,26.,317.),Vector3(242.,56.,232.),78.],
	["blade",2,Vector3(258.,84.,347.),Vector3(240.,58.,227.),58.],
	["pier",2,Vector3(284.,1.7,339.),Vector3(238.,39.,244.),64.],
	["terminal",0,Vector3(183.,1.72,269.),Vector3(226.,34.,191.),55.],
	["volume",0,Vector3(212.,1.72,259.),Vector3(241.,41.,231.),77.],
	["street",0,Vector3(187.,1.74,327.),Vector3(199.,24.,190.),37.],
	["crossing",0,Vector3(201.,1.67,352.),Vector3(212.,19.,174.),37.],
	["vault",0,Vector3(240.,1.69,295.),Vector3(225.,32.,198.),55.],
	["flyover",0,Vector3(234.,49.,353.),Vector3(230.,39.,233.),47.],
	["railbed",0,Vector3(230.,79.,335.),Vector3(295.,54.,262.),49.],
	["metro",0,Vector3(322.,56.,342.),Vector3(246.,58.,254.),57.],
	["depot",0,Vector3(363.,1.68,329.),Vector3(243.,50.,242.),53.],
	["sky",0,Vector3(182.,64.,368.),Vector3(242.,50.,249.),58.],
	["twilight",0,Vector3(185.,1.7,204.),Vector3(239.,26.,199.),58.],
	["brass",5,Vector3(207.,1.72,279.),Vector3(240.,37.,213.),76.],
	["saffron",5,Vector3(190.,64.,350.),Vector3(237.,49.,232.),51.],
	["survey",0,Vector3(185.,81.,353.),Vector3(244.,49.,244.),64.],
	["harbor",1,Vector3(185.,81.,353.),Vector3(244.,49.,244.),64.],
	["zenith",2,Vector3(185.,81.,353.),Vector3(244.,49.,244.),64.],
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
	for v in CAMERAS:
		if args.size()>2 and not v[0] in args[2].split(","):continue
		if district!=v[1]:
			district=v[1]
			city.arrive(Plan.STOPS[district])
			await _settle()
		var eye:Vector3=v[2]
		var anchor:=Vector3(clampf(eye.x,211.,365.),.125,clampf(eye.z,212.,359.))
		if eye.x<0.:anchor.x=clampf(eye.x,-935.,-602.)
		_look(anchor,0.,0.)
		lens.fov=v[4]
		lens.look_at_from_position(eye,v[3])
		lens.make_current()
		await _settle()
		await _snap(v[0])
	city.queue_free()
	for j in 10:await process_frame
	quit()
