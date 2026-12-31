extends "res://tests/brumere_nature.gd"
## One live Brumere scene at a time. The parent fixture releases the loaded
## sector before starting the next one. No custom light or post-processing.
## godot --path game --resolution 1280x720 --fixed-fps 60 --disable-vsync -s res://tests/audit_brumere.gd
const WINDOWS = preload("res://tests/brumere_trim.gd")
const COAST = preload("res://tests/brumere_edges.gd")
var recorded := {}

func run() -> void:
	seed(80641)
	output_dir = "res://../qa/evidence/sweep/brumere/"
	if "ad" in OS.get_cmdline_user_args():output_dir=output_dir.replace("/sweep/","/ad/")
	if "bc" in OS.get_cmdline_user_args():output_dir=output_dir.replace("/sweep/","/bc/")
	var eg:="eg" in OS.get_cmdline_user_args()
	if eg:
		var phase:="before/" if "before" in OS.get_cmdline_user_args() else ""
		output_dir="res://../qa/evidence/eg/"+phase+"brumere/"
	if not RenderingServer.get_rendering_device() or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir)) != OK:
		push_error("GPU and writable Brumere screenshot folder required")
		lens.free()
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near = .045
	lens.far = 4500.
	root.add_child(lens)
	for id in Atlas.NAMES.size():
		if eg and id>=Atlas.CITIES.size():break
		await site(id)
		if not world or world.arriving:
			push_error("Failed to stream stop %d" % id)
			quit(1)
			return
		if eg:
			await photo("canopy",Vector3(17.71,1.63,7.8),Vector3(2.,3.2,-5.),41.)
			await photo("platform",Vector3(19,2,6.6),Vector3(1,2.9,2.4),60.)
			await photo("dispatch",Vector3(17.6,1.93,-5.47),Vector3(12.16,1.63,-9.58),64.)
		elif id < Atlas.CITIES.size():
			await town(id)
		else:
			match id:
				5: await viaduct()
				6: await junction()
				7: await highlands()
				8: await bay()
	world.free()
	lens.free()
	await process_frame
	print("BRUMERE SWEEP ",recorded.size()," frames, ",failures," failures")
	quit(1 if failures else 0)

func grab(label: String, _target_m := 0.) -> void:
	lens.reset_physics_interpolation()
	for frame in 8:
		await RenderingServer.frame_post_draw
	save_frame(label)

func save_frame(label: String) -> void:
	if label == "loading": return
	var key := "%02d_%s_%s" % [world.stop, Atlas.NAMES[world.stop].to_lower().replace(" ","_"), label]
	if recorded.has(key) or root.get_camera_3d()!=lens:
		push_error("Invalid or duplicate capture "+key)
		failures += 1
		return
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_jpg(ProjectSettings.globalize_path(output_dir+key+".jpg"),.94) != OK:
		push_error("Could not write "+key)
		failures += 1
		return
	recorded[key] = true
	print("BRUMERE ",recorded.size()," ",key)

func town(id: int) -> void:
	# Common camera axes let the five architectural styles be compared.
	await photo("landmark",Vector3(31,37,81),Vector3(0,30,-1),54.)
	await photo("station",Vector3(0.,1.76,69.2),Vector3(-1.9,15.68,15.6),48.)
	await photo("houses",Vector3(-40.,2.,98.),Vector3(-54.,11,61.),59.)
	await photo("avenue",Vector3(39.5,2.1,88),Vector3(39.5,7,38),58.)
	await photo("roofs",Vector3(46,41,93),Vector3(80,13,25),55.)
	await photo("plaza",Vector3(-18,4.5,49),Vector3(0,8,23),65.)
	await photo("canopy",Vector3(17.71,1.63,7.8),Vector3(2.,3.2,-5.),41.)
	await photo("platform",Vector3(19,2,6.6),Vector3(1,2.9,2.4),60.)
	for view in WINDOWS.SHOTS:
		if view[0]==id: await photo("window_"+view[1],view[2],view[3],view[4])
	match id:
		0: await belford()
		1: await photo("pressure",Vector3(5.32,1.76,54.14),Vector3(7.11,1.85,53.21),49.)
		2: await photo("tea_wide",Vector3(-23.44,1.78,94.10),Vector3(-23.07,1.715,95.92),54.)
		3: await photo("cases_wide",Vector3(14.72,1.85,-7.62),Vector3(14,1.24,-9.59),51.)
		4: await photo("post_wide",Vector3(22.45,1.77,60.91),Vector3(23,1.735,59.05),51.)
	# As in brumere_streetlife, stream the opposite approach at full detail.
	world.walker.position += Vector3(38.,0.,-143.)
	world._plan(world.at())
	for step in 300:
		if world._jobs_left()==0: break
		world._stream(24000)
		await process_frame
	if world._jobs_left()!=0:
		push_warning("Unfinished north approach at "+Atlas.NAMES[id])
		failures += 1
	await photo("north_street",Vector3(38.,1.62,-58.),Vector3(42,7.3,-98.),54.)

