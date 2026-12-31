extends "res://tests/lake_contact.gd"
## --fixed-fps 30 --resolution 1600x900 -s res://tests/liquid_response.gd -- before|after|preview|bench
const SHOTS := {
	"cross":[Vector3(.32,1.27,7.63),Vector3(-.04,0.,5.29),49.],
	"wind":[Vector3(.93,.57,5.14),Vector3(-3.3,.14,12.9),57.],
	"spray":[Vector3(6.9,.84,24.13),Vector3(4.7,.34,24.15),48.],
	"dive":[Vector3(12.75,-.56,21.34),Vector3(14.92,-.94,19.34),63.]
}
var tag:String

func spawn(at:Vector2) -> Vector3:
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = 8
	world.atlas.stops[8] = at-Vector2(0.,4.)
	root.add_child(world)
	while world.arriving: world._stream(60000)
	world.overlay.visible = false
	lens.current = true
	var base:Vector2 = at-world.offset
	return Vector3(base.x,0.,base.y)

func run() -> void:
	tag = args[0] if not args.is_empty() else "preview"
	assert(tag in ["before","after","bench","preview","low"])
	output="res://../qa/liquids10/brumere/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	lens.far=4500.
	lens.near=.04
	root.add_child(lens)
	var origin:=spawn(RIM)
	var actor:PlayerTP=world.walker
	actor.first_person=0.
	lens.fov=45.
	lens.position=origin+Vector3(1.,.46,3.92)
	lens.look_at(origin+Vector3(-2.,0.,1.15))
	for i in 144: await RenderingServer.frame_post_draw
	Input.action_press("f")
	for i in 120:
		if i==9: Input.action_press("jump")
		if i==25: Input.action_release("jump")
		if i==49: Input.action_press("sprint")
		if i==78:
			Input.action_release("sprint")
			Input.action_release("f")
		var focus:=actor.position
		focus.y=maxf(.19,actor.position.y*.75+.36)
		lens.position=focus+Vector3(1.94,.56,1.24)
		lens.look_at(focus+Vector3(0.,0.,.09))
		await capture("impact",i)
		if i in [33,37,46,75]:print("actor ",i," at ",actor.position-origin," events ",world.entry._events.size())
	if actor.position.z<origin.z+6.:
		printerr("Lake entry missed")
		quit(1)
		return
	world.queue_free()
	for i in 8:await RenderingServer.frame_post_draw
	for label:String in SHOTS:
		if label=="cross" or label=="spray":
			origin=spawn(RIM if label=="cross" else world_pier())
			world.walker.process_mode=Node.PROCESS_MODE_DISABLED
			world.walker.visible=false
		var shot:Array=SHOTS[label]
		lens.position=origin+shot[0]
		lens.look_at(origin+shot[1])
		lens.fov=shot[2]
		for i in 18:await RenderingServer.frame_post_draw
		if label=="spray":
			while Engine.get_frames_drawn()<890:await RenderingServer.frame_post_draw
		for i in 120:
			if label=="cross" and i in [4,56]:
				# Matched, simultaneous depressions on an otherwise undisturbed lake.
				var c:=RIM+Vector2(0.,5.29)
				world.ground.waves.move_to(c)
				for side in [-1.,1.]:
					world.ground.waves.impact(c+Vector2(.57*side,.0),.37,-.062)
			if label=="dive":
				var u:=smoothstep(0.,119.,i)
				lens.position=origin+shot[0]+Vector3(.55,-.043,-.39)*u
				lens.look_at(origin+shot[1]+Vector3(.63,.04,-.01)*u)
			await capture(label,i)
		if label in ["wind","dive"]:
			world.queue_free()
			for i in 8: await RenderingServer.frame_post_draw
	quit()

func world_pier() -> Vector2:
	return preload("res://worlds/brumere/atlas.gd").PIER

func capture(label:String, i:int) -> void:
	await RenderingServer.frame_post_draw
	samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	if i==119:
		samples.sort()
		print("%s end %d GPU p50/p90 %.3f / %.3f"%[label,Engine.get_frames_drawn(),samples[59],samples[107]])
		samples.clear()
	if tag=="bench" or (tag in ["preview","low"] and i%4!=0):return
	var dir:=ProjectSettings.globalize_path(output+label+"/")
	if i==0:DirAccess.make_dir_recursive_absolute(dir)
	var image:=root.get_texture().get_image()
	if image.get_size()!=Vector2i(1600,900) or image.save_jpg(dir+str(i)+".jpg",.97)!=OK:
		printerr("Failed to save ",label,i)
		quit(1)
