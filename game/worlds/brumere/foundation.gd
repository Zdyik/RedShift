extends RefCounted
## Street coordinates in metres. +Z faces out of a wall, or along a gully.
## Keep small dressing in two instanced meshes per block, off the collision path.
const Batch:=preload("batch.gd")
const Forge:=preload("res://scripts/relay_forge.gd")
const Relief:=preload("street_elevations.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const IRON:=Vector2(1.,1.)
const CAVITY:=Vector2(2.,1.)
const LIP:=Vector2(3.,1.)
const CHANNEL:=Vector3(0.,.12,.258)

static func _finish(b:Batch)->void:
	if b.palette.has("footings"):return
	var mat:=ShaderMaterial.new()
	mat.shader=preload("foundation.gdshader")
	for id in ["silt","grime","worn_n","freestone"]:
		mat.set_shader_parameter(id,b.palette.masonry.get_shader_parameter(id))
	for id in ["flaking","flaking_n","scraped"]:
		mat.set_shader_parameter(id,b.palette.surface.get_shader_parameter(id))
	b.palette.footings=mat
	b.palette.meshes.shoe=_shoe()
	b.palette.meshes.skirt=_skirt()

static func shoe(b:Batch,at:Vector3,out:Vector3)->void:
	_finish(b)
	var frame:=Basis(Y.cross(out),Y,out)
	b.part("shoe",at,Vector3.ONE,Color.WHITE,"footings",frame)
	b.footprint(at+frame*CHANNEL,.81,.89,.76,.04,atan2(out.x,out.z),Vector2(.428,.492))

# A swept annulus with a rolled mouth. Continue its bore all the way
# around the bend so a low camera can see the far inside wall.
static func _elbow(f:Forge)->void:
	const N:=20
	var start:=f._pos.size()
	var rings:Array[Vector4]=[]
	for i in 7:
		var t:=1.39*i/6.
		rings.append(Vector4(.417-.151*sin(t),.151*(1.-cos(t)),t,.092))
	for v:Vector2 in [Vector2(.069,.092),Vector2(.076,.096),Vector2(.086,.096),
			Vector2(.091,.091),Vector2(.091,.078),Vector2(.087,.074)]:
		var q:=rings[6]
		rings.append(Vector4(q.x-v.x*cos(q.z),q.y+v.x*sin(q.z),q.z,v.y))
	for i in range(6,-1,-1):
		var q:=rings[i]
		q.w=.074
		rings.append(q)
	for i in rings.size():
		var q:=rings[i]
		var axis:=Vector3(0.,-cos(q.z),sin(q.z))
		var turn:=Vector3(0.,sin(q.z),cos(q.z))
		var flare:=smoothstep(.021,.193,q.y)
		f.pivot=IRON if i<8 else (LIP if i<12 else CAVITY)
		for j in N:
			var a:=TAU*j/N
			# The last casting flattens and widens to shed water. Its
			# rounded rectangular bore retains the wall thickness at the lip.
			var circle:=Vector2.from_angle(a)
			var shape:=circle.lerp(circle.sign()*Vector2(pow(absf(circle.x),.59),pow(absf(circle.y),.59)),flare)
			var radial:=X*shape.x*(1.+.16*flare)+turn*shape.y*(1.-.29*flare)
			var slope:=circle.lerp(circle.sign()*Vector2(pow(absf(circle.x),1.41),pow(absf(circle.y),1.41)),flare)
			var outward:=(X*slope.x+turn*slope.y*(1.+flare*.52)).normalized()
			var normal:=outward if i<10 else -outward
			if i==10 or i==11:normal=(axis+normal*.42).normalized()
			var p:=Vector3(0.,q.x,q.y)+radial*q.w
			f._v(p,normal,Vector2(a*q.w,p.y),f.pivot)
			if i==0:continue
			var k:=start+(i-1)*N
			var u:=k+j
			var v:=k+(j+1)%N
			f._idx.append_array([u,u+N,v,v,u+N,v+N])

static func _shoe()->ArrayMesh:
	var f:=Forge.new()
	_elbow(f)
	f.pivot=IRON
	f.turned(Vector3.ZERO,[Vector2(.09,.381),Vector2(.108,.388),Vector2(.112,.396),
		Vector2(.112,.406),Vector2(.106,.41),Vector2(.106,.474),Vector2(.114,.48),
		Vector2(.114,.493),Vector2(.108,.499),Vector2(.086,.499)],20)
	# Strap with folding ears and peened nuts. Its rear lug bites into the quoin.
	f.box(Vector3(0,.439,-.126),Vector3(.091,.066,.154))
	for s:float in BOTH:
		f.bevel(Vector3(.112*s,.441,-.017),Vector3(.069,.064,.051),Basis.IDENTITY,.006)
		f.pivot=LIP
		f.rod(Vector3(s*.129,.441,.005),Vector3(s*.129,.441,.022),.017,-1.,6)
		f.pivot=IRON
	# The well starts two millimetres above the surface; the cover stands
	# proud of it. This keeps the pavement continuous for walking and rain.
	f.pivot=CAVITY
	f.box(CHANNEL-Y*.009,Vector3(.344,.022,.407))
	var far:=f._idx.duplicate()
	for s:float in BOTH:
		# Saw the surrounding flags back to a stone rebate. Its bed is
		# lower than the iron edge, with real open corner joints.
		for t:float in BOTH:
			f.pivot=Vector2(0.,.77+.09*s)
			f.bevel(CHANNEL+Vector3(s*.196,-.006,t*.122),Vector3(.036,.027,.24),Basis.IDENTITY,.005)
			f.pivot=Vector2(0.,.72-.11*t)
			f.bevel(CHANNEL+Vector3(t*.089,-.006,s*.228),Vector3(.175,.029,.036),Basis.IDENTITY,.004)
		f.pivot=IRON
		f.bevel(CHANNEL+X*s*.16,Vector3(.036,.028,.42),Basis.IDENTITY,.004)
		f.bevel(CHANNEL+Z*s*.194,Vector3(.286,.028,.032),Basis.IDENTITY,.004)
		f.pivot=LIP
		for t:float in BOTH:
			var nut:=CHANNEL+Vector3(.16*s,.014,.179*t)
			f.rod(nut-Y*.001,nut+Y*.003,.01,-1.,8)
	f.pivot=IRON
	for i in range(-3,4):
		f.bevel(CHANNEL+X*i*.042,Vector3(.019,.024,.36),Basis.IDENTITY,.003)
	# Isolated splinters of stone collect along the rim, never across the slots.
	for i in 14:
		var s:=1. if i%3 else -1.
		var r:=.003+.008*fmod(i*.723,1.)
		var at:=CHANNEL+Vector3(s*(.215+.037*fmod(i*.177,1.)),.001,-.19+.39*fmod(i*.381,1.))
		f.pivot=Vector2(0.,.51+34.*r)
		f.rod(at-Y*.004,at+Y*r*.63,r*1.25,r*.51,5)
	return Relief._seal(f,{.006:far})

# A low soldier course meets the footway. Leave the full width of the
# postern and the returns clear, even where a plot was pushed back.
static func bed(b:Batch,wall:Vector3,frame:Basis,width:float,door:float)->void:
	_finish(b)
	var yaw:=atan2(frame.z.x,frame.z.z)
	for s:float in BOTH:
		var end:=width*.5-.402
		var start:=door*s+1.004
		var span:=end-start
		if span<.63:continue
		var count:=maxi(1,roundi(span/2.088))
		var length:=span/count
		var at:=wall+frame.x*s*((start+end)*.5)
		for i in count:
			var p:=at+frame.x*length*(i+.5-count*.5)
			b.part("skirt",p,Vector3(length/2.088,1.,1.),Color.WHITE,"footings",frame)
		b.footprint(at+frame.z*.166+Y*.12,span+.41,.624,.75,0.,yaw,Vector2(span,.162))

# Broken polygonal arrises and sloping weathering over the foundation.
# The actual wall closes the back and the footway closes the bottom.
static func _course(f:Forge,left:float,right:float,front:float,top:float,cap:bool,chip:float)->void:
	var cut:=.009+chip*.018
	var back:=.029 if cap else .115
	var rise:=.078 if cap else .014
	var base:=.399 if cap else .106
	var xs:=[left,left+cut,right-.009,right]
	var zs:=[front-.009,front,front,front-.008]
	var rows:=[]
	for i in 4:
		var z:float=zs[i]
		var x:float=xs[i]
		var lost:=chip*.016 if i==0 else 0.
		rows.append([Vector3(x,base,back),Vector3(x,base,z-.008),
			Vector3(x,base+.009,z),Vector3(x,top-rise-lost,z),
			Vector3(x,top-lost,z-(.084 if cap else .014)),Vector3(x,top,back)])
	for i in 3:
		for j in 5:
			var n:=Y if j>=3 else (-Y if j<2 else Z)
			Relief._face(f,rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1],n)
	for i:int in [0,3]:
		var n:Vector3=-X if i==0 else X
		Relief._face(f,rows[i][0],rows[i][1],rows[i][2],rows[i][3],n)
		Relief._face(f,rows[i][0],rows[i][3],rows[i][4],rows[i][5],n)

static func _skirt()->ArrayMesh:
	var f:=Forge.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=39867
	for cap:bool in [true,false]:
		var count:=3 if cap else 10
		var left:=-1.044
		for i in count:
			var right:float=-1.044+2.088*(i+1)/count
			if i<count-1:right+=rng.randf_range(-.048,.048)
			f.pivot=Vector2(0.,rng.randf_range(.81,1.24))
			var front:float=(.165 if cap else .247)+rng.randf_range(-.008,.008)
			var top:float=(.557 if cap else .164)+rng.randf_range(-.006,.007)
			_course(f,left+.002,right-.002,front,top,cap,rng.randf())
			left=right
	var far:=f._idx.duplicate()
	for i in 37:
		var r:=rng.randf_range(.002,.013)
		var at:=Vector3(rng.randf_range(-1.03,1.03),.119,.252+pow(rng.randf(),3.)*.071)
		f.pivot=Vector2(0.,rng.randf_range(.46,1.13))
		f.rod(at-Y*.003,at+Y*r*.76,r*1.36,r*.48,4)
	return Relief._seal(f,{.004:far})
