extends SceneTree
## Repeatable views in the live station coordinate system.
func _initialize():
	run.call_deferred()

func run():
	seed(77601)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var ch = game.chapter
	var folder := ProjectSettings.globalize_path("res://../qa/evidence/phase8/")
	DirAccess.make_dir_recursive_absolute(folder)
	var tag: String = game.targs.get("take","review")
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
		"control":[Vector3(44,-187,318),Vector3(0,-173,213),54],
		"customs":[Vector3(4,-203.25,187),Vector3(-2,-200,152),68],
		"bar":[Vector3(-31,-203.3,159),Vector3(-60,-202,162),73],
		"market":[Vector3(2,-48.1,371),Vector3(-46,-31,461),76],
		"garden":[Vector3(4,191.8,373),Vector3(52,202,444),75]}
	var moves := {
		"orbit":Vector3(2300,950,-850),"rim":Vector3(900,-450,-830),
		"gate":Vector3(4,-4,-134),"tunnel":Vector3(0,-4,-118),
		"hall":Vector3(63,-26,-64),"pad":Vector3(26,-12,-25),
		"deck":Vector3(-12,.65,-16),"control":Vector3(-32,-10,-32),
		"customs":Vector3(-7,1.4,-13),"bar":Vector3(-12,.4,5),
		"market":Vector3(17,3.4,25),"garden":Vector3(21,3.4,21)}
	var reel: FileAccess
	if game.targs.has("reel"):
		reel=FileAccess.open(folder+"relay.mjpg",FileAccess.WRITE)
		if not reel: quit(1); return
	for id in views:
		var a: Array = views[id]
		ch.shots.name = id
		camera.fov = a[2]
		camera.global_position = ch.station.to_global(a[0])
		camera.look_at(ch.station.to_global(a[1]),ch.station.global_basis.y)
		if reel:
			for i in range(-15,75):
				var u := clampf(i/74.0,0.,1.)
				camera.global_position = ch.station.to_global(a[0] + moves[id]*u)
				camera.look_at(ch.station.to_global(a[1]),ch.station.global_basis.y)
				await RenderingServer.frame_post_draw
				if i>=0: reel.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.95))
			print("MOVE ",id)
			continue
		for i in 30: await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img.save_jpg(folder+tag+"_"+id+".jpg",.96) != OK: quit(1); return
		print("RELAY ",id," ",img.get_size()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if reel: reel.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
