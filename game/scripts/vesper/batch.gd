extends RefCounted
const Forge = preload("res://scripts/relay_forge.gd")
const GroundContacts = preload("res://scripts/vesper/ground_contacts.gd")
const LampReturn = preload("res://scripts/vesper/lamp_return.gd")
## One draw per material per city block. Keep transforms small and local even
## at the edge of the city. Only near structural metal gets the cut profile.
static var _profile: ArrayMesh
var fabrication_key := 0.
var exposure := 1.
var root := Node3D.new()
var shell: Material
var horizon_material: Material
var glow: Material
var cube: BoxMesh
var buffers := {}
var body: StaticBody3D
var shapes: Dictionary
var frontages: Image
var ground: GroundContacts

# One 24-vertex die shared by the entire city. Join the six flats with
# twelve strips and eight three-way corners, reusing the face normals.
# hardscape fits these strips to a metric radius *after* instance scaling.
# A plain box still costs just 12 triangles on the outer rings.
static func profile() -> ArrayMesh:
	if _profile: return _profile
	var f := Forge.new()
	f.box(Vector3.ZERO,Vector3.ONE)
	var lookup := {}
	for i in 24:
		var corner := f._pos[i].sign()
		var axis := f._nor[i]
		lookup[Vector3i(corner+axis)] = i
		f._pos[i] = corner*.4+axis*.1
		f._uv[i] = Vector2(2.,0.)
	for pair in [[Vector3.RIGHT,Vector3.UP],[Vector3.UP,Vector3.BACK],[Vector3.BACK,Vector3.RIGHT]]:
		for i: float in [-1.,1.]:
			for j: float in [-1.,1.]:
				var u: Vector3 = pair[0]*i
				var v: Vector3 = pair[1]*j
				var t := u.cross(v)
				var a: int = lookup[Vector3i(u*2.+v-t)]
				var b: int = lookup[Vector3i(u+v*2.-t)]
				var c: int = lookup[Vector3i(u*2.+v+t)]
				var d: int = lookup[Vector3i(u+v*2.+t)]
				f._idx.append_array([a,c,b,b,c,d])
	for x in [-1,1]:
		for y in [-1,1]:
			for z in [-1,1]:
				var a: int = lookup[Vector3i(2*x,y,z)]
				var b: int = lookup[Vector3i(x,2*y,z)]
				var c: int = lookup[Vector3i(x,y,2*z)]
				f._idx.append_array([a,c,b] if x*y*z>0 else [a,b,c])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = f._pos
	data[Mesh.ARRAY_NORMAL] = f._nor
	data[Mesh.ARRAY_TEX_UV] = f._uv
	data[Mesh.ARRAY_INDEX] = f._idx
	_profile = ArrayMesh.new()
	_profile.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return _profile

# On near blocks, retain two rows of metre-space data for each facade.
# The wet road can then see the same illuminated signs as the camera.
func register_sign(side: int, x: float, span: float, width: float, h: float, page: int, tint: Color, blade: float) -> void:
	if not frontages:
		frontages = Image.create(384,8,false,Image.FORMAT_RGBAH)
		root.set_meta("frontages",frontages)
	var first := roundi(192.+2.*x-span)
	var rect := Rect2i(first,side*2,roundi(192.+2.*x+span)-first,1)
	frontages.fill_rect(rect,Color(x,h,width,page))
	rect.position.y += 1
	frontages.fill_rect(rect,Color(tint.srgb_to_linear(),blade))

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
	# Only static, upright faces that actually meet the pavement. Do not use
	# collision boxes: those also span voids below benches and awnings.
	if ground and material!=glow and size.y>.074 and absf(center.y-.5*size.y-.12)<.021:
		if absf(axes.x.z)<.001: ground.put(center,size)
		elif absf(axes.x.x)<.001: ground.put(center,Vector3(size.z,size.y,size.x))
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
	if nearby and buffers.has(glow): LampReturn.catalogue(root,buffers[glow])
	for mat in buffers:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = profile() if nearby and mat==shell else cube
		mm.instance_count = buffers[mat].size() >> 4
		if mat==horizon_material:
			var page:=preload("res://scripts/city_horizon.gd").new()
			page.upload(mm,buffers[mat])
			root.set_meta(&"horizon",page)
		else:
			mm.buffer = buffers[mat]
		var instances := MultiMeshInstance3D.new()
		instances.multimesh = mm
		instances.material_override = mat
		if mat==shell:
			instances.set_instance_shader_parameter("lot",fabrication_key)
			instances.set_instance_shader_parameter("outdoor_wear",exposure)
			if nearby: root.set_meta("casework",mm)
		if not nearby or mat == glow:
			instances.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instances)
	return root
