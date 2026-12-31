extends "res://tests/brumere_views.gd"
## --resolution 1600x900 --fixed-fps 60 -s res://tests/brumere_fidelity.gd -- before|after [bench]
## Bench does not read any pixels. Capture uses the exact same first 120 frames.
## -- paired bench  adds a within-run comparison against the archived water shader.
const VIEWS := {
	"pier":[Atlas.PIER,Vector3(8.12,1.96,27.35),Vector3(4.75,.06,23.36),56.],
	"lake":[Vector2(3600.,2476.),Vector3(1.56,1.86,5.74),Vector3(-1.58,.02,2.1),55.],
	"rapid":[Vector2(-11529.,76.),Vector3(-1.492,1.76,3.84),Vector3(.27,.07,-.62),58.],
}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	var bench := "bench" in args
	output_dir = "res://../qa/liquids7/brumere/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .04
	root.add_child(lens)
	for label: String in VIEWS:
		var view: Array = VIEWS[label]
		world = preload("res://worlds/brumere/brumere.tscn").instantiate()
		world.headless = true
		world.stop = 8
		world.atlas.stops[8] = view[0]-Vector2(0.,4.)
		root.add_child(world)
		while world.arriving: world._stream(60000)
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.walker.visible = false
		world.overlay.visible = false
		var p: Vector2 = view[0]-world.offset
		var origin := Vector3(p.x,0.,p.y)
		lens.position = origin+view[1]
		lens.look_at(origin+view[2])
		lens.fov = view[3]
		lens.current = true
		var dir := ProjectSettings.globalize_path(output_dir+label+"/")
		DirAccess.make_dir_recursive_absolute(dir)
		for i in 72: await RenderingServer.frame_post_draw
		if bench:
			await measure(label,"full")
			# Remove the surface alone. Keep terrain, spray, actors, sky,
			# render resolution, exposure and illumination unchanged.
			world.ground.lake.hide()
			for i in 30: await RenderingServer.frame_post_draw
			await measure(label,"no_surface")
			if tag=="paired":
				await compare_shader(label)
		else:
			for i in 120:
				await RenderingServer.frame_post_draw
				if tag=="preview" and i%30!=0: continue
				var frame := root.get_texture().get_image()
				if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(dir+str(i)+".jpg",.96)!=OK:
					printerr("Frame write failed ",label," ",i)
					quit(1)
					return
			print(label," last capture frame ",Engine.get_frames_drawn())
			# Keep the simulated time aligned to the next bench fixture.
			for i in 150: await RenderingServer.frame_post_draw
		world.queue_free()
		for i in 8: await RenderingServer.frame_post_draw
	quit()

func archived(current: ShaderMaterial, path: String, includes: Array) -> ShaderMaterial:
	var source := "res://../qa/liquids7/brumere/original/"
	var shader_code := FileAccess.get_file_as_string(source+path)
	for name in includes:
		shader_code = shader_code.replace('#include "'+name+'"',FileAccess.get_file_as_string(source+name))
	for name in ["estuary_level","bank_contact","setts","contact_field"]:
		shader_code = shader_code.replace('#include "'+name+'.gdshaderinc"','#include "res://worlds/brumere/'+name+'.gdshaderinc"')
	var previous := ShaderMaterial.new()
	previous.shader = Shader.new()
	previous.shader.code = shader_code
	previous.render_priority = current.render_priority
	for info in previous.shader.get_shader_uniform_list():
		var value: Variant = current.get_shader_parameter(info.name)
		if value!=null: previous.set_shader_parameter(info.name,value)
	if previous.shader.get_shader_uniform_list().is_empty():
		printerr("Archived shader failed to load")
		quit(1)
	return previous

func compare_shader(label: String) -> void:
	# Hold wave phase, light, traffic and the streamed geometry unchanged
	# throughout ABBA. Rendering and its wall clock still run uncapped.
	var scale := Engine.time_scale
	Engine.time_scale = 0.
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var lake: MeshInstance3D = world.ground.lake
	var previous := archived(lake.mesh.material,"estuary.gdshader",["rapid_air.gdshaderinc","shore_optics.gdshaderinc"])
	var terrain := archived(world.ground.surface,"moor.gdshader",["ground_layers.gdshaderinc"])
	lake.show()
	for old in [true,false,false,true]:
		lake.material_override = previous if old else null
		for tile: MeshInstance3D in world.ground.tiles.values():
			tile.material_override = terrain if old else world.ground.surface
		for i in 24: await RenderingServer.frame_post_draw
		await measure(label,"original" if old else "updated")
	Engine.time_scale = scale

func measure(label: String, state: String) -> void:
	var gpu := PackedFloat32Array()
	var wall := PackedFloat32Array()
	var stamp := Time.get_ticks_usec()
	for i in 120:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		wall.append((now-stamp)*.001)
		stamp=now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	gpu.sort()
	wall.sort()
	print("%s %s frame %d GPU %.3f/%.3f ms wall %.3f/%.3f ms (p50/p90) draws %d" % [
		label,state,Engine.get_frames_drawn(),gpu[59],gpu[107],wall[59],wall[107],
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
