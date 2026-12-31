extends "res://tests/lake_contact.gd"
## --fixed-fps 30 --resolution 1600x900 -s res://tests/lake_dive.gd -- movie
## Playable camera, collision sweep, tagged input and lake mesh. No test lens.
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",label)

func run() -> void:
	lens.free()
	output = "res://../qa/liquids6/lake/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = 8
	world.atlas.stops[8] = RIM-Vector2(0.,4.)
	root.add_child(world)
	while world.arriving: world._stream(60000)
	world.overlay.hide()
	var actor: PlayerTP = world.walker
	var column: MeshInstance3D = world.ground.lake.get_node("WaterColumn")
	var medium: ShaderMaterial = column.material_override
	check(actor.first_person==1. and actor.cam.current,"Actual first-person camera")
	for i in 30: await RenderingServer.frame_post_draw
	Input.action_press("look_underwater")
	for i in 24: await RenderingServer.frame_post_draw
	check(actor.cam.position.y>1. and actor._dip==0.,"No change on dry ground")
	Input.action_release("look_underwater")
	Input.action_press("down")
	Input.action_press("f")
	for i in 158: await RenderingServer.frame_post_draw
	Input.action_release("f")
	Input.action_release("down")
	actor.face(8.)
	for i in 26: await RenderingServer.frame_post_draw
	var feet := actor.position
	var start := actor.cam.position.y
	check(feet.y<-.65 and start>.48,"Waist-deep on the original ford")
	print("Spawn ",world.at()," feet ",feet," initial lens ",start)
	var deepest := start
	var drift := 0.
	var clear := true
	var hidden := true
	for i in 120:
		if i==12: Input.action_press("look_underwater")
		if i==88: Input.action_release("look_underwater")
		actor.pitch=lerpf(-7.,38.,smoothstep(29.,68.,i))-45.*smoothstep(69.,98.,i)
		await RenderingServer.frame_post_draw
		var eye := actor.cam.position
		deepest=minf(deepest,eye.y)
		drift=maxf(drift,actor.position.distance_to(feet))
		clear = clear and actor._lens.clear(actor.get_world_3d().direct_space_state,eye)
		hidden = hidden and not actor.actor.visible
		if i==45:
			check(column.is_visible_in_tree(),"Water column enabled")
			check(medium.get_shader_parameter("origin")==world.offset,"Floating origin synchronized")
			check(medium.get_shader_parameter("dive_profile")==0.,"Inland water profile")
			check(medium.get_shader_parameter("dive_light").w>0.,"Scene lights available")
		if "movie" in args or i in [0,20,21,22,30,48,72,92,96,99,119]:
			var img := root.get_texture().get_image()
			if img.save_jpg(output+str(i)+".jpg",.97)!=OK: check(false,"Save frame")
		if i%15==0: print("frame ",i," eye ",eye.y)
	check(hidden and clear,"No body or level clipping")
	check(deepest<-.35 and absf(actor.cam.position.y-start)<.025,"Camera dips and resurfaces")
	check(drift<.025,"Capsule stays on the ford")
	actor.first_person=0.
	Input.action_press("look_underwater")
	for i in 20: await RenderingServer.frame_post_draw
	check(actor._dip==0.,"Third person keeps normal camera controls")
	Input.action_release("look_underwater")
	world.queue_free()
	for i in 9: await process_frame
	quit(1 if failures else 0)
