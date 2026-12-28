extends SceneTree
## Exercise the normal loading cover and the seat timer, including the
## frame that actually changes cameras. No frame time threshold on CI.
## godot --path game --script res://tests/ch01_shore_handoff.gd -- test=relay ch=1 q=2 docked=1 fromtitle=1

var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if condition: return
	printerr("FAIL ", message)
	failed = true

func run() -> void:
	seed(77601)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var deadline := Time.get_ticks_msec() + 180000
	while not game.chapter or game.transitioning:
		if Time.get_ticks_msec() > deadline:
			printerr("FAIL loading timeout")
			quit(1)
			return
		await process_frame
	var ch = game.chapter
	var visit: ShoreLeave = ch._prepared_shore
	if not visit or ch.on_foot or ch.shore:
		printerr("FAIL station was already active")
		quit(1)
		return
	var pilot: Actor = ch._pilot_rig
	var commander: Actor = ch._commander
	var hold = visit._prepared_cargo
	check(ch.interactables.is_empty(), "prompts during flight")
	check(visit.cargo == null and not hold.can_process() and not hold.hud.visible, "early inventory")
	check(visit.ops.p == null and visit.ship_doors.size() == 7, "shuttle and doors")
	for branch in visit._staged:
		check(not branch.visible and not branch.can_process(), "active branch " + str(branch.name))
	print("Staged ", visit._staged.size(), " branches")
	var compiles := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	var previous := Time.get_ticks_usec()
	deadline = Time.get_ticks_msec() + 10000
	while not ch.on_foot and Time.get_ticks_msec() < deadline:
		if DisplayServer.get_name() == "headless":
			await process_frame
		else:
			await RenderingServer.frame_post_draw
		var stamp := Time.get_ticks_usec()
		if ch.on_foot:
			var pipelines := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
			print("HANDOFF ms ", (stamp - previous) / 1000.0, " new pipelines ", pipelines - compiles)
		previous = stamp
	if not ch.on_foot or not ch.pl:
		printerr("FAIL disembarkation timeout")
		quit(1)
		return
	check(ch.pl.cam.current and ch.pl.cam.global_position.distance_to(ch.pl.global_position) < 5.0, "camera at bridge on first frame")
	await create_timer(0.4).timeout
	check(ch.shore == visit and ch._prepared_shore == null and visit._staged.is_empty(), "visit reuse")
	check(ch.pl.actor == pilot and pilot.can_process() and ch.hale == commander and commander.can_process(), "actor reuse")
	check(visit.ops.p == ch.pl and visit.cargo == hold and hold.can_process() and hold.combat != null, "controls and equipment")
	check(visit.npcs.size() >= 57 and ch.interactables.size() >= 160, "missing residents or prompts")
	print("Interactions ", ch.interactables.size(), " residents ", visit.npcs.size())
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer: player.stop()
	game.queue_free()
	for i in 8: await process_frame
	print("HANDOFF FAIL" if failed else "HANDOFF OK")
	quit(1 if failed else 0)
