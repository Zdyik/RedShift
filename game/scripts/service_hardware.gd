extends RefCounted
## Service hardware uses the same metal scan as the ship refit. Each static
## assembly is a single surface. Separate only parts with a live transform.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("10181e")
const RUBBER:=Color("292e30")
const ALLOY:=Color("aab5ba")
const BONE:=Color("e5dfce")
const BLUE:=Color("305261")
const COPPER:=Color("b57742")
const RED:=Color("b22d19")
const AMBER:=Color("ffb04b")
const ICE:=Color("8adff6")
const MINT:=Color("6ce9ba")
const LAYER:=4

static func _finish(f:F,n:Node3D,title:String,reach:=21.,layer:=LAYER)->MeshInstance3D:
	var key:="service_hardware"
	if not Mats.cache.has(key):
		Mats.cache[key]=W.lit([],{"wear":.27,"grime":.17})
	var mesh:=f.place(n,title,Mats.cache[key],reach)
	mesh.layers=layer
	return mesh

static func _legend(n:Node3D,txt:String,at:Vector3,height:float,layer:=LAYER):
	var sign:=Kit.label(n,txt,at,72,BONE,1.,Vector3.ZERO,Ui.head)
	sign.layers=layer
	sign.pixel_size=height/72.
	sign.visibility_range_end=12.
	sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _fastener(f:F,p:Vector3,r:float):
	f.paint(ALLOY,.27,.69)
	f.rod(p,p+Z*r*.36,r,r*.89,10)
	f.paint(INK,.57,.36)
	f.rod(p+Z*r*.36,p+Z*r*.42,r*.52,-1.,6)

## One cut rubber seal and two return brackets. Local +Z faces the user.
static func pull(f:F,p:Vector3,span:float,r:float):
	f.paint(INK,.64,.12)
	f.bevel(p,Vector3(5.*r,span+5.*r,r))
	for s in [-1.,1.]:
		var q:Vector3=p+Y*(span*.5*s)
		f.paint(ALLOY,.28,.74)
		f.bevel(q+Z*r*1.92,Vector3(2.*r,2.*r,4.*r))
		_fastener(f,q+Z*r*3.98,r*.58)
	f.paint(ALLOY,.3,.71)
	f.rod(p-Y*span*.49+Z*r*3.,p+Y*span*.49+Z*r*3.,r*.86,-1.,12)
	f.paint(RUBBER,.72,.06)
	f.rod(p-Y*span*.39+Z*r*3.,p+Y*span*.39+Z*r*3.,r*1.07,-1.,12)
	for s in [-1.,1.]:
		for i in 3:
			var q:Vector3=p+Y*(span*s*(.25+.049*i))+Z*r*3.
			f.rod(q,q+Y*r*.32,r*1.14,-1.,10)

## Short, scalloped encoder with a recessed face and a raised index.
static func dial(f:F,p:Vector3,r:float,mark:Color,angle:=0.):
	f.paint(INK,.58,.25)
	f.rod(p,p+Z*r*.22,r*1.29,-1.,20)
	f.paint(ALLOY,.31,.73)
	f.rod(p+Z*r*.22,p+Z*r*.83,r,r*.97,24)
	f.paint(RUBBER,.57,.11)
	f.rod(p+Z*r*.81,p+Z*r*.88,r*.84,-1.,20)
	for i in 18:
		var b:=Basis(Z,i*TAU/18.)
		f.box(p+b*Vector3(0,r*.981,r*.52),r*Vector3(.083,.069,.46),b)
	f.paint(mark,.39,.08,.53)
	f.box(p+Basis(Z,angle)*Vector3(0,r*.53,r*.90),r*Vector3(.128,.55,.06),Basis(Z,angle))

