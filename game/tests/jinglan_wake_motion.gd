extends "res://tests/jinglan_photo.gd"
## godot --path game --audio-driver Dummy --fixed-fps 30 -s res://tests/jinglan_wake_motion.gd
## Real ferry, rudder and drive. Start underway, round a bend, then coast to
## rest. The second half shows the wake spreading after the hull has stopped.
const OUTPUT := "res://../qa/liquids/motion/wake/"
const DT := 1./60.

func _sail(steer: float, power: float) -> void:
	world.mounts._sail(DT,steer,power,true)
	world.mounts._age += DT

func _follow() -> void:
	world.mounts.display(0.)
	camera.current = true
	world.hero.global_transform = world.mounts.rider
	world.hero.pose("boat",world.mounts._drive,2.*DT)
	camera.position = world.walker.position+Vector3(10.9,4.35,10.5)
	camera.look_at(world.walker.position+Vector3(1.86,.48,0.))

func run() -> void:
	var folder := ProjectSettings.globalize_path(OUTPUT)
	var args := OS.get_cmdline_user_args()
	var gpu := PackedFloat64Array()
	if "river_audit" in args:
		var revision := "before" if "before" in args else "after"
		folder = ProjectSettings.globalize_path("res://../qa/liquids2/jing/"+revision+"/wake/")
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(folder)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .08
	camera.fov = 44.
	world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless = true
	root.add_child(world)
	# The film drives two physics ticks per captured frame, then another
	# 110 survey ticks in a tight loop. No real-time audio clock runs here.
	world.sfx.streams["jing_splash"] = null
	world.set_process_input(false)
	world.set_physics_process(false)
	world.set_process(false)
	world.active_site = SITES[1]
	var start: Vector2 = world.atlas.sites[SITES[1]].pos+Vector2(57.,Atlas.RIVER_Z)
	world.arriving = true
	world._rebase(start)
	var launch: Vector2 = start-world.offset
	world.walker.position = Vector3(launch.x,0.,launch.y)
	world.walker.yaw = 90.
	world._plan(start)
	world._advance(30000000)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.hide()
	world.overlay.hide()
	world.overhead = false
	camera.current = true
	await physics_frame
	world.mounts.toggle("boat")
	if world.mounts.mode!="boat" or world.arriving:
		printerr("FAIL wake motion launch")
		quit(1)
		return
	world.hero.show()
	for i in 108: _sail(0.,1.)
	_follow()
	camera.reset_physics_interpolation()
	for i in 12: await RenderingServer.frame_post_draw
	for frame in 90:
		for substep in 2:
			var t := (2*frame+substep)*DT
			var steer := .68*sin(PI*minf(1.,t/.93))
			_sail(steer,1. if t<.28 else 0.)
		_follow()
		await RenderingServer.frame_post_draw
		if "river_audit" in args:
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		var err := root.get_texture().get_image().save_jpg(folder+str(frame)+".jpg",.93)
		if err!=OK or not camera.current:
			printerr("FAIL wake frame ",frame," ",error_string(err))
			faults += 1
			break
		if frame in [0,30,60,89]:
			print("wake frame ",frame," speed ",world.mounts._drive," m/s at ",world.at())
		if (frame==0 and world.mounts._drive<8.) or (frame==89 and world.mounts._drive!=0.):
			faults += 1
	if not gpu.is_empty():
		gpu.sort()
		print("Wake GPU ms (whole viewport) median ",gpu[45]," p95 ",gpu[85])
	for i in 36: _sail(0.,1.)
	world.overhead = true
	world.mounts.display(0.)
	var prior: Vector2 = world.at()
	var history = world.ground.current
	if history._count==0: faults += 1
	for i in 110:
		world._physics_process(DT)
		if i%10==0: await RenderingServer.frame_post_draw
	if history._count!=0 or world.mounts._spray.visible or world.at()!=prior:
		printerr("FAIL survey wake")
		faults += 1
	else: print("PASS survey holds boat, hides spray and dissipates foam")
	world.queue_free()
	camera.queue_free()
	for i in 8: await process_frame
	quit(faults)
