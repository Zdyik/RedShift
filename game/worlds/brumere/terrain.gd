extends Node3D
## Build each patch of rock and the vegetation rooted to its triangles together.
## Only the innermost patches carry the physics surface.
const Atlas = preload("atlas.gd")
const N := 24
const STRIDE := N+1
const EDGE := 96
const ROOT := EDGE*16
var atlas: Atlas
var origin := Vector2.ZERO
var tiles := {}
var wanted := {}
var pending: Array[Vector3i] = []
var surface := ShaderMaterial.new()
var lake := MeshInstance3D.new()
var flora := preload("woodland.gd").new()
var faces := PackedInt32Array()
var skirt := PackedInt32Array()
var fringe := PackedInt32Array()

func _ready() -> void:
	surface.shader = preload("moor.gdshader")
	surface.set_shader_parameter("meadow",preload("res://assets/surfaces/sparse_grass_diff_1k.jpg"))
	surface.set_shader_parameter("sward",preload("res://assets/surfaces/sparse_grass_nor_gl_1k.jpg"))
	surface.set_shader_parameter("sward_r",preload("res://assets/surfaces/sparse_grass_rough_1k.jpg"))
	surface.set_shader_parameter("shale",preload("res://assets/surfaces/asphalt_01_nor_gl_1k.jpg"))
	surface.set_shader_parameter("grit",preload("res://assets/surfaces/asphalt_01_diff_1k.jpg"))
	surface.set_shader_parameter("detail",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	for j in N:
		for i in N:
			var k := j*STRIDE+i
			faces.append_array(PackedInt32Array([k,k+1,k+STRIDE,k+1,k+STRIDE+1,k+STRIDE]))
	for i in N: fringe.append(i)
	for i in N: fringe.append(N+i*STRIDE)
	for i in N: fringe.append(STRIDE*STRIDE-i-1)
	for i in N: fringe.append((N-i)*STRIDE)
	skirt = faces.duplicate()
	for i in fringe.size():
		var j := (i+1)%fringe.size()
		var a := STRIDE*STRIDE+i
		var b := STRIDE*STRIDE+j
		skirt.append_array(PackedInt32Array([fringe[i],a,b,fringe[i],b,fringe[j]]))
	var mat := ShaderMaterial.new()
	mat.shader = preload("estuary.gdshader")
	mat.set_shader_parameter("jetty",Atlas.PIER)
	var sea := PlaneMesh.new()
	sea.size = Vector2.ONE*11000
	sea.material = mat
	lake.mesh = sea
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	shape.position.y = -.91
	body.add_child(shape)
	add_child(body)

func rebase(to: Vector2) -> void:
	lake.position += Vector3(origin.x-to.x,0,origin.y-to.y)
	origin = to
	surface.set_shader_parameter("origin",origin)
	lake.mesh.material.set_shader_parameter("origin",origin)
	for k: Vector3i in tiles: tiles[k].position = Vector3(k.x-origin.x,0,k.y-origin.y)

func plan(p: Vector2) -> void:
	lake.position = Vector3(p.x-origin.x,0,p.y-origin.y)
	wanted.clear()
	pending.clear()
	var centre := Vector2i((p/ROOT).floor())
	for y in range(-3,4):
		for x in range(-3,4):
			_patch((centre+Vector2i(x,y))*ROOT,ROOT,p)
	pending.sort_custom(func(a: Vector3i,b: Vector3i):
		return p.distance_squared_to(Vector2(a.x,a.y)) > p.distance_squared_to(Vector2(b.x,b.y)))
	if pending.is_empty(): advance()

func _patch(corner: Vector2i, width: int, p: Vector2) -> void:
	var d := (p-Vector2(corner)-Vector2.ONE*width*.5).abs()-Vector2.ONE*width*.5
	var ds := d.max(Vector2.ZERO).length_squared()
	if ds>4500.*4500.: return
	if width > EDGE and ds < width*width*.83:
		var half := width >> 1
		for pos in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			_patch(corner+pos*half,half,p)
	else:
		var key := Vector3i(corner.x,corner.y,width)
		wanted[key] = true
		if not tiles.has(key): pending.append(key)

func advance() -> void:
	if not pending.is_empty():
		var key: Vector3i = pending.pop_back()
		tiles[key] = _create(key)
		add_child(tiles[key])
	if pending.is_empty():
		for k in tiles.keys():
			if not wanted.has(k):
				tiles[k].queue_free()
				tiles.erase(k)

func _create(k: Vector3i) -> MeshInstance3D:
	var root := MeshInstance3D.new()
	root.position = Vector3(k.x-origin.x,0,k.y-origin.y)
	var step := float(k.z)/N
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var masks := PackedVector2Array()
	var outside := false
	for j in STRIDE:
		for i in STRIDE:
			var data := atlas.sample(Vector2(k.x+i*step,k.y+j*step))
			points.append(Vector3(i*step,data.x,j*step))
			masks.append(Vector2(data.y,data.z))
			if data.z < .9: outside = true
	for j in STRIDE:
		for i in STRIDE:
			var a := j*STRIDE+i
			var dx := points[a+int(i<N)]-points[a-int(i>0)]
			var dz := points[a+STRIDE*int(j<N)]-points[a-STRIDE*int(j>0)]
			normals.append(dz.cross(dx).normalized())
	for i in fringe:
		points.append(points[i]-Vector3.UP*step*5.)
		normals.append(normals[i])
		masks.append(masks[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = masks
	arrays[Mesh.ARRAY_INDEX] = skirt
	root.mesh = ArrayMesh.new()
	root.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	root.material_override = surface
	var body: StaticBody3D
	if k.z == EDGE:
		body = StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var tris := PackedVector3Array()
		tris.resize(faces.size())
		for i in faces.size(): tris[i] = points[faces[i]]
		shape.shape = ConcavePolygonShape3D.new()
		shape.shape.set_faces(tris)
		body.add_child(shape)
		root.add_child(body)
	if outside and k.z<=EDGE*4: _scatter(root,k,points,body)
	return root

func _scatter(root: Node3D, k: Vector3i, points: PackedVector3Array, body: StaticBody3D) -> void:
	var rng := RandomNumberGenerator.new()
	var batches := {}
	var lod := 0 if k.z==EDGE else (1 if k.z==EDGE*2 else 2)
	for j in range(0,k.z,EDGE):
		for i in range(0,k.z,EDGE):
			var corner := Vector2(k.x+i,k.y+j)
			rng.seed = hash(corner)
			var city := atlas.nearest(corner)
			var local: Vector2 = corner - Atlas.CITIES[city]
			if atlas.urban_distance(local,city)<Atlas.RADIUS[city]-145.: continue
			for index in [645,85,54][lod]:
				var pos := Vector2(rng.randf(),rng.randf())*EDGE
				var p := pos+corner
				var r := rng.randf()
				var sz := rng.randf_range(.74,1.67)
				var yaw := rng.randf()*TAU
				if atlas.urban_distance(local+pos,city)<Atlas.RADIUS[city]+72 or atlas.track_distance(p)<9.: continue
				var basin := p-Atlas.PIER
				if absf(basin.x)<25. and basin.y>=-25. and basin.y<=145.: continue
				if p.distance_squared_to(Atlas.SWITCH)<31.*31.: continue
				pos += Vector2(i,j)
				var sub := pos*N/k.z
				var m := int(sub.y)*STRIDE+int(sub.x)
				var uv := sub-sub.floor()
				var h: float
				if uv.x+uv.y <= 1.:
					h = points[m].y*(1.-uv.x-uv.y)+uv.x*points[m+1].y+uv.y*points[m+STRIDE].y
				else:
					h = points[m+STRIDE+1].y*(uv.x+uv.y-1.)+points[m+1].y*(1.-uv.y)+points[m+STRIDE].y*(1.-uv.x)
				if h<-.45: continue
				var patch := atlas.woods.get_noise_2d(p.x,p.y)
				var kind := "grass"
				# A small proportion of existing ground-cover sites carry
				# fallen twigs or shale. Keep the tree seeds and hitboxes intact.
				var drift: bool = lod==0 and index>=85 and index%5==0 and h>.2
				if index < 54:
					if r>.52+patch: continue
					kind = "pine" if h>94. or patch>.19 else "maple"
					if r<.096 or h>410: kind = "rock"
					elif h<3.8: kind = "willow"
				elif drift: kind = "litter"
				elif h<1.1: kind = "reeds"
				elif r<.065: kind = "shrub"
				elif lod>0 or h>345: continue
				else: sz *= .74
				var t := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*sz),Vector3(pos.x,h-(.24 if index<54 else .05),pos.y))
				if drift:
					var tangent := (points[m+1]-points[m]).normalized()
					var normal := (points[m+STRIDE]-points[m]).cross(tangent).normalized()
					t.basis = Basis(tangent,normal,tangent.cross(normal))*t.basis
					t.origin.y = h-.006
				if not batches.has(kind): batches[kind] = []
				batches[kind].append(t)
				if body and index<54:
					var col := CollisionShape3D.new()
					var trunk := CylinderShape3D.new()
					trunk.radius = (.67 if kind=="rock" else .23)*sz
					trunk.height = (1.4 if kind=="rock" else 4.)*sz
					col.shape = trunk
					col.position = t.origin+Vector3.UP*trunk.height*.5
					body.add_child(col)
	for kind: String in batches:
		var draw := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = flora.mesh(kind,posmod(hash(Vector2i(k.x,k.y)),3),lod)
		mm.instance_count = batches[kind].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batches[kind][i])
		draw.multimesh = mm
		if kind in ["grass","litter"]:
			draw.visibility_range_end = 141. if kind=="grass" else 104.
			draw.visibility_range_end_margin = 5.
		if lod>0 or kind in ["grass","litter"]: draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(draw)
