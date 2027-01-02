extends "res://tests/jinglan_photo.gd"
## Godot --path game --fixed-fps 30 --resolution 1600x900 --audio-driver Dummy
## -s res://tests/jinglan_edges.gd -- after hull pier bank shore
## Low passes along the actual waterlines. The boat here is moored, so
## the same cut can be checked in moving water without propulsive foam.
const EDGES := [
	["hull", 1, Vector3(26.5,-3.32,636.5), Vector3(25.86,-3.94,633.6), 41.],
	["pier", 1, Vector3(12.53,-3.22,672.23), Vector3(8.02,-3.91,669.72), 42.],
	["bank", 0, Vector3(-130.3,SKY_DECK+2.8,333.9), Vector3(-125.6,SKY_DECK+0.4,327.8), 43.],
	["shore", 0, Vector3(-48,-3.15,690), Vector3(-48,-3.92,696), 46.],
]

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var revision := "before" if "before" in args else "after"
	var folder := ProjectSettings.globalize_path("res://../qa/liquids4/jing/"+revision+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .055
	for row in EDGES:
		var shot: String = row[0]
		if shot not in args: continue
		var base := "base" in args
		if base: shot += "_base"
		var dir := folder+shot+"/"
		DirAccess.make_dir_recursive_absolute(dir)
		world = preload("res://worlds/jing/jinglan.tscn").instantiate() if base else preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
		world.headless = true
		root.add_child(world)
		world.sfx.streams["jing_splash"] = null
		world.set_process_input(false)
		world.set_physics_process(false)
		world.set_process(false)
		world.active_site = SITES[row[1]]
		var site: Dictionary = world.atlas.sites[world.active_site]
		var eye: Vector3 = row[2]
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
		camera.fov = row[4]
		await physics_frame
		var aim: Vector3 = anchor+row[3]
		var start: Vector3 = anchor+eye
		if shot=="bank":
			var nearest := 500.
			for root_node: Node3D in world.find_children("MountainSpring*","Node3D",true,false):
				var d := root_node.global_position.distance_to(aim)
				if d>=nearest: continue
				nearest = d
				start = root_node.global_transform*Vector3(.01,.65,.92)
				aim = root_node.global_transform*Vector3(.75,.15,-2.69)
			if nearest>6.:
				printerr("Missing spring. Distance ",nearest)
				faults += 1
		if shot=="shore":
			var a := 674.
			var b := 734.
			for i in 16:
				var mid := .5*(a+b)
				if world.ground.height(site.pos+Vector2(eye.x,mid))>0.: b=mid
				else: a=mid
			start = anchor+Vector3(eye.x+.93,-2.95,a-2.25)
			aim = anchor+Vector3(eye.x+1.34,-3.97,a-.04)
		camera.position = start
		camera.look_at(aim)
		world.ground.centre_water(p)
		camera.reset_physics_interpolation()
		for i in 17: await RenderingServer.frame_post_draw
		for frame in (1 if "check" in args else 120):
			var shift := .79*smoothstep(.0,1.,frame/119.)
			camera.position = start+Vector3.RIGHT*shift
			camera.look_at(aim+.37*Vector3.RIGHT*shift)
			await RenderingServer.frame_post_draw
			var png := root.get_texture().get_image()
			var ok: bool = png.get_size()==Vector2i(1600,900) and camera.current and not world.arriving
			if not ok or png.save_jpg(dir+str(frame)+".jpg",.95)!=OK:
				printerr("FAIL ",shot," ",frame)
				faults += 1
				break
			if frame in [0,60,119]:
				print(shot," ",frame," eye ",camera.position-anchor," target ",aim-anchor," GPU ms ",RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		world.queue_free()
		for i in 6: await process_frame
	quit(faults)
