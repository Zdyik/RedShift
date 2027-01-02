extends RefCounted
## Shared glTF surfaces retain Godot's imported screen-space LODs. The original
## layout transforms for the two root scans are separate display positions.
const Atlas = preload("atlas.gd")
const Ground = preload("terrain.gd")
const ROCK := "boulder_01"
const STUMP := "tree_stump_01"
const ROOT := ["pine_roots_a","pine_roots_b"]
const FERNS := ["fern_02_a","fern_02_b","fern_02_c","fern_02_d"]
var meshes := {}
var rng := RandomNumberGenerator.new()
var boulder_finish: ShaderMaterial
var crag_finish: ShaderMaterial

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
			if item.name==ROCK and ResourceLoader.exists("res://worlds/jing/materials/scans/boulder_01.res"):
				m=load("res://worlds/jing/materials/scans/boulder_01.res").duplicate() as ArrayMesh
				m.surface_set_material(0,mat)
			meshes[String(item.name)] = m
		scene.free()
	# Keep the original StandardMaterial on the boulder mesh. The cascade
	# borrows that surface for wet stones along the stream.
	crag_finish = _stone_finish(meshes[ROCK].surface_get_material(0),1.)
	boulder_finish = crag_finish.duplicate()
	# A ground stone has its own material override and wet-bank parameters.
	preload("res://scripts/finish_detail.gd").bind(boulder_finish)
	boulder_finish.set_shader_parameter("grounded",true)
	meshes["shale"] = _shale()
	_load_scan(preload("materials/scans/jl_tree.gltf"),"jl_tree")
	_load_scan(preload("materials/scans/jl_cliff.gltf"),"jl_cliff")
	_load_scan(preload("materials/scans/jl_face.gltf"),"jl_face")
	_load_scan(preload("materials/scans/jl_fern.gltf"),"fern")

func _load_scan(asset: PackedScene, kind: String) -> void:
	var source := asset.instantiate()
	var fern := kind=="fern"
	for child: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		# Near rock profiles contain the original indices as their next LOD.
		# Reuse the imported textures without modifying the source scene.
		var source_mesh: ArrayMesh = child.mesh
		var m: ArrayMesh = source_mesh.duplicate()
		if kind in ["jl_face","jl_cliff"]:
			var path:="res://worlds/jing/materials/scans/"+kind+".res"
			if ResourceLoader.exists(path):
				m=load(path).duplicate() as ArrayMesh
		for i in m.get_surface_count():
			var base: StandardMaterial3D = source_mesh.surface_get_material(i).duplicate()
			if fern or (kind=="jl_tree" and "leaves" in base.albedo_texture.resource_path):
				var mat := ShaderMaterial.new()
				mat.shader = preload("scan_leaf.gdshader")
				mat.set_shader_parameter("blade",base.albedo_texture)
				mat.set_shader_parameter("veins",base.normal_texture)
				mat.set_shader_parameter("surface",base.roughness_texture)
				mat.set_shader_parameter("fern",fern)
				mat.set_shader_parameter("coverage",preload("materials/forest/fern_02_alpha_1k.jpg") if fern
						else preload("materials/forest/tree_small_02_leaves_alpha_1k.jpg"))
				m.surface_set_material(i,mat)
			elif kind in ["jl_face","jl_cliff"]:
				m.surface_set_material(i,_stone_finish(base,2.82 if kind=="jl_cliff" else .78))
			else:
				base.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if base.roughness_texture:
					base.ao_enabled = true
					base.ao_texture = base.roughness_texture
					base.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
				m.surface_set_material(i,base)
		meshes[String(child.name) if fern else kind] = m
	source.free()

