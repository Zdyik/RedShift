extends "res://tests/brumere_views.gd"
## Godot --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/brumere_surf_views.gd -- after

const VIEWS := {
	"pier": [Vector3(6.83,.87,34.77),Vector3(4.64,.235,32.),55.],
	"shore": [Vector3(9.8,.76,20.6),Vector3(12.94,.17,17.53),59.],
	"piles": [Vector3(7.46,1.12,26.9),Vector3(4.72,.21,32.),56.],
}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	assert(tag in ["before","after","preview","low"])
	output_dir = "res://../qa/liquids3/brumere/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .04
	root.add_child(lens)
	await start_fixture(8)
	if not world or not world.get("walker") or world.arriving:
		quit(1)
		return
	if tag!="before" and world.ground.surf.material_override.shader.get_shader_uniform_list().is_empty():
		printerr("Invalid spray shader")
		quit(1)
		return
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	var local: Vector2 = Atlas.PIER-world.offset
	var origin := Vector3(local.x,0.,local.y)
	lens.current = true
	# Align render TIME to a fixed frame even if streaming jobs run at a
	# different speed. All three lenses see the same sea in every run.
	var start := 232
	if Engine.get_frames_drawn()>start:
		printerr("Loading exceeded pre-roll at ",Engine.get_frames_drawn())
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
		var samples := PackedFloat32Array()
		for i in 120:
			await RenderingServer.frame_post_draw
			samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			if tag=="preview" and i%12!=0: continue
			var frame := root.get_texture().get_image()
			if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(dir+str(i)+".jpg",.96)!=OK:
				printerr("Cannot save 1600x900 frame ",label," ",i)
				quit(1)
				return
		samples.sort()
		print(label," frame ",Engine.get_frames_drawn()," GPU median ",snappedf(samples[60],.01),
			" ms p90 ",snappedf(samples[107],.01)," ms, draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	if tag!="before":
		# Frame captures can stall GPU timestamps. Measure the overhead of
		# actual spray geometry again without any readbacks or file I/O.
		for label: String in ["shore","pier"]:
			var view: Array = VIEWS[label]
			lens.position = origin+view[0]
			lens.look_at(origin+view[1])
			lens.fov = view[2]
			for i in 10: await RenderingServer.frame_post_draw
			var surf: MultiMeshInstance3D = world.ground.surf
			assert(surf.visible and surf.multimesh.visible_instance_count>0)
			for visible in [false,true]:
				surf.visible = visible
				var samples := PackedFloat32Array()
				for i in 84:
					await RenderingServer.frame_post_draw
					if i>=12:
						samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
				samples.sort()
				print(label," surf ",visible," sources ",surf.multimesh.visible_instance_count,
					" GPU median without capture ",snappedf(samples[36],.01)," ms p90 ",snappedf(samples[64],.01)," ms")
	world.queue_free()
	for i in 12: await process_frame
	quit()
