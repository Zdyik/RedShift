extends SceneTree
## Rendered integration test. Start with --script res://tests/ch01_flight.gd -- test=flight ch=1
## airframe=2 swap=3 flies the transport in and changes to the survey vessel at Bay 03.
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
var contact_frames := {"enter":0, "out":0}
var flight_deployments := 0
var minimum_drive_clearance := INF
var last_mode := ""
var movie: FileAccess
var frame_count := 0
# Continue down the aisle before turning toward Hale. Pipit's first berth
# now sits on the diagonal from the ramp to the commander.
var route := [Vector2(1.15,-29.8), Vector2(1.15,-26.9), Vector2(0,-25.95), Vector2(0,16.68), Vector2(3.8,16.68), Vector2(3.8,22.64), Vector2(0,22.64), Vector2(0,41.8), Vector2(0,58.)]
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
	var state = {"chapter":game.chapter_idx+1, "ship":ch.vessel.ship_index, "step":ch.step, "dock":ch.dock_state, "mode":game.hud.mode,
		"jump":ch.jumping, "speed":game.hud.fly.speed, "mfd":ch.pit.data.speed, "t":ch.t}
	state.planetshine = ch.planetshine.light_energy
	state.sky = ch.env.ambient_light_energy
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

func menu_press(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	root.push_input(e,true)
	e.pressed = false
	root.push_input(e,true)
	trace.append([ch.t,"menu",code])
	await process_frame

func exchange(index: int) -> bool:
	var old: int = game.ship_index
	var player: Node3D = ch.pl
	var pos := player.global_position
	var pilot_camera := root.get_camera_3d()
	await menu_press(KEY_ESCAPE)
	for commit in [false,true]:
		if not paused or not game.menu_root or game.menu_root.screen != "pause" or game.menu_root.items.size()!=6:
			return false
		await menu_press(KEY_DOWN)
		await menu_press(KEY_ENTER)
		if game.menu_root.screen!="fleet": return false
		await menu_press(KEY_1+index)
		if ch.vessel.ship_index!=index or game.ship_index!=old: return false
		await create_timer(.65).timeout
		await RenderingServer.frame_post_draw
		if commit: save_image("swap")
		await menu_press(KEY_ENTER if commit else KEY_ESCAPE)
		if not commit and (game.ship_index!=old or ch.vessel.ship_index!=old): return false
		if root.get_camera_3d()!=pilot_camera or ch.pl!=player or player.global_position.distance_to(pos)>.03: return false
	print("FLEET exchange ",old," -> ",index)
	return not paused and game.ship_index==index and ch.vessel.ship_index==index and ch.pit.data.ship_index==index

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
	if ch.dock_state in ["enter","docked","out"]:
		var deck: Vector3 = ch.station.global_basis.y
		var origin: Vector3 = ch.station.to_global(ch.station.pad)
		# Verify the value delivered to the deck material in both directions.
		if contact_frames.has(ch.dock_state):
			var offset:Vector3 = ch.station.to_local(ch.vessel.global_position) - ch.station.pad - Vector3.UP * Vessel.GEAR_HEIGHT
			if offset.y > .04 and offset.y < 2.0:
				var pose = ch.station.landing_plate.get_shader_parameter("berth_pose")
				if not pose is Vector3 or pose.distance_to(offset) > .008: return fail("deck shadow misaligned")
				contact_frames[ch.dock_state] += 1
		if ch.vessel.fixed_hull:
			for node in ch.vessel.stock_skin:
				if node.is_visible_in_tree(): return fail("stock geometry exposed in transit")
			for panel in ch.vessel.outer_parts:
				var bounds: AABB = panel.global_transform * panel.mesh.get_aabb()
				var extent := bounds.size.dot(deck.abs())*.5
				var height := (bounds.get_center()-origin).dot(deck)-extent
				minimum_drive_clearance = minf(minimum_drive_clearance,height)
				if height<.25: return fail("fixed hull contacts deck")
		for i in range(2,2 if ch.vessel.fixed_hull else 6):
			var drive: Node3D = ch.vessel.engine_nodes[i]
			# Project the full 2.85 m radius of the gear race onto deck
			# normal, including the bank and suspension dip on landing.
			var axis := drive.global_basis.z
			var radius := 2.85*axis.cross(deck).length()
			var low := (drive.global_position-origin).dot(deck)-radius-.25
			minimum_drive_clearance = minf(minimum_drive_clearance,low)
			if low<.25: return fail("drive strikes the deck")
	if not ch.ext_cam.current or shot in ["pilot","chase",""]: return
	if game.hud.mode != "cine" or game.hud.letterbox_target != 1.0: return fail("exterior HUD")
	if not angles.has(shot): angles[shot] = {"first":ch.t, "frames":0}
	angles[shot].frames += 1
	# Hero shots must retain both the bow and the exhaust housings inside the matte.
	if shot in ["wing","latch"] and ch.vessel.fixed_hull:
		var anchor: Vector3=ch.vessel.to_global(Vector3(0,12,-10))
		if ch.ext_cam.is_position_behind(anchor): return fail("fixed detail framing")
	if shot == "wing" and not ch.vessel.fixed_hull:
		var wing = ch.vessel.wings[0 if ch.dock_state == "enter" else 1]
		for part in [wing.pod,wing.bells[0],wing.bells[1]]:
			var tip: Vector3 = part.to_global(Vector3.BACK*5.8) if part!=wing.pod else part.to_global(Vector3(0,2,-13.5))
			# unproject_position uses stretched viewport coordinates.
			var coord: Vector2 = ch.ext_cam.unproject_position(tip) / root.get_visible_rect().size
			if ch.ext_cam.is_position_behind(tip) or coord.x < .03 or coord.x > .97 or coord.y < .11 or coord.y > .89:
				print("WING CROP ",ch.dock_t," ",coord)
				return fail("vector drive framing")
		if ch.vessel.sweep < 1.0 and ch.vessel.stabilization > 0: return fail("unlocked drive")
	if shot == "traverse" and ch.dock_t > 7.6 and ch.vessel.stabilization < .95:
		return fail("unpowered drive")
	if shot in ["traverse","parked","turn","depart","escape","rings"]:
		for z in [-57.0, 53.0]:
			var mark: Vector3 = ch.vessel.to_global(Vector3(0,5,z))
			var uv: Vector2 = ch.ext_cam.unproject_position(mark) / root.get_visible_rect().size
			if ch.ext_cam.is_position_behind(mark) or uv.x < .015 or uv.x > .985 or uv.y < .11 or uv.y > .89:
				print("CROP ",shot," at ",ch.dock_t," z ",z," point ",uv)
				return fail("hero shot framing")
	var moment := {"orbit":2.1,"flyby":.72,"rings":2.3,"reveal":2.15,"wing":.90,"latch":.68,"traverse":5.86,"descent":1.65,"gear":1.79,"parked":1.4,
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
		if not ch.planetshine.visible or ch.planetshine.light_cull_mask & 4 or ch.env.ambient_light_energy <= 0.:
			return fail("orbital light isolation")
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
		if ch.vessel.fixed_hull:
			await key(KEY_T)
			if ch.vessel.sweep_goal!=0. or game.hud.fly.profile_allowed: return fail("fixed ship profile available")
			save_image("steady")
		elif game.targs.has("swap") and ch.vessel.bow:
			await key(KEY_T)
			await create_timer(float(ch.vessel.spec.change)+.32).timeout
			if ch.vessel.bow.stroke!=1.: return fail("inbound forearm deployment")
			save_image("grapple")
			if game._can_change_ship(): return fail("flight exchange enabled")
		await key(KEY_F)
		if ch.dock_state != "approach": return fail("manual dock")
		snap("input",["V","V","F"])
		obs.input.state.chaseDistanceMetres = offset
		while not ch.on_foot:
			await process_frame
			check_shot()
			if ch.t > 110: return fail("docking timeout")
	# A new top-level walk camera used to spend its first frame in space.
	# A single check after the fade misses the resulting brief sun pulse.
	var handoff: float = ch.t
	while ch.t - handoff < 2.2:
		if ch.pl.cam.global_position.distance_to(ch.pl.global_position) > 6.:
			return fail("walk camera not at spawn")
		if ch.planetshine.visible or ch.sun_light.visible or ch.env.ambient_light_energy > 0.:
			return fail("exterior light during docked camera handoff")
		await process_frame
	save_image("bridge")
	if ch.vessel.bow and ch.vessel.bow.stroke!=0.: return fail("arms out at berth")
	if not landing_fit(): return fail("shoe/clamp alignment")
	if game.targs.has("swap"):
		if not await exchange(int(game.targs.swap)): return fail("berthed exchange")
		if not landing_fit(): return fail("exchange moved ship")
	if game.quality >= 2 and not game.targs.has("bay_stock"):
		if not ch.bay or not ch.bay.inside or not ch.env.ssr_enabled or not root.use_taa: return fail("cabin lighting")
		if not game.targs.has("docked") and (ch.bay.effect._failed or ch.bay.effect._last_frame < 0):
			return fail("missing reflection pass")
	# Pass through the train's side aisle or follow the starboard arc
	# around the planetarium. The same path in reverse returns to the helm.
	if ch.vessel.spec.get("kit","") in ["nightbell","nacre"]:
		route.insert(3,Vector2(.0,-11.97))
		route.insert(4,Vector2(1.14,-10.28))
		route.insert(5,Vector2(1.14,-1.92))
		route.insert(6,Vector2(0.,-.47))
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
		if not ch.planetshine.visible or not is_equal_approx(ch.planetshine.light_energy, obs.launch.state.planetshine) or not is_equal_approx(ch.env.ambient_light_energy, obs.launch.state.sky):
			return fail("orbital lighting not restored after departure")
		if gates != [4,3,2,1,0]: return fail("guide order " + str(gates))
		obs.coreLoop.state.guideOrder = gates
		for shot in ["orbit","flyby","rings","reveal","wing","latch","traverse","descent","gear","parked","ignition","turn","depart","escape"]:
			if not angles.has(shot) or not angles[shot].has("capture"): return fail("missing shot " + shot)
	obs.coreLoop.state.landing = alignment
	obs.coreLoop.state.pivotErrorMetres = pivot_error
	obs.coreLoop.state.deployments = flight_deployments
	if not contact_frames.out or (not game.targs.has("docked") and not contact_frames.enter):
		return fail("unsampled landing contact")
	obs.coreLoop.state.berthContactFrames = contact_frames
	print("BERTH CONTACT ",contact_frames)
	obs.coreLoop.state.exteriorClearanceMetres = minimum_drive_clearance
	print("MINIMUM EXTERIOR CLEARANCE ",minimum_drive_clearance)
	obs.coreLoop.state.shots = angles
	await key(KEY_T)
	if ch.vessel.fixed_hull:
		await create_timer(.44).timeout
		if game.hud.fly.profile_allowed or ch.vessel.sweep_goal!=0. or ch.vessel.sweep_travel!=0.: return fail("unexpected outbound shift")
	else:
		await create_timer(float(ch.vessel.spec.change)+.22).timeout
		if ch.vessel.sweep_travel != -1.: return fail("outbound combat profile")
		if ch.vessel.bow and ch.vessel.bow.stroke!=1.: return fail("outbound forearm deployment")
	trace.append([ch.t,"hold","jump"])
	Input.action_press("jump")
	await create_timer(0.65).timeout
	if ch.vessel.sweep_goal != 0. or ch.vessel.sweep_travel <= -1.: return fail("cruise recovery")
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
	if not ch.jumping or ch.step != 6 or game.hud.mode != "cine" or ch.vessel.sweep_travel != 0.: return fail("jump")
	snap("outcome",["T","Space 0.65s","release","Space 2.3s"])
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
	if ch.vessel.ship_index!=game.ship_index: return fail("restart lost ship")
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
