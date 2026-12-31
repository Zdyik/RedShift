extends SceneTree
## --fixed-fps 30 --script res://tests/ch01_outbound.gd -- test=outbound ch=0 launch=0 q=2
var game
var ch
var out
var folder := ProjectSettings.globalize_path("res://../qa/evidence/outbound/")

func _initialize():
	DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()

func capture(id):
	print("FRAME ",id)
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder+id+".jpg",.94)
	# Let the render callback finish before the next input opens an overlay.
	await process_frame

func fail(msg):
	printerr("OUTBOUND FAILURE ",msg)
	if ch and ch.pl: printerr("Deck position ",ch.vessel.to_local(ch.pl.global_position))
	await capture("failure")
	quit(1)

func key(code):
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func click(pos,button=MOUSE_BUTTON_LEFT):
	var e := InputEventMouseButton.new()
	e.position = game.chart.origin+game.chart.k*pos
	e.button_index = button
	e.pressed = true
	root.push_input(e,true)
	await process_frame
	e = e.duplicate()
	e.pressed = false
	root.push_input(e,true)
	await process_frame
	await process_frame

func walk(pos: Vector2) -> bool:
	var limit: float = ch.t+5.5
	while ch.t<limit:
		var d: Vector3 = ch.vessel.to_global(Vector3(pos.x,4.,pos.y))-ch.pl.global_position
		d.y = 0.
		if d.length()<.26:
			Input.action_release("f")
			return true
		ch.pl.face(rad_to_deg(atan2(-d.x,-d.z)))
		Input.action_press("f",clampf(d.length()*.85,.37,1.))
		await physics_frame
	Input.action_release("f")
	return false

func run():
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	if game.targs.has("atlas"): folder = ProjectSettings.globalize_path("res://../qa/evidence/atlas/")
	await create_timer(1.).timeout
	await capture("menu")
	# Free flight and Chapter select now precede the star map.
	for i in 3: await key(KEY_DOWN)
	await key(KEY_ENTER)
	if not game.chart or game.chart.archive: return await fail("star map menu item")
	await key(KEY_ESCAPE)
	await key(KEY_M)
	if not game.chart or game.chart.archive: return await fail("main map")
	await create_timer(.4).timeout
	await capture("browse")
	await key(KEY_L)
	if not game.chart or game.chart.reading: return await fail("log available outside story")
	await key(KEY_ESCAPE)
	if game.chart or paused or not game.menu_layer.visible: return await fail("main return")
	await game.start_chapter(0)
	ch = game.chapter
	if game.targs.has("atlas"):
		for cue in [1.55,4.8,11.6,18.65]:
			while ch.dock_t<cue and ch.t<25.: await process_frame
			await capture("launch_%02d"%int(cue))
			if cue==4.8:
				for jet in ch.vessel.lift_nodes:
					if not jet.get_meta("wake").emitting: return await fail("lift ignition")
	while not game.hud.fly.get("jump_ready",false) and ch.t<26.: await process_frame
	if ch.step!=5 or ch.dock_state!="": return await fail("launch")
	await create_timer(.7).timeout
	await capture("outbound")
	Input.action_press("jump")
	await create_timer(2.1).timeout
	Input.action_release("jump")
	await create_timer(4.).timeout
	if not ch.outbound: return await fail("no cruise")
	out = ch.outbound
	await capture("cruise")
	await create_timer(4.).timeout
	if not ch.pl or not ch.on_foot: return await fail("bridge")
	await key(KEY_N)
	if game.directory or paused:return await fail("station map available in deep space")
	await key(KEY_I)
	if not ch.shore.cargo.menu or not paused:return await fail("ship inventory")
	await key(KEY_I)
	# The game stays paused until the glove has finished lowering.
	var lower_timeout := create_timer(1.)
	while ch.shore.cargo.menu and lower_timeout.time_left > 0.:
		await process_frame
	if paused or ch.shore.cargo.menu:return await fail("close ship inventory")
	await capture("bridge")
	for p in [Vector2(1.15,-29.8),Vector2(1.15,-26.9),Vector2(0,-25.95),Vector2(0,-21.5),Vector2(0,-18.92),Vector2(-2.04,-18.92)]:
		if not await walk(p): return await fail("blocked "+str(p))
		if p.y==-21.5: await capture("corridor")
	await create_timer(.35).timeout
	await capture("archives")
	await key(KEY_F)
	if not game.chart or not paused: return await fail("archive F")
	await capture("tutorial")
	await click(game.chart._pos(1))
	if game.chart.selected!=1 or game.chart.progress!=1: return await fail("select")
	await create_timer(.9).timeout
	await capture("survey")
	var waiting: float = ch.t
	await create_timer(.25).timeout
	if ch.t!=waiting: return await fail("game running behind star map")
	await key(KEY_ESCAPE)
	if game.chart or paused or out.phase!=out.Phase.WALK: return await fail("early exit")
	await key(KEY_F)
	if not game.chart or game.chart.progress!=1: return await fail("resume")
	await click(game.chart._pos(1),MOUSE_BUTTON_WHEEL_UP)
	await click(game.chart.PIN.get_center())
	if not game.chart_unlocked or game.chart_pin!=1: return await fail("pin")
	await create_timer(.8).timeout
	await capture("linked")
	await key(KEY_ESCAPE)
	await key(KEY_M)
	if not game.chart or game.chart.archive: return await fail("suit map")
	await key(KEY_ESCAPE)
	await key(KEY_F)
	await key(KEY_L)
	if not game.chart or not game.chart.reading: return await fail("log")
	await capture("log")
	var old: Vector3 = ch.pl.global_position
	await key(KEY_ESCAPE)
	if paused or game.paused or out.phase!=out.Phase.ALARM: return await fail("alarm")
	Input.action_press("f")
	await key(KEY_M)
	await key(KEY_ENTER)
	await key(KEY_V)
	await key(KEY_F)
	await create_timer(1.1).timeout
	Input.action_release("f")
	await key(KEY_I)
	if ch.shore.cargo.menu:return await fail("cargo during alarm")
	if game.chart or ch.pl.control or old!=ch.pl.global_position or not ch.pl.cam.current: return await fail("input lock")
	await capture("warning")
	await key(KEY_ESCAPE)
	if not game.paused: return await fail("cannot pause cutscene")
	await key(KEY_ESCAPE)
	if game.paused or ch.pl.control: return await fail("cutscene resume")
	for t in [5.,9.,11.,14.,22.,26.,29.]:
		while out.elapsed<t: await process_frame
		if t==9. and (ch.pl.control or not ch.ext_cam.current or ch.pl.actor.state!="walk"):
			return await fail("return to bridge")
		await capture("cut_%02d"%t)
	while not ch.finished and out.elapsed<34.: await process_frame
	if not ch.finished or not game.transitioning or ch.vessel.grounded: return await fail("descent")
	await create_timer(8.).timeout
	if game.chapter or not game.menu_root: return await fail("return to title")
	print("OUTBOUND OK")
	game.queue_free()
	var until := Time.get_ticks_msec()+180
	while Time.get_ticks_msec()<until: await process_frame
	quit()
