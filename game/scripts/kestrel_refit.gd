extends RefCounted
## Hardware at the authored pivots of vessel.glb. Port and starboard share the
## same mesh buffers. The Blender scene keeps starboard parts in assembly pose.
const Arc = preload("res://scripts/kestrel_arc.gd")
const Fairings = preload("res://scripts/kestrel_fairings.gd")
const ROOT := Arc.ROOT
const GEAR_PARTS := {"SPIKE_":"Bogie", "FOOT_":"Heel", "LEG_F":"Fork", "LEGLO_F":"Shoe"}
const EXT_MASK := 0xFFFFF & ~4
const BASE_X := 19.0
const ENAMEL = preload("res://assets/finishes/relay_0.png")
const RUBBER = preload("res://assets/finishes/relay_2.png")
const TITANIUM = preload("res://assets/finishes/relay_3.png")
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
				"mill_stock": TITANIUM if kind==2 else (RUBBER if kind==0 else ENAMEL),
				"kind": kind, "col": source.albedo_color, "col2": source.albedo_color,
				"rough": roughness, "wear": .25, "dust": .18})
		piece.set_surface_override_material(i, _hardware_materials[key])

# Mesh resources are immutable. Overrides, wings and actuators remain
# local to each ship, including a suspended chapter during a port visit.
const MODEL := "res://assets/models/kestrel_refit.glb"
static var _meshes := {}
static func parts() -> Dictionary:
	if not _meshes.is_empty(): return _meshes
	var scene: PackedScene = load(MODEL)
	var kit := scene.instantiate()
	var meshes := {}
	for n: MeshInstance3D in kit.find_children("*","MeshInstance3D",true,false):
		meshes[String(n.name)] = n.mesh
	kit.free()
	_meshes = meshes
	return _meshes

static func finish(piece: MeshInstance3D, coatings: Dictionary, kind := "trim") -> void:
	const KEYS := ["R7_Pearl","R7_Window","R7_Titanium","R7_Indigo","R7_Graphite"]
	for i in piece.mesh.get_surface_count():
		var original := piece.mesh.surface_get_material(i)
		if not original or not KEYS.has(original.resource_name): continue
		var key := original.resource_name + kind
		if not coatings.has(key):
			var mat := Mats.sm("kestrel_finish")
			var coating := KEYS.find(original.resource_name)
			mat.set_shader_parameter("finish",coating)
			mat.set_shader_parameter("drive_shell",kind=="drive")
			if kind=="drive" or coating!=1:
				var hot := (kind=="drive" and coating!=0) or coating==2 or coating==4
				mat.set_shader_parameter("skin_stock",Fairings.OXIDE if hot else Fairings.PLATING)
			if coating!=1:
				mat.set_shader_parameter("mill_stock",TITANIUM if coating==2 else ENAMEL)
			mat.set_shader_parameter("insignia",preload("res://assets/models/kestrel_insignia.svg"))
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
		plate.layers = 4
		plate.pixel_size = 0.0023
		plate.double_sided = false

class Wing:
	var side: float
	var rotor: Node3D
	var wash: SpotLight3D
	var arcs: Array[Arc] = []
	var nav: Node3D

	func pose(sweep: float) -> void:
		for arc in arcs: arc.pose(sweep)
		nav.position = arcs[0].frames[Arc.N].origin
		nav.visible = sweep < .93
		wash.visible = sweep > 0.01
		wash.light_energy = lerpf(1.5, 4.5, sweep)
		wash.transform = wash.transform.looking_at(Vector3(side*13,6,15))

	# Torque about local +Z needs an upward force on the +X blade.
	func fire(accel: float) -> void:
		for arc in arcs:
			var jet := arc.jet
			var thrust := -arc.sign_y * side * accel
			jet.visible = thrust > 0.055
			if jet.visible:
				for key in ["plume","core"]:
					(jet.get_meta(key) as ShaderMaterial).set_shader_parameter("throttle",clampf(thrust,0.1,1.0))

static func fit(model: Node3D, kit: Dictionary, coatings: Dictionary) -> Array[Wing]:
	bridge(model,kit.Bulkhead)
	# Keep the pressure liner, original controls and actuators inside the new skin.
	(model.find_child("Hull_FWD",true,false) as MeshInstance3D).visible = false
	for sail: MeshInstance3D in model.find_children("SAIL_*","MeshInstance3D",true,false):
		sail.mesh = null
	for piece: String in ["Monocoque","Halo","Radome"]:
		var trim := Kit.mi(model, kit[piece], null)
		trim.name = piece
		finish(trim,coatings,"body" if piece == "Monocoque" else "trim")
		if piece != "Halo": trim.layers = 2
	for nozzle: Node3D in model.find_children("ENGINE_*","Node3D",true,false):
		var size := float(nozzle.get_meta("extras").r) / 0.845
		var sleeve := Kit.mi(model,kit.Nacelle,null,Vector3(nozzle.position.x,nozzle.position.y,0),Vector3.ZERO,Vector3(size,size,1))
		finish(sleeve,coatings,"drive")
	Fairings.mount(model,kit.Monocoque)
	var wings: Array[Wing] = []
	var arc_mesh := Arc.surface()
	var arc_mat := ShaderMaterial.new()
	arc_mat.shader = preload("res://shaders/kestrel_arc.gdshader")
	arc_mat.set_shader_parameter("skin_stock",Fairings.PLATING)
	for side in [-1.0, 1.0]:
		var suffix := "L" if side < 0 else "R"
		var mirror := Vector3(side,1,1)
		var wing := Wing.new()
		wing.side = side
		wing.rotor = Node3D.new()
		wing.rotor.name = "Collar_" + suffix
		wing.rotor.position = ROOT * mirror
		wing.rotor.scale = mirror
		model.add_child(wing.rotor)
		var nav := model.find_child("NAVW_" + suffix,true,false) as Node3D
		nav.owner = null
		nav.reparent(wing.rotor,false)
		wing.nav = nav
		model.find_child("WING_IN_" + suffix,true,false).visible = false
		var shoulder := Kit.mi(model,kit.Inboard,null,Vector3(9,6,9)*mirror,Vector3.ZERO,mirror)
		finish(shoulder,coatings,"wing")
		for direction in [1.0,-1.0]:
			wing.arcs.append(Arc.new(wing.rotor,direction,arc_mesh,arc_mat))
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
		var wash := SpotLight3D.new()
		wash.name = "WingWash" + suffix
		wash.position = Vector3(side * 29.0, 14.5, 3.5)
		wash.light_color = Color(0.69, 0.83, 1.0)
		wash.spot_angle = 32.0
		wash.spot_range = 34.0
		wash.light_specular = 0.5
		wash.light_volumetric_fog_energy = 0.0
		wash.light_cull_mask = EXT_MASK
		model.add_child(wash)
		wing.wash = wash
		wings.append(wing)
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
	var kit := parts()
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
			var glow := Kit.omni(c.head, Vector3(0.55,0.95,-0.4), Color(1.0,0.61,0.31), 2.35, 6.2)
			glow.light_volumetric_fog_energy = 0.0
			glow.light_specular = 0.45
			c.set_stroke(0.0)
			group.append(c)
	return group
