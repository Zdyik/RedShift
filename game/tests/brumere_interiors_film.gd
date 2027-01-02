extends "res://tests/brumere_drive_film.gd"
## A continuous approach to each entrance, with live door motion.
## --resolution 1600x900 --fixed-fps 30 --audio-driver Dummy
func run() -> void:
	output_dir=ARCHIVE+"interiors/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.03
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await take(9,Vector3(0,3.67,136.31),Vector3(0,3.581,148.73),Vector3(0,4.342,141),Vector3(0,7.4,164),68.,"minster")
	await take(4,Vector3(-1.169,3.382,150.03),Vector3(-.78,3.488,154.87),Vector3(-2.64,3.12,152.15),Vector3(0,6.88,171),60.)
	await take(3,Vector3(9.92,3.627,157.08),Vector3(9.91,3.676,160.894),Vector3(11.743,3.26,156.196),Vector3(12.64,5.568,165),63.)
	await take(4,Vector3(-2.31,3.53,159.827),Vector3(.3,3.622,167.848),Vector3(4.74,8.087,170.24),Vector3(0,8.18,176.17),72.)
	await take(5,Vector3(0,3.612,144.689),Vector3(.58,3.691,146.718),Vector3(0,4.289,141),Vector3(0,4.1,141),68.,"minster")
	await take(5,Vector3(46.89,1.696,96.819),Vector3(53.07,1.617,96.81),Vector3(50.4,1.557,96.801),Vector3(56.4,1.61,97.27),64.,"shop")
	await take(4,Vector3(53.79,1.52,96.439),Vector3(55.718,1.473,96.343),Vector3(54.64,1.27,99.93),Vector3(57.616,1.584,97.95),59.)
	await take(5,Vector3(-46.93,1.66,93.34),Vector3(-53.047,1.665,93.31),Vector3(-50.216,1.65,93.31),Vector3(-56.92,1.568,92.845),68.,"home")
	await take(4,Vector3(-54.52,1.52,94.812),Vector3(-53.398,1.236,93.769),Vector3(-57.863,1.334,92.97),Vector3(-54.39,1.381,89.78),58.)
	await take(2,Vector3(-47.901,1.706,93.39),Vector3(-47.29,1.737,93.85),Vector3(-50.2,1.391,93.316),Vector3(-50.25,1.546,93.38),61.,"home")
	stream.close()
	print("Recorded ",frames," frames")
	world.queue_free()
	for i in 3: await process_frame
	quit(int(frames!=1350))


func take(seconds:int,from:Vector3,to:Vector3,first:Vector3,last:Vector3,angle:float,use:="")->void:
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	world.overlay.visible=false
	var site:Vector2=Atlas.CITIES[world.stop]
	var pos:Vector2=site-world.offset
	var anchor:=Vector3(pos.x,world.atlas.grade(site.y),pos.y)
	var door
	if use!="":
		var dist:=INF
		for d in get_nodes_in_group(&"brumere_thresholds"):
			if (use=="minster")!=d.cathedral:continue
			if not d.cathedral and use!=d.get_meta("use"):continue
			var sq:float=d.global_position.distance_squared_to(anchor+from)
			if sq<dist:
				door=d
				dist=sq
		assert(door!=null and dist<36.)
	var waiting:=.0
	if door and not door.target:waiting=.287 if use=="minster" else .253
	lens.current=true
	lens.fov=angle
	for i in range(-13,seconds*30):
		if i==10 and door:
			door.toggle()
			print("Toggle ",use," ",door.target," frame ",frames)
		var f:=maxf(0.,float(i)/(seconds*30.-1.))
		var dolly:=smoothstep(waiting,1.,f)
		lens.position=anchor+from.lerp(to,dolly)
		lens.look_at(anchor+first.lerp(last,smoothstep(0.,1.,f)))
		await RenderingServer.frame_post_draw
		if i<0:continue
		stream.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.967))
		frames+=1
	if door:assert(is_equal_approx(door.fraction,1. if door.target else 0.))
