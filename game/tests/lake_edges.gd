extends "res://tests/lake_contact.gd"
## Run at --fixed-fps 30 --resolution 1600x900 with -- movie or -- bench.
## Camera path crosses the grazing angle and looks through the shallow water.
func run() -> void:
	var tag := "before" if "before" in args else "after"
	if "quality=low" in args: tag="low"
	if "quality=medium" in args: tag="medium"
	output="res://../qa/liquids4/lake/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	world=preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless=true
	world.stop=8
	world.atlas.stops[8]=RIM-Vector2(0.,4.)
	root.add_child(world)
	while world.arriving: world._stream(60000)
	var actor:PlayerTP=world.walker
	world.overlay.visible=false
	actor.first_person=0.
	lens.far=4500.
	lens.near=.04
	lens.fov=48.
	root.add_child(lens)
	lens.current=true
	var shore:=Vector3(RIM.x-world.offset.x,0.,RIM.y-world.offset.y)
	lens.position=shore+Vector3(1.,.39,3.83)
	lens.look_at(shore+Vector3(-1.58,.0,1.1))
	for i in 30: await RenderingServer.frame_post_draw
	for i in 120:
		var u:=smoothstep(0.,119.,i)
		lens.position=shore+Vector3(1.-2.8*u,.39+1.44*u,3.83-1.03*u)
		lens.look_at(shore+Vector3(-1.58-.34*u,-.07*u,1.1+.15*u))
		await frame("reeds",i)
	report("reeds")
	lens.fov=51.
	Input.action_press("down")
	Input.action_press("f")
	for i in 66: await RenderingServer.frame_post_draw
	for i in 120:
		if i==35: Input.action_release("f")
		if i==82: Input.action_press("f")
		var u:=smoothstep(.0,119.,i)
		var eye:=actor.position
		eye.y=0.
		lens.position=eye+Vector3(1.77-.31*u,1.35+.62*sin(PI*u),1.31-.72*u)
		lens.look_at(eye+Vector3(0.,.12,.07))
		await frame("wade",i)
		if i%30==0: print("wade ",i," ",actor.position-shore," actor ",actor.actor.visible)
	Input.action_release("f")
	Input.action_release("down")
	report("wade")
	var valid:=actor.position.y<-.6 and actor.actor.visible
	if world.sky.quality>0:
		print("Waterline ",world.wet_depth," m, gear materials ",world.wet_gear.size())
		valid=valid and world.wet_gear.size()>=3 and world.wet_depth>.6
		for mat: ShaderMaterial in world.wet_gear:
			valid=valid and absf(mat.get_shader_parameter("fabric_mark")-actor.position.y-world.wet_depth)<.06
	world.queue_free()
	for i in 10: await process_frame
	quit(0 if valid else 1)
