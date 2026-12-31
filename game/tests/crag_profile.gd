extends SceneTree
## Compare shipped near stones to the original meshes. The visual layer
## must not move collision bounds or discard imported screen-space LODs.
const Geology=preload("res://worlds/jing/geology.gd")
const Rocks=preload("res://worlds/brumere/outcrops.gd")
var faults:=0

func check(ok:bool,label:String)->void:
	if ok:return
	if faults<8:printerr("FAIL ",label)
	faults+=1

func _initialize()->void:
	var scans:=Rocks.new()
	scans.pages=Texture2DArray.new()
	var old:=Rocks.new()
	for i in 6:
		var raw:=old.mesh("stone",i,0)
		check(raw.surface_get_array_index_len(0)==scans.support_mesh(i).surface_get_array_index_len(0),"river collision changed")
		compare("stone_%d"%i,raw,scans.mesh("stone",i,0))
		for tier in [1,2]:
			check(old.mesh("stone",i,tier).surface_get_array_index_len(0)==scans.mesh("stone",i,tier).surface_get_array_index_len(0),"outer tier changed")
	var rock:=Geology.new()
	var plate:Mesh=rock.meshes.shale
	check(plate.surface_get_array_len(0)==71 and lengths(plate).size()==126*3,"shale vertices")
	check(plate.get("_surfaces")[0].lods[1].size()==35*6,"shale coarse tier")
	for key in ["jl_face","jl_cliff","boulder_01"]:
		var source=load("res://worlds/jing/materials/scans/"+key+("_1k" if key=="boulder_01" else "")+".gltf").instantiate()
		var base:Mesh=source.find_children("*","MeshInstance3D",true,false)[0].mesh
		compare(key,base,rock.meshes[key])
		source.free()
	print("CRAG PROFILE ",faults," failures")
	quit(1 if faults else 0)

func lengths(mesh:Mesh)->PackedFloat32Array:
	var data:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var edges:=PackedFloat32Array()
	var reversed:=0
	check(uv.size()==points.size() and data[Mesh.ARRAY_TANGENT].size()==4*points.size(),"missing UV or tangent")
	for j in range(0,ids.size(),3):
		var a:=ids[j]
		var b:=ids[j+1]
		var c:=ids[j+2]
		var axis:=(points[c]-points[a]).cross(points[b]-points[a])
		if axis.dot(normals[a]+normals[b]+normals[c])<0.:reversed+=1
		for i in 3:
			var n:=ids[j+i]
			check(uv[n].is_finite() and points[n].is_finite() and normals[n].is_finite(),"invalid surface")
			edges.append(points[n].distance_to(points[ids[j+(i+1)%3]]))
	check(reversed*3.<ids.size()*.07,"winding error")
	edges.sort()
	return edges

func compare(key:String,old:Mesh,fresh:Mesh)->void:
	var old_data:Dictionary=old.get("_surfaces")[0]
	var data:Dictionary=fresh.get("_surfaces")[0]
	var old_edges:=lengths(old)
	var edges:=lengths(fresh)
	var near:=edges[edges.size()*95/100]
	var was:=old_edges[old_edges.size()*95/100]
	var lod:Array=data.lods
	var count:int=data.vertex_count
	var original:Dictionary = {}
	for i in range(0,old_data.lods.size(),2):
		original[old_data.lods[i]]=old_data.lods[i+1]
	var shift:int=count-old_data.vertex_count if key!="boulder_01" else 0
	var old_width:=2 if old_data.vertex_count<65536 else 4
	for i in range(1,lod.size(),2):
		var stream:PackedByteArray=lod[i]
		var before:PackedByteArray=original.get(lod[i-1],old_data.index_data)
		var width:=2 if count<65536 else 4
		check(before.size()/old_width==stream.size()/width,"LOD changed size")
		for j in range(0,stream.size(),width):
			var index:=stream.decode_u16(j) if width==2 else stream.decode_u32(j)
			var k:=j*old_width/width
			var source:=before.decode_u16(k) if old_width==2 else before.decode_u32(k)
			check(index<count and index==source+shift,"LOD faces mismatch")
	check(fresh.get_aabb().get_center().distance_to(old.get_aabb().get_center())<.05,"pivot moved")
	check(lod.size()==old_data.lods.size()+2 and fresh.surface_get_material(0)!=null,"missing fallback material or LOD")
	check(near<was*.85 and edges.size()>old_edges.size(),"no measurable refinement")
	print(key," faces ",old_edges.size()/3," -> ",edges.size()/3," 95th %.4f -> %.4f max %.4f -> %.4f"%[was,near,old_edges[-1],edges[-1]]," LOD ",lod.size()/2)

