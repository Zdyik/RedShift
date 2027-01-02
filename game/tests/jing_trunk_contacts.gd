extends SceneTree
## Trace through the centre of each species' rendered lower trunk. Also
## sweep a player-size capsule into and between individual bamboo stems.
const District=preload("res://worlds/jing/districts.gd")
const Flora=preload("res://worlds/jing/flora.gd")
var faults:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,what:String)->void:
	if ok:return
	printerr("FAIL ",what)
	faults+=1

func ray(p:Vector3)->bool:
	var q:=PhysicsRayQueryParameters3D.create(p-Vector3.RIGHT*.7,p+Vector3.RIGHT*.7)
	return not root.world_3d.direct_space_state.intersect_ray(q).is_empty()

func run()->void:
	var district:=District.new()
	var player:=CharacterBody3D.new()
	var cs:=CollisionShape3D.new()
	var cap:=CapsuleShape3D.new()
	cap.height=PlayerTP.HEIGHT
	cap.radius=PlayerTP.RADIUS
	cs.shape=cap
	cs.position.y=PlayerTP.HEIGHT*.5
	player.add_child(cs)
	player.position=Vector3(0.,0.,-8.)
	root.add_child(player)
	for photo in [false,true]:
		district.garden.set_photo(photo)
		var body:=StaticBody3D.new()
		var targets:=PackedVector3Array()
		var kinds:=["pine","blossom","maple","willow"]
		if photo:kinds.append_array(["dawn_redwood","hackberry","juniper"])
		for j in kinds.size():
			for age in 3:
				var kind:String=kinds[j]
				var pose:=Transform3D(Basis(Vector3.UP,age*.97).scaled_local(Vector3(1.22,1.05,.92)),Vector3(6.+4.*j,0.,age*5.))
				district._append({},body,kind,age,pose)
				var mesh:=district.garden.mesh(kind,age,0)
				var verts:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var n:=24 if photo else 11
				for row in [1,2,3]:
					var p:=Vector3.ZERO
					for i in n:p+=verts[row*(n+1)+i]
					targets.append(pose*(p/n))
		var large:=Transform3D(Basis.from_scale(Vector3.ONE*1.46),Vector3.ZERO)
		district._append({},body,"bamboo",1,large)
		var thin:=Transform3D(Basis.from_scale(Vector3.ONE*.72),Vector3(-5.,0.,0.))
		district._append({},body,"bamboo",0,thin)
		check(body.get_child_count()==kinds.size()*3+1,"One shape per trunk or stout bamboo stand")
		root.add_child(body)
		await physics_frame
		await physics_frame
		for p in targets:check(ray(p),"Unprotected trunk at "+str(p))
		for j in 6:
			var path:=Flora.culm(j,1,photo)
			var p:=large*path[0].lerp(path[1],(.75-path[0].y)/(path[1].y-path[0].y))
			check(ray(p),"No bamboo at "+str(p))
		var blocked:=0
		var passed:=0
		for i in 72:
			var normal:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/72.)
			var step:=normal.cross(Vector3.UP)
			var edge:=-INF
			for j in 6:
				var line:=Flora.culm(j,1,photo)
				var foot:=large*line[0].lerp(line[1],(.25-line[0].y)/(line[1].y-line[0].y))
				edge=maxf(edge,normal.dot(foot))
			for d:float in [.0,.39,.74,.86,.95,1.05,1.17]:
				if d>=edge:continue
				var start:=Transform3D(Basis.IDENTITY,normal*d-step*2.3)
				if player.test_move(start,step*4.6):blocked+=1
				else:passed+=1
		check(blocked>0 and passed>0,"Thick bamboo should have both solid stems and walkable gaps")
		check(not player.test_move(thin.orthonormalized().translated(Vector3.FORWARD*2.),Vector3.BACK*4.),"Thin bamboo must yield")
		print("GROVE photo=",photo," lower trunk probes=",targets.size()," bamboo capsule blocked=",blocked," clear=",passed)
		body.queue_free()
		await process_frame
	district.free()
	player.free()
	print("TRUNK CONTACTS ",faults," failures")
	quit(int(faults!=0))
