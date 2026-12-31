class_name ShipModel
extends RefCounted
## Loads Blender-built hero models (GLB) and dresses them for the game: swaps the placeholder
## materials for the ship shader (with the baked AO/edge/cavity masks), attaches engine effects,
## navigation lights and, for the courier, the flight-deck shell (floor, bulkhead, glass).

static var _mats := {}
static var _fits := {}          # imported mesh -> the same mesh with its panels measured

static func paint(name: String, masks: Texture2D) -> Material:
	var key := name + str(masks.get_instance_id() if masks else 0)
	if _mats.has(key): return _mats[key]
	var m: Material
	match name:
		"PAINT_WHITE": m = Mats.sm("ship", {"base_col": Color(0.74, 0.75, 0.76), "metallic": 0.1, "roughness": 0.34, "wear_amt": 0.6, "grime_amt": 0.45, "masks": masks})
		"PAINT_GOLD": m = Mats.sm("ship", {"base_col": Color(0.83, 0.62, 0.3), "metallic": 0.95, "roughness": 0.28, "wear_amt": 0.3, "grime_amt": 0.2, "masks": masks})
		"PAINT_CHARCOAL": m = Mats.sm("ship", {"base_col": Color(0.15, 0.16, 0.17), "chip_col": Color(0.42, 0.41, 0.4), "metallic": 0.35, "roughness": 0.48, "wear_amt": 0.9, "grime_amt": 0.5, "grime_col": Color(0.07, 0.065, 0.06), "masks": masks})
		"PAINT_ORANGE": m = Mats.sm("ship", {"base_col": Color(0.95, 0.47, 0.1), "metallic": 0.05, "roughness": 0.42, "wear_amt": 1.0, "grime_amt": 0.6, "masks": masks})
		"PAINT_CARGO": m = Mats.sm("ship", {"base_col": Color(0.55, 0.5, 0.42), "metallic": 0.1, "roughness": 0.55, "wear_amt": 1.0, "grime_amt": 1.0, "streak_amt": 0.9, "masks": masks})
		"METAL_DARK": m = Mats.sm("ship", {"base_col": Color(0.09, 0.09, 0.1), "chip_col": Color(0.3, 0.3, 0.31), "metallic": 0.85, "roughness": 0.38, "wear_amt": 0.6, "grime_amt": 0.4, "tone_amt": 0.4, "grime_col": Color(0.04, 0.04, 0.04), "masks": masks})
		"METAL_NOZZLE": m = Mats.sm("ship", {"base_col": Color(0.24, 0.21, 0.19), "chip_col": Color(0.5, 0.42, 0.36), "metallic": 0.95, "roughness": 0.3, "wear_amt": 0.5, "grime_amt": 0.7, "grime_col": Color(0.05, 0.035, 0.03), "masks": masks})
		"EMIT_CYAN": m = Mats.fixture(Color(0.05, 0.2, 0.25), 0.3, 0.0, Color(0.35, 0.9, 1.0), 3.0)
		"DECAL_DARK": m = Mats.sm("ship", {"base_col": Color(0.07, 0.07, 0.075), "metallic": 0.1, "roughness": 0.6, "wear_amt": 1.0, "grime_amt": 0.4, "tone_amt": 0.0, "masks": masks})
		"PAINT_GRAPHITE": m = Mats.sm("ship", {"base_col": Color(0.085, 0.09, 0.095), "chip_col": Color(0.36, 0.36, 0.37), "metallic": 0.45, "roughness": 0.42, "wear_amt": 0.7, "grime_amt": 0.45, "grime_col": Color(0.04, 0.04, 0.04), "masks": masks})
		"PAINT_GREY": m = Mats.sm("ship", {"base_col": Color(0.24, 0.25, 0.26), "chip_col": Color(0.45, 0.45, 0.46), "metallic": 0.4, "roughness": 0.45, "wear_amt": 0.75, "grime_amt": 0.55, "grime_col": Color(0.06, 0.06, 0.06), "masks": masks})
		"INT_PANEL": m = Mats.sm("ship", {"base_col": Color(0.5, 0.51, 0.52), "chip_col": Color(0.3, 0.3, 0.31), "metallic": 0.2, "roughness": 0.5, "wear_amt": 0.5, "grime_amt": 0.6, "streak_amt": 0.2, "micro": 0.2, "lined": 3.9, "masks": masks})
		"INT_DARK": m = Mats.sm("ship", {"lined": 3.9, "base_col": Color(0.12, 0.125, 0.13), "chip_col": Color(0.35, 0.35, 0.36), "metallic": 0.5, "roughness": 0.42, "wear_amt": 0.6, "grime_amt": 0.4, "streak_amt": 0.1, "masks": masks})
		"FLOOR": m = Mats.sm("floor", {"kind": 1, "col_a": Color(0.16, 0.165, 0.17), "col_b": Color(0.12, 0.125, 0.13), "tile": 0.6, "grime": 0.6, "wet": 0.0, "line_col": Color(0.04, 0.04, 0.04)})
		"FABRIC": m = Mats.sm("interior", {"kind": 3, "col": Color(0.18, 0.15, 0.13), "rough": 0.6})
		"PAINT_STATION": m = Mats.sm("ship", {"base_col": Color(0.55, 0.555, 0.56), "chip_col": Color(0.3, 0.3, 0.31), "metallic": 0.55, "roughness": 0.4, "wear_amt": 0.7, "grime_amt": 0.8, "masks": masks})
		"EMIT_WHITE": m = Mats.fixture(Color(0.3, 0.3, 0.3), 0.3, 0.0, Color(0.85, 0.92, 1.0), 4.5)
		"EMIT_AMBER": m = Mats.fixture(Color(0.4, 0.2, 0.05), 0.3, 0.0, Color(1.0, 0.55, 0.18), 5.0)
		"HAZARD": m = Mats.sm("hull", {"base_col": Color(0.85, 0.6, 0.1), "alt_col": Color(0.85, 0.6, 0.1), "accent_col": Color(0.85, 0.6, 0.1), "accent": 1.0, "hazard": 1.0, "scale": 0.7, "grime": 0.5, "wear": 0.5, "metal": 0.3, "rough": 0.55, "groove": 0.0})
		_: m = Mats.sm("ship", {"masks": masks})
	_mats[key] = m
	return m

