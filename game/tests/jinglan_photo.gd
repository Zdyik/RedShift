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
const SITES = [Atlas.CITIES[0],Atlas.CITIES[1],Atlas.CITIES[2],Vector2i(-11,-5),Atlas.PADDY,Atlas.TREE_SITE]
const DETAILS := [
	["porcelain",1,Vector3(109.6,1.53,612.2),Vector3(110.2,1.17,610.36),45.,0],
	["teahouse",1,Vector3(76.8,1.57,612.94),Vector3(77.26,1.15,611.3),42.,0],
	["fish",1,Vector3(95.49,1.63,613.84),Vector3(94.3,1.17,612.25),44.,0],
	["tea_late",1,Vector3(76.8,1.57,612.94),Vector3(77.26,1.15,611.3),42.,2],
	["mooring",1,Vector3(101.1,-1.77,646.84),Vector3(106.4,-3.,643.51),54.,0],
	["tiled_eave",0,Vector3(12.8,10.78,477.4),Vector3(7,10.1,473.76),46.,0],
	["shop",0,Vector3(-12.96,1.48,389.13),Vector3(-16.72,2.13,390),58.,0],
	["storefront",0,Vector3(-10.34,1.39,407.05),Vector3(-12.32,1.28,404.38),52.,2],
	["wish",5,Vector3(-141,2.3,151),Vector3(-134,5.9,138),66.,0],
	["bordergate",2,Vector3(0,2,508),Vector3(0,10,468),55.,0],
	["canopy",0,Vector3(8.74,1.24,526),Vector3(15,2.8,540),52.,0],
	["watergate",1,Vector3(0,2,508),Vector3(0,10,468),55.,1],
	["boulder",0,Vector3(9.64,1.08,837.14),Vector3(11.38,.61,834.36),53.,0],
	["stump",0,Vector3(4.23,1.04,883.72),Vector3(3.54,.18,882.12),46.,0],
	["track",0,Vector3(0,1.22,820),Vector3(4.95,.9,850),62.,0],
	["roots",0,Vector3(43.75,1.62,918.03),Vector3(44.12,.69,916.26),50.,0],
	["boat",1,Vector3(102.76,-1.78,642.),Vector3(106.94,-3.49,640.2),49.,0],
	["steps",0,Vector3(122,1.12,174),Vector3(118,1.4,164),57.,0],
]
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
		world.photo = mode=="photo"
		world.light_test = mode=="light"
		root.add_child(world)
		world.set_physics_process(false)
		world.walker.hide()
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.overlay.hide()
		world.set_process(false)
		camera.current = true
		for request in (DETAILS if "details" in args else SHOTS):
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
