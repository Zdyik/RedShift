extends RefCounted
## Reusable hardware for the station's local flight service.
const F=preload("res://scripts/relay_forge.gd")
const Impeller=preload("res://scripts/relay_impeller.gd")
const W=preload("res://scripts/relay_works.gd")
const DARK:=Color("14222e")
const STEEL:=Color("637784")
const TRIM:=Color("bfcad0")
const WHITE:=Color("dfded4")
const ORANGE:=Color("ce5719")
const ICE:=Color("63e6ff")
const AMBER:=Color("ffac44")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

static func sign_at(n:Node3D,title:String,at:Vector3,height:float,col:Color,yaw:=0.,reach:=66.) -> Label3D:
	var l:=Kit.label(n,title,at,88,col,1.15,Vector3(0,yaw,0),Ui.head)
	l.pixel_size=height/88.
	l.visibility_range_end=reach
	l.visibility_range_end_margin=reach*.23
	l.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return l

static func skiff(parent:Node3D,display_only:=false) -> Node3D:
	var n:=Node3D.new()
	n.name="Pipit"
	parent.add_child(n)
	for s in [-1.,1.]:
		var p:=Vector3(s*2.47,1.36,1.15)
		var rotor:=F.new()
		Impeller.blades(rotor,Y*.118,Basis.IDENTITY,.944,13,s)
		Impeller.hub(rotor,Y*.118,Basis.IDENTITY,.944,TRIM)
		var blades:=rotor.place(n,"RotorPort" if s<0 else "RotorStarboard",W.lit([[Y*1.5,3.,TRIM,.66]],{"wear":.21}),124.)
		blades.position=p
		sign_at(n,"PIPIT   /   03",Vector3(s*1.057,1.205,-.81),.152,Color("202934"),s*90.,36.)
		if display_only:continue
		Kit.engine(n,Vector3(s*.678,1.27,2.976),.364,Color(.26,.66,1.),5.4,Z,3.5,true)
		Kit.engine(n,p-Y*.46,.66,Color(.44,.79,1.),3.24,-Y,1.9,true)
	var f:=skiff_hull(ORANGE)
	f.place(n,"DuctedLift",W.lit([[Vector3(0,4.,1.),7.,ICE,.75]],{"wear":.29,"grime":.25}),390.,true)
	Kit.engines_off(n)
	return n

## The workshop and the flying Pipit have the same contact surfaces. Keep
## a rounded nose, separate landing skids and circular fan shrouds.
static func skiff_contacts(n:Node3D) -> StaticBody3D:
	var b:=Kit.collision_body(n)
	var hull:=ConvexPolygonShape3D.new()
	var points:=PackedVector3Array()
	for profile in [[-3.22,.14,1.16,.16],[-2.52,.67,1.38,.82],[-1.32,1.,1.53,1.14],
			[.1,1.04,1.51,1.1],[1.77,.97,1.29,.88],[2.84,.65,1.3,.53]]:
		for j in 10:
			var a:=TAU*j/10.
			points.append(Vector3(profile[1]*cos(a),profile[2]+profile[3]*sin(a),profile[0]))
	hull.points=points
	Kit.add_shape(b,hull,Vector3.ZERO)
	for s in [-1.,1.]:
		Kit.box_part(b,Vector3(s*.89,.13,.04),Vector3(.193,.22,3.53))
		Kit.box_part(b,Vector3(s*1.58,1.27,1.04),Vector3(2.83,.44,1.38),Basis(Y,s*-.27))
		Kit.cylinder_part(b,Vector3(s*2.47,1.302,1.15),1.15,.816)
		Kit.cylinder_part(b,Vector3(s*.678,1.27,2.14),.51,1.42,Basis(X,PI*.5))
		Kit.box_part(b,Vector3(s*.78,2.085,2.1),Vector3(.113,1.16,.91),Basis(X,.44))
	return b

