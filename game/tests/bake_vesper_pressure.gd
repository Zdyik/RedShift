extends SceneTree
## Offline bake. Run Godot --headless --path game --script res://tests/bake_vesper_pressure.gd
## Shared by all districts. No remeshing or simplification on the streaming path.
const F=preload("res://scripts/relay_forge.gd")
const Wheel=preload("res://scripts/vesper/wheel_cast.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const IRON=Color("354441")
const TEAL=Color("376966")
const BRASS=Color("b47c3b")
const CU=Color("aa6235")
const STEEL=Color("97948a")
const INK=Color("171a1c")
const HUB=Vector3(-1.185,1.482,.742)
const DEST="res://assets/vesper/pressure_kit.res"
var f:=F.new()

func _initialize():
	Wheel.new().emit(f,HUB)
	print("Cast vertices ",f._pos.size()," faces ",f._idx.size()/3)
	_parts()
	var broken:=0
	var reversed:=0
	for j in range(0,f._idx.size(),3):
		var a:=f._idx[j]
		var b:=f._idx[j+1]
		var c:=f._idx[j+2]
		var cross:Vector3=(f._pos[c]-f._pos[a]).cross(f._pos[b]-f._pos[a])
		if not cross.is_finite() or cross.length_squared()<1.e-21:broken+=1
		if cross.dot(f._nor[a]+f._nor[b]+f._nor[c]) < -1.e-9:
			if reversed<3:print("Reverse ",f._pos[a]-HUB," / ",f._pos[b]-HUB," / ",f._pos[c]-HUB)
			reversed+=1
	_contact()
	var mesh:=f.mesh()
	print("Kit faces ",f._idx.size()/3," bad ",broken," reversed ",reversed," bounds ",mesh.get_aabb())
	if reversed>0 or broken>0:
		quit(1)
		return
	quit(ResourceSaver.save(mesh,DEST,ResourceSaver.FLAG_COMPRESS))

func _contact():
	# The bulb and casing never move relative to the mechanism. Store
	# ambient visibility and soft penumbra in UV2. Runtime lights need
	# no shadow maps. Do this once for the city, never on a streamed lot.
	var triangles:=PackedVector3Array()
	# Exclude the actual emitting glass from the obstruction test.
	for i in range(0,f._idx.size(),3):
		if roundi(f._pay[4*f._idx[i]+3]*32./255.)==11:continue
		for k in 3:triangles.append(f._pos[f._idx[i+k]])
	var tree:=TriangleMesh.new()
	if not tree.create_from_faces(triangles):
		printerr("Could not create the occluder mesh")
		quit(1)
		return
	var rays:=PackedVector3Array()
	for j in 24:
		var phi:=2.3999632*j
		var h:=(j+.5)/24.
		rays.append(Vector3(cos(phi)*sqrt(h),sin(phi)*sqrt(h),sqrt(1.-h)))
	for j in f._pos.size():
		var n:=f._nor[j]
		var p:=f._pos[j]+n*.0015
		var u:=n.cross(Y if absf(n.y)<.91 else Z).normalized()
		var v:=n.cross(u)
		var visibility:=0.
		for r in rays:
			var dst:=p+(u*r.x+v*r.y+n*r.z)*.193
			var hit:=tree.intersect_segment(p,dst)
			visibility+=smoothstep(.002,.184,p.distance_to(hit.position)) if hit else 1.
		var lamp:=0.
		for k in 5:
			var target:=Vector3(.076*cos(k*1.257),3.02+.083*sin(k*2.513),.524+.056*sin(k*1.257))
			if not tree.intersect_segment(p,target):lamp+=.2
		f._uv2[j]=Vector2(visibility/24.,lamp)

func _parts():
	_valve()
	_supply()
	_meter(Vector3(-.611,2.487,.436),.164,0)
	_meter(Vector3(-.214,2.462,.436),.135,1)
	_bulkhead()
	# Drops collect underneath the lips, biased to the lowest points of
	# the casting. The contact neck is wider than the hanging end.
	for angle:float in [-.49,-.27,-.07,.031,.123,.36,.49]:
		var ray:=Vector3(sin(angle),-cos(angle),0.)
		var r:=.211+.00445*cos(15.*(angle-PI*.5)+.24*sin((angle-PI*.5)*3.)+.14*cos((angle-PI*.5)*8.))
		_drop(HUB+ray*(r+.021)+Z*.01,.75+.29*sin(angle*32.))
	for x:float in [-.898,.512,.553]:
		_drop(Vector3(x,1.846,.443),.96)
	for x:float in [-.559,-.521,.021,.135,.24]:
		_drop(Vector3(x,1.903,.437),.816+.23*sin(x*26.))

func _drop(top:Vector3,s:float):
	f.paint(Color("48525a"),.149,.35,0.,16)
	_lathe(top,Y,[.43*s,-10*s,2.58*s,-9*s,3.2*s,-7*s,3.1*s,-5.3*s,2.61*s,-2.6*s,
		3.4*s,-.8*s,5.8*s,.73*s,5.9*s,5.*s],11)

# Radius / station profile in millimetres. Use individual chamfers on
# collars so that specular light follows the lip at grazing angles.
func _lathe(at:Vector3,axis:Vector3,points:Array,n:=36):
	var section:=[]
	for k in range(0,points.size(),2):
		section.append(Vector2(points[k],points[k+1])*.001)
	f.turned(at,section,n,Basis(Quaternion(Y,axis)))

# A proper wrench flat and two small bevels, with a threaded stud behind.
func _nut(at:Vector3,axis:Vector3,r:float,h:float,seed:float):
	var basis:=Basis(axis,seed)*Basis(Quaternion(Z,axis))
	f.paint(INK,.46,.69)
	f.rod(at-axis*.001,at+axis*h*.15,r*1.144,-1.,14)
	f.paint(STEEL,.37,.78,0.,6)
	for j in 6:
		var face:=basis*Basis(Z,TAU*j/6.)
		var half:=face.y*.5*r
		var span:=face.x*r*.8660254
		var a:=at+axis*h*.138
		var b:=at+axis*h*.88
		var c:=at+axis*h
		for chamfer in 2:
			var start:=a if not chamfer else b
			var finish:=b if not chamfer else c
			var d:=.86 if chamfer else 1.
			var i:=f._pos.size()
			var normal:=(face.x+axis*float(chamfer)).normalized()
			f._v(start+span-half,normal,Vector2.ZERO,Vector2.ONE)
			f._v(start+span+half,normal,Vector2.RIGHT,Vector2.ONE)
			f._v(finish+(span+half)*d,normal,Vector2.ONE,Vector2.ONE)
			f._v(finish+(span-half)*d,normal,Vector2.DOWN,Vector2.ONE)
			f._idx.append_array(PackedInt32Array([i,i+2,i+1,i,i+3,i+2]))
	var top:=at+axis*h
	f.rod(top-axis*h*.12,top,r*.756,-1.,18)
	f.paint(IRON,.39,.63,0.,15)
	f.rod(top,top+axis*h*.61,r*.537,-1.,16)
	f.paint(STEEL,.44,.57)
	f.rod(top+axis*h*.61,top+axis*h*.69,r*.537,r*.43,16)

func _flange(at:Vector3,axis:Vector3,r:float,count:int):
	var rot:=Basis(Quaternion(Z,axis))
	f.paint(INK,.67,.08,0.,7)
	f.rod(at-axis*r*.166,at+axis*r*.166,r*1.47,-1.,36)
	for s:float in [-1.,1.]:
		var d:=axis*s
		var k:=r*1000.
		f.paint(TEAL if s>0. else IRON,.493,.48,0.,4)
		_lathe(at,d,[.9*k,.093*k,1.74*k,.093*k,1.812*k,.11*k,1.82*k,.15*k,
			1.82*k,.381*k,1.792*k,.422*k,1.736*k,.442*k,1.246*k,.442*k,
			1.14*k,.485*k,1.08*k,.586*k,1.07*k,.68*k,.95*k,.724*k],40)
		f.paint(Color("786754"),.453,.56)
		f.ring(at+d*r*.69,d,r*1.031,r*.045,40,6)
		for j in count:
			var u:=.29+TAU*j/count
			var radial:=rot*Vector3(cos(u),sin(u),0.)
			var bolt:=at+radial*r*1.487
			if s>0.:
				f.paint(IRON,.47,.52)
				f.rod(bolt-axis*r*.19,bolt+axis*r*.19,r*.129,-1.,9)
			_nut(bolt+d*r*.441,d,r*.203,r*.21,u*4.73+s)

func _valve():
	var root:=Vector3(-1.185,1.482,.314)
	f.paint(IRON,.463,.48,0.,4)
	_lathe(root,Y,[144,-269,171,-265,175,-242,171,-229,161,-195,171,-142,187,-96,
			201,-48,205,0,201,48,187,96,171,142,161,195,171,229,175,242,144,255])
	_lathe(root,Z,[124,62,152,147,139,176,121,193,112,211,106,229])
	_flange(root+Z*.234,Z,.089,8)
	f.paint(BRASS,.398,.76,0.,5)
	_lathe(root,Z,[92,277,85,286,73,297,69,328,58,335,45,337,33,341])
	f.paint(INK,.336,.63,0.,15)
	f.rod(root+Z*.331,root+Z*.412,.032,-1.,28)
	f.paint(STEEL,.376,.69,0.,6)
	for j in 9:f.ring(root+Z*(.338+.0063*j),Z,.032,.0022,28,5)
	f.paint(BRASS,.39,.67,0.,5)
	f.rod(HUB+Z*.015,HUB+Z*.025,.044,-1.,36)
	f.ring(HUB+Z*.025,Z,.041,.003,32,6)
	f.soft_box(HUB+Vector3(.044,.016,.025),Vector3(.034,.022,.011),.004,Basis(Z,.35))
	f.paint(IRON,.486,.58,0.,4)
	f.soft_box(HUB+Z*.04,Vector3(.05,.05,.035),.005,Basis(Z,.124))
	# Bolted lugs pick up the body above and below the valve chest.
	for s:float in [-1.,1.]:
		var shoe:=root+Y*s*.264
		f.paint(IRON,.48,.43,0.,4)
		f.rod(shoe-Y*.028,shoe+Y*.028,.19,-1.,36)
		f.paint(INK,.6,.22,0.,7)
		f.rod(shoe-Y*.006,shoe+Y*.006,.193,-1.,36)
		for j in 6:
			var u:=TAU*j/6.+.238
			_nut(shoe+Y*s*.027+Vector3(sin(u),0.,cos(u))*.17,Y*s,.018,.017,u)

func _sleeve(at:Vector3,axis:Vector3,r:float):
	var k:=1000.*r
	f.paint(BRASS,.43,.61,0.,5)
	_lathe(at,axis,[.96*k,-.63*k,1.16*k,-.57*k,1.245*k,-.49*k,1.25*k,.44*k,1.18*k,.521*k,.95*k,.56*k],28)
	f.paint(IRON,.47,.61,0.,4)
	for side:float in [-1.,1.]:f.ring(at+axis*(side*.37*r),axis,r*1.26,.051*r,26,6)

func _supply():
	for j in 3:
		var a:=Vector3([-1.185,-.813,1.197][j],.12,[.314,.238,.28][j])
		var r:float=[.151,.077,.102][j]
		f.paint([CU,IRON,STEEL][j],.42,.68,0.,3 if j==0 else 4)
		var run:=[]
		for k in 77:run.append_array([r*1000.,5680.*k/76.])
		_lathe(a,Y,run,32)
		f.paint(IRON,.5,.45,0.,4)
		f.rod(a-Y*.007,a+Y*.064,r+.049,r+.03,32)
		f.paint(INK,.65,.18,0.,7)
		f.ring(a+Y*.064,Y,r+.008,.012,32,6)
		for rise:float in [.165,.99,1.745,3.36,4.43,5.29]:
			if j==0 and rise==1.745:continue
			var p:=a+Y*(rise+.027*j)
			f.paint(INK,.59,.15,0.,7)
			f.rod(p-Y*.059,p+Y*.059,r+.01,-1.,28)
			f.paint(STEEL if j!=0 else BRASS,.434,.66,0.,6)
			f.rod(p-Y*.045,p+Y*.045,r+.021,-1.,30)
			f.bevel(p-Z*a.z*.5,Vector3(.104,.116,a.z),Basis.IDENTITY,.01)
			for s:float in [-1.,1.]:
				var ear:=p+X*s*(r+.042)
				f.bevel(ear,Vector3(.076,.089,.031),Basis.IDENTITY,.007)
				_nut(ear+Z*.015,Z,.018,.019,rise+s)
	f.paint(CU,.34,.69,0.,3)
	var main:=Vector3(-1.185,1.97,.436)
	f.rod(main,main+X*1.889,.069,-1.,32)
	var elbow:=Vector3(.704,1.75,.436)
	f.paint(TEAL,.48,.49,0.,4)
	# Ring sweeps from +X to +Y about Z.
	f.ring(elbow,Z,.22,.079,21,28,PI,PI*1.5)
	f.ring(elbow+Z*.076,Z,.22,.006,19,7,PI,PI*1.5)
	var foot:=Vector3(.924,.115,.436)
	f.paint(CU,.42,.66,0.,3)
	f.rod(foot,foot+Y*1.635,.069,-1.,32)
	_flange(Vector3(.53,1.97,.436),X,.069,7)
	_flange(Vector3(.924,1.618,.436),Y,.069,7)
	_flange(Vector3(-.896,1.97,.436),X,.069,7)
	for h:float in [.185,.396,.975]:_sleeve(Vector3(.924,h,.436),Y,.069)
	var top:=Vector3(-1.185,2.24,.436)
	f.paint(CU,.402,.72,0.,3)
	f.rod(top,top+X*2.382,.047,-1.,26)
	for x:float in [-1.185,1.197]:
		var tap:=Vector3(x,2.24,.436)
		f.paint(CU,.419,.65,0.,3)
		f.rod(tap-Z*.173,tap+Z*.033,.073,.061,28)
		_sleeve(tap-Z*.025,Z,.07)
		_sleeve(tap-X*signf(x)*.127,X,.047)
	# A small return tee ties the newly cast elbow into the upper header.
	var tee:=Vector3(.73,1.97,.436)
	f.paint(BRASS,.427,.69,0.,5)
	f.rod(tee+Y*.051,tee+Y*.271,.022,-1.,18)
	_sleeve(tee+Y*.144,Y,.022)
	f.paint(STEEL,.45,.68,0.,6)
	f.ring(tee+Y*.073,Y,.028,.008,24,7)
	f.ring(tee+Y*.226,Y,.025,.005,24,7)
	# Scallops in the two fillet welds.
	for j in 29:
		var arm:=Basis(Y,j*TAU/29.)
		var p:=tee+arm.x*.028+Y*(.076-.004*absf(arm.x.z))
		f.paint(Color("95816a").darkened(.12*absf(sin(j*1.66))),.395,.67,0.,6)
		f.rod(p+arm.x*.004,p+Y*.007-arm.x*.005+arm.z*.003,.005,.0038,7)

func _meter(at:Vector3,r:float,index:int):
	var bottom:=Vector3(at.x,2.24,at.z)
	f.paint(BRASS,.351,.74,0.,5)
	f.rod(bottom,at-Y*.084,.034,-1.,18)
	_sleeve(bottom+Y*.061,Y,.037)
	_nut(bottom+Y*.054,Y,.051,.046,1.2)
	f.paint(INK,.4,.47,0.,7)
	f.rod(at-Z*.068,at+Z*.048,r*.957,-1.,40)
	f.paint(STEEL if index==0 else IRON,.372,.6,0.,6)
	var k:=r*1000.
	_lathe(at,Z,[.87*k,-68,.959*k,-66,k,-59,k,52,.98*k,59,.91*k,62,.87*k,54,.856*k,43],52)
	f.ring(at+Z*.053,Z,r*.923,.011,50,9)
	f.paint(INK,.58,.21,0.,7)
	f.ring(at+Z*.05,Z,r*.86,.004,48,6)
	for j in 4:
		var axis:=Basis(Z,TAU*j/4.+.2*index)
		var p:=at+axis.y*.918*r+Z*.062
		f.paint(STEEL,.402,.71,0.,6)
		f.bevel(p,Vector3(.023,.032,.008),axis,.003)
		f.rod(p,p+Z*.008,.006,-1.,10)
	# Slightly crowned glass, with polar graduations, shadowed bezel and
	# needle beneath the glass rendered by the same opaque surface.
	f.paint(Color("dccba6"),.27,.06,0.,9+index)
	_lathe(at,Z,[.88*k,49,.81*k,51,.62*k,54,.41*k,56,.217*k,57,.025*k,57.5],52)
	f.paint(STEEL,.276,.74,0.,6)
	f.rod(at+Z*.056,at+Z*.065,.013,.011,19)
	f.ring(at+Z*.065,Z,.008,.002,18,6)

func _bulkhead():
	var p:=Vector3(0.,3.02,.523)
	f.paint(IRON,.449,.63,0.,4)
	f.bevel(Vector3(0.,3.315,.125),Vector3(.196,.298,.08),Basis.IDENTITY,.015)
	f.bevel(Vector3(0.,3.3,.333),Vector3(.06,.058,.385),Basis.IDENTITY,.008)
	f.bevel(Vector3(0.,3.24,.29),Vector3(.045,.041,.305),Basis(X,-.4),.008)
	for x:float in [-.063,.063]:
		for y:float in [-.098,.098]:_nut(Vector3(x,3.315+y,.166),Z,.016,.017,y)
	f.paint(Color("dfc9a4"),.37,.06,0.,14)
	_lathe(p,Y,[67,213,71,233,64,254,53,257,49,313,37,326,34,344],30)
	f.paint(BRASS,.36,.73,0.,5)
	f.rod(p+Y*.342,p+Y*.372,.042,.036,24)
	f.ring(p+Y*.326,Y,.05,.007,24,6)
	f.paint(INK,.49,.25,0.,7)
	for j in 17:
		var a:=p+Vector3(0.,.357+.077*sin(PI*j/17.),-.42*j/17.)
		var b:=p+Vector3(0.,.357+.077*sin(PI*(j+1)/17.),-.42*(j+1)/17.)
		f.rod(a,b,.016,.016,9,false)
		f.ring(a,(b-a).normalized(),.016,.003,9,5)
	f.paint(Color("1d564d"),.337,.48,0.,4)
	_lathe(p,Y,[268,132,269,139,221,155,151,192,121,219,105,230,77,237,55,233],48)
	f.paint(BRASS,.428,.54,0.,5)
	f.turned(p,[Vector2(.128,.176),Vector2(.262,.127)],48,Basis.IDENTITY,true)
	f.ring(p+Y*.134,Y,.267,.006,48,7)
	f.rod(p+Y*.151,p+Y*.192,.135,.142,32)
	f.paint(Color.WHITE,.355,.07,0.,11)
	_lathe(p,Y,[9,-187,43,-178,79,-159,102,-127,116,-89,119,-43,119,138,118,161],56)
	f.paint(BRASS,.365,.66,0.,5)
	for j in 9:
		var ray:=Basis(Y,TAU*j/9.)*X
		f.rod(p+Y*.163+ray*.129,p-Y*.063+ray*.129,.0065,-1.,8)
		f.ring(p-Y*.063,Y.cross(ray),.129,.0065,11,7,
			0.,PI*.5)
		f.rod(p+Y*.11+ray*.129,p+Y*.157+ray*.129,.011,-1.,9)
	for y:float in [-.063,.043,.147]:f.ring(p+Y*y,Y,.13,.006,38,7)
	f.rod(p-Y*.217,p-Y*.185,.013,.039,19)
