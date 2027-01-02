extends SceneTree
## The visual treads use a ramp. Exercise real CharacterBody contacts in
## both directions, as well as all four public gates and city variants.
const Batch=preload("res://worlds/brumere/batch.gd")
const Streets=preload("res://worlds/brumere/streets.gd")
var failures:=0

func check(ok:bool,label:String)->void:
	if ok:return
	failures+=1
	printerr("FAIL ",label)

func _initialize()->void:
	call_deferred("run")

func grounds(body:StaticBody3D)->void:
	var paths:=[
		AABB(Vector3(-2.,.2,-34.),Vector3(4.,2.,6.5)),
		AABB(Vector3(-34.,.2,4.),Vector3(11.,2.,4.)),
		AABB(Vector3(23.,.2,4.),Vector3(11.,2.,4.)),
		AABB(Vector3(-2.,.2,28.7),Vector3(4.,2.,5.3)),
		AABB(Vector3(-23.,.2,28.35),Vector3(46.,2.,1.93))]
	var iron:=false
	var leaves:=0
	for owner in body.get_shape_owners():
		var tf:=body.shape_owner_get_transform(owner)
		var shape:=body.shape_owner_get_shape(owner,0) as BoxShape3D
		var box:=tf*AABB(-shape.size*.5,shape.size)
		check(box.position.x>=-34.01 and box.end.x<=34.01 and box.position.z>=-34.01 and box.end.z<=34.01,"inside existing kerb")
		for path:AABB in paths:check(not path.intersects(box),"gate or rear route blocked at "+str(box))
		if box.has_point(Vector3(16.,.4,-31.)):iron=true
		if is_equal_approx(shape.size.x,4.94) and is_equal_approx(shape.size.z,.164):
			leaves+=1
			check(minf(absf(box.position.x),absf(box.end.x))>2.21,"open gate clear width")
			check(box.end.z< -27.06,"leaf clears bottom tread")
	check(iron,"wall collision")
	check(leaves==2,"hinged gate colliders")

func castings(lib:Dictionary)->void:
	var checked:=0
	for name:String in lib.meshes:
		if not (name.begins_with("vigil_") or name.begins_with("close_wicket") or
			name.begins_with("armillary_close_") or name.begins_with("crown_")):continue
		var mesh:Mesh=lib.meshes[name]
		var data:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		var bounds:=mesh.get_aabb()
		check(bounds.size.y>1. and bounds.size.y<25.,name+" height")
		check(points.size()==normals.size(),name+" normal count")
		for i in points.size():
			if not points[i].is_finite() or not normals[i].is_finite() or normals[i].length_squared()<.91:
				check(false,name+" invalid vertex")
				break
		checked+=1
	print("Checked ",checked," carved stone and iron meshes")
	check(checked>=24,"ornament coverage")

func side_chapels(player:CharacterBody3D)->void:
	# Enter through the missing pew row, walk around each free pier,
	# return along the outer aisle and cross the vestibule.
	for s:float in [-1.,1.]:
		for p:Vector2 in [Vector2(0.,-1.61),Vector2(8.68,-1.61),Vector2(8.68,4.35),
			Vector2(15.,4.35),Vector2(15.,7.61),Vector2(8.68,7.61),Vector2(8.68,-14.42),Vector2(0.,-14.42)]:
			var target:=Vector3(s*p.x,1.92,p.y)
			for i in 465:
				await physics_frame
				var d:=target-player.position
				d.y=0.
				if d.length()<.051:break
				player.velocity=Vector3.DOWN+d.normalized()*3.2
				player.move_and_slide()
			if target.distance_to(player.position)>.072:
				check(false,"side chapel route to %s stopped at %s"%[target,player.position])
				return
	print("Both side chapels accessible from the nave")

func walk(precinct:Node3D)->void:
	root.add_child(precinct)
	var player:=CharacterBody3D.new()
	var collider:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	shape.height=1.72
	shape.radius=.285
	collider.shape=shape
	collider.position.y=.86
	player.add_child(collider)
	player.floor_snap_length=.26
	player.position=Vector3(0,.25,-33.)
	root.add_child(player)
	for direction:float in [1.,-1.]:
		for i in 250:
			await physics_frame
			player.velocity=Vector3(0,-1.,direction*3.2)
			player.move_and_slide()
			if direction<0. and player.position.z< -32.5:break
		print("Walk ",player.position)
		if direction>0.:
			check(player.position.z>-21.7 and absf(player.position.y-1.92)<.035,"upper landing")
			var door=precinct.get_node("GreatDoors")
			for j in 58:
				await physics_frame
				player.velocity=Vector3(0,-1.,3.2)
				player.move_and_slide()
			check(player.position.z< -19.25,"closed oak leaves stop the walker")
			door.toggle()
			for j in 245:await physics_frame
			check(door.opening_clear() and door.fraction==1.,"open main entrance")
			await side_chapels(player)
			for way:float in [1.,-1.]:
				for j in 720:
					await physics_frame
					player.velocity=Vector3(0,-1.,way*3.2)
					player.move_and_slide()
					if way>0. and player.position.z>14.88:break
					if way<0. and player.position.z< -21.18:break
				print("Nave ",player.position)
				if way>0.:
					check(player.position.z>14.8 and absf(player.position.y-2.64)<.035,"chancel and dais")
				else:
					check(player.position.z< -21.1 and absf(player.position.y-1.92)<.035,"leave nave")
			door.toggle()
			for j in 245:await physics_frame
			check(door.fraction==0.,"close on departure")
		else:
			check(player.position.z< -31. and absf(player.position.y-.12)<.035,"back outside")
	player.free()
	precinct.free()

func run()->void:
	var streets:=Streets.new()
	var lib:=Batch.make_palette()
	for city in 5:
		for lod in [3,2,1,0]:
			var b:=Batch.new(lib)
			b.collision=lod<2
			streets.build(b,city,Vector2i(0,2),lod)
			var n:=str(lod)
			var caps:int=[0,1,2,0,1][city]
			var other:PackedFloat32Array=b.buffers.get("crown_"+str(city)+"_close_"+n+"/coped",PackedFloat32Array())
			check(other.size()==caps*20,"regional crowns")
			check(b.buffers["spire_close_"+n+"/coped"].size()+other.size()==(60 if city>=2 else 40),"towers")
			if city==3:check(b.buffers["armillary_close_"+n+"/coped"].size()==40,"armillary spheres")
			check(b.buffers["minster_rose_"+n+"/minster_lights"].size()==80,"rose windows")
			var fixed:int=b.buffers["minster_gate_"+n+"/minster_lights"].size()
			if lod==0:
				check(fixed==40 and b.buffers["minster_frame/minster_lights"].size()==20,"one open span and two static portals")
				check(b.root.get_node("GreatDoors").leaves.size()==2,"two active main doors")
				check(b.root.has_node("Sanctuary") and b.root.has_meta("room_cover"),"sheltered interior")
			else:check(fixed==60,"three closed portals at distance")
			if lod<2:
				check(b.buffers["close_wicket"+n+"/great_iron"].size()==40,"gate leaves")
				for id in [-1,1]:
					check(b.buffers["vigil_%d_%d/effigy"%[id,lod]].size()==20,"canopied figure")
				grounds(b.body)
			if lod==0 and city==0:await walk(b.finish())
			else:b.finish().free()
	castings(lib)
	print("Minster 5 cities x 4 levels, ",failures," failures")
	quit(int(failures>0))
