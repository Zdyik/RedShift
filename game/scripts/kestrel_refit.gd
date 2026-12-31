extends RefCounted
## Hardware at the authored pivots of vessel.glb. Port and starboard share the
## same mesh buffers. The Blender scene keeps starboard parts in assembly pose.
const Arc = preload("res://scripts/kestrel_arc.gd")
const GEAR_PARTS := {"SPIKE_":"Bogie", "FOOT_":"Heel", "LEG_F":"Fork", "LEGLO_F":"Shoe"}
const EXT_MASK := 0xFFFFF & ~4
const BASE_X := 19.0
# The tongue ends on the outside face of the shoe's recessed lock, in pad space.
const CONTACTS := [Vector2(4.6 + 0.65 + 0.111, 12.0), Vector2(2.6 + 0.70 + 0.111, -20.0)]

# Retain the GLB's colours and emissive lenses. The hardware shares a few
# scanned finishes across port/starboard, all clamp jaws and the aft bulkhead.
# Keep these separate from the moving canopy's world_to_bay uniforms.
static var _hardware_materials := {}
static func _hardware(piece: MeshInstance3D) -> void:
	for i in piece.mesh.get_surface_count():
		var source := piece.mesh.surface_get_material(i) as BaseMaterial3D
		if not source: continue
		var key := source.resource_name
		if not _hardware_materials.has(key):
			var kind := 1
			var roughness := .51
			match key:
				"R7_Titanium", "R7_Alloy":
					kind = 2
					roughness = .335
				"R7_Hide":
					kind = 6
					roughness = .69
				"R7_Carbon":
					kind = 0
					roughness = .722
				"R7_Pearl", "R7_Rescue": roughness = .43
				"R7_Indigo", "R7_Graphite", "R7_Shale": roughness = .527
				_: continue
			_hardware_materials[key] = Mats.sm("interior", {
				"kind": kind, "col": source.albedo_color, "col2": source.albedo_color,
				"rough": roughness, "wear": .25, "dust": .18})
		piece.set_surface_override_material(i, _hardware_materials[key])

const MODEL := "res://assets/models/kestrel_refit.glb"
const FRAME := "res://assets/models/kestrel_frame.glb"
static var _meshes := {}

# The pad clamps need only the first kit. Load the additional ship frame on demand.
static func parts(with_frame := true) -> Dictionary:
	for path: String in ([MODEL, FRAME] if with_frame else [MODEL]):
		if _meshes.has(path): continue
		var scene: PackedScene = load(path)
		var kit := scene.instantiate()
		var pieces := {}
		for n: MeshInstance3D in kit.find_children("*","MeshInstance3D",true,false):
			pieces[String(n.name)] = n.mesh
		kit.free()
		_meshes[path] = pieces
	if with_frame: return _meshes[MODEL].merged(_meshes[FRAME],true)
	return _meshes[MODEL]

static func finish(piece: MeshInstance3D, coatings: Dictionary, kind := "trim") -> void:
	const KEYS := ["R7_Pearl","R7_Window","R7_Titanium","R7_Indigo","R7_Graphite",
		"R7_Accommodation","R7_Strike","R7_AmberStrip","R7_Flux","R7_Livery",
		"R7_Ceramic","R7_Mark","R7_Pulse"]
	for i in piece.mesh.get_surface_count():
		var original := piece.mesh.surface_get_material(i)
		if not original: continue
		if original.resource_name.begins_with("R7_Port"):
			# Retain the authored colour, metallic and roughness of regional
			# finishes while using the shared plate textures and bay response.
			var code: String = original.resource_name
			if not coatings.has(code):
				var style := 1. if "Light" in code else (2. if "Paper" in code else (3. if "Shell" in code else (4. if "Wood" in code else 0.)))
				coatings[code] = Mats.sm("kestrel_finish",{"finish":3,"custom_paint":true,
					"paint_color":Color(code.right(6)), "port_finish":Vector3(original.metallic,original.roughness,style)})
			piece.set_surface_override_material(i,coatings[code])
			continue
		if not KEYS.has(original.resource_name): continue
		var key := original.resource_name + kind
		if not coatings.has(key):
			var mat := Mats.sm("kestrel_finish")
			var badge := original.resource_name == "R7_Livery"
			var slot := KEYS.find(original.resource_name)
			# Keep R7_Flux on the drive-controlled emission slot.
			if slot >= 9: slot = 7 if slot == 11 else 0
			mat.set_shader_parameter("finish",slot)
			mat.set_shader_parameter("insignia",preload("res://assets/models/kestrel_insignia.svg"))
			mat.set_shader_parameter("livery",badge)
			mat.set_shader_parameter("hull",kind == "body")
			mat.set_shader_parameter("foil",kind == "wing")
			coatings[key] = mat
		piece.set_surface_override_material(i,coatings[key])

