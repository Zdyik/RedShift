extends SceneTree
## Reproducible smoke test of travel, world streaming, navigation and physics.
## Run godot --headless --path game -s res://tests/jinglan.gd
const Atlas = preload("res://worlds/jing/atlas.gd")
const Bridge = preload("res://worlds/jing/bridge.gd")
var world
var faults := 0

func _initialize() -> void:
	run.call_deferred()

func check(success: bool, message: String) -> void:
	if success: return
	faults += 1
	printerr("FAIL ",message)

func run() -> void:
	if "photo" in OS.get_cmdline_user_args():
		world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
		check(world.photo,"Photographic scene selection")
	else:
		world = preload("res://worlds/jing/jinglan.tscn").instantiate()
		if "base" in OS.get_cmdline_user_args(): world.photo = false
	world.headless = true
	root.add_child(world)
	await settle()
	var args := OS.get_cmdline_user_args()
	check(world.photo == (not "base" in args),"Default environment selection")
	check(world.walker.first_person == (1.0 if "photo" in args else 0.0),"Entry camera")
	if world.photo:
		for kind in ["boulder_01","tree_stump_01","pine_roots_a","pine_roots_b","shale"]:
			check(world.district.geology.meshes.has(kind),"Missing landscape mesh " + kind)
	var map_relief: Texture2D = world.overlay.relief
	check(map_relief != null and world.overlay.relief_pending() == 0,"Map unavailable on arrival")
	var atlas: Atlas = world.atlas
	check(atlas.sites.size()==961,"Site count")
	check(Atlas.LIMIT * 2 / world.walker.run > 7200,"Crossing too short at full sprint")
	var unique := {}
	var variants := {}
	for k: Vector2i in atlas.sites:
		var site: Dictionary = atlas.sites[k]
		unique[site.title] = true
		if site.city < 0: variants[site.variant] = k
		var entry := Vector2(0,512 if site.city >= 0 else 58)
		check(is_equal_approx(atlas.sample(site.pos+entry).x,atlas.site_y(site)), "Unlevel spawn at " + site.title)
	check(unique.size()==atlas.sites.size(),"Duplicate place names")
	check(variants.size()==6,"Missing village variant")
	print("Sites ",unique.size()," routes ",atlas.routes.size()," sprint hours ",Atlas.LIMIT * 2 / world.walker.run / 3600)
	check_transect(atlas)
	await check_scenery()
	# Walk into the capital from outside the south gate and cross streaming seams.
	await run_north(14.0)
	check(world.at().y < 416.0,"Could not enter gate")
	check(world.walker.is_on_floor(),"Lost contact with paving")
	key_event(KEY_G)
	check(world.survey.current and world.overhead,"Survey camera did not engage")
	key_event(KEY_G)
	check(world.walker.cam.current,"Return to exploration camera")
	for i in 3:
		check_marker(KEY_1+i,atlas.sites[Atlas.CITIES[i]].pos)
	check_marker(KEY_4,atlas.sites[Atlas.CITIES[1]].pos+Vector2(0,Atlas.RIVER_Z))
	check_marker(KEY_5,atlas.sites[Atlas.CITIES[0]].pos+Vector2(118,201))
	for i in 3:
		var landing: Vector3 = world.realm.LANDINGS[i]
		check_marker(KEY_6+i,atlas.sites[Atlas.CITIES[i]].pos+Vector2(landing.x,landing.z))
	check_marker(KEY_9,atlas.sites[Atlas.PADDY].pos+Vector2(155,184))
	check_marker(KEY_0,atlas.sites[Atlas.TREE_SITE].pos+Atlas.TREE)
	key_event(KEY_M)
	await process_frame
	check(world.overlay.show_map,"Map did not open")
	check(world.overlay.relief == map_relief,"Map regenerated while exploring")
	# Point at the same village twice, including a wheel zoom around the cursor.
	var target: Vector2 = atlas.sites[Atlas.PADDY].pos
	var origin: Vector2 = world.at()
	var player: PlayerTP = world.walker
	map_click(world.overlay._project(target),MOUSE_BUTTON_WHEEL_UP)
	check(world.overlay.zoom > 1.,"Map did not zoom")
	map_click(world.overlay._project(target),MOUSE_BUTTON_LEFT)
	check(world.overlay.marker == target and not world.overlay.show_map,"Map did not set waypoint")
	key_event(KEY_M)
	await process_frame
	map_click(world.overlay._project(target),MOUSE_BUTTON_LEFT)
	check(not world.overlay.marker.is_finite() and not world.overlay.show_map,"Map did not clear waypoint")
	check(world.at() == origin and world.walker == player and not world.arriving and not world.overlay.loading,
			"Map changed player or loaded a new area")
	check(world.overlay._bearing(Vector2(1000,-1000)).begins_with("东北"),"Waypoint compass")
	print("Navigation: ten shortcuts and zoomed map toggled in place at ",origin)
	for i in [2,1]:
		world.visit(Atlas.CITIES[i])
		await settle()
		await run_north(8.5)
		var site: Dictionary = atlas.sites[Atlas.CITIES[i]]
		check(world.at().y < site.pos.y + 458.0,"Southern gate blocked at " + site.title)
	for key in [Atlas.CITIES[0],Atlas.CITIES[1]]:
		world.visit(key,true)
		await settle()
		var site: Dictionary = atlas.sites[key]
		var expected := atlas.site_y(site) + Bridge.rise(0.0)
		check(absf(expected-world.walker.position.y)<.05,"Bridge landing")
		world.walker.position.z += 73
		await settle()
		await run_north(20.0)
		check(world.at().y - site.pos.y < Atlas.RIVER_Z-71,"Bridge exit")
	for i in [0,0,0,1,2]:
		world.visit(Atlas.CITIES[i],false,true)
		await settle()
		await run_north(5.3)
		var local: Vector2 = world.at()-atlas.sites[Atlas.CITIES[i]].pos
		check(local.y < 164.0,"Precinct obstructed at " + Atlas.TITLES[i])
		if i < 2: check(world.walker.position.y > 5.2,"Failed to climb terraces or bridge")
	for key in [variants[1],Vector2i(-15,-15),Vector2i(15,15)]:
		world.visit(key)
		await settle()
		await run_north(9.0)
		check(world.at().y - atlas.sites[key].pos.y < 2,"Village road blocked")
		check(world.district.active.size()<1200 and world.ground.tiles.size()<350,"Streaming did not evict remote cells")
	# Rebase over a full 2 km section of the actual west-to-east highway,
	# testing the loaded mesh against the same atlas all the way.
	world.visit(Vector2i(2,0))
	await settle()
	var from: Vector2 = atlas.sites[Vector2i(2,0)].pos
	var line := PackedVector2Array()
	for path in atlas.routes:
		if path[0]==from and path[-1]==atlas.sites[Vector2i(3,0)].pos: line = path
	check(not line.is_empty(),"Missing east-west link")
	var changes := 0
	for j in range(1,line.size()):
		var length := line[j].distance_to(line[j-1])
		var n := ceili(length/46.)
		for i in n:
			var p := line[j-1].lerp(line[j],float(i)/n)
			var h := atlas.sample(p).x
			var prev: Vector2 = world.offset
			world.walker.position = Vector3(p.x-prev.x,h+.25,p.y-prev.y)
			world.walker.velocity = Vector3.ZERO
			world._physics_process(0.)
			if prev!=world.offset: changes+=1
			world._advance(1500000)
			await physics_frame
			var a := Vector3(p.x-world.offset.x,h+2,p.y-world.offset.y)
			var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,a-Vector3.UP*4,1,[world.walker.get_rid()]))
			check(not hit.is_empty(),"Gap at "+str(p))
			if hit: check(absf(hit.position.y-h)<.35,"Road obstacle at "+str(p))
	check(changes>0,"Never rebased")
	print("Origin changes ",changes,"  Final live land patches ",world.ground.tiles.size()," cells ",world.district.active.size())
	var edges := [Vector2i(-15,-15),Vector2i(15,15)]
	for k in edges:
		world.visit(k)
		await settle()
		var edge := Vector2(k.sign()) * Atlas.LIMIT
		var q: Vector2 = edge + Vector2(k.sign()) - world.offset
		world.walker.position = Vector3(q.x,20,q.y)
		world._physics_process(0.)
		check(world.at()==edge,"Map edge")
	print("Jinglan checks: ",faults," failures")
	quit(1 if faults else 0)