func belford() -> void:
	await photo("city",Vector3(196,142,235),Vector3(-80,4,-138),59.)
	await photo("crossroad",Vector3(48,1.62,113),Vector3(40,4,82),65.)
	await photo("clock",Vector3(9.,34.,18.),Vector3(0,40.,-14.),35.)
	await photo("waiting",Vector3(-26.52,1.36,60.86),Vector3(-29.68,1.67,66.),42.)
	await photo("forecourt",Vector3(-21.45,1.59,70.41),Vector3(-15.17,2.1,61.3),51.)
	await photo("parcels",Vector3(-16.82,1.33,69.78),Vector3(-18.24,.88,67.3),43.)
	await photo("cobbles",Vector3(40.5,1.15,92.63),Vector3(40.64,.3,89.5),51.)
	await photo("ironwork",Vector3(40.35,1.04,89.65),Vector3(40.5,.01,88.6),48.)
	await photo("booking_wide",Vector3(-22.42,1.79,60.93),Vector3(-23,1.755,59.09),51.)
	await photo("driver_wide",Vector3(-28.83,2.08,65.03),Vector3(-29.92,1.66,64.19),48.)
	await photo("cargo",Vector3(28.05,1.75,86.4),Vector3(29.87,1.45,86.92),54.)
	await photo("boiler",Vector3(-28.98,1.82,69.54),Vector3(-30,1.57,67.91),48.)
	await photo("paving",Vector3(2.4,1.67,69.7),Vector3(-.1,.06,65.5),53.)
	await photo("teashop",Vector3(47.97,1.6,95.28),Vector3(49.78,1.36,94.81),49.)
	await photo("pendulum",Vector3(-32.40,1.55,141.24),Vector3(-30.24,1.36,140.56),49.)
	await photo("ironmonger",Vector3(-48.42,1.55,100.92),Vector3(-50.52,1.34,101.45),48.)
	await photo("apothecary",Vector3(59.48,1.55,32.37),Vector3(59.15,1.37,30.47),48.)
	await photo("books",Vector3(112.66,1.5,100.95),Vector3(111.0,1.36,101.38),51.)
	await photo("telegraph",Vector3(31.98,1.57,143.34),Vector3(30.22,1.32,143.78),50.)
	await photo("hardware",Vector3(47.12,1.7,97.80),Vector3(49.93,1.54,98.09),62.)
	await photo("drain",Vector3(10.75,1.52,78.98),Vector3(12.02,.12,77.4),48.)
	await photo("awning",Vector3(44.4,4.6,98.67),Vector3(48.9,2.64,97.84),43.)
	await photo("bill",Vector3(-7.42,1.7,64.3),Vector3(-9.32,1.68,61.4),47.)
	await photo("platform_ad",Vector3(-12.6,2.32,5.45),Vector3(-14.,3.49,10.7),56.)
	await photo("track",Vector3(15.59,.61,.7),Vector3(16.43,.125,1.78),47.)
	await photo("fastener",Vector3(15.33,.55,1.03),Vector3(15.98,.143,1.63),44.)
	await photo("bench_foot",Vector3(26.5,.52,51.22),Vector3(26.98,.2,49.93),43.)
	await photo("tyre",Vector3(-28.72,.46,64.16),Vector3(-29.94,.19,64.87),44.)
	world.traffic.chainage[0] = world.atlas.closest(Vector2.ZERO).y + 6.
	await photo("arriving_train",Vector3(19,2,6.6),Vector3(1,2.9,2.4),60.)

func viaduct() -> void:
	await photo("gorge",Vector3(-80,12,146),Vector3(0,-12,0),59.)
	lens.fov = 62.
	await look("reservoir",Vector2(86.,-72.),7.,Vector2(-.71,-1.),-.12)
	await look("bridge",Vector2(-98.,81.),14.,Vector2(.28,-1.),.18)
	world.traffic.chainage[0] = world.atlas.closest(world.atlas.stops[5]).y
	await photo("express",Vector3(14,3.7,14),Vector3(0,2.4,2.4),56.)
	# The cab, on the same running engine, uses the optics test's camera.
	world.traffic.chainage[0] = world.atlas.closest(world.atlas.stops[5]).y
	world.traffic.advance(world.at(),0.)
	world.set_process(false)
	var engine: Transform3D = world.traffic.fleet[0].cars[0].global_transform
	lens.look_at_from_position(engine*Vector3(4.14,1.90,-4.7),engine*Vector3(1.14,2.5,-3.89))
	lens.fov = 48.
	world.fixtures.tick_scene(world,lens,.3,world.sky.quality)
	await grab("footplate")
	await photo("trolley",Vector3(5.,4.8,19.),Vector3(1.,.55,4.),53.)

