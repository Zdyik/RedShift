extends RefCounted
const Air=preload("res://scripts/local_air.gd")
const Wake=preload("res://scripts/grass_wake.gd")
const DIR:="res://../qa/evidence/air/"
const CLIP:=Vector2i(640,360)

static func capture(view:Window,lens:Camera3D,key:String,motion:=false,walk:=Vector3.INF)->int:
	if "climate" in OS.get_cmdline_user_args():
		return await preload("weather_review.gd").capture(view,lens,key)
	if "front" in OS.get_cmdline_user_args():
		return await preload("air_front_review.gd").capture(view,lens,key)
	var folder:=ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(folder)
	var failures:=0
	var original:=Engine.time_scale
	var rid:=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	for i in 48:await RenderingServer.frame_post_draw
	if lens!=view.get_camera_3d():
		printerr("FAIL camera ",key)
		return 1
	var pockets:=view.get_tree().get_nodes_in_group(Air.GROUP).filter(func(n):return n.is_visible_in_tree())
	var near_count:=0
	for n:FogVolume in pockets:
		if n.global_position.distance_to(lens.global_position)<58.:near_count+=1
	# Stop the weather clock in BOTH images. Use complete temporal cycles
	# so the FSR2 phase and the pose of the foreground match.
	# Suspend physics too. Some gameplay integrators compute velocities
	# from positions and must never be asked to process a zero timestep.
	var suspended:=view.get_tree().paused
	view.get_tree().paused=true
	Engine.time_scale=0.
	var frames:Array[Image]=[]
	var times:=[]
	for state in ["off","on","repeat"]:
		for n:FogVolume in pockets:n.visible=state!="off"
		var costs:=[]
		for i in 48:
			await RenderingServer.frame_post_draw
			if i>=32:costs.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		costs.sort()
		times.append(snappedf(costs[8],.01))
		var img:=view.get_texture().get_image()
		frames.append(img)
		if state!="repeat" and img.save_png(folder+key+"_"+state+".png")!=OK:failures+=1
	if walk.is_finite() and motion:
		failures+=await _test_wake(view,walk,frames[2],folder+key)
	Engine.time_scale=original
	view.get_tree().paused=suspended
	var total:=0
	var changed:=0
	var drift:=0.
	var error:=0.
	var sign:=0.
	var max_delta:=0.
	var size:=frames[0].get_size()
	for y in range(6,size.y-6,3):
		for x in range(6,size.x-6,3):
			var off:=frames[0].get_pixel(x,y).get_luminance()
			var on:=frames[1].get_pixel(x,y).get_luminance()
			var repeat:=frames[2].get_pixel(x,y).get_luminance()
			var delta:=(on-off)*255.
			if absf(delta)>2.:changed+=1
			error+=absf(delta)
			max_delta=maxf(max_delta,absf(delta))
			sign+=delta
			drift+=absf(repeat-on)*255.
			total+=1
	print("AIR ",key," near ",near_count," fog delta ",snappedf(error/total,.001)," signed ",snappedf(sign/total,.001)," repeat ",snappedf(drift/total,.001)," over2 ",snappedf(100.*changed/total,.01)," max ",snappedf(max_delta,.1)," GPU ",times," size ",size)
	if motion:
		var clip:=Image.create(CLIP.x*6,CLIP.y*6,false,Image.FORMAT_RGB8)
		var region:=Rect2i((size-CLIP)/2,CLIP)
		var wake:=Wake.new()
		var energy:=0.
		var previous:Image
		for i in 36:
			for half in 2:
				if walk.is_finite():
					var t:=float(i*2+half)/30.
					wake.follow(walk+Vector3.RIGHT*(t-1.1)*2.7,1./30.,t<1.78)
				await RenderingServer.frame_post_draw
			var part:=view.get_texture().get_image().get_region(region)
			part.convert(Image.FORMAT_RGB8)
			clip.blit_rect(part,Rect2i(Vector2i.ZERO,CLIP),Vector2i(i%6*CLIP.x,i/6*CLIP.y))
			if previous:
				for y in range(0,CLIP.y,8):
					for x in range(0,CLIP.x,8):
						energy+=absf(part.get_pixel(x,y).get_luminance()-previous.get_pixel(x,y).get_luminance())
			previous=part
		wake.clear()
		if energy<.01 or clip.save_png(folder+key+"_motion.png")!=OK:failures+=1
		print("MOTION ",key," frames 36 drift ",snappedf(energy*255./(80.*45.*35.),.001))
	return failures

static func _test_wake(view:Window,foot:Vector3,reference:Image,prefix:String)->int:
	# Change only the live player's trail uniforms with the game clock frozen.
	# A windy meadow must not make this test pass on its own.
	var probe:=Wake.new()
	for i in 34:probe.follow(foot+Vector3.RIGHT*(i-33)*.11,1./30.,true)
	var counts:=[]
	for state in ["contact","released"]:
		if state=="released":
			for i in 35:probe.follow(foot,1./30.,false)
		for j in 48:await RenderingServer.frame_post_draw
		var frame:=view.get_texture().get_image()
		if frame.save_png(prefix+"_"+state+".png")!=OK:return 1
		var diff:=0
		for y in range(frame.get_height()/4,frame.get_height()*3/4):
			for x in range(frame.get_width()/4,frame.get_width()*3/4):
				if absf(reference.get_pixel(x,y).get_luminance()-frame.get_pixel(x,y).get_luminance())>.035:
					diff+=1
		counts.append(diff)
	probe.clear()
	print("WAKE changed pixels contact / released ",counts)
	return int(counts[0]<counts[1]*2+100)
