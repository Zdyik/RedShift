extends SceneTree
## Rendered menu regression. Run with --script res://tests/ch01_title.gd -- test=title ch=0 q=2
## Use --resolution for other aspect ratios and optionally pass title_preview=<path>.png.
## ch01_startup.gd covers Begin Journey and the transition to flight.
## Add flight_return=1 to exercise the pause menu with an active docking prompt.
var game
var start_ms := 0

func _initialize() -> void:
	_run.call_deferred()

func _fail(reason: String) -> void:
	printerr("Title: ", reason)
	quit(1)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func _point(pos: Vector2, click := false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion, true)
	if click:
		var button := InputEventMouseButton.new()
		button.position = pos
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = true
		root.push_input(button, true)
		button.pressed = false
		root.push_input(button, true)
	await process_frame

func _run() -> void:
	start_ms = Time.get_ticks_msec()
	game = load("res://scenes/main.tscn").instantiate()
	print("Title: game loaded at ", Time.get_ticks_msec() - start_ms, " ms")
	root.add_child(game)
	print("Title: scene attached at ", Time.get_ticks_msec() - start_ms, " ms")
	await RenderingServer.frame_post_draw
	print("Title: first frame at ", Time.get_ticks_msec() - start_ms, " ms")
	var home := game.menu_root as UiMenu
	var orbit: Node3D = game.title_scene
	var loader: Control = game.loading
	if not home or home.screen != "title" or home.items.size() != 6 or not loader:
		return _fail("missing title actions or preloader")
	if not orbit or not orbit.cam.current or not home.wordmark.texture:
		return _fail("missing orbit or wordmark")
	var eye: Transform3D = orbit.cam.global_transform
	await create_timer(1.45).timeout
	await RenderingServer.frame_post_draw
	if eye.is_equal_approx(orbit.cam.global_transform):
		return _fail("static camera")
	var bounds := root.get_visible_rect()
	if not bounds.encloses(home.wordmark.get_rect()):
		return _fail("clipped wordmark")
	for i in home.items.size():
		var r := home._item_rect(i)
		if not bounds.encloses(r) or r.position.y < home.wordmark.get_rect().end.y:
			return _fail("clipped or overlapping row %d" % i)
	var bow: Vector2 = orbit.cam.unproject_position(orbit.ship.to_global(Vector3(0, 4, -57)))
	var stern: Vector2 = orbit.cam.unproject_position(orbit.ship.to_global(Vector3(0, 4, 53)))
	if not bounds.has_point(bow) or not bounds.has_point(stern) or stern.x <= home._item_rect(0).end.x:
		return _fail("ship framing")
	print("Title: ", root.size, " bow ", bow / bounds.size, " stern ", stern / bounds.size)
	if game.targs.has("title_preview"):
		var image := root.get_texture().get_image()
		if image.save_png(game.targs.title_preview) != OK:
			return _fail("screenshot")
	await _point(bounds.size * Vector2(0.65, 0.4), true)
	if game.transitioning or game.menu_root != home:
		return _fail("background accepted a click")
	await _key(KEY_UP)
	if home.sel != home.items.size()-1: return _fail("selection wrap")
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	if home.sel != 1: return _fail("keyboard selection")
	await _key(KEY_ENTER)
	if not game.planet_panel or home.is_visible_in_tree(): return _fail("free flight")
	await _key(KEY_ESCAPE)
	if game.planet_panel or not home.is_visible_in_tree(): return _fail("free flight return")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	if game.menu_root.screen != "chapters": return _fail("chapter selection")
	await _key(KEY_ESCAPE)
	if game.menu_root.screen != "title": return _fail("chapter return")
	home = game.menu_root
	await _point(home._item_rect(4).get_center())
	if home.sel != 4: return _fail("pointer selection")
	await _point(home._item_rect(4).get_center(), true)
	if game.menu_root.screen != "settings": return _fail("settings")
	await _key(KEY_E)
	if game.menu_root.tab != 1: return _fail("settings tabs")
	await _key(KEY_ESCAPE)
	if game.menu_root.screen != "title": return _fail("settings return")
	home = game.menu_root
	await _point(home._item_rect(3).get_center(), true)
	if not game.chart or home.is_visible_in_tree(): return _fail("star map")
	await _key(KEY_ESCAPE)
	if game.chart or not home.is_visible_in_tree() or paused: return _fail("star map return")
	await _point(home._item_rect(3).get_center(), true)
	await _key(KEY_P)
	if game.chart or not game.planet_panel or home.is_visible_in_tree(): return _fail("chart to flight plan")
	await _key(KEY_ESCAPE)
	if game.planet_panel or not home.is_visible_in_tree() or paused: return _fail("flight plan return")
	if game.loading != loader or game.title_scene != orbit or not orbit.cam.current:
		return _fail("navigation replaced the preloader or orbit")
	if game.targs.has("flight_return"):
		var first_id := orbit.get_instance_id()
		await _point(home._item_rect(0).get_center(), true)
		var deadline := Time.get_ticks_msec() + 180000
		while game.transitioning or not game.chapter or game.chapter.opening or game.hud.prompt_txt == "":
			if Time.get_ticks_msec() > deadline: return _fail("no in-flight prompt")
			await process_frame
		if game.title_scene or game.hud.mode != "fly": return _fail("flight handoff")
		await _key(KEY_ESCAPE)
		if not paused or game.menu_root.screen != "pause": return _fail("pause menu")
		await _key(KEY_UP)
		await _key(KEY_ENTER)
		await create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		home = game.menu_root
		orbit = game.title_scene
		if paused or game.chapter or not home or home.screen != "title" or home.sel != 0:
			return _fail("title did not reset")
		if not orbit or orbit.get_instance_id() == first_id or root.get_camera_3d() != orbit.cam:
			return _fail("return camera")
		if not game.loading or game.loading.visible: return _fail("return preloader")
		if game.hud.mode != "menu" or game.hud.prompt_txt != "" or game.hud.card_t >= 0:
			return _fail("gameplay overlay on title")
		if game.targs.has("return_preview"):
			if root.get_texture().get_image().save_png(game.targs.return_preview) != OK:
				return _fail("return screenshot")
		print("Title: flight prompt cleared, camera and preloader reset")
	await _point(home._item_rect(home.items.size()-1).get_center())
	if home.sel != home.items.size()-1: return _fail("quit selection")
	print("Title: navigation complete, activating Quit")
	await _key(KEY_ENTER)
	# Allow the audio thread to drain even under accelerated fixed-FPS tests.
	var quit_deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < quit_deadline:
		await process_frame
	_fail("Quit did not close the game")
