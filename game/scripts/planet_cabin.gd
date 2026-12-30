extends RefCounted
## Exchange the visible joinery in the same operation as the hull. Everything is
## local to this vessel. Only immutable meshes are shared by fleet previews.
const CrewKit = preload("res://scripts/crew_kit.gd")
const BAY := 4
const DASH := 1 << 10
# Indices are shared with the two cabin shaders. Bind only the scan set used
# by this finish. No material in a fitted ship holds the other ships' artwork.
const SURFACES := ["Wood", "Metal", "Silk", "Shell", "Glaze", "Glow", "Shade",
	"Plank", "Parquet", "Stone", "Lotus", "Leather", "Tuft", "Cloth", "Felt", "Velour", "Table", "Porcelain",
	"Planet", "Quilt"]
const GLAZING := ["Scroll", "Leaded", "Stars", "Landscape", "Iris", "Chart"]
const SCANS := {
	"Wood":"wood_table_001", "Plank":"wood_table_001", "Table":"wood_table_001",
	"Metal":"metal_plate_02", "Silk":"rough_linen", "Shade":"rough_linen",
	"Parquet":"herringbone_parquet", "Stone":"marble_01", "Lotus":"rough_linen",
	"Leather":"fabric_leather_01", "Tuft":"fabric_leather_01", "Cloth":"rough_linen",
	"Felt":"wool_boucle", "Velour":"wool_boucle", "Landscape":"rough_linen", "Quilt":"rough_linen"
}
const ART := {"Shell":"abalone", "Lotus":"lotus_brocade", "Porcelain":"river_silk",
	"Landscape":"river_silk", "Iris":"iris_glass"}
const TRIM := {
	"zhaoshui": {"frame":"501617", "wood":"824127", "metal":"efbd68", "cloth":"1b6459",
		"accent":"9c2214", "liner":"e3c894", "key":"ffdaa5", "fill":"ffc883"},
	"nightbell": {"frame":"44201c", "wood":"824127", "metal":"efbd68", "cloth":"982335",
		"accent":"18433a", "liner":"285342", "key":"ffe1b4", "fill":"ffd298"},
	"nacre": {"frame":"193152", "wood":"31578b", "metal":"f2b6a1", "cloth":"187387",
		"accent":"8478b4", "liner":"ece2fa", "key":"c8ebff", "fill":"ceb6ff"}
}
const PLATES := {"panel":"frame", "panel_lt":"wood", "fascia":"accent", "enamel":"liner",
	"leather":"cloth", "leather_dk":"frame", "brushed":"metal", "titanium":"metal"}
const ACCENTS := {"wood":"wood", "curtain":"cloth", "blanket":"cloth", "blanket_navy":"cloth",
	"seat":"cloth", "leather":"cloth", "rug":"cloth", "enamel":"liner", "graphite":"frame", "alu":"metal"}
static var _kits := {}
var _ship: Node3D
var _passage: Array[MeshInstance3D] = []
var _diffusers := {}
var _standard: Array[Node3D] = []
var _colours := {}
var _lights := {}
var _signs := {}
var _doors: Array = []
var _dials: Array[MeshInstance3D] = []
var _armillary: MeshInstance3D
var _parts: Array[MeshInstance3D] = []
var _repainted := []
var _materials := {}
var _key := ""
var _mode := 0

