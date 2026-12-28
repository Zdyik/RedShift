extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_weathering.gd -- review tag=before

func _run() -> void:
	slot = "before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	output = ProjectSettings.globalize_path("res://../qa/evidence/response/vesper_"+slot+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city = load("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	p = city.player
	await _settle()
	_key(KEY_H)
	_look(Vector3(10.48,.14,21.25),53.,-40.)
	await _settle()
	await _snap("standard")
	_look(Vector3(7.38,.02,21.9),-31.,-37.)
	await _snap("drain")
	_look(Vector3(11.47,.14,139.38),-107.,-37.)
	await _settle()
	await _snap("worktop")
	_look(Vector3(97.92,.14,66.62),-73.,-22.)
	await _settle()
	await _snap("substation")
	_look(Vector3(98.52,.14,65.32),-104.,-46.)
	await _snap("anchors")
	_look(Vector3(54.99,.15,-33.45),-144.,-34.)
	await _settle()
	await _snap("bench")
	_look(Vector3(89.44,.15,-61.17),41.,-32.)
	await _settle()
	await _snap("vendor")
	city.queue_free()
	for i in 12: await process_frame
	quit()
