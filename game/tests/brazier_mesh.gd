extends SceneTree
func _initialize():
	var kit=preload("res://worlds/jing/relics.gd").new()
	var started:=Time.get_ticks_msec()
	var pot:MeshInstance3D=kit.make("censer")
	var other:MeshInstance3D=kit.make("censer")
	print("CAST cost ",Time.get_ticks_msec()-started," ms")
	var data:=pot.mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var norm:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var failures:=0
	if pot.mesh!=other.mesh or pot.mesh.get_surface_count()!=1:failures+=1
	if pot.get_active_material(0)!=kit.mat or pot.mesh.surface_get_material(0)!=null:failures+=1
	if not kit.mat.get_shader_parameter("mould") is ImageTexture:failures+=1
	var relief:=0
	var count:=0
	var payload:PackedByteArray=data[Mesh.ARRAY_CUSTOM0]
	for i in pos.size():
		if not pos[i].is_finite() or norm[i].length_squared()<.93:failures+=1
		if pos[i].y>1.35:count+=1
		if roundi(payload[4*i+3]*32./255.)==27:relief+=1
	if relief<2500:failures+=1
	if count<100:failures+=1
	print("FIRE VESSEL ",pos.size()," vertices ",data[Mesh.ARRAY_INDEX].size()/3," tris ",pot.mesh.get_aabb()," failures ",failures)
	var street:=preload("res://worlds/jing/settlement_street.gd").new()
	for photo in [false,true]:
		street.set_photo(photo)
		var prior:=1000000
		for lod in 3:
			var urn:=street.mesh("s_urn",0,lod)
			if urn!=street.mesh("s_urn",0,lod) or urn.get_surface_count()!=1:failures+=1
			if urn.surface_get_material(0)==null:failures+=1
			var parts:=urn.surface_get_arrays(0)
			var points:PackedVector3Array=parts[Mesh.ARRAY_VERTEX]
			var tags:PackedByteArray=parts[Mesh.ARRAY_CUSTOM0]
			var bronze:=0
			for i in points.size():
				if not points[i].is_finite():failures+=1
				if roundi(tags[4*i+3]*32./255.) in [25,26]:bronze+=1
			var triangles:int=parts[Mesh.ARRAY_INDEX].size()/3
			if bronze<100 or triangles>=prior:failures+=1
			prior=triangles
			print("INCENSE photo=",photo," lod=",lod," bronze vertices=",bronze," triangles=",triangles)
	print("BRONZE MESH ",failures," failures")
	pot.free()
	other.free()
	quit(int(failures!=0))
