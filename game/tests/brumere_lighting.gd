extends SceneTree
## Godot --headless --path game --fixed-fps 60 -s res://tests/brumere_lighting.gd
const Tasks = preload("res://scripts/task_lighting.gd")
const Batch = preload("res://worlds/brumere/batch.gd")
var failures := 0
var world
var tags := {}
var tris := {}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",msg)

func catalogue() -> void:
	for key: Vector4i in world.district.active:
		var block: Node3D = world.district.active[key]
		var kit := "%d / %d"%[key.x,block.get_meta("lod")]
		for mi: MultiMeshInstance3D in block.find_children("*","MultiMeshInstance3D",true,false):
			var mm := mi.multimesh
			if not mm: continue
			var m := mm.mesh
			if not tris.has(m): tris[m] = m.get_faces().size()/3
			var kind: String = str(world.district.palette.meshes.find_key(m))
			var label := kit+" / "+kind
			tags[label] = tags.get(label,0)+tris[m]*mm.instance_count
	var ordered := tags.keys()
	ordered.sort_custom(func(a,b): return tags[a]>tags[b])
	for i in mini(21,ordered.size()): print(ordered[i]," => ",tags[ordered[i]])

func run() -> void:
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	root.add_child(world)
	for i in 900:
		if not world.arriving: break
		await process_frame
	check(not world.arriving,"Arrival timeout")
	check(world.district.streets.shops.remaining()==0,"Unbuilt shop stock on arrival")
	if "catalog" in OS.get_cmdline_user_args(): catalogue()
	world.set_process(false)
	world.set_physics_process(false)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var lamps: Array = get_nodes_in_group(Tasks.GROUP)
	print("Registered fixtures ",lamps.size())
	check(lamps.size()>=4,"No station / street lights")
	var mat: ShaderMaterial = world.district.palette.surface
	for key in ["leather_d","leather_n","leather_r","linen_d","linen_n","linen_r","oxide_n","wood_n",
			"touch","scratches","deposits","flaking","flaking_n","flaking_arm","sawn","sawn_n"]:
		check(mat.get_shader_parameter(key) is Texture2D,"Missing scan "+key)
	# Place a real camera in front of the ticket counter.
	cam.position = Vector3(-22.42,47.79,60.93)
	cam.look_at(Vector3(-23,47.65,59.09))
	world.sky.track(world.offset,world.atlas,cam)
	if world.sky.quality>=2:
		check(cam.far>=3050. and cam.far<=3300.,"Ground view contains far rail spans")
		var normal_fov:=cam.fov
		cam.fov=12.
		world.sky.track(world.offset,world.atlas,cam)
		check(cam.far>=4200. and cam.far<=4500.,"Optical view includes station and airship")
		cam.fov=normal_fov
		world.sky.track(world.offset,world.atlas,cam)
		check(cam.far<=3300.,"Clip budget restored after zoom")
	else:
		check(cam.far>750. and cam.far<1600.,"Ground visibility")
	var live = world.fixtures
	for quality in [2,1,0,2]:
		live.tick_scene(world,cam,.3,quality)
		var on := 0
		for light in lamps:
			if light.visible and light.shadow_enabled: on += 1
		check(on<=quality*2 and (quality==0 or on>0),"Quality budget %s count %s"%[quality,on])
		if quality==0: check(mat.get_shader_parameter("beam_count")==0,"Leaked bounce")
		else: check(mat.get_shader_parameter("beam_count")>0,"Counter surface has no return")
	var here: PackedVector4Array = mat.get_shader_parameter("beam_data")
	var traveller: PlayerTP = world.walker
	var before: Vector2 = world.at()
	world._rebase(Vector2(1024.,0.))
	cam.position.x -= 1024.
	live.tick_scene(world,cam,.3,2)
	var moved: PackedVector4Array = mat.get_shader_parameter("beam_data")
	check(absf(here[0].x-moved[0].x-1024.)<.01,"Lights lost at origin shift")
	check(world.walker==traveller and world.at().distance_to(before)<.001,"Lost traveller")
	cam.position.y += 500.
	world.sky.track(world.offset,world.atlas,cam)
	live.tick_scene(world,cam,.3,2)
	check(mat.get_shader_parameter("beam_count")==0,"Light left in sky")
	check(cam.far>4000.,"Survey horizon")
	for lamp in lamps: check(not lamp.shadow_enabled,"Unattended shadow")
	cam.position.y -= 500.
	live.tick_scene(world,cam,.3,2)
	check(not live.active.is_empty(),"Light not restored")
	var jobs: Array = world.district.active.values()
	world.district.active.clear()
	for part: Node in jobs: part.queue_free()
	await process_frame
	await process_frame
	live.tick_scene(world,cam,.3,2)
	check(live.active.is_empty(),"Unloaded block still drawing lights")
	print("BRUMERE LIGHTS ",failures," failures")
	quit(1 if failures else 0)
