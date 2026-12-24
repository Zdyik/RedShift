extends SceneTree
## --fixed-fps 60 --script res://tests/ch01_movement.gd -- test=movement ch=1 docked=1 q=2
## Add capture=after with a window for matching screenshots of the ship stairwell.

var game
var vessel: Vessel
var pl: PlayerTP
var failures := 0
var heading: float

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("  OK " if ok else "  FAIL ", label)
	if not ok: failures += 1

func place(pos: Vector3, angle: float, tilt: float) -> void:
	pl.velocity = Vector3.ZERO
	pl.global_position = vessel.to_global(pos)
	pl.face(heading + angle)
	pl.pitch = tilt
	for i in 45: await physics_frame

func capture(label: String) -> void:
	var prefix: String = game.targs.get("capture", "")
	if prefix.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../qa/evidence/movement/")
	DirAccess.make_dir_recursive_absolute(path)
	check(root.get_texture().get_image().save_jpg(path + prefix + "_" + label + ".jpg", 0.94) == OK, label)

func run() -> void:
	seed(421)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in 150: await physics_frame
	pl = game.chapter.pl
	vessel = game.chapter.vessel
	heading = rad_to_deg(vessel.global_basis.get_euler().y)
	print("Spawn ", pl.global_position, " heading ",heading)
	await place(Vector3(4.17, 2.48, 18.8), 0, 9)
	await capture("stairs")
	var cp := vessel.to_local(pl.cam.global_position)
	check(cp.x < 4.46, "right shoulder stays inside stair wall at x=4.52, camera " + str(cp))
	await place(Vector3(4.17, 2.48, 18.8), 90, -5)
	await capture("wall")
	cp = vessel.to_local(pl.cam.global_position)
	check(cp.x < 4.46, "back to stair wall, camera " + str(cp))
	var ray := PhysicsRayQueryParameters3D.new()
	ray.exclude = [pl.get_rid()]
	var blocked := 0
	for i in 180:
		game.mouse_delta = Vector2(-2.0 / 0.12, 0)
		await process_frame
		ray.from = pl.global_position + Vector3.UP * 1.5
		ray.to = pl.cam.global_position
		if not pl.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): blocked += 1
	check(blocked == 0, "%d obstructed frames in a full orbit" % blocked)
	for x in [3.8, 4.17]:
		await place(Vector3(x, 0.1, 22.8), 0, 0)
		Input.action_press("f")
		for i in 140:
			await physics_frame
			if vessel.to_local(pl.global_position).z < 16.68: break
		Input.action_release("f")
		var top := vessel.to_local(pl.global_position)
		check(top.y > 3.9 and top.z < 16.8, "ascend at x=%.2f, reached " % x + str(top))
		Input.action_press("b")
		for i in 155:
			await physics_frame
			if vessel.to_local(pl.global_position).z > 22.75: break
		Input.action_release("b")
		var foot := vessel.to_local(pl.global_position)
		check(absf(foot.y) < 0.06 and foot.z > 22.7, "descend at x=%.2f, reached " % x + str(foot))
	for p in game.sfx.get_children():
		if p is AudioStreamPlayer:
			p.stop()
			p.stream = null
	game.queue_free()
	for i in 10: await process_frame
	quit(1 if failures else 0)
