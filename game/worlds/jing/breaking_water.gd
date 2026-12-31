extends RefCounted
## Each short ligament tears into 16 ballistic beads in one draw.
## The source remains in local space across an atlas rebase. No per-frame
## CPU rebuild or particle history, even for a moving, turning ferry.
enum { HULL, PIER }
var _xyz := PackedVector3Array()
var _type := PackedVector2Array()
var _index := PackedInt32Array()

## XZ is the radial frame, Y the release fraction. A single vertex at
## each end and a wrapped index loop keep the fluid closed at any bend.
## Spring strikes use the same manifold as the wake, with a longer tail.
static func append_volume(points: PackedVector3Array, labels: PackedVector2Array,
		indices: PackedInt32Array, label: Vector2, bands: int, sides:=8, bead:=false) -> void:
	var first:=points.size()
	# The bent jet's frame is XZ followed by the tangent, a reflection
	# of XYZ. A bead stays in XYZ and needs the opposite ring direction.
	var direction:=-1. if bead else 1.
	for row in bands+1:
		var t:=float(row)/bands
		var r:=sin(PI*t) if bead else 1.
		if row==0 or row==bands: r=0.
		for i in (1 if r==0. else sides):
			var a:=direction*TAU*i/sides
			points.append(Vector3(r*cos(a),-cos(PI*t) if bead else t,r*sin(a)))
			labels.append(label)
	var last:=points.size()-1
	for i in sides:
		var a:=first+1+i
		var b:=first+1+(i+1)%sides
		indices.append_array(PackedInt32Array([first,a,b]))
		for _ring in bands-2:
			indices.append_array(PackedInt32Array([a,a+sides,b,b,a+sides,b+sides]))
			a+=sides
			b+=sides
		indices.append_array(PackedInt32Array([a,last,b]))

func build(kind: int, material := ShaderMaterial.new()) -> ArrayMesh:
	for station in (4 if kind==HULL else 8):
		var packets := 29 if kind==PIER else (48 if station<2 else 39)
		for i in packets: append_volume(_xyz,_type,_index,Vector2(station,i+1),9)
		for i in packets*16: append_volume(_xyz,_type,_index,Vector2(station,-i-1),3,6,true)
	var attrs := []
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX] = _xyz
	attrs[Mesh.ARRAY_TEX_UV] = _type
	attrs[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
	material.shader = preload("bow_spray.gdshader")
	material.set_shader_parameter("foam_film",preload("river_foam.res"))
	material.render_priority = 4
	material.set_shader_parameter("source_kind",kind)
	mesh.surface_set_material(0,material)
	return mesh

static func attach(parent: Node3D, mesh: ArrayMesh, box: AABB) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.name = "BreakingWater"
	obj.mesh = mesh
	obj.custom_aabb = box
	obj.visibility_range_end = 63.
	obj.visibility_range_end_margin = 5.
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj
