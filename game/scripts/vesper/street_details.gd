extends RefCounted
## Shared, object-space inserts. All coordinates are metres. Floor profiles
## stop before the door leaf and the runner is flush enough to walk across.
const F = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("524d48")
const BLACK := Color("1e2121")
const NICKEL := Color("978e80")
const BRASS := Color("be8748")
const RUBBER := Color("141619")
const OIL := Color("412e21")
const CAST := 1
const BRONZE := 2
const SEAL := 3
const OPTIC := 4
const GUIDE := 5
const GRIP := 6
const SLIP := 7
const GLASS := 8
const COIL := 9
const SHADE := 10
const SILK := 11
const FLY := 12
const HEM := 13
const TWINE := 14
const PIN := 15
const SAUCER := 16
const CROCK := 17
const BAMBOO := 18
static var _surface:ShaderMaterial

static func part(build:Callable)->Array:
	if not _surface:
		_surface=ShaderMaterial.new()
		_surface.shader=preload("res://shaders/vesper/street_details.gdshader")
		Avenue.bind_wear(_surface)
		_surface.set_shader_parameter("celadon",preload("res://assets/vesper/craquelure.png"))
		_surface.set_shader_parameter("washi",preload("res://assets/vesper/washi.png"))
		_surface.set_shader_parameter("canvas",preload("res://assets/vesper/sailcloth.png"))
		_surface.set_shader_parameter("runner",preload("res://assets/vesper/scraper.png"))
	var f:=F.new()
	build.call(f)
	return [Batch.near_mesh(f),_surface]

static func _bolt(f:F,p:Vector3,n:Vector3,r:float,phase:float):
	var a:=Basis(Quaternion(Y,n))*Basis(Y,phase)
	f.paint(BLACK,.58,.08,0.,SEAL)
	f.rod(p-n*.001,p+n*r*.13,r*1.24,r*1.12,12)
	f.paint(NICKEL,.32,.74,0.,CAST)
	f.rod(p+n*r*.12,p+n*r*.28,r,r*.87,14)
	f.paint(RUBBER,.72,.0,0.,SEAL)
	f.box(p+n*r*.296,Vector3(1.49,.05,.21)*r,a)
	f.box(p+n*r*.305,Vector3(.23,.05,1.15)*r,a)