static func mineral_maps(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("cliff",preload("materials/rock_face_diff_2k.jpg"))
	mat.set_shader_parameter("relief",preload("materials/rock_face_nor_gl_2k.jpg"))
	mat.set_shader_parameter("mineral_r",preload("materials/rock_face_rough_2k.jpg"))
	mat.set_shader_parameter("vein",preload("materials/mossy_rock_diff_1k.jpg"))
	mat.set_shader_parameter("burr",preload("materials/mossy_rock_nor_gl_1k.jpg"))

func _stone_finish(source: StandardMaterial3D, gain: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("scan_rock.gdshader")
	preload("res://scripts/finish_detail.gd").bind(mat)
	mineral_maps(mat)
	mat.set_shader_parameter("stone",source.albedo_texture)
	mat.set_shader_parameter("pores",source.normal_texture)
	mat.set_shader_parameter("arm",source.roughness_texture)
	mat.set_shader_parameter("gain",gain)
	return mat

# Broken plates in the talus fans and along the edges of floating islands.
# A finer perimeter follows the same seven shoulders as the far silhouette.
func _shale() -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("materials/mossy_rock_diff_1k.jpg")
	mat.albedo_color = Color("d8d2c1")
	mat.normal_enabled = true
	mat.normal_texture = preload("materials/mossy_rock_nor_gl_1k.jpg")
	mat.normal_scale = .76
	mat.roughness_texture = preload("materials/mossy_rock_rough_1k.jpg")
	mat.roughness = .94
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shoulders:=PackedVector3Array()
	var points := PackedVector3Array()
	for i in 7:
		var angle := TAU*i/7.+.18*sin(i*1.7)
		var d := Vector3(cos(angle),0.,sin(angle))*(.76+.18*cos(i*2.8))
		shoulders.append(d)
	for i in 14:
		var d:=shoulders[i/2]
		if i%2:
			d=d.lerp(shoulders[(i/2+1)%7],.47+.12*sin(i*1.12))*(1.+.12*cos(i*2.78))
		var lean:=.147*d.z-.083*d.x
		var shelf:=.103+lean+.059*sin(i*4.05)
		var breakage:=.5+.5*cos(i*2.28)
		points.append(d*.74-Vector3.UP*.41)
		points.append(d*(.92-.085*breakage)+Vector3.UP*(shelf-.115))
		points.append(d+Vector3.UP*shelf)
		points.append(d*(.95-.09*breakage)+Vector3.UP*(shelf+.047+.06*breakage))
		points.append(d*.64+Vector3(.027,.323+lean+.036*cos(i*1.8),-.064))
	points.append(Vector3(.012,.396,-.091))
	var near:=_plate_indices(1)
	var axes:=PackedVector3Array()
	axes.resize(points.size())
	for i in range(0,near.size(),3):
		var a:=points[near[i]]
		var n:=(points[near[i+2]]-a).cross(points[near[i+1]]-a).normalized()
		for k in 3:axes[near[i+k]]+=n
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var v:=points[i]
		var shade:=(.38+.61*smoothstep(-.22,.37,v.y))*(.84 if i%5==1 else 1.)
		s.set_color(Color(shade,shade,shade))
		s.set_normal(axes[i].normalized())
		s.set_uv(Vector2(v.x+.39*v.y,v.z-.27*v.y)*.37+Vector2(.5,.5))
		s.add_vertex(v)
	for index in near:s.add_index(index)
	s.generate_tangents()
	var rock:=ArrayMesh.new()
	rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,s.commit_to_arrays(),[],{.085:_plate_indices(2)})
	rock.surface_set_material(0,mat)
	return rock

func _plate_indices(step:int)->PackedInt32Array:
	var indices:=PackedInt32Array()
	for i in range(0,14,step):
		var a:=i*5
		var b:=((i+step)%14)*5
		for row in range(0,4,step):
			var x:=a+row
			var z:=b+row
			indices.append_array(PackedInt32Array([x,z,x+step,x+step,z,z+step]))
		indices.append_array(PackedInt32Array([a+4,b+4,70]))
	return indices

func _batch(node: Node3D, kind: String, poses: Array, bias: float, reach := 86.) -> void:
	if poses.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = kind==ROCK
	mm.mesh = meshes[kind]
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		if kind==ROCK:
			var q: Vector3 = poses[i].origin
			mm.set_instance_custom_data(i,Color(q.x,q.y,q.z))
	var draw := MultiMeshInstance3D.new()
	draw.name = kind
	draw.multimesh = mm
	draw.lod_bias = bias
	if kind==ROCK: draw.material_override = crag_finish
	if kind in FERNS:
		draw.visibility_range_end = 48.
		draw.visibility_range_end_margin = 5.
	if kind=="shale":
		draw.visibility_range_end = reach
		draw.visibility_range_end_margin = 7.
		preload("rock_contacts.gd").batch(node,mm.mesh,poses,"Talus",128,true)
	elif kind==ROCK or kind==STUMP:
		preload("rock_contacts.gd").batch(node,mm.mesh,poses,"Crags" if kind==ROCK else "Stumps")
	node.add_child(draw)

func dress(key: Vector2i, start: Vector2, node: Node3D, atlas: Atlas, ground: Ground, batches: Dictionary) -> void:
	var site: Dictionary = atlas.sites[atlas.cell(start+Vector2(32,32))]
	var city: int = site.city
	var posts := {ROOT[0]:[], ROOT[1]:[], STUMP:[], "shale":[]}
	_underwood(key,start,node,site,atlas,ground,batches,posts.shale)
	rng.seed = hash(key)+349778
	# The root plate extends radially from the actual foot of a tree.
	for data: Array in batches.values():
		if data[0] not in ["dawn_redwood","hackberry","juniper","pine","maple","willow","blossom"]: continue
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

func _underwood(key: Vector2i, start: Vector2, node: Node3D, site: Dictionary,
		atlas: Atlas, ground: Ground, batches: Dictionary, chips: Array) -> void:
	rng.seed = hash(key)+788521
	var bank := {}
	for fern in FERNS: bank[fern] = []
	# Place a crescent of ferns on the shaded side of a trunk. Each root
	# follows the streamed triangle floor, including changes of tile LOD.
	for data: Array in batches.values():
		if data[0] not in ["dawn_redwood","hackberry","juniper","pine","maple","willow","blossom","jl_tree"]: continue
		for t: Transform3D in data[2]:
			if data[0]!="jl_tree" and rng.randf()>(.31 if site.city<0 else .21): continue
			var trunk := start+Vector2(t.origin.x,t.origin.z)
			var local: Vector2 = (trunk-site.pos).abs()
			if site.city>=0 and maxf(local.x,local.y)<501.: continue
			var arc := rng.randf()*TAU
			var count := rng.randi_range(4,8)
			# Keep the plants on the side sheltered from the midday sun.
			# They stay fixed as the light moves across the sky.
			if site.city<0: arc = 3.46+.79*sin(arc)-.24*(count-1)
			for j in count:
				var radial := Vector2.from_angle(arc+j*.51)
				var p := trunk+radial*rng.randf_range(.58,1.91)
				var h := ground.height(p)
				if h<.15 or h>210. or atlas.road_distance(p)<5.2: continue
				var n := _grade(p,ground)
				if n.y<.8: continue
				var face := Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,rng.randf()*TAU)
				var size := rng.randf_range(.83,1.75)
				if site.city<0:
					size *= .81+.46*maxf(0.,radial.dot(Vector2(-.95,-.31)))
				var pos := Vector3(p.x-start.x,h-.025,p.y-start.y)
				bank[FERNS[rng.randi()%4]].append(Transform3D(face.scaled(Vector3.ONE*size),pos))
	# The grass-free aprons outside the walls used to end in uninterrupted
	# bands of soil. Reuse the existing four fern batches for a low fringe.
	# Leave the gates, bridges, terraces and the hooves' path clear.
	if site.city>=0 and not bank.values().all(func(list): return list.is_empty()):
		var fringe := RandomNumberGenerator.new()
		fringe.seed = hash(key)+176913
		for i in 26:
			var seedling := start+Vector2(fringe.randf(),fringe.randf())*64.
			var dst: Vector2 = (seedling-site.pos).abs()
			if maxf(dst.x,dst.y)<505. or maxf(dst.x,dst.y)>704.: continue
			if minf(dst.x,dst.y)<8. or atlas.road_distance(seedling)<6.9: continue
			if site.city==1 and dst.y>552. and dst.x<264.: continue
			var grade := _grade(seedling,ground)
			if grade.y<.91: continue
			var axis := Vector2.from_angle(fringe.randf()*TAU)
			for j in fringe.randi_range(3,7):
				var p := seedling + axis*fringe.randfn(0.,.84) + axis.orthogonal()*fringe.randfn(0.,.33)
				if atlas.road_distance(p)<5.85: continue
				var h := ground.height(p)
				if h<.44 or h>210.: continue
				var pose := Basis(Quaternion(Vector3.UP,grade))*Basis(Vector3.UP,fringe.randf()*TAU)
				var scale := fringe.randf_range(.52,1.23)
				var center := Vector3(p.x-start.x,h-.019,p.y-start.y)
				bank[FERNS[fringe.randi()%4]].append(Transform3D(pose.scaled_local(Vector3(1.,.67,1.)*scale),center))
	_stone_foot(key,start,site,atlas,ground,batches,bank,chips)
	for kind in bank: _batch(node,kind,bank[kind],.46)

