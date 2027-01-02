extends RefCounted
## The four moorings are solved in the main court's frame, so neither
## crossing a tile nor a floating-origin shift changes the chain's phase.
const Heights = preload("taixu_heights.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const EYE := Vector3(1.61,4.57,0.)
const BEARING := .86-.21
const ROD := .225
const BEND := .8
const HALF := .65
const PITCH := 2.*(BEND+HALF-ROD)
enum { IRON, ALLOY, LIP, STONE, CHEEK, CARVED, SILK, SHADE }
var net:ArrayMesh
var link:ArrayMesh
var shoe:ArrayMesh
var finish:ShaderMaterial
var posts:Array[Transform3D]=[]
var links:Array[Transform3D]=[]
var tint:Array[Color]=[]
var collision:ConcavePolygonShape3D
var foundation:ConvexPolygonShape3D

func mount(group:Node3D, cloth:Material)->void:
	if not net:_weave(cloth)
	var lines:=MeshInstance3D.new()
	lines.name="VotiveCords"
	lines.mesh=net
	lines.material_override=finish
	lines.extra_cull_margin=7.6
	group.add_child(lines)
	Forge.many(lines,"TetherLinks",link,finish,links,tint,0.,true)
	Forge.many(lines,"StoneLocks",shoe,finish,posts,[],0.,true)
	var anchors:=StaticBody3D.new()
	anchors.name="Moorings"
	lines.add_child(anchors)
	for t in posts:
		var solid:=CollisionShape3D.new()
		solid.transform=t.translated_local(U*3.)
		solid.shape=foundation
		anchors.add_child(solid)
	var chain:=StaticBody3D.new()
	chain.name="LinkMetal"
	var faces:=CollisionShape3D.new()
	faces.shape=collision
	chain.add_child(faces)
	lines.add_child(chain)

func _mesh(f:Forge)->ArrayMesh:
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},Forge.FORM)
	return m

