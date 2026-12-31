extends SceneTree
## Offline mesh bake, no network or GLTF imports needed when playing.
## Inputs CC0 from Poly Haven (see both worlds' SOURCES.md). Put raw glTF and
## bin files in qa/jing_sources/valley. Run gltfpack 0.25 there with
## -i coastal_cliff_01_1k.gltf -o near_cliff.gltf -tr -noq -kn -km -si .182 -se .005 -sp
## then godot --headless --path game -s res://tests/bake_crags.gd.
const DIR := "res://../qa/jing_sources/valley/"
const JING := "res://worlds/jing/materials/scans/"
const BRUM := "res://worlds/brumere/nature/outcrop/"
var gltf: Dictionary
var data: PackedByteArray
var failures:=0

func _initialize()->void:
	var source=load(BRUM+"brumere_outcrops.glb").instantiate()
	_open("rock_moss_set_01_2k")
	for child in source.find_children("*","MeshInstance3D",true,false):
		var key:=String(child.name)
		if not key.begins_with("stone_") or not key.ends_with("_0"):continue
		_bake(child.mesh,key,int(key.get_slice("_",1)),.021)
	source.free()
	for name in ["jl_face","jl_cliff"]:
		source=load(JING+name+".gltf").instantiate()
		_open("near_cliff" if name=="jl_cliff" else "rock_face_02_2k")
		var mesh:Mesh=source.find_children("*","MeshInstance3D",true,false)[0].mesh
		_bake(mesh,name,0,.162 if name=="jl_cliff" else .028)
		source.free()
	source=load(JING+"boulder_01_1k.gltf").instantiate()
	var block:ArrayMesh=source.find_children("*","MeshInstance3D",true,false)[0].mesh
	_bake(block,"boulder_01",0,.008)
	source.free()
	quit(failures)

func _open(name:String)->void:
	gltf=JSON.parse_string(FileAccess.get_file_as_string(DIR+name+".gltf"))
	data=FileAccess.get_file_as_bytes(DIR+gltf.buffers[0].uri)
	assert(data.size()==int(gltf.buffers[0].byteLength))

func _indices(bin:PackedByteArray,wide:bool)->PackedInt32Array:
	if wide:return bin.to_int32_array()
	var result:=PackedInt32Array()
	result.resize(bin.size()/2)
	for i in result.size(): result[i]=bin.decode_u16(i*2)
	return result

func _channel(id:int)->PackedByteArray:
	var item:Dictionary=gltf.accessors[id]
	var view:Dictionary=gltf.bufferViews[int(item.bufferView)]
	var start:=int(view.get("byteOffset",0))+int(item.get("byteOffset",0))
	return data.slice(start,start+int(view.byteLength))

# Same wrap as tools/prepare_jing_scans.cjs, including the inverse transpose.
func _sink(x:float,y:float)->float:
	return 6.6*(smoothstep(7.4,9.38,y)+smoothstep(-2.17,-.12,-y))+4.*smoothstep(40.,44.7,absf(x))