func _init(ship: Node3D) -> void:
	_ship = ship
	var systems: Node3D = ship.model.get_node("KestrelSystems")
	# Place signs on the front face of the new lintel or the console rail.
	for label: Label3D in ship.model.find_children("*", "Label3D", true, false):
		if label.text.begins_with("EXIT") and label.position.z < -24.:
			_signs[label] = [label.position, Vector3(0,6.603,-26.163)]
		elif is_equal_approx(absf(label.position.x),1.15) and is_equal_approx(label.position.y,6.625):
			_signs[label] = [label.position,Vector3(signf(label.position.x)*.996,6.571,label.position.z)]
		elif label.get_parent().name == &"Bulkhead":
			_signs[label] = [label.position, Vector3(signf(label.position.x)*2.72,5.67,-25.291)]
	for label: Label3D in ship.pit.find_children("FleetPlate", "Label3D", true, false):
		_signs[label] = [label.position, Vector3(.433,-.285,-.904)]
	_standard.append(ship.pit.get_node("FlightHardware"))
	_passage.append(ship.model.find_child("Interior",true,false))
	for child in systems.get_children():
		if child.name.begins_with("passage_"):
			_standard.append(child)
			_passage.append(child)
	for room in ship.living.rooms.values():
		if room.has_node("StandardTrim"): _standard.append(room.get_node("StandardTrim"))
	for slot: String in PLATES:
		var property := "col2" if slot in ["brushed","titanium"] else "col"
		_colours[slot] = [property, ship.pit.M[slot].get_shader_parameter(property)]
	# The stock materials come from shared caches. Give only this
	# vessel its own copies of the visible lamps, never the screens.
	var local := {}
	for section in _passage:
		for i in section.mesh.get_surface_count():
			var source := section.get_surface_override_material(i) as ShaderMaterial
			if not source or source.shader != preload("res://shaders/lamp.gdshader"): continue
			if not local.has(source):
				var mat := source.duplicate() as ShaderMaterial
				local[source] = mat
				_diffusers[mat] = [mat.get_shader_parameter("colour"),mat.get_shader_parameter("energy")]
			section.set_surface_override_material(i,local[source])
	for lamp: Light3D in ship.interior_lights:
		_lights[lamp] = [lamp.light_color, lamp.light_energy]
	set_lighting(0)

static func _meshes(key: String) -> Dictionary:
	if _kits.has(key): return _kits[key]
	var scene := load("res://assets/models/" + key + "_cabin.glb") as PackedScene
	if not scene: return {}
	var source := scene.instantiate()
	var meshes := {}
	for piece: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		meshes[String(piece.name)] = piece.mesh
	source.free()
	_kits[key] = meshes
	return meshes

# The original long wall faces extend from the navigation doors to the
# infirmary. Remove those faces and the old table. The fore and aft wall
# returns in the replacement kit end flush with each original door jamb.
const CUTS := [[-1.49,-1.108,3.97,7.241,-18.287,8.868],
	[1.108,1.49,3.97,7.241,-18.287,8.868],[-4.118,-2.68,3.97,4.835,-8.02,-3.98]]
const LIVING = preload("res://scripts/kestrel_living.gd")
var _liner: MeshInstance3D
var _original: Mesh
var _opened: Mesh
var _deck: Shape3D
var _fixed_faces: PackedVector3Array
var _floorplans := {}

func _layout(meshes: Dictionary) -> void:
	if not _liner:
		_liner = _ship.model.find_child("Interior",true,false)
		_original = _liner.mesh
		_deck = _ship.deck_collision.shape
		_opened = LIVING.clear(_original,CUTS)
		var hull: MeshInstance3D = _ship.model.find_child("COLLIDER",true,false)
		_fixed_faces = LIVING.clear(hull.mesh,CUTS).get_faces()
	var stock := _key.is_empty()
	if not stock and not _floorplans.has(_key):
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(_fixed_faces + meshes.PartitionCollider.get_faces())
		_floorplans[_key] = shape
	_ship.deck_collision.shape = _deck if stock else _floorplans[_key]
	_liner.mesh = _original if stock else _opened
	_ship.living.gallery = not stock
	_ship.living.open_lockers = _key == "nacre"
	for id: String in ["mess","quarters"]:
		var room: Node3D = _ship.living.rooms[id]
		var safety: Node3D = room.get_node("Safety")
		var side := -1. if id == "mess" else 1.
		var delta := _threshold(side) - Vector3(1.3*side,4.,-5.)
		if side < 0. and _through():
			# The open tea room and rotunda share the back of the sleeping wall.
			safety.position = Vector3(2.6,0.,0.) if _key=="zhaoshui" else Vector3(3.352,0.,-.862)
		else:
			safety.position = delta
		if not stock and (side<0. or _key=="nacre"): room.show()
	for label: Label3D in _signs:
		if not label.has_meta("sign_box"): continue
		var side := signf(_signs[label][0].x)
		label.visible = side > 0. or not _through()
		label.get_meta("sign_box").visible = stock
		if not stock:
			label.position = _threshold(side) + Vector3(-side*.25,2.571,0.)

