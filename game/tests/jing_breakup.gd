extends "res://tests/jing_rapids.gd"
## --resolution 1600x900 --disable-vsync --fixed-fps 60 -s res://tests/jing_breakup.gd
## -- before | after  wake whitewater  [bench | scout]
const TAKES := [
	["wake", Vector3(85,-4,656), Vector3.ZERO, 47.],
	["whitewater", Vector3(-130.3,SKY_DECK+2.8,333.9), Vector3(-.15,.773,-4.66), 53.]]

func _view(shot: String, location: Transform3D, eye: Vector3, t: float) -> void:
	if shot=="wake":
		_follow()
		var dir: Vector3=world.mounts.boat.basis.z
		dir=Vector3(dir.x,0.,dir.z).normalized()
		camera.position=world.walker.position-dir*(7.91+1.13*t)+Vector3.UP.cross(dir)*(4.56-2.25*t)+Vector3.UP*(.73+.41*t)
		camera.look_at(world.walker.position-dir*(5.44+.93*t)+Vector3.UP*.04)
	else:
		var shift:=Vector3(.49,.08,.24)*t
		camera.position=location*(eye+shift)
		camera.look_at(location*(Vector3(.16,.29,-3.48)+shift*.57))

func _shoot(row: Array, folder: String, args: PackedStringArray) -> void:
	var shot: String = row[0]
	var boat := shot=="wake"
	var spring := not boat
	var bench := "bench" in args
	var dir := folder+shot+"/"
	if not bench: DirAccess.make_dir_recursive_absolute(dir)
	world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	if "base" in args: world.photo=false
	world.headless = true
	root.add_child(world)
	world.sfx.streams["jing_splash"] = null
	world.set_process_input(false)
	world.set_physics_process(false)
	world.set_process(false)
	world.active_site = SITES[0 if spring else 1]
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
	var location := Transform3D.IDENTITY
	if boat:
		world.mounts.toggle("boat")
		if world.mounts.mode!="boat":
			printerr("FAIL launch")
			faults += 1
			return
		world.hero.show()
		for i in 151: _sail(0.,1.)

	elif spring:
		var nearest := 6.
		for obj: Node3D in world.find_children("MountainSpring*","Node3D",true,false):
			var d := obj.global_position.distance_to(anchor+Vector3(-125.6,SKY_DECK+0.4,327.8))
			if d>=nearest: continue
			location=obj.global_transform
			nearest=d
		if nearest==6.:
			printerr("FAIL spring")
			faults += 1
			return
	_view(shot,location,row[2],0.)
	camera.reset_physics_interpolation()
	for i in 32: await RenderingServer.frame_post_draw
	var gpu := PackedFloat64Array()
	var wall := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	for frame in (1 if "check" in args else 120):
		var t:=smoothstep(0.,1.,frame/119.)
		if boat:
			_sail(.21*sin(frame*.056),1.)
		_view(shot,location,row[2],t)
		await RenderingServer.frame_post_draw
		var end := Time.get_ticks_usec()
		wall.append((end-start)*.001)
		start=end
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		if world.arriving or not camera.current or (boat and absf(world.mounts._drive)<11.):
			printerr("FAIL ",shot," ",frame)
			faults += 1
			break
		if bench or ("scout" in args and frame not in [0,23,60,94,119]): continue
		var img := root.get_texture().get_image()
		if img.get_size()!=Vector2i(1600,900) or img.save_jpg(dir+str(frame)+".jpg",.96)!=OK:
			printerr("FAIL ",shot," ",frame)
			faults += 1
			break
	if bench and gpu.size()==120:
		gpu.sort()
		wall.sort()
		print("%s %s GPU %.3f/%.3f ms wall %.3f/%.3f ms (p50/p90) draws %d"%[
			shot,"full",gpu[60],gpu[108],wall[60],wall[108],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	else: print(shot," ",gpu.size()," speed ",world.mounts._drive," tick ",Engine.get_frames_drawn())

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var revision := "before" if "before" in args else "after"
	if "check" in args or "scout" in args: revision += "_check"
	if "base" in args: revision += "_base"
	var folder := ProjectSettings.globalize_path("res://../qa/evidence/ad/jing/" if "ad" in args else "res://../qa/liquids11/jing/"+revision+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .036
	for row in TAKES:
		if row[0] not in args: continue
		await _shoot(row,folder,args)
		world.queue_free()
		for i in 6: await process_frame
	quit(faults)
