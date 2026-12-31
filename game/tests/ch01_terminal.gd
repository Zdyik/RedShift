extends "res://tests/ch01_flight.gd"
## Rendered on-foot test, using the regular input router and actual bridge props.
## --script res://tests/ch01_terminal.gd -- test=terminal docked=1 ch=1 q=2
var bag

func _initialize():
	capture_path = "qa/evidence/terminal/"
	super()

func record_frame():
	if movie:
		movie.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.95))
		frame_count += 1

func press(code: Key, seconds := .55):
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await create_timer(seconds).timeout

func click_item(point: Vector2, seconds := .5):
	# The panel is in viewport coordinates. Avoid applying the window's
	# stretch transform a second time at resolutions other than 1600x900.
	var ui = bag.menu
	var q: Vector2 = point/ui.SIZE - Vector2(.5,.5)
	var at: Vector2 = ui.panel.get_center()+ui.panel.size*Vector2(q.x,q.y*(1.+ui.tilt*q.x)-.009*q.x)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
		await process_frame
	await create_timer(seconds).timeout

func inspect_model():
	var ui = bag.menu
	var previous: float = ui.yaw
	var point: Vector2 = ui.panel.get_center()+Vector2(-.19,.063)*ui.panel.size
	var button := InputEventMouseButton.new()
	button.position = point
	button.pressed = true
	button.button_index = MOUSE_BUTTON_LEFT
	root.push_input(button,true)
	await process_frame
	for i in 26:
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(2.7,-.45)*sin(PI*i/26.)
		point += motion.relative
		motion.position = point
		root.push_input(motion,true)
		await process_frame
	button = button.duplicate()
	button.position = point
	button.pressed = false
	root.push_input(button,true)
	await process_frame
	button = button.duplicate()
	button.pressed = true
	button.button_index = MOUSE_BUTTON_WHEEL_UP
	root.push_input(button,true)
	await create_timer(.53).timeout
	if ui.yaw <= previous or ui.dragging or ui.zoom <= 1.: return fail("rotate and zoom")
	print("INSPECT yaw ",ui.yaw," zoom ",ui.zoom)

func run():
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch = game.chapter
	await create_timer(3.5).timeout
	while game.hud.dialogue_active():
		game.hud.advance()
		await process_frame
	await create_timer(.65).timeout
	if not ch.shore or not ch.pl: return fail("bridge spawn")
	bag = ch.shore.cargo
	if not bag.awake(): return fail("pack not available")
	var rotor: int = bag.C.ROTOR
	var before: int = bag.stock.get(rotor,0)
	var weight: int = bag.weight()
	print("BRIDGE ",ch.vessel.to_local(ch.pl.global_position)," target ",bag.target.get("id",-1)," pack ",weight)
	save_image("bridge")
	if game.targs.has("reel"):
		movie = FileAccess.open(game.targs.reel,FileAccess.WRITE)
		if not movie: return fail("open movie")
		RenderingServer.frame_post_draw.connect(record_frame)
		await create_timer(.85).timeout
	await press(KEY_J,1.85 if movie else .85)
	if not paused or bag.menu == null or game.hud.visible or bag.hud.visible or bag.combat.panel.visible: return fail("open")
	if not bag.menu.plan.valid or bag.menu.plan.path.size()<7: return fail("bridge route")
	print("ROUTE ",bag.menu.plan)
	save_image("route")
	await press(KEY_E,.86)
	if not bag.guidance.tracked: return fail("tracking")
	save_image("tracked")
	await press(KEY_J,1.85 if movie else .8)
	if paused or bag.menu != null or not game.hud.visible or not bag.guidance.trail.visible: return fail("resume with guidance")
	save_image("guidance")
	await press(KEY_J,.86)
	await press(KEY_TAB,1.92 if movie else .92)
	if not bag.menu.cargo or bag.menu.selected<0: return fail("cargo page")
	save_image("cargo")
	if bag.menu.rows[bag.menu.selected].id!=rotor: return fail("nearby item order")
	await inspect_model()
	await press(KEY_E,1.7 if movie else .6)
	save_image("taken")
	if bag.weight()!=weight+bag.C.weight(rotor) or bag.stock.get(rotor,0)!=before+1: return fail("collect")
	print("TAKE ",bag.weight()," stock ",bag.stock.get(rotor,0))
	await click_item(Vector2(751,633),1.27 if movie else .6)
	save_image("placed")
	if bag.stock.get(rotor,0)!=before or bag.weight()!=weight or not bag.groups.has("drop/1"): return fail("put back")
	print("RETURN ",bag.weight()," drop ",bag.groups["drop/1"].slots[0].token)
	await press(KEY_RIGHT,.86)
	save_image("browsing")
	await click_item(Vector2(160,58),.8)
	if bag.menu.cargo: return fail("route tab")
	await click_item(Vector2(757,631))
	if bag.guidance.tracked: return fail("untrack")
	await click_item(Vector2(800,55),.78)
	if paused or bag.menu != null or bag.guidance.trail.visible: return fail("close")
	if movie:
		RenderingServer.frame_post_draw.disconnect(record_frame)
		movie.close()
		movie = null
		print("MOVIE frames ",frame_count)
	await press(KEY_J)
	await press(KEY_TAB)
	await press(KEY_I,.8)
	if not paused or bag.menu==null or bag.menu.get_script()!=bag.Screen: return fail("handoff to backpack")
	save_image("backpack")
	await press(KEY_ESCAPE)
	if paused or bag.menu != null or game.ui_mouse or not game.hud.visible: return fail("backpack resume")
	await press(KEY_I)
	await press(KEY_ESCAPE)
	await press(KEY_J)
	await press(KEY_ESCAPE)
	if paused or not bag.awake(): return fail("re-open")
	var mission = game.hud.marker
	await press(KEY_N)
	if not game.directory: return fail("directory")
	await press(KEY_1,.18)
	await press(KEY_DOWN,.18)
	await press(KEY_DOWN,.18)
	await press(KEY_ENTER)
	var ex = ch.shore.explore
	if not is_same(game.hud.marker,ex.pin): return fail("directory pin")
	await press(KEY_J,.78)
	if bag.menu.plan.action!=ex.target.title or bag.menu.plan.label!=ex.pin.label: return fail("pin handoff")
	save_image("station")
	print("STATION ",ex.target.title," via ",ex.pin.label)
	await press(KEY_ESCAPE)
	await press(KEY_N)
	await press(KEY_BACKSPACE)
	if game.directory: await press(KEY_ESCAPE)
	if not is_same(game.hud.marker,mission): return fail("mission restored")
	if not game.targs.has("reel") or game.targs.has("walk"):
		await press(KEY_J)
		await press(KEY_E)
		await press(KEY_J)
		for i in route.size():
			var wp: Vector2 = route[i]
			await walk(ch.vessel.to_global(Vector3(wp.x,0.,wp.y)))
			if i==2:
				await walk(ch.vessel.to_global(Vector3(0.,4.,-10.)))
				await create_timer(.24).timeout
				save_image("aisle")
				await press(KEY_J)
				if bag.menu.plan.pos.z< -11. or not bag.guidance.tracked: return fail("position or tracking")
				save_image("position")
				await press(KEY_J)
			if i==7:
				await press(KEY_J)
				if bag.menu.plan.label!=Loc.t("spk_hale") or bag.menu.plan.show_deck: return fail("new objective")
				save_image("apron")
				await press(KEY_J)
		if ch.step!=3: return fail("ramp progression")
	print("TERMINAL OK")
	game.queue_free()
	for i in 8: await process_frame
	quit()
