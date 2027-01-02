extends SceneTree
## godot --path game --resolution 1920x1080 --disable-vsync --audio-driver Dummy --script res://tests/vesper_motion.gd -- review
## Real-time movement only. Never use --fixed-fps for this test.
const Plan = preload("res://scripts/vesper/plan.gd")
const SIZE := Vector2i(1920,1080)
const WARM_US := 1650000
const SAMPLE_US := 5000000
var city
var player: PlayerTP
var vp: RID
var passed := true

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("review") or OS.get_cmdline_args().has("--fixed-fps"):
		printerr("Use a graphics display, uncapped time and -- review for the Vesper benchmark")
		quit(1)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if root.size != SIZE: root.size = SIZE
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city = preload("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	player = city.player
	while city.loading or not city.jobs.is_empty(): await process_frame
	city.hud.hide_hud = true
	city.hud.queue_redraw()
	print("VESPER MOTION ",RenderingServer.get_video_adapter_name()," ",root.size," quality ",city.quality,
		" vsync ",DisplayServer.window_get_vsync_mode()," Godot ",Engine.get_version_info().string,
		" warmup ",WARM_US/1e6," s sample ",SAMPLE_US/1e6," s")
	if root.size != SIZE or city.capture or city.quality != 2 or DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED:
		printerr("Unexpected viewport or review configuration")
		quit(1)
		return
	# Start each run only after its local neighbourhood settles.
	# Keep the northbound stream updates in the measured intersection sprint.
	if OS.get_cmdline_user_args().has("junctions"):
		await _route("lower",Vector3(192.,.01,235.),18.,false)
		await _route("plaza",Vector3(288.,.13,354.),12.,false)
		await _route("upper",Vector3(192.,36.61,344.),3.,false)
		if OS.get_cmdline_user_args().has("trunks"):
			await _route("meridian",Vector3(196.31,46.66,344.),0.,false)
			await _route("crosslink",Vector3(303.,29.46,195.86),0.,false,-90.)
	else:
		await _route("market",Vector3(3.9,.01,68.),5.,false)
		# Crossing on foot now requires clearance. Approach the zebra
		# stripes on the pavement and cross during the northbound phase.
		# Keep the complete timed sprint and the cell transition.
		while fposmod(city.transit.flow.clock,32.)<14. or fposmod(city.transit.flow.clock,32.)>15.:
			await process_frame
		await _route("crossing",Vector3(11.,.13,31.),1.,true)
		await _route("orrery",Vector3(96.,.14,-30.),12.,false)
	# Let the final footstep finish before tearing down the audio players.
	await create_timer(.85).timeout
	city.queue_free()
	player = null
	city = null
	for i in 12: await process_frame
	print("VESPER MOTION ","PASS" if passed else "FAIL")
	quit(0 if passed else 1)

func _position() -> Vector3:
	return player.position+Plan.offset(city.origin)

func _route(label: String, at: Vector3, pitch: float, sprint: bool, heading:=0.) -> void:
	player.position = at-Plan.offset(city.origin)
	player.face(heading)
	player.pitch = pitch
	player.first_person = 1.
	player.velocity = Vector3.DOWN*.5
	player._reset_after_warp()
	for i in 8: await physics_frame
	while city.loading or not city.jobs.is_empty(): await process_frame
	if sprint: Input.action_press("sprint")
	Input.action_press("f")
	var warm := Time.get_ticks_usec()
	while Time.get_ticks_usec()-warm < WARM_US: await process_frame
	var start := _position()
	var cell: Vector2i = city.center
	var times := PackedFloat64Array()
	var gpu := 0.
	var cpu := 0.
	var draws := 0
	var streaming_frames := 0
	var uninterrupted := true
	var worst_us := 0
	var slow_at := Vector3.ZERO
	var pending_blocks := 0
	var begin := Time.get_ticks_usec()
	var prev := begin
	while prev-begin < SAMPLE_US:
		await process_frame
		var now := Time.get_ticks_usec()
		if now-prev > worst_us:
			worst_us = now-prev
			slow_at = _position()
			pending_blocks = city.jobs.size()
		times.append((now-prev)*.001)
		prev = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)+RenderingServer.get_frame_setup_time_cpu()
		draws = maxi(draws,root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		if not city.jobs.is_empty(): streaming_frames += 1
		if city.loading or not player.control or not player.cam.current: uninterrupted = false
	Input.action_release("f")
	if sprint: Input.action_release("sprint")
	var finish := _position()
	var metres := (finish-start).dot(Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(heading)))
	var elapsed := (prev-begin)*.001
	var n := times.size()
	times.sort()
	var count := maxi(1,floori(n*.01))
	var slow := 0.
	for i in range(n-count,n): slow += times[i]
	var changed: bool = city.center != cell
	var expected := (player.run if sprint else player.jog)*elapsed*.001
	print("LONGEST ",label," at ",slow_at," pending blocks ",pending_blocks," duration_us ",worst_us)
	if not uninterrupted or absf(metres-expected) > expected*.1 or changed != sprint or gpu<=0.:
		passed = false
		printerr("Invalid run ",label," from ",start," to ",finish," expected ",expected," m")
	print("MOTION %s frames %d time_s %.3f metres %.2f avg_fps %.2f low_1pct_fps %.2f avg_ms %.3f worst_ms %.3f gpu_ms %.3f cpu_render_ms %.3f peak_draws %d streaming_frames %d" %
			[label,n,elapsed*.001,metres,n*1000./elapsed,count*1000./slow,elapsed/n,times[-1],gpu/n,cpu/n,draws,streaming_frames])
