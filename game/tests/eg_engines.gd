extends "res://tests/ch01_flight.gd"
## Full chapter run by default. Append nozzles=1 for the static thrust rig.
func _initialize():
	capture_path="qa/evidence/eg/"+("before/" if "before=1" in OS.get_cmdline_user_args() else "")+"flight/"
	super()

func run():
	if not "nozzles=1" in OS.get_cmdline_user_args():
		await super.run()
		return
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	await create_timer(.5).timeout
	# Freeze only the scripted flyby, never the vessel or plume simulation.
	ch.set_process(false)
	ch.set_physics_process(false)
	game.set_physics_process(false)
	game.set_process(false)
	game.hud.hide()
	var ship:Vessel=ch.vessel
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.far=200000.
	cam.fov=47.
	cam.global_position=ship.to_global(Vector3(5.88,8.93,69.4))
	cam.look_at(ship.to_global(Vector3(.14,7.28,54.1)),ship.global_basis.y)
	cam.make_current()
	ship.base_throttle=0.
	ship.set_engines(false)
	ship.set_mode("flight",true)
	for i in 14:await RenderingServer.frame_post_draw
	save_image("thrust_cold")
	ship.set_engines(true)
	var deadline:=Time.get_ticks_msec()+30000
	while ship.engine_k<.67:
		await RenderingServer.frame_post_draw
		if Time.get_ticks_msec()>deadline:return fail("ignition timed out")
	save_image("thrust_start")
	for row in [["idle",0.,54],["cruise",.47,23],["full",1.,23],["coast",.025,19]]:
		ship.base_throttle=row[1]
		for i in row[2]:await RenderingServer.frame_post_draw
		if not cam.current or absf(ship.drive_power-row[1])>.08:return fail("throttle "+row[0])
		print("DRIVE ",row[0]," ",ship.drive_power)
		save_image("thrust_"+row[0])
		if row[0]=="cruise":
			var glow:bool=ch.env.glow_enabled
			ch.env.glow_enabled=false
			for i in 6:await RenderingServer.frame_post_draw
			save_image("thrust_bare")
			ch.env.glow_enabled=glow
	ship.set_engines(false)
	for i in 42:await RenderingServer.frame_post_draw
	save_image("thrust_stop")
	print("EG NOZZLES OK")
	game.queue_free()
	cam.queue_free()
	await process_frame
	await process_frame
	quit()
