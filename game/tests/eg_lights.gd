extends "res://tests/vesper_blocks.gd"
## --fixed-fps 24 --resolution 1280x720 -- review [before] [motion] [steady] [crossing]
var failed_shots:=0

func _record(id:String,lens:Camera3D)->void:
	lens.reset_physics_interpolation()
	for i in 18:await RenderingServer.frame_post_draw
	var args:=OS.get_cmdline_user_args()
	var sequence:=["cross3","shop0","rise4","frontal"] if "crossing" in args else ["vista3","shop0","rise4"]
	var moving:bool="motion" in args and id in sequence
	var steady:bool="steady" in args
	var frames:=(192 if steady else 288) if moving else 1
	var start_pose:=lens.global_transform
	var travel:float={"vista3":27.,"rise4":11.,"shop0":3.5,"cross3":3.3,"frontal":4.5}.get(id,0.)
	var colours:={}
	var phases:={}
	var changed:={}
	for frame in frames:
		if steady and moving and frame>=72:
			var t:=smoothstep(0.,1.,(frame-72.)/119.)
			lens.global_position=start_pose.origin+start_pose.basis.x*travel*t
		await RenderingServer.frame_post_draw
		if not steady and frame%2==1:continue
		if id.begins_with("shop"):
			for j in range(1,city.weather.lamps.size(),2):
				var light:Light3D=city.weather.lamps[j]
				if not light.visible:continue
				if frame==0:
					colours[j]=light.light_color
					phases[light.light_color.to_rgba32()]=true
				elif colours.has(j) and not light.light_color.is_equal_approx(colours[j]):
					changed[j]=true
		var key:=id if frame==0 else "%s_%03d"%[id,frame if steady else frame/2]
		if root.get_camera_3d()!=lens or root.get_texture().get_image().save_jpg(output+key+".jpg",.95)!=OK:
			failed_shots+=1
	if id.begins_with("shop"):
		print("FRONTAGE ",id," lights ",colours.size()," keys ",phases.size()," moving ",changed.size())
		if colours.is_empty() or ("before" not in args and not changed.is_empty()):failed_shots+=1
	print("LIGHTS ",id," camera frames ",frames," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func _run() -> void:
	seed(83041)
	Engine.max_fps=0
	var args:=OS.get_cmdline_user_args()
	output=ProjectSettings.globalize_path("res://../qa/evidence/eg/"+("before/" if "before" in args else "")+"neon/")
	if "quick" in args:output=ProjectSettings.globalize_path("res://../qa/evidence/eg/study/")
	if "steady" in args:
		var folder:="before" if "before" in args else ("study" if "quick" in args else "after")
		output=ProjectSettings.globalize_path("res://../qa/evidence/lighting/"+folder+"/")
		if "crossing" in args:
			output=ProjectSettings.globalize_path("res://../qa/evidence/lighting/"+("pilot/" if "quick" in args else "crossing/"))
			if "baseline" in args:output=ProjectSettings.globalize_path("res://../qa/evidence/lighting/firstlook/")
	DirAccess.make_dir_recursive_absolute(output)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	for zone in [0,3,4,1,2,5]:
		if "quick" in args and zone not in [0,3,4]:continue
		await _district(zone)
		await _view("vista"+str(zone),Vector3(0.,186.,0.),Vector3(250.,55.,-381.),42.)
		await _view("rise"+str(zone),Vector3(0.,69.,0.),Vector3(72.,119.,-98.),67.)
		await _view("walk"+str(zone),Vector3(4.,1.76,43.),Vector3(16.,51.,-36.),66.)
		await _view("shop"+str(zone),Vector3(-4.6,1.68,30.),Vector3(5.4,3.57,-2.6),70.)
		if "crossing" in args:
			await _view("cross"+str(zone),Vector3(8.7,2.32,8.),Vector3(-16.,10.,-16.),64.)
			await _view("lane"+str(zone),Vector3(9.9,1.86,-27.),Vector3(7.,6.,-92.),54.)
		if "detail" in args:
			var wall:=_wall(zone)
			if wall.is_empty():
				failed_shots+=1
				continue
			var aim:Vector3=wall[0]
			var face:Vector3=wall[1]
			var eye:=aim+face*17.+face.cross(Vector3.UP)*9.-Vector3.UP*4.5
			await _view("detail"+str(zone),eye,aim,48.)
	if "crossing" in args:
		for shot in [[1,"glass",0,16.,-11.,-2.8,52.],[1,"frontal",0,19.,2.,1.,50.],[1,"grazing",0,9.,17.,-4.,61.],[4,"polar",2,19.,8.,-1.2,52.]]:
			var lot:=_locate(shot[0],shot[2])
			if lot.is_empty():
				failed_shots+=1
				continue
			if city.origin!=lot[0]:
				city.arrive(lot[0])
				await _settle()
			await _inspect(shot,lot)
	city.queue_free()
	for i in 8:await process_frame
	print("NEON ",failed_shots," failures")
	quit(int(failed_shots>0))