func _source(mesh:Mesh,key:String,slot:int)->Array:
	var primitive:Dictionary=gltf.meshes[slot].primitives[0]
	var info:Dictionary=primitive.attributes
	var xyz:=_channel(info.POSITION).to_float32_array()
	var normal:=_channel(info.NORMAL).to_float32_array()
	var uv:=_channel(info.TEXCOORD_0).to_float32_array()
	var ids:=_indices(_channel(primitive.indices),gltf.accessors[int(primitive.indices)].componentType==5125)
	for i in range(0,ids.size(),3):
		var tmp:=ids[i+1]
		ids[i+1]=ids[i+2]
		ids[i+2]=tmp
	var bounds:=mesh.get_aabb()
	var min3:Array=gltf.accessors[int(info.POSITION)].min
	var max3:Array=gltf.accessors[int(info.POSITION)].max
	var low:=Vector3(min3[0],min3[1],min3[2])
	var scale:=bounds.size/(Vector3(max3[0],max3[1],max3[2])-low)
	var points:=PackedVector3Array()
	var axes:=PackedVector3Array()
	var tex:=PackedVector2Array()
	for i in xyz.size()/3:
		var j:=i*3
		var p:=Vector3(xyz[j],xyz[j+1],xyz[j+2])
		var n:=Vector3(normal[j],normal[j+1],normal[j+2])
		if key=="jl_cliff":
			var theta:=p.x/15.2
			var bend:=Basis(Vector3.UP,theta)
			var r:=maxf(3.,15.2+p.z-_sink(p.x,p.y))
			n.x=(n.x+n.z*(_sink(p.x+.01,p.y)-_sink(p.x-.01,p.y))*50.)*15.2/r
			n.y+=n.z*(_sink(p.x,p.y+.01)-_sink(p.x,p.y-.01))*50.
			n=bend*n
			p=bend*Vector3(0.,p.y-4.5,r)
		else:
			p=(p-low)*scale+bounds.position
			n/=scale
		points.append(p)
		axes.append(n.normalized())
		tex.append(Vector2(uv[2*i],uv[2*i+1]))
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=axes
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_INDEX]=ids
	var model:=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var tool:=SurfaceTool.new()
	tool.create_from(model,0)
	tool.generate_tangents()
	return tool.commit_to_arrays()

func _bake(mesh:ArrayMesh,key:String,slot:int,threshold:float)->void:
	var old:=mesh.surface_get_arrays(0)
	var start:=0
	var wide:bool=old[Mesh.ARRAY_VERTEX].size()>=65536
	var near:Array
	if key=="boulder_01":
		# Boulder 01 already has 66k triangles. Keep the dense areas and
		# refine only the long facets, sharing every original LOD vertex.
		near=old.duplicate(true)
		Subdivide.new().split(near,.026,1.)
	else:
		near=_source(mesh,key,slot)
		if key=="jl_cliff":Subdivide.new().split(near,1.26,21.)
		if key=="stone_2_0":Subdivide.new().split(near,.113,1.5)
		start=near[Mesh.ARRAY_VERTEX].size()
		for field in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV]:
			near[field].append_array(old[field])
	var lods:Dictionary={}
	var indices:PackedInt32Array=old[Mesh.ARRAY_INDEX]
	for i in indices.size():indices[i]+=start
	lods[threshold]=indices
	var layers:Array=mesh.get("_surfaces")[0].lods
	for i in range(0,layers.size(),2):
		var stream:=_indices(layers[i+1],wide)
		for j in stream.size():stream[j]+=start
		lods[layers[i]]=stream
	var fresh:=ArrayMesh.new()
	fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,near,[],lods,Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var dest:=(BRUM if key.begins_with("stone_") else JING)+key+".res"
	if ResourceSaver.save(fresh,dest,ResourceSaver.FLAG_COMPRESS)!=OK:failures+=1
	print("Baked ",key," ",fresh.get_aabb()," triangles ",fresh.surface_get_array_index_len(0)/3," distant tiers ",lods.size())

