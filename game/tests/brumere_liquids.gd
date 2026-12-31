extends "res://tests/brumere_views.gd"
## --resolution 1600x900 --fixed-fps 60 -s res://tests/brumere_liquids.gd -- [before] [movie]

func grab(label: String, target_m := 0.) -> void:
	await super.grab(label,target_m)
	var samples := PackedFloat32Array()
	for i in 20:
		await RenderingServer.frame_post_draw
		samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	samples.sort()
	print(label," viewport GPU median ",snappedf(samples[10],.01)," ms  p90 ",snappedf(samples[17],.01)," ms")

func run() -> void:
	var preset := "before" if "before" in OS.get_cmdline_user_args() else "after"
	if "quality=low" in OS.get_cmdline_user_args(): preset = "low"
	output_dir = "res://../qa/liquids2/brumere/"+preset+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .045
	root.add_child(lens)
	await start_fixture(8)
	if not world or not world.get("walker") or world.arriving:
		quit(1)
		return
	# Compare the uploaded bottom to the survey, using a point shared
	# by the four closest collision cells at the edge of the bay.
	var point := Atlas.PIER+Vector2(12.,20.)
	var tile := Vector2i(point/4.)
	var image:Image = world.ground._depth
	var level := image.get_pixel(posmod(tile.x,image.get_width()),posmod(tile.y,image.get_height())).r
	if absf(level-world.atlas.sample(point).x)>.001:
		printerr("Soundings do not match the beach ",level)
		quit(1)
		return
	print("PASS surveyed water depth ",-level)
	var ground = world.ground
	var gorge: Vector2 = ground.current_at(Vector2(Atlas.VIADUCT,0.))
	var bay: Vector2 = ground.current_at(Atlas.PIER)
	if gorge.y<=1. or absf(gorge.x/gorge.y-.8067)>.001 or bay.x>=0. or bay.y>=0. or ground.waves.flow!=Vector2.ZERO:
		printerr("Wrong current at river, bay or dry pier ",gorge," ",bay," ",ground.waves.flow)
		quit(1)
		return
	print("PASS downstream current in gorge ",gorge,", rising tide ",bay,", dry pier at rest")
	var start: Vector2 = ground.origin
	var old_centre: Vector3 = ground.lake.position
	for i in 160:
		var eye := point + Vector2(.43,-.16)*i
		ground.centre_water(eye)
		if i==80: ground.rebase(start+Vector2(96.,-96.))
		var mesh_pos: Vector3 = ground.lake.position
		var centre: Vector2 = Vector2(mesh_pos.x,mesh_pos.z)+ground.origin
		var spacing := .25 if ground.high_detail else .5
		if not centre.is_equal_approx(eye.snapped(Vector2.ONE*spacing)):
			printerr("Grid lost world alignment ",centre," ",eye)
			quit(1)
			return
	ground.rebase(start)
	ground.lake.position = old_centre
	print("PASS water grid across page shift and rebase")
	await photo("inlet",Vector3(4.5,1.7,32.),Vector3(5.5,-3.9,39.),58.)
	await photo("tideline",Vector3(8.2,-2.53,32.2),Vector3(4.61,-3.76,36.),54.)
	await photo("swell",Vector3(13.,-2.82,83.),Vector3(5.,-2.89,127.),54.)
	await photo("beacon",Vector3(48.,26.,151.),Vector3(0.,1.,97.),58.)
	await photo("shore",Vector3(13.,-2.99,25.3),Vector3(12.,-4.12,21.5),56.)
	await photo("offshore",Vector3(19.,-3.4,54.),Vector3(42.,-4.83,72.),64.)
	await photo("breakers",Vector3(7.45,-3.26,30.9),Vector3(4.57,-4.03,35.9),55.)
	if "movie" in OS.get_cmdline_user_args():
		var film := ProjectSettings.globalize_path(output_dir+"motion/")
		DirAccess.make_dir_recursive_absolute(film)
		for i in 90:
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(film+str(i)+".jpg",.93)!=OK:
				quit(1)
				return
	world.queue_free()
	for i in 12: await process_frame
	quit()
