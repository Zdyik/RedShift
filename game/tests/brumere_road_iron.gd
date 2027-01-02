extends SceneTree
## Geometry, reduction and placement tests for the street ironwork.
const Batch=preload("res://worlds/brumere/batch.gd")
const Rail=preload("res://worlds/brumere/road_iron.gd")
var failures:=0

func check(ok:bool,label:String)->void:
	if ok:return
	failures+=1
	printerr("FAIL ",label)

func faces(index:PackedInt32Array,v:PackedVector3Array,n:PackedVector3Array)->bool:
	for i in range(0,index.size(),3):
		var a:=index[i]
		var b:=index[i+1]
		var c:=index[i+2]
		if mini(a,mini(b,c))<0 or maxi(a,maxi(b,c))>=v.size():return false
		var cross:=(v[c]-v[a]).cross(v[b]-v[a])
		if not cross.is_finite() or cross.length_squared()<1.e-18:return false
		if cross.dot(n[a]+n[b]+n[c])<=0.:return false
	return true

func validate(key:String,mesh:ArrayMesh)->void:
	var data:=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var index:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var sizes:=[index.size()/3]
	check(faces(index,v,n),key+" winding")
	var levels:Array=mesh.get("_surfaces")[0].get("lods",[])
	for i in range(1,levels.size(),2):
		var raw:PackedByteArray=levels[i]
		var reduced:=PackedInt32Array()
		for j in range(0,raw.size(),2): reduced.append(raw.decode_u16(j))
		check(faces(reduced,v,n),key+" reduced faces")
		check(reduced.size()/3<sizes[-1],key+" diminishing detail")
		sizes.append(reduced.size()/3)
	if key.begins_with("road_bay"):
		check(is_equal_approx(mesh.get_aabb().size.x,Rail.BAY),key+" span")
		check(sizes[-1]<=110,key+" distant triangle count")
		if key=="road_bay_0":
			check(sizes.size()==4 and sizes[0]<9300,key+" four economical levels")
			var peaks:={}
			for p in v:
				if p.y>1.665:peaks[roundi(p.x/Rail.PITCH)]=true
			check(peaks.size()==11,key+" fine spearheads")
	print(key," ",sizes," triangles")

func _initialize()->void:
	var lib:=Batch.make_palette()
	for lod in 4:
		var b:=Batch.new(lib)
		var a:=Vector3(0,.12,0)
		var stop:=a+Vector3.RIGHT*21.
		Rail.run(b,a,stop,lod,71)
		var owners:=b.body.get_shape_owners()
		for owner in owners:
			var tf:=b.body.shape_owner_get_transform(owner)
			var bounds:=b.body.shape_owner_get_shape(owner,0).get_debug_mesh().get_aabb()
			var limits:=tf*bounds
			check(limits.position.x>=0. and limits.end.x<=21. and limits.size.z<=Rail.PIER,"bounded support")
		var join:=stop-Vector3(.315,0.,.315)
		Rail.run(b,join,join+Vector3.BACK*21.,lod,71)
		check(b.body.get_shape_owners().size()==owners.size()*2-1,"shared corner pier")
		b.finish().free()
		var scenery:=Batch.new(lib)
		scenery.collision=false
		Rail.run(scenery,a,a+Vector3(5.,0.,5.),lod,8)
		check(scenery.body==null,"scenery has no collision")
		scenery.finish().free()
	for key:String in lib.meshes:
		if key.begins_with("road_"):validate(key,lib.meshes[key])
	print("ROAD IRON ",failures," failures")
	quit(int(failures>0))
