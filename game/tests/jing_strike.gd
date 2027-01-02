extends "res://tests/jinglan_photo.gd"
## --fixed-fps 30 --resolution 1600x900 --disable-vsync
## -s res://tests/jing_strike.gd -- before | after | preview | bench | verify
const RAPID_SHOTS := {
	"strike": [Vector3(-1.56,1.38,-5.84),Vector3(-.04,.32,-5.65),46.,Vector3(.38,-.18,.29)],
	"split": [Vector3(-.24,.88,-4.84),Vector3(.19,.31,-3.41),44.,Vector3(.43,-.04,.09)]
}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	if tag=="verify":
		camera.free()
		var water:=ShaderMaterial.new()
		water.shader=preload("res://worlds/jing/mistfall.gdshader")
		var model:=preload("res://worlds/jing/spring_falls.gd").new(water)
		var impact:=model.strikes.mesh.surface_get_material(0) as ShaderMaterial
		var ok: bool=model.strikes.instance_count>=4 and model.strikes.mesh.surface_get_array_len(0)>2400
		ok=ok and not impact.shader.get_shader_uniform_list().is_empty()
		ok=ok and impact.get_shader_parameter("pressure_map")==water.get_shader_parameter("pressure_map")
		print("Shared impact field ",ok,"  active boulders ",model.strikes.instance_count)
		quit(0 if ok else 1)
		return
	if tag not in ["before","after","preview","bench","scout"]:
		quit(1)
		return
	var folder := ProjectSettings.globalize_path("res://../qa/liquids9/jing/"+tag+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .036
	world = load("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless = true
	root.add_child(world)
	world.sfx.streams["jing_splash"] = null
	world.set_process_input(false)
	world.set_physics_process(false)
	world.set_process(false)
	world.active_site = SITES[0]
	var site: Dictionary = world.atlas.sites[world.active_site]
	var eye := Vector3(-130.3,SKY_DECK+2.8,333.9)
	var p: Vector2 = site.pos+Vector2(eye.x,eye.z)
	world.arriving = true
	world._rebase(p)
	var delta: Vector2 = site.pos-world.offset
	var anchor := Vector3(delta.x,world.atlas.site_y(site),delta.y)
	world.walker.position = anchor+eye
	world._plan(p)
	world._advance(30000000)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.hide()
	world.overlay.hide()
	world.overhead = false
	camera.current = true
	await physics_frame
	var near := 6.
	var mouth: Node3D
	for obj: Node3D in world.find_children("MountainSpring*","Node3D",true,false):
		var d := obj.global_position.distance_to(anchor+Vector3(-125.6,SKY_DECK+0.4,327.8))
		if d>=near: continue
		mouth=obj
		near=d
	if not mouth or world.arriving:
		printerr("FAIL Missing spring")
		quit(1)
		return
	var location := mouth.global_transform
	print("Spring basis ",location," parameters ",mouth.get_child(0).get_instance_shader_parameter("stream"))
	var start_frame:=maxi(55,Engine.get_frames_drawn()+5)
	while Engine.get_frames_drawn()<start_frame: await RenderingServer.frame_post_draw
	for shot: String in RAPID_SHOTS:
		var row: Array=RAPID_SHOTS[shot]
		var dir:=folder+shot+"/"
		if tag!="bench": DirAccess.make_dir_recursive_absolute(dir)
		camera.position=location*row[0]
		camera.look_at(location*row[1])
		camera.fov=row[2]
		camera.reset_physics_interpolation()
		for i in 16: await RenderingServer.frame_post_draw
		var samples:=PackedFloat32Array()
		for i in 120:
			var shift: Vector3=row[3]*smoothstep(.0,1.,i/119.)
			camera.position=location*(row[0]+shift)
			camera.look_at(location*(row[1]+shift*.49))
			await RenderingServer.frame_post_draw
			samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			if tag=="bench" or (tag=="preview" and i%30!=0) or (tag=="scout" and i not in [0,119]): continue
			var img:=root.get_texture().get_image()
			if not camera.current or img.get_size()!=Vector2i(1600,900) or img.save_jpg(dir+str(i)+".jpg",.96)!=OK:
				printerr("FAIL ",shot," ",i)
				faults+=1
				break
		samples.sort()
		if tag=="bench": print(shot," GPU median/p90 ms ",snappedf(samples[60],.01)," / ",snappedf(samples[108],.01))
		else: print(shot," end frame ",Engine.get_frames_drawn())
	world.queue_free()
	for i in 12: await process_frame
	quit(faults)
