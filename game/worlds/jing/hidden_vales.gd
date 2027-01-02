extends RefCounted
## Three fly-through sanctuaries. Meshes, collisions, particle seeds and
## the navigation marker share one origin on the corresponding sect root.
const Sites=preload("peak_sites.gd")
const Windows=preload("casements.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK

static func light(node:Node3D,hour:int)->void:
	for m in ["Inscription","Breath"]:
		node.get_node(m).material_override.set_shader_parameter("hour",hour)
	if node.has_node("VotiveBlossoms"):
		node.get_node("VotiveBlossoms").material_override.set_shader_parameter("hour",hour)
	for lamp:OmniLight3D in node.get_node("Lanterns").get_children():
		lamp.light_energy=[.0,1.51,3.61,.62][hour]
		lamp.visible=hour!=0

static func mount(orders,site:Node3D,i:int)->void:
	var world=orders.world
	var root:=Node3D.new()
	root.name="HiddenVale"
	site.add_child(root)
	root.position=Sites.VALES[i]
	var mesh:ArrayMesh=load("res://worlds/jing/materials/vale%d.res"%i)
	var cliff:=MeshInstance3D.new()
	cliff.name="Karst"
	cliff.mesh=mesh
	cliff.material_override=orders.stone
	cliff.lod_bias=1.18 if world.photo else .68
	root.add_child(cliff)
	var craft:=MeshInstance3D.new()
	var m:=ShaderMaterial.new()
	m.shader=preload("vale_craft.gdshader")
	m.set_shader_parameter("paving",preload("materials/scans/stone_pathway_diff_2k.jpg"))
	m.set_shader_parameter("noise_map",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	m.set_shader_parameter("tufa",preload("materials/forest/marble_cliff_03_diff_2k.jpg"))
	m.set_shader_parameter("rock",preload("materials/mossy_rock_diff_1k.jpg"))
	m.set_shader_parameter("bronze_face",preload("res://assets/finishes/jing_3.png"))
	m.set_shader_parameter("mould",world.realm.cloud_walk.mat.get_shader_parameter("mould"))
	craft.material_override=m
	craft.name="Inscription"
	craft.mesh=mesh.get_meta("carving")
	root.add_child(craft)
	var body:=StaticBody3D.new()
	body.name="FlightHull"
	root.add_child(body)
	var shell:=ConcavePolygonShape3D.new()
	shell.backface_collision=true
	shell.set_faces(mesh.get_meta("collision"))
	var shape:=CollisionShape3D.new()
	shape.shape=shell
	body.add_child(shape)
	for spec in mesh.get_meta("shrines"):
		var obj:=MeshInstance3D.new()
		obj.mesh=world.district.architecture.projected(spec[0],i)
		obj.position=spec[1]
		obj.scale=Vector3.ONE*spec[2]
		root.add_child(obj)
		Windows.submit(obj,obj.mesh,[Transform3D.IDENTITY])
		world.district._append({},body,spec[0],i,obj.transform)
	var groups:={}
	var flowers:=preload("shrine_blossoms.gd").new() if i==0 else null
	for tree in mesh.get_meta("grove"):
		var id:String=tree[0]
		var pose:Transform3D=tree[1]
		var age:=posmod(roundi(pose.origin.x),3)
		var key:=[id,age,2 if pose.origin.y>15. else 1]
		if not groups.has(key):groups[key]=[]
		groups[key].append(pose)
		world.district.trunks.fit(body,id,age,pose,world.photo)
	for k in groups:
		var tree_mesh:Mesh=world.district.garden.mesh(k[0],k[1],k[2])
		orders._batch(root,tree_mesh,groups[k])
		if k[0]=="blossom":
			# Sample real twig positions, avoiding a second spherical canopy.
			var arr:=tree_mesh.surface_get_arrays(0)
			var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			var seed_rng:=RandomNumberGenerator.new()
			seed_rng.seed=3542+k[1]
			for pose:Transform3D in groups[k]:
				var taken:=0
				for _attempt in 88:
					var q:=points[seed_rng.randi_range(0,points.size()-1)]
					if q.y<2.7 or q.slide(Y).length()<.91:continue
					var yaw:=atan2(q.x,q.z)+seed_rng.randf_range(-.74,.74)
					flowers.pin(pose*q,pose.basis.orthonormalized()*Basis(Y,yaw),seed_rng.randf_range(.39,.79),1)
					taken+=1
					if taken>=(16 if world.photo else 7):break
	if i==0 and not flowers.stems.is_empty():flowers.place(root,false)
	if world.photo:
		var growth:=PackedVector4Array()
		for p:Vector3 in mesh.get_meta("ferns"):growth.append(Vector4(p.x,p.y,p.z,.71+.46*sin(p.z*31.)))
		orders._understory(root,growth)
	var air=orders.rites
	air._bank(root,"UnderCurrent",Vector3(4,-36,-9),Vector3(116,33,86),air.WREATH,.57,.058,1150.)
	air._bank(root,"SillMist",Vector3(26,-6,1),Vector3(53,9,27),air.WISP,.41,.087,526.)
	if i==1:air._bank(root,"Steam",Y*2.58,Vector3(23,3.24,18),air.WISP,.29,.13,121.)
	var lamps:=Node3D.new()
	lamps.name="Lanterns"
	root.add_child(lamps)
	for p:Vector3 in mesh.get_meta("lights"):
		var lamp:=OmniLight3D.new()
		lamp.light_color=Color("ffb869")
		lamp.position=p
		lamp.omni_range=7.2
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=45.
		lamps.add_child(lamp)
	_air(root,mesh,i,world.photo)
	if i==0:_trails(root,mesh,world.realm.undercliffs.vines)

static func _air(parent:Node3D,mesh:Mesh,i:int,fine:bool)->void:
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("vale_air.gdshader")
	var transforms:=[]
	var data:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=120883+i
	if i==0:
		for item in mesh.get_meta("grove"):
			if item[0]!="blossom":continue
			for j in (33 if fine else 13):
				var p:Vector3=item[1].origin+Vector3(rng.randf_range(-4.,4.),.3,rng.randf_range(-5.,5.))
				transforms.append(Transform3D(Basis.IDENTITY,p))
				data.append(Color(0,rng.randf(),rng.randf(),rng.randf_range(.041,.162)))
	elif i==1:
		for seed_pos:Vector4 in mesh.get_meta("seeds"):
			for j in (11 if fine else 6):
				var p:=Vector3(seed_pos.x+rng.randf_range(-5.,5.),seed_pos.y+.16,seed_pos.z+rng.randf_range(-3.,3.))
				transforms.append(Transform3D(Basis.IDENTITY,p))
				data.append(Color(1,rng.randf(),rng.randf(),rng.randf_range(1.5,4.75)))
	else:
		for j in (1728 if fine else 938):
			var a:=rng.randf_range(-.42,3.65)
			var r:=rng.randfn(28.+3.2*sin(a*3.71)+2.3*sin(a*6.1),2.14)
			var p:=Vector3(cos(a)*r*1.44,sin(a)*r+21.+6.6*sin(a*2.+.43),-8.+rng.randfn(0.,5.))
			var vapor:=j%10==0
			transforms.append(Transform3D(Basis.IDENTITY,p))
			data.append(Color(3 if vapor else 2,rng.randf(),rng.randf(),rng.randf_range(7.,16.) if vapor else .17+1.7*pow(rng.randf(),6.)))
	var cloud:=Forge.many(parent,"Breath",quad,mat,transforms,data,494.,false,17.)
	cloud.material_override=mat
	cloud.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	cloud.extra_cull_margin=19.

static func _trails(parent:Node3D,mesh:Mesh,mat:ShaderMaterial)->void:
	var f:=Forge.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=31213
	for tip:Vector4 in mesh.get_meta("seeds"):
		var a:=Vector3(tip.x,tip.y,tip.z)
		var top:=a
		for j in 11:
			var v:=(j+1.)/11.
			var b:=top-Y*tip.w*v+X*(.19*sin(a.y+v*5.))+Z*(.17*sin(v*5.+tip.x))
			var first:=f._pos.size()
			f.rod(a,b,.035-.023*v,.033-.023*v,5,false)
			for id in range(first,f._pos.size()):f._uv2[id]=Vector2(0,v)
			var w:=rng.randf_range(.26,.69)
			var h:=Basis(Y,rng.randf()*TAU).x*w
			f.pivot=Vector2(1.,v)
			f.panel(b-Y*w*.28,Vector2(w*1.52,w*1.4),Basis(h.normalized(),Y,h.normalized().cross(Y)))
			f.pivot=Vector2.INF
			a=b
	var obj:=MeshInstance3D.new()
	obj.name="HangingIvy"
	var ivy:=ArrayMesh.new()
	ivy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},Forge.FORM)
	obj.mesh=ivy
	obj.material_override=mat
	obj.visibility_range_end=203.
	obj.extra_cull_margin=1.
	parent.add_child(obj)
