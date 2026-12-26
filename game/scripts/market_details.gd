extends RefCounted
## Kessari Leaf. All parts share the counter, vessel or drone batch.
## The public face of the tasting counter is -Z, the freight hatch is +Z.
const F=preload("res://scripts/relay_forge.gd")
const Print=preload("res://scripts/prop_print.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("19242b")
const IVORY:=Color("e5d6b5")
const JADE:=Color("22665e")
const COPPER:=Color("c18250")
const METAL:=Color("acb2ab")
const RUBBER:=Color("201e21")
const LIGHT:=Color("ffd087")

static func tea_service(f:F,p:Vector3):
	f.paint(Color("804629"),.49,.04,0.,F.TIMBER)
	f.bevel(p+Y*.014,Vector3(.551,.028,.358),Basis.IDENTITY,.006)
	f.paint(COPPER,.3,.74)
	for side:float in [-1.,1.]:
		f.bevel(p+Z*.167*side+Y*.034,Vector3(.56,.027,.016),Basis.IDENTITY,.003)
		f.bevel(p+X*.272*side+Y*.034,Vector3(.018,.027,.336),Basis.IDENTITY,.003)
	var body:=p+Y*.028+X*.029
	f.paint(RUBBER,.66)
	f.rod(body,body+Y*.009,.085,.088,24)
	f.paint(JADE,.23,.08)
	f.turned(body,[Vector2(.085,.009),Vector2(.092,.011),Vector2(.096,.019),
		Vector2(.139,.047),Vector2(.149,.072),Vector2(.148,.108),Vector2(.133,.139),
		Vector2(.087,.163),Vector2(.084,.176)],32)
	f.paint(COPPER,.27,.72)
	f.ring(body+Y*.173,Y,.083,.006,32,6)
	f.ring(body+Y*.069,Y,.149,.0025,32,4)
	f.paint(IVORY,.28,.03)
	f.turned(body,[Vector2(.083,.174),Vector2(.087,.182),Vector2(.081,.189),
		Vector2(.061,.195),Vector2(.013,.206)],28)
	f.paint(INK,.37,.42)
	f.ball(body+Y*.213,Vector3(.025,.014,.025),14,7)
	# Elevated bail handle with turned pins; the spout has a dark open mouth.
	for s:float in [-1.,1.]:
		var socket:=body+Vector3(.119*s,.137,0)
		f.paint(COPPER,.32,.68)
		f.rod(socket-Y*.024,socket+Y*.035,.019,.016,12)
		f.rod(socket+Y*.026-Z*.023,socket+Y*.026+Z*.023,.009,-1.,10)
	f.ring(body+Y*.165,Z,.119,.009,22,7,PI,TAU)
	f.paint(INK,.53,.08)
	f.ring(body+Y*.165,Z,.119,.013,12,7,PI*1.32,PI*1.68)
	var lip:=body+Vector3(-.241,.184,-.017)
	var direction:=Vector3(-.69,.72,0).normalized()
	f.paint(JADE,.26,.09)
	f.rod(body+Vector3(-.111,.071,-.017),lip,.037,.018,16)
	f.paint(COPPER,.35,.71)
	f.rod(lip-direction*.012,lip+direction*.004,.021,.024,16)
	f.paint(INK,.62,.02)
	f.rod(lip+direction*.004,lip+direction*.005,.018,-1.,16)
	f.paint(IVORY,.33,.07)
	for i in 9:
		var rot:=Basis(Y,PI+(i-4)*.135)
		f.ball(body+rot.z*.149+Y*.095,Vector3(.003,.012,.002),6,4,rot*Basis(Z,.49))

static func scale_and_caddies(f:F,p:Vector3):
	f.paint(INK,.38,.48)
	f.bevel(p+Y*.034,Vector3(.517,.068,.318),Basis.IDENTITY,.011)
	f.paint(METAL,.32,.65)
	f.bevel(p+Y*.065,Vector3(.491,.012,.304),Basis.IDENTITY,.002)
	for j in 2:
		var h:=.197+j*.095
		var c:=p+Vector3((j-.5)*.229,.071,0)
		f.paint(INK,.44,.53)
		f.rod(c,c+Y*.011,.093,-1.,18)
		f.paint(COPPER if j==0 else JADE,.36,.57)
		f.turned(c,[Vector2(.09,.011),Vector2(.099,.022),Vector2(.099,h-.048),
			Vector2(.095,h-.029),Vector2(.081,h-.023)],24)
		f.paint(METAL,.32,.72)
		f.rod(c+Y*(h-.031),c+Y*h,.102,.101,24)
		f.paint(INK,.49,.03)
		f.rod(c+Y*(h-.037),c+Y*(h-.031),.1,-1.,24,false)
		var saved:=f.at
		f.at=saved*Transform3D(Basis(Y,PI+.22-j*.34),c)
		Print.wrap(f,34 if j==0 else 7,Y*.032,.101,.117+j*.029,1.53,-1.,14)
		f.at=saved
	f.paint(LIGHT,.36,.07,.82,F.SCREEN)
	f.panel(p+Vector3(0,.034,-.161),Vector2(.147,.04),Basis(Y,PI))
	for i in 3:
		f.paint(METAL,.35,.73)
		var key:=p+Vector3(.114+i*.041,.034,-.156)
		f.rod(key,key-Z*.011,.013,-1.,10)

static func register(f:F,p:Vector3):
	f.paint(INK,.37,.53)
	f.bevel(p+Y*.017,Vector3(.431,.036,.284),Basis.IDENTITY,.007)
	f.paint(METAL,.32,.66)
	f.rod(p+Y*.035,p+Y*.143,.071,.042,16)
	var turn:=Basis(Y,PI)*Basis(X,-.367)
	var mid:=p+Y*.268
	f.paint(COPPER,.32,.72)
	f.bevel(mid,Vector3(.449,.316,.048),turn,.009)
	f.paint(INK,.41,.16)
	f.bevel(mid+turn.z*.021,Vector3(.437,.302,.018),turn,.003)
	Print.display(f,14,mid+turn*Vector3(-.057,0,.032),.283,.168,turn)
	for i in 12:
		var key:=mid+turn*Vector3(.119+(i%3)*.034,.042-floori(i/3.)*.04,.033)
		f.paint(JADE if i==11 else METAL,.43,.51)
		f.bevel(key,Vector3(.028,.028,.014),turn,.003)
	f.paint(LIGHT,.4,.09,.87)
	f.panel(mid+turn*Vector3(.154,.105,.032),Vector2(.093,.012),turn)

static func brew_seat()->Mesh:
	var f:=F.new()
	f.paint(INK,.4,.52)
	f.rod(-Y*.015,Y*.004,.168,.157,24)
	f.paint(COPPER,.32,.71)
	f.rod(Y*.004,Y*.012,.093,.089,20)
	for i in 8:
		var axis:=Basis(Y,TAU*i/8.)
		f.box(axis.z*.147+Y*.004,Vector3(.029,.011,.017),axis)
	f.paint(JADE,.21,.23)
	f.rod(Y*.012,Y*.015,.071,-1.,20)
	return f.mesh()

static func brewer()->Mesh:
	var f:=F.new()
	for s:float in [-1.,1.]:
		f.paint(INK,.37,.42)
		f.rod(Y*s*1.419,Y*s*1.481,.352,.374,28,false)
		f.paint(COPPER,.31,.58)
		f.rod(Y*s*1.42,Y*s*1.435,.363,-1.,28,false)
		var mast:=X*s*.332
		f.paint(METAL,.37,.64)
		f.rod(mast-Y*1.45,mast+Y*1.45,.026,-1.,9)
		for i in 7:
			var mount:=mast+Y*(i-3)*.424
			f.rod(mount-Y*.023,mount+Y*.023,.038,-1.,9)
	f.paint(INK,.39,.37)
	f.bevel(Vector3(0,-.393,-.334),Vector3(.202,.374,.078))
	Print.display(f,0,Vector3(0,-.406,-.375),.164,.089,Basis(Y,PI))
	Print.face(f,34,Vector3(0,-.278,-.375),.098,.105,Basis(Y,PI))
	for i in 3:
		var key:=Vector3((i-1)*.053,-.528,-.372)
		f.paint(METAL,.34,.66)
		f.rod(key,key-Z*.022,.017,-1.,9)
	f.paint(IVORY,.51,.14)
	for i in 19:
		var marker:=Vector3(-.131,-1.06+.115*i,-.314)
		f.box(marker,Vector3(.059 if i%3==0 else .034,.008,.011),Basis(Y,.397))
	return f.mesh()

static func pod_badges(f:F):
	for s:float in [-1.,1.]:
		var label:=Vector3(-.157,0,s*.313)
		f.paint(IVORY,.51,.08)
		f.bevel(label,Vector3(.13,.117,.017),Basis.IDENTITY,.003)
		f.paint(INK,.55,.06)
		for j in 12:
			f.box(label+Vector3((j-5.5)*.009,.011,s*.009),Vector3(.003+.002*(j%3),.064,.003))
		f.box(label+Vector3(0,-.037,s*.009),Vector3(.082,.009,.003))
		var point:=X*.157+Z*s*.306
		f.paint(INK,.41,.43)
		f.bevel(point,Vector3(.117,.211,.041),Basis.IDENTITY,.007)
		f.paint(METAL,.32,.69)
		for j in 5:f.box(point+Vector3(0,(j-2)*.037,s*.023),Vector3(.093,.012,.013))
	for side:float in [-1.,1.]:
		var p:=X*.153*side
		f.paint(INK,.4,.53)
		for t:float in [-1.,1.]:
			f.rod(p+Z*t*.056+Y*.291,p+Z*t*.056+Y*.336,.011,-1.,8)
		f.paint(METAL,.34,.72)
		f.rod(p-Z*.063+Y*.336,p+Z*.063+Y*.336,.012,-1.,9)

static func sensors()->Mesh:
	var f:=F.new()
	var camera:=Vector3(0,.496,.357)
	f.paint(INK,.34,.53)
	f.rod(camera,camera+Z*.087,.131,.114,24)
	f.paint(METAL,.29,.72)
	f.ring(camera+Z*.093,Z,.098,.012,24,6)
	f.paint(INK,.14,.12)
	f.rod(camera+Z*.087,camera+Z*.101,.087,.083,22)
	f.paint(Color("ff6936"),.24,.13,1.16)
	f.ring(camera+Z*.102,Z,.069,.007,22,5)
	f.paint(Color("327392"),.13,.38)
	f.ball(camera+Z*.101,Vector3(.052,.052,.023),16,7)
	for i in 6:
		var turn:=Basis(Y,TAU*(i+.5)/6.)
		f.paint(INK,.36,.62)
		f.bevel(turn*Vector3(0,.535,.419),Vector3(.079,.065,.199),turn,.009)
		f.paint(METAL,.36,.67)
		var peg:=turn*Vector3(0,.56,.463)
		f.rod(peg,peg+Y*.018,.021,-1.,7)
	return f.mesh()
