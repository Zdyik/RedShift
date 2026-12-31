extends "res://tests/jinglan_photo.gd"
## --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_dive.gd -- after enter bed up
## --headless --fixed-fps 60 -s res://tests/jing_dive.gd -- verify
## Reference the actual bridge, shallow bank and moored sampan. Keep the
## survey origin fixed and move only the lens, including through the waves.
const PASSES := [
	["enter",1,Vector3(13.5,1.16,667.6),Vector3(10.3,-1.71,666.8),Vector3(-5.7,-.03,1.64),59.],
	["bed",0,Vector3(-48.72,-3.15,694.38),Vector3(-44.82,-3.08,694.72),Vector3(5.25,-1.93,.81),62.],
	["up",1,Vector3(28.8,-3.22,634.3),Vector3(26.32,-2.07,635.1),Vector3(-2.75,3.63,-1.05),73.]]

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var rev := "before" if "before" in args else "after"
	var folder := ProjectSettings.globalize_path("res://../qa/liquids6/jing/"+rev+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .055
	for row in PASSES:
		var name_: String = row[0]
		if "verify" in args:
			if name_!="enter": continue
		elif name_ not in args: continue
		var shot := name_+("_base" if "base" in args else "")+("_check" if "check" in args else "")
		var dir := folder+shot+"/"
		DirAccess.make_dir_recursive_absolute(dir)
		world = preload("res://worlds/jing/jinglan.tscn").instantiate() if "base" in args else preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
		# Both scenes currently default to photo. Exercise the other
		# material explicitly rather than just changing the initial view.
		world.photo = "base" not in args
		world.headless = true
		root.add_child(world)
		var shader: Shader = world.ground.water.mesh.material.shader
		print(shot," river ",shader.resource_path)
		if world.photo!=shader.resource_path.ends_with("/photo_water.gdshader"):
			printerr("FAIL render mode ",shot)
			faults += 1
		world.set_process_input(false)
		world.set_physics_process(false)
		world.set_process(false)
		world.active_site = SITES[row[1]]
		var origin: Vector2 = world.atlas.sites[world.active_site].pos
		var eye: Vector3 = row[2]
		var start := origin+Vector2(eye.x,eye.z)
		world.arriving = true
		world._rebase(start)
		var offset: Vector2 = origin-world.offset
		var anchor := Vector3(offset.x,0.,offset.y)
		world.walker.position = anchor+Vector3(eye.x,0.,eye.z)
		world._plan(start)
		world._advance(30000000)
		if "verify" in args:
			await verify_player()
			world.queue_free()
			for i in 6: await process_frame
			break
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.walker.hide()
		world.overlay.hide()
		world.overhead = false
		world.ground.centre_water(start)
		camera.current = true
		camera.fov = row[5]
		camera.position = anchor+eye
		camera.look_at(camera.position+row[4])
		camera.reset_physics_interpolation()
		await physics_frame
		for i in 17: await RenderingServer.frame_post_draw
		for frame in (1 if "check" in args else 90):
			var t := smoothstep(.0,1.,frame/89.)
			camera.position = anchor+eye.lerp(row[3],t)
			var local := camera.position-anchor
			var bed: float = world.ground.height(origin+Vector2(local.x,local.z))
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var ok := img.get_size()==Vector2i(1600,900) and camera.current and local.y>bed+.08
			if not ok or img.save_jpg(dir+str(frame)+".jpg",.95)!=OK:
				printerr("FAIL ",shot," ",frame," camera ",local," vs ground ",bed)
				faults += 1
				break
			if frame in [0,37,45,89]:
				print(shot," ",frame," eye ",local," bed ",bed," GPU ms ",RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		world.queue_free()
		for i in 6: await process_frame
	quit(faults)

func verify_player() -> void:
	var actor: PlayerTP = world.walker
	actor.first_person = 0.
	actor.cam.make_current()
	actor._reset_after_warp()
	for i in 72: await physics_frame
	var toggle := InputEventKey.new()
	toggle.keycode = KEY_V
	toggle.pressed = true
	world._input(toggle)
	for i in 30: await physics_frame
	var feet := actor.position
	var air := actor.cam.position.y
	Input.action_press(&"look_underwater")
	for i in 52: await physics_frame
	var deep := actor.cam.position.y
	var ok := actor.is_on_floor() and actor.first_person==1. and not actor.actor.visible
	Input.action_release(&"look_underwater")
	for i in 52: await physics_frame
	print("Eye ",air," -> ",deep," -> ",actor.cam.position.y," drift ",feet.distance_to(actor.position))
	if not ok or air<.48 or deep>-.32 or absf(actor.cam.position.y-air)>.02 or feet.distance_to(actor.position)>.02:
		faults += 1
		printerr("FAIL wading viewpoint")
	else:
		print("PASS V, look underwater, release and recover in Jinglan")
