extends SceneTree
## Turns the raw parts written by weapons.py and hands.py into packed scenes and merged meshes.
## godot --headless --path game --script tools/arsenal/pack.gd -- <raw folder> [name ...]
const OUT:="res://assets/arsenal/"

func _initialize():
	var args:=OS.get_cmdline_user_args()
	var folder:String=args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var names:=Array(args.slice(1))
	var all_:=names.is_empty()
	names.erase("hand")
	if all_:
		for f in DirAccess.get_files_at(folder):
			if f.ends_with(".json"):names.append(f.get_basename())
	for n in names:_pack(folder,n)
	if FileAccess.file_exists(folder+"/hand.rig") and (args.size()<2 or "hand" in args):
		_hand(folder,1.)
		_hand(folder,-1.)
	quit()

func _arrays(raw:PackedFloat32Array,idx:PackedInt32Array,count:int)->Array:
	var pos:=PackedVector3Array();var nor:=PackedVector3Array();var col:=PackedColorArray()
	var pay:=PackedByteArray();var uv:=PackedVector2Array();var uv2:=PackedVector2Array()
	pos.resize(count);nor.resize(count);col.resize(count);pay.resize(count*4);uv.resize(count);uv2.resize(count)
	for i in count:
		var k:=i*18
		pos[i]=Vector3(raw[k],raw[k+1],raw[k+2])
		nor[i]=Vector3(raw[k+3],raw[k+4],raw[k+5]).normalized()
		col[i]=Color(raw[k+6],raw[k+7],raw[k+8],raw[k+9])
		for j in 4:pay[i*4+j]=int(clampf(raw[k+10+j],0.,1.)*255.+.5)
		uv[i]=Vector2(raw[k+14],raw[k+15])
		uv2[i]=Vector2(raw[k+16],raw[k+17])
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pos;a[Mesh.ARRAY_NORMAL]=nor;a[Mesh.ARRAY_COLOR]=col
	a[Mesh.ARRAY_CUSTOM0]=pay;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_TEX_UV2]=uv2;a[Mesh.ARRAY_INDEX]=idx
	return a

func _mesh(a:Array,lods:=true)->ArrayMesh:
	var form:=Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var im:=ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,"",form)
	if lods and a[Mesh.ARRAY_INDEX].size()>900:im.generate_lods(50.,-1.,[])
	return im.get_mesh()

