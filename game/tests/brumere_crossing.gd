extends SceneTree
## godot --headless --path game --fixed-fps 15 --quit-after 55000 -s res://tests/brumere_crossing.gd
## Only turn and hold movement actions. The normal controller, terrain,
## collision shapes and streaming budget remain in use for the entire run.
const Atlas = preload("res://worlds/brumere/atlas.gd")
const HZ := 60
var world
var player: PlayerTP
var shifts := 0
var steps := 0
var westward := false
var bridge := false
var start_time := 0
var lost := 0
var worst_drop := 0.
var max_gap := 0
var current_gap := 0
var stalled := 0
var stuck := 0
var longest_stall := 0

func _initialize() -> void:
	Engine.physics_ticks_per_second = HZ
	run.call_deferred()

func finish(error := "") -> void:
	Input.action_release("f")
	Input.action_release("sprint")
	if error: printerr("FAIL ",error," at ",world.at()," frame ",steps)
	print("Brumere crossing ", "PASS" if not error else "FAIL", " | position ",world.at(),
		" | shifts ",shifts," | physics ticks ",steps," | elapsed ms ",Time.get_ticks_msec()-start_time)
	print("Lost floor ticks ",lost," | longest gap ",max_gap," | max height deficit ",worst_drop)
	print("Non-progress ticks ",stalled," | longest run ",longest_stall)
	quit(1 if error else 0)

func run() -> void:
	start_time = Time.get_ticks_msec()
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	# The dummy mixer runs on wall time. Do not queue thousands of accelerated
	# footsteps. Movement, collisions and world streaming keep their live code.
	for surface in ["green","stone","metal"]:
		for i in 4: world.sfx.streams["step_%s_%d"%[surface,i]] = null
	root.add_child(world)
	for i in 900:
		if not world.arriving: break
		await process_frame
	player = world.walker
	for i in HZ: await physics_frame
	var p: Vector2 = world.at()
	if world.arriving or p.distance_to(world.atlas.stops[0])>.05 or not player.is_on_floor():
		finish("Invalid Belford departure")
		return
	print("Belford departure ",p)
	var origin: Vector2 = world.offset
	var milestone := -2000.
	player.face(0.)
	Input.action_press("f")
	while steps < 208000:
		var previous := p
		var tick := Engine.get_physics_frames()
		var time := Time.get_ticks_usec()
		await physics_frame
		steps += 1
		if not is_instance_valid(player) or world.walker != player or world.arriving or world.overlay.loading:
			finish("Traveller replaced or loading resumed")
			return
		p = world.at()
		if origin != world.offset:
			origin = world.offset
			shifts += 1
		if not player.is_on_floor():
			current_gap += 1
			lost += 1
			max_gap = maxi(max_gap,current_gap)
			worst_drop = maxf(worst_drop,46.075-player.position.y)
			if current_gap > 2 or worst_drop > .10:
				finish("Lost floor contact at height %f" % player.position.y)
				return
		else: current_gap = 0
		if p.distance_to(previous) > player.run/HZ+.025:
			finish("Discontinuous position from %s" % previous)
			return
		if not westward:
			if p.y > .16:
				if steps > 1600: break
				continue
			print("Turning west on the main line ",p)
			player.face(90.)
			Input.action_press("sprint")
			westward = true
			continue
		# Count isolated vertical-only floor corrections, but reject any
		# consecutive misses and any run with over 0.1% such ticks.
		if previous.x-p.x < .01:
			stalled += 1
			stuck += 1
			longest_stall = maxi(longest_stall,stuck)
			if stalled <= 3:
				print("Single tick ",p," tick delta ",Engine.get_physics_frames()-tick,
					" wall us ",Time.get_ticks_usec()-time," slide ",player.get_position_delta())
		else: stuck = 0
		if stuck > 1 or absf(p.y)>.65:
			finish("Stopped or drifted off the centreline from %s" % previous)
			return
		if p.x < milestone:
			print("West ",p," shifts ",shifts," elapsed ms ",Time.get_ticks_msec()-start_time)
			milestone -= 2000.
		if not bridge and p.x <= Atlas.VIADUCT:
			bridge = true
			print("Rook Viaduct ",p," height ",player.position.y)
		if p.x <= Atlas.CITIES[1].x:
			if not bridge or shifts < 20 or p.distance_to(Atlas.CITIES[1])>1.:
				finish("Invalid Cinderwick arrival")
			elif lost or stalled*1000 > steps:
				finish("Floor contact or motion interrupted")
			else:
				print("Cinderwick reached without sustained stops, lost floor contact or reloading")
				finish()
			return
	finish("Timed out")
