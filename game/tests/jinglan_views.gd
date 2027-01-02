extends SceneTree
## Run with a Forward+ rendering device. Saves lossless evidence outside res://.
const Atlas = preload("res://worlds/jing/atlas.gd")
const SKY_DECK := preload("res://worlds/jing/taixu_heights.gd").DECK.y
const DIR := "res://../qa/evidence/jing/"
var world
var camera: Camera3D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	world = preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.headless = true
	root.add_child(world)
	await loaded()
	await snap("gate")
	world._toggle_map()
	await snap("chart")
	for i in 2:
		var scroll := InputEventMouseButton.new()
		scroll.position = world.overlay.paper.get_center()
		scroll.button_index = MOUSE_BUTTON_WHEEL_UP
		scroll.pressed = true
		world.overlay._gui_input(scroll)
	await snap("chart_detail")
	world._toggle_map()
	camera = Camera3D.new()
	camera.far = 5100
	camera.near = .1
	root.add_child(camera)
	world.overlay.hide()
	press(KEY_K)
	await snap("kite")
	press(KEY_H)
	await snap("rider")
	press(KEY_H)
	await shot("sanctuary",Vector3(-173,SKY_DECK+32,411),Vector3(-105,SKY_DECK+27,294),55)
	press(KEY_N)
	await shot("sunset",Vector3(51,30,566),Vector3(-68,43,348),60)
	press(KEY_N)
	await shot("lanterns",Vector3(-24,11,531),Vector3(6,53,369),66)
	await shot("market_night",Vector3(1,2.25,405),Vector3(-6,4.3,378),64)
	press(KEY_N)
	await shot("morning",Vector3(-133,SKY_DECK+25,415),Vector3(-100,SKY_DECK+28,294),57)
	press(KEY_N)
	await shot("street",Vector3(-5,2,409),Vector3(-12,4.3,382),63)
	await shot("capital",Vector3(211,170,751),Vector3(-44,0,277),53)
	await shot("court",Vector3(8.5,2,369),Vector3(19,3,348),65)
	world.visit(Atlas.CITIES[0],false,false,6)
	await loaded()
	world.overlay.hide()
	await snap("shrine_gate")
	press(KEY_R)
	await snap("blade")
	world.visit(Atlas.CITIES[1],true)
	await loaded()
	world.overlay.hide()
	press(KEY_B)
	await snap("skiff")
	press(KEY_B)
	await shot("crossing",Vector3(43,10,703),Vector3(-8,4,644),67)
	await shot("river",Vector3(1,4.2,673),Vector3(0,13,481),54)
	await shot("ferry",Vector3(14,0.3,641),Vector3(25,-3,634),56)
	await shot("willow",Vector3(-203,78,762),Vector3(47,0,533),57)
	world.visit(Atlas.CITIES[1],false,false,7)
	await loaded()
	await shot("quay",Vector3(68,28,675),Vector3(128,2,598),60)
	await shot("quay_river",Vector3(92,1,650),Vector3(126,3,609),60)
	await shot("quay_walk",Vector3(92,1.8,617),Vector3(133,3.1,613),66)
	press(KEY_N)
	press(KEY_N)
	await shot("quay_night",Vector3(162,4,649),Vector3(121,4,606),63)
	press(KEY_N)
	press(KEY_N)
	world.visit(Atlas.CITIES[2])
	await loaded()
	await shot("pass",Vector3(-38,8,552),Vector3(3,14,458),59)
	await shot("citadel",Vector3(-375,173,722),Vector3(-105,30,230),60)
	world.visit(Atlas.CITIES[2],false,false,8)
	await loaded()
	world.overlay.hide()
	await snap("cliff_walk")
	await shot("cliff",Vector3(592,150,493),Vector3(724,115,226),56)
	world.visit(Atlas.PADDY,false,false,9)
	await loaded()
	world.overlay.hide()
	await snap("golden")
	await shot("terrace",Vector3(259,93,265),Vector3(46,0,58),58)
	world.visit(Atlas.TREE_SITE,false,false,10)
	await loaded()
	world.overlay.hide()
	await snap("grove")
	press(KEY_N)
	await shot("bloom",Vector3(-170,19,190),Vector3(-132,15,138),53)
	press(KEY_N)
	await shot("wishes",Vector3(-130,2,158),Vector3(-134,10,138),72)
	press(KEY_N)
	press(KEY_N)
	for i in 3:
		world.visit(Atlas.CITIES[i],false,true)
		await loaded()
		await shot("ward_%d" % i,Vector3(159,45,220),Vector3(118,5,152),63)
		await shot("lane_%d" % i,Vector3(118,2.1,183),Vector3(118,8 if i == 0 else 3,148),72)
	for k in [Vector2i(1,0),Vector2i(10,4),Vector2i(-11,-5)]:
		world.visit(k)
		await loaded()
		await shot("village_%d" % world.atlas.sites[k].style,Vector3(-53,23,86),Vector3(0,1,0),60)
		await shot("hills_%d" % world.atlas.sites[k].style,Vector3(-310,154,334),Vector3(0,0,-60),70)
	quit()

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	world._input(event)

func loaded() -> void:
	var now := Time.get_ticks_msec()
	while world.arriving: await process_frame
	for i in 20: await physics_frame
	print("Loaded in ",Time.get_ticks_msec()-now," ms, ",world.at()," y=",world.walker.position.y)

func shot(label: String, eye: Vector3, focus: Vector3, fov: float) -> void:
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	var site: Dictionary = world.atlas.sites[world.active_site]
	var p: Vector2 = site.pos - world.offset
	var anchor := Vector3(p.x,world.atlas.site_y(site),p.y)
	camera.position = anchor + eye
	camera.look_at(anchor + focus)
	camera.fov = fov
	camera.current = true
	await snap(label)

func snap(label: String) -> void:
	for i in 12: await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR+label+".png"))
	print(label," ",error_string(err)," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" tris ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
