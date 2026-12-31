extends "res://tests/vesper_trim.gd"
## Matched architectural and skyline review. Use -- review edges tag=before or tag=after.
func _settle() -> void:
	output=ProjectSettings.globalize_path("res://../qa/evidence/sweep/neon_"+slot+"/")
	DirAccess.make_dir_recursive_absolute(output)
	await super._settle()

func _frame_views() -> void:
	await super._frame_views()
	for zone in 6:
		await _district(zone)
		await _view("rise"+str(zone),Vector3(0.,69.,0.),Vector3(72.,119.,-98.),67.)
		await _view("vista"+str(zone),Vector3(0.,186.,0.),Vector3(272.,62.,-381.),59.)
		if zone==3:
			for i in 206:await RenderingServer.frame_post_draw
			await _view("later",Vector3(0.,186.,0.),Vector3(272.,62.,-381.),59.)
		await _view("walk"+str(zone),Vector3(4.,1.76,43.),Vector3(16.,51.,-36.),66.)
