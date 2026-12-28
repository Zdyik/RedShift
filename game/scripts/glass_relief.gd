extends RefCounted
## Local reconstruction of the two surfaces of a laminated pane, in metres.
## The shot removes material on both sides but leaves a thin unbroken core.
const SKIN=preload("res://shaders/glass_spall.gdshader")
const HALF:=Vector2(1.095,1.39)
const DEPTH:=.0305
const RADII:=[.005,.009,.012,.015,.019,.024,.031,.038,.046,.055,.065,.077,.096,.125]
var pts:=PackedVector2Array()
var front:=PackedVector3Array()
var rear:=PackedVector3Array()
var mesh:=SurfaceTool.new()
var rng:=RandomNumberGenerator.new()

func _add(p:Vector2,za:float,zb:float) -> void:
	pts.append(p)
	front.append(Vector3(p.x,p.y,za))
	rear.append(Vector3(p.x,p.y,zb))

func _crater(d:Dictionary) -> void:
	rng.seed=d.seed
	var center:Vector2=d.point
	var room:=HALF-center.abs()
	var span:=minf(.125,minf(room.x,room.y)*.95)
	var scale:=span/.125
	# The two fracture cones diverge towards the rear. Keep a few mm of
	# irregular shoulders, with flat unstrained glass beyond the outer ring.
	var side:float=d.side
	var yaw:=rng.randf_range(0.,TAU)
	var rays:=rng.randi_range(23,31)
	var bend:=Vector2.from_angle(yaw)*.006
	var a:=DEPTH-.034
	var b:=-DEPTH+.013
	_add(center,a if side>0. else -b,b if side>0. else -a)
	for j in rays:
		var angle:=yaw+(j+rng.randf_range(-.32,.32))*TAU/rays
		var width:=rng.randf_range(.86,1.12)
		var ledge:=rng.randf_range(-.001,.0048)
		for i in RADII.size():
			var r:float=RADII[i]
			var free:=1.-smoothstep(.068,.121,r)
			var dir:=Vector2.from_angle(angle+rng.randf_range(-.061,.061))
			var q:=dir*r*lerpf(1.,width+rng.randf_range(-.046,.046),free)*scale
			var rough:=1.-smoothstep(.018,.067,r)
			var bevel:=1.-smoothstep(.0,.012,absf(r-.026))
			var cavity:=.034*(1.-smoothstep(.006,.028,r))
			var bite:=.0036*(1.-smoothstep(.026,.088,r))
			var dish:=.014*(1.-smoothstep(.013,.069,(q-bend).length()/scale))
			# Independent, non-smoothed facets catch light at different angles.
			a=DEPTH-cavity-bite+ledge*bevel+rough*rng.randf_range(-.003,.005)
			b=-DEPTH+dish+free*rng.randf_range(-.0025,.0025)
			a=maxf(a,b+.006)
			_add(center+q,a if side>0. else -b,b if side>0. else -a)

func _vertex(v:Vector3) -> void:
	mesh.set_uv(Vector2(v.x,v.y))
	mesh.set_uv2(HALF)
	mesh.add_vertex(v)

func _triangle(a:Vector3,b:Vector3,c:Vector3,side:float) -> void:
	var n:=(c-a).cross(b-a)
	if absf(n.z)<.00000000001:return
	if n.z*side<0.:
		mesh.set_normal(-n.normalized())
		_vertex(a)
		_vertex(c)
		_vertex(b)
	else:
		mesh.set_normal(n.normalized())
		_vertex(a)
		_vertex(b)
		_vertex(c)

func rebuild(sheet:MeshInstance3D,scars:Array) -> void:
	if scars.is_empty():return
	for q:Vector2 in [-HALF,Vector2(HALF.x,-HALF.y),HALF,Vector2(-HALF.x,HALF.y)]:
		_add(q,DEPTH,-DEPTH)
	for scar in scars:_crater(scar)
	var indices:=Geometry2D.triangulate_delaunay(pts)
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,indices.size(),3):
		var a:=indices[i]
		var b:=indices[i+1]
		var c:=indices[i+2]
		_triangle(front[a],front[b],front[c],1.)
		_triangle(rear[a],rear[b],rear[c],-1.)
	# The edge is captured inside the frame. Complete the slab at the seal.
	for i in 4:
		var j:=(i+1)%4
		mesh.set_normal((rear[i]-front[i]).cross(front[j]-front[i]).normalized())
		for p:Vector3 in [front[i],front[j],rear[i],rear[i],front[j],rear[j]]:_vertex(p)
	var old:=sheet.material_override as ShaderMaterial
	var m:=ShaderMaterial.new()
	m.shader=SKIN
	for key in ["has_capture","skyline_map"]:m.set_shader_parameter(key,old.get_shader_parameter(key))
	for i in scars.size():
		var wound:Dictionary=scars[i]
		var center:Vector2=wound.point
		m.set_shader_parameter("strike_a" if i==0 else "strike_b",Vector3(center.x,center.y,wound.side))
	# Replace only the damaged pane. Never stack a cap on the intact quad.
	sheet.mesh=mesh.commit()
	sheet.material_override=m
