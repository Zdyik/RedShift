extends "res://tests/jinglan_photo.gd"

func run()->void:
	seed(80641)
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.headless=true
	world.photo="base" not in OS.get_cmdline_user_args()
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.overlay.hide()
	world.set_process(false)
	root.add_child(camera)
	camera.far=5100.
	camera.near=.06
	camera.current=true
	timing=true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var label:="before" if "before" in OS.get_cmdline_user_args() else "after"
	if not world.photo:label+="_base"
	if "separate" in OS.get_cmdline_user_args():label+="_no_gi"
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/basins/"+label+"/")
	DirAccess.make_dir_recursive_absolute(d)
	for item in [
		["garden",0,Vector3(91.64,1.66,89.94),Vector3(94,.42,79.6),53.,0],
		["pad",0,Vector3(99.64,1.15,84.21),Vector3(97.4,.29,82.5),50.,0],
		["palace",0,Vector3(57.,1.4,169.61),Vector3(55.2,.42,157.2),53.,0],
		["wall",0,Vector3(17.4,1.66,517.),Vector3(19,.5,501.),52.,0],
		["night",0,Vector3(14,1.47,512.),Vector3(21,.3,504.),49.,2],
		["lamp",1,Vector3(7.5,1.48,30.),Vector3(13,.44,25),53.,1],
		["bridge",1,Vector3(136,1.6,166.9),Vector3(118,.6,158),49.,0],
		["hull",1,Vector3(142.1,1.2,167.2),Vector3(146,.53,162.5),54.,0],
		["well",0,Vector3(94.4,1.83,519.65),Vector3(93,.79,519.),48.,0],
		["rain",0,Vector3(92.3,1.46,89.24),Vector3(95.,.16,81.),49.,3],
		["river",1,Vector3(30,1.5,694),Vector3(-13,5.8,640),54.,0],
		["quay_pad",1,Vector3(126,-1.8,642.1),Vector3(116,-3.81,637.4),53.,0],
		["quay_leaf",1,Vector3(114.53,-2.85,635.93),Vector3(113,-3.81,634.6),48.,0]]:
		var args:=OS.get_cmdline_user_args()
		if "pick" in args and not item[0] in args:continue
		await shoot("pond",item)
		for i in 26:await RenderingServer.frame_post_draw
		if "motion" not in args and root.get_texture().get_image().save_png(d+item[0]+".png")!=OK:faults+=1
		if "motion" in args and item[0] in ["garden","bridge","rain","pad"]:
			await _clip(d,item[0])
			if item[0]=="pad" and label=="after":await _clip(d,"wade")
	world.queue_free()
	for i in 10:await process_frame
	print("BASINS ",faults," failures")
	quit(int(faults>0))

# Match the native crop of the archived frames. On the second pass through
# the lilies inject footsteps via the gameplay solver without a hero in frame.
func _clip(d:String,key:String):
	var clip:=Image.create(768*8,432*8,false,Image.FORMAT_RGB8)
	var origin:Vector2=world.atlas.sites[SITES[0]].pos
	for i in 64:
		if key=="wade":
			var p:=origin+Vector2(97.8,83.48-i*.051)
			var wet:bool=world.district.in_basin(p,4.09) and i<=42
			if i<42 and not wet:faults+=1
			world.ground.current.wade(1./30.,p,wet,false,0.,true)
		await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image().get_region(Rect2i(256,16,768,432))
		frame.convert(Image.FORMAT_RGB8)
		clip.blit_rect(frame,Rect2i(0,0,768,432),Vector2i(i%8*768,i/8*432))
	if key=="wade":
		var mat:ShaderMaterial=world.district.settlements._street.pools.water
		var domain:Vector4=mat.get_shader_parameter("wake_domain")
		print("Footstep field ",domain)
		if domain.z<=0. or domain.w<=0.:faults+=1
	if clip.save_webp(d+key+".webp",true,.96)!=OK:faults+=1