static func entry(f:F):
	# Two shallow extrusions and a separate rubber wiper under each leaf.
	f.paint(Color("272324"),.76,.05,0.,SEAL)
	f.soft_box(Vector3(0,.124,.441),Vector3(3.19,.011,1.526),.005)
	f.paint(NICKEL,.42,.68,0.,GUIDE)
	f.soft_box(Vector3(0,.129,.04),Vector3(3.16,.013,.456),.006)
	for i in 3:
		f.bevel(Vector3(0,.132,-.29+i*.041),Vector3(3.17,.015,.033),Basis.IDENTITY,.003)
	for i in 8:
		f.bevel(Vector3(0,.135,.004+i*.013),Vector3(3.16,.005,.008),Basis.IDENTITY,.002)
	for side:float in [-1.,1.]:
		# Mitred end strips and a continuous aluminium border.
		f.soft_box(Vector3(side*1.537,.131,.71),Vector3(.086,.012,.91),.005)
		f.soft_box(Vector3(0,.131,.712+side*.441),Vector3(3.,.012,.052),.005)
	f.paint(Color("52463b"),.89,0.,0.,GRIP)
	f.soft_box(Vector3(0,.131,.712),Vector3(2.983,.014,.826),.006)
	for i in 32:
		f.bevel(Vector3(0,.138,.318+i*.0254),Vector3(2.965,.005,.02),Basis.IDENTITY,.002)
	for i in 7:
		for z:float in [-.125,.207,1.152]:
			_bolt(f,Vector3((i-3)*.471,.136,z),Y,.012,z*7.+i*2.3)
	for side:float in [-1.,1.]:
		for z:float in [.398,.796,.993]:
			_bolt(f,Vector3(side*1.532,.137,z),Y,.011,z*13.)
	# Reader housing at shoulder height. Rounded hood on a folded backplate.
	f.at=Transform3D(Basis.IDENTITY,Vector3(2.37,1.38,.25))
	f.paint(BLACK,.61,.17,0.,SEAL)
	f.soft_box(Vector3.ZERO,Vector3(.502,.813,.048),.022)
	f.paint(IRON,.44,.59,0.,CAST)
	f.soft_box(Z*.081,Vector3(.455,.762,.165),.046)
	f.paint(RUBBER,.62,.05,0.,SEAL)
	f.soft_box(Z*.153,Vector3(.419,.721,.039),.017)
	f.paint(Color("726b60"),.46,.55,0.,CAST)
	f.soft_box(Z*.171,Vector3(.401,.699,.036),.016)
	f.paint(IRON,.36,.62,0.,CAST)
	f.soft_box(Vector3(0,.39,.133),Vector3(.479,.021,.299),.009,Basis(X,.085))
	for s:float in [-1.,1.]:
		# End cheeks of the rain visor. Rolled corners wrap down the sides.
		for i in 7:
			var a:=i*PI/14.
			var p:=Vector3((.182+.062*sin(a))*s,.328+.062*cos(a),.135)
			f.box(p,Vector3(.016,.023,.284-.09*sin(a)),Basis(Z,-a*s))
		for h:float in [-.302,.302]:
			_bolt(f,Vector3(.155*s,h,.189),Z,.013,s*h*7.)
	# Optical cavity with a dark retaining gasket, a split diffuser, the
	# internal barrel and curved glass. Keep the light clear of the pupil.
	var c:=Vector3(0,.152,.187)
	var turn:=Basis(X,PI*.5)
	f.paint(BLACK,.32,.44,0.,SEAL)
	f.soft_box(c,Vector3(.307,.277,.024),.011)
	f.rod(c+Z*.011,c+Z*.017,.133,.126,40)
	f.paint(IRON,.36,.7,0.,CAST)
	f.ring(c+Z*.018,Z,.122,.006,44,6)
	f.paint(Color("162b2a"),.18,.23,0.,OPTIC)
	f.rod(c+Z*.017,c+Z*.021,.116,.114,40)
	for i in 4:
		f.paint(Color("74ffd6"),.29,.12,0.,PIN)
		f.ring(c+Z*.022,Z,.097,.008,15,7,i*PI*.5+.076,(i+1)*PI*.5-.076)
	f.paint(BLACK,.42,.49,0.,SEAL)
	f.rod(c+Z*.021,c+Z*.034,.07,.061,36)
	f.paint(NICKEL,.32,.8,0.,CAST)
	f.ring(c+Z*.034,Z,.057,.0035,36,5)
	f.paint(OIL,.28,.6,0.,BRONZE)
	f.ring(c+Z*.034,Z,.04,.002,32,5)
	f.paint(Color("183239"),.09,.44,0.,OPTIC)
	f.turned(c,[Vector2(.037,.034),Vector2(.03,.039),Vector2(.018,.043),Vector2(.0003,.045)],36,turn)
	# Speaker grille, countersunk holes set in staggered rows.
	for j in 4:
		for i in 7+(j%2):
			var hole:=Vector3((i-3.-.5*(j%2))*.021,-.018-j*.018,.189)
			f.paint(Color("362e29"),.55,.27,0.,CAST)
			f.rod(hole-Z*.001,hole+Z*.0016,.0085,.0063,9,false)
			f.paint(Color("08090a"),.87,0.,0.,SEAL)
			f.rod(hole,hole+Z*.0017,.0064,.0064,9)
	var key:=Vector3(0,-.2,.187)
	f.paint(BLACK,.53,.13,0.,SEAL)
	f.rod(key,key+Z*.02,.109,.104,40)
	f.paint(BRASS,.36,.75,0.,BRONZE)
	f.ring(key+Z*.02,Z,.098,.006,44,7)
	f.turned(key,[Vector2(.082,.018),Vector2(.084,.033),Vector2(.082,.039),
		Vector2(.075,.043),Vector2(.064,.042),Vector2(.043,.038),Vector2(.0002,.036)],48,turn)
	f.at=Transform3D.IDENTITY
	f.paint(BLACK,.51,.06,0.,SEAL)
	var gland:=Vector3(2.37,1.01,.322)
	f.rod(gland,gland-Y*.111,.033,.021,14)
	f.paint(BRASS,.47,.64,0.,BRONZE)
	f.rod(gland-Y*.006,gland-Y*.04,.041,-1.,6)
	for i in 5:
		f.ring(gland-Y*(.047+i*.012),Y,.028-i*.0015,.004,14,5)
	f.paint(BLACK,.61,.11,0.,COIL)
	bend(f,gland-Y*.103,Vector3(2.37,.714,.322),Vector3(2.747,.733,.305),Vector3(2.87,.772,.30),.018,16,10)
	bend(f,Vector3(2.87,.772,.30),Vector3(3.06,.83,.296),Vector3(3.18,.893,.285),Vector3(3.44,.895,.29),.018,13,10)
	for point:Vector3 in [Vector3(2.87,.772,.30),Vector3(3.44,.895,.29)]:
		f.paint(IRON,.44,.64,0.,CAST)
		f.soft_box(point-Z*.013,Vector3(.053,.107,.09),.015)
		_bolt(f,point+Z*.032+Y*.026,Z,.009,.48)

