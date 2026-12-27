extends RefCounted
## Refine only the loaded seat of Sofa_01, once per cache. Keep the scanned
## UVs and tangent frame. Other sofas, arms, and the source resource are
## independent of the reading room cushions.
var positions:PackedVector3Array
var normals:PackedVector3Array
var tangents:PackedFloat32Array
var uv:PackedVector2Array
var indices:=PackedInt32Array()
var splits:={}
var frame:Transform3D

static func pressure(x:float,z:float)->Vector2:
	var side:=1. if x>0. else -1.
	var q:=Vector2(absf(x)-(.691 if side>0. else .751),z-(.107 if side>0. else .074))
	q=q.rotated(.13 if side>0. else -.22)/Vector2(.322 if side>0. else .272,.163)
	var r:=q.length()
	var load:=1.-smoothstep(.48,1.14,r)
	var lip:=1.-smoothstep(0.,.33,absf(r-1.125))
	var wrinkle:=sin(q.x*17.+q.y*5.)*cos(q.y*11.-q.x*4.)
	var wear:=Vector2((absf(x)-.481)*3.22,(z-.212)*5.64).length_squared()
	var sag:=-.030*load+lip*(.0065+.0045*wrinkle)-.019*exp(-wear)
	var cover:=(1.-smoothstep(.166,.231,absf(x+.276)))*smoothstep(-.115,-.068,z)
	return Vector2(sag,clampf(.48*load+.26*cover+.095*lip+.066*exp(-wear),0.,1.))

func _middle(a:int,b:int)->int:
	var key:=Vector2i(mini(a,b),maxi(a,b))
	if splits.has(key):return splits[key]
	var k:=positions.size()
	splits[key]=k
	positions.append((positions[a]+positions[b])*.5)
	uv.append((uv[a]+uv[b])*.5)
	normals.append((normals[a]+normals[b]).normalized())
	for j in 4:tangents.append(lerpf(tangents[4*a+j],tangents[4*b+j],.5) if j!=3 else tangents[4*a+3])
	return k

# Longest-edge bisection with a common split decision on each edge, so
# adjacent triangles (including duplicate UV seams) meet after displacement.
func _edge(a:Vector3,b:Vector3)->float:
	if minf(a.y,b.y)>.59 or maxf(a.y,b.y)<.452 or maxf(a.z,b.z)<-.187:return 0.
	if minf(a.x,b.x)>1.07 or maxf(a.x,b.x)<-1.07:return 0.
	return a.distance_squared_to(b)

func _triangle(a:int,b:int,c:int):
	var x:=frame*positions[a]
	var y:=frame*positions[b]
	var z:=frame*positions[c]
	var ab:=_edge(x,y)
	var bc:=_edge(y,z)
	var ca:=_edge(z,x)
	if maxf(ab,maxf(bc,ca))<.036*.036:
		indices.append(a)
		indices.append(b)
		indices.append(c)
	elif ab>=bc and ab>=ca:
		var mid:=_middle(a,b)
		_triangle(a,mid,c)
		_triangle(mid,b,c)
	elif bc>=ca:
		var mid:=_middle(b,c)
		_triangle(b,mid,a)
		_triangle(mid,c,a)
	else:
		var mid:=_middle(c,a)
		_triangle(c,mid,b)
		_triangle(mid,a,b)

# Same deformation function is used for the throw in soft_contact.gdshaderinc.
# Store two normalised poses on the cached mesh. Every room owns only its
# blend weights, so loading a seat never rewrites the mesh or other sofas.
static func sink(x:float,z:float,side:float)->float:
	var q:=Vector2((x-side*.326)/.295,(z-.241)/.194)
	var r:=q.length()
	var dip:=1.-smoothstep(.39,1.21,r)
	var rim:=1.-smoothstep(.04,.41,absf(r-1.2))
	return (-.074*dip+.011*rim)*(1.-smoothstep(.318,.45,z))

