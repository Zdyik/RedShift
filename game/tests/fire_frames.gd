extends RefCounted
static func folder()->String:
	var tag:="before" if "before" in OS.get_cmdline_user_args() else "after"
	var group:="refraction" if "refraction" in OS.get_cmdline_user_args() else "fire"
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/"+group+"/"+tag+"/")
	DirAccess.make_dir_recursive_absolute(d)
	return d

static func shot(view:Window,key:String,motion:=false)->int:
	var d:=folder()
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),true)
	var times:=[]
	for i in 48:
		await RenderingServer.frame_post_draw
		if i>=28:times.append(RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()))
	times.sort()
	var image:=view.get_texture().get_image()
	if image.save_png(d+key+".png")!=OK:return 1
	print("FIRE ",key," gpu_ms ",times[10])
	var args:=OS.get_cmdline_user_args()
	if "refraction" in args:
		if key in ["oven","brick","grill","embers","day","close","gate","wick","mill","loco","mill_side"]:
			return await heat_clip(view,key,d)
		return 0
	if motion and "motion" in args:
		var clip:=Image.create(640*6,360*8,false,Image.FORMAT_RGB8)
		var crop:=Vector2i(640,0) if key=="wick" and "after" in args else (image.get_size()-Vector2i(640,360))/2
		for i in 48:
			await RenderingServer.frame_post_draw
			var frame:=view.get_texture().get_image().get_region(Rect2i(crop,Vector2i(640,360)))
			frame.convert(Image.FORMAT_RGB8)
			clip.blit_rect(frame,Rect2i(0,0,640,360),Vector2i(i%6*640,i/6*360))
		if clip.save_png(d+key+"_motion.png")!=OK:return 1
	if "heatcheck" in args and key in ["day","close","oven","grill"]:
		return await check_heat(view,key,d)
	return 0

# Pair identical paused views with and without only hot-air refraction.
# Keep temporal effects active. Use two reads per state to reject unstable pixels.
static func check_heat(view:Window,key:String,d:String)->int:
	var tree:=view.get_tree()
	var nodes:=tree.get_nodes_in_group("hearth_heat")
	if nodes.is_empty():return 1
	var prior:=Engine.time_scale
	var paused:=tree.paused
	tree.paused=true
	Engine.time_scale=0.
	var frames:Array[Image]=[]
	for label in ["warm","repeat","cold","settled"]:
		for n in nodes:n.visible=label in ["warm","repeat"]
		for i in 26:await RenderingServer.frame_post_draw
		var frame:=view.get_texture().get_image()
		frames.append(frame)
		if label in ["warm","cold"]:frame.save_png(d+key+"_"+label+".png")
	for n in nodes:n.visible=true
	Engine.time_scale=prior
	tree.paused=paused
	var count:=0
	var noise:=0
	var stable:=0
	for y in frames[0].get_height():
		for x in frames[0].get_width():
			var c:=frames[1].get_pixel(x,y)
			var b:=frames[0].get_pixel(x,y)-c
			var a:=frames[2].get_pixel(x,y)-c
			if maxf(absf(b.r),maxf(absf(b.g),absf(b.b)))>.02:noise+=1
			if maxf(absf(a.r),maxf(absf(a.g),absf(a.b)))>.02:
				count+=1
				var e:=frames[3].get_pixel(x,y)-frames[2].get_pixel(x,y)
				if maxf(absf(e.r),maxf(absf(e.g),absf(e.b)))<.008 and maxf(absf(b.r),maxf(absf(b.g),absf(b.b)))<.008:
					stable+=1
	print("HEAT ",key," changed ",count," repeat ",noise," stable ",stable)
	# A live background cannot prove occlusion. hearth_check uses known
	# foreground geometry and a static grid to test it independently.
	return int(stable<100)

# Native pixel crops. Keep the back wall, mortar or horizon above the flame
# within the moving part of the frame. All comparisons use the same framing.
static func heat_clip(view:Window,key:String,d:String)->int:
	var args:=OS.get_cmdline_user_args()
	var crop:=Vector2i(256,16)
	if key=="wick":crop=Vector2i(512,0)
	if key in ["mill","mill_side","loco","brick"]:crop=Vector2i(256,144)
	if key=="grill":crop=Vector2i(256,24)
	if key=="embers":crop=Vector2i(256,174)
	var clip:=Image.create(768*8,432*8,false,Image.FORMAT_RGB8)
	for i in 64:
		await RenderingServer.frame_post_draw
		var region:=view.get_texture().get_image().get_region(Rect2i(crop,Vector2i(768,432)))
		region.convert(Image.FORMAT_RGB8)
		clip.blit_rect(region,Rect2i(0,0,768,432),Vector2i((i%8)*768,(i/8)*432))
		if "fast" in args and i==7:return 0
	return int(clip.save_webp(d+key+".webp",true,.96)!=OK)