static func skiff_hull(finish:Color)->F:
	var f:=F.new()
	f.paint(DARK,.35,.57)
	f.turned(Vector3(0,1.11,0),[Vector2(.07,-3.25),Vector2(.61,-2.45),Vector2(.94,-1.),Vector2(.95,1.7),Vector2(.68,2.7)],18,Basis(X,PI*.5))
	f.paint(WHITE,.31,.32)
	f.ball(Vector3(0,1.26,-.69),Vector3(1.05,.8,2.55),28,16)
	f.paint(finish,.34,.33)
	f.ball(Vector3(0,1.46,1.47),Vector3(.98,.69,1.42),24,12)
	f.paint(Color("0a2234"),.13,.62)
	f.ball(Vector3(0,1.8,-.87),Vector3(.929,.92,1.91),32,18)
	f.paint(STEEL,.25,.67)
	for z in [-.76,.1]:
		f.ring(Vector3(0,1.8,z),Z,.917 if z<0 else .807,.044,36)
	f.paint(finish,.33,.42)
	f.rod(Vector3(0,2.62,-1.53),Vector3(0,2.667,-.14),.075)
	for s in [-1.,1.]:
		f.paint(DARK,.33,.54)
		f.bevel(Vector3(s*1.08,1.22,1.12),Vector3(.88,.35,1.14),Basis.IDENTITY,.046)
		f.paint(TRIM,.33,.45)
		f.bevel(Vector3(s*1.08,1.423,1.12),Vector3(.87,.1,1.03),Basis.IDENTITY,.021)
		f.pipe([Vector3(s*.49,.71,-1.16),Vector3(s*.89,.14,-1.35),Vector3(s*.89,.14,1.58),Vector3(s*.6,.71,1.28)],.082)
		f.paint(DARK,.38,.51)
		f.box(Vector3(s*.89,.086,.04),Vector3(.195,.13,3.53))
		var p:=Vector3(s*2.47,1.36,1.15)
		_duct(f,p,finish)
		f.paint(DARK,.35,.49)
		f.rod(Vector3(s*.678,1.27,1.46),Vector3(s*.678,1.27,2.82),.52,.461,20)
		f.paint(TRIM,.32,.6)
		for k in 4: f.ring(Vector3(s*.678,1.27,2.25+k*.159),Z,.48,.038,28,6)
		f.paint(ICE,.28,.12,1.7)
		f.box(Vector3(s*.487,1.29,-2.75),Vector3(.34,.061,.132),Basis(Y,s*-.43))
		f.paint(finish,.33,.39)
		f.box(Vector3(s*.78,2.085,2.1),Vector3(.113,1.16,.91),Basis(X,.44))
		f.paint(AMBER,.3,.12,2.3,F.BLINK)
		f.box(Vector3(s*.78,2.66,2.262),Vector3(.119,.081,.42))
		f.paint(DARK,.33,.4)
		for j in 8: f.box(Vector3(s*.397,2.126,.97+j*.12),Vector3(.53,.086,.066),Basis(X,.13))
		f.paint(ICE,.27,.16,1.8)
		f.box(Vector3(s*1.03,1.39,-.79),Vector3(.043,.045,1.1))
	f.paint(DARK,.4,.48)
	f.box(Vector3(0,1.57,2.756),Vector3(.743,.588,.152))
	f.paint(AMBER,.29,.2,1.68)
	for j in 4: f.box(Vector3(0,1.395+j*.115,2.855),Vector3(.56,.052,.048))
	return f

static func _duct(f:F,p:Vector3,finish:Color):
	# Fixed intake, lined throat, flared nozzle and load-bearing motor cradle.
	f.paint(DARK,.41,.61)
	f.turned(p,[Vector2(.956,-.438),Vector2(1.02,-.422),Vector2(1.082,-.294),
		Vector2(1.116,-.224),Vector2(1.136,.152),Vector2(1.107,.192)],48)
	f.paint(STEEL,.32,.64)
	f.turned(p,[Vector2(.956,-.438),Vector2(.926,-.4),Vector2(.964,.104),Vector2(.966,.204)],48,Basis.IDENTITY,true)
	f.paint(TRIM,.29,.73)
	f.ring(p-Y*.416,Y,.961,.023,48,6)
	f.ring(p-Y*.223,Y,1.113,.019,48,6)
	f.ring(p+Y*.228,Y,1.004,.033,48,8)
	f.paint(finish,.32,.37)
	f.turned(p,[Vector2(1.128,.094),Vector2(1.148,.12),Vector2(1.148,.193),
		Vector2(1.131,.232),Vector2(1.107,.245),Vector2(1.038,.245),Vector2(.98,.239),Vector2(.966,.204)],48)
	f.ring(p-Y*.27,Y,1.095,.021,48,6)
	f.paint(ICE,.34,.12,1.11)
	f.ring(p-Y*.392,Y,1.04,.014,48,6)
	f.paint(STEEL,.39,.65)
	f.rod(p-Y*.39,p-Y*.02,.164,.261,28)
	for j in 6:
		var b:=Basis(Y,TAU*j/6.)
		f.bevel(p+b.x*.573-Y*.186,Vector3(.821,.162,.071),b*Basis(X,.22),.013)
	for j in 12:
		var b:=Basis(Y,TAU*(j+.5)/12.)
		var bolt:=p+b.x*1.074+Y*.244
		f.paint(DARK,.44,.46)
		f.rod(bolt,bolt+Y*.005,.026,.025,10)
		if j%2==0:
			f.box(p+b.x*1.087+Y*.245,Vector3(.103,.004,.009),b)
			f.bevel(p+b.x*1.126-Y*.059,Vector3(.036,.306,.083),b,.009)
		f.paint(TRIM,.31,.73)
		f.rod(bolt+Y*.005,bolt+Y*.012,.016,.016,6)
		f.ring(p-Y*.071,Y,1.131,.009,5,5,TAU*j/12.,TAU*(j+.95)/12.)