static func bridge(model: Node3D, mesh: Mesh) -> void:
	var aft := Kit.mi(model,mesh,null)
	_hardware(aft)
	aft.name = "Bulkhead"
	aft.layers = 4
	for s in [-1.0,1.0]:
		Kit.col_box(aft,Vector3(5.05,2.9,.35),Vector3(s*3.44,5.45,-25.18))
		var wash := Kit.omni(aft,Vector3(3.7*s,6.13,-25.88),Color(1.0,0.82,0.64),0.68,3.5)
		wash.light_cull_mask = 4
		wash.light_specular = 0.008
		wash.light_volumetric_fog_energy = 0.0
		var plate := Kit.label(aft, "K E S T R E L   /   0 7" if s>0 else "0 1   /   F L I G H T   D E C K",
			Vector3(3.21*s,5.67,-25.291),84,Color(0.64,0.85,0.95),1.0,Vector3(0,180,0),Ui.head)
		if s>0: plate.name = "FleetPlate"
		plate.layers = 4
		plate.pixel_size = 0.0023
		plate.double_sided = false

# The refit GLB also contains the obsolete fixed nozzle bank. Keep its
# pressure liner (including the ramp cutout) and discard those two surfaces
# before dressing it, so no dormant hot parts are left behind the new tail.
static var liner: ArrayMesh
static func pressure_liner(keel: Mesh) -> ArrayMesh:
	if liner: return liner
	liner = ArrayMesh.new()
	for i in keel.get_surface_count():
		var mat := keel.surface_get_material(i)
		if mat.resource_name in ["EMIT_ENGINE","METAL_NOZZLE"]: continue
		liner.add_surface_from_arrays(keel.surface_get_primitive_type(i),keel.surface_get_arrays(i))
		liner.surface_set_material(liner.get_surface_count()-1,mat)
	return liner

const CENTRE_EXIT := Vector3(Arc.SPACING,6.66,50.45)
const THROAT := 1.66
# Keep the imported six-leaf iris per engine. Rebase the parent once at
# the old exhaust datum, leaving the individual petal animation tracks intact.
static func propulsion(model: Node3D, wings: Array[Arc], kit: Dictionary,
		coatings: Dictionary, quality: int) -> Array[Node3D]:
	var drives: Array[Node3D] = []
	for i in 6:
		var bell: MeshInstance3D
		var lateral := i >= 2
		if lateral:
			bell = wings[(i-2)>>1].bells[i%2]
		else:
			var end := CENTRE_EXIT*Vector3(-1 if i==0 else 1,1,1)
			bell = Kit.mi(model,kit.Bell,null,end-Vector3.BACK*Arc.EXIT)
			finish(bell,coatings)
		bell.name = "Nozzle%d" % i
		var marker := model.find_child("ENGINE_%d" % i,true,false) as Node3D
		var iris := Node3D.new()
		iris.name = "Iris"
		iris.scale = Vector3.ONE*(THROAT/float(marker.get_meta("extras").r))
		iris.position = Vector3.BACK*(Arc.EXIT-.12)-marker.position*iris.scale
		bell.add_child(iris)
		var mechanism := model.find_children("IRIS_%d_*" % i,"Node3D",true,false)

		for part in mechanism:
			part.owner = null
			part.reparent(iris,false)
		# The original gear rotates about a local centre 25 cm inside the
		# old throat. Its new annulus has one bore size across all six drives.
		var ring := model.find_child("G_NOZ_%d" % i,true,false) as MeshInstance3D
		var sync := Node3D.new()
		sync.name = "SyncRing"
		sync.position = Vector3.BACK*Arc.EXIT-marker.position
		bell.add_child(sync)
		ring.owner = null
		ring.reparent(sync,false)
		ring.mesh = kit.IrisRace
		finish(ring,coatings)
		marker.owner = null
		marker.reparent(bell,false)
		marker.position = Vector3.BACK*Arc.EXIT
		var drive := Kit.engine(bell,marker.position,THROAT,Color(.37,.7,1.),
				25. if lateral else 32.,Vector3.BACK,2.52,true,quality,preload("res://scripts/kestrel_burner.gd").mesh())
		(drive.get_meta("light") as OmniLight3D).light_cull_mask = EXT_MASK
		drive.set_meta("race",ring)
		(drive.get_meta("wake") as GPUParticles3D).amount_ratio = .46
		drives.append(drive)
	return drives

