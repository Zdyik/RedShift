extends "res://tests/jinglan_photo.gd"
## --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_wet.gd
## -- before gravel spray shore   (or after)
const EDGES := [
	["gravel", Vector3(-48.56,-5.08,694.1), Vector3(-47.53,-5.91,694.37), 56.],
	["spray", Vector3(-130.3,SKY_DECK+2.8,333.9), Vector3(-125.6,SKY_DECK+0.4,327.8), 33.],
	["shore", Vector3(-46.8,-3.37,702.01), Vector3(-46.77,-3.84,703.46), 36.]
]

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var revision := "before" if "before" in args else "after"
	var folder := ProjectSettings.globalize_path("res://../qa/liquids8/jing/"+revision+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .027
	for row in EDGES:
		var shot: String = row[0]
		if shot not in args: continue
		var base := "base" in args
		var dir := folder+shot+("_base" if base else "")+"/"
		DirAccess.make_dir_recursive_absolute(dir)
		world = preload("res://worlds/jing/jinglan.tscn").instantiate() if base else preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
		world.photo = not base
		world.headless = true
		root.add_child(world)
		world.sfx.streams["jing_splash"] = null
		world.set_process_input(false)
		world.set_physics_process(false)
		world.set_process(false)
		world.active_site = SITES[0]
		var site: Dictionary = world.atlas.sites[world.active_site]
		var eye: Vector3 = row[1]
		var p: Vector2 = site.pos + Vector2(eye.x,eye.z)
		world.arriving = true
		world._rebase(p)
		var delta: Vector2 = site.pos-world.offset
		var anchor := Vector3(delta.x,world.atlas.site_y(site),delta.y)
		world.walker.position = anchor+eye
		world.walker.yaw = 90.
		world._plan(p)
		world._advance(30000000)
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.walker.hide()
		world.overlay.hide()
		world.overhead = false
		camera.current = true
		camera.fov = row[3]
		await physics_frame
		var aim: Vector3 = anchor+row[2]
		var start := anchor+eye
		var motion := Vector3(.42,.061,.026)
		var follow := .24
		if shot=="gravel":
			start=Vector3(delta.x,0.,delta.y)+eye
			aim=Vector3(delta.x,0.,delta.y)+row[2]
			motion=Vector3(1.42,.15,.24)
			follow=1.0
		if shot=="spray":
			var nearest := 500.
			for root_node: Node3D in world.find_children("MountainSpring*","Node3D",true,false):
				var d := root_node.global_position.distance_to(aim)
				if d>=nearest: continue
				nearest = d
				start = root_node.global_transform*Vector3(.24,.57,-.31)
				aim = root_node.global_transform*Vector3(1.16,.245,-2.31)
				motion=root_node.global_transform.basis*Vector3(.51,.09,.18)
			if nearest>6.:
				printerr("Missing spring. Distance ",nearest)
				faults += 1
		camera.position = start
		camera.look_at(aim)
		world.ground.centre_water(p)
		camera.reset_physics_interpolation()
		for i in 17: await RenderingServer.frame_post_draw
		for frame in (1 if "check" in args else 90):
			var shift := motion*smoothstep(.0,1.,frame/89.)
			camera.position = start+shift
			camera.look_at(aim+follow*shift)
			await RenderingServer.frame_post_draw
			var png := root.get_texture().get_image()
			var ok: bool = png.get_size()==Vector2i(1600,900) and camera.current and not world.arriving
			if not ok or png.save_jpg(dir+str(frame)+".jpg",.95)!=OK:
				printerr("FAIL ",shot," ",frame)
				faults += 1
				break
			if frame in [0,45,89]:
				print(shot," ",frame," eye ",camera.position-anchor," target ",aim-anchor," GPU ms ",RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		world.queue_free()
		for i in 6: await process_frame
	quit(faults)
