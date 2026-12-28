extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_hull_skin.gd -- test=districts ch=1 q=2 manual_dialog=1 tag=before
func _capture_dir() -> String:
	var tag := "before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	return "res://../qa/evidence/skins/hull_"+tag+"/"

func _angle(label: String,eye: Vector3,target: Vector3,fov: float):
	var camera: Camera3D = ch.ext_cam
	camera.attributes = null
	camera.fov = fov
	camera.global_position = ch.vessel.to_global(eye)
	camera.look_at(ch.vessel.to_global(target),ch.vessel.global_basis.y)
	await snap(label)

func run():
	seed(1721)
	root.content_scale_size = Vector2i(1600,960)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch = game.chapter
	ch.set_process(false)
	ch._outside()
	game.hud.hide()
	ch.vessel.set_mode("flight",true)
	ch.vessel.set_engines(true)
	ch.sun_light.directional_shadow_max_distance = 235.
	ch.throttle = .54
	ch._fx(.033)
	check(ch.vessel.engine_nodes.size()==6,"Main drive cluster")
	ch.shots.flyby(.28)
	await snap("opening")
	ch._chase(.016)
	await snap("chase")
	await _angle("bow",Vector3(16,13,-47),Vector3(0,5,-34),42.)
	await _angle("wing",Vector3(24,29,-4),Vector3(12,5,12),42.)
	await _angle("dorsal",Vector3(17,27,32),Vector3(1,7,20),46.)
	await _angle("exhaust",Vector3(24,17,67),Vector3(0,6.5,50),44.)
	ch.vessel.set_engines(false)
	await create_timer(1.6).timeout
	await _angle("nozzle",Vector3(14,12,58),Vector3(6.2,7.6,51),41.)
	print("HULL SKIN DONE ",errors)
	game.queue_free()
	for j in 20: await process_frame
	quit(1 if errors else 0)
