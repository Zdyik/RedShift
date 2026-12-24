extends SceneTree
## Fast controller checks. Run with --headless --fixed-fps 60 --script res://tests/player_tp.gd

class Controls extends Node:
	var sfx := self
	var mouse := Vector2.ZERO
	func take_mouse() -> Vector2:
		var motion := mouse
		mouse = Vector2.ZERO
		return motion
	func play(_sound: String, _db: float, _pitch: float) -> void: pass

var game := Controls.new()
var pl: PlayerTP
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func box(pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = pos
	root.add_child(body)
	return body

func check(ok: bool, label: String) -> void:
	print("  OK " if ok else "  FAIL ", label, " at ", pl.position.snappedf(0.001))
	if not ok: failures += 1

func spawn(x: float) -> void:
	pl.velocity = Vector3.ZERO
	pl.position = Vector3(x, 0.05, 1.1)
	pl.face(0)
	for i in 15: await physics_frame

func stairs(action: String, diagonal := false) -> void:
	await spawn(0.06)
	if action: Input.action_press(action)
	Input.action_press("f")
	if diagonal: Input.action_press("r")
	var fastest := 0.0
	var speed := pl.walk if action == "down" else (pl.run if action == "sprint" else pl.jog)
	for i in int(Engine.physics_ticks_per_second * (6.0 / speed + 0.25)):
		var start := pl.position
		await physics_frame
		fastest = maxf(fastest, absf(pl.position.z - start.z) * Engine.physics_ticks_per_second)
		if pl.position.z < -2.6: break
	Input.action_release("f")
	if diagonal: Input.action_release("r")
	if action: Input.action_release(action)
	var mode := "diagonal" if diagonal else (action if action else "jog")
	check(pl.position.z < -2.55 and absf(pl.position.y - 1.2) < 0.02, mode + " climb narrow steps")
	check(fastest < speed + 0.2, "no forward jumps (peak %.2f m/s)" % fastest)
	Input.action_press("b")
	for i in Engine.physics_ticks_per_second * 2:
		await physics_frame
		if pl.position.z > 0.8: break
	Input.action_release("b")
	check(pl.position.z > 0.75 and absf(pl.position.y) < 0.02, "descend")

func corner_camera() -> void:
	box(Vector3(-19.56, 1.5, 0), Vector3(0.16, 3, 8))
	box(Vector3(-20, 1.5, 1.54), Vector3(8, 3, 0.16))
	box(Vector3(-20, 2.18, 0), Vector3(8, 0.16, 8))
	await spawn(-20)
	pl.pitch = 0
	pl.run = pl.jog # carrying cargo
	var min_gap := INF
	for i in 144:
		game.mouse = Vector2(-250, 300 * sin(i * 0.26))
		await process_frame
		var p := pl.cam.global_position
		min_gap = minf(min_gap, minf(-19.64 - p.x, 1.46 - p.z))
		min_gap = minf(min_gap, minf(p.y, 2.1 - p.y))
	check(min_gap > 0.13 and is_finite(pl.cam.fov), "corner, floor and ceiling clearance %.3f m" % min_gap)
	pl.run = 7.8
	pl.face(0)
	pl.pitch = 0
	for i in 20: await process_frame
	check(not pl.actor.visible, "clear sight with back against wall")
	pl.face(-135)
	await process_frame
	await process_frame
	check(pl.cam.position.distance_to(pl.position + Vector3.UP * 1.5) < 1.6, "camera eases out")
	for i in 36: await physics_frame
	check(pl.actor.visible and pl.cam.position.distance_to(pl.position + Vector3.UP * 1.5) > 2.6, "recover full boom")

func run() -> void:
	for action in ["l", "r", "f", "b", "sprint", "jump", "down"]:
		if not InputMap.has_action(action): InputMap.add_action(action)
	root.add_child(game)
	box(Vector3(0, -0.1, 0), Vector3(50, 0.2, 40))
	for i in 6:
		var height := 0.20 * (i + 1)
		box(Vector3(0, height * 0.5, -3 - 0.18*i), Vector3(1.2, height, 6 - 0.36*i))
	for x in [-0.49, 0.49]:
		box(Vector3(x, 1.8, -1), Vector3(0.20, 3.6, 8))
	box(Vector3(5, 0.35, -1), Vector3(3, 0.7, 2))
	box(Vector3(10, 0.14, -1), Vector3(3, 0.28, 2))
	box(Vector3(10, 2.0, 0), Vector3(3, 0.24, 4))
	for side in [-1, 1]:
		var rail := box(Vector3(15 + side * 0.42, 1.5, -0.5), Vector3(0.2, 3, 5))
		rail.rotation.y = deg_to_rad(side * 12.0)
	var ramp := box(Vector3(-10, 1.95, -0.5), Vector3(3, 0.3, 5))
	ramp.rotation.x = deg_to_rad(-24)
	pl = PlayerTP.make(game)
	root.add_child(pl)
	for action in ["down", "", "sprint"]: await stairs(action)
	await stairs("", true)
	for x in [5, 10]:
		await spawn(x)
		Input.action_press("f")
		for i in Engine.physics_ticks_per_second: await physics_frame
		Input.action_release("f")
		check(pl.position.z > 0.30 and pl.position.z < 0.36 and pl.position.y < 0.02, "tall ledge / low ceiling still blocks")
		if x == 5:
			Input.action_press("jump")
			await physics_frame
			Input.action_release("jump")
			for i in 40: await physics_frame
			check(pl.position.z < -0.3 and absf(pl.position.y - 0.7) < 0.02, "jump still mantles a high ledge")
	for x in [15, -10]:
		await spawn(x)
		Input.action_press("f")
		var closest := 1.1
		for i in Engine.physics_ticks_per_second * 2:
			await physics_frame
			closest = minf(closest, pl.position.z)
		check(closest < 0 and pl.position.z - closest > 0.20 and pl.actor.state == "idle", "back out of pinch, closest %.3f" % closest)
		Input.action_release("f")
		Input.action_press("b")
		for i in Engine.physics_ticks_per_second / 3: await physics_frame
		Input.action_release("b")
		check(pl.position.z > 0.65, "steer away after pinch")
	await spawn(-5)
	game.mouse = Vector2(-750, 100)
	for i in 10: await process_frame
	check(absf(pl.yaw - 90) < 0.01 and absf(pl.pitch + 16) < 0.01, "consume mouse once")
	Input.action_press("f")
	for i in Engine.physics_ticks_per_second / 2: await physics_frame
	# At 144 FPS some frames have no physics tick. The camera should still
	# cover the same distance per frame while cruising at constant speed.
	var peak_error := 0.0
	await process_frame
	for i in 12:
		var before := pl.cam.position.x
		await process_frame
		var speed := (before - pl.cam.position.x) / game.get_process_delta_time()
		peak_error = maxf(peak_error, absf(speed - pl.jog))
	check(peak_error < 0.05, "camera follows at cruising speed, peak error %.3f m/s" % peak_error)
	Input.action_release("f")
	var stop := pl.position
	for i in Engine.physics_ticks_per_second / 3: await physics_frame
	check(stop.x < -6.8 and absf(stop.z - 1.1) < 0.01, "move along camera heading")
	check(pl.position.distance_to(stop) < 0.16 and pl.actor.state == "idle", "release brakes promptly")
	Input.action_press("jump")
	for i in 12: await physics_frame
	Input.action_release("jump")
	check(pl.position.y > 0.65, "jump")
	for i in 45: await physics_frame
	check(pl.is_on_floor() and pl.position.y < 0.02, "land")
	await spawn(-5)
	Input.action_press("r")
	for i in 12: await physics_frame
	Input.action_release("r")
	Input.action_press("l")
	for i in 4: await physics_frame
	Input.action_release("l")
	check(pl.velocity.x < -1.0 and pl.velocity.x > -pl.jog, "reverse strafe smoothly")
	await corner_camera()
	quit(1 if failures else 0)
