extends "res://tests/brumere_volume.gd"
## --path game --resolution 1600x900 --fixed-fps 60 -s res://tests/brumere_motion.gd -- before|after|bench|preview
## Keep both shots, warm-up and the 60 Hz timeline identical to round 13.

func capture_archive() -> String:
	return "res://../qa/liquids14/brumere/"
