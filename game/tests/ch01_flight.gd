extends SceneTree
## Rendered integration test. Start with --script res://tests/ch01_flight.gd -- test=flight ch=1
## Uses the game's auto-dialogue mode, ordinary input actions and collision-aware walking.
var game
var ch
var trace := []
var obs := {}
var capture_path := "qa/evidence/phase8/"
var folder: String
var alignment := {}
var angles := {}
var gates := []
var pivot_error := 0.0
var flight_deployments := 0
var last_mode := ""
var movie: FileAccess
var frame_count := 0
# The direct diagonal to Hale crosses the parked Pipit at (-17, 52).
# Follow the clear side of the apron both ways, leaving the shuttle solid.
var route := [Vector2(1.15,-29.8), Vector2(1.15,-26.9), Vector2(0,-25.95), Vector2(0,16.68), Vector2(3.8,16.68), Vector2(3.8,22.64), Vector2(0,22.64), Vector2(0,41.8), Vector2(-6,58)]
var walking := false
var target := Vector3.ZERO
var tolerance := 0.28
var next_sample := 0.0

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("capture_set="):
			var tag:=arg.trim_prefix("capture_set=").validate_filename()
			if not tag.is_empty() and tag not in [".",".."]:capture_path+=tag+"/"
	folder=ProjectSettings.globalize_path("res://../"+capture_path)
	DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()

func snap(id: String, inputs: Array):
	var state = {"chapter":game.chapter_idx+1, "step":ch.step, "dock":ch.dock_state, "mode":game.hud.mode,
		"jump":ch.jumping, "speed":game.hud.fly.speed, "mfd":ch.pit.data.speed, "t":ch.t}
	obs[id] = {"id":id, "inputs":inputs, "state":state}
	print("OBS ", id, " ", state)

# Optional fixed-step review footage. Keep the normal-time evidence separate.
func record_frame():
	if not is_instance_valid(ch) or not movie or ch.on_foot: return
	var take: bool = (ch.step == 0 and ch.t >= 1.75) or ch.dock_state in ["corridor","enter","out"]
	take = take or (ch.dock_state == "docked" and ch.land_hold >= 0 and ch.land_hold < 5.3)
	take = take or (ch.step >= 5 and ch.dock_state == "")
	if not take: return
	movie.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(0.94))
	frame_count += 1

func save_image(id):
	if movie: return
	var img := root.get_texture().get_image()
	if img.save_jpg(folder + id + ".jpg",0.92) != OK: fail("screenshot")
	print("FRAME ",id)

func fail(msg):
	printerr("CH01 failure ", msg)
	if ch and ch.pl: printerr(" at ",ch.vessel.to_local(ch.pl.global_position))
	save_image("diagnostic")
	quit(1)

func _physics_process(_dt):
	if not walking: return false
	var diff: Vector3 = target - ch.pl.global_position
	diff.y = 0
	if ch.t > next_sample:
		trace.append([snappedf(ch.t,0.01), str(ch.vessel.to_local(ch.pl.global_position).snappedf(0.01))])
		next_sample = ch.t + 0.25
	if diff.length() < tolerance:
		Input.action_release("f")
		walking = false
		return false
	var yaw := rad_to_deg(atan2(-diff.x,-diff.z))
	# Deterministic test steering. Movement still uses input, collisions and gravity.
	ch.pl.face(yaw)
	Input.action_press("f", clampf(diff.length()*0.85,0.4,1))
	return false

func walk(pos: Vector3, radius := 0.28):
	print("WALK ", ch.vessel.to_local(pos))
	target = pos
	tolerance = radius
	walking = true
	var until = ch.t + 16
	while walking:
		await process_frame
		if ch.t > until:
			fail("blocked")
			await process_frame

func key(code):
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	trace.append([ch.t, "press", code])
	await create_timer(0.14).timeout
	ev = InputEventKey.new()
	ev.physical_keycode = code
	Input.parse_input_event(ev)