class Subdivide:
	var points:PackedVector3Array
	var norms:PackedVector3Array
	var uv:PackedVector2Array
	var tangent:PackedFloat32Array
	var result:=PackedInt32Array()
	var middle:={}
	var shared:={}
	var limit:float
	var scale:float
	var relief:=Image.new()
	var extent:AABB

	# Midpoint splits are decided per physical edge. UV duplicates share
	# a common profile normal but keep separate UV and tangent channels.
	func split(a:Array,edge:float,size:float)->void:
		points=a[Mesh.ARRAY_VERTEX]
		var code:=relief.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://worlds/jing/materials/forest/rock_face_disp_1k.jpg"))
		assert(code==OK)
		extent=AABB(points[0],Vector3.ZERO)
		norms=a[Mesh.ARRAY_NORMAL]
		uv=a[Mesh.ARRAY_TEX_UV]
		tangent=a[Mesh.ARRAY_TANGENT]
		limit=edge*edge
		scale=size
		for i in points.size():
			extent=extent.expand(points[i])
			shared[points[i]]=shared.get(points[i],Vector3.ZERO)+norms[i]
		var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for i in range(0,ids.size(),3):
			var x:=ids[i]
			var y:=ids[i+1]
			var z:=ids[i+2]
			var xy:=_mid(x,y)
			var yz:=_mid(y,z)
			var zx:=_mid(z,x)
			if xy>=0 and yz>=0 and zx>=0:
				tri(x,xy,zx)
				tri(y,yz,xy)
				tri(z,zx,yz)
				tri(xy,yz,zx)
			elif xy>=0 and yz>=0:two(x,y,z,xy,yz)
			elif yz>=0 and zx>=0:two(y,z,x,yz,zx)
			elif zx>=0 and xy>=0:two(z,x,y,zx,xy)
			elif xy>=0:one(x,y,z,xy)
			elif yz>=0:one(y,z,x,yz)
			elif zx>=0:one(z,x,y,zx)
			else:tri(x,y,z)
		a[Mesh.ARRAY_VERTEX]=points
		a[Mesh.ARRAY_NORMAL]=norms
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_TANGENT]=tangent
		a[Mesh.ARRAY_INDEX]=result

	func tri(x:int,y:int,z:int)->void:
		result.append(x)
		result.append(y)
		result.append(z)

	func one(x:int,y:int,z:int,xy:int)->void:
		tri(x,xy,z)
		tri(xy,y,z)

	func two(x:int,y:int,z:int,xy:int,yz:int)->void:
		tri(xy,y,yz)
		if points[x].distance_squared_to(points[yz])<points[xy].distance_squared_to(points[z]):
			tri(x,xy,yz)
			tri(x,yz,z)
		else:
			tri(x,xy,z)
			tri(xy,yz,z)

	func _mid(a:int,b:int)->int:
		var p:=points[a]
		var q:=points[b]
		if p.distance_squared_to(q)<=limit:return -1
		var edge:=Vector2i(mini(a,b),maxi(a,b))
		if middle.has(edge):return middle[edge]
		var point:=(p+q)*.5
		var first:Vector3=shared[p].normalized()
		var last:Vector3=shared[q].normalized()
		var axis:=(first+last).normalized()
		# Project the interpolated edge onto the end tangent planes,
		# then cut thin facets with the local scanned rock heightfield.
		var span:=p.distance_to(q)
		var curvature:=(q-p).dot(last-first)*.125
		var plane:=Vector2(.86*point.x+.57*point.z,-point.y+.16*point.x-.11*point.z)
		var sample:=Vector2i(((plane*(3.6/scale)).posmod(1.)*1024.).floor())
		var erosion:=(relief.get_pixelv(sample).r-.54)*span*.46
		var offset:=clampf(curvature+erosion,-span*.146,span*.132)
		if scale<2.:
			offset*=smoothstep(.0 if scale==1. else .25,.16 if scale==1. else .48,point.y)
		var idx:=points.size()
		middle[edge]=idx
		points.append((point+axis*offset).clamp(extent.position,extent.end))
		var n:=(norms[a]+norms[b]).normalized()
		if n.is_zero_approx():n=norms[a]
		norms.append(n)
		uv.append((uv[a]+uv[b])*.5)
		var t:=Vector3(tangent[a*4],tangent[a*4+1],tangent[a*4+2])
		var v:=Vector3(tangent[b*4],tangent[b*4+1],tangent[b*4+2])
		if t.dot(v)>-.5:t+=v
		t=t.slide(n).normalized()
		if t.is_zero_approx():t=n.cross(Vector3.RIGHT if absf(n.x)<.69 else Vector3.UP).normalized()
		tangent.append(t.x)
		tangent.append(t.y)
		tangent.append(t.z)
		tangent.append(tangent[a*4+3])
		return idx
