extends "res://tests/brumere_views.gd"
## Examine the other four sets of local buildings using real street addresses.
const Audit = preload("res://tests/skyline_audit.gd")

func run() -> void:
	seed(80641)
	root.add_child(lens)
	lens.far = 4500.
	lens.near = .12
	for city in range(1,5):
		await start_fixture(city)
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.walker.visible = false
		world.overlay.visible = false
		var centre: Vector2 = Atlas.CITIES[city]-world.offset
		var pin := Vector3(centre.x,world.atlas.grade(Atlas.CITIES[city].y),centre.y)
		for shot in [
			["bay",Vector3(31,9,93),Vector3(54,11,81),44.],
			["high",Vector3(37,23,103),Vector3(67,14,54),34.],
			["row",Vector3(-38,4,117),Vector3(-57,11,81),55.]
		]:
			lens.position = pin+shot[1]
			lens.look_at(pin+shot[2])
			lens.fov = shot[3]
			lens.current = true
			await Audit.take(root,lens,"town_brumere","%s_%d"%[shot[0],city],false)
	world.queue_free()
	lens.queue_free()
	for i in 10: await process_frame
	quit()
