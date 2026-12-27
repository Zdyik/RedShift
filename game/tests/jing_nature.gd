extends "res://tests/jinglan_photo.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/jing_nature.gd -- tag=after
## The original photo tour supplies fixed camera heights, daylight and streaming coordinates.
const NATURE_VIEWS := ["grove","fern","track","boulder","roots","hills","cliff"]

func run() -> void:
	var tag := "before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	var dir := ProjectSettings.globalize_path("res://../qa/evidence/nature/jing_"+tag+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .08
	timing = true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless = true
	world.photo = true
	root.add_child(world)
	if tag=="after":
		var material: ShaderMaterial = world.ground.surface
		var uniforms := {}
		for entry in material.shader.get_shader_uniform_list(): uniforms[String(entry.name)] = true
		for slot in ["thatch","thatch_n","thatch_arm","stones_diff","stones_n","stones_arm",
				"leaves_col","leaves_n","leaves_arm","root_shade"]:
			if not uniforms.has(slot) or not material.get_shader_parameter(slot) is Texture2D:
				faults += 1
				printerr("FAIL missing ground scan ",slot)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	world.set_process(false)
	camera.current = true
	var count := 0
	for id in NATURE_VIEWS:
		for request in TOUR + DETAILS + SHOTS:
			if request[0] != id: continue
			var prior := faults
			await shoot(tag,request)
			if faults!=prior: break
			var err := root.get_texture().get_image().save_jpg(dir+id+".jpg",.97)
			if err: faults += 1
			print("PHOTO ",id," ",error_string(err)," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				" tris ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			if tag=="after" and id in ["grove","track","roots"]: _check_grass()
			count += 1
			break
	world.queue_free()
	await process_frame
	await process_frame
	quit(0 if count==NATURE_VIEWS.size() and faults==0 else 1)

func _check_grass() -> void:
	# Sample both sides of the diagonal in each populated subchunk.
	var samples := 0
	var worst := 0.
	for key: Vector3i in world.ground.tiles:
		if key.z!=64: continue
		var tile: Node3D = world.ground.tiles[key]
		for child in tile.get_children():
			if not child is MultiMeshInstance3D: continue
			var mm: MultiMesh = child.multimesh
			if mm.mesh!=world.ground.groundcover.tuft or mm.instance_count==0: continue
			var p := mm.get_instance_transform(0).origin
			var coeff := mm.get_instance_custom_data(0)
			for uv: Vector2 in [Vector2(.25,.375),Vector2(.875,.75)]:
				var at := Vector2(key.x+p.x,key.y+p.z)+uv*2.
				var y := p.y+coeff.r*uv.x+coeff.g*uv.y+coeff.b*maxf(0.,uv.x+uv.y-1.)
				worst=maxf(worst,absf(world.ground.height(at)-y))
				samples+=1
	print("Root samples ",samples," max surface error ",worst)
	if samples==0 or worst>.003:
		faults+=1
		printerr("FAIL missing or detached grass")
