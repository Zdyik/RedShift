extends SceneTree
## The same places through the player's own camera, before and after a change. Puts the player on the deck, turns
## them towards something, lets the game's camera settle and saves the frame. No free camera and no staging:
##   godot --path . --resolution 1920x1080 --script res://tests/ch01_stills.gd -- test=flight ch=1 docked=1 q=2
## Set subject=0 for an unobstructed look at the trim from the same camera.
## Options after the double dash: out=<folder ending in />, tag=<name>, only=ramp,mess to pick some,
## frames=<rendered frames before the picture, 8>, walk=ramp to film that spot for two seconds instead.
## Places are in the station's frame or, with "ship", in the Kestrel's. Feet first, then what to look at.
const PLACES := {
	"ramp": [Vector3(88.0, -204.7, 450.4), Vector3(88.0, -202.6, 430.0)],
	"berth": [Vector3(90.6, -205.0, 452.4), Vector3(99.0, -204.2, 441.0)],
	"stacks": [Vector3(124.6, -205.0, 342.6), Vector3(132.0, -203.3, 351.0)],
	"wall": [Vector3(139.4, -205.0, 387.4), Vector3(149.4, -203.7, 398.6)],
	"crew": [Vector3(109.6, -205.0, 302.4), Vector3(118.0, -204.1, 293.6)],
	"hall": [Vector3(57.0, -205.0, 470.0), Vector3(36.0, -196.0, 300.0)],
	"hold": [Vector3(1.6, .02, 21.4), Vector3(-2.4, 1.5, 8.0), "ship"],
	"freight": [Vector3(1.9, .02, 21.0), Vector3(-3.9, .9, 27.4), "ship"],
	"engine": [Vector3(-2.5, .02, 12.3), Vector3(1.7, 1.4, 4.2), "ship"],
	"console": [Vector3(2.5, .02, 11.4), Vector3(4.4, 1.1, 8.3), "ship"],
	"corridor": [Vector3(0., 4.02, 14.6), Vector3(0., 5.3, -2.0), "ship"],
	"mess": [Vector3(-2.3, 4.02, -2.4), Vector3(-4.2, 5.0, -8.2), "ship"],
	"bunks": [Vector3(2.0, 4.02, .4), Vector3(4.5, 5.0, -4.0), "ship"],
	"captain": [Vector3(2.2, 4.02, -16.4), Vector3(4.6, 5.0, -22.0), "ship"],
	"medbay": [Vector3(-2.2, 4.02, 13.2), Vector3(-4.4, 5.0, 7.4), "ship"],
	"bridge": [Vector3(1.1, 4.02, -26.4), Vector3(-.2, 5.2, -34.0), "ship"],
	"trade": [Vector3(2.0, -49.6, 371.0), Vector3(-46.0, -33.0, 461.0)],
	"awning": [Vector3(-38.8, -49.6, 389.2), Vector3(-42., -47.3, 392.25)],
	"paving": [Vector3(-34.9, -49.6, 384.6), Vector3(-39.4, -49.6, 390.7)],
	"galley": [Vector3(-2.36, 4.02, -8.18), Vector3(-3.32, 5.52, -12.88), "ship"],
	"noodles": [Vector3(-36.0, -49.6, 385.0), Vector3(-43.0, -46.4, 394.0)],
	"line3": [Vector3(3.0, -49.6, 411.0), Vector3(38.0, -43.0, 445.0)],
	"platform": [Vector3(20.0, -36.9, 423.7), Vector3(52.0, -35.6, 424.6)],
	"row": [Vector3(4.0, -49.6, 364.0), Vector3(20.0, -44.0, 346.0)],
	"seeds": [Vector3(9.0, -49.6, 384.0), Vector3(45.0, -45.0, 394.0)]}
var game
var ch

func _initialize(): run.call_deferred()

func run():
	seed(77601)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch = game.chapter
	if not ch:
		printerr("Use -- test=flight ch=1 docked=1 q=2 to launch the stills route.")
		quit(1)
		return
	game.hud.visible = false
	Engine.time_scale = 6.
	RenderingServer.render_loop_enabled = false
	var guard := 0
	while not is_instance_valid(ch.pl) and guard < 1200: guard += 1; await process_frame
	Engine.time_scale = 1.
	if not is_instance_valid(ch.pl):
		printerr("No on-foot player available for the stills route.")
		quit(1)
		return
	var pl = ch.pl
	pl.control = false
	if ch.get("shore") and ch.shore and ch.shore.get("cargo") and ch.shore.cargo: ch.shore.cargo.hud.modulate.a = 0.
	var out := str(game.targs.get("out", "user://")); var tag := str(game.targs.get("tag", "still"))
	var walk := str(game.targs.get("walk", ""))
	var only := str(game.targs.get("only", walk)).split(",", false)
	var places := PLACES.duplicate()
	if not ch.station.tugs.is_empty():
		var tug: Node3D = ch.station.tugs[0]
		places["tug"] = [ch.station.to_local(tug.to_global(Vector3(3.7, 0, -5.4))), ch.station.to_local(tug.to_global(Vector3(0, 1.2, -.2)))]
	print("READY ", guard)
	for id in places:
		if not only.is_empty() and not id in only: continue
		var frame: Node3D = ch.vessel if places[id].size() > 2 else ch.station
		var feet: Vector3 = frame.to_global(places[id][0]); var at: Vector3 = frame.to_global(places[id][1])
		var way := at - (feet + Vector3.UP * 1.6)
		RenderingServer.render_loop_enabled = false
		pl.global_position = feet; pl.velocity = Vector3.ZERO
		pl.pitch = clampf(rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())), -55., 40.)
		pl.face(rad_to_deg(atan2(-way.x, -way.z)))
		pl._reset_after_warp()
		for i in 50: await process_frame
		if game.targs.get("subject", "1") == "0": pl.actor.hide()
		RenderingServer.render_loop_enabled = true
		var t := Time.get_ticks_msec()
		for i in int(game.targs.get("frames", "8")): await RenderingServer.frame_post_draw
		if walk == id:
			pl.control = true
			Input.action_press("f")
			for i in 60:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s%s_walk_%02d.jpg" % [out, tag, i], .9)
			Input.action_release("f")
		root.get_texture().get_image().save_png("%s%s_%s.png" % [out, tag, id])
		var vr := root.get_viewport_rid()
		print("STILL ", id, "  ms ", Time.get_ticks_msec() - t, "  drawn ", RenderingServer.viewport_get_render_info(vr, 0, 2), " / ", RenderingServer.viewport_get_render_info(vr, 0, 1), " tris   shadows ", RenderingServer.viewport_get_render_info(vr, 1, 2), " / ", RenderingServer.viewport_get_render_info(vr, 1, 1), " tris   video MB ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6), "   feet ", frame.to_local(pl.global_position).snapped(Vector3.ONE * .01))
	print("MEMORY  video memory %d MB, textures %d MB, buffers %d MB" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6])
	print("CAP DONE")
	OS.kill(OS.get_process_id())
