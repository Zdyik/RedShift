extends SceneTree
## Exercise real shore pages, the five independent stones in one clump,
## a non-uniformly scaled boulder, the spring lip and the player's capsule.
const Atlas = preload("res://worlds/jing/atlas.gd")
const Ground = preload("res://worlds/jing/terrain.gd")
const District = preload("res://worlds/jing/districts.gd")
const Contacts = preload("res://worlds/jing/rock_contacts.gd")
const Plants = preload("res://worlds/jing/wilds_plants.gd")
const Springs = preload("res://worlds/jing/spring_falls.gd")
var faults := 0

func _initialize() -> void:
	run.call_deferred()

func check(test: bool, label: String) -> void:
	if test: return
	printerr("FAIL ",label)
	faults+=1

func ray(a: Vector3, b: Vector3, mask:=1) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func sync() -> void:
	await physics_frame
	await physics_frame

func all_faces(body:StaticBody3D)->PackedVector3Array:
	var points:=PackedVector3Array()
	for id in body.get_shape_owners():
		var shape:=body.shape_owner_get_shape(id,0) as ConcavePolygonShape3D
		points.append_array(body.shape_owner_get_transform(id)*shape.get_faces())
	return points

func run() -> void:
	for photo in [false,true]:
		await cobbles(photo)
		await shoreline(photo)
	print("ROCK CONTACTS ",faults," failures")
	quit(int(faults>0))

func cobbles(photo: bool) -> void:
	var plants:=Plants.new()
	plants.set_photo(photo)
	var mesh:=plants.mesh(Plants.SHINGLE,0)
	var pose:=Transform3D(Basis(Vector3.UP,.74).scaled_local(Vector3(3.,3.8,2.9)),Vector3(0.,0.,0.))
	var parent:=Node3D.new()
	root.add_child(parent)
	var age:=Color(1.,1.,1.,.739)
	var tiny:=Transform3D(Basis.from_scale(Vector3.ONE*.24),Vector3(7.,0.,0.))
	Contacts.shore(parent,mesh,[pose,tiny],PackedColorArray([age,age]),photo)
	var player:=CharacterBody3D.new()
	var cs:=CollisionShape3D.new()
	var cap:=CapsuleShape3D.new()
	cap.height=PlayerTP.HEIGHT
	cap.radius=PlayerTP.RADIUS
	cs.shape=cap
	cs.position.y=PlayerTP.HEIGHT*.5
	player.add_child(cs)
	player.position=Vector3(0.,0.,-4.)
	root.add_child(player)
	await sync()
	var hit:=ray(Vector3.UP*2.,Vector3.DOWN)
	check(not hit.is_empty(),"No floor at the centre of a river stone")
	check(player.test_move(player.global_transform,Vector3.BACK*6.),"Capsule walked through a tall cobble")
	check(not player.test_move(player.global_transform.translated(Vector3.RIGHT*4.),Vector3.BACK*6.),"Invisible barrier between stones")
	check(ray(tiny.origin+Vector3.UP,tiny.origin-Vector3.UP).is_empty(),"Tiny pebble obstructs walking")
	var data:=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var refs:=PackedVector3Array()
	for i in data[Mesh.ARRAY_INDEX]:
		var p:=v[i]
		if photo:
			var shell:=roundi(uv[i].y/.171)
			var slot:=fposmod(floorf(age.a*65536.)*53.+shell*37.,64.)
			var jitter:=((slot*Vector2(23.,37.)+Vector2(11.,5.))/64.).posmod(1.)
			p+=Vector3((jitter.x-.5)*.43,-.24+.44*jitter.y,(jitter.y-.5)*.43)*p.y
		refs.append(pose*p)
	var points:=all_faces(parent.get_node("ShoreStones"))
	check(points.size()==refs.size(),"Missing satellite or duplicate clump")
	var max_error:=0.
	for i in mini(points.size(),refs.size()): max_error=maxf(max_error,points[i].distance_to(refs[i]))
	check(max_error<.001,"Cobble shape differs from the sheared surface")
	var cast_error:=0.
	for ix in range(-6,7):
		for iz in range(-6,7):
			var p:=Vector3(ix*.155,2.,iz*.155)
			var height:=-INF
			for n in range(0,refs.size(),3):
				var ref=Geometry3D.ray_intersects_triangle(p,Vector3.DOWN,refs[n],refs[n+1],refs[n+2])
				if ref!=null:height=maxf(height,ref.y)
			if not is_finite(height):continue
			var result:=ray(p,p+Vector3.DOWN*4.)
			if result.is_empty():cast_error+=1.
			else:cast_error=maxf(cast_error,absf(result.position.y-height))
	check(cast_error<.004,"Physics scale or offset disagrees with the stone surface")
	print("SHINGLE photo=",photo," vertices=",points.size()," crown error=",max_error," physical error=",cast_error)
	parent.position=Vector3(128.,0.,-64.)
	await sync()
	check(ray(Vector3.UP*2.,Vector3.DOWN).is_empty(),"Stale contacts at previous origin")
	check(not ray(parent.position+Vector3.UP*2.,parent.position-Vector3.UP).is_empty(),"Lost contact on rebase")
	parent.queue_free()
	player.queue_free()
	await sync()
	check(ray(Vector3(128.,2.,-64.),Vector3(128.,-1.,-64.)).is_empty(),"Stale contacts after eviction")

