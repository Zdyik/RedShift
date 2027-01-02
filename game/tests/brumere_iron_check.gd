extends SceneTree
## Verify the actual castings, including reduced index buffers and the
## original queue footprint. No world, image capture or GPU required.
const Batch=preload("res://worlds/brumere/batch.gd")
const Smith=preload("res://worlds/brumere/wrought.gd")
var errors:=0

func check(ok:bool,label:String)->void:
	if ok:return
	errors+=1
	printerr("FAIL ",label)

func audit(mesh:ArrayMesh,key:String)->void:
	var data:=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var simpler:Array=mesh.get("_surfaces")[0].get("lods",[])
	var sizes:=[data[Mesh.ARRAY_INDEX].size()/3]
	var bad:=0
	var flat:=0
	var reverse:=0
	var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	for j in range(0,idx.size(),3):
		var a:=idx[j]
		var b:=idx[j+1]
		var c:=idx[j+2]
		var cross:=(v[c]-v[a]).cross(v[b]-v[a])
		if not cross.is_finite() or not n[a].is_finite(): bad+=1
		if cross.length_squared()<1e-18: flat+=1
		elif cross.dot(n[a]+n[b]+n[c])<0.:
			if reverse<3: print("Flipped face ",j/3," ",v[a])
			reverse+=1
	for j in range(1,simpler.size(),2):
		var bytes:PackedByteArray=simpler[j]
		sizes.append(bytes.size()/6)
		for k in range(0,bytes.size(),2):
			if bytes.decode_u16(k)>=v.size():bad+=1
	print(key," triangles ",sizes," invalid ",bad," flat ",flat," flipped ",reverse)
	check(bad+flat+reverse==0,key+" triangles")
	if key in ["quay_sleeve","quay_pin"]:return
	check(sizes.size()>1 and sizes.min()*2<sizes.max(),key+" distance mesh")
	if not key.begins_with("queue_") and key!="park_iron":return
	var points:=mesh.get_aabb()
	check(absf(points.size.x-Smith.WIDTH)<.01,key+" sockets meet the posts")
	var rise:=0.
	var ripple:=0.
	for p in v:
		if absf(p.x)<.05 and absf(p.y-Smith.CAP)<.07:rise=maxf(rise,p.y)
		if absf(absf(p.x)-.743)<.01 and p.y>Smith.CAP:
			ripple=maxf(ripple,p.y-Smith.CAP)
	if key!="park_iron":
		check(rise<Smith.CAP+.038,key+" handrail sag")
		check(ripple>.044,key+" raised welds")

func _initialize()->void:
	var b:=Batch.new(Batch.make_palette())
	var q:=Vector3(12.5,.12,75.)
	Smith.queue(b,q)
	var owners:=b.body.get_shape_owners()
	check(owners.size()==1,"one original queue collision")
	var shape:=b.body.shape_owner_get_shape(owners[0],0) as BoxShape3D
	check(shape.size==Vector3(.14,1.02,7.36),"queue footprint")
	check(b.body.shape_owner_get_transform(owners[0]).origin.is_equal_approx(q+Vector3(0,.51,3.6)),"queue alignment")
	check(b.buffers["wrought_post/wrought"].size()==100,"five posts")
	for front:float in [-1.,1.]:
		var bed:=Vector3(17,0,19+front*6.4)
		var prior:=b.body.get_shape_owners()
		Smith.bed(b,bed,front)
		var fresh:=b.body.get_shape_owners().slice(prior.size())
		check(fresh.size()==3,"three sided garden")
		for owner in fresh:
			var offset:=b.body.shape_owner_get_transform(owner).origin-bed
			var half_size:Vector3=b.body.shape_owner_get_shape(owner,0).size*.5
			var edge:=offset.abs()+half_size
			check(edge.x<8. and edge.z<1.85 and offset.y-half_size.y>.87,"guard stays inside stone bed")
			check(absf(offset.x)>7.7 or offset.z*front>1.6,"open inner path")
	check(b.buffers["wrought_post/wrought"].size()==33*20,"no double corner posts")
	check(b.buffers["park_iron/wrought"].size()==26*20,"two gardens, three sides each")
	for key in ["queue_iron","queue_scroll","park_iron","wrought_post"]:
		audit(b.palette.meshes[key],key)
	const Gallery=preload("res://worlds/brumere/gallery_iron.gd")
	audit(Gallery.new().assemble(false),"gallery")
	audit(Gallery.new().assemble(true),"return")
	preload("res://worlds/brumere/rook_splice.gd").install(b.palette)
	audit(b.palette.meshes.rook_splice,"rook_splice")
	preload("res://worlds/brumere/quay_forgings.gd").bind(b,true)
	for key in ["quay_panel","quay_pier","quay_pin","quay_sleeve","quay_throw_ring"]:
		audit(b.palette.meshes[key],key)
	b.root.free()
	print("BRUMERE IRON ",errors," failures")
	quit(int(errors>0))
