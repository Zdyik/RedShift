extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_nature.gd -- tag=after
## -- review rooftops captures only the two raised Rain Gardens planters.

func _run() -> void:
	slot = "before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	output = ProjectSettings.globalize_path("res://../qa/evidence/nature/vesper_"+slot+"/")
	if "allworlds" in OS.get_cmdline_user_args(): output=ProjectSettings.globalize_path("res://../qa/evidence/maps/vesper_"+slot+"/")
	if "rooftops" in OS.get_cmdline_user_args():
		output = ProjectSettings.globalize_path("res://../qa/evidence/maps/roof/")
	DirAccess.make_dir_recursive_absolute(output)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city = load("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	p = city.player
	await _settle()
	_key(KEY_H)
	if "rooftops" in OS.get_cmdline_user_args():
		city.arrive(Plan.STOPS[4])
		await _settle()
		# Use the city's free camera. Walking physics would drop the player
		# from these heights, and the ordinary aerial near plane clips leaves.
		city._aerial(true)
		var cam: Camera3D = city.overlook
		cam.near = .05
		cam.fov = 49.
		# The west catwalk runs along X=17.42, centred at Y=82.93.
		cam.look_at_from_position(Vector3(15.59,83.52,49.11),Vector3(17.03,82.98,46.67))
		await _snap("catwalk")
		# North-facing planter at the exposed end of the stepped roof.
		cam.look_at_from_position(Vector3(24.96,95.2,22.27),Vector3(23.39,94.5,24.75))
		await _snap("terrace")
		city.queue_free()
		for i in 12: await process_frame
		quit()
		return
	# The southern terrace is 68 m from the plaza centre (96, -96).
	_look(Vector3(59.,.15,-25.77),0.,-16.)
	await _settle()
	await _snap("market_bed")
	city.arrive(Plan.STOPS[4])
	await _settle()
	_look(Vector3(55.08,.15,-26.05),-28.,-22.)
	await _settle()
	await _snap("understory")
	_look(Vector3(101.6,.15,-54.75),-32.,24.)
	await _snap("canopy")
	_look(Vector3(51.3,.15,-25.6),-67.,-2.)
	await _snap("rain_walk")
	var sign_x := -1. if hash(Plan.STOPS[4]+Vector2i.UP)&1 else 1.
	_look(Vector3(96.-sign_x*14.,.15,-51.2),sign_x*17.,8.)
	await _snap("terrace")
	city.queue_free()
	for i in 12: await process_frame
	quit()
