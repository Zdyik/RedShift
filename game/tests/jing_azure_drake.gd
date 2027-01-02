extends SceneTree
const Drake=preload("res://worlds/jing/azure_drake.gd")
var failures:=0

func check(passed:bool, message:String)->void:
	if passed:return
	if failures<6:push_error(message)
	failures+=1

func _initialize()->void:
	for fine:bool in [false,true]:
		var start:=Time.get_ticks_usec()
		var mesh:=Drake.build(fine)
		var millis:=(Time.get_ticks_usec()-start)*.001
		check(mesh.get_surface_count()==1,"drake batching")
		var material:=mesh.surface_get_material(0) as ShaderMaterial
		check(material.shader.get_shader_uniform_list().size()>=2,"shader compile")
		check(material.get_shader_parameter("fine")==fine,"detail tier")
		var a:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var bones:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
		var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var vertex_types:={}
		var talons:={}
		for i in points.size():
			var p:=points[i]
			var type:=roundi(bones[i].x)
			check(normals[i].is_normalized() and p.is_finite(),"normal or position")
			vertex_types[type]=true
			if type==Drake.FANG and p.y<-.397:talons[Vector2(signf(p.x),bones[i].y)]=true
			if type in [Drake.ANTLER,Drake.ORBIT,Drake.BARBEL]:
				check(is_equal_approx(bones[i].y,Drake.HEAD),"loose skull part")
		check(talons.size()==4,"missing foot")
		check(vertex_types.size()==12,"lost material class")
		for i in range(0,idx.size(),3):
			var v:=points[idx[i]]
			var b:=points[idx[i+1]]
			var c:=points[idx[i+2]]
			check((b-v).cross(c-v).length_squared()>1.e-25,"degenerate triangle")
		var lods:Array=mesh.get("_surfaces")[0]["lods"]
		check(lods.size()==4,"missing distant topology")
		var sizes:=PackedInt32Array([idx.size()/3])
		for j in range(1,lods.size(),2):
			var data:PackedByteArray=lods[j]
			var size:=data.size()/6
			check(size<sizes[-1],"lod size")
			var bounds:=Vector3.ZERO
			for i in size*3:
				var k:=data.decode_u16(i*2)
				check(k<points.size(),"lod index")
				bounds=bounds.max(points[k].abs())
			check(bounds.y>.58 and bounds.z>4.7 and bounds.x>.38,"silhouette lost")
			sizes.append(size)
		print("AZURE photo ",fine," vertices ",points.size()," tris ",sizes," build ",millis,"ms bounds ",mesh.get_aabb())
	print("AZURE ",failures," failures")
	quit(int(failures>0))
