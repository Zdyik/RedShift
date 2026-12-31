extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_skyline.gd -- review tag=after
const Audit=preload("res://tests/skyline_audit.gd")

func _run() -> void:
	var audit_map:="facades" if "facades" in OS.get_cmdline_user_args() else "vesper"
	seed(83041)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=1 if "q=1" in OS.get_cmdline_user_args() else 2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	# Use the independent overlook camera so the city updates its normal
	# visibility profile and haze, without raindrops moving across the samples.
	city._aerial(true)
	var lens:Camera3D=city.overlook
	lens.fov=63.
	lens.look_at_from_position(Vector3(4.,1.76,43.),Vector3(16.,70.,-36.))
	await Audit.take(root,lens,audit_map,"street",false)
	lens.look_at_from_position(Vector3(0.,218.,0.),Vector3(224.,35.,-319.))
	await Audit.take(root,lens,audit_map,"district",true)
	lens.fov=44.
	lens.look_at_from_position(Vector3(0.,162.,0.),Vector3(86.,83.,-647.))
	await Audit.take(root,lens,audit_map,"avenue",true)
	if "horizon" in OS.get_cmdline_user_args():
		lens.fov=12.
		await Audit.take(root,lens,audit_map,"optic",true)
	city.arrive(Plan.STOPS[2])
	await _settle()
	city._aerial(true)
	lens.fov=49.
	lens.look_at_from_position(Vector3(0.,244.,0.),Vector3(308.,101.,-714.))
	await Audit.take(root,lens,audit_map,"zenith",true)
	lens.fov=59.
	lens.look_at_from_position(Vector3(0.,108.,0.),Vector3(-455.,109.,-134.))
	await Audit.take(root,lens,audit_map,"glazing",false)
	# The stills path ends inside frame_post_draw. Defer teardown to
	# the next main-loop iteration, outside the renderer callback.
	await process_frame
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),false)
	city.queue_free()
	p=null
	city=null
	for i in 12:await process_frame
	print("VESPER SKYLINE OK")
	quit()
