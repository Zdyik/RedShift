extends "res://tests/brumere_views.gd"
## --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60
var args:=OS.get_cmdline_user_args()
var faults:=0

func run()->void:
	seed(80641)
	output_dir=preload("bounce_compare.gd").DIR
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	lens.far=4500.
	lens.near=.06
	root.add_child(lens)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for stop_id in [6,0]:
		if stop_id==6 and "town" in args:continue
		if stop_id==0 and "short" in args:break
		await start_fixture(stop_id)
		world.walker.process_mode=Node.PROCESS_MODE_DISABLED
		world.walker.visible=false
		world.overlay.hide()
		lens.current=true
		var site:Vector2=Atlas.CITIES[0] if stop_id==0 else Atlas.SWITCH
		var at:=Vector3(site.x-world.offset.x,world.atlas.grade(site.y),site.y-world.offset.y)
		var env:Environment=world.sky.environment
		print("BOUNCE ",env.sdfgi_enabled," sources ",get_nodes_in_group(&"surface_bounce_source").size()," max range ",env.sdfgi_max_distance)
		if not env.sdfgi_enabled:
			push_error("High detail with Forward+ required")
			quit(1)
			return
		if stop_id==6:
			await compare("junction",at+Vector3(-6.,1.7,2.8),at+Vector3(.4,2.1,11.3),58.)
			await compare("brick",at+Vector3(-.1,1.7,8.65),at+Vector3(2.2,1.4,11.3),44.)
			var tree:=Vector2(2207.117,9.375337)
			var birch:=Vector3(tree.x-world.offset.x,world.atlas.sample(tree).x,tree.y-world.offset.y)
			await compare("birch",birch+Vector3(3.4,1.68,6.3),birch+Vector3(0,1.7,0),52.)
		else:
			await compare("street",at+Vector3(45.1,10.55,53.6),at+Vector3(50.,10.1,57.1),45.)
			await compare("arch",at+Vector3(43.65,3.34,58.9),at+Vector3(49.5,5.88,62.),53.)
			await compare("hall",at+Vector3(-22.42,1.79,60.93),at+Vector3(-23.,1.65,59.09),60.)
	world.queue_free()
	lens.queue_free()
	for i in 6:await process_frame
	quit(faults)

func compare(key:String,eye:Vector3,aim:Vector3,fov:float)->void:
	var env:Environment=world.sky.environment
	lens.position=eye
	lens.look_at(aim)
	lens.fov=fov
	world.sky.track(world.offset,world.atlas,lens)
	faults+=await preload("bounce_compare.gd").pair(root,env,key)