# Break up the line where exposed boulders and the ravine meet the floor.
# Share one shale draw and the existing fern batches. Each fall has a few
# large fragments at its head and a taper of chips in the downhill direction.
func _stone_foot(key: Vector2i, start: Vector2, site: Dictionary, atlas: Atlas,
		ground: Ground, batches: Dictionary, bank: Dictionary, chips: Array) -> void:
	rng.seed = hash(key)+89253
	var seeds := PackedVector3Array()
	for data: Array in batches.values():
		if data[0]!="rock": continue
		for pose: Transform3D in data[2]:
			var p := start+Vector2(pose.origin.x,pose.origin.z)
			if atlas.road_distance(p)<5.8: continue
			var radius := pose.basis.x.length()
			var yaw := rng.randf()*TAU
			for i in 3:
				var offset := Vector2.from_angle(yaw+2.11*i)*radius*rng.randf_range(.75,1.08)
				seeds.append(Vector3(p.x+offset.x,radius*.46,p.y+offset.y))
	if site.city==2:
		# Ground crews keep the low approach clear. Beyond its first flight
		# the cliff apron lies under the bridge, sheltered from foot traffic.
		var bounds := Rect2(584.,378.,204.,145.)
		if bounds.intersects(Rect2(start-site.pos,Vector2.ONE*64.)):
			for i in 65:
				var p := start+Vector2(rng.randf(),rng.randf())*64.
				var q: Vector2 = p-site.pos
				if not bounds.has_point(q) or atlas.road_distance(p)<8.: continue
				if q.x<621. and absf(q.y-455.)<6.: continue
				var bed := minf(absf(q.distance_to(Vector2(631.,455.))-22.),
						absf(q.distance_to(Vector2(714.,450.))-34.))
				bed = minf(bed,absf(q.distance_to(Vector2(649.,371.))-23.))
				if bed>24. or rng.randf()<smoothstep(5.,29.,bed): continue
				seeds.append(Vector3(p.x,rng.randf_range(.44,1.57),p.y))
	for seed_at in seeds:
		var head := Vector2(seed_at.x,seed_at.z)
		var n := _grade(head,ground)
		if n.y<.56 or ground.height(head)<.09: continue
		var axis := Vector2(n.x,n.z).normalized() if n.y<.998 else Vector2.from_angle(rng.randf()*TAU)
		var tilt := Basis(Quaternion(Vector3.UP,n))
		for i in rng.randi_range(10,17):
			var t := i/17.
			var size := seed_at.y*lerpf(1.,.11,sqrt(t))*rng.randf_range(.39,1.24)
			var p := head+(axis*t*3.4+axis.orthogonal()*rng.randfn(0.,.35+t))*seed_at.y
			var at := Vector3(p.x-start.x,ground.height(p)-.141*size,p.y-start.y)
			var turn := tilt*Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.24,.24))
			var dims := Vector3(1.,rng.randf_range(.69,1.28),rng.randf_range(.44,.96))
			chips.append(Transform3D(turn.scaled_local(dims*size),at))
			if i in [2,5] and rng.randf()<.53:
				var fern := tilt*Basis(Vector3.UP,rng.randf()*TAU)
				at.y += .141*size-.055
				bank[FERNS[rng.randi()%4]].append(Transform3D(fern.scaled(Vector3.ONE*rng.randf_range(.74,1.55)),at))
	if site.city==2:
		# The sanctuary excludes the regular woodland scatter. Grow short
		# grass in the lee of fallen rocks, away from the first stair.
		var grove := Rect2(598.,418.,146.,83.)
		for head in seeds:
			var base := Vector2(head.x,head.z)
			if not grove.has_point(base-site.pos): continue
			var axis := Vector2.from_angle(rng.randf()*TAU)
			var extent := rng.randf_range(1.48,4.62)
			var n := _grade(base,ground)
			if n.y<.74: continue
			var tilt := Basis(Quaternion(Vector3.UP,n))
			for j in rng.randi_range(13,23):
				var p := base+axis*rng.randfn(0.,extent)+axis.orthogonal()*rng.randfn(0.,1.26)
				if not grove.has_point(p-site.pos): continue
				var turn := tilt*Basis(Vector3.UP,rng.randf()*TAU)
				var pos := Vector3(p.x-start.x,ground.height(p)-.033,p.y-start.y)
				var shrub := j<2 and rng.randf()<.64
				var kind := "shrub" if shrub else "grass"
				var style := 2 if shrub or rng.randf()<.28 else 1
				var id := kind+str(style)
				var size := rng.randf_range(.66,1.67) if shrub else rng.randf_range(.39,.96)
				if not batches.has(id): batches[id] = [kind,style,[]]
				batches[id][2].append(Transform3D(turn.scaled(Vector3.ONE*size),pos))