static func terminal(f:F):
	var centre:=Vector3(.817,.181,.262)
	var base:=Vector3(.817,0.,.245)
	f.paint(RUBBER,.69,.0,0.,SEAL)
	f.rod(base,base+Y*.009,.112,-1.,32)
	f.paint(IRON,.42,.64,0.,CAST)
	f.turned(base,[Vector2(.107,.008),Vector2(.105,.021),Vector2(.098,.024),
		Vector2(.061,.025),Vector2(.052,.034),Vector2(.046,.051),Vector2(.046,.112)],32)
	f.paint(BRASS,.32,.6,0.,BRONZE)
	f.ring(base+Y*.042,Y,.048,.003,22,6)
	for i in 6:
		var p:=base+Basis(Y,TAU*i/6.).z*.084
		_bolt(f,p+Y*.025,Y,.007,i*2.46)
	var barrel:=Basis(X,-.82)
	f.at=Transform3D(barrel,centre)
	f.paint(Color("453d34"),.43,.46,0.,CAST)
	f.soft_box(-Z*.024,Vector3(.211,.307,.108),.037)
	f.paint(BLACK,.62,.08,0.,SEAL)
	f.soft_box(Z*.015,Vector3(.212,.309,.038),.018)
	f.paint(Color("525453"),.37,.48,0.,CAST)
	f.soft_box(Z*.044,Vector3(.213,.311,.049),.024)
	for s:float in [-1.,1.]:
		var stud:=Vector3(.103*s,.005,-.023)
		f.paint(BLACK,.46,.11,0.,SEAL)
		f.rod(stud,stud+X*s*.011,.042,-1.,20)
		f.paint(NICKEL,.35,.72,0.,CAST)
		f.soft_box(stud+Vector3(.015*s,-.033,-.042),Vector3(.016,.08,.137),.007,Basis(X,.68))
		f.rod(stud+X*s*.01,stud+X*s*.026,.031,.029,20)
		_bolt(f,stud+X*s*.026,X*s,.014,.77)
		for j in 3:
			f.bevel(Vector3(.105*s,.062+j*.017,-.017),Vector3(.009,.009,.061),Basis.IDENTITY,.003)
	f.paint(BRASS,.3,.73,0.,BRONZE)
	f.soft_box(Vector3(0,.036,.068),Vector3(.185,.203,.011),.005)
	f.paint(BLACK,.37,.05,0.,SEAL)
	f.soft_box(Vector3(0,.036,.072),Vector3(.18,.199,.009),.004)
	f.paint(Color("092026"),.16,.35,0.,GLASS)
	f.soft_box(Vector3(0,.036,.076),Vector3(.166,.185,.007),.003)
	for i in 3:
		var p:=Vector3(-.069+i*.023,-.089,.068)
		f.paint(BLACK,.42,.33,0.,SEAL)
		f.rod(p,p+Z*.003,.01,-1.,14)
		f.paint(NICKEL if i<2 else Color("75ffd4"),.36,.41,0.,CAST if i<2 else PIN)
		f.rod(p+Z*.003,p+Z*.005,.007,.006,14)
	# Knurled feed wheel and printer slot. The slip exits underneath the glass.
	var knob:=Vector3(.053,-.092,.068)
	f.paint(RUBBER,.63,.01,0.,SEAL)
	f.rod(knob,knob+Z*.016,.031,-1.,32)
	f.paint(Color("85532b"),.44,.58,0.,BRONZE)
	f.rod(knob+Z*.005,knob+Z*.02,.028,.025,32)
	f.paint(IRON,.42,.34,0.,CAST)
	f.rod(knob+Z*.02,knob+Z*.021,.021,.02,30)
	f.paint(BLACK,.55,.17,0.,SEAL)
	f.bevel(knob+Vector3(-.006,.007,.021),Vector3(.004,.016,.002),Basis(Z,.69),.0008)
	f.paint(BRASS,.38,.61,0.,BRONZE)
	for i in 22:
		var v:=Basis(Z,TAU*i/22.)*X*.026
		f.rod(knob+v+Z*.006,knob+v+Z*.019,.002,-1.,5)
	f.paint(RUBBER,.57,.04,0.,SEAL)
	f.soft_box(Vector3(0,-.153,.014),Vector3(.16,.025,.056),.011)
	f.paint(NICKEL,.34,.63,0.,CAST)
	f.rod(Vector3(-.068,-.166,.023),Vector3(.068,-.166,.023),.004,-1.,10)
	f.paint(Color("e3d8bf"),.77,.0,0.,SLIP)
	for side:float in [-1.,1.]:
		var start:=f._pos.size()
		for i in 13:
			var t:=i/12.
			for sign_x:float in [-1.,1.]:
				var p:=Vector3(.06*sign_x,-.164-.079*t,.013-.026*t*t+.004*t*sign_x)
				f._v(p,Vector3(-.066*t,-.658*t,1.).normalized()*side,Vector2(.5+.5*sign_x,t),Vector2.ZERO)
			if i==0:continue
			var a:=start+2*i-2
			_quad(f,a,a+1,a+2,side>0.)
	f.at=Transform3D.IDENTITY
	var port:=Vector3(.713,.129,.233)
	f.paint(RUBBER,.64,.02,0.,SEAL)
	f.rod(port,port-X*.059,.021,.012,14)
	for j in 6:
		f.ring(port-X*(.009+j*.008),X,.02-j*.0014,.003,12,5)
	f.paint(BLACK,.55,.13,0.,COIL)
	bend(f,port-X*.048,port-X*.17,Vector3(.774,.021,.456),Vector3(.685,.009,.461),.0085,14,9)
	bend(f,Vector3(.685,.009,.461),Vector3(.564,.009,.469),Vector3(.722,.018,.016),Vector3(.637,.02,-.062),.0085,18,9)

	_stoneware(f)

