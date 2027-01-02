extends SceneTree
## Inspect the saved meshes as loaded by the game, including both faces of
## each wing. The aperture sample must stay between the two forged prongs.
const Sockets=preload("res://worlds/jing/jian_sockets.gd")
var faults:=0

func _check(ok:bool,message:String)->void:
	if not ok:
		faults+=1
		push_error(message)

func _initialize()->void:
	var sect:ArrayMesh=load("res://worlds/jing/materials/sect0.res")
	var list:Array=sect.get_meta("blades")
	_check(list.size()==3,"Three shared blade meshes")
	for blade:ArrayMesh in list:
		_check(blade.get_surface_count()==1 and is_equal_approx(blade.get_aabb().size.y,10.),"One full height surface")
		var data:=blade.surface_get_arrays(0)
		var p:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		var hits:=[0,0,0,0,0,0]
		var invalid:=0
		var reversed:=0
		for i in range(0,idx.size(),3):
			var a:=idx[i]
			var b:=idx[i+1]
			var c:=idx[i+2]
			var v:=(p[c]-p[a]).cross(p[b]-p[a])
			if not v.is_finite() or v.length_squared()<1e-18:invalid+=1
			elif v.dot(n[a]+n[b]+n[c])<=.0:reversed+=1
			if maxf(absf(p[a].x),maxf(absf(p[b].x),absf(p[c].x)))<.85:continue
			for j in 6:
				var point:=Vector3(-.85 if j<3 else .85,[7.18,7.383,7.626][j%3],0)
				if Geometry3D.segment_intersects_triangle(point+Vector3.BACK,point-Vector3.BACK,p[a],p[b],p[c])!=null:
					hits[j]+=1
		print("JIAN ",idx.size()/3," triangles, solid/open/solid ",hits," invalid ",invalid," reversed ",reversed)
		for i in 6:_check((hits[i]==0)==(i%3==1),"Wing aperture")
		_check(invalid==0 and reversed==0,"Triangle orientation and area")
	var node:=Node3D.new()
	root.add_child(node)
	for fine:bool in [false,true]:
		Sockets.mount(node,ShaderMaterial.new(),fine)
		var sockets:MultiMeshInstance3D=node.get_node("JianSockets")
		var body:StaticBody3D=node.get_node("SwordFoundations")
		_check(sockets.multimesh.instance_count==7 and body.get_child_count()==7,"Seven foundations")
		for i in 7:
			var socket:CollisionShape3D=body.get_child(i)
			_check(socket.position.is_equal_approx(Sockets.SITES[i][0]),"Aligned with blade")
		sockets.free()
		body.free()
	node.free()
	print("SACRED JIAN ",faults," failures")
	quit(int(faults>0))
