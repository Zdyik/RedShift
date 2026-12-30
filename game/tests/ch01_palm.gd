extends "res://tests/ch01_flight.gd"
## Exercise the backpack through the on-foot input router.
## --script res://tests/ch01_palm.gd -- test=palm docked=1 ch=1 q=2
var bag

func _initialize():
	capture_path = "qa/evidence/glove/"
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

func click_at(p: Vector2):
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = bag.menu._offset()+p*bag.menu._scale()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
		await process_frame
	await create_timer(.54).timeout

func inspect_model():
	var ui = bag.menu
	var previous: float = ui.yaw
	var point: Vector2 = ui._offset()+Vector2(442.,397.)*ui._scale()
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
	var c = bag.C
	var weight: int = bag.weight()
	save_image("bridge")
	if game.targs.has("reel"):
		movie = FileAccess.open(game.targs.reel,FileAccess.WRITE)
		if not movie: return fail("open movie")
		RenderingServer.frame_post_draw.connect(record_frame)
		await create_timer(.85).timeout
	if movie: await press(KEY_I,1.75)
	else: await raise_hand()
	if not paused or bag.menu == null or game.hud.visible or bag.combat.panel.visible: return fail("open")
	var ui = bag.menu
	if ui.selected != c.REVOLVER or ui.items.size() != bag.stock.size(): return fail("initial spread")
	if ui.glove == null or ui.lift != 1. or ui.glove.hand.root.get_bone_count() != 17: return fail("raised rig")
	if ui.glove.source.distance_to(Vector2(538,578)) > 20.: return fail("emitter drift")
	save_image("backpack")
	await press(KEY_C,1.45 if movie else .56)
	if not ui.compare or ui.other != c.PISTOL: return fail("weapon comparison")
	save_image("compare")
	await press(KEY_C,.22)
	await click_at(Vector2(981,732))
	if ui.selected != c.SCAN or ui.compare: return fail("arc selection")
	save_image("surveyor")
	await press(KEY_SPACE,.8)
	if not ui.expanded: return fail("inspection")
	await inspect_model()
	save_image("inspect")
	await press(KEY_ESCAPE)
	await press(KEY_D)
	await press(KEY_D,1.35 if movie else .6)
	if ui.selected != c.TEA: return fail("supplies")
	save_image("tea")
	await press(KEY_3,.72)
	save_image("supplies")
	await press(KEY_1,.83)
	await press(KEY_F,.85)
	if bag.combat.weapon != c.REVOLVER or not bag.enabled.has(c.REVOLVER): return fail("equip from pack")
	save_image("equipped")
	if movie: await press(KEY_ESCAPE,.92)
	else: await lower_hand()
	if paused or bag.menu != null or not game.hud.visible or bag.weight() != weight: return fail("resume")
	save_image("resume")
	if movie:
		RenderingServer.frame_post_draw.disconnect(record_frame)
		movie.close()
		movie = null
		print("MOVIE frames ",frame_count)
	if not game.targs.has("reel"):
		await press(KEY_K)
		if bag.menu.group != 7 or bag.menu.other != c.REVOLVER: return fail("arsenal with active sidearm")
		if bag.combat.visuals.view.visible: return fail("armed view behind glove")
		save_image("arsenal")
		await press(KEY_7)
		save_image("workshop")
		await press(KEY_9)
		save_image("market")
		await press(KEY_5)
		await press(KEY_F)
		if not bag.menu.reading: return fail("open archive")
		save_image("archive")
		await press(KEY_ESCAPE)
		await press(KEY_ESCAPE)
		await press(KEY_J)
		await press(KEY_TAB)
		if bag.menu == null or not bag.menu.cargo: return fail("terminal inventory")
		var from_terminal := -1
		for i in bag.menu.rows.size():
			var row: Dictionary = bag.menu.rows[i]
			if bag.stock.has(row.id) and row.id != c.REVOLVER:
				from_terminal = row.id
				bag.menu._select(i)
				break
		await press(KEY_I)
		if from_terminal < 0 or bag.menu == null or not paused or bag.menu.selected != from_terminal:
			return fail("terminal selection handoff")
		print("HANDOFF ",c.title(from_terminal))
		await press(KEY_ESCAPE)
		await reverse_lift()
		if game.targs.has("walk"):
			await move_to_hangar()
		if game.targs.has("catalogue"):
			await catalogue()
	print("PALM OK")
	game.queue_free()
	for i in 8: await process_frame
	quit()


