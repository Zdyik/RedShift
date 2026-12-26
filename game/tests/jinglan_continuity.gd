extends SceneTree
## godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_continuity.gd
## Optional arguments after -- are photo and one of foot / intercity.
const Atlas = preload("res://worlds/jing/atlas.gd")
var world

func _initialize() -> void:
	run.call_deferred()

func reachable_sites(atlas: Atlas) -> int:
	# Follow the actual road endpoints. Ignore the roads out to the map edges.
	var links := {}
	for site in atlas.sites.values():
		links[site.pos] = []
	for line in atlas.routes:
		if links.has(line[0]) and links.has(line[-1]):
			links[line[0]].append(line[-1])
			links[line[-1]].append(line[0])
	var seen := {}
	var stack := [atlas.sites[Atlas.CITIES[0]].pos]
	while not stack.is_empty():
		var point: Vector2 = stack.pop_back()
		if seen.has(point): continue
		seen[point] = true
		stack.append_array(links[point])
	return seen.size()

func press_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func in_same_world(player: PlayerTP) -> bool:
	return current_scene == world and world.walker == player and not world.arriving and not world.overlay.loading

func follow_south_road(player: PlayerTP) -> void:
	# Start at the gate, cross the bridge and follow every bend into the village.
	var key := Vector2i.DOWN
	var dest: Dictionary = world.atlas.sites[key]
	var road := PackedVector2Array()
	for path in world.atlas.routes:
		if path[0] == Vector2.ZERO and path[-1] == dest.pos: road = path
	if road.is_empty(): return fail("No road out of the south gate")
	var previous: Vector2 = world.at()
	var distance := 0.
	Input.action_press("sprint")
	Input.action_press("f")
	for point in road.slice(1):
		var ticks := ceili((previous.distance_to(point) / player.run + 5.) * Engine.physics_ticks_per_second)
		for i in ticks:
			var delta: Vector2 = point - previous
			if delta.length() < 1.: break
			if i % 6 == 0:
				var turn := InputEventMouseMotion.new()
				turn.relative.x = wrapf(player.yaw - rad_to_deg(atan2(-delta.x,-delta.y)),-180.,180.) / .12
				root.push_input(turn,true)
			await physics_frame
			if not in_same_world(player): return fail("Interrupted on foot")
			var here: Vector2 = world.at()
			var step := here.distance_to(previous)
			if step > player.run / Engine.physics_ticks_per_second + .03:
				return fail("Position jump on foot from %s to %s" % [previous,here])
			distance += step
			previous = here
		if previous.distance_to(point) > 1.: return fail("Blocked at %s heading for %s" % [previous,point])
	Input.action_release("sprint")
	Input.action_release("f")
	if world.overlay.here != key or not player.is_on_floor(): return fail("Village arrival on foot")
	print("Continuous run (photo=",world.photo,"): south gate to ",dest.title," ",previous,", ",roundi(distance)," m")
	await finish()

func run() -> void:
	var photo := "photo" in OS.get_cmdline_user_args()
	var scene := preload("res://worlds/jing/jinglan_photo.tscn") if photo else preload("res://worlds/jing/jinglan.tscn")
	world = scene.instantiate()
	if "base" in OS.get_cmdline_user_args(): world.photo = false
	photo = world.photo
	root.add_child(world)
	current_scene = world
	var reachable := reachable_sites(world.atlas)
	print("Road network: ",reachable,"/",world.atlas.sites.size()," sites accessible from the capital")
	if reachable != 961 or reachable != world.atlas.sites.size():
		return fail("Disconnected road network")
	for i in 600:
		if not world.arriving: break
		await physics_frame
	for i in 42: await physics_frame
	var player: PlayerTP = world.walker
	if world.arriving or not player.is_on_floor(): return fail("Could not enter capital")
	if "foot" in OS.get_cmdline_user_args():
		await follow_south_road(player)
		return
	var start: Vector2 = world.at()
	var intercity := "intercity" in OS.get_cmdline_user_args()
	var key: Vector2i = Atlas.CITIES[1] if intercity else Atlas.PADDY
	var target: Dictionary = world.atlas.sites[key]
	# Land at the same south gate used on first arrival, without using visit().
	var landing: Vector2 = target.pos + (Vector2(0,512) if intercity else Vector2.ZERO)
	var delta := landing - start
	var previous := start
	var offset: Vector2 = world.offset
	var changes := 0
	if intercity: press_key(KEY_2)
	press_key(KEY_R)
	if world.mounts.mode != "sword": return fail("Takeoff failed")
	var turn := InputEventMouseMotion.new()
	turn.relative = Vector2((deg_to_rad(player.yaw) - atan2(-delta.x,-delta.y)) / .0021,0)
	root.push_input(turn,true)
	Input.action_press("jump")
	Input.action_press("sprint")
	Input.action_press("f")
	# Allow normal acceleration and climb, then coast to a stop above the destination.
	var timeout := ceili(delta.length() / 60.) + 30
	for i in timeout * Engine.physics_ticks_per_second:
		await physics_frame
		if not in_same_world(player):
			return fail("Scene change, player replacement or loading during flight")
		if intercity and world.overlay.marker != target.pos:
			return fail("Lost city waypoint during flight")
		var here: Vector2 = world.at()
		if here.distance_to(previous) > 60.0 / Engine.physics_ticks_per_second + .01:
			return fail("Position jump from %s to %s" % [previous,here])
		previous = here
		if offset != world.offset:
			changes += 1
			offset = world.offset
		if player.position.y > 520: Input.action_release("jump")
		if here.distance_to(landing) < 10:
			Input.action_release("f")
			if world.mounts.speed < .05: break
	Input.action_release("sprint")
	if changes == 0 or previous.distance_to(landing) > 3 or world.overlay.here != key:
		return fail("Did not reach %s at %s, stopped at %s" % [target.title,landing,previous])
	press_key(KEY_R)
	for i in 42:
		await physics_frame
		if not in_same_world(player):
			return fail("Scene change, player replacement or loading on landing")
	if world.mounts.mode != "foot" or not player.is_on_floor() or absf(player.position.y - world.atlas.site_y(target)) > .2:
		return fail("Missing ground at %s" % world.at())
	print("Continuous flight (photo=",photo,"): ",start," to ",target.title," ",world.at(),
			", ",roundi(start.distance_to(world.at()))," m, ",changes," origin changes, landed on foot")
	await finish()

func finish() -> void:
	# Fixed-fps tests can outrun the audio driver. Let it release the last footsteps.
	for sound in world.sfx.pool: sound.stop()
	unload_current_scene()
	for i in 12:
		OS.delay_msec(10)
		await process_frame
	quit(0)

func fail(message: String) -> void:
	printerr("FAIL ",message)
	quit(1)
