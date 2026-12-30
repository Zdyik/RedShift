extends SceneTree
## --windowed --resolution 1600x900 --fixed-fps 30 --script res://tests/ch01_atlas.gd -- test=atlas ch=0 q=2
var game
var folder := ProjectSettings.globalize_path("res://../qa/evidence/atlas/")

var movie:FileAccess
var frames := 0

func record_frame():
	movie.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.95))
	frames+=1

func click(pos:Vector2):
	var e := InputEventMouseButton.new()
	e.position=game.chart.origin+game.chart.k*pos
	e.button_index=MOUSE_BUTTON_LEFT
	for down in [true,false]:
		e.pressed=down
		root.push_input(e,true)
		await process_frame

func key(code:Key):
	var e := InputEventKey.new()
	e.keycode=code
	for down in [true,false]:
		e.pressed=down
		root.push_input(e,true)
		await process_frame

func _initialize():
	DirAccess.make_dir_recursive_absolute(folder)
	run.call_deferred()

func capture(id:String):
	await create_timer(.12).timeout
	print("CAPTURE ",id)
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var name := str(game.targs.get("prefix",""))+id
	root.get_texture().get_image().save_jpg(folder+name+".jpg",.96)

func drag(button,from,to):
	var e := InputEventMouseButton.new()
	e.button_index=button
	e.pressed=true
	e.position=game.chart.origin+from*game.chart.k
	root.push_input(e,true)
	var motion := InputEventMouseMotion.new()
	motion.position=game.chart.origin+to*game.chart.k
	motion.relative=motion.position-e.position
	root.push_input(motion,true)
	e.pressed=false
	e.position=motion.position
	root.push_input(e,true)
	await create_timer(.5).timeout

func run():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await create_timer(.5).timeout
	if not game.targs.has("jets"):
		game.open_chart()
		var chart=game.chart
		await create_timer(.25).timeout
		if game.targs.has("reel"):
			movie=FileAccess.open(game.targs.reel,FileAccess.WRITE)
			if not movie: return fail("record")
			RenderingServer.frame_post_draw.connect(record_frame)
		await create_timer(1.).timeout
		await capture("system")
		if chart.selected!=3 or chart.space.zoom!=1.: return fail("initial view")
		await key(KEY_F)
		await create_timer(1.35).timeout
		if game.chart_pin!=3: return fail("waypoint")
		await capture("pin")
		await click(chart.INSPECT.get_center())
		await create_timer(1.4).timeout
		if chart.space.zoom<=1. or chart._pos(3).distance_to(Vector2(570,447))>16.: return fail("inspect")
		await capture("body3")
		await key(KEY_ESCAPE)
		await create_timer(.85).timeout
		if not game.chart or chart.space.zoom!=1.: return fail("overview")
		await click(chart.PIN.get_center())
		if game.chart_pin!=-1: return fail("unpin")
		await click(chart._pos(1))
		await create_timer(.68).timeout
		if chart.selected!=1 or chart.space.zoom!=1.: return fail("mouse select")
		await click(chart.INSPECT.get_center())
		for i in [1,2,3,0]:
			if i!=1: await click(chart.INSPECT.get_center())
			await create_timer(1.2).timeout
			if chart.selected!=i or chart._pos(i).distance_to(Vector2(570,447))>16.: return fail("focus")
			if i!=3: await capture("body%d"%i)
		await click(chart.EXIT.get_center())
		await create_timer(.8).timeout
		await key(KEY_LEFT)
		await create_timer(.56).timeout
		if chart.selected!=3 or chart.space.zoom!=1.: return fail("keyboard select")
		if movie:
			RenderingServer.frame_post_draw.disconnect(record_frame)
			movie.close()
			print("MOVIE frames ",frames)
		var here:Vector2=chart._pos(1)
		await drag(MOUSE_BUTTON_LEFT,Vector2(515,374),Vector2(650,399))
		if here.distance_to(chart._pos(1))<25. or chart.selected!=3: return fail("orbit")
		await capture("orbit")
		await drag(MOUSE_BUTTON_RIGHT,Vector2(505,415),Vector2(409,431))
		if chart.space.offset.x>=-90.: return fail("pan")
		chart.space.reset()
		await create_timer(.65).timeout
		await key(KEY_M)
		if game.chart or paused: return fail("modal")
	if not game.targs.has("map"):
		await game.start_chapter(0)
		var ch=game.chapter
		ch.set_process(false)
		ch._outside()
		ch.ext_cam.attributes=null
		ch.ship.global_transform=Transform3D.IDENTITY
		ch.vessel.set_mode("flight",true)
		ch.vessel.set_engines(true)
		ch.ext_cam.fov=44.
		ch.sun_light.directional_shadow_max_distance=235.
		game.hud.visible=false
		ch.ext_cam.global_position=ch.vessel.to_global(Vector3(53,19,95))
		ch.ext_cam.look_at(ch.vessel.to_global(Vector3(0,5,56)))
		for th in [.0,.52,1.]:
			ch.throttle=th
			ch._fx(.033)
			await create_timer(.9).timeout
			for e in ch.vessel.engine_nodes:
				var wake:GPUParticles3D=e.get_meta("wake")
				if not wake.emitting or not wake.visible: return fail("missing particle wake")
				var value:float=wake.process_material.get_shader_parameter("throttle")
				if absf(value-(.22+.86*th))>.01: return fail("throttle")
			for e in ch.vessel.lift_nodes:
				if e.get_meta("wake").emitting: return fail("lift jet stuck on in space")
			await capture("drive%d"%int(round(th*100.)))
		ch.ext_cam.global_position=ch.vessel.to_global(Vector3(-78,17,82))
		ch.ext_cam.look_at(ch.vessel.to_global(Vector3(0,5,46)))
		await capture("side")
		ch.ext_cam.global_position=ch.vessel.to_global(Vector3(10,12,115))
		ch.ext_cam.look_at(ch.vessel.to_global(Vector3(0,5,55)))
		await capture("aft")
		ch.vessel.set_engines(false)
		await create_timer(1.6).timeout
		await capture("off")
		if ch.vessel.engine_k>.001: return fail("shutdown")
		for e in ch.vessel.engine_nodes:
			if e.get_meta("wake").emitting or e.get_meta("light").visible: return fail("residual exhaust")
	await create_timer(.7).timeout
	game.queue_free()
	var until := Time.get_ticks_msec()+180
	while Time.get_ticks_msec()<until: await process_frame
	print("ATLAS OK")
	quit()

func fail(msg):
	printerr("ATLAS FAILED ",msg)
	quit(1)
