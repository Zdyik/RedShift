extends SceneTree
## Run with --headless --fixed-fps 60 -s res://tests/brumere_coast.gd -- city=5
## No warp, jump or collision override. Only turn and hold forward + sprint.
const Atlas = preload("res://worlds/brumere/atlas.gd")
var world
var frames := 0
var lowest := INF
var highest := -INF
var lost_ground := 0
var air_frames := 0
var distance := 0.
var changes := 0

func _initialize() -> void:
	run.call_deferred()

func fail(message: String) -> void:
	Input.action_release("f")
	Input.action_release("sprint")
	printerr("COAST FAIL ",message," at ",world.at()," height ",world.walker.position.y)
	quit(1)

func run() -> void:
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	# Accelerated physics runs much faster than the dummy audio driver.
	# Avoid queuing hundreds of footsteps in this traversal-only test.
	for surface in ["green","stone","metal"]:
		for i in 4: world.sfx.streams["step_%s_%d"%[surface,i]] = null
	root.add_child(world)
	for i in 900:
		if not world.arriving: break
		await process_frame
	for i in 36: await physics_frame
	if world.arriving or world.at().distance_to(world.atlas.stops[4])>.25:
		fail("Expected Capehaven forecourt at launch, pass -- city=5")
		return
	var pier := Atlas.PIER
	# West avenue leads to the dry neck of the headland. The eastern
	# avenue looks straight at the beacon but runs into the tidal inlet.
	var route := [
		Atlas.CITIES[4]+Vector2(0,120),
		Atlas.CITIES[4]+Vector2(-40,120),
		Vector2(-40,23280),Vector2(-54,23346),Vector2(-40,23416),
		Vector2(-40,23543),Vector2(40,23543),
		pier-Vector2(0,4),pier+Vector2(0,96),
		pier+Vector2(-10,96),pier+Vector2(-10,124),pier+Vector2(0,124)]
	var previous: Vector2 = world.at()
	var origin: Vector2 = world.offset
	var here: Vector2 = previous
	Input.action_press("f")
	Input.action_press("sprint")
	for goal: Vector2 in route:
		var start := previous
		var step_frame := frames
		while previous.distance_to(goal)>.57:
			var v := goal-previous
			world.walker.face(rad_to_deg(atan2(-v.x,-v.y)))
			await physics_frame
			frames += 1
			here = world.at()
			distance += here.distance_to(previous)
			var h: float = world.walker.position.y
			lowest = minf(lowest,h)
			highest = maxf(highest,h)
			if world.walker.is_on_floor(): air_frames = 0
			else:
				lost_ground += 1
				air_frames += 1
			if world.offset != origin:
				changes += 1
				origin = world.offset
			if h < .1 or previous.distance_to(here)>.34 or air_frames>4 or frames>21000:
				fail("Water, position discontinuity, drop or timeout")
				return
			if frames-step_frame == 120:
				if start.distance_to(here)<.55:
					fail("Blocked route")
					return
				start = here
				step_frame = frames
			previous = here
		print("Reached ",here," height ",world.walker.position.y," frame ",frames)
	Input.action_release("f")
	Input.action_release("sprint")
	for i in 30: await physics_frame
	if world.at().distance_to(route[-1])>.9 or absf(world.walker.position.y-4.18)>.08 or not world.walker.is_on_floor():
		fail("Did not finish on the seaward gallery")
		return
	print("COAST PASS ",distance,"m in ",frames," frames, height ",lowest," to ",highest,
		", lost ground ",lost_ground,", origin shifts ",changes)
	world.queue_free()
	await process_frame
	await process_frame
	quit()
