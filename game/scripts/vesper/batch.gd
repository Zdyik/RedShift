extends RefCounted
const Forge = preload("res://scripts/relay_forge.gd")
## One draw per material per city block. Keep transforms small and local even
## at the edge of the city. All four builders share this palette and cube.
var root := Node3D.new()
var shell: Material
var glow: Material
var cube: BoxMesh
var buffers := {}
var body: StaticBody3D
var shapes: Dictionary

# Short-range displays and lobby fittings already have a visibility cutoff.
# Upload the forge mesh once, skipping offline simplification during streaming.
static func near_mesh(f: Forge) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = f._pos
	data[Mesh.ARRAY_NORMAL] = f._nor
	data[Mesh.ARRAY_COLOR] = f._col
	data[Mesh.ARRAY_TEX_UV] = f._uv
	data[Mesh.ARRAY_TEX_UV2] = f._uv2
	data[Mesh.ARRAY_CUSTOM0] = f._pay
	data[Mesh.ARRAY_INDEX] = f._idx
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},
			Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return result

func _init(palette: Dictionary) -> void:
	shell = palette.shell
	glow = palette.glow
	cube = palette.cube
	shapes = palette.shapes

func box(center: Vector3, size: Vector3, color: Color, material: Material = null, yaw := 0.0) -> void:
	var axes := Basis.IDENTITY if yaw == 0.0 else Basis(Vector3.UP, yaw)
	_put(center, axes.x * size.x, axes.y * size.y, axes.z * size.z, color, material)

func beam(a: Vector3, b: Vector3, width: float, depth: float, color: Color, material: Material = null) -> void:
	var axis := b - a
	var side := axis.cross(Vector3.UP if absf(axis.y) < axis.length() * 0.99 else Vector3.BACK).normalized()
	_put((a + b) * 0.5, side * width, axis, side.cross(axis).normalized() * depth, color, material)

func _put(at: Vector3, x: Vector3, y: Vector3, z: Vector3, tint: Color, mat: Material) -> void:
	if mat == null: mat = shell
	if not buffers.has(mat): buffers[mat] = PackedFloat32Array()
	var data: PackedFloat32Array = buffers[mat]
	var c := tint.srgb_to_linear()
	# MultiMesh stores three rows of the affine transform, then RGBA.
	data.append_array(PackedFloat32Array([
		x.x, y.x, z.x, at.x, x.y, y.y, z.y, at.y, x.z, y.z, z.z, at.z,
		c.r, c.g, c.b, c.a]))

func solid(center: Vector3, size: Vector3) -> void:
	if not body:
		body = StaticBody3D.new()
		root.add_child(body)
	var shape: BoxShape3D = shapes.get(size)
	if not shape:
		shape = BoxShape3D.new()
		shape.size = size
		# Cache repeated footprints, but bound the cache for arbitrary street details.
		if shapes.size() < 512: shapes[size] = shape
	var owner := body.create_shape_owner(body)
	body.shape_owner_set_transform(owner, Transform3D(Basis.IDENTITY, center))
	body.shape_owner_add_shape(owner, shape)

func finish(nearby: bool) -> Node3D:
	for mat in buffers:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = cube
		mm.instance_count = buffers[mat].size() >> 4
		mm.buffer = buffers[mat]
		var instances := MultiMeshInstance3D.new()
		instances.multimesh = mm
		instances.material_override = mat
		if not nearby or mat == glow:
			instances.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instances)
	return root
