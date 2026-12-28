extends SceneTree
## A silent, fixed-step series of moving camera checks using production geometry.
## --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_orbital_flypast.gd -- test=districts ch=1 q=2 manual_dialog=1
func _initialize():
	run.call_deferred()

func run():
	seed(77601)
	var folder:=ProjectSettings.globalize_path("res://../qa/evidence/skins/")
	DirAccess.make_dir_recursive_absolute(folder)
	var footage:=FileAccess.open(folder+"flypast.mjpg",FileAccess.WRITE)
	if not footage:
		quit(1)
		return
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	var ch=game.chapter
	ch.set_process(false)
	ch._outside()
	game.hud.hide()
	ch.vessel.set_mode("flight",true)
	ch.vessel.set_engines(false)
	ch.sun_light.directional_shadow_max_distance=235.
	ch.throttle=.62
	ch._fx(.033)
	var camera:Camera3D=ch.ext_cam
	camera.attributes=null
	camera.near=.25
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var views:=[
		["rim",ch.station,Vector3(-1680,405,3080),Vector3(-830,298,2710),Vector3(60,110,810),Vector3(142,160,810),44.],
		["approach",ch.station,Vector3(-205,-77,1490),Vector3(-55,-125,1220),Vector3(5,-55,865),Vector3(0,-134,867),45.],
		["collar",ch.station,Vector3(45,-92,1005),Vector3(80,-135,976),Vector3(101,-80,890),Vector3(115,-113,893),49.],
		["gate",ch.station,Vector3(12,-136,1208),Vector3(12,-137,1034),Vector3(1,-128,860),Vector3(4,-140,860),46.],
		["dorsal",ch.vessel,Vector3(24,27,23),Vector3(13,23,34),Vector3(4,7,11),Vector3(1,7,21),46.],
		["nozzle",ch.vessel,Vector3(14,12,57),Vector3(11,10,62),Vector3(6.2,7.6,51),Vector3(6.2,7.6,51),41.],
		["exhaust",ch.vessel,Vector3(21,15,65),Vector3(31,20,86),Vector3(0,6.5,50),Vector3(0,6.5,45),44.]]
	for shot in views:
		ch.shots.name=shot[0]
		if shot[0]=="exhaust":ch.vessel.set_engines(true)
		var body:Node3D=shot[1]
		camera.fov=shot[6]
		for i in range(-18,90):
			var t:=maxf(0.,i/89.)
			var u:=lerpf(t,smoothstep(0.,1.,t),.42)
			camera.global_position=body.to_global(shot[2].lerp(shot[3],u))
			camera.look_at(body.to_global(shot[4].lerp(shot[5],u)),body.global_basis.y)
			# The fixed camera bypasses chapter input. Keep visibility zones,
			# solar exposure and spinning components live during the move.
			ch.station.tick(1./30.)
			ch._adapt(1./30.)
			await RenderingServer.frame_post_draw
			if i>=0:footage.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.96))
		print("FLYPAST ",shot[0])
	footage.close()
	game.queue_free()
	for i in 12:await process_frame
	quit()
