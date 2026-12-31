extends "res://tests/liquid_response.gd"
## 240 Hz. One reproducible wading impulse in the real lake. Aim at
## the middle heavy clump where the shared wave solver expects its return.
func run() -> void:
	tag=args[0] if not args.is_empty() else "preview"
	assert(tag in ["before","after","bench","preview"])
	var folder:="liquids12" if "material" in args else "liquids11"
	output="res://../qa/"+folder+"/brumere/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	lens.far=4500.
	lens.near=.02
	root.add_child(lens)
	spawn(RIM)
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	var centre:=RIM+Vector2(.0,5.45)
	var axis:=Vector2.RIGHT
	lens.position=Vector3(centre.x-world.offset.x,.48,centre.y-world.offset.y+2.)
	lens.look_at(lens.position+Vector3(0.,-.39,-2.))
	for i in 82:await RenderingServer.frame_post_draw
	world.entry.reset()
	world.ground.waves.flow=Vector2.ZERO
	world.ground.waves.move_to(centre)
	world.entry._strike(centre,axis,3.,.74,5.4,false)
	var e=world.entry._events.back()
	var tau:float=2.*e.lift*.91/9.81
	var ray:=axis.rotated(1.31+e.seed*.67-.33)
	var at:Vector2=centre-world.offset+ray*(e.width+.58*e.lift*tau)+axis*e.carry*tau
	var target:=Vector3(at.x,.052,at.y)
	lens.fov=16.
	lens.look_at_from_position(target+Vector3(.51,.3,.86),target)
	lens.reset_physics_interpolation()
	for i in roundi((tau-.074)*240.):await RenderingServer.frame_post_draw
	print("Lake return ",target," cue ",Engine.get_frames_drawn()," age ",e.age," tau ",tau)
	for i in 120:
		await capture("return",i)
	if e.landed!=3 or not lens.current:
		printerr("FAIL missed returning drop")
		quit(1)
		return
	world.queue_free()
	for i in 8:await RenderingServer.frame_post_draw
	quit()
