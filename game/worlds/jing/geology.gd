extends RefCounted
## Shared glTF surfaces retain Godot's imported screen-space LODs. The original
## layout transforms for the two root scans are separate display positions.
const Atlas = preload("atlas.gd")
const Ground = preload("terrain.gd")
const ROCK := "boulder_01"
const STUMP := "tree_stump_01"
const ROOT := ["pine_roots_a","pine_roots_b"]
var meshes := {}
var rng := RandomNumberGenerator.new()

func _init() -> void:
	for asset: PackedScene in [preload("materials/scans/boulder_01_1k.gltf"),
			preload("materials/scans/pine_roots_1k.gltf"),preload("materials/scans/tree_stump_01_1k.gltf")]:
		var scene := asset.instantiate()
		for item: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
			var m: Mesh = item.mesh
			var mat: StandardMaterial3D = m.surface_get_material(0)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if mat.roughness_texture:
				mat.ao_enabled = true
				mat.ao_texture = mat.roughness_texture
				mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			meshes[String(item.name)] = m
		scene.free()
	meshes["shale"] = _shale()

# Broken plates from a talus fan. Three asymmetric rings give a chipped
# upper rim and a buried base, with no high-poly scan on individual pebbles.
func _shale() -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("materials/mossy_rock_diff_1k.jpg")
	mat.albedo_color = Color("c2c4ba")
	mat.roughness = .85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(mat)
	s.set_smooth_group(-1)
	var points := PackedVector3Array()
	for i in 7:
		var angle := TAU*i/7.+.18*sin(i*1.7)
		var d := Vector3(cos(angle),0.,sin(angle))*(.76+.18*cos(i*2.8))
		points.append(d*.74-Vector3.UP*.41)
		points.append(d+Vector3.UP*(.12+.14*cos(i*3.)))
		points.append(d*.63+Vector3(.04,.32+sin(angle)*.19,-.14))
	for i in 7:
		var a := i*3
		var b := (i+1)%7*3
		var faces := [a,b,a+1,a+1,b,b+1,a+1,b+1,a+2,a+2,b+1,b+2]
		if i>0 and i<6: faces.append_array([a+2,b+2,2])
		for index in faces:
			var v := points[index]
			s.set_uv(Vector2(v.x+.39*v.y,v.z)*.37+Vector2(.5,.5))
			s.add_vertex(v)
	s.generate_normals()
	return s.commit()

func _batch(node: Node3D, kind: String, poses: Array, bias: float) -> void:
	if poses.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = meshes[kind]
	mm.instance_count = poses.size()
	for i in poses.size(): mm.set_instance_transform(i,poses[i])
	var draw := MultiMeshInstance3D.new()
	draw.name = kind
	draw.multimesh = mm
	draw.lod_bias = bias
	if kind == "shale": draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(draw)

func dress(key: Vector2i, start: Vector2, node: Node3D, atlas: Atlas, ground: Ground, batches: Dictionary) -> void:
	var site: Dictionary = atlas.sites[atlas.cell(start+Vector2(32,32))]
	var city: int = site.city
	var posts := {ROOT[0]:[], ROOT[1]:[], STUMP:[], "shale":[]}
	rng.seed = hash(key)+349778
	# The root plate extends radially from the actual foot of a tree.
	for data: Array in batches.values():
		if data[0] not in ["pine","maple","willow","blossom"]: continue
		for t: Transform3D in data[2]:
			if rng.randf()>.34: continue
			var normal := Vector2.from_angle(rng.randf()*TAU)
			var p := start + Vector2(t.origin.x,t.origin.z) + normal*.67
			var h := ground.height(p)
			if h<.32 or atlas.road_distance(p)<4.9: continue
			if city>=0 and p.distance_to(site.pos)<445.: continue
			var tilt := _grade(p,ground)
			if tilt.y < .965: continue
			var b := Basis(Quaternion(Vector3.UP,tilt))*Basis(Vector3.UP,-normal.angle())
			posts[ROOT[rng.randi()%2]].append(Transform3D(b, Vector3(p.x-start.x,h-.012,p.y-start.y)))
	if city<0 or start.distance_to(site.pos)>522.:
		for i in 23:
			var p := start+Vector2(rng.randf(),rng.randf())*64.
			var q: Vector2 = (p-site.pos).abs()
			if maxf(q.x,q.y) < (565. if city>=0 else 78.): continue
			if city in [0,1] and q.x<222. and q.y<793.: continue
			if city==2 and q.x<912. and q.y<520.: continue
			var h := ground.height(p)
			var road := atlas.road_distance(p)
			if h < -.25 or road < 2.9 or (site.rice and atlas.field(site,p,road)>.12): continue
			if site.sacred and (p-site.pos).distance_to(Atlas.TREE)<48.: continue
			var n := _grade(p,ground)
			if n.y>.969 and road>7. and h>2. and rng.randf()<.22:
				var turn := Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,rng.randf()*TAU)
				var base := Vector3(p.x-start.x,h-.035,p.y-start.y)
				posts[STUMP].append(Transform3D(turn.scaled(Vector3.ONE*rng.randf_range(.88,1.36)),base))
			elif n.y>.36 and (n.y<.93 or h<2. or road<6.):
				var slope := Vector2(n.x,n.z).normalized()
				var across := slope.orthogonal()
				var size := .079 if road<6. else rng.randf_range(.13,.43)
				for j in 13:
					var offset := slope*rng.randf_range(-1.3,3.7) + across*rng.randfn(0.,1.)
					if road<9.: offset *= .34
					var v := p + offset
					var span := size*rng.randf_range(.16,1.)/(1.+.21*offset.length())
					var rot := Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,rng.randf()*TAU)
					var stone := Vector3(v.x-start.x,ground.height(v)-span*.12,v.y-start.y)
					posts.shale.append(Transform3D(rot.scaled_local(Vector3(1.,1.,.68)*span),stone))
	for kind in posts: _batch(node,kind,posts[kind],.38)

func _grade(p: Vector2, ground: Ground) -> Vector3:
	var dx := Vector2(.66,0.)
	var dz := Vector2(0.,.66)
	return Vector3(ground.height(p-dx)-ground.height(p+dx),1.32,
			ground.height(p-dz)-ground.height(p+dz)).normalized()

func crags(group: Node3D, radius: float, seed_at: Vector3) -> void:
	rng.seed = hash(seed_at)
	var poses := []
	for i in 12:
		var angle := i*TAU/12.+rng.randf_range(-.09,.09)
		var turn := Basis(Vector3.UP,angle)
		var span := rng.randf_range(4.3,7.2)
		var root := turn.z*rng.randf_range(18.,20.5) - Vector3.UP*rng.randf_range(3.7,6.8)
		var basis := turn*Basis(Vector3.RIGHT,rng.randf_range(2.38,2.85))
		poses.append(Transform3D(basis.scaled_local(Vector3(span*1.32,span*1.9,span)*radius),root*radius))
	_batch(group,ROCK,poses,.16)