static func pads(parent:Node3D,spots:Array):
	var f:=F.new()
	f.paint(DARK,.4,.45)
	f.rod(Vector3.ZERO,Y*.047,5.2,5.14,48)
	f.paint(STEEL,.36,.61)
	f.rod(Y*.047,Y*.062,4.8,4.8,48)
	f.paint(ICE,.28,.1,1.57)
	f.ring(Y*.07,Y,4.86,.053,64,6)
	f.paint(TRIM,.39,.37)
	f.ring(Y*.07,Y,3.98,.033,64,6)
	# Anchor slots, inspection seams and recessed approach lights. No
	# fitting on the touchdown disc rises above the skids' contact plane.
	for j in 12:
		var b:=Basis(Y,TAU*(j+.5)/12.)
		f.paint(DARK,.5,.38)
		f.box(b*Vector3(2.477,.064,0),Vector3(2.743,.004,.021),b)
		f.bevel(b*Vector3(3.377,.069,0),Vector3(.251,.011,.665),b)
		f.paint(TRIM,.33,.66)
		for s in [-1.,1.]:
			var stud:=b*Vector3(3.377,.074,.254*s)
			f.rod(stud,stud+Y*.009,.041,-1.,6)
		f.paint(AMBER,.29,.13,.92)
		f.box(b*Vector3(3.377,.075,0),Vector3(.098,.006,.317),b)
	f.paint(DARK,.39,.42)
	f.ring(Y*.064,Y,1.094,.012,48,5)
	for i in 24:
		var b:=Basis(Y,TAU*i/24.)
		f.paint(ORANGE if i%3 else AMBER,.4,.2,1.35 if i%3==0 else 0.)
		f.box(b*Vector3(4.43,.083,0),Vector3(.52,.035,.162),b)
	for s in [-1.,1.]:
		f.paint(AMBER,.32,.18,1.46)
		for i in 4:
			f.box(Vector3(s*.53,.083,-3.66+i*.475),Vector3(1.145,.028,.132),Basis(Y,-s*.44))
	var batch:=[]
	for pos in spots: batch.append(Transform3D(Basis.IDENTITY,pos))
	F.many(parent,"ShuttlePads",f.mesh(),W.lit([]),batch,[],370.)

static func guidance(parent:Node3D) -> Node3D:
	var f:=F.new()
	for i in 12:
		f.paint(ICE if i%3 else AMBER,.3,.1,1.36)
		f.ring(Vector3.ZERO,Z,18.,.087,9,5,i*PI/6.,(i+.72)*PI/6.)
		var b:=Basis(Z,i*PI/6.)
		f.box(b*Vector3(17.34,0,0),Vector3(1.35,.095,.11),b)
		f.ring(Vector3.ZERO,Y,18.,.045,7,5,i*PI/6.,(i+.65)*PI/6.)
	var gate:=f.place(parent,"CalibrationVolume",W.lit([]),590.)
	gate.visible=false
	return gate

