extends "res://tests/vesper_optics.gd"
## Fixed inspection lenses in district-relative metres. No staged vehicles.
const SHOTS:=[
 ["lane",0,Vector3(264.,24.16,188.8),Vector3(276.,23.31,187.32),49.],
 ["outer",0,Vector3(262.,23.1,183.),Vector3(272.,23.,187.29),39.],
 ["roses",0,Vector3(269.,24.32,186.16),Vector3(271.,23.76,186.92),43.],
 ["macro",0,Vector3(265.2,24.17,188.02),Vector3(265.,23.87,186.95),42.],
 ["night",0,Vector3(188.6,38.18,310.),Vector3(187.36,37.3,300.),44.],
 ["upper",0,Vector3(185.55,37.56,304.),Vector3(187.,37.9,294.),42.],
 ["road",0,Vector3(217.,7.96,198.7),Vector3(233.,6.25,199.6),50.],
 ["terrace",0,Vector3(226.,7.28,203.),Vector3(238.,6.,199.7),50.],
 ["low",0,Vector3(214.,1.69,204.),Vector3(192.,5.87,199.6),48.],
 ["slope",0,Vector3(237.,1.68,205.),Vector3(251.,4.8,199.),55.],
 ["arc",0,Vector3(208.,1.7,211.),Vector3(222.,32.,215.),64.],
 ["bridge",0,Vector3(220.,12.,207.),Vector3(242.,20.8,194.),41.],
 ["bend",0,Vector3(223.,26.6,222.),Vector3(209.,28.,235.),53.],
 ["round",0,Vector3(229.,32.,234.),Vector3(208.,28.,251.),56.],
 ["market",0,Vector3(181.,1.7,228.),Vector3(202.,15.,191.),58.],
 ["sky",0,Vector3(265.,63.,296.),Vector3(290.,63.8,287.),49.],
 ["line",0,Vector3(299.,60.5,280.),Vector3(276.,64.,309.),48.],
 ["power",0,Vector3(300.6,60.5,279.2),Vector3(276.,64.,309.),48.],
 ["curve",0,Vector3(303.58,60.5,271.82),Vector3(277.5,63.6,306.2),46.],
 ["catenary",0,Vector3(303.58,60.5,271.82),Vector3(282.5,64.3,301.7),42.],
 ["side",0,Vector3(275.,66.,301.),Vector3(286.,63.,283.),36.],
 ["span",0,Vector3(281.,68.,321.),Vector3(289.,62.,288.),51.],
 ["trunk",0,Vector3(5.,1.67,47.),Vector3(9.,6.4,67.),57.],
 ["marketlane",0,Vector3(4.,1.7,75.),Vector3(9.26,8.5,93.),64.],
 ["rail",0,Vector3(33.,12.8,10.),Vector3(51.,17.6,1.8),44.],
 ["railhub",0,Vector3(40.,16.2,6.5),Vector3(48.,17.8,2.1),45.],
 ["railwalk",0,Vector3(63.,1.7,10.8),Vector3(79.,15.,2.6),53.],
 ["kiln",1,Vector3(5.,1.67,47.),Vector3(9.,6.4,67.),57.],
 ["port",1,Vector3(6.2,2.1,72.),Vector3(9.,7.85,87.),56.],
 ["dock",1,Vector3(33.,12.8,10.),Vector3(51.,17.6,1.8),44.],
 ["zenith",2,Vector3(5.4,1.72,46.),Vector3(9.26,8.1,62.),65.],
 ["crown",2,Vector3(226.,22.,265.),Vector3(249.,27.,289.),48.],
 ["dusk",3,Vector3(4.,1.7,75.),Vector3(9.26,8.5,93.),64.],
 ["park",4,Vector3(264.,24.16,188.8),Vector3(276.,23.31,187.32),49.],
 ["brass",5,Vector3(5.4,1.72,46.),Vector3(9.26,8.1,62.),65.],
 ["cross",5,Vector3(1.2,3.4,81.),Vector3(6.,10.,94.),62.],
 ["loom",5,Vector3(5.3,8.7,53.),Vector3(9.26,9.,58.),50.],
 ["cable",5,Vector3(10.4,1.67,69.),Vector3(9.,6.2,43.),65.],
 ["alley",5,Vector3(6.,6.21,66.),Vector3(9.26,8.2,52.),54.],
 ["aging",5,Vector3(11.,2.1,61.),Vector3(9.26,4.35,57.5),52.],
 ["junk",5,Vector3(40.,16.2,6.5),Vector3(48.,17.8,2.1),45.],
 ["service",5,Vector3(20.,1.68,96.),Vector3(44.,7.55,96.),56.],
 ["door",5,Vector3(7.41,2.51,56.8),Vector3(9.26,3.54,57.54),43.],
 ["pot",5,Vector3(6.9,9.62,60.24),Vector3(9.26,10.7,57.66),51.],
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
		_look(Vector3(216.,.13,214.) if eye.z>170. else Vector3(6.,.02,55.),0.,0.)
		lens.fov=v[4]
		lens.look_at_from_position(eye,v[3])
		lens.make_current()
		await _settle()
		await _snap(v[0])
	city.queue_free()
	for j in 10:await process_frame
	quit()