func _threshold(side: float) -> Vector3:
	if side < 0. and _key == "nightbell": return Vector3(.251,4.,-6.)
	if side > 0. and _key in ["nightbell","nacre"]: return Vector3(2.052,4.,-3.384)
	return Vector3(side*1.3,4.,-5.)

func _through() -> bool:
	return _key in ["zhaoshui","nacre"]

# A confirmed change while standing in the refitted bay must never leave the
# player inside a newly materialised partition. Never move them during preview.
func place_after_exchange(player: Node3D) -> void:
	if not player: return
	var at: Vector3 = _ship.model.to_local(player.global_position)
	if absf(at.x)>5.3 or at.y<3.65 or at.y>6.75 or at.z< -13. or at.z>3.: return
	var center := 0.
	if _key == "nightbell" and at.z> -10.04 and at.z< -1.97: center = 1.147
	if _key == "nacre" and at.z> -8.54 and at.z< -3.32: center = 1.15
	if absf(at.x-center)<.35: return
	player.global_position = _ship.model.to_global(Vector3(center,4.08,at.z))

func _move_door(door: Dictionary) -> void:
	if not door.has("home"): door.home = door.at
	if not is_equal_approx(door.home.z,-5.): return
	var side := signf(door.home.x)
	door.through = side<0. and _through()
	door.at = _threshold(side)
	var leaf: Array = door.leaves[0]
	var body: AnimatableBody3D = leaf[0]
	if not door.has("layer"):
		door.layer = body.collision_layer
		door.mask = body.collision_mask
	body.visible = not door.through
	body.collision_layer = 0 if door.through else door.layer
	body.collision_mask = 0 if door.through else door.mask
	leaf[1] = door.at + Vector3.UP*1.15
	leaf[2] = leaf[1] + Vector3.BACK*1.32
	body.position = leaf[1].lerp(leaf[2],smoothstep(0.,1.,door.k))

func fit(spec: Dictionary) -> void:
	var key: String = spec.get("kit","")
	if not TRIM.has(key): key = ""
	if _key == key: return
	var meshes := _meshes(key) if key != "" else {}
	if meshes.is_empty(): key = ""
	_dials.clear()
	_armillary = null
	for node in _parts: node.free()
	_parts.clear()
	for change in _repainted: change[0].set_surface_override_material(change[1],change[2])
	_repainted.clear()
	_materials.clear()
	_key = key
	var stock := key.is_empty()
	for child in _standard: child.visible = stock
	for label: Label3D in _signs: label.position = _signs[label][0 if stock else 1]
	for slot: String in PLATES:
		var color: Color = _colours[slot][1] if stock else Color(TRIM[key][PLATES[slot]])
		_ship.pit.M[slot].set_shader_parameter(_colours[slot][0],color)
		if slot=="leather":
			for cut in ["head_pad","wrist_pad","seat_pad"]:
				_ship.pit.M[cut].set_shader_parameter("col",color)
	_layout(meshes)
	for door in _doors: _dress(door)
	set_lighting(_mode)
	_ship.living._calm = 0
	if stock: return
	for id: String in meshes:
		if id in ["Door","Gate","PartitionCollider"]: continue
		if id == "Needle":
			for side in [-1., 1.]:
				var needle := _mount(_ship.pit, id, meshes[id])
				needle.position = Vector3(side * .63,-.125,-.978)
				_dials.append(needle)
			continue
		if id == "Armillary":
			_armillary = _mount(_ship.living.rooms.mess, id, meshes[id])
			_armillary.position = Vector3(-1.062,6.045,-5.896)
			continue
		var parent: Node3D = _ship.model
		if id == "Dash": parent = _ship.pit
		elif id in ["Saloon","Commons"]: parent = _ship.living.rooms.mess
		elif _ship.living.rooms.has(id): parent = _ship.living.rooms[id]
		_mount(parent,id,meshes[id])
	for id: String in _ship.living.rooms:
		if id == "below": continue
		_upholster(_ship.living.rooms[id].get_node("Fittings"))

