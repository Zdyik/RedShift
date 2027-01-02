extends RefCounted
## Static contacts use the same local frames as the batched stones. Keep
## the template on its mesh and the physics body on the owning page. Bake
## shear into a small set of variants so physics transforms stay orthogonal.
const MIN_RISE := .14

static func _surface(mesh: ArrayMesh, budget: int) -> PackedVector3Array:
	var tag := StringName("_jing_contact_%d"%budget)
	if mesh.has_meta(tag): return mesh.get_meta(tag)
	var arrays := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Imported scans ship with their lower-resolution index buffers. Use
	# the finest tier in budget, or the last one on a very large cliff.
	if idx.size()>budget*3:
		var width := 4 if v.size()>=65536 else 2
		var lods: Array = mesh.get("_surfaces")[0].get("lods",[])
		var selected := PackedByteArray()
		for j in range(1,lods.size(),2):
			selected = lods[j]
			if selected.size()<=budget*3*width: break
		if not selected.is_empty():
			if width==4:
				idx = selected.to_int32_array()
			else:
				idx.resize(selected.size()/2)
				for j in idx.size(): idx[j]=selected.decode_u16(2*j)
	var faces := PackedVector3Array()
	for i in range(0,idx.size(),3):
		var a := v[idx[i]]
		var b := v[idx[i+1]]
		var c := v[idx[i+2]]
		# The procedural scholar's rocks close their top ring at a pole.
		if (b-a).cross(c-a).length_squared()<1.e-14: continue
		faces.append(a)
		faces.append(b)
		faces.append(c)
	mesh.set_meta(tag,faces)
	return faces

static func _shape(faces: PackedVector3Array) -> ConcavePolygonShape3D:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape

static func _place(body: StaticBody3D, pose: Transform3D, shape: Shape3D) -> void:
	var slot := body.create_shape_owner(body)
	body.shape_owner_set_transform(slot,pose)
	body.shape_owner_add_shape(slot,shape)

static func _attach(parent: Node3D, body: StaticBody3D, label: String) -> void:
	if body.get_shape_owners().is_empty():
		body.free()
		return
	body.name = label
	parent.add_child(body)

static func batch(parent: Node3D, mesh: ArrayMesh, poses: Array, label: String, budget := 1040,
		shale := false) -> void:
	var tag:=StringName("_jing_shape_%d"%budget)
	if not mesh.has_meta(tag): mesh.set_meta(tag,_shape(_surface(mesh,budget)))
	var shape:ConcavePolygonShape3D=mesh.get_meta(tag)
	var body:=StaticBody3D.new()
	for pose: Transform3D in poses:
		# Rubble is part buried (.141 of scale); the cap is at y=.396.
		if shale and pose.basis.y.length()*.255<MIN_RISE: continue
		_place(body,pose,shape)
	_attach(parent,body,label)

# The art shader varies each stone's height and lateral shear independently.
# Both paths operate on exactly representable integers below 2^24. Keep
# 64 variants per shell so hundreds of instances share their physics BVHs.
static func bend(slot: int) -> Basis:
	var x := float((slot*23+11)&63)/64.
	var y := float((slot*37+5)&63)/64.
	return Basis(Vector3.RIGHT,Vector3((x-.5)*.43,.76+.44*y,(y-.5)*.43),Vector3.BACK)

static func _shells(mesh: Mesh) -> Array:
	if mesh.has_meta(&"_jing_shells"): return mesh.get_meta(&"_jing_shells")
	var data := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var shells: Array[PackedVector3Array] = []
	for index in data[Mesh.ARRAY_INDEX]:
		var id := roundi(uv[index].y/.171)
		while shells.size()<=id: shells.append(PackedVector3Array())
		shells[id].append(v[index])
	var results := []
	for shell in shells:
		var rise := 0.
		for p in shell: rise=maxf(rise,p.y)
		results.append([shell,rise,{}])
	mesh.set_meta(&"_jing_shells",results)
	return results

static func shore(parent: Node3D, mesh: Mesh, poses: Array, dye: PackedColorArray, photo: bool) -> void:
	var shells := _shells(mesh)
	var body := StaticBody3D.new()
	for i in poses.size():
		var frame: Transform3D = poses[i]
		var scale_m := frame.basis.y.length()
		var seed_index := floori(dye[i].a*65536.)
		for j in shells.size():
			var rise: float = shells[j][1]
			if rise*scale_m*1.2<MIN_RISE: continue
			var slot := (seed_index*53+j*37)&63 if photo else 0
			var tilt := bend(slot) if photo else Basis.IDENTITY
			if rise*scale_m*tilt.y.y<MIN_RISE: continue
			var variants: Dictionary = shells[j][2]
			if not variants.has(slot):
				var shell: PackedVector3Array = shells[j][0]
				var shaped := Transform3D(tilt,Vector3.ZERO)*shell
				variants[slot]=_shape(shaped)
			_place(body,frame,variants[slot])
	_attach(parent,body,"ShoreStones")
