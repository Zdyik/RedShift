extends SceneTree
## godot --path game --audio-driver Dummy --script res://tests/ch01_cabins.gd
## Exercise the real vessel, independent of a save or an unlocked fleet.
var ship := Vessel.new()
var shore := ShoreLeave.new()
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok: return
	failures += 1
	push_error("%s / %s" % [ship.spec.name,what])

# Reject decorative geometry in the walking lane, including an overhead
# beam too low for a standing player. This also catches non-colliding meshes.
func clear(mesh: Mesh, limits: AABB) -> bool:
	if not limits.intersects(mesh.get_aabb()): return true
	for i in mesh.get_surface_count():
		var data := mesh.surface_get_arrays(i)
		var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		for j in range(0,indices.size(),3):
			var bounds := AABB(pts[indices[j]],Vector3.ZERO)
			bounds = bounds.expand(pts[indices[j+1]]).expand(pts[indices[j+2]])
			if bounds.intersects(limits): return false
	return true

func passages() -> void:
	var zones := [AABB(Vector3(-.83,4.12,-27.4),Vector3(1.66,1.98,15.38)),
		AABB(Vector3(-.83,4.12,-.27),Vector3(1.66,1.98,16.29)),
		AABB(Vector3(-.42,4.12,16.05),Vector3(4.64,1.95,1.2)),
		AABB(Vector3(-.76,.12,19.7),Vector3(1.52,1.98,12.25))]
	var lane := 0. if ship.ship_index==4 else 1.14
	zones.append(AABB(Vector3(lane-.593,4.12,-10.28),Vector3(1.186,1.98,8.36)))
	for door in shore.ship_doors:
		if door.leaves.size() != 1 or door.get("through",false): continue
		zones.append(AABB(Vector3(door.at.x-.493,4.12,door.at.z-.49),Vector3(.986,1.98,.98)))
	for part in ship.cabin._parts:
		if part.get_parent() == ship.pit or part.get_parent() is AnimatableBody3D: continue
		for zone: AABB in zones:
			check(clear(part.mesh,part.transform.affine_inverse()*zone),"%s intrudes into %s" % [part.name,zone])

func test_walk(path: Array) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = .339
	capsule.height = 1.79
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	var world := ship.get_world_3d().direct_space_state
	for i in range(1,path.size()):
		var a: Vector2 = path[i-1]
		var b: Vector2 = path[i]
		var steps := ceili(a.distance_to(b)/.086)
		for j in range(steps+1):
			var p := a.lerp(b,float(j)/steps)
			query.transform = ship.model.global_transform * Transform3D(Basis.IDENTITY,Vector3(p.x,4.99,p.y))
			var hits := world.intersect_shape(query,1)
			if hits.is_empty(): continue
			check(false,"walk blocked at %s by %s" % [p,hits[0].collider.get_path()])
			break

func routes(index: int) -> void:
	await physics_frame
	await physics_frame
	if index==4 or index==0:
		test_walk([Vector2(0,-23.), Vector2(0,16.76)])
	else:
		test_walk([Vector2(0,-23.),Vector2(0,-11.97),Vector2(1.14,-10.28),Vector2(1.14,-1.92),Vector2(0,-.47),Vector2(0,16.76)])
	if index==4:
		test_walk([Vector2(0,-10.69),Vector2(-3.24,-10.69),Vector2(-3.24,-8.686),Vector2(-1.28,-8.68),Vector2(-1.28,-3.475),Vector2(-3.21,-3.475),Vector2(-3.21,-.62),Vector2(-.1,-.62)])
	if index==5:
		test_walk([Vector2(0,-10.696),Vector2(-1.235,-10.696),Vector2(-1.235,-1.94),Vector2(-.03,-1.22)])
	if index==6:
		var orbit := []
		for i in 33:
			var angle := TAU*i/32.
			orbit.append(Vector2(-1.062,-5.896)+2.145*Vector2(cos(angle),sin(angle)))
		test_walk(orbit)
	if index>0:
		test_walk([Vector2(0,-.48),Vector2(-3.679,-.48)])
		var sleeper: Dictionary = shore.ship_doors[4]
		var body: Node3D = sleeper.leaves[0][0]
		body.position = sleeper.leaves[0][2]
		await physics_frame
		test_walk([Vector2(.93,sleeper.at.z),Vector2(2.636,sleeper.at.z),Vector2(2.636,.069),Vector2(3.47,.069)])
		body.position = sleeper.leaves[0][1]
		if index==6:
			test_walk([Vector2(.08,-11.2),Vector2(3.642,-10.8),Vector2(3.642,-9.41)])
		else:
			test_walk([Vector2(2.655,-5.),Vector2(2.831,-7.397),Vector2(3.649,-8.448),Vector2(3.649,-9.41)])

func finishes(index: int) -> void:
	var cabin := ship.cabin
	var required: Array = {
		4:["Lotus","Plank","Table","Landscape","Porcelain"],
		5:["Iris","Leather","Tuft","Cloth","Felt","Parquet"],
		6:["Chart","Shell","Velour","Planet","Stone"]
	}[index].duplicate()
	required.append("Quilt")
	for code: String in cabin._materials:
		var kind := code.left(-6)
		var mat: ShaderMaterial = cabin._materials[code]
		required.erase(kind)
		var channels: Array[String] = []
		if kind in cabin.SCANS:
			channels.append("detail_n")
			if kind not in cabin.GLAZING: channels.append("detail_r")
		if kind in cabin.ART or (kind=="Quilt" and index==4): channels.append("print_map")
		for channel in channels:
			var image := mat.get_shader_parameter(channel) as Texture2D
			check(image != null and image.get_width() >= 1024,kind + " " + channel)
		if kind=="Quilt": check(mat.get_shader_parameter("weave")==index-4,"bedding swap")
	check(required.is_empty(),"missing cabin finishes " + str(required))

