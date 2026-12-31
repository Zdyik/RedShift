extends "res://tests/audit_vesper.gd"
## Capture a real rooftop bed and vented enclosure without changing the clock.
func _run() -> void:
	seed(83041)
	output=ProjectSettings.globalize_path("res://../qa/evidence/micro/after/")
	DirAccess.make_dir_recursive_absolute(output)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	city.hud.hide_hud=true
	city.hud.queue_redraw()
	await _walk_view("market_substation",Vector3(97.92,.14,66.62),-73.,-22.)
	city.arrive(Plan.STOPS[4])
	await _settle()
	await _walk_view("gardens_understory",Vector3(55.08,.15,-26.05),-28.,-22.)
	city.queue_free()
	for i in 12: await process_frame
	quit(1 if missed or captured.size()!=2 else 0)
