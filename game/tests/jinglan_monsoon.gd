extends SceneTree
## Habitat regression including raw submissions. Dummy rendering drops
## MultiMesh transforms, so inspect the original data before the upload.
const Rain = preload("res://worlds/jing/rainforest.gd")
const Atlas = preload("res://worlds/jing/atlas.gd")
const Land = preload("res://worlds/jing/terrain.gd")
var faults := 0

class Sample:
	extends "res://worlds/jing/rainforest.gd"
	var sites := {}
	func _add(kind: int,style: int,t: Transform3D) -> void:
		if not sites.has(kind): sites[kind]=[]
		sites[kind].append(t)
		super._add(kind,style,t)

func check(ok: bool,what: String) -> void:
	if ok: return
	faults+=1
	if faults<15: printerr("FAIL ",what)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var forest := Sample.new()
	var a := Atlas.new()
	a.photo=true
	var land := Land.new()
	land.setup(a)
	root.add_child(land)
	for kind in 4:
		for style in 2:
			var sizes := []
			for lod in 3:
				var mesh := forest.blades.mesh(kind,style,lod)
				var data := mesh.surface_get_arrays(0)
				var m: ShaderMaterial=mesh.surface_get_material(0)
				for key in ["alpha","diff","rough","nor_gl"]:
					var tex := m.get_shader_parameter("plate_"+key) as Texture2D
					check(tex!=null,"missing "+key)
				var vertices: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
				var axes: PackedVector3Array=data[Mesh.ARRAY_NORMAL]
				var uvs: PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
				var indices: PackedInt32Array=data[Mesh.ARRAY_INDEX]
				for i in vertices.size():
					check(vertices[i].is_finite() and axes[i].is_normalized(),"leaf basis")
					check(uvs[i].x>=0. and uvs[i].x<=1. and uvs[i].y>=0. and uvs[i].y<=1.,"texture window")
				for i in indices: check(i>=0 and i<vertices.size(),"leaf index")
				sizes.append(indices.size()/3)
			print("Rosette ",kind," form ",style," triangles ",sizes)
			check(sizes[0]>sizes[1] and sizes[1]>sizes[2],"LOD sizes")
	for y in range(12,16):
		for x in range(-1,3): land._build(Vector3i(x*64,y*64,64))
	var counts := {}
	for key: Vector2i in [Vector2i(0,14),Vector2i(0,13),Vector2i(1,13),Vector2i(1,14)]:
		var start := Vector2(key*64)
		var first := {}
		for lod: int in [0,1,2,0]:
			forest.sites={}
			var cell := Node3D.new()
			var body := StaticBody3D.new() if lod==0 else null
			var shade := {}
			forest.populate(key,start,lod,cell,a,land,shade,body)
			var current: Dictionary=forest.sites
			if first.is_empty():
				first=current
				for kind in current:
					counts[kind]=counts.get(kind,0)+current[kind].size()
					if kind==3: continue
					for pose: Transform3D in current[kind]:
						var p := start+Vector2(pose.origin.x,pose.origin.z)
						var sink := .144 if kind==4 else (.018 if kind==6 else .025)
						check(absf(land.height(p)-pose.origin.y-sink)<.001,"detached root")
						check(a.road_distance(p)>=5.59,"road clearance")
						if kind not in [Rain.FERN,Rain.DUFF]:
							check(Rain.suitable(kind,p,a),"outside catchment")
						if kind in [0,1]:
							check(Rain.trail_distance(p)>=(2.7 if kind==1 else 1.65),"blocked footpath")
			else:
				for kind in ([4] if lod==2 else [0,1,4]):
					check(first.get(kind,[])==current.get(kind,[]),"trunk changed on stream")
				if lod==0: check(first==current,"re-entry changed placement")
			if body:
				var n: int=current.get(4,[]).size()
				var figs:=0
				var stems:=0
				for contact:CollisionShape3D in body.get_children():
					if contact.shape==forest.trunk:figs+=1
					elif contact.shape in forest.blades.plantain_stems.values():
						stems+=1
						check(contact.transform in current.get(1,[]),"detached plantain contact")
						check(contact.shape.get_faces().size()==12*18*6,"plantain contact includes foliage")
				check(n==figs and stems==current.get(1,[]).size() and figs+stems==body.get_child_count(),"fig and plantain collision")
				check(current.get(3,[]).size()==n*5,"epiphyte sockets")
				body.free()
			cell.free()
	for kind in 8: check(counts.get(kind,0)>0,"missing habit %d"%kind)
	print("Four district counts ",counts)
	# A new seed or a lost water/grade test must not turn the whole district
	# back into the previous continuous 214-shield, 50-plantain stand.
	check(counts.get(0,0)<=8 and counts.get(1,0)<=4,"oversized leaf colonies")
	for p in [Vector2(17.5,528.3),Vector2(-24.1,542.1),Vector2(20,820),Vector2(65,875),Vector2(30.3,896.9),Vector2(90.,964.)]:
		for k in [0,1]:
			check(not Rain.suitable(k,p,a),"dry/exposed or submerged root "+str(p))
	for site: Dictionary in a.sites.values():
		if site.city!=0:
			check(Rain.humidity(site.pos+Vector2(68.,913.),site)==0.,"cloned city grove")
			check(Rain.humidity(site.pos+Vector2(311.,412.),site)==0.,"cloned village grove")
	for key in [Vector2i(0,8),Vector2i(-1,8),Vector2i(320,174)]:
		forest.sites={}
		var tile:=Node3D.new()
		forest.populate(key,Vector2(key*64),0,tile,a,land,{},null)
		check(forest.sites.is_empty() and tile.get_child_count()==0,"garden crossed the catchment")
		tile.free()
	forest.blades.set_period(2)
	for m: ShaderMaterial in forest.blades.materials.values(): check(m.get_shader_parameter("daylight")==0.,"day probe leaking at night")
	check(Rain.humidity(Vector2.ZERO,a.sites[Vector2i.ZERO])==0.,"city intrusion")
	check(Rain.humidity(Rain.MARK,a.sites[Vector2i.ZERO])>.8,"marker outside grove")
	land.free()
	var world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	# The shortcut only sets the compass. Do not call visit or move the player.
	world.headless=true
	root.add_child(world)
	world.arriving=false
	var eye: Vector3=world.walker.position
	var event := InputEventKey.new()
	event.keycode=KEY_J
	event.pressed=true
	world._input(event)
	check(world.overlay.marker==Rain.MARK and not world.arriving and world.walker.position==eye,"route")
	world._input(event)
	check(not world.overlay.marker.is_finite(),"cancel route")
	world.free()
	print("Monsoon checks ",faults," failures")
	quit(1 if faults else 0)