func tap(code: Key):
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e,true)

func raise_hand():
	tap(KEY_I)
	if not bag.menu or not paused: return fail("lift did not start")
	var ui = bag.menu
	while ui.lift < .43: await RenderingServer.frame_post_draw
	var start: Vector2 = ui.glove.source
	var bent: Quaternion = ui.glove.hand.root.get_bone_pose_rotation(6)
	save_image("rising")
	await create_timer(.49).timeout
	var angle: float = bent.angle_to(ui.glove.hand.root.get_bone_pose_rotation(6))
	if start.y-ui.glove.source.y < 45. or angle < .24: return fail("articulated lift")
	print("RAISE ",start," -> ",ui.glove.source," finger ",angle)

func lower_hand():
	var ui = bag.menu
	tap(KEY_ESCAPE)
	if not ui.closing or not paused: return fail("unpaused before lowering")
	tap(KEY_F)
	tap(KEY_G)
	while bag.menu and ui.lift > .53: await RenderingServer.frame_post_draw
	if not bag.menu or not paused or ui.power > .1 or ui.glove.source.y < 660.: return fail("lowering")
	save_image("lowering")
	print("LOWER ",ui.glove.source," power ",ui.power)
	await create_timer(.58).timeout
	if bag.combat.weapon != bag.C.REVOLVER or bag.pending != -1: return fail("input leaked during withdrawal")
	if not bag.combat.visuals.view.visible: return fail("first-person weapon not restored")

func reverse_lift():
	tap(KEY_I)
	if not bag.menu: return fail("quick reopen")
	var ui = bag.menu
	while ui.lift < .33: await RenderingServer.frame_post_draw
	var partial: float = ui.lift
	tap(KEY_ESCAPE)
	if not ui.closing or ui.lift > partial or partial >= 1.: return fail("mid-lift reversal")
	await create_timer(.58).timeout
	if paused or bag.menu or game.ui_mouse: return fail("stuck after reversal")
	print("REVERSED at ",partial)

func move_to_hangar():
	await press(KEY_H)
	for i in 8:
		var point: Vector2 = route[i]
		await walk(ch.vessel.to_global(Vector3(point.x,0.,point.y)))
		if i == 2 or i == 7:
			var place := "cabin" if i == 2 else "hangar"
			await create_timer(.42).timeout
			save_image(place)
			await press(KEY_I,.81)
			if not paused or not bag.menu or bag.menu.lift < 1.: return fail("pack in "+place)
			save_image(place+"_pack")
			await press(KEY_ESCAPE,.68)
			if paused or bag.menu: return fail("walk after "+place)
	print("LOCATIONS OK")

# Disposable chapter state for the all-item layout check. Never issue an
# action against this inventory, and restore the player's original stock.
func catalogue():
	var c = bag.C
	var original: Dictionary = bag.stock
	bag.stock = {}
	for id in c.STOCK.size(): bag.stock[id] = 1
	await press(KEY_I)
	var ui = bag.menu
	if ui.items.size() != c.STOCK.size(): return fail("all items")
	var was_trading: bool = bag.vendor
	bag.vendor = true
	for i in ui.items.size():
		ui._select(i)
		await RenderingServer.frame_post_draw
		var id: int = ui.items[i]
		if ui.selected != id or ui.stats.is_empty() or not ui.slots.has(id) or not ui.spin.get_child_count():
			return fail("projection "+c.title(id))
		for b in ui.buttons:
			if b[0].end.x > 1600.: return fail("action overflow "+c.title(id))
		if id in [c.RAIL,c.ECLIPSE,c.VEST,c.SHOTGUN,c.ARRAY,c.KATANA,c.SEXTANT]:
			if ui.other >= 0: await press(KEY_C)
			await create_timer(.48).timeout
			save_image(c.code(id))
	await press(KEY_R)
	if not ui.by_name: return fail("sort")
	for i in range(1,ui.items.size()):
		if c.title(ui.items[i]) < c.title(ui.items[i-1]): return fail("sort order")
	bag.vendor = was_trading
	await press(KEY_ESCAPE)
	bag.stock = original
	print("CATALOGUE ",c.STOCK.size())
