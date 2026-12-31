extends "res://tests/brumere_views.gd"
## --path game --fixed-fps 30 --resolution 1600x900 -s res://tests/gorge_rapids.gd -- before|after|preview
## --path game --headless --fixed-fps 60 -s res://tests/gorge_rapids.gd -- verify rapids
const Gorge = preload("res://worlds/brumere/gorge.gd")
const Terrain = preload("res://worlds/brumere/terrain.gd")
const CENTRE := Vector2(Atlas.VIADUCT-89.,76.)
# Coordinates across and along the gravel shelf below the western viaduct.
const VIEWS := {
	"reach":[Vector3(4.3,2.16,7.7),Vector3(-.46,.03,-1.4),59.],
	"stone":[Vector3(-2.3,.91,2.86),Vector3(.42,.16,-.34),54.],
	"ford":[Vector3(2.84,.71,-8.7),Vector3(-.72,.16,-5.95),57.]
}

func point(p: Vector3) -> Vector3:
	var a: Vector2 = CENTRE-world.offset+Vector2(.96,-.28)*p.x+Vector2(.28,.96)*p.z
	return Vector3(a.x,p.y,a.y)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	if tag=="verify":
		await verify()
		return
	assert(tag in ["before","after","preview","low"])
	output_dir = "res://../qa/liquids5/gorge/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near = .035
	lens.far = 4500.
	root.add_child(lens)
	await start_fixture(5)
	if not world or world.arriving:
		quit(1)
		return
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	lens.current = true
	if Engine.get_frames_drawn()>280:
		printerr("Loading exceeded pre-roll")
		quit(1)
		return
	while Engine.get_frames_drawn()<280: await RenderingServer.frame_post_draw
	for label: String in VIEWS:
		var view: Array = VIEWS[label]
		lens.position = point(view[0])
		lens.look_at(point(view[1]))
		lens.fov = view[2]
		var dir := ProjectSettings.globalize_path(output_dir+label+"/")
		DirAccess.make_dir_recursive_absolute(dir)
		for i in 16: await RenderingServer.frame_post_draw
		for i in 120:
			await RenderingServer.frame_post_draw
			if tag in ["preview","low"] and i%15!=0: continue
			var frame := root.get_texture().get_image()
			if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(dir+str(i)+".jpg",.96)!=OK:
				printerr("Frame write failed ",label," ",i)
				quit(1)
				return
		var samples := PackedFloat32Array()
		for i in 38:
			await RenderingServer.frame_post_draw
			if i>=6: samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		samples.sort()
		print(label," frame ",Engine.get_frames_drawn()," viewport GPU median ",snappedf(samples[16],.01),
			" ms p90 ",snappedf(samples[28],.01)," ms, draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	world.queue_free()
	for i in 12: await process_frame
	quit()

func verify() -> void:
	lens.free()
	world=preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless=true
	root.add_child(world)
	for i in 900:
		if not world.arriving: break
		await process_frame
	for i in 48: await physics_frame
	if world.arriving or world.at().distance_to(CENTRE)>13. or not world.walker.is_on_floor():
		printerr("Dry landing failed. Pass -- verify rapids")
		quit(1)
		return
	var reverse := 0
	var shallow := Vector2.ZERO
	var thalweg := Vector2.ZERO
	var top := .0
	for z in range(-60,61):
		for x in range(-20,21):
			var q:=Vector2(x,z)*.22
			var p:=Gorge.site(q)
			var v:=Terrain.current_at(p)
			var run:=v.dot(Gorge.DOWN)
			var bed:=Gorge.floor_sample(world.atlas,p)
			if run<-.08: reverse+=1
			top=maxf(v.length(),top)
			if bed<-.48: thalweg+=Vector2(run,1.)
			elif bed<-.05 and bed>-.29: shallow+=Vector2(run,1.)
	var slow:=shallow.x/maxf(1.,shallow.y)
	var fast:=thalweg.x/maxf(1.,thalweg.y)
	print("Dry landing ",world.at(),", peak ",top,", shallow ",slow,", channel ",fast,", lee return samples ",reverse)
	if reverse<8 or top<3. or fast<=slow or world.ground._bubbles==null:
		printerr("Missing current gradient, separated wakes, or tracers")
		quit(1)
		return
	var tracers: MultiMeshInstance3D=world.ground._bubbles
	var bursts:=tracers.get_child(0) as MultiMeshInstance3D
	if not bursts or bursts.multimesh.instance_count<5:
		printerr("Missing jet impacts")
		quit(1)
		return
	world.ground.centre_water(Atlas.PIER)
	if bursts.is_visible_in_tree():
		printerr("Rapids leaked outside their reach")
		quit(1)
		return
	world.ground.centre_water(CENTRE)
	if not bursts.is_visible_in_tree():
		printerr("Splash batch failed to resume")
		quit(1)
		return
	print("Splash sources ",bursts.multimesh.instance_count,", inactive away from the rapid")
	print("GORGE PASS")
	world.queue_free()
	for i in 6: await process_frame
	quit()
