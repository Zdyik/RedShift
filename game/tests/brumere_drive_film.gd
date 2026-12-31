extends "res://tests/brumere_views.gd"
## Capture at 30 fixed ticks/s with a rendering device. Camera travel only;
## all movement including the crosshead and smoke comes from the active map.
var stream: FileAccess
var frames := 0

func run() -> void:
	var archive := ProjectSettings.globalize_path(ARCHIVE+"machinery/")
	DirAccess.make_dir_recursive_absolute(archive)
	output_dir = ARCHIVE+"machinery/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream = FileAccess.open(archive+"profile/rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near = .055
	lens.far = 4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(5,Vector3(-4,9,36),Vector3(1,11.4,32),Vector3(0,11.6,24),Vector3(0,12,24),44.)
	await shot(4,Vector3(4.8,13.65,28.3),Vector3(3.4,12.6,27),Vector3(1.21,12,24),Vector3(2,12.14,24),40.)
	await shot(7,Vector3(20,27,-3),Vector3(16.52,24.1,-6.74),Vector3(16,25,-16.77),Vector3(16,24.63,-16.77),43.)
	await start_fixture(1)
	await shot(4,Vector3(17,36,-1),Vector3(11,35,2),Vector3(7,33,-12),Vector3(5,34,-12),41.)
	await shot(6,Vector3(10,34,15),Vector3(17,43,28),Vector3(0,35,-12),Vector3(0,37,-12),53.)
	stream.close()
	print("Recorded ",frames," frames")
	quit()

func shot(seconds: int, from: Vector3, to: Vector3, first: Vector3, last: Vector3, angle: float) -> void:
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	var site: Vector2 = Atlas.CITIES[world.stop] if world.stop<5 else world.atlas.stops[world.stop]
	var pos: Vector2 = site-world.offset
	var anchor := Vector3(pos.x,world.atlas.grade(site.y),pos.y)
	lens.current = true
	lens.fov = angle
	for i in range(-14,seconds*30):
		var f := maxf(0.,float(i)/(seconds*30.-1.))
		lens.position = anchor+from.lerp(to,f)
		lens.look_at(anchor+first.lerp(last,f))
		await RenderingServer.frame_post_draw
		if i<0: continue
		stream.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.967))
		frames += 1
	print("Film at frame ",frames)
