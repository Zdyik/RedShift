extends RefCounted
## Derive a folded return and the narrow shadow on its mounting surface from
## Godot's own shaped contours. Counterforms (O, R, 8) get the same treatment.
class Strip:
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var faces:=PackedInt32Array()
	func vertex(p:Vector3,normal:Vector3,zone:float,blend:float)->void:
		verts.append(p)
		norms.append(normal)
		uv.append(Vector2(zone,blend))
	func pair(a:Vector3,b:Vector3,na:Vector3,nb:Vector3,zone:float,blend:float)->void:
		vertex(a,na,zone,blend)
		vertex(b,nb,zone,blend)
	func join()->void:
		var i:=verts.size()-4
		faces.append_array(PackedInt32Array([i,i+1,i+2,i+2,i+1,i+3]))
	func upload(mesh:ArrayMesh,finish:Material)->void:
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=verts
		data[Mesh.ARRAY_NORMAL]=norms
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_INDEX]=faces
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(mesh.get_surface_count()-1,finish)

static func build(die:TextMesh,finish:Material,under:Material)->ArrayMesh:
	var shape:=die.get_mesh_arrays()
	var p:PackedVector3Array=shape[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=shape[Mesh.ARRAY_NORMAL]
	var idx:PackedInt32Array=shape[Mesh.ARRAY_INDEX]
	var metal:=Strip.new()
	var seat:=Strip.new()
	var edges:=PackedInt32Array()
	var outward:={}
	# The front-edge pair of each side triangle is ordered so the wall
	# runs from the mounting substrate towards the viewer.
	for k in range(0,idx.size(),3):
		if n[idx[k]].z>.7:
			for j in 3:
				var v:=p[idx[k+j]]
				v.z=.046
				metal.faces.append(metal.verts.size())
				metal.vertex(v,Vector3.BACK,0.,1.)
		elif absf(n[idx[k]].z)<.3:
			for j in 3:
				var a:=idx[k+j]
				var b:=idx[k+(j+1)%3]
				if p[a].z<=0. or p[b].z<=0.:continue
				# The wound edge gives the outward side even on counters.
				# Smoothed vertex normals at a very short serif can point
				# into the neighbouring segment and invert the offset.
				var normal:=(p[b]-p[a]).cross(Vector3.BACK).normalized()
				if normal.is_zero_approx():continue
				edges.append(b)
				edges.append(a)
				outward[p[a]]=outward.get(p[a],Vector3.ZERO)+normal
				outward[p[b]]=outward.get(p[b],Vector3.ZERO)+normal
	# Inside tight counters the outer offset could run backwards. Limit
	# each end's advance to 45% of the edge, shared by both adjacent strips.
	for v:Vector3 in outward:outward[v]=outward[v].normalized()
	for i in range(0,edges.size(),2):
		var a:=p[edges[i]]
		var b:=p[edges[i+1]]
		var span:=(b-a).length()
		var axis:=(b-a).normalized()
		var left:float=outward[a].dot(axis)*.008
		var right:float=-outward[b].dot(axis)*.008
		if left>.45*span:outward[a]*=.45*span/left
		if right>.45*span:outward[b]*=.45*span/right
	# Lip and foot are measured in em. The main face is set down behind
	# the rolled lip, not enlarged, so no stem or counter is pinched off.
	for i in range(0,edges.size(),2):
		var a:=p[edges[i]]
		var b:=p[edges[i+1]]
		var na:Vector3=outward[a]
		var nb:Vector3=outward[b]
		# The edge pair was reversed when it was stored above.
		var normal:=Vector3.BACK.cross(b-a).normalized()
		var outer_a:=a+na*.008
		var outer_b:=b+nb*.008
		for offset in [Vector3.FORWARD*.12,Vector3.FORWARD*.008]:
			metal.pair(outer_a+offset,outer_b+offset,normal,normal,1.,1.+offset.z/.12)
		metal.join()
		metal.pair(outer_a+Vector3.FORWARD*.008,outer_b+Vector3.FORWARD*.008,normal,normal,2.,0.)
		metal.pair(a+na*.004,b+nb*.004,Vector3.BACK,Vector3.BACK,2.,.56)
		metal.join()
		metal.pair(a+Vector3.FORWARD*.015,b+Vector3.FORWARD*.015,-normal,-normal,2.,1.)
		metal.join()
		var foot:=Vector3.FORWARD*.12
		seat.pair(a+foot,b+foot,Vector3.BACK,Vector3.BACK,0.,0.)
		seat.pair(a+foot+na*.047,b+foot+nb*.047,Vector3.BACK,Vector3.BACK,0.,1.)
		seat.join()
	var mesh:=ArrayMesh.new()
	if not metal.faces.is_empty():metal.upload(mesh,finish)
	if not seat.faces.is_empty():seat.upload(mesh,under)
	return mesh
