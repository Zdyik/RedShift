extends SceneTree
## Run with --script res://tests/ch01_startup.gd -- test=flight ch=0 q=2 idle=1.5
## Use wall time and presented frames. Game time is clamped during stalls.
var game
var counters := {}
var start := 0
var last := 0
var worst := 0
var frames := 0
var click := 0
var feedback := 0
var progress := 0.0
var invariant := true
var cache_report := {}
var compilation_visible := false

func _initialize():
	run.call_deferred()

func pipelines() -> Dictionary:
	var values := {}
	for key in counters:
		values[key] = RenderingServer.get_rendering_info(counters[key])
	return values

func tick():
	var now := Time.get_ticks_usec()
	if click and game.get("loading") and game.loading.visible:
		if game.loading.phase == "COMPILING SHADERS" or game.loading.warm_label:
			compilation_visible = true
		if not feedback:
			feedback = now - click
			print("LOAD feedback_ms=", feedback / 1000.0, " ", game.loading.phase)
		if now - last > 350000:
			print("LOAD gap_ms=", (now - last) / 1000.0, " ", game.loading.phase, " ", game.loading.progress)
		if game.loading.progress < progress or (game.chapter and game.chapter.t > 0.0):
			invariant = false
		progress = game.loading.progress
		if progress == 1.0 and cache_report.is_empty():
			var cache = game.loading.cache
			cache_report = {"warm":cache.shader_hit, "samples":game.loading.samples_submitted,
				"hits":cache.meshes.hits, "misses":cache.meshes.misses, "writes":cache.meshes.writes}
			print("CACHE ", cache_report)
	worst = maxi(worst, now - last)
	last = now
	frames += 1

func mark(label: String):
	print("LOAD ", label, " total_ms=", (last-start)/1000, " since_click_ms=", (last-click)/1000 if click else 0,
		" worst_ms=", worst/1000.0, " frames=", frames, " pipelines=", pipelines())
	worst = 0
	frames = 0

func run():
	for k in ClassDB.class_get_integer_constant_list(&"RenderingServer"):
		if k.begins_with("RENDERING_INFO_PIPELINE_COMPILATIONS_"):
			counters[k.get_slice("COMPILATIONS_", 1)] = ClassDB.class_get_integer_constant(&"RenderingServer", k)
	start = Time.get_ticks_usec()
	last = start
	RenderingServer.frame_post_draw.connect(tick)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await RenderingServer.frame_post_draw
	mark("title")
	if not game.get("menu_root") or game.menu_root.items.is_empty():
		quit(1)
		return
	var until := last + int(float(game.targs.get("idle", "1.5")) * 1000000.0)
	while last < until:
		await RenderingServer.frame_post_draw
	mark("click")
	await process_frame
	click = Time.get_ticks_usec()
	var event := InputEventMouseButton.new()
	event.position = game.menu_root._item_rect(0).get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)
	if not game.transitioning:
		printerr("New Game click was not accepted")
		quit(1)
		return
	var captured := false
	while game.transitioning or not game.chapter:
		await RenderingServer.frame_post_draw
		if not captured and game.get("loading") and game.loading.visible and game.loading.progress >= 0.04:
			captured = true
			if game.targs.has("preview"):
				root.get_texture().get_image().save_jpg(game.targs.preview, 0.94)
		if last - click > 150000000:
			printerr("Startup timeout")
			quit(1)
			return
	mark("chapter")
	if game.targs.has("expect_cache"):
		var warm: bool = game.targs.expect_cache == "warm"
		if cache_report.is_empty() or cache_report.warm != warm or (cache_report.samples == 0) != warm or compilation_visible == warm:
			printerr("Unexpected shader warmup")
			quit(1)
			return
		if warm and (cache_report.hits == 0 or cache_report.misses != 0 or cache_report.writes != 0):
			printerr("Expected the persistent mesh cache to be reused")
			quit(1)
			return
	if not feedback or not invariant or progress != 1.0 or not game.chapter.opening or not game.chapter.ext_cam.current:
		printerr("Loading progress, opening clock or camera failed")
		quit(1)
		return
	while game.chapter.opening:
		await RenderingServer.frame_post_draw
		if last - click > 180000000:
			printerr("Opening timeout")
			quit(1)
			return
	for i in 30:
		await RenderingServer.frame_post_draw
	mark("cockpit")
	var ok: bool = game.hud.mode == "fly" and game.chapter.cam.current and not game.title_scene
	RenderingServer.frame_post_draw.disconnect(tick)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if ok else 1)
