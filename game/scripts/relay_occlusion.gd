extends RefCounted
## A single occluder per rigid shell. Use only the solid parts of opaque
## walls and floors. Leave the edges, bevels, doors and glazing uncovered.
var _vertices := PackedVector3Array()
var _indices := PackedInt32Array()

func panel(center: Vector3, size: Vector3, basis := Basis.IDENTITY):
	var axis := size.min_axis_index()
	var a := (axis + 1) % 3
	var b := (axis + 2) % 3
	if minf(size[a], size[b]) <= 2.: return
	var x := basis[a] * (size[a] * .5 - 1.)
	var y := basis[b] * (size[b] * .5 - 1.)
	var k := _vertices.size()
	_vertices.append_array([center-x-y, center+x-y, center+x+y, center-x+y])
	_indices.append_array([k,k+1,k+2, k,k+2,k+3])

func wall(parent: Node3D, size: Vector3, mat: Material, center: Vector3, bevel: float):
	Kit.solid(parent, size, mat, center, Vector3.ZERO, bevel)
	panel(center, size)

func install(parent: Node3D):
	if _indices.is_empty(): return
	var faces := ArrayOccluder3D.new()
	faces.set_arrays(_vertices, _indices)
	var instance := OccluderInstance3D.new()
	instance.occluder = faces
	parent.add_child(instance)
	_vertices.clear()
	_indices.clear()
