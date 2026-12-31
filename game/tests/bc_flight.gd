extends "res://tests/ch01_flight.gd"
## Keep the full interactive flight test, sampling additional frames at
## known points in the jump. No changes to the pilot camera or exposure.
var samples:=[.05,.36,.74,1.10,1.55,1.98,2.18,2.46]

func _initialize():
	capture_path="qa/evidence/bc/"+("before/" if "before" in OS.get_cmdline_user_args() else "")+"flight/"
	RenderingServer.frame_post_draw.connect(_progress)
	super()

func _progress():
	if samples.is_empty() or not is_instance_valid(ch) or not ch.jumping:return
	if ch.jump_t>=samples[0]:
		var ms:=roundi(1000.*float(samples.pop_front()))
		save_image("pulse_%04d"%ms)
