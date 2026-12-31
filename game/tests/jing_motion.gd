extends "res://tests/jing_volume.gd"
## --resolution 1600x900 --disable-vsync --fixed-fps 60 -s res://tests/jing_motion.gd
## -- before | after  rock wake  [bench | scout]

func _shoot(row: Array, folder: String, args: PackedStringArray) -> void:
	# Keep both the camera path and the warm-up/timing of the volume pass.
	var path := folder.replace("/liquids13/jing/", "/liquids14/jing/")
	if path == folder:
		printerr("FAIL unexpected volume test output directory")
		faults += 1
		return
	await super._shoot(row, path, args)
