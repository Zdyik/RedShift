extends "res://tests/vesper_runoff.gd"
## Reproduce the same wet street and walk at 30 Hz on both revisions.
## Add -- review movie with --fixed-fps 30 to record a three-second walk.
## Add "interference" to keep the second study in qa/liquids2/vesper.
var study := "interference" in OS.get_cmdline_user_args()

func _run() -> void:
	slot = "before" if "before" in OS.get_cmdline_user_args() else "after"
	var folder := "liquids2/vesper" if study else "liquids"
	output = ProjectSettings.globalize_path("res://../qa/"+folder+"/"+slot+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city = load("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	p = city.player
	await _settle()
	_key(KEY_H)
	_look(Vector3(-4.6,.01,30.),-6.,-13.)
	await _snap("rain")
	_look(Vector3(7.3,.01,24.),-28.,-44.)
	await _snap("curb")
	_look(Vector3(1.2,.01,17.),-112.,-4.)
	await _snap("crossing")
	city.add_child(lens)
	lens.fov = 58.
	lens.far = 1500.
	lens.current = true
	await _route("gutter",Vector3(7.44,.01,16.92),Vector3(6.67,1.59,21.88),Vector3(7.62,.0,20.31))
	if study:
		lens.look_at_from_position(Vector3(6.98,.55,21.77),Vector3(7.48,.0,21.05))
		await _snap("reflections")
		await _snap("rings")
	if "movie" in OS.get_cmdline_user_args(): await _record_rain()
	if study and "drain" in OS.get_cmdline_user_args():
		var folder_path := output+"drain/"
		if DirAccess.make_dir_recursive_absolute(folder_path)!=OK:
			failed=true
		else:
			lens.look_at_from_position(Vector3(6.98,.55,21.77),Vector3(7.48,.0,21.05))
			await _settle()
			for i in 90:
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_jpg(folder_path+str(i)+".jpg",.95)!=OK: failed=true
	city.queue_free()
	for i in 12: await process_frame
	quit(int(failed))

func _record_rain() -> void:
	var folder := output+"motion/" if study else ProjectSettings.globalize_path("res://../qa/liquids/motion/rain/")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		printerr("Cannot create ",folder)
		failed=true
		return
	# Keep the actual actor in frame and the camera stationary so a trail
	# can still be followed after the shoe has lifted off the wet lane.
	_look(Vector3(7.44,.01,17.1),180.,-8.,0.)
	lens.look_at_from_position(Vector3(5.38,1.19,20.88),Vector3(7.45,.18,20.13))
	await _settle()
	var hits := 0
	var phase := p.step_t
	Input.action_press("down")
	Input.action_press("f")
	for i in 90:
		if i==80:
			Input.action_release("f")
			Input.action_release("down")
		await RenderingServer.frame_post_draw
		if p.step_t<phase and p.is_on_floor(): hits+=1
		phase=p.step_t
		if root.get_texture().get_image().save_jpg(folder+str(i)+".jpg",.93)!=OK:
			printerr("Failed to save rain frame ",i)
			failed=true
	print("MOVIE rain 90 frames, contacts=",hits," actor=",p.actor.visible," end=",p.position)
	if hits<2 or not p.actor.visible or not city.street.deck.get_shader_parameter("has_steps"):
		printerr("Walk did not produce visible foot contacts")
		failed=true