func landing_fit() -> bool:
	var hull: Node3D = ch.vessel.model
	var systems:=hull.get_node_or_null("KestrelSystems") as Node3D
	if not systems or not systems.transform.is_equal_approx(Transform3D.IDENTITY):return false
	for door in ch.shore.ship_doors:
		for leaf in door.leaves:
			if leaf[0].get_parent()!=hull:return false
	var pad: Vector3 = ch.station.pad
	var err := 0.0
	if ch.station.clamps.size() != 4 or ch.station.clamp_stroke < 0.999: return false
	if ch.vessel.sweep != 1.0: return false
	if not hull.find_child("Monocoque",true,false) or not hull.find_child("Bulkhead",true,false): return false
	if not game.sfx.stream("clamp_lock"): return false
	for clamp_arm in ch.station.clamps:
		var jaw: Vector3 = ch.station.to_local(clamp_arm.head.global_position) - pad
		var nose := jaw.z < 0.0
		var pivot := ("LEGLO_F" if nose else "FOOT_") + ("L" if jaw.x<0 else "R")
		var foot := hull.find_child(pivot,true,false) as Node3D
		if not foot: return false
		var offset := Vector3(signf(jaw.x) * (0.811 if nose else 0.761), -3.4 if nose else -3.1, 0)
		var socket: Vector3 = ch.station.to_local(foot.to_global(offset)) - pad
		err = maxf(err,jaw.distance_to(socket))
	alignment = {"jawCount":4,"maxErrorMetres":err,"compressionMetres":ch.vessel.sink}
	print("LANDING ", alignment)
	return err < 0.04

func check_shot():
	var shot: String = ch.shots.name
	if ch.dock_state == "corridor":
		for i in ch.station.guide.size():
			if ch.station.guide[i].emission_energy_multiplier > 3.95 and not gates.has(i):
				gates.append(i)
	if ch.dock_state == "out":
		var ts: float = ch.dock_t
		if ts > 5.45 and ts < 9.95:
			var local: Vector3 = ch.station.to_local(ch.vessel.global_position)
			var pivot: Vector3 = ch.station.pad + Vector3(-13, Vessel.GEAR_HEIGHT + 16, 0)
			pivot_error = maxf(pivot_error, pivot.distance_to(local))
		if ts < 13.9 and ch.vessel.sweep < 1.0: return fail("early wing opening")
		if ts > 16.15 and ch.vessel.sweep > 0.0: return fail("late wing opening")
		if ts > 13.9 and ch.vessel.target.vtol > 0.01: return fail("wing deployment reversed")
		var mode := "flight" if ch.vessel.target.vtol < 0.01 else "hover"
		if mode == "flight" and mode != last_mode: flight_deployments += 1
		last_mode = mode
	if ch.dock_state == "enter" and ch.dock_t >= 7.0 and ch.vessel.sweep != 1.0: return fail("late sweep")
	if not ch.ext_cam.current or shot in ["pilot","chase",""]: return
	if game.hud.mode != "cine" or game.hud.letterbox_target != 1.0: return fail("exterior HUD")
	if not angles.has(shot): angles[shot] = {"first":ch.t, "frames":0}
	angles[shot].frames += 1
	# Hero shots must retain both the bow and the exhaust housings inside the matte.
	if shot == "wing":
		var wing = ch.vessel.wings[0 if ch.dock_state == "enter" else 1]
		for arc in wing.arcs:
			var tip: Vector3 = wing.rotor.to_global(arc.frames[-1].origin)
			# unproject_position uses stretched viewport coordinates.
			var coord: Vector2 = ch.ext_cam.unproject_position(tip) / root.get_visible_rect().size
			if coord.x < .03 or coord.x > .97 or coord.y < .11 or coord.y > .89:
				print("WING CROP ",ch.dock_t," ",coord)
				return fail("wingtip framing")
		if ch.vessel.sweep < 1.0 and ch.vessel.stabilization > 0: return fail("unseated collar")
	if shot == "traverse" and ch.dock_t > 7.6 and ch.vessel.stabilization < .95:
		return fail("unpowered collar")
	if shot in ["traverse","parked","turn","depart","escape","rings"]:
		for z in [-57.0, 53.0]:
			var mark: Vector3 = ch.vessel.to_global(Vector3(0,5,z))
			var uv: Vector2 = ch.ext_cam.unproject_position(mark) / root.get_visible_rect().size
			if ch.ext_cam.is_position_behind(mark) or uv.x < .015 or uv.x > .985 or uv.y < .11 or uv.y > .89:
				print("CROP ",shot," at ",ch.dock_t," z ",z," point ",uv)
				return fail("hero shot framing")
	var moment := {"orbit":2.1,"flyby":.72,"rings":2.3,"reveal":2.15,"wing":1.36,"traverse":5.86,"descent":1.65,"gear":1.79,"parked":1.4,
		"ignition":1.5,"turn":2.6,"depart":2.78,"escape":3.05}
	# The pad traverse now eases into a faster slide. Sample the original
	# camera pose on its animation timeline, independent of wall time.
	if not moment.has(shot) or angles[shot].has("capture"): return
	var at_pose:bool = ch.dock_t > 7.55 + moment[shot] if shot == "traverse" else ch.t > angles[shot].first + moment[shot]
	if at_pose:
		angles[shot].capture = ch.t
		save_image(shot)