func _weave(cloth:Material)->void:
	finish=ShaderMaterial.new()
	finish.shader=preload("taixu_chain.gdshader")
	for key in ["rock","rock_n","oxide","mould","silk","chips"]:
		finish.set_shader_parameter(key,cloth.get_shader_parameter(key))
	finish.set_shader_parameter("bronze_face",preload("res://assets/finishes/jing_3.png"))
	finish.set_shader_parameter("wear",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	shoe=_lock()
	var band:=Forge.new()
	_oval(band,12,12)
	link=_mesh(band)
	var f:=Forge.new()
	var high:Vector4=Heights.REAR[Heights.CROWN]
	var head:=Vector3(high.x,high.y,high.z)
	for side:float in [-1.,1.]:
		var tower:Vector4=Heights.REAR[0 if side<0. else 2]
		var seat:=Vector3(tower.x,tower.y,tower.z)
		_span(f,Vector3(80.5*side,0.,-7.6),seat+Vector3(3.5,0.,12.2),false)
		_span(f,seat+Vector3(-11.3*side,0.,-3.8),head+Vector3(21.5*side,0.,8.),true)
	net=_mesh(f)
	_solids()

# Two semicircles joined by straight runs. A scaled torus would squash
# the contact patches and clip the next link at 90 degrees of roll.
func _oval(f:Forge,bends:int,sides:int)->void:
	var stride:=sides+1
	var start:=f._pos.size()
	f.paint(Color("5a5c60"),.49,.83,0.,int(IRON))
	var half_arc:=PI*BEND+HALF*2.
	for i in 2*(bends+1)+1:
		var part:=i%(bends+1)
		var angle:=PI*(float(part)/bends-.5)
		var side:=1. if i<=bends or i==2*(bends+1) else -1.
		var rim:=Vector3(cos(angle),sin(angle),0.)*side
		var c:=X*side*HALF+rim*BEND
		var arc:=floorf(float(i)/(bends+1))*half_arc+BEND*(PI*.5+angle)
		for j in stride:
			var a:=TAU*j/sides
			var n:=rim*cos(a)+Z*sin(a)
			var radius:=ROD*(1.+.017*sin(7.*a+.6)*sin(angle*2.+PI)*sin(angle*2.+PI))
			f._v(c+n*radius,n,Vector2(arc,a*ROD),Vector2(rim.x,cos(a)))
	for i in 2*(bends+1):
		for j in sides:
			var q:=start+i*stride+j
			f._idx.append_array(PackedInt32Array([q,q+1,q+stride,q+1,q+stride+1,q+stride]))

func _asinh(x:float)->float:
	return log(x+sqrt(1.+x*x))

# Solve a cosh((x-x0)/a) with unequal landing heights. Inverse arc length
# gives equal link pitch even on the steep climb into the upper sockets.
func _span(f:Forge,p:Vector3,q:Vector3,high:bool)->void:
	var d:=((q-p)*Vector3(1.,0.,1.)).normalized()
	var first:=Transform3D(Basis(d,U,d.cross(U)),p)
	var last:=Transform3D(Basis(-d,U,-d.cross(U)),q)
	posts.append(first)
	posts.append(last)
	var a:=first*EYE
	var b:=last*EYE
	var width:=(b-a).dot(d)
	var rise:=b.y-a.y
	var low:=width*.25
	var top:=width*3.
	var sag:=width*(.163 if high else .158)
	for j in 21:
		var r:=(low+top)*.5
		var k:=width/(2.*r)
		var bias:=_asinh(rise/(2.*r*sinh(k)))
		if r*(cosh(k)-1.)*cosh(bias)>sag:low=r
		else:top=r
	var radius:=(low+top)*.5
	var edge:=width/(2.*radius)
	var phase:=_asinh(rise/(2.*radius*sinh(edge)))-edge
	var distance:=radius*(sinh(phase+2.*edge)-sinh(phase))
	# Odd count locks both end links through the vertical bronze eyes.
	var count:=2*roundi(((distance-2.*BEARING)/PITCH-1.)*.5)+1
	var pitch:=(distance-2.*BEARING)/count
	var size:=pitch/PITCH
	var slots:Array=[.097,.267,.452,.678,.885] if not high else [.096,.263,.483,.771,.929]
	for i in count:
		var t:=(i+.5)/count
		var u:=_asinh(sinh(phase)+(BEARING+t*count*pitch)/radius)
		var c:=a+d*radius*(u-phase)+U*radius*(cosh(u)-cosh(phase))
		var tangent:=(d+U*sinh(u)).normalized()
		var normal:=d.cross(U)
		var turn:=Basis(tangent,normal.cross(tangent),normal)
		var lead:=smoothstep(0.,7.,mini(i,count-1-i))
		var roll:=(1-i%2)*PI*.5+lead*(.53+.089*sin(TAU*t*2.4+q.z))
		var frame:=Transform3D((turn*Basis(X,roll)).scaled_local(Vector3.ONE*size),c)
		links.append(frame)
		tint.append(Color(fposmod(i*.617+q.x*.37,1.),sin(i*4.31)*.5+.5,.0,.0))
		if i==0 or i==count-1 or (i%8==4 and i<count-3):
			_strap(f,frame,false,1.)
		for j in slots.size():
			var station:=2*roundi((slots[j]*count-1.5)*.5)+1
			if station!=i:continue
			var large:=j==1 or j==2 or j==3
			_strap(f,frame,large)
			_pendant(f,frame,large,j)

func _solids()->void:
	# Keep open centres and the gaps between spans. Extra engraving and
	# wind-driven silk are non-blocking, as are the hanging chimes.
	var coarse:=Forge.new()
	_oval(coarse,5,5)
	var shell:=PackedVector3Array()
	shell.resize(links.size()*coarse._idx.size())
	var cursor:=0
	for frame in links:
		for i in coarse._idx:
			shell[cursor]=frame*coarse._pos[i]
			cursor+=1
	var end:=Forge.new()
	end.rod(-U*.33,U*.396,1.37,1.353,8)
	end.turned(Vector3.ZERO,[Vector2(1.351,.39),Vector2(1.16,.578),Vector2(.869,.75)],8)
	end.ring(EYE,Z,.86,.21,12,5)
	for t in posts:
		for i in end._idx:shell.append(t*end._pos[i])
	collision=ConcavePolygonShape3D.new()
	collision.backface_collision=true
	collision.set_faces(shell)
	var points:=PackedVector3Array()
	for i in 8:
		var arm:=Basis(U,i*PI*.25).x
		for p:Vector2 in [Vector2(.929,-2.54),Vector2(.94,-2.),Vector2(.912,2.74),Vector2(.23,3.46)]:
			points.append(arm*p.x+U*p.y)
	foundation=ConvexPolygonShape3D.new()
	foundation.points=points
	foundation.margin=.006

func _cast(f:Forge,kind:int=ALLOY)->void:
	if kind==ALLOY:f.paint(Color("886b4b"),.44,.73,0.,kind)
	elif kind==CARVED:f.paint(Color("9e7c50"),.41,.8,0.,kind)
	elif kind==LIP:f.paint(Color("c69a5b"),.35,.81,0.,kind)
	elif kind==IRON:f.paint(Color("4e5052"),.53,.82,0.,kind)
	elif kind==SHADE:f.paint(Color("efa05d"),.46,.31,0.,kind)
	else:f.paint(Color("89867d"),.77,0.,0.,kind)

# Remap a lathe's two seam vertices to the same place on the bronze master.
func _frieze(f:Forge,p:Vector3,bottom:float,top:float,r0:float,r1:float,turn:Basis,count:int,kind:int=CARVED)->void:
	_cast(f,kind)
	var start:=f._pos.size()
	var steps:=32
	f.turned(p,[Vector2(r0,bottom),Vector2(r1,top)],steps,turn)
	for i in 2:
		for j in steps+1:
			f._uv2[start+i*(steps+1)+j]=Vector2(count*float(j)/steps,1.-i)

func _lock()->ArrayMesh:
	var f:=Forge.new()
	_cast(f,STONE)
	f.rod(-U*.33,U*.396,1.37,1.353,8)
	f.turned(Vector3.ZERO,[Vector2(1.351,.39),Vector2(1.277,.464),Vector2(1.24,.47),
		Vector2(1.236,.515),Vector2(1.16,.578),Vector2(.95,.579),Vector2(.869,.75)],8)
	f.rod(U*.715,U*5.56,.871,.802,8)
	for h:float in [.841,3.592,5.458]:
		f.turned(U*h,[Vector2(.806,-.132),Vector2(.965,-.07),Vector2(.982,.066),Vector2(.845,.129)],8)
	# Eight recessed beast-mask tablets. The carved portion sits below
	# the stepped rim instead of washing out under the directional light.
	for i in 8:
		var facing:=Basis(U,i*PI*.25+PI*.125)
		f.at=Transform3D(facing,U*2.243)
		_cast(f,STONE)
		f.bevel(Z*.774,Vector3(.614,2.365,.133),Basis.IDENTITY,.045)
		_cast(f,CHEEK)
		var k:=f._pos.size()
		for v:Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
			f._v(Vector3((v.x-.5)*.481,(.5-v.y)*2.19,.842),Z,v,v*Vector2(.5,2.))
		f._idx.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))
		_cast(f,LIP)
		f.rod(Z*.838+U*.862,Z*.879+U*.862,.095,.067,8)
		_cast(f,ALLOY)
		f.rod(Z*.867-U*.852,Z*.901-U*.852,.077,.06,8)
	f.at=Transform3D.IDENTITY
	_frieze(f,Vector3.ZERO,4.043,5.019,.901,.901,Basis.IDENTITY,4)
	for y:float in [4.047,5.017]:
		_cast(f,ALLOY)
		f.rod(U*(y-.101),U*(y+.101),.928,.928,24)
		_cast(f,LIP)
		f.ring(U*y,U,.925,.035,24,6)
	for i in 8:
		var radial:=Basis(U,i*PI*.25).x
		var center:=U*4.521
		_cast(f,ALLOY)
		f.rod(center+radial*.861,center+radial*.985,.173,.155,10)
		_cast(f,LIP)
		f.rod(center+radial*.982,center+radial*1.025,.108,.092,8)
	# Forked yoke embraces the ring from both sides of the neck.
	for sign_z:float in [-1.,1.]:
		_cast(f,ALLOY)
		f.bevel(U*4.57+X*.93+Z*.241*sign_z,Vector3(.819,.897,.197),Basis.IDENTITY,.056)
		_cast(f,LIP)
		f.rod(U*4.57+X*1.088+Z*.33*sign_z,U*4.57+X*1.088+Z*.414*sign_z,.194,.154,10)
	_cast(f,ALLOY)
	f.ring(EYE,Z,.86,.21,32,12)
	_cast(f,STONE)
	f.turned(Vector3.ZERO,[Vector2(.854,5.53),Vector2(1.056,5.61),Vector2(1.136,5.752),
		Vector2(1.131,5.884),Vector2(.945,5.927),Vector2(.695,6.009),Vector2(.481,6.009)],8)
	_cast(f,ALLOY)
	f.turned(Vector3.ZERO,[Vector2(.498,5.986),Vector2(.448,6.12),Vector2(.304,6.183),
		Vector2(.254,6.382),Vector2(.089,6.496),Vector2(.004,6.673)],12)
	return _mesh(f)

