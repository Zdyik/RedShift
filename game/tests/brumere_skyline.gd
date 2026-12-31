extends SceneTree
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/brumere_skyline.gd -- tag=after
const Audit = preload("res://tests/skyline_audit.gd")
const Atlas = preload("res://worlds/brumere/atlas.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(80641)
	var world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = 0
	root.add_child(world)
	for i in 900:
		if not world.arriving: break
		await process_frame
	if world.arriving:
		printerr("Brumere skyline fixture did not finish streaming")
		quit(1)
		return
	for i in 15: await physics_frame
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	var lens := Camera3D.new()
	lens.near = .12
	lens.far = 4500.
	root.add_child(lens)
	lens.current = true
	var site: Vector2 = Atlas.CITIES[0]
	var centre: Vector2 = site-world.offset
	var pin := Vector3(centre.x,world.atlas.grade(site.y),centre.y)
	var town := "town" in OS.get_cmdline_user_args()
	var shots := [
		["clock",Vector3(12,2,94),Vector3(0,18,-7),54.,false],
		["avenue",Vector3(39.5,2.1,88),Vector3(40,6,38),58.,true],
		["terrace",Vector3(79,48,215),Vector3(-32,16,-23),36.,true],
		["roofs",Vector3(196,142,235),Vector3(-80,4,-138),49.,true]
	]
	if town:
		shots.append_array([
			["casement",Vector3(30,10,95),Vector3(50,11,95),46.,false],
			["arcade",Vector3(34,3,110),Vector3(51,11,69),57.,true],
			["court",Vector3(33,19,148),Vector3(69,9,90),33.,true],
			["tenement",Vector3(39,10,48),Vector3(57,11,58),43.,false],
			["docks",Vector3(95,54,196),Vector3(-146,12,-94),15.,true]
		])
	var slide:="slide" in OS.get_cmdline_user_args()
	if "horizon" in OS.get_cmdline_user_args():
		shots.append_array([
			["optic",Vector3(79,48,215),Vector3(0,31,-7),12.,true],
			["spire",Vector3(196,142,235),Vector3(0,36,-7),8.,true]])
	if slide: shots=[["window",Vector3(38,10.25,94.),Vector3(46,10.,94.),39.,false]]
	for shot in shots:
		lens.position = pin+shot[1]
		lens.look_at(pin+shot[2])
		lens.fov = shot[3]
		if slide: await Audit.slide(root,lens,"brumere",pin+shot[2],Vector3.BACK*4.25)
		else: await Audit.take(root,lens,"town_brumere" if town else "brumere",shot[0],shot[4])
	world.queue_free()
	lens.queue_free()
	for i in 10: await process_frame
	quit()