func run():
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	if game.targs.has("fromtitle"):
		var deadline := Time.get_ticks_msec() + 180000
		while not game.chapter or game.transitioning:
			await process_frame
			if Time.get_ticks_msec() > deadline: return fail("title loading timeout")
	ch = game.chapter
	if game.targs.has("reel"):
		movie = FileAccess.open(game.targs.reel,FileAccess.WRITE)
		if not movie: return fail("open movie")
		RenderingServer.frame_post_draw.connect(record_frame)
	if not game.targs.has("docked"):
		if not ch.opening or not ch.ext_cam.current: return fail("opening camera")
		while ch.opening:
			await process_frame
			check_shot()
			if ch.t > 10: return fail("opening timeout")
		if not ch.cam.current or game.hud.mode != "fly" or ch.vstick.length() > 0.0: return fail("opening handoff")
		if ch.ship.position.length() > .05 or absf(ch.spd-195.0) > .01: return fail("opening trajectory")
	else:
		await create_timer(2.0).timeout
	snap("launch",[])
	if not game.targs.has("docked"):
		await create_timer(3.5).timeout
		save_image("approach")
		snap("render",["coast"])
		obs.render.visual = capture_path+"approach.jpg"
		await key(KEY_V)
		await create_timer(1.5).timeout
		if not ch.chase_on or not ch.ext_cam.current: return fail("chase toggle")
		var offset: float = ch.ext_cam.global_position.distance_to(ch.ship.global_position)
		if absf(offset - ch.chase_off.length()) > 0.02: return fail("chase camera separation")
		save_image("chase")
		await key(KEY_V)
		if not ch.cam.current: return fail("pilot toggle")
		await key(KEY_F)
		if ch.dock_state != "approach": return fail("manual dock")
		snap("input",["V","V","F"])
		obs.input.state.chaseDistanceMetres = offset
		while not ch.on_foot:
			await process_frame
			check_shot()
			if ch.t > 110: return fail("docking timeout")
	await create_timer(2.2).timeout
	save_image("bridge")
	if not landing_fit(): return fail("shoe/clamp alignment")
	if game.quality >= 2 and not game.targs.has("bay_stock"):
		if not ch.bay or not ch.bay.inside or not ch.env.ssr_enabled or not root.use_taa: return fail("cabin lighting")
		if not game.targs.has("docked") and (ch.bay.effect._failed or ch.bay.effect._last_frame < 0):
			return fail("missing reflection pass")
	for p in route: await walk(ch.vessel.to_global(Vector3(p.x,0,p.y)))
	await walk(ch.hale_pos,2.1)
	await create_timer(0.6).timeout
	save_image("commander")
	await key(KEY_F)
	await create_timer(3.5).timeout
	if ch.step != 4: return fail("briefing")
	for i in range(route.size()-1,-1,-1):
		await walk(ch.vessel.to_global(Vector3(route[i].x,0,route[i].y)))
	await walk(ch.helm_i.pos,1.0)
	await create_timer(0.4).timeout
	var combat = ch.shore.cargo.combat
	var view = combat.visuals.view
	if view.get_parent() != ch.pl.cam: return fail("walk camera weapon rig")
	await key(KEY_F)
	if ch.step != 5: return fail("helm")
	while not game.hud.fly.jump_ready:
		await process_frame
		check_shot()
		if ch.dock_state == "out" and ch.dock_t >= ch.PILOT_RETURN:
			if ch.station.clamp_stroke > 0.001: return fail("clamp release")
			if game.hud.fly.speed != ch.pit.data.speed or game.hud.fly.speed <= 0 or not ch.vessel.engines_wanted:
				return fail("departure speed or ignition")
			if not ch.cam.current or game.hud.mode != "fly": return fail("pilot return")
			if ch.dock_t > ch.LAUNCH_END - 0.84 and not obs.has("coreLoop"):
				snap("coreLoop",["walk to Hale","F","auto choice 1","walk to helm","F"])
				save_image("departure")
		if ch.t > 215: return fail("launch timeout")
	if not obs.has("coreLoop") or not ch.field_done or ch.chase_on: return fail("departure handoff")
	if not is_instance_valid(view) or view.get_parent() or combat.p or combat.panel.visible:
		return fail("weapon rig during flight")
	if pivot_error > 0.005 or flight_deployments != 1: return fail("pivot or wings")
	if ch.bay:
		if ch.bay.camera or not ch.env.ssr_enabled or not root.use_taa or ch.bay.effect._failed:
			return fail("native return")
		obs.coreLoop.state.lastReflectionFrame = ch.bay.effect._last_frame
	if not game.targs.has("docked"):
		if gates != [4,3,2,1,0]: return fail("guide order " + str(gates))
		obs.coreLoop.state.guideOrder = gates
		for shot in ["orbit","flyby","rings","reveal","wing","traverse","descent","gear","parked","ignition","turn","depart","escape"]:
			if not angles.has(shot) or not angles[shot].has("capture"): return fail("missing shot " + shot)
	obs.coreLoop.state.landing = alignment
	obs.coreLoop.state.pivotErrorMetres = pivot_error
	obs.coreLoop.state.deployments = flight_deployments
	obs.coreLoop.state.shots = angles
	await create_timer(1).timeout
	trace.append([ch.t,"hold","jump"])
	Input.action_press("jump")
	await create_timer(0.65).timeout
	save_image("charge")
	Input.action_release("jump")
	trace.append([ch.t,"release","jump"])
	await create_timer(0.9).timeout
	if ch.jump_hold != 0 or ch.jumping or ch.jump_field.visible: return fail("charge cancel")
	trace.append([ch.t,"hold","jump"])
	Input.action_press("jump")
	await create_timer(2.3).timeout
	Input.action_release("jump")
	trace.append([ch.t,"release","jump"])
	if not ch.jumping or ch.step != 6 or game.hud.mode != "cine": return fail("jump")
	snap("outcome",["Space 0.65s","release","Space 2.3s"])
	await create_timer(0.8).timeout
	save_image("jump")
	if not ch.jump_field.visible or ch.cam.fov < 76 or ch.cam.fov > 98.1: return fail("jump lens")
	obs.outcome.state.fov = ch.cam.fov
	if movie:
		while ch.jump_t < 2.72: await process_frame
		RenderingServer.frame_post_draw.disconnect(record_frame)
		movie.close()
		print("MOVIE frames ",frame_count)
		game.queue_free()
		await process_frame
		await process_frame
		quit()
		return
	var bridge_timeout := create_timer(10.0)
	while not ch.pl or combat.p != ch.pl:
		await process_frame
		if bridge_timeout.time_left <= 0.: return fail("outbound weapon handoff timeout")
	if not is_instance_valid(view) or combat.visuals.view != view or view.get_parent() != ch.pl.cam:
		return fail("outbound camera weapon rig")
	for pool in [combat.fx.near, combat.fx.near_smoke]:
		if not is_instance_valid(pool.node) or pool.node.get_parent() != view:
			return fail("outbound muzzle effect pool")
	var diagnostic: bool = game.targs.has("docked")
	game.targs.erase("docked")
	await game.start_chapter(0)
	ch = game.chapter
	await create_timer(1.8).timeout
	if not ch.opening or not ch.ext_cam.current: return fail("restart opening")
	await key(KEY_ENTER)
	if ch.opening or game.hud.mode != "fly" or game.hud.opening_alpha != 0: return fail("skip handoff")
	if ch.step != 0 or ch.jumping or game.hud.fly.jump_ready or ch.dock_state != "" or ch.cam.fov != 74 or not ch.cam.current or ch.jump_field.visible: return fail("restart")
	snap("restart",["start_chapter(0)","Enter"])
	if not diagnostic:
		var report = {"schemaVersion":1,"runId":"ch01-relay","environment":{"device":RenderingServer.get_video_adapter_name(),"viewport":str(root.size),"quality":game.quality,"engine":Engine.get_version_info().string},"inputTrace":trace,"observations":obs}
		var file := FileAccess.open(folder+"flight.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(report,"\t"))
		file.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
