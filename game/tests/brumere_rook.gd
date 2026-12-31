extends SceneTree
## Rebuild with -- bake. Ordinary verification reads the shipped arrays.
const Iron=preload("res://worlds/brumere/rook_iron.gd")
const Slate=preload("res://worlds/brumere/rook_slate.gd")
const ROOT:="res://worlds/brumere/foundry/"
var errors:=0
func check(ok:bool,label:String)->void:
	if ok:return
	errors+=1
	printerr("FAIL ",label)

func verify(name:String,mesh:ArrayMesh)->void:
	check(mesh!=null,name+" generated")
	if not mesh:return
	var a:=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	check(v.size()==n.size() and uv.size()==v.size(),name+" attributes")
	for i in v.size():
		if not n[i].is_normalized() or not v[i].is_finite() or not uv[i].is_finite():
			check(false,name+" invalid vertex")
			break
	var flat:=0
	var inverted:=0
	for i in range(0,idx.size(),3):
		var ia:=idx[i]
		var ib:=idx[i+1]
		var ic:=idx[i+2]
		var z:=(v[ic]-v[ia]).cross(v[ib]-v[ia])
		if not z.is_finite() or z.length_squared()<1e-20:flat+=1
		if z.dot(n[ia]+n[ib]+n[ic])<0.:inverted+=1
	print(name," triangles ",idx.size()/3," zero ",flat," reversed ",inverted," size ",mesh.get_aabb().size)
	check(flat==0 and inverted==0,name+" area and winding")
	if name=="rook_bow":
		var middle:=0
		for pt in v:
			if absf(pt.x)<.001 and absf(pt.y+1.28)<.31:middle+=1
		check(middle>=24,"rolled arch at apex")
		check(mesh.get_aabb().size.x>16. and mesh.get_aabb().size.x<16.6,"spring reaches pier socket")
	if name=="weather_tip":
		check(absf(mesh.get_aabb().end.y-1.6)<.0001,"original mast clearance")
		for p in v:
			if p.y<1.58:continue
			check(Vector2(p.x,p.z).length()<.002,"no flat pole at crown")
	if "bake" in OS.get_cmdline_user_args() and errors==0:
		check(ResourceSaver.save(mesh,ROOT+name+".res",ResourceSaver.FLAG_COMPRESS)==OK,"saving "+name)

func _assembly()->void:
	# Late load so baking from an empty foundry directory stays possible.
	var batch_type=load("res://worlds/brumere/batch.gd")
	var track=load("res://worlds/brumere/railway.gd").new()
	var terminal=load("res://worlds/brumere/terminal.gd").new()
	var stock:Dictionary=batch_type.make_palette()
	for lod in [0,1,2]:
		var b=batch_type.new(stock)
		track._bridge(b,Vector3(0,46,0),Basis.IDENTITY,16.,46.,lod,1316,Vector2(-11456.,0.))
		var required:={"rook_bow":2,"rook_side":16,"rook_kerb":16,"rook_post":16,"rook_cap":16,
			"rook_ashlar":1,"gas_cage":2,"gas_copper":2,"gas_shade":2,"lamp_foot":2}
		for pattern in required:
			var count:int=b.buffers.get(pattern,PackedFloat32Array()).size()/20
			check(count==(required[pattern] if lod==0 else 0),pattern+" LOD "+str(lod))
		check(b.body.get_shape_owners().size()==2,"unchanged rail barriers")
		for owner in b.body.get_shape_owners():
			var pose:Transform3D=b.body.shape_owner_get_transform(owner)
			check(absf(absf(pose.origin.z)-5.67)<.001,"rail clearance")
		b.root.free()
	var tower=batch_type.new(stock)
	terminal.b=tower
	terminal.roof=Color.WHITE
	for i in Slate.SIZES.size():
		var size:Vector2=Slate.SIZES[i]
		terminal._needle(Vector3(2,12,5),size.x,size.y)
		check(stock.meshes.has("slate_%d"%i),"missing roof "+str(i))
	check(tower.details.size()==Slate.SIZES.size(),"tapered roof coverage")
	terminal._needle(Vector3(2,12,5),1.,2.8)
	terminal.lod=1
	terminal._needle(Vector3(2,12,5),1.,2.8)
	check(tower.buffers.get("weather_tip",PackedFloat32Array()).size()==20*(Slate.SIZES.size()+2),"spire finial across LODs")
	check(tower.buffers.get("oxeye",PackedFloat32Array()).size()==20*15,"hooded vents")
	tower.root.free()

func _initialize()->void:
	var bake:="bake" in OS.get_cmdline_user_args()
	if bake:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	for name in ["rook_bow","rook_post","rook_cap","rook_side","gas_shade","gas_copper","gas_cage","rook_kerb","rook_ashlar","lamp_foot","gas_socket","weather_tip","oxeye"]:
		verify(name,Iron.new().pattern(name) if bake else load(ROOT+name+".res"))
	for i in Slate.SIZES.size():
		var label:="slate_%d"%i
		var skin:ArrayMesh=Slate.new().pattern(Slate.SIZES[i]) if bake else load(ROOT+label+".res")
		verify(label,skin)
		if skin:
			print(label," actual slates ",skin.get_meta("slates",0))
			check(skin.get_meta("slates",0)>350,label+" minimum course count")
	if not bake:_assembly()
	print("ROOK ",errors," failures")
	quit(1 if errors else 0)
