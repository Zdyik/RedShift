extends "res://tests/brumere_views.gd"
## --path game --fixed-fps 30 --resolution 1600x900 -s res://tests/brumere_dive.gd -- before|after|preview
## --path game --headless --fixed-fps 60 -s res://tests/brumere_dive.gd -- verify [quality=low]
## Metres from Saltwater Bay's pier. Each pair records the beginning and
## end of the lens path, followed by a pair of view targets and the FOV.
const CAMERAS := {
	"enter":[Vector3(6.72,1.04,26.62),Vector3(5.96,-.63,25.47),
		Vector3(4.42,.17,23.48),Vector3(4.11,-.21,23.39),64.],
	"bed":[Vector3(12.75,-.56,21.34),Vector3(13.26,-.60,21.03),
		Vector3(14.92,-.94,19.34),Vector3(15.52,-.9,19.33),63.],
	"up":[Vector3(6.05,-.63,33.09),Vector3(5.76,-.62,32.77),
		Vector3(4.06,2.28,31.35),Vector3(4.21,2.82,31.04),71.]
}

func _pose(origin: Vector3, view: Array, frame: int) -> void:
	var t := smoothstep(0.,89.,frame)
	lens.position = origin+view[0].lerp(view[1],t)
	lens.look_at(origin+view[2].lerp(view[3],t))
	lens.fov = view[4]

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	if tag=="verify":
		await verify()
		return
	assert(tag in ["before","after","preview","low","scout"])
	output_dir = "res://../qa/liquids6/brumere/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .05
	root.add_child(lens)
	await start_fixture(8)
	if not world or world.arriving:
		quit(1)
		return
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	var local: Vector2 = Atlas.PIER-world.offset
	var origin := Vector3(local.x,0.,local.y)
	lens.current = true
	var start := 280
	if Engine.get_frames_drawn()>start:
		printerr("Loading exceeded pre-roll")
		quit(1)
		return
	while Engine.get_frames_drawn()<start: await RenderingServer.frame_post_draw
	for label: String in CAMERAS:
		var view: Array = CAMERAS[label]
		_pose(origin,view,0)
		var dir := ProjectSettings.globalize_path(output_dir+label+"/")
		DirAccess.make_dir_recursive_absolute(dir)
		for i in 16: await RenderingServer.frame_post_draw
		for i in 90:
			_pose(origin,view,i)
			await RenderingServer.frame_post_draw
			if tag in ["scout","preview","low"] and i%10!=0 and i!=89: continue
			var frame := root.get_texture().get_image()
			if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(dir+str(i)+".jpg",.96)!=OK:
				printerr("Cannot save 1600x900 frame ",label," ",i)
				quit(1)
				return
		var samples := PackedFloat32Array()
		for i in 38:
			await RenderingServer.frame_post_draw
			if i>=6: samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		samples.sort()
		print(label," frame ",Engine.get_frames_drawn()," viewport GPU median ",snappedf(samples[16],.01),
			" ms p90 ",snappedf(samples[28],.01)," ms, draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	world.queue_free()
	for i in 12: await process_frame
	quit()

func verify() -> void:
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = 8
	root.add_child(world)
	for i in 900:
		if not world.arriving: break
		await process_frame
	if world.arriving or not world.ground.lake.has_node("WaterColumn"):
		printerr("Missing water column")
		quit(1)
		return
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(lens)
	lens.current = true
	var lake: MeshInstance3D = world.ground.lake
	var column := lake.get_node("WaterColumn")
	var skin: ShaderMaterial = lake.mesh.material
	var volume: ShaderMaterial = column.material_override
	var step := 12. if world.ground.high_detail else 6.
	if volume.get_shader_parameter("cells_per_metre")!=step or volume.render_priority>=skin.render_priority:
		printerr("Mismatched triangle grid or column priority")
		quit(1)
		return
	for site: Vector2 in [Atlas.PIER,Atlas.PIER-Vector2(0.,512.),Atlas.PIER-Vector2(0.,1024.),Atlas.PIER]:
		world._rebase(site)
		world.ground.centre_water(site,site)
		var pos: Vector2 = site-world.offset
		lens.global_position = Vector3(pos.x,-.62,pos.y)
		column._prepare()
		if not column.is_visible_in_tree() or volume.get_shader_parameter("dive_offset")!=world.offset:
			printerr("Stale underwater origin or camera")
			quit(1)
			return
		var profile := smoothstep(22900.,23900.,site.y)
		if not is_equal_approx(skin.get_shader_parameter("dive_profile"),profile):
			printerr("Invalid salinity at ",site)
			quit(1)
			return
		# The dummy server may omit reflection data. Forward+ must bind
		# all inputs of the shared level function during frame_pre_draw.
		if RenderingServer.get_rendering_device():
			for key in ["origin","jetty","tide","dive_profile","rapid_field","wake_domain","contact_index"]:
				if skin.get_shader_parameter(key)!=volume.get_shader_parameter(key):
					printerr("Mismatch in ",key)
					quit(1)
					return
		lens.global_position.y = 9.
		column._prepare()
		if column.is_visible_in_tree():
			printerr("Active column on dry view")
			quit(1)
			return
	# Exercise the playable first-person view in deep water at the pier.
	# Only the camera may move. The invisible wading floor stays in place.
	var player: PlayerTP = world.walker
	var at: Vector2 = Atlas.PIER-world.offset+Vector2(6.14,25.49)
	player.position = Vector3(at.x,-.65,at.y)
	player._reset_after_warp()
	player.cam.current = true
	player.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 32: await physics_frame
	var rest := player.global_position
	var up := player.cam.global_position.y
	Input.action_press(&"look_underwater")
	for i in 52: await physics_frame
	var low := player.cam.global_position.y
	var moved := player.global_position.distance_to(rest)
	Input.action_release(&"look_underwater")
	for i in 52: await physics_frame
	var raised := player.cam.global_position.y
	print("Eye ",up," / ",low," / ",raised,", capsule travel ",moved)
	if low>-.41 or absf(up-raised)>.05 or up<.52 or moved>.025 or not player.is_on_floor():
		printerr("Player dive or dry recovery failed")
		quit(1)
		return
	print("DIVE PASS, cells/m ",step,", follows active camera and salinity across three origin changes")
	world.queue_free()
	for i in 6: await process_frame
	quit()
