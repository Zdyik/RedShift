extends SceneTree
## godot --headless --path game --fixed-fps 60 --script res://tests/vesper_city.gd
const Plan = preload("res://scripts/vesper/plan.gd")
var world
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok: return
	printerr("FAIL ",what)
	failed = true

func _settle() -> void:
	for tick in 500:
		await process_frame
		if not world.loading and world.jobs.is_empty(): break
	check(not world.loading and world.jobs.is_empty(), "stream queue drained")
	for i in 14: await physics_frame

func _key(k: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = k
	event.pressed = true
	world._input(event)

func _click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = world.hud.corner + point * world.hud.zoom
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	world._input(event)

func _check_marker(expected: int, position: Vector3, blocks: Dictionary) -> void:
	check(world.hud.waypoint == expected and not world.hud.open, "waypoint %d, map closed" % expected)
	check(world.player.control and world.player.cam.current, "street controls restored")
	check(not world.loading and world.jobs.is_empty() and world.hud.level >= 1., "no waypoint transfer")
	check(world.center == Plan.STOPS[0] and world.origin == Plan.STOPS[0] and world.hud.district == 0,
		"waypoint keeps district and render origin")
	check(world.player.position.distance_to(position) < .02, "waypoint keeps player in place")
	check(world.blocks == blocks, "waypoint keeps the same streamed nodes")

func _waypoints() -> void:
	var position: Vector3 = world.player.position
	var blocks: Dictionary = world.blocks.duplicate()
	_key(KEY_7)
	check(world.hud.interchange and world.hud._target()==Vector2(214.,213.),"interchange compass")
	_key(KEY_7)
	_check_marker(-1,position,blocks)
	check(world.hud.waypoint == -1, "start without a waypoint")
	for i in Plan.STOPS.size():
		_key(KEY_M)
		check(world.hud.open and not world.player.control, "map opens")
		_key(KEY_1+i)
		check(world.hud.open and world.hud.selected == i and world.hud.waypoint == -1,
			"number previews district %d" % i)
		_key(KEY_ENTER)
		_check_marker(i,position,blocks)
		_key(KEY_M)
		_key(KEY_1+i)
		_key(KEY_ENTER)
		_check_marker(-1,position,blocks)
		_key(KEY_1+i)
		_check_marker(i,position,blocks)
		_key(KEY_1+i)
		_check_marker(-1,position,blocks)
		_key(KEY_M)
		await process_frame
		_click(world.hud._section(i).get_center())
		_check_marker(i,position,blocks)
		_key(KEY_M)
		await process_frame
		_click(world.hud._pin(i))
		_check_marker(-1,position,blocks)
	# A different shortcut replaces the active marker in one press.
	_key(KEY_2)
	_key(KEY_5)
	await process_frame
	_check_marker(4,position,blocks)
	_key(KEY_5)
	_check_marker(-1,position,blocks)

func _stream_turnaround() -> void:
	# Begin a near block upgrade, then turn around before its final frontage.
	var start: Vector2i = world.center
	var cell := start + Vector2i.UP * 3
	var old: Node3D = world.blocks[cell]
	world._schedule(start + Vector2i.UP)
	check(world.jobs.has(cell) and old.get_meta("lod") == 1,"new near row queued")
	for i in 3:
		var partial: Node3D = world.street.stream(cell,0,world.transit)
		check(partial == null and world.blocks[cell] == old,"keep old block until complete")
		if partial: partial.free()
	var draft: Node3D = world.street.pending.root
	world._schedule(start)
	check(not is_instance_valid(draft) and world.blocks[cell] == old,"release abandoned near block")
	await _settle()

func _check_storefronts() -> void:
	check(world.street.sign_center==world.center,"reflection data follows the active block")
	check(world.street.sign_origin==world.origin,"reflections use current world origin")
	for z in 5:
		for x in 5:
			var absolute:Vector2i=world.center+Vector2i(x-2,z-2)
			var node:Node3D=world.blocks.get(absolute)
			var page:Image=world.street.reflection_map.get_region(Rect2i(0,(z*5+x)*8,384,8))
			if node and node.has_meta("frontages"):
				var actual:Image=node.get_meta("frontages")
				check(page.get_data()==actual.get_data(),"reflection page "+str(absolute))
			else:
				check(not page.get_used_rect().has_area(),"empty reflection page "+str(absolute))
	var facade_count := 0
	for y in 3:
		for x in 3:
			var cell: Vector2i = world.center+Vector2i(x-1,y-1)
			var block: Node3D = world.blocks[cell]
			var strip: Image = world.street.sign_map.get_region(Rect2i(0,(3*y+x)*8,384,8))
			if Plan.square(cell):
				check(strip.get_used_rect().size==Vector2i.ZERO,"no ghost signs in the plaza")
			else:
				var source: Image = block.get_meta("frontages")
				check(source.get_data()==strip.get_data(),"reflections match live storefronts %s"%cell)
				if not strip.get_used_rect().has_area(): continue
				facade_count += 1
	check(facade_count>0,"storefront map contains illuminated bays")

func _check_profiles() -> void:
	var profile := preload("res://scripts/vesper/batch.gd").profile()
	var arrays := profile.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	check(v.size()==24 and ids.size()==44*3,"six flats, twelve bevels, eight corners")
	var edges := {}
	for t in range(0,ids.size(),3):
		var a := v[ids[t]]
		var b := v[ids[t+1]]
		var c := v[ids[t+2]]
		check((b-a).cross(c-a).dot(a)<0.,"clockwise outward profile")
		for j in 3:
			var i := ids[t+j]
			var k := ids[t+(j+1)%3]
			var edge := Vector2i(mini(i,k),maxi(i,k))
			edges[edge] = edges.get(edge,0)+1
	for count in edges.values(): check(count==2,"sealed profile edge")
	var near_block: Node3D = world.blocks[world.center]
	var outer: Node3D = world.blocks[world.center+Vector2i(2,0)]
	check(near_block.get_meta("casework").mesh==profile,"metric edges near the player")
	check(outer.get_meta("casework").mesh is BoxMesh,"distant hardware uses low-cost geometry")
	var count := 0
	for strip: MultiMeshInstance3D in near_block.find_children("*","MultiMeshInstance3D",true,false):
		if strip.multimesh.mesh==world.street.kerb.rail:
			count += strip.multimesh.instance_count
	check(count==88,"all four sides have precast edges")
	var bay := near_block.get_node_or_null("Feeder")
	check(bay!=null and bay.find_children("*","MeshInstance3D",true,false).size()==3,"service cabinet assemblies")

func _run() -> void:
	world = preload("res://scenes/vesper.tscn").instantiate()
	root.add_child(world)
	await _settle()
	_check_profiles()
	var p: PlayerTP = world.player
	var span := 2.*(Plan.HALF-2.)
	print("Distance ",span," m, default ",span/p.jog/60.," min, sprint ",span/p.run/60.," min")
	check(span / p.run > 7200., "two-hour uninterrupted sprint")
	check((Plan.HALF-Plan.spawn_at(Plan.STOPS[0]).z-2.) / p.jog > 7200., "two hours from arrival to closest edge")
	_key(KEY_V)
	check(p.first_person == 1.,"first person")
	_key(KEY_V)
	_key(KEY_B)
	check(world.overlook.current and not p.control,"skyline camera")
	_key(KEY_B)
	check(p.cam.current and p.control,"return to street")
	await _waypoints()
	var gate:Vector3=p.position
	p.position=Vector3(214.,.123,213.)
	_key(KEY_B)
	check(world.overlook.current and world.overlook.position.is_equal_approx(Vector3(185.,81.,353.)),"transfer overlook")
	_key(KEY_B)
	check(p.cam.current and p.position.is_equal_approx(Vector3(214.,.123,213.)),"return to transfer")
	p.position=gate
	_check_storefronts()
	await _stream_turnaround()
	await _walk_to_plaza(p)
	# A very wide box collider could pin a capsule here despite a clear lane.
	p.position = Vector3(3.9,.01,68.)
	p.velocity = Vector3.DOWN*.5
	p.face(0.)
	p._reset_after_warp()
	for i in 8: await physics_frame
	Input.action_press("f")
	for i in 60: await physics_frame
	Input.action_release("f")
	check(p.position.z < 64. and p.is_on_floor(),"advance in the open market lane")
	if world.quality>0:
		var wakes := 0
		for impact: Vector4 in world.footprints:
			if impact.z>0. and absf(impact.x-p.position.x)<.2: wakes+=1
		check(wakes>=2,"water impacts follow alternating steps")
	# Place the fixture at each stop to test its local floor and walls.
	for i in Plan.STOPS.size():
		var c: Vector2i = Plan.STOPS[i]
		world.arrive(c)
		await _settle()
		check(Plan.district(c) == i and Plan.square(c+Vector2i.UP),"station and concourse")
		check(world.center == c and world.hud.district == i, "destination %s" % c)
		check(world.blocks.size() == world.TOTAL, "bounded streaming area")
		print(Plan.NAMES[i]," ",p.position," ground=",p.is_on_floor()," loaded=",world.blocks.size())
		check(p.control and p.is_on_floor() and absf(p.position.y) < .012,"ground contact at stop %d" % i)
		var query := PhysicsRayQueryParameters3D.create(Vector3(0.,1.,0.),Vector3(0.,1.,-Plan.BLOCK),1,[p.get_rid()])
		var space := p.get_world_3d().direct_space_state
		check(space.intersect_ray(query).is_empty(),"axial street is open")
		query.from = Vector3(4.,1.,34.)
		query.to = Vector3(36.,1.,34.)
		check(not space.intersect_ray(query).is_empty(),"building collision")
	await _cross_boundary(p)
	if OS.get_cmdline_user_args().has("endurance"): await _long_run(p)
	for corner: Vector2i in [Vector2i(-Plan.LIMIT,-Plan.LIMIT),Vector2i(Plan.LIMIT-1,Plan.LIMIT-1)]:
		world.arrive(corner)
		await _settle()
		check(world.blocks.size() == (world.RADIUS+1)*(world.RADIUS+1),"bounded corner")
		check(world.weather.water.visible,"coastal scene")
		var side := signi(corner.x)
		var ray := PhysicsRayQueryParameters3D.create(Vector3(Plan.MID,1.,3.),Vector3(Plan.MID+side*(Plan.MID+6.),1.,3.),1,[p.get_rid()])
		check(not p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"breakwater")
	_audit_routes()
	world.queue_free()
	for i in 10: await process_frame
	print("VESPER ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func _walk_to_plaza(p: PlayerTP) -> void:
	# Follow the directions in VESPER.md from the actual landing position.
	_key(KEY_1)
	Input.action_press("sprint")
	var continuous := true
	for leg: Vector2 in [Vector2(0.,65.),Vector2(-90.,90.),Vector2(0.,74.)]:
		var start := p.position
		p.face(leg.x)
		Input.action_press("f")
		for tick in 950:
			await physics_frame
			if world.loading or not p.control or world.hud.waypoint!=0: continuous = false
			if p.position.distance_to(start) >= leg.y: break
		Input.action_release("f")
		for tick in 15: await physics_frame
		check(p.position.distance_to(start) >= leg.y,"walk the marked route, leg %s" % leg)
	Input.action_release("sprint")
	var left := Plan.landmark(0).distance_to(world.hud.here)
	print("Walked to the Orrery at ",p.position,", ",left," m to sculpture centre")
	check(continuous and left<=25. and p.is_on_floor(),"reach the marked plaza on foot")
	check(world.crowd.cooks[0].visible,"food stand staffed near the square")
	_check_storefronts()
	_key(KEY_1)

func _cross_boundary(p: PlayerTP) -> void:
	# Align a real district boundary with the sixth block, where the world
	# rebases. Both sides of the seam must already have their near meshes.
	var boundary := Vector2i(6,0)
	while Plan.valid(boundary) and Plan.district(boundary) == 0:
		boundary.x += 1
	if not Plan.valid(boundary):
		check(false,"eastern district boundary exists")
		return
	var start := boundary - Vector2i(6,0)
	var district := Plan.district(boundary)
	world.arrive(start)
	await _settle()
	p.position = Vector3(6.*Plan.BLOCK-5.,.003,.5)
	p.face(-90.)
	await _settle()
	check(world.origin == start and world.center == boundary-Vector2i.RIGHT and world.hud.district == 0,
		"sprint starts in Glass Market")
	var seam: Node3D = world.blocks[boundary]
	check(seam.get_meta("lod") == 0, "neighbouring district loaded before crossing")
	_key(KEY_1+district)
	var previous := p.position + Plan.offset(start)
	var step := p.run/Engine.physics_ticks_per_second
	var deviation := 0.
	var continuous := true
	Input.action_press("sprint")
	Input.action_press("f")
	for tick in 120:
		await physics_frame
		var at := p.position + Plan.offset(world.origin)
		if tick >= 20:
			deviation = maxf(deviation,(at-previous-Vector3.RIGHT*step).length())
		previous = at
		if world.loading or world.hud.level < 1. or not p.is_on_floor() or not p.control or not p.cam.current:
			continuous = false
		if world.hud.waypoint != district or world.blocks.get(boundary) != seam:
			continuous = false
	Input.action_release("f")
	Input.action_release("sprint")
	await _settle()
	var at: Vector3 = p.position + Plan.offset(world.origin)
	var relative := at.x - Plan.offset(start).x
	print("Rebase ",start," -> ",world.origin," world position ",at," max step error ",deviation)
	_check_storefronts()
	check(continuous and deviation < .025,"continuous grounded sprint with waypoint and loaded neighbour")
	check(world.origin == boundary and relative > 1161. and relative < 1164. and p.is_on_floor(),
		"sprint over floating origin")
	check(world.center == boundary and world.hud.district == district and world.hud.waypoint == district,
		"district switches without losing the waypoint")
	check(world.hud.here.distance_to(Vector2(at.x,at.z)) < .03,"map keeps absolute coordinates")
	check(world.blocks.size() == world.TOTAL,"old blocks unloaded")
	_key(KEY_1+district)
	check(world.hud.waypoint == -1,"cancel waypoint after crossing")

func _long_run(p: PlayerTP) -> void:
	world.arrive(Vector2i.ZERO)
	await _settle()
	p.face(0.)
	p.position = Vector3(1.8,.003,56.)
	await _settle()
	Input.action_press("f")
	Input.action_press("sprint")
	var previous := p.position.z
	var lost_floor := 0
	var deviation := 0.
	var step := p.run/Engine.physics_ticks_per_second
	for tick in 8800:
		await physics_frame
		var z: float = (p.position+Plan.offset(world.origin)).z
		if not p.is_on_floor(): lost_floor += 1
		if tick > 40: deviation = maxf(deviation,absf(previous-z-step))
		previous = z
	Input.action_release("sprint")
	Input.action_release("f")
	print("8800 ticks, metres ",56.-previous,", airborne ticks ",lost_floor,", max step error ",deviation)
	check(lost_floor == 0 and previous < -1085. and deviation < .025,"continuous northbound sprint")
	# Fixed-FPS headless simulation outruns the wall clock used by the mixer.
	for i in 90:
		await process_frame
		OS.delay_msec(10)

func _corridor(routes: Dictionary, at: Vector3, width: float, depth: float) -> void:
	# A road straddles a cell boundary. Include both sides, building each
	# near block once even when it belongs to several intersecting routes.
	var lane := AABB(at,Vector3(width,2.1,depth))
	var first := Plan.cell_at(lane.position,Vector2i.ZERO)
	var last := Plan.cell_at(lane.end,Vector2i.ZERO)
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var cell := Vector2i(x,z)
			if not routes.has(cell): routes[cell] = []
			routes[cell].append(lane)

func _audit_routes() -> void:
	var routes := {}
	_corridor(routes,Vector3(-Plan.HALF+2.,.01,-1.),2.*(Plan.HALF-2.),2.)
	check(routes.size() == 4*Plan.LIMIT,"full east-west avenue, both sides")
	for i in Plan.STOPS.size():
		var stop := Plan.offset(Plan.STOPS[i])
		var plaza := stop + Vector3(Plan.MID,0.,-Plan.MID)
		check(Plan.landmark(i) == Vector2(plaza.x,plaza.z),"waypoint at plaza %d" % i)
		# Follow the north/south street off the avenue. Turn east along
		# the south edge of the square, then north towards its sculpture.
		if stop.z != 0.:
			_corridor(routes,Vector3(stop.x-1.,.01,minf(0.,stop.z)-1.),2.,absf(stop.z)+2.)
		_corridor(routes,stop+Vector3(-1.,.01,-1.),Plan.MID+2.,2.)
		_corridor(routes,stop+Vector3(Plan.MID-1.,.01,-8.),2.,9.)
		# The raised walk starts 8 m from the road axis and is 12 cm high.
		# Stop 24 m short of the plinth centre, well inside the plaza.
		_corridor(routes,plaza+Vector3(-1.,.13,24.),2.,Plan.MID-24.-8.)
	var count := 0
	for c: Vector2i in routes:
		var block: Node3D = world.street.build(c,0,world.transit)
		var before := count
		for body: StaticBody3D in block.find_children("*","StaticBody3D",true,false):
			# Door assemblies can contain translated and rotated bodies.
			var pose := body.transform
			var parent := body.get_parent()
			while parent != block:
				pose = parent.transform * pose
				parent = parent.get_parent()
			pose.origin += Plan.offset(c)
			for id in body.get_shape_owners():
				var frame := pose * body.shape_owner_get_transform(id)
				for j in body.shape_owner_get_shape_count(id):
					var shape:Shape3D=body.shape_owner_get_shape(id,j)
					var bounds:AABB=AABB(-shape.size*.5,shape.size) if shape is BoxShape3D else shape.get_debug_mesh().get_aabb()
					var extent:=frame*bounds
					for lane: AABB in routes[c]:
						if lane.intersects(extent):
							check(false,"obstruction in %s at %s along %s" % [c,extent,lane])
					count += 1
		check(count > before,"near collision shapes in %s" % c)
		block.free()
	print("Checked ",routes.size()," blocks, ",count," collision shapes linking all six plazas to the 2 m avenue")