static func _stoneware(f:F):
	# A bare tenon sits flat on each glazed well. All four rims roll back
	# inwards. One top edge has a small missing flake facing the customer.
	var stack:=Vector3(1.086,0.,.298)
	var section:=[Vector2(.059,0),Vector2(.063,.002),Vector2(.064,.009),
		Vector2(.083,.015),Vector2(.101,.023),Vector2(.115,.034),Vector2(.121,.045),
		Vector2(.12,.049),Vector2(.117,.05),Vector2(.114,.048),Vector2(.109,.039),
		Vector2(.097,.031),Vector2(.078,.024),Vector2(.068,.022),Vector2(.0001,.022)]
	for i in 4:
		f.pivot=Vector2(.022*i,i)
		f.paint(Color("75826a").darkened(i*.031),.34,.03,0.,SAUCER)
		var a:=f._pos.size()
		f.turned(stack+Y*(.022*i),section,44)
		for k in range(a,f._pos.size()):
			var v:Vector3=f._pos[k]-stack
			var h:=v.y-.022*i
			var angle:=atan2(v.z,v.x)
			var dist:=Vector2(v.x,v.z).length()
			var chip:=maxf(.0,1.-absf(angle-1.1424)*7.6) if i==3 else .0
			var tip:=smoothstep(.038,.047,h)
			var wave:=.0014*sin(3.*angle+2.3*i)+.00051*sin(9.*angle+i)
			var radial:=Vector3(cos(angle),0.,sin(angle))
			f._pos[k]+=radial*((wave-.0018*chip)*tip)+Y*(wave-.0046*chip)*tip
			f._nor[k]=(f._nor[k]+radial*(.025*sin(angle*6.3)*dist*7.)).normalized()
	f.pivot=Vector2.INF
	var pot:=Vector3(.995,0.,-.171)
	var profile:=[Vector2(.07,0.),Vector2(.076,.004),Vector2(.078,.014)]
	for j in 37:
		var u:=j/36.
		var r:float=.08+.013*pow(maxf(.0,sin(pow(u,.81)*PI)),.77)+.00187*cos(u*18.*PI)
		profile.append(Vector2(r,.019+.172*u))
	profile.append_array([Vector2(.08,.202),Vector2(.084,.212),Vector2(.083,.218),
		Vector2(.078,.221),Vector2(.073,.219),Vector2(.071,.21),Vector2(.069,.027),Vector2(.0001,.027)])
	f.paint(Color("215256"),.34,.09,0.,CROCK)
	f.turned(pot,profile,36)
	for i in 28:
		var v:=Basis(Y,i*2.39996).z*sqrt((i+.42)/28.)
		var p:=pot+Y*.027+v*.045
		var end:=pot+Y*(.337+.028*sin(i*4.19)+.011*sin(i*7.1))+v*.077
		var tone:Color=[Color("542318"),Color("ab6836"),Color("37201b"),Color("c69b63"),Color("281819")][i%5]
		f.paint(tone,.41,.02,0.,BAMBOO)
		f.rod(p,end,.0036,.006,9)
		f.rod(end,end+(end-p).normalized()*.002,.006,.004,9)

