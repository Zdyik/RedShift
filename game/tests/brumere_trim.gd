extends "res://tests/brumere_views.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync -s res://tests/brumere_trim.gd -- review tag=after
## Lock the lenses to street coordinates, independent of the presence of rail geometry.
const SHOTS := [
	[0,"rail",Vector3(44.6,6.34,106.7),Vector3(49.6,5.3,99.8),42.],
	[0,"return",Vector3(46.3,9.8,93.2),Vector3(50.,9.52,99.3),50.],
	[0,"brick",Vector3(45.1,10.55,53.6),Vector3(50.,10.1,57.1),45.],
	[0,"underside",Vector3(43.65,3.34,58.9),Vector3(49.5,5.88,62.),53.],
	[2,"stone",Vector3(44.5,10.64,98.),Vector3(50.,10.2,94.8),46.],
	[2,"sill",Vector3(45.55,7.25,93.35),Vector3(50.,5.21,99.1),44.],
	[4,"arch",Vector3(43.4,8.6,103.2),Vector3(50.,10.7,96.2),49.],
	[4,"iron",Vector3(42.1,5.35,95.1),Vector3(50.,5.66,99.5),42.],
]

func run() -> void:
	seed(80641)
	var tag:="before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	var edges:="edges" in OS.get_cmdline_user_args()
	output_dir="res://../qa/evidence/"+("relief2/" if "relief2" in OS.get_cmdline_user_args() else "edge_craft/" if edges else "facade_trim/")+tag+"/"
	if "ad" in OS.get_cmdline_user_args():output_dir="res://../qa/evidence/ad/brumere/"
	if "bc" in OS.get_cmdline_user_args():output_dir="res://../qa/evidence/bc/brumere/"
	var folder:=ProjectSettings.globalize_path(output_dir)
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_error("Cannot create "+folder)
		quit(1)
		return
	root.add_child(lens)
	lens.near=.12
	lens.far=4500.
	var active:=-1
	var views:=SHOTS.duplicate()
	if "bc" in OS.get_cmdline_user_args():
		for base:Array in SHOTS:
			if base[1] not in ["iron","return"]:continue
			for shift:float in [-2.,0.,2.]:
				views.append([base[0],base[1]+"_shift"+str(int(shift)),base[3]+Vector3(-5.,.19,shift),base[3],51.])
	if edges and tag=="after":
		views.insert(6,[2,"quoin",Vector3(46.85,7.86,110.4),Vector3(50.18,7.49,108.56),42.])
	for shot in views:
		if active!=shot[0]:
			active=shot[0]
			await start_fixture(active)
			world.walker.process_mode=Node.PROCESS_MODE_DISABLED
			world.walker.visible=false
			world.overlay.visible=false
		var site:Vector2=Atlas.CITIES[active]
		var centre:Vector2=site-world.offset
		var origin:=Vector3(centre.x,world.atlas.grade(site.y),centre.y)
		lens.look_at_from_position(origin+shot[2],origin+shot[3])
		lens.fov=shot[4]
		lens.current=true
		lens.reset_physics_interpolation()
		for frame in 40: await RenderingServer.frame_post_draw
		var key:String="brume_"+shot[1]
		if root.get_camera_3d()!=lens or root.get_texture().get_image().save_png(folder+key+".png")!=OK:
			push_error("Cannot capture "+key)
			quit(1)
			return
		print("TRIM ",key," city ",active," eye ",lens.position," draws ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		await process_frame
	world.queue_free()
	lens.queue_free()
	for frame in 10: await process_frame
	print("BRUMERE TRIM OK")
	quit()