func key_event(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func map_click(point: Vector2, button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func check_marker(code: Key, expected: Vector2) -> void:
	var player: PlayerTP = world.walker
	var position: Vector3 = player.position
	var offset: Vector2 = world.offset
	var mode: String = world.mounts.mode
	key_event(code)
	check(world.overlay.marker == expected and not world.overlay.marker_name.is_empty(),"Waypoint "+str(code))
	check(not world.overlay.show_map and not world.arriving and not world.overlay.loading,"Waypoint loading "+str(code))
	key_event(code)
	check(not world.overlay.marker.is_finite(),"Waypoint cancel "+str(code))
	check(world.walker == player and player.position == position and world.offset == offset and
			world.mounts.mode == mode and not world.arriving,"Waypoint moved player in "+mode)

func check_scenery() -> void:
	var farms := 0
	var trees := 0
	for site in world.atlas.sites.values():
		if site.rice: farms += 1
		if site.sacred: trees += 1
	print("Terrace villages ",farms,"   Sacred groves ",trees)
	check(farms > 1,"Missing rice landscape")
	for i in 4:
		key_event(KEY_N)
		check(world.daylight.period == (i+1)%4,"Light preset")
	key_event(KEY_K)
	var length: float = world.skylife.line_length
	world.skylife.reel(1.)
	check(world.skylife.flying and world.skylife.line_length > length,"Kite launch")
	key_event(KEY_H)
	check(not world.skylife.flying and world.mounts.mode == "horse","Horse mount")
	check_marker(KEY_3,world.atlas.sites[Atlas.CITIES[2]].pos)
	await run_north(1.6)
	check(world.at().y < 499,"Horse movement")
	key_event(KEY_H)
	check(world.walker.cam.current and world.mounts.mode == "foot","Horse dismount")
	world.visit(Atlas.CITIES[1],true)
	await settle()
	key_event(KEY_B)
	check(world.mounts.mode == "boat","Launch beside bridge")
	check_marker(KEY_9,world.atlas.sites[Atlas.PADDY].pos+Vector2(155,184))
	await run_north(3.8)
	check(world.at().x < world.atlas.sites[Atlas.CITIES[1]].pos.x-5,"Navigate below arch")
	key_event(KEY_B)
	check(world.mounts.mode == "foot" and world.walker.position.y > 4,"Disembark onto bridge")
	for i in 4:
		world.visit(Atlas.CITIES[i] if i < 3 else Atlas.PADDY,false,false,6+i)
		await settle()
		var y: float = world.walker.position.y
		print("View ",i+6," ",world.at()," height ",y)
		check(not world._landmark().is_empty(),"Landmark title at "+str(i+6))
		if i < 3:
			var expected: float = world.atlas.site_y(world.atlas.sites[Atlas.CITIES[i]])+world.realm.LANDINGS[i].y
			check(absf(y-expected)<.17,"Scenic deck altitude")
		if i == 0:
			key_event(KEY_R)
			Input.action_press("jump")
			for j in 60: await physics_frame
			Input.action_release("jump")
			check(world.mounts.mode=="sword" and world.walker.position.y>y+10,"Sword ascent")
			key_event(KEY_M)
			var frozen: Vector3 = world.walker.position
			for j in 12: await physics_frame
			check(world.walker.position==frozen,"Map movement")
			check_marker(KEY_0,world.atlas.sites[Atlas.TREE_SITE].pos+Atlas.TREE)
			key_event(KEY_R)
			await settle()
			check(absf(world.walker.position.y-y)<.1,"Sword landing")
		if i == 1:
			key_event(KEY_B)
			check(world.mounts.mode == "boat","Launch from dock")
			key_event(KEY_N)
			key_event(KEY_N)
			check(world.realm.sites[Atlas.CITIES[1]].get_meta("lamps").visible,"Dock lamps")
			check(world.mounts._boat_finish.get_shader_parameter("lamplight") == 1.0,"Boat lamp at night")
			key_event(KEY_N)
			key_event(KEY_N)
			check(world.mounts._boat_finish.get_shader_parameter("lamplight") == 0.0,"Boat lamp at noon")
		if i == 3:
			var site: Dictionary = world.atlas.sites[Atlas.PADDY]
			check(world.atlas.field(site,world.at())>.9,"Terrace viewpoint in field")
	world.visit(Atlas.TREE_SITE,false,false,10)
	await settle()
	check(world.active_site==Atlas.TREE_SITE and world.realm.tree_kit.trunk!=null,"Wishing tree")
	world.visit(Atlas.CITIES[0])
	await settle()

func check_transect(atlas: Atlas) -> void:
	# Follow the roads through the 31 sites of the central row. Check the
	# terrain grade at two-metre intervals rather than timing a real-time run.
	var route := PackedVector2Array()
	var links := {}
	for segment in atlas.routes:
		if segment[-1].x - segment[0].x > Atlas.GRID * .5:
			links[segment[0]] = segment
	route.append(Vector2(-Atlas.LIMIT,atlas.sites[Vector2i(-15,0)].pos.y))
	for i in range(-15,15):
		var a: Vector2 = atlas.sites[Vector2i(i,0)].pos
		var b: Vector2 = atlas.sites[Vector2i(i+1,0)].pos
		check(links.has(a) and links[a][-1]==b,"Missing route at "+str(a))
		route.append_array(links[a])
	route.append(Vector2(Atlas.LIMIT,atlas.sites[Vector2i(15,0)].pos.y))
	var length := 0.0
	var grade := 0.0
	var last := atlas.sample(route[0]).x
	for j in range(1,route.size()):
		var d := route[j].distance_to(route[j-1])
		var n := ceili(d/2.)
		for i in range(1,n+1):
			var p := route[j-1].lerp(route[j],float(i)/n)
			var h := atlas.sample(p).x
			grade = maxf(grade,absf(h-last)/(d/n))
			length += Vector2(d/n,h-last).length()
			last = h
	print("Central transect ",length," m, maximum grade ",rad_to_deg(atan(grade))," degrees")
	check(length > 64000 and atan(grade) < world.walker.floor_max_angle,"Road length or grade")

func settle() -> void:
	world._advance(15000000)
	for i in 42: await physics_frame
	check(not world.arriving,"World loading did not complete")
	check(world.walker.is_on_floor(),"No floor at arrival "+str(world.at()))

func run_north(seconds: float) -> void:
	var start: Vector2 = world.at()
	Input.action_press("f")
	Input.action_press("sprint")
	for i in roundi(seconds*Engine.physics_ticks_per_second): await physics_frame
	Input.action_release("f")
	Input.action_release("sprint")
	print("Run ",start," to ",world.at()," y ",world.walker.position.y)
