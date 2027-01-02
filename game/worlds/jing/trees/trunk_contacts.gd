extends RefCounted
## A narrow swept shell per main stem. Never enclose the space between
## culms, the crown, leaf cards, loose roots, seedlings or side branches.
const Flora = preload("../flora.gd")
const Whole = preload("whole_tree.gd")
const Native = preload("native_stands.gd")
const Spray = preload("../flora_sprays.gd")
const BASIC := {"pine":Spray.PINE,"maple":Spray.MAPLE,"blossom":Spray.BLOSSOM,"willow":Spray.WILLOW}
const CULM_DIAMETER := .11
var _cache := {}

func fit(body: StaticBody3D, kind: String, age: int, pose: Transform3D, photo: bool) -> bool:
	if kind!="bamboo" and not BASIC.has(kind) and kind not in Native.TYPES: return false
	if kind=="bamboo":
		var thickness := minf(pose.basis.x.length(),pose.basis.z.length())*(.118 if photo else .136)
		if thickness<CULM_DIAMETER: return true
	var key := "%s:%d:%d"%[kind,age%3,int(photo)]
	if not _cache.has(key): _cache[key] = _make(kind,age%3,photo)
	var collider := CollisionShape3D.new()
	collider.transform = pose
	collider.shape = _cache[key]
	body.add_child(collider)
	return true

func _make(kind: String, age: int, photo: bool) -> ConcavePolygonShape3D:
	var faces := PackedVector3Array()
	if kind=="bamboo":
		for i in 6:
			var axis := Flora.culm(i,age,photo)
			var radii := PackedFloat32Array([.059,.0385,.018] if photo else [.068,.029])
			_tube(faces,axis,radii,6)
	elif photo:
		var tree: Whole = Native.new() if kind in Native.TYPES else Whole.new()
		tree.profile(kind,age)
		tree.spine()
		var points := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in tree.trunk.size():
			# Keep each low ring through the root flare, then every other
			# bend. Thin tips above the last major fork do not stop a rider.
			if i>4 and i%2: continue
			var r := lerpf(tree.width,.029,pow(i/20.,1.28))
			if r<.08: break
			var p := tree.trunk[i]
			points.append(p)
			radii.append(r*(1.+.43*exp(-maxf(p.y,0.)*2.45)))
		_tube(faces,points,radii,10)
	else:
		var tile: int = BASIC[kind]
		var axis := Flora.trunk_path(tile,age*2.13+.36+tile*1.58)
		var radius := .37 if kind in ["pine","willow"] else .277
		var radii := PackedFloat32Array()
		for i in axis.size(): radii.append(lerpf(radius,.063,i/6.)*(1.38 if i==0 else 1.))
		_tube(faces,axis,radii,10)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	return shape

func _tube(faces: PackedVector3Array, axis: PackedVector3Array, radii: PackedFloat32Array, sides: int) -> void:
	var side := Vector3.RIGHT
	var prior := PackedVector3Array()
	for j in axis.size():
		var tangent := axis[maxi(0,j-1)].direction_to(axis[mini(j+1,axis.size()-1)])
		side = side.slide(tangent).normalized()
		var across := tangent.cross(side)
		var ring := PackedVector3Array()
		for i in sides:
			var angle := TAU*i/sides
			ring.append(axis[j]+(side*cos(angle)+across*sin(angle))*radii[j])
		for i in sides:
			var k := (i+1)%sides
			if j==0:
				faces.append_array(PackedVector3Array([axis[j],ring[i],ring[k]]))
			else:
				faces.append_array(PackedVector3Array([prior[i],ring[i],prior[k],prior[k],ring[i],ring[k]]))
			if j==axis.size()-1:
				faces.append_array(PackedVector3Array([axis[j],ring[k],ring[i]]))
		prior = ring