func _grade(p: Vector2, ground: Ground) -> Vector3:
	var dx := Vector2(.66,0.)
	var dz := Vector2(0.,.66)
	return Vector3(ground.height(p-dx)-ground.height(p+dx),1.32,
			ground.height(p-dz)-ground.height(p+dz)).normalized()

func crags(group: Node3D, radius: float, seed_at: Vector3) -> void:
	rng.seed = hash(seed_at)
	var poses := []
	var rim := []
	for i in 12:
		var angle := i*TAU/12.+rng.randf_range(-.09,.09)
		var turn := Basis(Vector3.UP,angle)
		var span := rng.randf_range(4.3,7.2)
		var root := turn.z*rng.randf_range(18.7,21.6) - Vector3.UP*rng.randf_range(3.7,6.8)
		var basis := turn*Basis(Vector3.RIGHT,rng.randf_range(2.38,2.85))
		poses.append(Transform3D(basis.scaled_local(Vector3(span*1.32,span*1.9,span)*radius),root*radius))
	# Wind-fractured bands along the exposed rim. Avoid both the mouths of
	# the falls and the ends of the two lacquered bridges.
	var mouth := .62025 if radius==1. else (.2994 if radius==.72 else -.249)
	for i in 68:
		var angle := TAU*i/68.+rng.randf_range(-.041,.041)
		var gap := absf(wrapf(angle-mouth,-PI,PI))
		if radius==1.: gap = minf(gap,absf(wrapf(angle+mouth,-PI,PI)))
		if gap<.095 or absf(cos(angle))<.17: continue
		if gap>.32 and rng.randf()<.24: continue
		var frame := Basis(Vector3.UP,angle)
		var root := frame.z*rng.randf_range(23.18,24.1)
		for j in rng.randi_range(3,7):
			var span := rng.randf_range(1.34,2.57) if j==0 else rng.randf_range(.25,.84)
			var ledge := root+frame.x*rng.randfn(0.,.7)+frame.z*rng.randf_range(-1.22,.41)
			ledge.y = -span*(.24 if j==0 else .12)
			var turn := frame*Basis(Vector3.UP,rng.randf_range(-.81,.81))*Basis(Vector3.RIGHT,.37)
			var rock := turn.scaled_local(Vector3(1.25,.89,.8)*span*radius)
			rim.append(Transform3D(rock,ledge*radius))
	_batch(group,ROCK,poses,.16)
	_batch(group,"shale",rim,.34,248.)