func tick(delta: float) -> void:
	if _armillary and _armillary.is_visible_in_tree():
		_armillary.rotation.y = wrapf(_armillary.rotation.y + delta*.145, -PI, PI)
	if _dials.is_empty() or not _ship.pit.visible: return
	# Port speed, starboard throttle. A damped response on each 252 degree scale.
	var data: Dictionary = _ship.pit.data
	var fraction := absf(float(data.get("speed",0.))) / maxf(float(data.max_speed),1.)
	var weight := 1. - exp(-delta * 10.)
	for i in 2:
		var reading: float = fraction if i == 0 else data.get("throttle",0.)
		var angle := lerpf(2.196,-2.196,clampf(reading,0.,1.))
		_dials[i].rotation.z = lerpf(_dials[i].rotation.z,angle,weight)

func _surface(code: String) -> ShaderMaterial:
	if _materials.has(code): return _materials[code]
	var kind := code.left(-6)
	var mat: ShaderMaterial
	if kind in GLAZING:
		mat = Mats.sm("cabin_glass", {"motif": GLAZING.find(kind)})
	else:
		assert(kind in SURFACES, "Unknown cabin finish " + code)
		mat = Mats.sm("cabin_joinery", {"finish": SURFACES.find(kind), "tint": Color(code.right(6))})
	if kind in SCANS:
		var scan: String = SCANS[kind]
		mat.set_shader_parameter("detail_n", Mats._scan(scan,"nor_gl"))
		if kind not in GLAZING:
			mat.set_shader_parameter("detail_r", Mats._scan(scan,"rough"))
			if scan == "wood_table_001":
				mat.set_shader_parameter("detail_d", load("res://assets/botanical/wood_table_001_diff_1k.jpg"))
			elif scan not in ["wool_boucle","rough_linen"]:
				mat.set_shader_parameter("detail_d", Mats._scan(scan,"diff"))
	if kind in ART:
		mat.set_shader_parameter("print_map", load("res://assets/cabins/%s.png" % ART[kind]))
	elif kind == "Quilt":
		mat.set_shader_parameter("weave", ["zhaoshui","nightbell","nacre"].find(_key))
		if _key == "zhaoshui":
			mat.set_shader_parameter("print_map",load("res://assets/cabins/lotus_brocade.png"))
	mat.set_shader_parameter("luminance", _brightness())
	_materials[code] = mat
	return mat