func _seat_pose(scale:Vector3,side:float)->Array:
	var verts:=positions.duplicate()
	var ns:=normals.duplicate()
	var ts:=tangents.duplicate()
	for i in positions.size():
		var p:=frame*positions[i]
		if p.y<.408 or p.y>.561 or absf(p.x-side*.326)>.50 or p.z<-.084 or p.z>.45:continue
		var w:=smoothstep(.408,.483,p.y)*(1.-smoothstep(.528,.561,p.y))
		var d:=sink(p.x,p.z,side)*w
		verts[i].y+=d/scale.y
		var dx:=sink(p.x+.011,p.z,side)-sink(p.x-.011,p.z,side)
		var dz:=sink(p.x,p.z+.011,side)-sink(p.x,p.z-.011,side)
		var n:=(ns[i]-Vector3(dx*scale.x,0.,dz*scale.z)*ns[i].y*w/(.022*scale.y)).normalized()
		ns[i]=n
		var t:=Vector3(ts[i*4],ts[i*4+1],ts[i*4+2]).slide(n).normalized()
		for j in 3:ts[i*4+j]=t[j]
	var shape:=[]
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX]=verts
	shape[Mesh.ARRAY_NORMAL]=ns
	shape[Mesh.ARRAY_TANGENT]=ts
	return shape

func loaded(source:Mesh)->Mesh:
	var arrays:=source.surface_get_arrays(0)
	var mat:=source.surface_get_material(0) as BaseMaterial3D
	if not mat or arrays[Mesh.ARRAY_TANGENT]==null:return source
	positions=arrays[Mesh.ARRAY_VERTEX]
	normals=arrays[Mesh.ARRAY_NORMAL]
	tangents=arrays[Mesh.ARRAY_TANGENT]
	uv=arrays[Mesh.ARRAY_TEX_UV]
	var box:=source.get_aabb()
	var scale:=Vector3(2.448,1.032,.98)/box.size
	var origin:=Vector3(box.get_center().x,box.position.y,box.get_center().z)
	frame=Transform3D(Basis.from_scale(scale),Vector3.UP*.027-origin*scale)
	var triangles:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	for i in range(0,triangles.size(),3):
		_triangle(triangles[i],triangles[i+1],triangles[i+2])
	var colors:=PackedColorArray()
	colors.resize(positions.size())
	colors.fill(Color.WHITE)
	for i in positions.size():
		var p:=frame*positions[i]
		if p.y<.452 or p.y>.59 or p.z<-.187 or absf(p.x)>1.07:continue
		var mask:=smoothstep(.452,.508,p.y)*(1.-smoothstep(.54,.59,p.y))
		mask*=smoothstep(-.187,-.104,p.z)*(1.-smoothstep(.98,1.07,absf(p.x)))
		var sample:=pressure(p.x,p.z)*mask
		positions[i].y+=sample.x/scale.y
		var h:=.008
		var dx:=pressure(p.x+h,p.z).x-pressure(p.x-h,p.z).x
		var dz:=pressure(p.x,p.z+h).x-pressure(p.x,p.z-h).x
		var slope:=Vector3(dx*scale.x,0.,dz*scale.z)*mask/(2.*h*scale.y)
		var n:=(normals[i]-slope*normals[i].y).normalized()
		normals[i]=n
		var t:=Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2]).slide(n).normalized()
		for j in 3:tangents[i*4+j]=t[j]
		var tint:=Color(1.,.74,.59) if p.x>0. else Color(.68,.96,1.)
		colors[i]=Color.WHITE.lerp(tint,sample.y).darkened(sample.y)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TANGENT]=tangents
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var fabric:=mat.duplicate() as BaseMaterial3D
	fabric.vertex_color_use_as_albedo=true
	fabric.vertex_color_is_srgb=false
	var result:=ArrayMesh.new()
	result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	result.add_blend_shape("SeatLeft")
	result.add_blend_shape("SeatRight")
	var poses:Array[Array]=[_seat_pose(scale,-1.),_seat_pose(scale,1.)]
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,poses)
	result.surface_set_material(0,fabric)
	return result
