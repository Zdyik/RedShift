extends "res://tests/brumere_forest_review.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/brumere_joints.gd -- tag=before
## Fixed XZ coordinates in the flat railway clearing. Never select a new
## subject if streaming order, contact height or asset variants change.

func run() -> void:
	if not RenderingServer.get_rendering_device():
		lens.free()
		quit(1)
		return
	var tag := "before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	output_dir = "res://../qa/evidence/joints/brumere_"+tag+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.content_scale_size = Vector2i(1600,960)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	lens.far = 4500.
	lens.near = .04
	root.add_child(lens)
	await start_fixture(6)
	if not valid_site(): return
	var pine := Vector2(2207.117,9.375337)
	var rootstock := Vector2(2222.519,18.58291)
	var shale := Vector2(2215.027,-11.59613)
	var boulder := Vector2(2238.786,-29.51014)
	var log_end := Vector2(2234.823,29.60567)
	var scree := Vector2(2241.325,16.76191)
	await survey("pine",pine+Vector2(-1.36,-.89),1.11,pine,.21,54.)
	await survey("roots",rootstock+Vector2(1.16,1.67),1.14,rootstock,.21,55.)
	await survey("shale",shale+Vector2(1.9,1.33),1.03,shale,.23,53.)
	await survey("boulder",boulder+Vector2(-2.11,-1.24),1.45,boulder,.36,58.)
	await survey("log",log_end+Vector2(1.3,1.82),1.22,log_end,.14,53.)
	await survey("chips",scree+Vector2(.46,.44),1.2,scree,.07,48.)
	world.free()
	lens.free()
	for frame in 3: await process_frame
	print("BRUMERE JOINTS OK")
	quit()
