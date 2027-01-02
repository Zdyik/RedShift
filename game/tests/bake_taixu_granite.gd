extends SceneTree
## Offline conversion for tools/taixu_granite.cpp. Bake the complete surface
## and Godot's view-dependent simplifications, not per-load geometry.
const DIR := "res://worlds/jing/materials/"
func _initialize() -> void:
	var input := FileAccess.open("res://../qa/keel.bin",FileAccess.READ)
	if not input:
		push_error("Run tools/taixu_granite.cpp before this bake")
		quit(1)
		return
	for form in 3:
		var nv := input.get_32()
		var ni := input.get_32()
		if nv<2000 or ni<6000 or ni%3 or input.get_position()+nv*32+ni*4>input.get_length():
			quit(1)
			return
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=input.get_buffer(nv*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL]=input.get_buffer(nv*12).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV]=input.get_buffer(nv*8).to_vector2_array()
		arrays[Mesh.ARRAY_INDEX]=input.get_buffer(ni*4).to_int32_array()
		var importer:=ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays)
		importer.generate_lods(60.,-1.,[])
		var lods:={}
		print("Granite ",form,"  ",nv," vertices, ",ni/3," faces")
		for k in importer.get_surface_lod_count(0):
			var idx:=importer.get_surface_lod_indices(0,k)
			var scale:=importer.get_surface_lod_size(0,k)
			print("LOD ",snappedf(scale,.0001)," ",idx.size()/3," faces")
			if idx.size()>=5500:lods[scale*.46]=idx
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
		var roots:=_plant(mesh,arrays,form)
		if ResourceSaver.save(roots,DIR+"taixu_roots%d.res"%form,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		if ResourceSaver.save(mesh,DIR+"taixu_sill%d.res"%form,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	quit()

# Find outward-facing exposed ledges on the final position field. Pin
# tendrils into the same field and store local planting sockets for pines.
const UP := Vector3.UP
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var chart := PackedVector2Array()
var stem := PackedVector2Array()
var indices := PackedInt32Array()
var mid := PackedInt32Array()
var far := PackedInt32Array()
var rng := RandomNumberGenerator.new()

func _plant(mesh:ArrayMesh, arrays:Array, form:int) -> Mesh:
	rng.seed=23816+form*37
	verts.clear()
	norms.clear()
	chart.clear()
	stem.clear()
	indices.clear()
	mid.clear()
	far.clear()
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var sockets:=PackedVector3Array()
	var roots:=PackedVector3Array()
	for i in 37:
		var a:=TAU*i/37.+rng.randf_range(-.046,.046)
		var axis:=Basis(UP,a).z
		roots.append(axis*23.77-UP*.24)
		if i%4==2:
			# Outer trees rooted under the cap, hanging into open sky.
			sockets.append(axis*23.65-UP*.48)
		_shoots(roots[-1],axis,rng.randf_range(2.6,8.25),true)
	for pick in 3500:
		var idx:=rng.randi_range(0,points.size()-1)
		var p:=points[idx]
		var n:=normals[idx]
		var side:=p.slide(UP)
		if p.y> -3.4 or p.y < -23. or side.length()<17. or side.normalized().dot(n)<.42:continue
		if n.y>.18 and sockets.size()<34 and _clear(sockets,p,4.58):
			sockets.append(p)
		elif roots.size()<86 and n.y>-.41 and _clear(roots,p,3.4):
			roots.append(p)
			_shoots(p,side.normalized(),rng.randf_range(1.7,6.3),false)
	print("  ledges ",sockets.size()," roots ",roots.size()," triangles ",indices.size()/3," / ",mid.size()/3," / ",far.size()/3)
	mesh.set_meta("sockets",sockets)
	var foliage:=[]
	foliage.resize(Mesh.ARRAY_MAX)
	foliage[Mesh.ARRAY_VERTEX]=verts
	foliage[Mesh.ARRAY_NORMAL]=norms
	foliage[Mesh.ARRAY_TEX_UV]=chart
	foliage[Mesh.ARRAY_TEX_UV2]=stem
	foliage[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,foliage,[],{.12:mid,.32:far})
	return result

func _clear(grow:PackedVector3Array,v:Vector3,spacing:float) -> bool:
	for other in grow:
		if other.distance_squared_to(v)<spacing*spacing:return false
	return true

func _shoots(p:Vector3,out:Vector3,length_m:float,lip:bool) -> void:
	var tangent:=UP.cross(out)
	var foot:=p-out*(.68 if lip else .39)
	var joint:=p+out*(1.46 if lip else .42)-UP*.73
	var r:=rng.randf_range(.081,.20)
	_stick(foot,joint,r,r*.72,0.,0.,true)
	var lush:=rng.randf()>.42
	for branch in rng.randi_range(2,5):
		var head:=joint
		var length_here:=length_m*rng.randf_range(.41,1.28)
		var sections:=maxi(3,ceili(length_here/.56))
		var phase:=rng.randf()*TAU
		var splay:=rng.randf_range(-.36,.36)
		var thick:=r*rng.randf_range(.34,.91)
		for j in sections:
			var t:=float(j)/sections
			var f:=float(j+1)/sections
			var extent:=length_here*f
			var bend:=sin(f*10.+phase)*.21
			var tip:=joint-UP*extent+tangent*(splay*extent+bend)+out*(.32*sin(3.47*f+phase)+.42*f)
			tip+=tangent*rng.randf_range(-.19,.19)
			_stick(head,tip,thick*(1.-.9*t),thick*(1.-.9*f),t,f,branch==0)
			if f<.72 and rng.randf()<.39:
				var fork:=tip+tangent*rng.randf_range(-.68,.68)-UP*.63+out*.12
				_stick(tip,fork,thick*.45,.014,f,f+.02,false)
			if lush and f<.96:
				for k in 5:
					var a:=phase+(k+j*5)*2.4
					var reach:=out*cos(a)+tangent*sin(a)
					var size:=rng.randf_range(.31,.76)*(1.39-.80*f)
					var base:=head.lerp(tip,k*.18)
					_leaf(base,reach,size,f,k)
			head=tip

func _stick(a:Vector3,b:Vector3,r:float,s:float,u:float,v:float,main:bool)->void:
	var d:=a.direction_to(b)
	var t:=d.cross(Vector3.RIGHT).normalized()
	var w:=t.cross(d)
	var start:=verts.size()
	for i in 5:
		var n:=t*cos(i*TAU/5.)+w*sin(i*TAU/5.)
		var k:=start+i*2
		var l:=start+(i+1)%5*2
		verts.append(a+n*r-d*r*.53)
		verts.append(b+n*s+d*s*.47)
		norms.append(n)
		norms.append(n)
		chart.append(Vector2(i*.17,0.))
		chart.append(Vector2(i*.17,a.distance_to(b)))
		stem.append(Vector2(0.,u))
		stem.append(Vector2(0.,v))
		var tri:=PackedInt32Array([k,k+1,l,l,k+1,l+1])
		indices.append_array(tri)
		if main or r>.046:mid.append_array(tri)
		if main:far.append_array(tri)

func _leaf(p:Vector3,side:Vector3,size:float,f:float,lane:int) -> void:
	var a:=verts.size()
	var longitudinal:=(side-UP*rng.randf_range(.18,1.94)).normalized()
	var cross_axis:=UP.cross(side).rotated(longitudinal,rng.randf_range(-1.38,1.38))
	var n:=longitudinal.cross(cross_axis)
	var id:=rng.randi_range(0,4)
	for j in 4:
		var flip:=float(j%2)
		var t:=float(j/2)
		verts.append(p+size*(cross_axis*(flip-.5)*.42+longitudinal*t))
		norms.append(n)
		chart.append(Vector2(.162*id+.166*flip,.497*(1.-t)))
		stem.append(Vector2(1.,f+.12*t))
	var tri:=PackedInt32Array([a,a+1,a+2,a+1,a+3,a+2])
	indices.append_array(tri)
	if lane%2==0:mid.append_array(tri)
	if lane==0:far.append_array(tri)