static func dress(root: Node, masks: Texture2D, overrides := {}) -> void:
	if root is MeshInstance3D: dress_mesh(root, masks, overrides)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		dress_mesh(mi, masks, overrides)

static func dress_mesh(mi: MeshInstance3D, masks: Texture2D, overrides := {}) -> void:
	var coats: Array[Material] = []
	var panelled := false
	for i in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(i)
		var nm := src.resource_name if src else ""
		var coat: Material = overrides[nm] if overrides.has(nm) else paint(nm, masks)
		coats.append(coat)
		panelled = panelled or coat is ShaderMaterial and coat.shader == Mats.shader("res://shaders/ship.gdshader")
	if panelled: mi.mesh = _fitted(mi.mesh)
	for i in coats.size(): mi.set_surface_override_material(i, coats[i])

## The same mesh with the size of every flat panel written into it, so ship.gdshader can give each one its
## own rim and screws (native/src/face_fitter.cpp). Without the extension the panels stay plain.
static func _fitted(mesh: Mesh) -> Mesh:
	if not ClassDB.class_exists("FaceFitter"): return mesh
	if not _fits.has(mesh): _fits[mesh] = ClassDB.class_call_static("FaceFitter", "fit", mesh, 0.12)
	return _fits[mesh]

## Instance a dressed station/structure model (cached scene + masks).
static func instance(name: String, overrides := {}) -> Node3D:
	var ps: PackedScene = load("res://assets/models/%s.glb" % name)
	var n: Node3D = ps.instantiate()
	var mp := "res://assets/models/%s_masks.png" % name
	dress(n, load(mp) if ResourceLoader.exists(mp) else null, overrides)
	return n

static func available(name: String) -> bool:
	return ResourceLoader.exists("res://assets/models/%s.glb" % name)

## The courier with engines, lights and flight-deck shell. interior: "simple" | "none" (see Kit.courier)
static func courier(interior := "simple") -> Node3D:
	var ps: PackedScene = load("res://assets/models/courier.glb")
	var root := Node3D.new(); root.name = "Courier"
	var model: Node3D = ps.instantiate()
	root.add_child(model)
	var masks: Texture2D = load("res://assets/models/courier_masks.png") if ResourceLoader.exists("res://assets/models/courier_masks.png") else null
	dress(model, masks)
	var blue := Color(0.38, 0.7, 1.0)
	for n in model.find_children("*", "Node3D", true, false):
		var nm: String = n.name
		var p: Vector3 = n.position
		if nm.begins_with("ENGINE_"):
			var ex: Dictionary = n.get_meta("extras", {})
			var r: float = float(ex.get("r", {"ENGINE_main": 1.6, "ENGINE_upper": 0.95, "ENGINE_lower": 1.15}.get(nm, 1.2)))
			var l: float = float(ex.get("len", {"ENGINE_main": 26.0, "ENGINE_upper": 18.0, "ENGINE_lower": 20.0}.get(nm, 20.0)))
			Kit.engine(root, p, r, blue, l, Vector3.BACK, 5.0 if nm == "ENGINE_main" else 4.0, true)
		elif nm == "NAV_red": Kit.beacon(root, p, Color(1, 0.2, 0.15), 0.12, 8.0)
		elif nm == "NAV_green": Kit.beacon(root, p, Color(0.2, 1, 0.4), 0.12, 8.0)
		elif nm == "NAV_white": Kit.beacon(root, p, Color(1, 1, 1), 0.08, 6.0)
		elif nm == "NAV_top": Kit.beacon(root, p, Color(1, 0.3, 0.2), 0.08, 10.0)
	Kit._cockpit_shell(root, null, null, null, interior, false)
	# painted markings as surface-hugging labels (no shadow, follow the sloped forward hull)
	Ui.init()
	for side in [-1.0, 1.0]:
		var nrm := Vector3(side * cos(deg_to_rad(5.8)), sin(deg_to_rad(5.8)), 0).normalized()
		for spec in [["KESTREL-7", Vector3(side * 2.6, 0.3, -3.6), 1050, Color(0.07, 0.07, 0.075)], ["NO STEP  ·  RCS", Vector3(side * 2.75, 1.12, -0.4), 300, Color(0.08, 0.08, 0.085)], ["CAUTION  ·  THRUSTER WASH", Vector3(side * 2.75, 1.0, -6.5), 260, Color(0.85, 0.42, 0.08)]]:
			var l := Label3D.new(); l.text = spec[0]; l.font = Kit.Type.DIN; l.font_size = 192; l.pixel_size = 0.0004 * spec[2] / 192.
			l.modulate = spec[3]; l.shaded = true; l.double_sided = false; l.outline_size = 0
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			l.basis = Basis.looking_at(-nrm, Vector3.UP)
			l.position = spec[1] + nrm * 0.005
			Kit.Type.apply(l,"paint")
			root.add_child(l)
	return root