func junction() -> void:
	await photo("switchboard",Vector3(37.37,1.86,2.86),Vector3(35.65,1.28,5.46),49.)
	await photo("lever",Vector3(36.12,1.48,4.44),Vector3(35.66,1.23,5.32),42.)
	lens.fov = 62.
	await look("signal",Vector2(-8.,2.),1.65,Vector2(1.,-.07),-.07)
	await look("hedge",Vector2(-13.,15.),1.56,Vector2(-1,.34),-.22)
	await look("copse",Vector2(-29.,64.),1.64,Vector2(.88,.44),-.11)
	await look("bank",Vector2(-26.,64.),.61,Vector2(1.,-.55),-.47)
	await look("heath",Vector2(-67.,38.),3.8,Vector2(-.81,-.7),-.12)
	await look("meadow",Vector2(-5.,13.),.85,Vector2(8.,6.),-.066)
	await inspect("roots",world.ground.outcrops.mesh("roots",0,0),Vector2(1.16,1.67),1.14,-.42)
	await inspect("scree",world.ground.outcrops.mesh("chips",1,0),Vector2(.46,.44),1.63,-3.4)
	await inspect("boulder",world.ground.outcrops.mesh("stone",0,0),Vector2(2.4,2.9),1.53,-.23)
	await inspect("deadwood",world.ground.outcrops.mesh("log",0,0),Vector2(1.3,1.82),1.22,-.48)
	await inspect("pine",world.ground.flora.mesh("pine",0,0),Vector2(3.,9.),1.65,.52)

func highlands() -> void:
	await photo("sleepers",Vector3(-1.48,1.08,1.17),Vector3(.36,.13,-1.),54.)
	var route: PackedVector2Array = world.atlas.routes[3]
	var forward := (route[(route.size()>>1)+1]-station).normalized()
	var side := Vector2(-forward.y,forward.x)
	lens.fov = 62.
	await look("cutting",side*1.9,2.4,forward+side*.19,-.11)
	await look("verge",side*6.3,1.36,forward+side*.48,-.49)
	await look("needle",side*24.+forward*4.,1.59,side+forward*.62,.06)
	await look("wood",side*51.+forward*19.,1.62,forward-side*.25,-.12)
	await look("floor",side*51.+forward*19.,.83,forward-side*.25,-.8)
	await look("ridge",side*66.,37.,side,-.21)
	await look("basin",-side*90.,53.,-side,-.19)
	await look("summit",side*6.,164.,Vector2(1,-1),-.38)
	await look("cliff",side*111.+forward*13.,21.,side,.112)
	await look("pass",side*69.-forward*66.,3.1,side-forward*.93,.12)
	# Matched aerial terrain views from brumere_forest_review.gd.
	await panorama("viaduct_long",Vector2(125.,167.),166.,36.,52.)
	await panorama("viaduct_grass",Vector2(36.,-42.),30.,6.,60.)

func panorama(label: String,delta: Vector2,h: float,target: float,fov: float) -> void:
	var p: Vector2 = station-world.offset
	var pos := Vector3(p.x+delta.x,world.atlas.sample(station+delta).x+h,p.y+delta.y)
	lens.look_at_from_position(pos,Vector3(p.x,world.atlas.sample(station).x+target,p.y))
	lens.fov = fov
	await grab(label)

func bay() -> void:
	await photo("quayside",Vector3(-3.6,1.68,21.),Vector3(.3,13.,107.),38.)
	await photo("timber",Vector3(-3.43,1.51,25.),Vector3(-2.84,.04,26.33),50.)
	await photo("dockside",Vector3(2.24,1.96,69.65),Vector3(3.72,1.56,71.56),49.)
	await photo("beacon",Vector3(-48,12,58),Vector3(0,17,113),57.)
	await photo("wild_8",Vector3(138,124,195),Vector3(0,2,-12),56.)
	await photo("ledger",Vector3(-1.98,2.20,31.19),Vector3(-3.77,1.44,31.68),45.)
	await photo("hawser",Vector3(.41,1.88,71.53),Vector3(3.42,1.04,73.23),54.)
	await photo("inlet",Vector3(4.5,1.7,32.),Vector3(5.5,-3.9,39.),58.)
	await photo("tideline",Vector3(8.2,-2.53,32.2),Vector3(4.61,-3.76,36.),54.)
	lens.fov = 62.
	await look("shore",Vector2(54.,-4.),1.61,Vector2(.87,.4),-.18)
	await look("willows",Vector2(-73.,-49.),1.66,Vector2(-.66,.48),-.03)
	await look("reedbed",Vector2(-52.,29.),3.65,Vector2(.94,-.18),-.24)
	var local: Vector2 = Atlas.PIER-world.offset
	var origin := Vector3(local.x,0.,local.y)
	for label: String in COAST.VIEWS:
		var view: Array = COAST.VIEWS[label]
		lens.look_at_from_position(origin+view[0],origin+view[1])
		lens.fov = view[2]
		await grab("water_"+label)
