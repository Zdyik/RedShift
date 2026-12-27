extends RefCounted
## Planar contact receivers for cabinets, benches and counters. All sizes
## are in metres. The contact footprint is independent of the fade radius.
const Batch = preload("batch.gd")
const BIAS := .00055
const SHADER = preload("counter_contact.gdshader")
var _vertices := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _normals := PackedVector3Array()
var _faces := PackedInt32Array()

static func material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	# The shop glass reflects the street in a later transparent pass.
	mat.render_priority = -2
	return mat

static func _data(width: float, length: float, halo: float, round_base: bool, strength: float) -> Color:
	return Color(width/(width+2.*halo),length/(length+2.*halo),float(round_base),strength)

# Individual, placed items use one existing MultiMesh stream.
static func place(b: Batch, foot: Vector3, axes: Basis, width: float, length: float,
		halo: float, round_base := false, strength := .42) -> void:
	if not b.palette.has("contact"):
		var mesh := PlaneMesh.new()
		mesh.size = Vector2.ONE
		b.palette.meshes.contact_pad = mesh
		b.palette.contact = material()
	var encoded := _data(width,length,halo,round_base,strength)
	# Batch.part accepts an artist's sRGB colour. Undo that conversion for
	# this linear payload, just as the assembled cabinet does below.
	b.part("contact_pad",foot+axes.y*BIAS,Vector3(width+2.*halo,1.,length+2.*halo),
		encoded.linear_to_srgb(),"contact",axes)

# Shop contents are authored in local coordinates and cached per trade.
# Store all the imprints as a single additional surface of the same mesh.
func mark(pose: Transform3D, width: float, length: float, halo: float,
		round_base := false, strength := .42) -> void:
	var i := _vertices.size()
	var encoded := _data(width,length,halo,round_base,strength)
	for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var local := (uv-Vector2(.5,.5))*Vector2(width+2.*halo,length+2.*halo)
		_vertices.append(pose*Vector3(local.x,BIAS,local.y))
		_colors.append(encoded)
		_uvs.append(uv)
		_normals.append(pose.basis.y)
	_faces.append_array(PackedInt32Array([i,i+1,i+2,i+1,i+3,i+2]))

func apply_to(mesh: ArrayMesh, mat: ShaderMaterial) -> void:
	if _faces.is_empty(): return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _faces
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	_vertices.clear()
	_colors.clear()
	_normals.clear()
	_uvs.clear()
	_faces.clear()
