extends RefCounted
## One four-metre course, wrapped around the right end of an elevation.
## X and Z point out of the two intersecting walls. Each kit sets the
## projection beyond its ribs, leaving both adjacent windows unobstructed.
const Forge = preload("res://scripts/relay_forge.gd")
const PROJECTION := [.371, .408, .337, .49, .47, .466, .212]
const GROUP := 7
static var _mesh: ArrayMesh
static var _finish: ShaderMaterial

static func finish(windows: ShaderMaterial) -> ShaderMaterial:
	if not _finish:
		_finish = ShaderMaterial.new()
		_finish.shader = preload("res://shaders/vesper/corner_trim.gdshader")
		for map in ["cast_face","cast_n","anodised","enamel_n","scuffs"]:
			_finish.set_shader_parameter(map,windows.get_shader_parameter(map))
	return _finish

# Recessed core, folded returns, two softened shoulders and a broad mitre.
# Shared normals at the shoulders turn the highlight without rounding the flats.
const SECTION := [
	Vector2(-.16,-.16),Vector2(-.16,.91),Vector2(-.115,.955),
	Vector2(-.029,.955),Vector2(.008,.916),Vector2(.051,.916),
	Vector2(.098,1.),Vector2(.545,1.),Vector2(.661,.952),
	Vector2(.952,.661),Vector2(1.,.545),Vector2(1.,.098),
	Vector2(.916,.051),Vector2(.916,.008),Vector2(.955,-.029),
	Vector2(.955,-.115),Vector2(.91,-.16),
]

static func _course(f: Forge, id: int, lo: float, hi: float, depth: float) -> void:
	var n := SECTION.size()
	var first := f._pos.size()
	var half_height := (hi-lo)*.5
	var rows := [lo,lo+.016,hi-.016,hi]
	if id in [1,2,3]:
		# A single patch can chip at a shoulder without disturbing the
		# mortar bed. The shader positions these rings along each block.
		var mid := lo+half_height
		rows = [lo,lo+.016,mid-.087,mid,mid+.052,hi-.016,hi]
	var stride := rows.size()
	# Unroll to a single UV chart. The join lies behind the backing wall.
	var path := 0.
	for i in n:
		var p: Vector2 = SECTION[i]
		var a := p - Vector2(SECTION[i-1])
		var b := Vector2(SECTION[(i+1)%n]) - p
		path += a.length()
		var d := (a.normalized()+b.normalized()).normalized()
		if i in [2,3,4,5,6,7]: d = Vector2.RIGHT
		if i in [8,9]: d = Vector2(1.,-1.).normalized()
		if i in [10,11,12,13,14,15]: d = Vector2.UP
		for j in stride:
			var end := j==0 or j==stride-1
			var y: float = rows[j]
			var q := p*(.894 if end else depth)
			f._pos.append(Vector3(q.x,y,q.y))
			f._nor.append(Vector3(-d.y,(-1. if j==0 else 1.) if end else 0.,d.x).normalized())
			f._uv.append(Vector2(path,y-lo-half_height))
			f._uv2.append(Vector2(id,half_height))
		if i>0:
			for j in stride-1:
				var k := first+stride*(i-1)+j
				f._idx.append_array([k,k+1,k+stride,k+stride,k+1,k+stride+1])
	# The recessed core closes each joint and both ends of the stack.
	if id!=0: return
	for i in range(1,n-1):
		var k := first+4*i
		f._idx.append_array([first,k,k+4,first+3,k+7,k+3])

static func mesh() -> ArrayMesh:
	if _mesh: return _mesh
	var f := Forge.new()
	_course(f,0,.0,4.,.911)
	_course(f,1,.012,1.206,1.)
	_course(f,2,1.224,2.455,1.)
	_course(f,3,2.473,3.706,1.)
	_course(f,4,3.728,3.988,1.053)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = f._pos
	data[Mesh.ARRAY_NORMAL] = f._nor
	data[Mesh.ARRAY_TEX_UV] = f._uv
	data[Mesh.ARRAY_TEX_UV2] = f._uv2
	data[Mesh.ARRAY_INDEX] = f._idx
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return _mesh
