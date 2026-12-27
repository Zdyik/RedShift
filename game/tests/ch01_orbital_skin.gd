extends SceneTree
## --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_orbital_skin.gd -- test=relay ch=1 q=2 launch=99 tag=before
func _initialize():
	run.call_deferred()

func run():
	seed(77601)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var ch = game.chapter
	var folder := ProjectSettings.globalize_path("res://../qa/evidence/skins/station_"+("before/" if "tag=before" in OS.get_cmdline_user_args() else "after/"))
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	game.hud.visible = false
	for i in 24: await RenderingServer.frame_post_draw
	var camera: Camera3D = ch.ext_cam
	camera.attributes = null
	camera.near = .25
	var views := {
		"orbit":[Vector3(-4800,1380,10300),Vector3(0,3760,430),51],
		"rim":[Vector3(-1480,390,3030),Vector3(135,140,810),44],
		"gate":[Vector3(13,-136,1210),Vector3(0,-125,860),47],
		"tunnel":[Vector3(12,-136,796),Vector3(0,-141,630),66],
		"hall":[Vector3(-40,-120,609),Vector3(36,-175,355),58],
		"pad":[Vector3(6,-180,353),Vector3(88,-193,406),48],
		"deck":[Vector3(60,-203.2,466),Vector3(55,-190,319),64],
		"approach":[Vector3(-195,-77,1429),Vector3(16,-54,865),44.],
		"collar":[Vector3(72,-110,974),Vector3(110,-90,890),49.],
		"jaw":[Vector3(-127,-186,958),Vector3(-115,-207,921),47.],
		"envelope":[Vector3(-524,218,1131),Vector3(-532,181,835),49.],
		"crown":[Vector3(302,313,1384),Vector3(-40,156,830),51.],
		"gantry":[Vector3(19,-154,777),Vector3(61,-165,692),53.],
		"loading":[Vector3(7,-201,280),Vector3(-88,-176,349),60.]}
	var vp:=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	for id in views:
		var a:Array=views[id]
		ch.shots.name=id
		camera.fov=a[2]
		camera.global_position=ch.station.to_global(a[0])
		camera.look_at(ch.station.to_global(a[1]),ch.station.global_basis.y)
		var times:=[]
		for i in 42:
			await RenderingServer.frame_post_draw
			if i>=18:times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		times.sort()
		var img:=root.get_texture().get_image()
		if img.save_jpg(folder+id+".jpg",.98)!=OK:quit(1);return
		print("SKIN ",id," ",snappedf(times[12],.01)," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	game.queue_free()
	for i in 6:await process_frame
	quit()
