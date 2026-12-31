extends "res://tests/liquid_response.gd"
## --resolution 1600x900 --fixed-fps 60 -s res://tests/entry_volume.gd -- before|after|bench|preview walk
## 120 Hz for splash, a single reproducible impulse seen from the side.

func review_folder() -> String:
	return "liquids13"

func run() -> void:
	if args.size()!=2 or args[0] not in ["before","after","bench","preview"] or args[1] not in ["walk","splash"]:
		quit(2)
		return
	tag=args[0]
	output="res://../qa/"+review_folder()+"/brumere/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	lens.near=.031
	lens.far=4500.
	root.add_child(lens)
	var base:=spawn(RIM)
	if args[1]=="walk":
		await _wade(base)
	else:
		await _single(base)
	world.queue_free()
	for i in 8:await RenderingServer.frame_post_draw
	quit()

func _wade(base:Vector3) -> void:
	var actor:PlayerTP=world.walker
	actor.first_person=0.
	lens.fov=43.
	lens.look_at_from_position(base+Vector3(1.,.5,3.9),base+Vector3(-2.,.0,1.15))
	for i in 122:await RenderingServer.frame_post_draw
	Input.action_press("f")
	var count:=0
	for tick in 168:
		if tick==18: Input.action_press("jump")
		if tick==50: Input.action_release("jump")
		if tick==96: Input.action_press("sprint")
		if tick==153:
			Input.action_release("f")
			Input.action_release("sprint")
		var focus:=actor.position
		focus.y=maxf(.19,.32+actor.position.y*.68)
		lens.look_at_from_position(focus+Vector3(1.64,.43,1.01),focus+Vector3(0.,0.,.06))
		if tick<48:
			await RenderingServer.frame_post_draw
			continue
		await capture("walk",tick-48)
		if world.entry._events.size()>count:
			count=world.entry._events.size()
			print("Wade ",tick-48," hits ",count," at ",actor.position-base)
	if count==0 or not lens.current:
		printerr("FAIL missed entry")
		quit(1)

func _single(base:Vector3) -> void:
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	var at:=RIM+Vector2(0.,5.45)
	var point:=base+Vector3(0.,.22,5.45)
	lens.fov=42.
	lens.look_at_from_position(point+Vector3(.48,.35,2.23),point)
	for i in 108: await RenderingServer.frame_post_draw
	world.entry.reset()
	world.ground.waves.flow=Vector2.ZERO
	world.ground.waves.move_to(at)
	world.entry._strike(at,Vector2.RIGHT,3.1,.74,6.85,false)
	var event=world.entry._events.back()
	for i in 120:
		var t:=i/120.
		var focus:=point+Vector3(.95*t,-.135*smoothstep(.31,.89,t),.0)
		lens.look_at_from_position(focus+Vector3(.48+1.25*t,.35+.36*t,2.23-.45*t),focus)
		await capture("splash",i)
	if event.landed!=3 or not lens.current:
		printerr("FAIL missed heavy drops")
		quit(1)