func _strap(f:Forge,frame:Transform3D,large:bool,side:float=-1.)->void:
	f.at=frame
	var width:=.217 if large else .136
	var turn:=Basis(Z,-PI*.5)
	var p:=U*BEND*side
	_frieze(f,p,-width,width,.296,.296,turn,3)
	for s:float in [-1.,1.]:
		_cast(f,ALLOY)
		f.rod(p+X*(width-.024)*s,p+X*(width+.029)*s,.304,.27,16)
		_cast(f,LIP)
		f.ring(p+X*(width-.004)*s,X,.305,.016,24,5)
	f.at=Transform3D.IDENTITY

func _pendant(f:Forge,frame:Transform3D,large:bool,j:int)->void:
	var p:=frame*(-U*BEND)
	var seed:=p.z*.37+p.x*.5
	var axis:=frame.basis.x.cross(U).normalized()
	var turn:=Basis(U,atan2(axis.x,axis.z))
	var chain_n:=4 if large else (3 if j==4 else 2)
	for i in chain_n:
		_cast(f,ALLOY if i%2==0 else IRON)
		f.ring(p-U*(.353+.274*i),turn.z if i%2==0 else turn.x,.183,.046,14,6)
	var scale_m:=1.11 if large else .83+.11*sin(seed)
	var moving:=f._pos.size()
	var crown:=p-U*(.353+.274*(chain_n-1)+.116)
	f.at=Transform3D(turn.scaled_local(Vector3.ONE*scale_m),crown)
	_cast(f,LIP)
	f.rod(U*.07,-U*.16,.08,.145,10)
	_cast(f,ALLOY)
	f.turned(Vector3.ZERO,[Vector2(.109,-.073),Vector2(.317,-.153),Vector2(.361,-.225),Vector2(.363,-.312)],20)
	_frieze(f,Vector3.ZERO,-.91,-.302,.462,.361,Basis.IDENTITY,3)
	_cast(f,ALLOY)
	var start:=f._pos.size()
	var bell:=[Vector2(.462,-.903),Vector2(.479,-.986),Vector2(.565,-1.07),Vector2(.557,-1.126)]
	f.turned(Vector3.ZERO,bell,32)
	f.turned(Vector3.ZERO,[Vector2(.557,-1.126),Vector2(.479,-1.13),Vector2(.329,-.353),Vector2(.092,-.213)],32,Basis.IDENTITY,true)
	for i in range(start,f._pos.size()):
		var v:=f._pos[i]
		v.y+=.056*cos(8.*atan2(v.x,v.z))*smoothstep(.94,1.105,-v.y)
		f._pos[i]=v
	_cast(f,LIP)
	f.ring(-U*.309,U,.366,.033,24,6)
	f.ring(-U*.922,U,.469,.021,24,6)
	_cast(f,IRON)
	f.rod(-U*.19,-U*1.19,.055,.061,8)
	_cast(f,SHADE)
	f.turned(Vector3.ZERO,[Vector2(.011,-1.327),Vector2(.119,-1.263),Vector2(.142,-1.179),Vector2(.11,-1.115),Vector2(.042,-1.072)],10)
	f.at=Transform3D.IDENTITY
	# Preserve the relief coordinates while giving the chime a rigid
	# pendulum pivot. UV on bronze outside the spool is otherwise free.
	for i in range(moving,f._pos.size()):
		f._uv[i]=Vector2(512.+crown.y,(f._pos[i]-crown).dot(Vector3(.8,0.,.6)))
	if j!=3:
		_silk(f,p-U*.277,seed,3.73 if large else 2.23)
		if j==1:_silk(f,p-U*.277,seed+2.51,2.52)

func _silk(f:Forge,p:Vector3,seed:float,reach:float)->void:
	f.paint(Color("9e3024"),.74,0.,0.,int(SILK))
	for j in 28:
		for i in 7:
			var t:=j/27.
			var u:=i/6.
			var k:=f._pos.size()
			var line:=t*(1.-.089*pow(t,1.92)*(1.+sin(seed+i*2.44)))
			var q:=p+Vector3(.18*line,-.043-line*reach,.021*sin(7.*line+seed))
			q+=Vector3(.874,0.,-.486)*(u-.5)*(.137+.442*smoothstep(0.,.18,line))*(1.-.39*line)
			f._v(q,Vector3(-.486,0.,-.874).normalized(),Vector2(u,t),Vector2(line,seed))
			if i>0 and j>0:f._idx.append_array(PackedInt32Array([k-8,k-1,k,k,k-7,k-8]))