static func kiosk(parent:Node3D,pos:Vector3,yaw:float,title:String,caption:String) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.name="FlightLink"
	n.position=pos
	n.rotation.y=yaw
	var f:=F.new()
	f.paint(DARK,.3,.5)
	f.bevel(Vector3(0,.565,0),Vector3(1.16,1.13,.47),Basis.IDENTITY,.027)
	f.box(Vector3(0,1.48,0),Vector3(1.6,.979,.43))
	f.paint(TRIM,.35,.46)
	f.box(Vector3(0,1.129,.31),Vector3(1.527,.089,.39),Basis(X,.23))
	for s in [-1.,1.]:
		f.paint(ORANGE,.37,.37)
		f.box(Vector3(s*.687,1.,0),Vector3(.163,1.99,.515))
		f.paint(ICE,.32,.1,2.)
		f.box(Vector3(s*.69,.783,.27),Vector3(.044,1.27,.04))
		f.paint(STEEL,.4,.5)
		f.rod(Vector3(s*.694,1.953,0),Vector3(s*.694,2.631,0),.044)
	preload("res://scripts/prop_print.gd").display(f,6,Vector3(0,1.55,.224),1.19,.71)
	# Follow the original shelf angle. One bank of recessed switches, a track
	# ball and the nav dial, all in the terminal's existing mesh.
	f.at=Transform3D(Basis(X,.23-PI*.5),Vector3(0,1.129,.31))
	f.paint(DARK,.45,.24)
	f.bevel(Vector3(0,.016,.047),Vector3(1.119,.302,.023))
	for i in 3:
		for j in 8:
			var key:=Vector3((j-3.5)*.081,.094-i*.085,.064)
			f.paint(STEEL if j%4 else TRIM,.46,.25)
			f.bevel(key,Vector3(.068,.069,.027),Basis(X,.104))
			f.paint(ORANGE if j%4==0 else DARK,.52,.08)
			f.box(key+Y*.014+Z*.016,Vector3(.034,.01,.004))
	preload("res://scripts/service_hardware.gd").dial(f,Vector3(-.44,0,.055),.075,AMBER,-.77)
	f.paint(TRIM,.24,.74)
	f.ring(Vector3(.443,0,.064),Z,.079,.012,24,6)
	f.paint(Color("36819b"),.15,.1)
	f.ball(Vector3(.443,0,.051),Vector3.ONE*.073,18,10)
	f.at=Transform3D.IDENTITY
	f.paint(STEEL,.34,.51)
	for s in [-1.,1.]:
		f.bevel(Vector3(s*.597,1.575,.234),Vector3(.03,.695,.034))
	f.bevel(Vector3(0,1.914,.234),Vector3(1.22,.027,.034))
	f.paint(DARK,.51,.21)
	f.bevel(Vector3(0,.832,.251),Vector3(.816,.165,.039))
	f.paint(AMBER,.3,.17,.65)
	f.box(Vector3(-.17,.821,.273),Vector3(.358,.015,.015))
	f.paint(TRIM,.37,.52)
	for j in 5:f.box(Vector3(.127+.047*j,.83,.275),Vector3(.019,.087,.015),Basis(Z,-.35))
	f.paint(DARK,.35,.49)
	f.box(Vector3(0,2.778,0),Vector3(3.87,.8,.183))
	f.paint(AMBER,.3,.2,2.)
	f.box(Vector3(0,3.178,0),Vector3(3.92,.037,.18))
	f.paint(TRIM,.36,.49)
	for j in 8: f.box(Vector3(0,.242+j*.08,.253),Vector3(.859,.043,.053))
	# The back faces arriving pilots on the long berth. Keep the service
	# cover and heat sink inside the existing base collider.
	f.paint(STEEL,.43,.58)
	f.bevel(Vector3(0,.56,-.245),Vector3(1.036,.915,.052))
	f.paint(DARK,.53,.4)
	f.box(Vector3(0,1.54,-.221),Vector3(1.28,.72,.047))
	for s in [-1.,1.]:
		f.paint(TRIM,.34,.62)
		f.box(Vector3(s*.466,.586,-.28),Vector3(.035,.751,.032))
		for j in 7:
			f.box(Vector3(s*.315,1.314+.071*j,-.258),Vector3(.539,.022,.052),Basis(X,-.35))
		f.paint(DARK,.55,.23)
		for y in [.185,.943]:
			f.rod(Vector3(.36*s,y,-.269),Vector3(.36*s,y,-.288),.027,-1.,6)
	f.paint(DARK,.55,.28)
	f.bevel(Vector3(0,.634,-.271),Vector3(.619,.196,.042))
	f.paint(AMBER,.4,.08,1.42)
	f.box(Vector3(0,.634,-.294),Vector3(.468,.033,.018))
	f.paint(ICE,.35,.08,1.7)
	f.box(Vector3(0,1.923,-.222),Vector3(1.09,.041,.039))
	f.place(n,"ServicePanel",W.lit([[Vector3(0,2.,2.),4.,ICE,1.2],[Vector3(0,1.86,-1.),2.75,ICE,1.25]]),125.)
	for a in [0.,180.]:
		sign_at(n,title,Vector3(0,2.877,.105 if a==0. else -.105),.316,ICE,a,121.)
		sign_at(n,caption,Vector3(0,2.568,.105 if a==0. else -.105),.155,WHITE,a,84.)
	Kit.col_box(n,Vector3(1.61,2.,.64),Vector3(0,1.,.05))
	return n