## The wall plate is mounted on the imported deck so the switches travel
## with the ship's suspension. The pilot and the cargo deck use different keys.
static func panel(root:Node3D,ramp:bool)->Node3D:
	var n:=Node3D.new()
	n.name="RampControl" if ramp else "CabinControl"
	root.add_child(n)
	n.position=Vector3(-4.468,1.51,21.) if ramp else Vector3(1.45,5.35,-25.12)
	n.rotation.y=PI*.5 if ramp else PI
	var f:=F.new()
	f.paint(INK,.52,.25)
	f.bevel(Vector3(0,0,-.055),Vector3(.365,.497,.145))
	f.paint(ALLOY,.32,.65)
	f.bevel(Z*.022,Vector3(.352,.479,.029))
	f.paint(BLUE,.45,.19)
	f.bevel(Z*.037,Vector3(.332,.456,.015))
	for s in [-1.,1.]:
		for y in [-.205,.205]:_fastener(f,Vector3(s*.144,y,.044),.01)
		f.paint(INK,.6)
		f.bevel(Vector3(.139*s,-.023,.061),Vector3(.023,.271,.048))
	f.paint(INK,.45,.16)
	f.bevel(Vector3(0,.122,.048),Vector3(.231,.086,.017))
	f.paint(ICE,.25,.1,.89,F.SCREEN)
	f.panel(Vector3(0,.122,.057),Vector2(.208,.062))
	var count:=2 if ramp else 3
	var pitch:=.112 if ramp else .075
	for i in count:
		var p:=Vector3(0,.063-pitch*(i+.5),.048)
		var tint:Color=[MINT,AMBER,Color("ff6952")][i]
		f.paint(INK,.63,.09)
		f.bevel(p,Vector3(.222,pitch*.88,.023))
		f.paint(RUBBER,.41,.14)
		f.bevel(p+Z*.015,Vector3(.196,pitch*.71,.026),Basis(X,.088))
		f.paint(tint,.32,.1,1.29)
		f.box(p+Vector3(-.077,0,.03),Vector3(.01,.027,.009))
		if ramp:
			for s in [-1.,1.]:
				f.box(p+Vector3(s*.012,0,.03),Vector3(.038,.007,.006),Basis(Z,-s*(.73 if i==0 else -.73)))
		else:
			for j in 3-i:
				f.box(p+Vector3(-.02+j*.018,0,.03),Vector3(.01,.024,.006),Basis(Z,-.31))
	for j in 13:
		f.paint(INK,.7,.03)
		f.box(Vector3((j-6)*.016,-.198,.046),Vector3(.007,.021,.004))
	_finish(f,n,"SwitchBank")
	_legend(n,"RAMP   /   01" if ramp else "CABIN   /   02",Vector3(0,.199,.046),.029)
	var lamp:=Kit.box(n,Vector3(.038,.012,.006),Mats.std(BONE,.24,.1,ICE,2.),Vector3(.065,.063-pitch*.5,.081),Vector3.ZERO,.001,false)
	lamp.layers=LAYER
	return lamp

static func valve(root:Node3D,side:float)->Node3D:
	var n:=Node3D.new()
	root.add_child(n)
	n.name="CoolantPort" if side<0. else "CoolantStarboard"
	n.position=Vector3(side*4.27,.60,8.5) # clear the hold console readout
	n.rotation.y=-side*PI*.5
	var f:=F.new()
	f.paint(BLUE,.44,.2)
	f.bevel(Vector3(side*.155,.016,.008),Vector3(.842,.565,.05))
	for x in [-.225,.534]:
		for y in [-.224,.25]:_fastener(f,Vector3(x*side,y,.034),.014)
	f.paint(ALLOY,.37,.61)
	f.rod(Z*.025,Z*.064,.17,.159,32)
	f.rod(Z*.061,Z*.163,.103,.077,16)
	f.paint(COPPER,.3,.71)
	f.rod(Z*.114,Z*.171,.083,-1.,8)
	f.paint(INK,.54,.38)
	for i in 8:
		var p:=Basis(Z,i*TAU/8.)*Vector3(.135,0,.064)
		f.rod(p,p+Z*.015,.014,-1.,6)
	# Bourdon gauge and impulse line. Scale runs through 260 degrees.
	var gauge:=Vector3(side*.396,.081,.038)
	f.paint(COPPER,.31,.7)
	f.pipe([gauge-Y*.113+Z*.061,gauge-Y*.223+Z*.061,Vector3(side*.171,-.142,.099),Vector3(0,-.046,.094)],.015,9)
	f.paint(INK,.52,.23)
	f.rod(gauge-Z*.006,gauge+Z*.128,.133,-1.,32)
	f.paint(ALLOY,.25,.84)
	f.ring(gauge+Z*.129,Z,.121,.012,36,6)
	gauge+=Z*.13
	f.paint(BONE,.41,.04)
	f.rod(gauge-Z*.003,gauge+Z*.001,.113,-1.,36)
	for i in 31:
		var b:=Basis(Z,lerpf(2.27,-2.27,i/30.))
		var l:=.022 if i%5==0 else .011
		f.paint(RED if i>=25 else INK,.43)
		f.box(gauge+b*Vector3(0,.103-l*.5,.002),Vector3(.004,l,.002),b)
	f.paint(RED,.38,.26)
	f.box(gauge+Vector3(.014,.026,.005),Vector3(.007,.119,.004),Basis(Z,-.49))
	f.paint(INK,.4,.36)
	f.rod(gauge+Z*.006,gauge+Z*.011,.012,-1.,12)
	_finish(f,n,"LoopB")
	_legend(n,"COOLANT   /   B",Vector3(.394*side,-.191,.035),.027)
	f=F.new()
	f.paint(RED,.41,.25)
	f.ring(Z*.208,Z,.217,.026,44,9)
	for i in 5:
		var b:=Basis(Z,TAU*i/5.)
		f.bevel(b*Vector3(0,.135,.187),Vector3(.038,.171,.033),b*Basis(X,.235))
		f.ball(b*Vector3(0,.21,.205),Vector3(.034,.029,.031),10,6,b)
	f.rod(Z*.161,Z*.211,.072,.067,24)
	f.paint(ALLOY,.3,.68)
	f.rod(Z*.211,Z*.223,.045,-1.,20)
	f.paint(COPPER,.34,.69)
	f.rod(Z*.223,Z*.249,.034,-1.,6)
	f.paint(BONE,.36,.14)
	f.box(Vector3(0,.162,.212),Vector3(.023,.011,.005),Basis(X,.235))
	return _finish(f,n,"Handwheel")

