extends "res://tests/vesper_blocks.gd"
## --resolution 1280x720 --fixed-fps 24 --disable-vsync --script res://tests/vesper_neon_cycle.gd -- review
## Capture a complete Afterglow colour cycle at a fixed focal length.
func _run() -> void:
	seed(83041)
	Engine.max_fps=0
	var folder:=ProjectSettings.globalize_path("res://../qa/evidence/sweep/cycle/")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		quit(1)
		return
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	await _district(3)
	lens_block.fov=35.
	lens_block.look_at_from_position(Vector3(0.,186.,0.),Vector3(250.,55.,-381.))
	lens_block.reset_physics_interpolation()
	for i in 48:await RenderingServer.frame_post_draw
	for i in 432:
		await RenderingServer.frame_post_draw
		if root.get_camera_3d()!=lens_block or root.get_texture().get_image().save_jpg(folder+"%04d.jpg"%i,.95)!=OK:
			push_error("Neon frame %d failed"%i)
			quit(1)
			return
	city.queue_free()
	for i in 8:await process_frame
	print("AFTERGLOW CYCLE 432 OK")
	quit()
