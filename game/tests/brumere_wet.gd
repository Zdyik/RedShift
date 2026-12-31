extends "res://tests/brumere_views.gd"
## --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/brumere_wet.gd -- before|after|preview
## --headless --path game --fixed-fps 30 -s res://tests/brumere_wet.gd -- verify
## Both passes use the same clock and short dolly for changing half vectors.
const VIEWS := {
	"collar":[Vector3(6.04,.59,32.82),Vector3(5.08,.39,32.22),Vector3(-.04,.026,.19),47.],
	"deck":[Vector3(2.98,4.68,22.56),Vector3(4.02,4.18,21.14),Vector3(.18,-.032,-.11),45.]
}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	if tag=="verify":
		await verify_wet_surfaces()
		return
	assert(tag in ["before","after","preview","trial"])
	output_dir = "res://../qa/liquids8/brumere/"+tag+"/"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .037
	root.add_child(lens)
	await start_fixture(8)
	if not world or not world.get("walker") or world.arriving:
		quit(1)
		return
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	var p: Vector2 = Atlas.PIER-world.offset
	var origin := Vector3(p.x,0.,p.y)
	lens.current = true
	if Engine.get_frames_drawn()>248:
		printerr("Loading exceeded pre-roll")
		quit(1)
		return
	while Engine.get_frames_drawn()<248: await RenderingServer.frame_post_draw
	for label: String in VIEWS:
		var view: Array = VIEWS[label]
		var dir := ProjectSettings.globalize_path(output_dir+label+"/")
		DirAccess.make_dir_recursive_absolute(dir)
		lens.position = origin+view[0]
		lens.look_at(origin+view[1])
		lens.fov = view[3]
		for i in 16: await RenderingServer.frame_post_draw
		for i in 90:
			lens.position = origin+view[0]+view[2]*smoothstep(0.,89.,i)
			lens.look_at(origin+view[1])
			await RenderingServer.frame_post_draw
			if tag in ["preview","trial"] and i not in [0,24,44,56,64,67,74,89]: continue
			var frame := root.get_texture().get_image()
			if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(dir+str(i)+".jpg",.96)!=OK:
				printerr("Frame write failed ",label," ",i)
				quit(1)
				return
		print(label," last frame ",Engine.get_frames_drawn())
	world.queue_free()
	for i in 8: await process_frame
	quit()

func verify_wet_surfaces() -> void:
	lens.free()
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = 8
	root.add_child(world)
	for i in 900:
		if not world.arriving: break
		await process_frame
	var palette: Dictionary = world.district.palette
	if world.arriving or not palette.has("lip_drops") or not palette.has("lamp_drop") or not palette.has("quay"):
		printerr("Wet pier missing")
		quit(1)
		return
	var drops: MultiMesh = palette.lip_drops
	var lamp: MultiMesh = palette.lamp_drop
	if lamp.mesh!=drops.mesh or lamp.instance_count!=1:
		printerr("Missing lantern drip mesh")
		quit(1)
		return
	if not drops.use_custom_data or drops.instance_count!=56 or drops.mesh.material.render_priority<=-20:
		printerr("Invalid drop geometry or transparent ordering")
		quit(1)
		return
	for origin: Vector2 in [Atlas.PIER,Atlas.PIER+Vector2(512.,-512.),Atlas.PIER]:
		world._rebase(origin)
		for mat: ShaderMaterial in [palette.tide_iron,palette.quay,drops.mesh.material]:
			if mat.get_shader_parameter("jetty")!=Atlas.PIER:
				printerr("Moving moisture chart on ",mat.shader.resource_path)
				quit(1)
				return
		var posts := 0
		var lamps := 0
		for node: MultiMeshInstance3D in world.district.find_children("*","MultiMeshInstance3D",true,false):
			if node.multimesh==lamp:
				var foot: Vector2 = Vector2(node.global_position.x,node.global_position.z)+world.offset-Atlas.PIER
				var period := (foot.y-1.08)*.05
				if absf(absf(foot.x)-3.902)>.002 or absf(period-roundf(period))>.001 or absf(node.global_position.y-7.576)>.001:
					printerr("Lamp off target ",foot)
					quit(1)
					return
				lamps+=1
			if node.multimesh!=drops: continue
			var p: Vector2 = Vector2(node.global_position.x,node.global_position.z)+world.offset-Atlas.PIER
			var half := 4.64 if p.y<94. else 14.8
			if absf(absf(p.x)-half)>.002 or p.y<24. or not is_zero_approx(fmod(p.y,8.)) or node.visibility_range_end>7.:
				printerr("Detached collar emitter ",p)
				quit(1)
				return
			posts+=1
		if posts!=28 or lamps!=10:
			printerr("Unexpected wet pile/lantern counts ",posts," / ",lamps)
			quit(1)
			return
	print("WET PASS 28 wet piles, 10 lanterns, one shared mesh and stable charts after two origin shifts")
	world.queue_free()
	for i in 6: await process_frame
	quit()