func run() -> void:
	Ui.init()
	await ship.build(null,true)
	root.add_child(ship)
	ship.set_mode("landed",true)
	shore.vessel = ship
	shore.build_ship_doors()
	var bodies := ship.find_children("*","CollisionShape3D",true,false)
	var lamp: Light3D = ship.interior_lights[0]
	var white := lamp.light_color
	var energy := lamp.light_energy
	var helm: Color = ship.pit.M.panel.get_shader_parameter("col")
	var seen := {}
	for index in [4,5,6,4,0,6,2,5,1,3,0]:
		ship.fit_ship(index)
		var cabin := ship.cabin
		var stock: bool = index < 4
		check(cabin._key == ship.spec.get("kit",""),"interior identity")
		check(ship.find_children("*","CollisionShape3D",true,false) == bodies,"original collision shapes")
		check(ship.model.get_node("KestrelSystems/passage_fore").visible == stock,"corridor swap")
		# Kestrel fittings belong to the stock cockpit. In eye space the
		# route from the spawn point to the stick must stay open.
		var kit := ship.pit.get_node("FlightHardware")
		check(kit.is_visible_in_tree() == stock,"Kestrel controls during cabin swap")
		if stock:
			var aisle := AABB(Vector3(-.407,-1.099,-.36),Vector3(.814,1.95,3.45))
			for part: MeshInstance3D in kit.get_children():
				check(clear(part.mesh,aisle),"helm footwell "+str(part.name))
				check((part.layers & 4)!=0,"bridge lighting link")
		for pad in ["head_pad","wrist_pad","seat_pad"]:
			check(ship.pit.M[pad].get_shader_parameter("col")==ship.pit.M.leather.get_shader_parameter("col"),"seat cover "+pad)
		# The door and toe lights must leave with the original corridor.
		for segment in ["passage_fore","passage_mid","passage_aft"]:
			var part := ship.model.get_node("KestrelSystems/"+segment)
			var fixtures := 0
			for child in part.get_children():
				if child is AreaLight3D:
					fixtures += 1
					check(child.is_visible_in_tree() == stock,"passage light in "+segment)
			check(fixtures>0,"missing hatch lights in "+segment)
		for id: String in ship.living.ROOMS:
			var room: Node3D = ship.living.rooms[id]
			check(room.get_node("StandardTrim").visible == stock,"lining " + id)
			check(room.has_node("Cabin"+id) != stock,"unique room " + id)
			check(room.get_node("Fittings").visible,"equipment " + id)
		for door in shore.ship_doors:
			for leaf in door.leaves:
				var body: Node3D = leaf[0]
				check(body.get_node("PressureLeaf").visible == stock,"pressure door")
				var skin := body.get_node_or_null("CabinDoor" if door.leaves.size()==1 else "CabinGate") as Node3D
				check((skin == null) == (stock or door.get("through",false)),"moving trim")
				check((body.collision_layer==0) == door.get("through",false),"door collision")
				if not skin: continue
				body.position = leaf[2]
				check(skin.global_position.is_equal_approx(body.global_position),"open door alignment")
				body.position = leaf[1]
		if stock:
			check(cabin._parts.is_empty() and cabin._repainted.is_empty(),"old trim cleared")
			check(ship.pit.M.panel.get_shader_parameter("col") == helm,"helm colour restored")
			check(lamp.light_color == white and is_equal_approx(lamp.light_energy,energy),"lighting restored")
			continue
		finishes(index)
		check(ship.pit.has_node("CabinDash"),"dashboard")
		var table: Node3D = ship.living.rooms.mess.get_node("CabinSaloon")
		ship.living.view(Vector3(0,5.6,-8.),shore.ship_doors)
		check(table.is_visible_in_tree(),"shared area visible from the gallery")
		ship.living.view(Vector3(0,1.4,6.),shore.ship_doors)
		check(not table.is_visible_in_tree(),"shared area hidden below deck")
		ship.living.view(Vector3(-3.2,5.5,-3.),shore.ship_doors)
		check(table.is_visible_in_tree(),"visible from the mess")
		if index == 5:
			ship.pit.data.speed = 0.
			ship.pit.data.throttle = 1.
			cabin.tick(1.)
			check(cabin._dials[0].rotation.z>2. and cabin._dials[1].rotation.z< -2.,"speed and throttle independence")
		if index == 6:
			var angle := cabin._armillary.rotation.y
			cabin.tick(.25)
			check(cabin._armillary.rotation.y != angle,"moving armillary")
		if not seen.has(index):
			passages()
			await routes(index)
			seen[index] = true
		var normal := lamp.light_energy
		for mode in [1,2,0]:
			cabin.set_lighting(mode)
			check(is_equal_approx(lamp.light_energy,normal*[1.,.32,.8][mode]),"cabin lights")
		print("CABIN ",ship.spec.name,"  parts=",cabin._parts.size(),"  doors=",shore.ship_doors.size(),"  failures=",failures)
	# Preview and cancel while the ship is on a night watch.
	ship.fit_ship(4)
	var base := lamp.light_energy
	ship.cabin.set_lighting(1)
	ship.fit_ship(6)
	ship.fit_ship(4)
	check(is_equal_approx(lamp.light_energy,base*.32),"night watch survives preview")
	ship.cabin.set_lighting(0)
	ship.fit_ship(0)
	check(is_equal_approx(lamp.light_energy,energy),"normal restored")
	await routes(0)
	shore.free()
	ship.queue_free()
	for j in 4: await process_frame
	print("CABINS COMPLETE  hulls=",seen.size(),"  failures=",failures)
	quit(0 if failures == 0 else 1)