func _pack(folder:String,id:String):
	var head:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(folder+"/"+id+".json"))
	var blob:=FileAccess.get_file_as_bytes(folder+"/"+id+".bin")
	var root:=Node3D.new()
	root.name=id.capitalize().replace(" ","")
	var all:=[]
	var tris:=0
	for part in head.parts:
		var n:int=part.verts
		var from:int=part.at
		var raw:=blob.slice(from,from+n*72).to_float32_array()
		var idx:=blob.slice(from+n*72,from+n*72+int(part.tris)*12).to_int32_array()
		var a:=_arrays(raw,idx,n)
		var mi:=MeshInstance3D.new()
		mi.name=part.name
		mi.mesh=_mesh(a)
		mi.set_meta("pivot",Vector3(part.pivot[0],part.pivot[1],part.pivot[2]))
		root.add_child(mi)
		mi.owner=root
		tris+=int(part.tris)
		if part.name=="shell":continue            # a loose round, only seen in the hand
		if all.is_empty():all=a
		else:
			var base:int=all[Mesh.ARRAY_VERTEX].size()
			for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
				var merged=all[k]
				merged.append_array(a[k])
				all[k]=merged
			var more:=PackedInt32Array(idx)
			for i in more.size():more[i]+=base
			var list:PackedInt32Array=all[Mesh.ARRAY_INDEX]
			list.append_array(more)
			all[Mesh.ARRAY_INDEX]=list
	var marks:={}
	for k in head.marks:marks[k]=Vector3(head.marks[k][0],head.marks[k][1],head.marks[k][2])
	root.set_meta("marks",marks)
	var scene:=PackedScene.new()
	scene.pack(root)
	ResourceSaver.save(scene,OUT+id+".scn",ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(_mesh(all),OUT+id+"_whole.res",ResourceSaver.FLAG_COMPRESS)
	print("PACK ",id," ",tris," tris  ",FileAccess.get_file_as_bytes(OUT+id+".scn").size()/1024," + ",FileAccess.get_file_as_bytes(OUT+id+"_whole.res").size()/1024," KB")
	root.free()

## The left hand is the right one mirrored through its own plane.
func _hand(folder:String,side:float):
	var rig:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(folder+"/hand.rig"))
	var blob:=FileAccess.get_file_as_bytes(folder+"/hand.raw")
	var n:int=rig.verts
	var raw:=blob.slice(0,n*104).to_float32_array()
	var idx:=blob.slice(n*104).to_int32_array()
	var M:=Vector3(1.,1.,side)
	var pos:=PackedVector3Array();var nor:=PackedVector3Array();var col:=PackedColorArray();var pay:=PackedByteArray()
	var uv:=PackedVector2Array();var uv2:=PackedVector2Array();var bones:=PackedInt32Array();var load_:=PackedFloat32Array()
	for i in n:
		var k:=i*26
		pos.append(Vector3(raw[k],raw[k+1],raw[k+2])*M)
		nor.append((Vector3(raw[k+3],raw[k+4],raw[k+5])*M).normalized())
		col.append(Color(raw[k+6],raw[k+7],raw[k+8],raw[k+9]))
		for j in 4:pay.append(int(clampf(raw[k+10+j],0.,1.)*255.+.5))
		uv.append(Vector2(raw[k+14],raw[k+15]))
		uv2.append(Vector2(raw[k+16],raw[k+17]))
		for j in 4:bones.append(int(raw[k+18+j]))
		for j in 4:load_.append(raw[k+22+j])
	if side<0.:
		for i in range(0,idx.size(),3):
			var t:=idx[i]
			idx[i]=idx[i+1]
			idx[i+1]=t
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pos;a[Mesh.ARRAY_NORMAL]=nor;a[Mesh.ARRAY_COLOR]=col;a[Mesh.ARRAY_CUSTOM0]=pay
	a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_TEX_UV2]=uv2;a[Mesh.ARRAY_BONES]=bones;a[Mesh.ARRAY_WEIGHTS]=load_;a[Mesh.ARRAY_INDEX]=idx
	var sk:=Skeleton3D.new()
	sk.name="Hand"
	var at:=[]
	for b in rig.bones:
		var p:=Vector3(b[2][0],b[2][1],b[2][2])*M
		at.append(p)
		var i:=sk.add_bone(b[0])
		if int(b[1])>=0:sk.set_bone_parent(i,int(b[1]))
		sk.set_bone_rest(i,Transform3D(Basis.IDENTITY,p-(at[int(b[1])] if int(b[1])>=0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	var axes:={}
	for f in rig.axes:
		var q:=Vector3(rig.axes[f][0],rig.axes[f][1],rig.axes[f][2])
		axes[f]=q if side>0. else Vector3(-q.x,-q.y,q.z)
	sk.set_meta("axes",axes)
	sk.set_meta("side",side)
	var mi:=MeshInstance3D.new()
	mi.name="Glove"
	mi.mesh=_mesh(a,false)
	sk.add_child(mi)
	mi.owner=sk
	mi.skin=sk.create_skin_from_rest_transforms()
	mi.skeleton=NodePath("..")
	var scene:=PackedScene.new()
	scene.pack(sk)
	var file:=OUT+("hand_r" if side>0. else "hand_l")+".scn"
	ResourceSaver.save(scene,file,ResourceSaver.FLAG_COMPRESS)
	print("PACK ",file.get_file()," ",idx.size()/3," tris ",FileAccess.get_file_as_bytes(file).size()/1024," KB")
	sk.free()
