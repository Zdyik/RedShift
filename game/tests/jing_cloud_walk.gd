extends SceneTree
## Exercise both crossing directions, clearances and collision alignment
## against the same shrine construction calls as the live atlas.
var errors := 0

func _initialize() -> void:
	_check.call_deferred()

func _expect(ok: bool, label: String) -> void:
	if not ok:
		errors+=1
		push_error("Cloud walk: "+label)

func _front(hall: MeshInstance3D) -> void:
	# A leftover transform from an urn used to displace the second group
	# of lamps and silk out over the forecourt. Test the authored vertices.
	var data:=hall.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var finish: PackedByteArray=data[Mesh.ARRAY_CUSTOM0]
	var left:=0
	var right:=0
	for i in pos.size():
		var kind:=roundi(finish[i*4+3]*32./255.)
		if kind!=4 and kind!=7: continue
		var p:=pos[i]
		# The outboard pennant pole also carries a lamp, further east.
		if p.x>9. and p.z>10.:continue
		_expect(p.z<6.32,"hanging fittings outside the eaves")
		if p.z>5. and absf(p.x)<7.:
			if p.x>0.:right+=1
			else:left+=1
	_expect(left==right and left>0,"asymmetric pendant hardware")

func _check() -> void:
	var realm:=preload("res://worlds/jing/realm.gd").new()
	root.add_child(realm)
	var group:=Node3D.new()
	realm.add_child(group)
	for s: int in [-1,1]:
		realm._bridge(group,s)
	realm.cloud_walk.set_night(.65)
	_expect(is_equal_approx(realm.cloud_walk.mat.get_shader_parameter("night"),.65),"night")
	_expect(is_equal_approx(realm.cloud_walk.veil.get_shader_parameter("night"),.65),"spray time")
	_expect(group.get_node("SprayDrift").multimesh.instance_count==224,"seven plumes")
	_front(group.get_node("EastApproach/IncenseCourt"))
	await physics_frame
	await physics_frame
	var space:=group.get_world_3d().direct_space_state
	var walk: ArrayMesh
	for side: int in [-1,1]:
		var center:=Vector3(side*37.4,0.,0.)
		var hall:=group.get_node("WestApproach" if side<0 else "EastApproach")
		var mesh:=hall.get_node("HangingBridge") as MeshInstance3D
		if walk: _expect(walk==mesh.mesh,"shared mesh")
		walk=mesh.mesh
		_expect(center.is_equal_approx(mesh.global_position),"bridge origin")
		_expect(hall.get_node("CliffRunners").multimesh.instance_count==11,"bank count")
		for z: float in [-1.419,0.,1.419]:
			var eye:=center+Vector3(0,.47,z)
			_expect(space.intersect_ray(PhysicsRayQueryParameters3D.create(eye-Vector3.RIGHT*14.1,eye+Vector3.RIGHT*14.1)).is_empty(),"passage")
			for i in 33:
				var p:=center+Vector3((i-16)*.885,0,z)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP))
				_expect(not hit.is_empty() and absf(hit.position.y-.03)<.0005,"deck")
		for s: float in [-1.,1.]:
			var mid:=center+Vector3.UP*.73
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(mid,mid+Vector3.BACK*s*2.))
			_expect(not hit.is_empty() and absf(hit.position.z-1.53*s)<.001,"rail")
			var start:=Vector3(side*68.+s*4.57,3.,8.24)
			hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(start,start-Vector3.UP*3.))
			_expect(not hit.is_empty() and hit.position.y>2.17,"incense tripod")
	realm.free()
	print("CLOUD WALK ",errors," failures")
	quit(int(errors!=0))
