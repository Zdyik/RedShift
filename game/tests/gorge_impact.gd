extends "res://tests/gorge_rapids.gd"
## --path game --fixed-fps 30 --resolution 1600x900 -s res://tests/gorge_impact.gd -- before|after|preview
## --path game --headless --fixed-fps 30 -s res://tests/gorge_impact.gd -- verify rapids
const IMPACTS := {
	"shoulder":[Vector3(-1.21,.79,-2.32),Vector3(.13,.17,-.60),49.],
	"split":[Vector3(1.78,.55,-4.86),Vector3(-.41,.145,-5.85),48.]
}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	if tag=="verify":
		var jets := preload("res://worlds/brumere/river_bursts.gd").new()
		var points := jets._shoulders()
		var bow := 0
		var exposed := 0
		for source in points:
			var direction := Vector2.from_angle(source.a)
			var p := Vector2(source.r,source.g)
			if direction.y<-.9: bow+=1
			if jets.face(p)<-.011*p.y+.026 and jets.face(p-direction*.048)>=-.011*p.y-.026:
				exposed+=1
		jets.free()
		print("Scan checks ",exposed," / ",points.size()," upstream ",bow)
		if bow<8 or exposed<points.size()*.95:
			printerr("Emitter detached from surveyed bed")
			quit(1)
			return
		await verify()
		return
	assert(tag in ["before","after","preview","low"])
	output_dir = "res://../qa/liquids9/gorge/"+tag+"/"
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
	for label: String in IMPACTS:
		var view: Array = IMPACTS[label]
		lens.position = point(view[0])
		lens.look_at(point(view[1]))
		lens.fov = view[2]
		var dir := ProjectSettings.globalize_path(output_dir+label+"/")
		DirAccess.make_dir_recursive_absolute(dir)
		for i in 16: await RenderingServer.frame_post_draw
		for i in 120:
			await RenderingServer.frame_post_draw
			if tag in ["preview","low"] and i%12!=0: continue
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
