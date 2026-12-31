extends "res://tests/vesper_optics.gd"
## Register the same lead-bogie station on each run. The scene and its
## normal vehicle batches stay active while sampling the timetable.
const Rail=preload("res://scripts/vesper/skyrail.gd")
const SHOTS:=[
	["local",false,54.,Vector3(17.,2.8,8.9),Vector3(5.,1.08,0.),40.],
	["localcab",false,55.,Vector3(15.,1.64,2.2),Vector3(9.,1.12,.0),49.],
	["locallower",false,49.,Vector3(12.,-4.8,6.5),Vector3(1.,.1,.0),38.],
	["localdoor",false,65.,Vector3(7.,1.44,-6.),Vector3(2.1,1.27,-1.55),40.],
	["locallink",false,59.,Vector3(-4.,.17,6.),Vector3(-7.,1.25,1.3),47.],
	["localglass",false,60.,Vector3(3.,1.77,5.18),Vector3(.69,1.48,1.5),37.],
	["localstreet",false,47.,Vector3(31.,-11.85,11.6),Vector3(4.,.67,0.),38.],
	["meridian",true,128.,Vector3(21.,6.,14.),Vector3(3.,1.1,0.),38.],
	["meridiancab",true,130.,Vector3(16.,2.44,4.73),Vector3(7.48,1.12,.0),43.],
	["meridianroof",true,174.,Vector3(11.,10.,11.),Vector3(1.2,2.,0.),42.],
	["meridianside",true,134.,Vector3(5.,2.,9.),Vector3(.0,1.4,1.65),38.],
	["meridiandoor",true,144.,Vector3(6.7,1.34,5.6),Vector3(3.33,1.28,1.7),42.],
	["meridianlink",true,145.,Vector3(-5.,.3,5.7),Vector3(-7.,.99,1.5),48.],
	["approach",true,218.,Vector3(25.,8.71,22.),Vector3(-7.,1.44,.0),49.],
	["tail",true,42.,Vector3(-18.,3.5,8.),Vector3(-6.,.88,.0),42.],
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
	lens.near=.043
	lens.far=1500.
	var line:=Rail.line(1)
	for v in SHOTS:
		if args.size()>2 and not v[0] in args[2].split(","):continue
		var t:=Transform3D(Basis.IDENTITY,Vector3(v[2],13.56,0.))
		var seconds:float=(v[2]+17.)/24.
		var anchor:=Vector3(53.,.12,6.5)
		if v[1]:
			var station:float=line.chain[Rail.L+1]+v[2]
			seconds=fposmod(station-153.23-174.8-4.5*Rail.PITCH+(9.*Rail.PITCH if v[0]=="tail" else .0),Rail.HEADWAY)/16.8
			t=Rail.pose(line,station,Rail.GAUGE)
			t.origin+=Vector3(.0,1.29,192.)
			anchor=Vector3(288.,.12,276.)
		_look(anchor,0.,0.)
		lens.fov=v[5]
		lens.look_at_from_position(t*v[3],t*v[4])
		lens.make_current()
		await _settle()
		for i in 18:
			await RenderingServer.frame_pre_draw
			if v[1]:
				city.transit.high_line.update(lens.global_position,Vector3.ZERO,seconds)
			else:
				city.transit._elapsed=seconds
				city.transit._trains(anchor,Vector3.ZERO)
			await RenderingServer.frame_post_draw
		var path:=output+str(v[0])+".jpg"
		if root.get_texture().get_image().save_jpg(path,.967)!=OK:
			quit(1)
			return
		print("COACH ",v[0]," ",snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vp),.01)," ms")
	city.queue_free()
	for j in 10:await process_frame
	quit()
