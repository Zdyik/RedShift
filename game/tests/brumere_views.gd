extends SceneTree
## With a rendering device, archive unmodified frames outside res://.
const Atlas = preload("res://worlds/brumere/atlas.gd")
const ARCHIVE := "res://../qa/evidence/brumere/"
var audit_forms := "form" in OS.get_cmdline_user_args()
var output_dir := ARCHIVE + ("form/after/" if audit_forms else
	("craft/" if "craft" in OS.get_cmdline_user_args() else
	("streetlife/" if "streetlife" in OS.get_cmdline_user_args() else
	("camera/" if "camera" in OS.get_cmdline_user_args() else ""))))
var depth := preload("brumere_depth.gd").new() if audit_forms else null
var world
var lens := Camera3D.new()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .12
	root.add_child(lens)
	await start_fixture(0)
	await grab("arrival")
	world._toggle_map()
	world.overlay.mark(1)
	await grab("rail_map")
	world._toggle_map()
	await grab("waypoint")
	world.overlay.mark(1)
	await photo("tower",Vector3(12,2,94),Vector3(0,18,-7),54.)
	await photo("avenue",Vector3(39.5,2.1,88),Vector3(40,6,38),58.)
	await photo("city",Vector3(196,142,235),Vector3(-80,4,-138),59.)
	await photo("plaza",Vector3(-25,5,51),Vector3(0,8,23),65.)
	await photo("cab",Vector3(-25.6,1.78,61.1),Vector3(-30,1.48,66),52.)
	await photo("bill",Vector3(-7.42,1.7,64.3),Vector3(-9.32,1.78,61.4),50.)
	await photo("crossroad",Vector3(48,1.62,113),Vector3(40,4,82),65.)
	world.traffic.chainage[0] = world.atlas.closest(Vector2.ZERO).y + 6.
	await photo("platform",Vector3(19,2,6.6),Vector3(1,2.9,2.4),60.)
	await start_fixture(5)
	await grab("viaduct")
	await photo("gorge",Vector3(-80,12,146),Vector3(0,-12,0),59.)
	world.traffic.chainage[0] = world.atlas.closest(world.atlas.stops[5]).y
	await photo("express",Vector3(14,3.7,14),Vector3(0,2.4,2.4),56.)
	if "quick" in OS.get_cmdline_user_args():
		quit()
		return
	for i in [1,2,3,4,6,7,8]:
		await start_fixture(i)
		await grab("arrival_%d"%i)
		if i==8:
			await photo("beacon",Vector3(-48,12,58),Vector3(0,17,113),57.)
		if i<5:
			await photo("landmark_%d"%i,Vector3(31,37,81),Vector3(0,30,-1),54.)
			await photo("street_%d"%i,Vector3(-39,2.1,96),Vector3(-39,7,55),60.)
		else:
			await photo("wild_%d"%i,Vector3(138,124,195),Vector3(0,2,-12),56.)
	quit()

func start_fixture(id: int) -> void:
	var start := Time.get_ticks_msec()
	if world: world.free()
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = id
	root.add_child(world)
	await RenderingServer.frame_post_draw
	if id==0 and world.arriving: save_frame("loading")
	for i in 900:
		if not world.arriving: break
		await process_frame
	if world.arriving:
		printerr("Loading timed out at ",id)
		quit(1)
		return
	for j in 15: await physics_frame
	print("Loaded ",id," in ",Time.get_ticks_msec()-start," ms ",world.at()," y ",world.walker.position.y)

func photo(label: String, eye: Vector3, focus: Vector3, fov: float) -> void:
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	var site: Vector2 = Atlas.CITIES[world.stop] if world.stop<5 else world.atlas.stops[world.stop]
	var pos: Vector2 = site-world.offset
	var pin := Vector3(pos.x,world.atlas.grade(site.y) if world.stop!=8 else world.walker.position.y,pos.y)
	if world.stop==5: pin.z -= 5.
	lens.position = pin+eye
	lens.look_at(pin+focus)
	lens.fov = fov
	lens.current = true
	await grab(label,eye.distance_to(focus))

func grab(label: String, target_m := 0.) -> void:
	var measure := audit_forms and target_m>0.
	if measure and not lens.compositor:
		lens.compositor = Compositor.new()
		lens.compositor.compositor_effects = [depth]
	for i in 12:
		if measure and i==11:
			depth.result = null
			depth.clip = Vector2(lens.near,lens.far)
		await RenderingServer.frame_post_draw
	save_frame(label)
	if measure:
		var path := ProjectSettings.globalize_path(ARCHIVE+"form/depth/")
		DirAccess.make_dir_recursive_absolute(path)
		if not depth.result or depth.result.save_png(path+label+".png")!=OK:
			printerr("Missing depth ",label)
			quit(1)
			return
		var info := FileAccess.open(path+label+".json",FileAccess.WRITE)
		info.store_string(JSON.stringify({"target_m":target_m,"fov":lens.fov,"site":world.stop,"unit_m":.25}))

func save_frame(label: String) -> void:
	var err := root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output_dir+label+".png"))
	print(label," ",error_string(err)," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" tris ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
