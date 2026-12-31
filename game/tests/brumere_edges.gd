extends "res://tests/brumere_views.gd"
## Godot --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/brumere_edges.gd -- [before|after|preview]
## Godot --path game --headless --fixed-fps 60 -s res://tests/brumere_edges.gd -- verify [quality=low]

const VIEWS := {
	"pier": [Vector3(6.41,.74,33.65),Vector3(4.63,.27,32.),53.],
	"shore": [Vector3(9.8,.76,20.6),Vector3(12.94,.17,17.53),59.],
	"reeds": [Vector3(-32.47,.71,19.13),Vector3(-34.17,.33,17.48),53.],
	"stone": [Vector3(99.15,.97,6.61),Vector3(96.73,.36,4.08),51.],
	"shingle": [Vector3(-65.49,.72,19.11),Vector3(-66.64,.12,17.69),53.]
}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	if tag=="verify":
		await verify_origin()
		return
	assert(tag in ["before","after","preview","low"])
	output_dir = "res://../qa/liquids4/brumere/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .04
	root.add_child(lens)
	await start_fixture(8)
	if not world or not world.get("walker") or world.arriving:
		quit(1)
		return
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	var local: Vector2 = Atlas.PIER-world.offset
	var origin := Vector3(local.x,0.,local.y)
	lens.current = true
	var start := 232
	if Engine.get_frames_drawn()>start:
		printerr("Loading exceeded pre-roll")
		quit(1)
		return
	while Engine.get_frames_drawn()<start: await RenderingServer.frame_post_draw
	for label: String in VIEWS:
		var view: Array = VIEWS[label]
		lens.position = origin+view[0]
		lens.look_at(origin+view[1])
		lens.fov = view[2]
		var dir := ProjectSettings.globalize_path(output_dir+label+"/")
		DirAccess.make_dir_recursive_absolute(dir)
		for i in 16: await RenderingServer.frame_post_draw
		for i in 120:
			await RenderingServer.frame_post_draw
			if tag in ["preview","low"] and i%15!=0: continue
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

# Check materials created during streaming and again after a 512 m shift.
# This catches stale positions even when a static camera looks correct.
func verify_origin() -> void:
	lens.free()
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = 8
	root.add_child(world)
	for i in 900:
		if not world.arriving: break
		await process_frame
	if world.arriving or not world.district.palette.has("tide_iron"):
		printerr("Missing detailed jetty")
		quit(1)
		return
	var materials: Array = world.ground._bank_materials.duplicate()
	if materials.size()<2 or world.ground.flora.rushes not in materials:
		printerr("Missing reeds or outcrop material")
		quit(1)
		return
	materials.append(world.district.palette.tide_iron)
	materials.append(world.ground.surface)
	for point: Vector2 in [Atlas.PIER,Atlas.PIER+Vector2(512.,-512.),Atlas.PIER]:
		world._rebase(point)
		for mat: ShaderMaterial in materials:
			if mat.get_shader_parameter("origin")!=world.offset or mat.get_shader_parameter("jetty")!=Atlas.PIER or mat.get_shader_parameter("tide")!=world.ground.TIDE:
				printerr("Drifting shore material ",mat.shader.resource_path)
				quit(1)
				return
	print("BANK PASS ",materials.size()," material bindings across two rebases")
	world.queue_free()
	for i in 5: await process_frame
	quit()
