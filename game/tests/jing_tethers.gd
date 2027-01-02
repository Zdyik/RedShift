extends SceneTree
## Verify physical perforation on the actual contacts rather than just
## the appearance of a hole on one camera-facing side.
const Walk=preload("res://worlds/jing/cloud_walk.gd")
const Cords=preload("res://worlds/jing/taixu_cords.gd")
var faults:=0

func _expect(ok:bool,issue:String)->void:
	if ok:return
	faults+=1
	push_error(issue)

func _initialize()->void:
	_check.call_deferred()

func _surface(asset:ArrayMesh)->int:
	_expect(asset.get_surface_count()==1,"Single mesh surface")
	var data:=asset.surface_get_arrays(0)
	var p:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var reversed:=0
	var empty:=0
	for i in range(0,idx.size(),3):
		var a:=idx[i]
		var b:=idx[i+1]
		var c:=idx[i+2]
		var n:=(p[c]-p[a]).cross(p[b]-p[a])
		if not n.is_finite() or n.length_squared()<1.e-18:empty+=1
		if n.dot(normals[a]+normals[b]+normals[c])<=0.:reversed+=1
	print("Triangles ",idx.size()/3," reversed ",reversed," collapsed ",empty)
	_expect(empty==0 and reversed==0,"Winding and triangle area")
	return idx.size()/3

func _check()->void:
	var walk:=Walk.new()
	var iron:=walk.cords
	var group:=Node3D.new()
	root.add_child(group)
	iron.mount(group,walk.mat)
	var frame:=group.get_node("VotiveCords")
	_expect(frame.get_node("TetherLinks").multimesh.instance_count==iron.links.size(),"Link batch")
	_expect(frame.get_node("StoneLocks").multimesh.instance_count==8,"Anchor batch")
	var faces:=_surface(iron.link)*iron.links.size()+8*_surface(iron.shoe)+_surface(iron.net)
	var crossing:=0
	var contact:=0.
	var spin:=0.
	for i in range(1,iron.links.size()):
		var a:=iron.links[i-1]
		var b:=iron.links[i]
		var step:=a.origin.distance_to(b.origin)
		if step>6.:
			crossing+=1
			continue
		contact=maxf(contact,absf(step-Cords.PITCH*a.basis.x.length()))
		spin=maxf(spin,absf(a.basis.z.normalized().dot(b.basis.z.normalized())))
	_expect(crossing==3 and iron.posts.size()==8,"Four discrete spans")
	_expect(contact<.001 and spin<.28,"Interlock pitch and roll")
	await physics_frame
	await physics_frame
	var state:=group.get_world_3d().direct_space_state
	var clear:=0
	var solid:=0
	for pose:Transform3D in iron.links:
		var arm:=pose.basis.z*.411
		for y:float in [-Cords.BEND,0.,Cords.BEND]:
			var at:=pose*Vector3(0,y,0)
			var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(at-arm,at+arm))
			if y==0. and hit.is_empty():clear+=1
			if y!=0. and hit.get("collider")==frame.get_node("LinkMetal"):solid+=1
	_expect(clear==iron.links.size() and solid==2*clear,"Open centre, solid cheeks")
	print("TETHER ",iron.links.size()," ovals, ",faces," triangles, ",clear," apertures, ",solid," bearings. Pitch deviation ",contact," max roll dot ",spin,". ",faults," failures")
	group.free()
	quit(int(faults>0))
