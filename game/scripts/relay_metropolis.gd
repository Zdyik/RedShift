extends RefCounted
## Full-width street walls on a metre grid. The central bay is owned by
## relay_housefronts, including the retractable panel and service ladder.
const F=preload("res://scripts/relay_forge.gd")
const Town=preload("res://scripts/town.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("212b31")
const STONE:=Color("cfc1a8")
const ZINC:=Color("667379")
const BRASS:=Color("b5874e")
const BULB:=Color("ffda95")
const PAINT:=[Color("363b42"),Color("c9cbc9"),Color("c4bcae"),Color("22344c"),Color("aeb8c0"),Color("3c5148")]
const AWNING:=[Color("254d40"),Color("85372e"),Color("856337"),Color("223646"),Color("273438"),Color("2e5650")]
var cache:={}
var roofs:={}
var shops:={}
var f:F
var shapes:=[]
var modules:={}

func _face(c:Vector3,w:float,angle:float,relief:float):
	var rot:=Basis(Y,angle)
	var n:=maxi(1,roundi(w/3.34))
	var pitch:=w/n
	for j in n:
		f.paint(STONE,.71,.1,0.,1)
		f.panel(c+rot.x*((j+.5)*pitch-w*.5),Vector2(pitch+.001,1.),rot)
	for j in n+1:
		var u:=pitch*j-w*.5
		var v:=c+rot.x*u
		var depth:=relief*(1. if j%3 else 1.24)
		var width:=.24 if j%3 else .504
		f.paint(STONE,.7,.1,0.,2)
		f.box(v+rot.z*(depth*.5-.029),Vector3(width,1.,depth+.06),rot)
		if j%3==0:
			f.paint(ZINC,.3,.57,0.,3)
			f.box(v+rot.z*(depth+.033),Vector3(.089,1.,.073),rot)

func _skin(dims:Vector2)->Mesh:
	if cache.has(dims):return cache[dims]
	f=F.new()
	var w:=dims.x*.5
	var d:=dims.y
	for s in [-1.,1.]:
		if w>8.7:_face(Vector3(s*(7.61+w)*.5,.5,.273),w-7.61,0.,.291)
		# Leave the two bridge thresholds physically clear.
		var az:float=s*PI*.5
		_face(Vector3(s*(w+.141),.5,-2.68),5.36,az,.148)
		_face(Vector3(s*(w+.141),.5,-(d+8.48)*.5),d-8.48,az,.148)
	_face(Vector3(0,.5,-d-.179),dims.x,PI,.176)
	cache[dims]=f.mesh()
	return cache[dims]

func _part(c:Color,p:Vector3,dims:Vector3,finish:=32,solid:=false,basis:=Basis.IDENTITY):
	f.paint(c,.38,.38,0.,finish)
	if solid and finish==32 and dims[dims.min_axis_index()]>.219 and dims[dims.max_axis_index()]<4.:
		f.bevel(p,dims,basis,.027)
	else:f.box(p,dims,basis)
	if solid:
		var shape:=BoxShape3D.new()
		shape.size=dims
		shapes.append([shape,Transform3D(basis,p)])

func _lit(p:Vector3,dims:Vector3):
	f.paint(BULB,.3,.4,.069,1)
	f.box(p,dims)

# A double shop bay, hung from the stone transom with diagonal tie rods.
func _shop(kind:int):
	if shops.has(kind):return
	shapes=[]
	f=F.new()
	var loft:=kind<2
	var paint:Color=AWNING[kind]
	var trim:=BRASS if kind in [0,2,5] else ZINC
	var front:=1.794 if loft else 1.52
	for s in [-1.,1.]:
		var x:float=s*1.637
		_part(INK,Vector3(x,.19,.317),Vector3(3.17,.379,.37))
		_part(trim,Vector3(x,.38,.49),Vector3(3.16,.071,.104))
		# Store glass gets a stepped reveal and a transom independent of
		# the loading state of the rooms behind it.
		for edge_x in [-1.,1.]:
			_part(trim,Vector3(x+edge_x*1.362,1.738,.402),Vector3(.066,2.647,.202))
		_part(INK,Vector3(x,2.617,.374),Vector3(2.742,.133,.173))
		_part(trim,Vector3(x,2.549,.456),Vector3(2.732,.032,.044))
		for n in range(-2,3):
			_part(trim,Vector3(x+n*.476,2.879,.398),Vector3(.037,.427,.066))
		var rot:=Basis(X,.274 if loft else 0.)
		var mid:=Vector3(x,3.217,(front+.39)*.5)
		_part(paint,mid,Vector3(3.123,.111,front-.29),24 if loft else 32,false,rot)
		var edge:=mid+rot.z*(front-.29)*.5
		_part(paint,edge,Vector3(3.16,.318,.108),24 if loft else 32)
		_part(trim,edge+Y*.162,Vector3(3.18,.035,.138))
		_lit(edge-Y*.151,Vector3(3.039,.029,.12))
		for j in [-1.,1.]:
			var offset:=Vector3(j*1.197,0,0)
			f.paint(INK)
			f.rod(Vector3(x,3.716,.38)+offset,edge+offset,.026,-1.,6)
		if loft:
			for j in range(-3,4):
				_part(STONE,mid+rot.y*.057+X*j*.411,Vector3(.046,.012,front-.31),24,false,rot)
		else:
			for j in 4:
				_part(trim,mid+X*(j-1.5)*.778-rot.y*.087,Vector3(.064,.14,front-.36))
	for x in [-3.24,0.,3.24]:
		_part(INK,Vector3(x,1.86,.462),Vector3(.349,3.71,.389),32,true)
		for y in [.32,3.41]:
			_part(trim,Vector3(x,y,.492),Vector3(.46,.211,.469))
			_part(STONE,Vector3(x,y+.147,.492),Vector3(.51,.091,.503),4)
		_part(trim,Vector3(x,1.94,.661),Vector3(.079,2.86,.077))
		_part(INK,Vector3(x,2.081,.74),Vector3(.248,.761,.23))
		_lit(Vector3(x,2.081,.861),Vector3(.149,.618,.04))
	var box:=BoxShape3D.new()
	box.size=Vector3(6.43,.476 if loft else .29,front-.24)
	shapes.append([box,Transform3D(Basis(X,.23 if loft else 0.),Vector3(0,3.19,(front+.43)*.5))])
	shops[kind]=[f.mesh(),shapes]

func _roof(kind:int):
	if roofs.has(kind):return
	f=F.new()
	shapes=[]
	var facade:Color=PAINT[kind]
	var material:=3 if kind<2 else (4 if kind in [2,4] else 32)
	var count:int=[1,2,4,3,2,2][kind]
	var rise:=3.62 if kind!=2 else 3.91
	for j in count:
		var w:=22.-j*4.1
		var d:=12.-j*2.42
		var y:=rise*j
		_part(facade,Y*(y+rise*.5),Vector3(w,rise,d),material,true)
		for h in [rise-.43,rise-.149]:
			_part(INK,Y*(y+h),Vector3(w+.44,.16,d+.44))
		_part(STONE if kind!=3 else ZINC,Y*(y+rise-.036),Vector3(w+.68,.112,d+.68),4)
		for side in [-1.,1.]:
			var q:=Vector3(0,y+rise*.443,side*(d*.5+.08))
			_part(INK,q,Vector3(w-.73,rise-.99,.18),6)
			for i in int(w/1.27):
				var x:float=(i-(int(w/1.27)-1)*.5)*1.27
				_part(facade,q+X*x+Z*side*.11,Vector3(.23,rise-.57,.29),material)
				if kind==2:_lit(q+X*x+Z*side*.26,Vector3(.048,rise-.78,.028))
			for h in [-1.,0.,1.]:
				_part(ZINC,q+Y*h*.91+Z*side*.103,Vector3(w-.61,.082,.09))
			for k in 6:
				_part(INK,Vector3(side*w*.5,y+.73+k*.374,0),Vector3(.34,.22,d-.88))
	var h:=count*rise
	if kind in [0,1,5]:
		# Timber rooftop cisterns and steel saddle frames.
		for s in [-1.,1.]:
			var p:=Vector3(s*5.72,h,0)
			for x in [-1.,1.]:
				for z in [-1.,1.]:
					_part(INK,p+Vector3(x*1.3,1.21,z*1.3),Vector3(.172,2.42,.172),32,true)
					_part(ZINC,p+Vector3(0,1.277,z*1.3),Vector3(.11,3.49,.121),32,false,Basis(Z,x*.844))
			_part(INK,p+Y*2.423,Vector3(4.33,.26,4.33),32,true)
			f.paint(Color("855034"),.72,.034,0.,23)
			f.rod(p+Y*2.53,p+Y*7.29,2.04,-1.,28)
			f.paint(INK)
			f.rod(p+Y*7.29,p+Y*8.42,2.32,.07,28)
			for n in 9:f.ring(p+Y*(2.77+n*.54),Y,2.054,.044,28,4)
			var tank:=CylinderShape3D.new()
			tank.radius=2.054
			tank.height=5.39
			shapes.append([tank,Transform3D(Basis.IDENTITY,p+Y*5.235)])
	elif kind==2:
		for j in range(-2,3):
			var y:=7.48-absf(j)*2.14
			_part(BRASS,Vector3(1.46*j,h+y*.5,0),Vector3(.77,y,1.19),32,true)
			_lit(Vector3(1.46*j,h+y-.32,0),Vector3(.83,.172,1.25))
	else:
		for j in [-1.,1.]:
			_part(ZINC,Vector3(j*3.8,h+1.56,0.),Vector3(5.72,3.12,3.2),32,true)
			for i in 11:_part(INK,Vector3(j*3.8,h+.22+i*.24,1.61),Vector3(5.55,.128,.17))
	roofs[kind]=[f.mesh(),shapes]

func build(b, loading = null):
	for deck in 7:
		if loading: await loading.step()
		var host:Node3D=b.city.districts.hosts[deck]
		var walls:={}
		var skyline:={}
		var retail:={}
		var ladders:=[]
		var cornices:=[]
		var corners:=[]
		var rings:={}
		for d in b.plots:
			if loading and d.id % 128 == 0: await loading.step()
			if d.deck!=deck or d.style<0:continue
			var t:Transform3D=d.frame
			var h:float=d.n*3.8
			var k:int=d.style
			var shade:Color=PAINT[k].lerp(b.Quarters.TONES[deck],.06)
			shade=shade.lightened((d.id%5)*.024)
			if not walls.has(d.size):walls[d.size]=[[],[]]
			walls[d.size][0].append(t.scaled_local(Vector3(1.,h,1.)))
			walls[d.size][1].append(Color(shade.r,shade.g,shade.b,d.n*8+k))
			if d.n>=10:
				# What makes a tower of it: rounded edges the whole way up, a gallery every seven storeys, a rim.
				for s in [-1.,1.]:
					for z in [-.30,-d.size.y+.36]:corners.append(t.translated_local(Vector3(s*(d.size.x*.5-.12),0,z)).scaled_local(Vector3(1.,h,1.)))
				var plan:="%sx%s"%[_tidy(d.size.x),_tidy(d.size.y)]
				if not rings.has(plan):rings[plan]=[[],[]]
				for level in range(7+d.id%3,d.n-2,7):rings[plan][0].append(t.translated_local(Y*level*3.8))
				if not d.landmark:rings[plan][1].append(t.translated_local(Y*h))
			if d.size.x<30.:continue
			_roof(k)
			_shop(k)
			if not skyline.has(k):
				skyline[k]=[]
				retail[k]=[]
			var z:float=-d.size.y*.638 if not d.landmark else -52.
			var crown:=Transform3D(Basis.IDENTITY,Vector3(0,h,z))
			skyline[k].append(t*crown)
			var side_bays:=[]
			if not d.landmark:
				var n:=maxi(1,roundi((d.size.x*.5-7.63)/6.54))
				var step:float=(d.size.x*.5-7.63)/n
				for side in [-1.,1.]:
					for j in n:
						var tr:=Transform3D(Basis.IDENTITY.scaled(Vector3(step/6.54,1.,1.)),X*side*(7.63+(j+.5)*step))
						retail[k].append(t*tr)
						side_bays.append(tr)
			modules[d.id]=[crown,side_bays]
			if not d.landmark:
				var length:float=d.size.x*.5-7.64
				for s in [-1.,1.]:
					var front:Transform3D=t.translated_local(X*s*(7.64+length*.5)).scaled_local(Vector3(length,1.,1.))
					for y in [7.6,h-3.8,h]:cornices.append(front.translated_local(Y*y))
				if k==1:
					for level in range(2,d.n):ladders.append(t.translated_local(Vector3(d.size.x*.5-4.45,3.8*level,0)))
		# The lip between storeys, the outside stairs, the crowns and the shop bays are art/town/blocks.py.
		if not cornices.is_empty():Town.stack(host,"Lip","cope",cornices,240.,112.,true)
		if not ladders.is_empty():Town.stack(host,"Galleries","gallery",ladders,170.,92.)
		if not corners.is_empty():Town.stack(host,"Corners","corner",corners,900.,300.,true)
		for plan in rings:
			if loading: await loading.step()
			if not rings[plan][0].is_empty():Town.stack(host,"Collar","collar_"+plan,rings[plan][0],700.,300.,true)
			if not rings[plan][1].is_empty():Town.stack(host,"Cap","cap_"+plan,rings[plan][1],900.,300.,true)
		var wall_mat:=Mats.sm("relay_rainscreen")
		for dims in walls:
			if loading: await loading.step()
			F.many(host,"StreetWall",_skin(dims),wall_mat,walls[dims][0],walls[dims][1],516.,true,0.,236.)
		for k in skyline:
			if loading: await loading.step()
			Town.stack(host,"Crown%d"%k,"crown%d"%k,skyline[k],640.,242.,true)
			if not retail[k].is_empty():Town.stack(host,"Shops%d"%k,"shop%d"%k,retail[k],170.,113.,true)
	f=null

func _tidy(v:float)->String:return str(int(v)) if is_equal_approx(v,roundf(v)) else "%.1f"%v

func attach(node:StaticBody3D,d:Dictionary,i:int):
	if not modules.has(d.id):return
	var data:Array=modules[d.id]
	if i==0:
		for tr in data[1]:
			for item in shops[d.style][1]:
				var box:BoxShape3D=item[0]
				var t:Transform3D=tr*item[1]
				Kit.box_part(node,t.origin,box.size*tr.basis.get_scale(),t.basis.orthonormalized())
	if not d.landmark:
		if i>=2 and d.style==1:
			var foot:=Vector3(d.size.x*.5-4.45,0,0)
			Kit.box_part(node,foot+Vector3(0,.092,1.32),Vector3(4.8,.184,1.75))
			Kit.box_part(node,foot+Vector3(0,.685,2.12),Vector3(4.77,1.18,.095))
			Kit.box_part(node,foot+Vector3(0,1.96,1.198),Vector3(.16,4.93,.932),Basis(Z,-.701))
		if i==1 or i>=d.n-2:
			var length:float=d.size.x*.5-7.64
			for s in [-1.,1.]:Kit.box_part(node,Vector3(s*(7.64+length*.5),3.532,.676),Vector3(length,.448,.696))
	if i==d.n-1:
		for item in roofs[d.style][1]:
			var oid:=node.create_shape_owner(node)
			node.shape_owner_set_transform(oid,Transform3D(Basis.IDENTITY,Y*3.8+data[0].origin*Vector3(1,0,1))*item[1])
			node.shape_owner_add_shape(oid,item[0])