## Glass-front delivery slate. Only the locator and the matching point light
## blink. Keep the screen, corner bumpers and data line visible between beats.
static func manifest(pad:Node3D)->MeshInstance3D:
	var f:=F.new()
	f.at=Transform3D(Basis(X,-PI*.5),Vector3.ZERO)
	f.paint(INK,.58,.15)
	f.bevel(Z*.02,Vector3(.286,.205,.009))
	f.paint(ICE,.18,.08,1.4,F.SCREEN)
	f.panel(Vector3(-.011,0,.025),Vector2(.213,.17))
	for s in [-1.,1.]:
		f.paint(RUBBER,.69,.1)
		for t in [-1.,1.]:
			f.bevel(Vector3(s*.132,t*.093,.007),Vector3(.046,.042,.05))
			_fastener(f,Vector3(s*.135,t*.094,.032),.006)
		f.paint(ALLOY,.29,.71)
		f.box(Vector3(-.008,s*.101,.021),Vector3(.196,.007,.008))
	f.paint(BLUE,.47,.22)
	for i in 4:f.bevel(Vector3(.119,-.055+i*.023,.027),Vector3(.022,.017,.01))
	f.paint(MINT,.29,.15,1.18)
	f.box(Vector3(.119,-.054,.033),Vector3(.011,.004,.003))
	_finish(f,pad,"FreightLedger",38.,1)
	return Kit.box(pad,Vector3(.023,.007,.03),Mats.std(BLUE,.24,.1,ICE,5.),Vector3(.119,.028,-.049),Vector3.ZERO,.002,false)

## All fittings fit inside the same 1.0 × 0.7 × 0.7 m handling volume.
static func tea_case(n:Node3D):
	Kit.col_box(n,Vector3(1.,.7,.7),Y*.35)
	var f:=F.new()
	f.paint(Color("992e20"),.49,.19)
	f.bevel(Y*.341,Vector3(.924,.622,.624),Basis.IDENTITY,.031)
	f.paint(INK,.68,.13)
	f.bevel(Y*.567,Vector3(.951,.035,.65))
	f.paint(Color("bf4932"),.44,.23)
	f.bevel(Y*.62,Vector3(.948,.091,.648))
	for s in [-1.,1.]:
		f.paint(RUBBER,.6,.13)
		f.bevel(Vector3(.34*s,.35,0),Vector3(.103,.699,.662))
		f.paint(COPPER,.34,.7)
		f.bevel(Vector3(.34*s,.35,0),Vector3(.075,.691,.678))
		for t in [-1.,1.]:
			f.paint(INK,.5,.36)
			for y in [.063,.63]:
				f.bevel(Vector3(s*.446,y,t*.295),Vector3(.106,.123,.108))
		f.at=Transform3D(Basis(Y,PI*.5*s),Vector3(.461*s,.353,0))
		f.paint(INK,.61,.16)
		f.bevel(Z*.003,Vector3(.372,.153,.014))
		f.paint(ALLOY,.28,.76)
		for x in [-.137,.137]:
			f.bevel(Vector3(x,0,.017),Vector3(.042,.109,.032))
		f.rod(Vector3(-.142,0,.018),Vector3(.142,0,.018),.017,-1.,12)
		f.paint(RUBBER,.69,.05)
		f.rod(Vector3(-.106,0,.018),Vector3(.106,0,.018),.02,-1.,12)
		f.at=Transform3D(Basis(Y,PI if s<0. else 0.),Vector3(0,0,.312*s))
		for x in [-.34,.34]:
			f.paint(INK,.42,.33)
			f.bevel(Vector3(x,.541,.022),Vector3(.124,.153,.019))
			f.paint(ALLOY,.3,.68)
			f.bevel(Vector3(x,.541,.031),Vector3(.084,.119,.013))
			f.paint(INK,.51,.27)
			f.box(Vector3(x,.545,.037),Vector3(.063,.017,.002))
			_fastener(f,Vector3(x,.498,.037),.007)
		f.paint(INK,.46,.18)
		f.bevel(Vector3(0,.365,.004),Vector3(.495,.21,.016))
		f.paint(BONE,.54,.08)
		for j in 23:
			f.box(Vector3(-.192+.009*j,.308,.014),Vector3(.002+(j*7%5)*.001,.043,.002))
		for x in [.118,.17]:
			f.box(Vector3(x,.31,.014),Vector3(.008,.042,.002))
			for d in [-1.,1.]:
				f.box(Vector3(x+d*.008,.327,.014),Vector3(.006,.024,.002),Basis(Z,d*.75))
		f.at=Transform3D.IDENTITY
	_finish(f,n,"KessariTransitCase",64.,1).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_legend(n,"K E S S A R I",Vector3(0,.409,.326),.063,1)
