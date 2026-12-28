extends "res://tests/brumere_views.gd"
## Capture wall-clock frame intervals across one clean camera approach.
## Local GPU, no VSync. This is a short exercise of one view, not a benchmark
## of the full world. Keep file I/O and scene warmup out of the sample.
func run() -> void:
	if not RenderingServer.get_rendering_device():
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.add_child(lens)
	await start_fixture(0)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	lens.current = true
	lens.near = .05
	lens.fov = 58.
	var deck := Vector3(-18.2,world.atlas.grade(0.)+.12,67.3)
	var target := deck+Vector3(.26,.99,0.)
	var start := deck+Vector3(-2.13,1.55,6.6)
	var end := deck+Vector3(.4,1.55,1.47)
	lens.position = start
	lens.look_at(target)
	for _i in 45: await RenderingServer.frame_post_draw
	var phase := 0.
	var ms := PackedFloat64Array()
	var trace := PackedStringArray(["time_s,focus_m,frame_ms"])
	var last := Time.get_ticks_usec()
	var nearest := 6.
	var peak_delta := 0.
	var previous := 6.
	var kept_lens := true
	while phase<8.4:
		var t := smoothstep(0.,3.5,phase)-smoothstep(4.15,7.65,phase)
		lens.position = start.lerp(end,t)
		lens.look_at(target)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var interval := float(now-last)/1000.
		last = now
		phase += interval*.001
		var focus: float = world.sky.focus
		kept_lens = kept_lens and root.get_camera_3d()==lens
		peak_delta = maxf(peak_delta,absf(previous-focus))
		previous = focus
		nearest = minf(nearest,focus)
		ms.append(interval)
		trace.append("%.4f,%.4f,%.3f"%[phase,focus,interval])
	ms.sort()
	print("Focus minimum ",nearest," m, largest step ",peak_delta," m, final ",previous," m")
	print("Intervals ",ms.size(),", median ",ms[ms.size()>>1]," ms, p95 ",ms[floori(ms.size()*.95)]," ms")
	var directory := ARCHIVE+"form/" if audit_forms else ARCHIVE+("craft/" if "craft" in OS.get_cmdline_user_args() else "streetlife/")
	if "prints" in OS.get_cmdline_user_args():
		directory = ARCHIVE+"prints/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var file := FileAccess.open(directory+"focus_walk.csv",FileAccess.WRITE)
	if file: file.store_string("\n".join(trace)+"\n")
	print("Test lens retained ",kept_lens)
	var ok: bool = kept_lens and nearest<1.95 and previous>5.6 and not world.sky.lens.dof_blur_far_enabled
	print("BRUMERE FOCUS WALK ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