static func _quad(f:F,a:int,b:int,c:int,front:bool):
	var d:=b+c-a
	if front:f._idx.append_array(PackedInt32Array([a,b,c,b,d,c]))
	else:f._idx.append_array(PackedInt32Array([a,c,b,b,c,d]))

# Spun paper stretched over bamboo hoops, with a few overlapping gores.
# The folded seams and the shape of the cage share the same angular phase.
static func _skin(a:float,t:float)->Vector3:
	var phi:=(t-.5)*2.38
	var r:=.286*cos(phi)+.0022*sin(3.*a+6.*t)-.0044*cos(28.*PI*t)
	r-=.004*pow(.5+.5*cos(10.*a),6.)
	return Vector3(r*cos(a),.305*sin(phi)+.002*sin(4.*a+t*5.),r*sin(a))

static func lantern(f:F):
	f.paint(Color("e04721"),.78,.03,0.,SHADE)
	for i in 57:
		var t:=float(i)/56.
		for j in 51:
			var a:=TAU*j/50.
			var along:=_skin(a+.002,t)-_skin(a-.002,t)
			var rise:=_skin(a,t+.001)-_skin(a,t-.001)
			f._v(_skin(a,t),rise.cross(along).normalized(),Vector2(j/50.,t),Vector2.ZERO)
			if i and j:
				_quad(f,i*51+j-52,i*51+j-51,i*51+j-1,true)
	# The vertical twine dimples the paper. Real strands break the silhouette.
	f.paint(Color("592214"),.72,.1,0.,TWINE)
	for j in 10:
		var a:=TAU*j/10.
		for i in 2:
			var s:=-1. if i==0 else 1.
			var v:=Vector3(cos(a),0.,sin(a))
			bend(f,v*.285,v*.285+Y*.126*s,v*.216+Y*.236*s,v*.103+Y*.283*s,.0036,9,5)
	for s:float in [-1.,1.]:
		var cap:=Vector3(0,s*.276,0)
		f.paint(IRON,.44,.57,0.,CAST)
		f.rod(cap,cap+Y*.042*s,.117,.107,32)
		f.paint(BRASS,.41,.73,0.,BRONZE)
		f.ring(cap+Y*.005*s,Y,.117,.005,32,5)
		f.ring(cap+Y*.038*s,Y,.109,.006,32,5)
		f.rod(cap+Y*.04*s,cap+Y*.055*s,.076,.049,24)
		f.ring(cap+Y*.076*s,Z,.024,.005,18,6)
	f.paint(IRON,.35,.68,0.,CAST)
	f.ring(Y*.406,X,.039,.005,18,6)
	f.ring(Y*.468,Z,.032,.005,18,6)
	f.rod(Y*.489,Y*.654,.007,-1.,9)
	f.rod(Y*.6,Y*.654,.024,-1.,12)
	f.paint(Color("871e12"),.74,.04,0.,SILK)
	f.rod(-Y*.374,-Y*.431,.006,.01,10)
	f.turned(-Y*.423,[Vector2(.006,-.026),Vector2(.017,-.018),Vector2(.022,0.),Vector2(.017,.018),Vector2(.006,.026)],14)
	for j in 23:
		var v:=Basis(Y,j*2.4).z*(.015+.037*j/22.)
		var end:=v+Vector3(.017,-.607+.02*sin(j*4.2),.004)
		f.paint(Color("b72b16").darkened(.22+.16*sin(j*3.5)),.58,.02,0.,SILK)
		bend(f,-Y*.426+v*.13,-Y*.466+v*.31,-Y*.49+v*1.19,end,.0034,7,5)
	f.paint(BRASS,.43,.58,0.,BRONZE)
	f.ring(-Y*.441,Y,.018,.004,16,5)

