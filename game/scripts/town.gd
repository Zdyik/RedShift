extends RefCounted
## Stands what art/town made: buildings, street furniture, the platforms and trains of Line 3. Each is one mesh
## of up to four surfaces (solid, glass, prints, projections) with its own light stored in it, so it costs three or four draws, needs
## no lamps and looks the same on every quality setting.
const Finish := preload("res://scripts/relay_finish.gd")
const PATH := "res://assets/town/%s.res"
static var _coats := {}
static var _meshes := {}
static var stood := []                    # what stands where in the street: [name, transform], read by art/town/ground.gd

static func coat(kind: String, air := 1.) -> Material:
	var key := "%s%.1f" % [kind, air]
	if not _coats.has(key):
		var m: ShaderMaterial = Finish.material({"solid": "town", "glass": "town_glass", "art": "town_art", "holo": "town_holo"}[kind], 2, {"air": air})
		if kind in ["art", "holo"]: m.set_shader_parameter("art", load("res://assets/town/town_signs.webp"))
		_coats[key] = m
	return _coats[key]

static func mesh(name: String) -> ArrayMesh:
	if not _meshes.has(name): _meshes[name] = load(PATH % name)
	return _meshes[name]

static func dress(mi: GeometryInstance3D, m: Mesh, air := 1.) -> void:
	for i in m.get_surface_count(): m.surface_set_material(i, coat((m as ArrayMesh).surface_get_name(i), air))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func stand(parent: Node3D, name: String, xf: Transform3D, range_end := 0., air := 1.) -> MeshInstance3D:
	stood.append([name, xf])
	var mi := MeshInstance3D.new()
	mi.name = name.to_pascal_case(); mi.mesh = mesh(name); mi.transform = xf
	dress(mi, mi.mesh, air)
	if range_end > 0.: mi.visibility_range_end = range_end; mi.visibility_range_end_margin = range_end * .06
	parent.add_child(mi)
	return mi

## Many of one thing, in blocks along the street so that far ones can be left out.
## Storeys: the same thing thousands of times, with a plainer copy ('far') that takes over at 'near' metres.
static func stack(parent: Node3D, title: String, name: String, spots: Array, range_end: float, cell := 93., shadows := false, far := "", near := 0.) -> void:
	var blocks := {}
	for f: Transform3D in spots:
		var key := Vector3i((f.origin / cell).round())
		if not blocks.has(key): blocks[key] = []
		blocks[key].append(f)
	for key in blocks:
		for part in ([name] if far == "" else [name, far]):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh(part); mm.instance_count = blocks[key].size()
			for i in blocks[key].size(): mm.set_instance_transform(i, blocks[key][i])
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s%s_%d_%d_%d" % [title, "Far" if part == far else "", key.x, key.y, key.z]; mi.multimesh = mm
			dress(mi, mm.mesh, 0.)
			if shadows and (far == "" or part == far): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if far != "" and part == name: mi.visibility_range_end = near
			else:
				if part == far: mi.visibility_range_begin = near
				mi.visibility_range_end = range_end
			if range_end > 450.: mi.lod_bias = .45
			parent.add_child(mi)

static func rows(parent: Node3D, name: String, spots: Array, range_end := 160., cell := 60.) -> void:
	var blocks := {}
	for f: Transform3D in spots:
		stood.append([name, f])
		var key := Vector3i((f.origin / cell).round())
		if not blocks.has(key): blocks[key] = []
		blocks[key].append(f)
	for key in blocks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh(name); mm.instance_count = blocks[key].size()
		for i in blocks[key].size(): mm.set_instance_transform(i, blocks[key][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s_%d_%d" % [name.to_pascal_case(), key.x, key.z]; mi.multimesh = mm
		dress(mi, mm.mesh)
		if range_end > 0.: mi.visibility_range_end = range_end; mi.visibility_range_end_margin = range_end * .06
		parent.add_child(mi)
