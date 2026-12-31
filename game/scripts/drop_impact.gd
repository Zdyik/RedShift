extends RefCounted
## A parametric impact in one indexed surface. The shader evaluates each
## meridian in metres. Do not weld the poles across independent drops.
static func _lathe(verts: PackedVector3Array, normals: PackedVector3Array,
		indices: PackedInt32Array, layer: int, around: int, along: int) -> void:
	for ring in along+1:
		for i in around:
			var k:=verts.size()
			verts.append(Vector3(TAU*i/around,float(ring)/along,layer))
			normals.append(Vector3.UP)
			if ring==along:continue
			var next:=k+1 if i+1<around else k+1-around
			indices.append_array(PackedInt32Array([k,k+around,next,next,k+around,next+around]))

# 0 crown, 1 jet, 2 its tip, 3 incoming raindrop, 4..10 rim droplets.
# Each heavy secondary impact has its own range of 12 layer IDs.
static func append(verts: PackedVector3Array, normals: PackedVector3Array,
		indices: PackedInt32Array, start: int, macro: bool) -> void:
	_lathe(verts,normals,indices,start,56 if macro else 42,8 if macro else 6)
	_lathe(verts,normals,indices,start+1,24 if macro else 16,18 if macro else 14)
	_lathe(verts,normals,indices,start+2,16 if macro else 14,12 if macro else 9)
	if macro: _lathe(verts,normals,indices,start+3,14,10)
	for j in 7:
		_lathe(verts,normals,indices,start+4+j,8 if macro else 6,5 if macro else 4)

static func rain() -> ArrayMesh:
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	append(verts,normals,indices,0,true)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
