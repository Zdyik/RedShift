extends "res://tests/vesper_volume.gd"
## --resolution 1600x900 --fixed-fps 60 --disable-vsync -s res://tests/vesper_breaker_motion.gd -- review after|probe|cost
## Inherit both shot cues, camera setup and timing checks from the volume pass.

func _record(id:String, shot:Array) -> void:
	if slot not in ["after","probe","cost"]:
		failed = true
		return
	output = ProjectSettings.globalize_path("res://../qa/liquids14/vesper/"+slot+"/")
	await super._record(id,shot)