func _mount(parent: Node3D, id: String, mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = "Cabin" + id
	part.mesh = mesh
	part.layers = (BAY | DASH) if parent == _ship.pit else BAY
	# Light is emitted by the area sources above the diffusers. A solid
	# shadow from the diffuser itself would black out the entire room.
	if id not in ["Door", "Gate", "Dash", "Saloon"]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		var code := mesh.surface_get_material(i).resource_name.trim_prefix("R7_Cab")
		part.set_surface_override_material(i,_surface(code))
	parent.add_child(part)
	_parts.append(part)
	return part

func _upholster(fittings: MeshInstance3D) -> void:
	# Keep the shared crew prop library intact for other ships and the station.
	var palette: Dictionary = TRIM[_key]
	for i in fittings.mesh.get_surface_count():
		var coat: Material = fittings.mesh.surface_get_material(i)
		var finish = CrewKit._coats.find_key(coat)
		if not ACCENTS.has(finish): continue
		var slot: String = ACCENTS[finish]
		var kind := "Shell" if _key == "nacre" else "Wood"
		if slot == "metal": kind = "Metal"
		elif slot == "cloth":
			kind = "Velour" if _key == "nacre" else "Silk"
			if finish in ["leather","seat"] and _key == "nightbell": kind = "Leather"
			if finish in ["blanket","blanket_navy","rug","curtain"]: kind = "Quilt"
		elif slot == "liner" and _key == "zhaoshui": kind = "Glaze"
		_repainted.append([fittings,i,fittings.get_surface_override_material(i)])
		fittings.set_surface_override_material(i,_surface(kind+palette[slot]))

func attach_doors(doors: Array) -> void:
	_doors = doors
	for door in doors: _dress(door)

func _dress(door: Dictionary) -> void:
	_move_door(door)
	var bridge: bool = door.leaves.size() == 2
	var id := "Gate" if bridge else "Door"
	for leaf in door.leaves:
		var body: Node3D = leaf[0]
		body.get_node("PressureLeaf").visible = _key.is_empty()
		if not bridge:
			# Project the lock strip just past the decorative face on both sides.
			for child in body.get_children():
				if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.material == door.stripe:
					child.scale.x = 1.52 if not _key.is_empty() else 1.
		if not _key.is_empty() and not door.get("through",false): _mount(body,id,_kits[_key][id])

func _brightness() -> float:
	return [1.,.28,.16][_mode]

func passage_mode(mode: int) -> void:
	# A per-instance signal survives material changes when quality is
	# switched. Alternate ships use different partitions and footlights.
	var light := [Vector4(1.,1.,1.,1.),Vector4(.32,.155,.063,1.),Vector4(.8,.025,.012,1.)]
	var wash: Vector4 = light[mode] if _key.is_empty() else Vector4.ZERO
	for panel in _passage:
		panel.set_instance_shader_parameter("passage_light",wash)
	for mat: ShaderMaterial in _diffusers:
		var day: Color = _diffusers[mat][0]
		var intensity: float = _diffusers[mat][1]
		mat.set_shader_parameter("colour",[day,Color(1.,.738,.49),Color(1.,.139,.061)][mode])
		mat.set_shader_parameter("energy",intensity*[1.,.41,.93][mode])

func set_lighting(mode: int) -> void:
	_mode = mode
	passage_mode(mode)
	for mat: ShaderMaterial in _materials.values(): mat.set_shader_parameter("luminance",_brightness())
	for lamp: Light3D in _lights:
		var color: Color = _lights[lamp][0]
		var energy: float = _lights[lamp][1]
		if not _key.is_empty():
			var profile: Dictionary = TRIM[_key]
			var lower := lamp.position.y < 3.6 or lamp.position.z > 16.
			var accent := absf(lamp.position.x) < .85 or lamp.position.y < 5.
			color = color.lerp(Color(profile.fill if accent else profile.key),.54 if lower else .9)
			if not lower: energy *= .67 if _key != "nacre" else .55
		elif lamp is OmniLight3D and lamp.position.z < -24.:
			# Let the window and the instrument faces shape the helm.
			# Keep the brighter threshold pool on the way to the corridor.
			energy *= .42 if lamp.position.z < -31. else .82
			color = color.lerp(Color(.76,.866,1.),.56)
		elif lamp is OmniLight3D and absf(lamp.position.x)<.5 and lamp.position.y>6.6 and lamp.position.z>-24. and lamp.position.z<16.:
			color = Color(.751,.865,1.)
			energy *= .32
		# The outbound emergency sequence also restores these normal values.
		lamp.set_meta("c0",color)
		lamp.set_meta("e0",energy)
		lamp.light_color = [color, Color(1.,.72,.48), Color(1.,.16,.1)][mode]
		lamp.light_energy = energy * [1.,.32,.8][mode]
