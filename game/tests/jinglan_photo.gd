extends SceneTree
## Controlled three-way capture. Keep the streaming centre, weather, lens,
## observation time and scene population consistent across the three passes.
const Atlas = preload("res://worlds/jing/atlas.gd")
const DIR := "res://../qa/evidence/jing_photo/"
const SHOTS := [
	["quay",1,Vector3(92,1.1,650),Vector3(126,3,609),60.,0],
	["wharf",1,Vector3(92,1.8,617),Vector3(133,3.1,613),59.,0],
	["river",1,Vector3(30,1.5,694),Vector3(-13,5.8,640),54.,0],
	["gate",0,Vector3(0,1.65,512),Vector3(0,10,468),56.,0],
	["street",0,Vector3(-5,1.75,409),Vector3(-12,4.3,382),57.,0],
	["tower",0,Vector3(-173,123,411),Vector3(-105,98,294),55.,0],
	["dusk",0,Vector3(51,30,566),Vector3(-68,43,348),60.,1],
	["night",0,Vector3(1,2.25,405),Vector3(-6,4.3,378),64.,2],
	["mist",0,Vector3(-133,116,415),Vector3(-100,100,294),57.,3],
	["cliff",2,Vector3(592,150,493),Vector3(724,115,226),56.,0],
	["hills",3,Vector3(-310,154,334),Vector3(0,0,-60),63.,0],
	["rice",4,Vector3(259,93,265),Vector3(46,0,58),58.,0],
]
const SITES = [Atlas.CITIES[0],Atlas.CITIES[1],Atlas.CITIES[2],Vector2i(-11,-5),Atlas.PADDY]
var world
var camera := Camera3D.new()
var faults := 0
var timing := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .08
	var args := OS.get_cmdline_user_args()
	timing = "timing" in args
	if timing: RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for mode in ["base","light","photo"]:
		if not args.is_empty() and not mode in args: continue
		if mode == "photo":
			world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
		else:
			world = preload("res://worlds/jing/jinglan.tscn").instantiate()
		world.headless = true
		world.light_test = mode=="light"
		root.add_child(world)
		world.set_physics_process(false)
		world.walker.hide()
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.overlay.hide()
		world.set_process(false)
		camera.current = true
		for request in SHOTS:
			if "quick" in args and not request[0] in ["quay","street","gate","tower","hills"]: continue
			await shoot(mode,request)
		world.queue_free()
		await process_frame
		await process_frame
	quit(faults)

func shoot(mode: String, row: Array) -> void:
	var site: Dictionary = world.atlas.sites[SITES[row[1]]]
	var eye: Vector3 = row[2]
	var focus: Vector3 = row[3]
	var p: Vector2 = site.pos + Vector2(eye.x,eye.z)
	world.active_site = SITES[row[1]]
	world.arriving = true
	world._rebase(p)
	var delta: Vector2 = site.pos-world.offset
	var anchor := Vector3(delta.x,world.atlas.site_y(site),delta.y)
	world.walker.position = anchor+eye
	world._plan(p)
	world._advance(30000000)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	camera.position = anchor + eye
	camera.look_at(anchor + focus)
	camera.fov = row[4]
	camera.current = true
	if world.daylight.period != row[5]:
		world.daylight.set_period(row[5])
		world.mist.set_period(row[5])
		world.district.set_period(row[5])
		world.realm.light_changed()
	for i in 17: await RenderingServer.frame_post_draw
	var id: String = row[0]+"_"+mode
	if timing:
		var frames := PackedFloat64Array()
		for i in 31:
			await RenderingServer.frame_post_draw
			frames.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		frames.sort()
		print(id," gpu_ms ",snappedf(frames[15],.01))
		return
	var err := root.get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR+id+".png"))
	if err or world.arriving: faults += 1
	print(id," ",error_string(err)," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" tris ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
