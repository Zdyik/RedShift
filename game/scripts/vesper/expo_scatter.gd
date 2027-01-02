extends RefCounted
## Scatter kernels sampled from the actual product. Streamed copies reuse
## one buffer per campaign. Independent of game RNG and camera position.
const COUNT:=5760

static func build(mesh:Mesh,channel:int)->ArrayMesh:
	var source:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
	var idx:PackedInt32Array=source[Mesh.ARRAY_INDEX]
	var uv:PackedVector2Array=source[Mesh.ARRAY_TEX_UV]
	var tags:PackedByteArray=source[Mesh.ARRAY_CUSTOM0] if channel!=0 else PackedByteArray()
	var area:=PackedFloat64Array()
	var total:=0.
	# One cumulative distribution. Drawing in order allows a single walk.
	for j in range(0,idx.size(),3):
		var a:=points[idx[j]]
		total+=(points[idx[j+1]]-a).cross(points[idx[j+2]]-a).length()
		area.append(total)
	var dice:=RandomNumberGenerator.new()
	dice.seed=71893+channel*911
	var vertex:=PackedVector3Array()
	var motor:=PackedVector2Array()
	var phases:=PackedVector2Array()
	vertex.resize(COUNT*3)
	motor.resize(COUNT*3)
	phases.resize(COUNT*3)
	var face:=0
	for j in COUNT:
		var target:=total*(j+dice.randf())/COUNT
		while face+1<area.size() and area[face]<=target:face+=1
		var a:=idx[3*face]
		var b:=idx[3*face+1]
		var c:=idx[3*face+2]
		var u:=sqrt(dice.randf())
		var v:=dice.randf()
		var point:=points[a].lerp(points[b].lerp(points[c],v),u)
		var petal:=lerpf(uv[a].x,lerpf(uv[b].x,uv[c].x,v),u) if channel==4 else 0.
		var part:=tags[a*4+3]/255. if channel!=0 else 0.
		var phase:=Vector2(dice.randf(),dice.randf())
		for k in 3:
			var pos:=j*3+k
			vertex[pos]=point
			motor[pos]=Vector2(petal,part)
			phases[pos]=phase
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertex
	data[Mesh.ARRAY_TEX_UV]=motor
	data[Mesh.ARRAY_TEX_UV2]=phases
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return result