func build_page(district:District,key:Vector2i,lod:int)->Node3D:
	district.wanted[key]=lod
	district.resolutions[key]=64
	district.pending.append(key)
	district.advance()
	return district.active[key]

func shoreline(photo: bool) -> void:
	var atlas:=Atlas.new()
	atlas.photo=photo
	var ground:=Ground.new()
	ground.setup(atlas)
	root.add_child(ground)
	var district:=District.new()
	district.atlas=atlas
	district.ground=ground
	root.add_child(district)
	var key:=Vector2i(0,0)
	var base:=Vector3(19.,3.,21.)
	var pose:=Transform3D(Basis(Vector3.UP,.98).scaled_local(Vector3(1.12,1.19,.84)),base)
	district.pages[key]=[["rock",0,pose]]
	var block:=build_page(district,key,0)
	await sync()
	var hit:=ray(base+Vector3.UP*6.,base-Vector3.UP)
	check(not hit.is_empty() and hit.collider.name=="Boulders0","District rock missing")
	var rock:=block.get_node_or_null("Boulders0")
	if rock: print("District boulder photo=",photo," triangles=",all_faces(rock).size()/3)
	build_page(district,key,1)
	await sync()
	check(ray(base+Vector3.UP*6.,base-Vector3.UP).is_empty(),"Far district retained rock contacts")
	var rays:=0
	var pages:=0
	var triangles:=0
	for tile:Vector2i in [Vector2i(-1,9),Vector2i(0,9),Vector2i(0,11),Vector2i(-1,11)]:
		ground._build(Vector3i(tile.x*64,tile.y*64,64))
		var shore:=build_page(district,tile,0)
		await sync()
		var stones:=shore.get_node_or_null("ShoreStones")
		if not stones:continue
		pages+=1
		var faces:PackedVector3Array=all_faces(stones)
		triangles+=faces.size()/3
		for i in range(0,faces.size(),123):
			var p:Vector3=shore.position+faces[i]
			if p.y>2.15:continue
			var h:=ground.height(Vector2(p.x,p.z))
			if p.y<h+.13:continue
			var probe:=ray(p+Vector3.UP*1.2,p-Vector3.UP*.24)
			if not probe.is_empty() and probe.collider==stones:rays+=1
	check(pages>=1 and rays>4,"No working riverbank contacts at southern crossing")
	print("SHORE photo=",photo," active pages=",pages," triangles=",triangles," bank hits=",rays)
	if photo:
		var mist:=ShaderMaterial.new()
		mist.shader=preload("res://worlds/jing/mistfall.gdshader")
		var springs:=Springs.new(mist)
		var node:=Node3D.new()
		root.add_child(node)
		var started:=Time.get_ticks_usec()
		springs.place(node,Vector3.BACK*24.,82.,district.geology.meshes.boulder_01,district.geology.meshes.fern_02_b)
		var time:=Time.get_ticks_usec()-started
		await sync()
		var contacts:=node.get_node("MountainSpring/SpringBank")
		var found:=0
		for i in range(-12,13):
			var target:=Vector3(i*.19,0.,21.)
			var probe:=ray(target+Vector3.UP*2.,target-Vector3.UP*.12)
			if not probe.is_empty() and probe.collider==contacts:found+=1
		check(found>3,"Missing stones along the mountain spring")
		print("SPRING triangles=",all_faces(contacts).size()/3," build=",time*.001," ms, hits=",found)
		node.queue_free()
	district.queue_free()
	ground.queue_free()
	await sync()

