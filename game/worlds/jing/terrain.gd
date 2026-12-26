extends Node3D
## Nested square terrain patches. Vertex positions are patch-local, so physics
## and rendering keep metre-scale detail even at opposite ends of the atlas.
const Atlas = preload("atlas.gd")
const N := 32
const STEP := N + 1
const ROOT := 2048
const LOW := 64
var atlas: Atlas
var surface := ShaderMaterial.new()
var tiles := {}
var wanted := {}
var pending: Array[Vector3i] = []
var indices := PackedInt32Array()
var border := PackedInt32Array()
var ground_indices := PackedInt32Array()
var offset := Vector2.ZERO
var water := MeshInstance3D.new()

func setup(data: Atlas) -> void:
	atlas = data
	surface.shader = preload("land.gdshader")
	surface.set_shader_parameter("meadow", preload("res://assets/surfaces/sparse_grass_diff_1k.jpg"))
	surface.set_shader_parameter("stone", preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	surface.set_shader_parameter("detail", preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	surface.set_shader_parameter("cliff",preload("materials/mossy_rock_diff_1k.jpg"))
	surface.set_shader_parameter("cliff_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	surface.set_shader_parameter("cliff_rough",preload("materials/mossy_rock_rough_1k.jpg"))
	if atlas.photo:
		surface.set_shader_parameter("photo",true)
		surface.set_shader_parameter("wall",load("res://worlds/jing/materials/rock_face_diff_2k.jpg"))
		surface.set_shader_parameter("wall_n",load("res://worlds/jing/materials/rock_face_nor_gl_2k.jpg"))
		surface.set_shader_parameter("wall_rough",load("res://worlds/jing/materials/rock_face_rough_2k.jpg"))
		surface.set_shader_parameter("turf_n",load("res://assets/surfaces/sparse_grass_nor_gl_1k.jpg"))
		surface.set_shader_parameter("stone",preload("materials/scans/stone_pathway_diff_2k.jpg"))
		surface.set_shader_parameter("detail",preload("materials/scans/stone_pathway_nor_gl_2k.jpg"))
		surface.set_shader_parameter("paving_arm",preload("materials/scans/stone_pathway_arm_2k.jpg"))
		surface.set_shader_parameter("soil",preload("materials/scans/dirt_aerial_02_diff_1k.jpg"))
		surface.set_shader_parameter("soil_n",preload("materials/scans/dirt_aerial_02_nor_gl_1k.jpg"))
		surface.set_shader_parameter("soil_arm",preload("materials/scans/dirt_aerial_02_arm_1k.jpg"))
		surface.set_shader_parameter("mulch",preload("materials/scans/mud_forest_diff_2k.jpg"))
		surface.set_shader_parameter("mulch_n",preload("materials/scans/mud_forest_nor_gl_2k.jpg"))
		surface.set_shader_parameter("mulch_arm",preload("materials/scans/mud_forest_arm_2k.jpg"))
	for y in N:
		for x in N:
			var k := x + y * STEP
			indices.append_array(PackedInt32Array([k, k+1, k+STEP, k+1, k+STEP+1, k+STEP]))
	ground_indices = indices.duplicate()
	for i in N: border.append(i)
	for i in N: border.append(N + i * STEP)
	for i in N: border.append(STEP * STEP - 1 - i)
	for i in N: border.append((N - i) * STEP)
	for i in border.size():
		var j := (i + 1) % border.size()
		var a := STEP * STEP + i
		var b := STEP * STEP + j
		indices.append_array(PackedInt32Array([border[i], a, b, border[i], b, border[j]]))
	var mat := ShaderMaterial.new()
	mat.shader = preload("water.gdshader")
	if atlas.photo: mat.shader = preload("photo_water.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(10500, 10500)
	plane.material = mat
	water.mesh = plane
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# The deepest stretches can be forded at waist height.
	var ford := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	shape.position.y = -0.83
	ford.add_child(shape)
	add_child(ford)

func rebase(new_offset: Vector2) -> void:
	offset = new_offset
	surface.set_shader_parameter("origin", offset)
	water.mesh.material.set_shader_parameter("origin", offset)
	for k: Vector3i in tiles:
		tiles[k].position = Vector3(k.x - offset.x, 0, k.y - offset.y)

func plan(at: Vector2) -> void:
	water.position = Vector3(at.x - offset.x, 0, at.y - offset.y)
	wanted.clear()
	pending.clear()
	var start := Vector2i(((at - Vector2.ONE * 4352) / ROOT).floor())
	var end := Vector2i(((at + Vector2.ONE * 4352) / ROOT).floor())
	for j in range(start.y, end.y + 1):
		for i in range(start.x, end.x + 1):
			_visit(i * ROOT, j * ROOT, ROOT, at)
	pending.sort_custom(func(a: Vector3i, b: Vector3i):
		return Vector2(a.x, a.y).distance_squared_to(at) > Vector2(b.x, b.y).distance_squared_to(at))
	if pending.is_empty(): advance()

func planned_resolution(p: Vector2) -> int:
	var size := LOW
	while size < ROOT:
		var base := (p / size).floor() * size
		if wanted.has(Vector3i(int(base.x), int(base.y), size)): return size
		size *= 2
	return ROOT

func _visit(x: int, z: int, size: int, at: Vector2) -> void:
	var dx := maxf(0, absf(at.x - x - size * 0.5) - size * 0.5)
	var dz := maxf(0, absf(at.y - z - size * 0.5) - size * 0.5)
	var refine := 3.04 if atlas.photo and size in [512,1024] else 1.18
	if size > LOW and dx * dx + dz * dz < size * size * refine:
		var half := size >> 1
		_visit(x, z, half, at)
		_visit(x + half, z, half, at)
		_visit(x, z + half, half, at)
		_visit(x + half, z + half, half, at)
	else:
		var key := Vector3i(x, z, size)
		wanted[key] = true
		if not tiles.has(key): pending.append(key)

func advance() -> void:
	if not pending.is_empty(): _build(pending.pop_back())
	if pending.is_empty():
		for key in tiles.keys():
			if not wanted.has(key):
				tiles[key].queue_free()
				tiles.erase(key)

func _build(k: Vector3i) -> void:
	var stride := k.z / float(N)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var masks := PackedVector2Array()
	var fields := PackedVector2Array()
	var colors := PackedColorArray()
	var heights := PackedFloat32Array()
	var vcount := STEP * STEP + border.size()
	verts.resize(vcount)
	normals.resize(vcount)
	masks.resize(vcount)
	fields.resize(vcount)
	colors.resize(vcount)
	heights.resize((STEP + 2) * (STEP + 2))
	for j in range(-1, STEP + 1):
		for i in range(-1, STEP + 1):
			var p := Vector2(k.x + i * stride, k.y + j * stride)
			var data := atlas.sample(p)
			heights[(j + 1) * (STEP + 2) + i + 1] = data.x
			if i < 0 or j < 0 or i == STEP or j == STEP: continue
			var idx := j * STEP + i
			verts[idx] = Vector3(i * stride, data.x, j * stride)
			masks[idx] = Vector2(data.y, data.z)
			var site: Dictionary = atlas.sites[atlas.cell(p)]
			var field := atlas.field(site,p,data.y)
			var level := atlas.terrace(p-site.pos) if field > 0. else 0.
			fields[idx] = Vector2(field,level)
			colors[idx] = Color(0.5 + atlas.woods.get_noise_2d(p.x, p.y) * 0.48, smoothstep(4000, 18000, -p.x), 0.)
	for j in STEP:
		for i in STEP:
			var idx := (j + 1) * (STEP + 2) + i + 1
			normals[j * STEP + i] = Vector3(heights[idx-1] - heights[idx+1], stride * 2.0,
				heights[idx-STEP-2] - heights[idx+STEP+2]).normalized()
			if atlas.photo:
				# Sign of the discrete Laplacian separates collecting hollows from
				# exposed crests. Use the padded border at terrain seams too.
				var lap := heights[idx-1] + heights[idx+1] + heights[idx-STEP-2] + heights[idx+STEP+2] - 4.*heights[idx]
				colors[j * STEP + i].b = clampf(.5 + .74*lap/stride,0.,1.)
	# Overlapping skirts only in the render mesh. No vertical collision ridges.
	for j in border.size():
		var i := STEP * STEP + j
		verts[i] = verts[border[j]] - Vector3.UP * minf(350, stride * 5.0)
		normals[i] = normals[border[j]]
		masks[i] = masks[border[j]]
		fields[i] = fields[border[j]]
		colors[i] = colors[border[j]]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = masks
	arrays[Mesh.ARRAY_TEX_UV2] = fields
	arrays[Mesh.ARRAY_INDEX] = indices
	var inst := MeshInstance3D.new()
	inst.mesh = ArrayMesh.new()
	inst.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	inst.material_override = surface
	inst.position = Vector3(k.x - offset.x, 0, k.y - offset.y)
	inst.name = "Land_%d_%d_%d" % [k.x, k.y, k.z]
	inst.set_meta("h", heights)
	if k.z == LOW:
		var triangles := PackedVector3Array()
		triangles.resize(ground_indices.size())
		for i in ground_indices.size(): triangles[i] = verts[ground_indices[i]]
		var shape := CollisionShape3D.new()
		shape.shape = ConcavePolygonShape3D.new()
		shape.shape.set_faces(triangles)
		var body := StaticBody3D.new()
		body.add_child(shape)
		inst.add_child(body)
	add_child(inst)
	tiles[k] = inst

# Place roots on the same triangles as the visible surface, including over
# steep slopes where an analytic height is too high for a coarse mesh.
func height(p: Vector2) -> float:
	var size := LOW
	while size <= ROOT:
		var cell := (p / size).floor()
		var key := Vector3i(int(cell.x * size), int(cell.y * size), size)
		if tiles.has(key):
			var sub := (p / size - cell) * N
			var uv := sub - sub.floor()
			var idx := (int(sub.y) + 1) * (STEP + 2) + int(sub.x) + 1
			var h: PackedFloat32Array = tiles[key].get_meta("h")
			if uv.x + uv.y < 1.0:
				return h[idx] * (1 - uv.x - uv.y) + h[idx+1] * uv.x + h[idx+STEP+2] * uv.y
			return h[idx+STEP+3] * (uv.x + uv.y - 1) + h[idx+1] * (1 - uv.y) + h[idx+STEP+2] * (1 - uv.x)
		size *= 2
	return atlas.sample(p).x