static func fit(model: Node3D, kit: Dictionary, coatings: Dictionary) -> Array[Arc]:
	bridge(model,kit.Bulkhead)
	# Keep the pressure liner, original controls and actuators inside the new skin.
	(model.find_child("Hull_FWD",true,false) as MeshInstance3D).visible = false
	for sail: MeshInstance3D in model.find_children("SAIL_*","MeshInstance3D",true,false):
		sail.mesh = null
	for piece: String in ["Citadel","Backbone"]:
		var trim := Kit.mi(model, kit[piece], null)
		trim.name = "Monocoque" if piece == "Citadel" else piece
		finish(trim,coatings,"body")
		# Only the front shell straddles the cockpit's one-way canopy.
		if piece == "Citadel": trim.layers = 2
	var wings: Array[Arc] = []
	var coat := finish.bind(coatings,"wing")
	for side in [-1.0, 1.0]:
		var suffix := "L" if side < 0 else "R"
		var mirror := Vector3(side,1,1)
		model.find_child("WING_IN_" + suffix,true,false).visible = false
		wings.append(Arc.new(model,side,kit,coat))
		for key: String in GEAR_PARTS:
			var joint := model.find_child(key + suffix, true, false) as Node3D
			var detail := Kit.mi(joint, kit[GEAR_PARTS[key]], null, Vector3.ZERO, Vector3.ZERO, mirror)
			_hardware(detail)
			detail.name = GEAR_PARTS[key]
			# Contact stays on the moving joint, never on the mirrored render mesh.
			if key=="LEGLO_F" or key=="FOOT_":
				var bounds:AABB=detail.transform*detail.get_aabb()
				Kit.col_box(joint,bounds.size,bounds.get_center())
			detail.visibility_range_end = 145
			detail.visibility_range_end_margin = 10.0
		# The exported locators have an inverse parent translation, putting both
		# beams at the ship origin. Mount the lenses beside the actual forks.
		var back := model.find_child("LAMP_SPIKE_" + suffix,true,false) as Node3D
		var front := model.find_child("LAMP_LEG_F" + suffix,true,false) as Node3D
		back.position = Vector3(side * 0.64, -2.87, -0.54)
		front.position = Vector3(side * 0.54, -0.48, -0.72)
		for lamp in back.get_children():
			if lamp is SpotLight3D:
				# The strut fill follows the same deployment as the landing lamp.
				var fill := Kit.omni(back,Vector3(side*1.5,-0.3,-0.56),Color(0.70,0.84,1.0),1.45,5.4)
				fill.light_cull_mask = EXT_MASK
				fill.light_volumetric_fog_energy = 0.0
				fill.light_specular = 0.7
				lamp.set_meta("strut_fill",fill)
	return wings

class Clamp:
	var head: Node3D
	var rails: Array[Node3D] = []
	var stop: float

	func set_stroke(u: float) -> void:
		var extension := lerpf(3.4, BASE_X - stop, u)
		head.position.x = -extension
		# The two cylinders stay captured at both ends through the whole stroke.
		var end := -extension + 0.91
		for rail in rails:
			rail.position.x = (end - 0.95) * 0.5
			rail.scale.x = -0.95 - end

static func clamps(pad: Node3D) -> Array[Clamp]:
	var kit := parts(false)
	var group: Array[Clamp] = []
	var steel := Mats.solid(Color(0.48,0.54,0.61), 0.3, 0.7)
	var rail_mesh := Geo.cyl(0.124, 1.0, 12)
	for side in [-1.0, 1.0]:
		for target: Vector2 in CONTACTS:
			var c := Clamp.new()
			c.stop = target.x
			var mount := Kit.mi(pad,kit.ClampBase,null,Vector3(side*BASE_X,0,target.y),Vector3.ZERO,Vector3(side,1,1))
			c.head = Kit.mi(mount,kit.ClampJaw,null)
			_hardware(mount)
			_hardware(c.head as MeshInstance3D)
			for z in [-0.38,0.38]:
				var rail := Node3D.new()
				mount.add_child(rail)
				rail.position = Vector3(0,0.335,z)
				Kit.mi(rail,rail_mesh,steel,Vector3.ZERO,Vector3(0,0,90))
				c.rails.append(rail)
			var glow := Kit.omni(c.head, Vector3(0.55,0.95,-0.4), Color(1.0,0.66,0.37), 1.48, 5.1)
			glow.light_volumetric_fog_energy = 0.0
			glow.light_specular = .16
			glow.light_indirect_energy = 0.
			c.set_stroke(0.0)
			group.append(c)
	return group