# Last quarter-turn rolls over the bearer. A hem hangs free below, with
# extra draw towards the tied corners, scallops and accumulated stretch.
static func _cloth(x:float,u:float)->Vector3:
	var t:=clampf(u,0.,1.)
	var h:=maxf(.0,u-1.)
	var bay:=absf(sin(x*PI/3.45))
	var pull:=maxf(0.,1.-absf(x)*.31)
	var roll:=minf(h*11.,PI*.5)
	var sag:=bay*(.113*sin(PI*t)+.016*t)
	var wave:=(.014*sin(x*8.+.37+t)+.009*sin(15.4*x+t*2.3))*(.37+.63*bay)
	var creases:=.006*sin(22.*x+2.*t+5.*h)*sin(t*PI*.72)
	var y:=.049-.36*t-sag+(wave+creases)*t
	var z:=-.08+1.18*t
	y-=.047*(1.-cos(roll))+maxf(h-.14,0.)*(.704+.13*bay+.16*pull)
	z+=.048*sin(roll)+h*(.029*sin(11.3*x+3.*h)+.017*sin(26.*x-5.*h))
	return Vector3(x,y,z)

static func canopy(f:F):
	const CUTS:=[0.,.08,.17,.27,.42,.53,.65,.74,.82,.94,1.,1.038,1.079,1.12,1.15,1.214,1.287,1.34]
	for side:float in [1.,-1.]:
		var base:=f._pos.size()
		for i in 93:
			var x:=(i-46)*.075
			for j in CUTS.size():
				var u:float=CUTS[j]
				var across:=_cloth(x+.002,u)-_cloth(x-.002,u)
				var down:=_cloth(x,u+.001)-_cloth(x,u-.001)
				var n:=down.cross(across).normalized()*side
				var v:=minf(u,1.)*1.23+maxf(u-1.,0.)*.74
				f.paint(Color("c18945"),.78,0.,0.,FLY)
				f._v(_cloth(x,u),n,Vector2(x,v),Vector2.ZERO)
				if i and j:
					var a:=base+(i-1)*CUTS.size()+j-1
					_quad(f,a,a+CUTS.size(),a+1,side>0.)
	# Turned brass eyelets with a cord running over the tube into the eye.
	for i in 5:
		var x:=(i-2)*1.68
		var p:=_cloth(x,1.224)
		var s:=1. if x>=0. else -1.
		f.paint(OIL,.74,.04,0.,TWINE)
		f.rod(p-Z*.013,p+Z*.012,.029,-1.,18)
		f.paint(BRASS,.41,.72,0.,BRONZE)
		for side:float in [1.,-1.]:
			f.ring(p+Z*.009*side,Z,.03,.006,22,6)
		var tie:=Vector3(x+s*.071,-.553,1.086)
		f.paint(Color("59412b"),.79,.0,0.,TWINE)
		bend(f,p,p+Z*.064,tie+Z*.129,tie,.011,12,7)
		bend(f,tie,tie-Z*.082,p-Z*.08,p,.009,9,7)
		for j in 3:
			f.ring(tie+X*(j-1)*.023,X,.037,.011,16,6)
		bend(f,tie+Z*.033,tie+Vector3(.08,-.02,.08),tie-Y*.083+X*.054*s,tie-Y*.14+X*.061*s,.007,9,7)
		for j in 6:
			var q:=tie-Y*.14+X*.061*s
			f.rod(q,q+Vector3(.009*sin(j*8.),-.025+.01*cos(j*4.),.008*cos(j*6.)),.0025,.0007,4)
	f.paint(Color("796651"),.37,.68,0.,CAST)
	f.rod(Vector3(-3.515,-.553,1.086),Vector3(3.515,-.553,1.086),.028,-1.,12)
	for x:float in [-3.49,.0,3.49]:
		var top:=Vector3(x,-.36,1.1)
		bend(f,top-Z*.143,top+Z*.084,top-Y*.101,Vector3(x,-.553,1.086),.026,9,10)
		f.ring(Vector3(x,-.553,1.086),X,.029,.009,14,6)
	# Patches are stitched into the fabric in UV space, avoiding overlay
	# flicker. Only loose fibres project below the bottom selvedge.
	f.paint(Color("b89157"),.83,0.,0.,HEM)
	for j in 32:
		var p:=_cloth(sin(137.4*j+.3)*3.42,1.34)
		f.rod(p,p+Vector3(.013*sin(j),-.029+.021*cos(j*5.),.006),.002,.0004,4)

static func bend(f: F, a: Vector3, b: Vector3, c: Vector3, d: Vector3, radius: float, steps := 12, sides := 10) -> void:
	if f.is_cached(): return
	var first := f._pos.size()
	var radial := X if absf((b-a).normalized().dot(X)) < .8 else Z
	var previous := a
	var arc := 0.
	for i in steps+1:
		var t := float(i)/steps
		var point := a.bezier_interpolate(b,c,d,t)
		var tangent := a.bezier_derivative(b,c,d,t).normalized()
		radial = radial.slide(tangent).normalized()
		var lateral := tangent.cross(radial)
		arc += point.distance_to(previous)
		previous = point
		for j in sides+1:
			var angle := TAU*j/sides
			var n := radial*cos(angle)+lateral*sin(angle)
			f._v(point+n*radius,n,Vector2(arc,angle*radius),Vector2(1e3,1e3))
			if i == 0 or j == 0: continue
			var q := first+(i-1)*(sides+1)+j-1
			f._idx.append_array(PackedInt32Array([q,q+sides+1,q+1,q+1,q+sides+1,q+sides+2]))
