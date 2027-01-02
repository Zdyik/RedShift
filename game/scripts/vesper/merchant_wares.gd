extends RefCounted
## Small merchandise lives on one shared near/far surface per shop type.
## Axes are local to the cabinet, in metres. Glass faces the street (+Z).
const F=preload("res://scripts/relay_forge.gd")
const Stock=preload("res://scripts/vesper/nursery_stock.gd")
const Details=preload("res://scripts/vesper/street_details.gd")
const Avenue=preload("res://scripts/vesper/avenue.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DARK=Color("1a1b1d")
const BRASS=Color("b78751")
const METAL=Color("a0998c")
const CASE=Color("69432c")
const PLATE=1
const WOOD=2
const HIDE=3
const KNURL=4
const GLASS=5
const GRILLE=6
const SCALE=7
const CORD=8
const RIM=9
const CHROME=10
const LOCK=11
const MAT=12
const KICK=13
const SCREEN=14
const FELT=15
static var _finish:ShaderMaterial
var f:=F.new()
var coarse:=false

static func finish()->ShaderMaterial:
	if not _finish:
		_finish=ShaderMaterial.new()
		_finish.shader=preload("res://shaders/vesper/merchant_wares.gdshader")
		Avenue.bind_wear(_finish)
		_finish.set_shader_parameter("walnut",preload("res://assets/vesper/mahogany.png"))
		_finish.set_shader_parameter("leather",preload("res://assets/vesper/graincalf.png"))
		_finish.set_shader_parameter("soil",preload("res://assets/vesper/compost.png"))
	return _finish

func mesh(branch:Callable)->Array:
	branch.call()
	var count:=f._idx.size()
	coarse=true
	branch.call()
	var far:=f._idx.slice(count)
	f._idx.resize(count)
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{.013:far},F.FORM)
	return [result,finish()]

func _paint(ink:Color,rough:float,metal:float,tag:=PLATE):
	f.paint(ink,rough,metal,0.,tag)

func _turn(p:Vector3,axis:Vector3,mm:Array,steps:=28):
	var profile:=[]
	for j in range(0,mm.size(),2):profile.append(Vector2(mm[j],mm[j+1])*.001)
	f.turned(p,profile,mini(steps,12) if coarse else steps,Basis(Quaternion(Y,axis)))

func _disc(p:Vector3,axis:Vector3,r:float,depth:float,n:=26):
	f.rod(p,p+axis*depth,r,-1.,mini(n,12) if coarse else n)

func _stud(p:Vector3,axis:Vector3,r:float,a:float):
	if coarse:return
	_paint(DARK,.53,.21)
	_disc(p-axis*.0008,axis,r*1.26,.0015,12)
	_paint(METAL,.35,.73)
	_disc(p+axis*.0007,axis,r,.0015,12)
	_paint(DARK,.67,.07)
	f.box(p+axis*.0023,Vector3(r*1.51,.00044,.29*r),Basis(Quaternion(Y,axis))*Basis(Y,a))

func _dial(p:Vector3,axis:Vector3,r:float,depth:float,ink:Color):
	_paint(DARK,.46,.31)
	_disc(p,axis,r*1.09,depth*.24)
	_paint(ink,.34,.72,KNURL)
	_disc(p+axis*depth*.24,axis,r,depth*.76,32)
	_paint(ink.darkened(.06),.31,.75)
	_disc(p+axis*depth,axis,r*.86,.002)
	if not coarse:
		_paint(ink.darkened(.31),.37,.6)
		f.ring(p+axis*(depth+.002),axis,r*.67,.00087,28,4)

func shelf(flowers:bool):
	f.at=Transform3D.IDENTITY
	_paint(CASE,.47,.01,WOOD)
	f.soft_box(Vector3(0,.383,.246),Vector3(3.32,.531,.38),.012)
	for j in 13:
		var x:=(j-6)*.256
		_paint(CASE.darkened(.037*(j%5)),.53,.0,WOOD)
		f.bevel(Vector3(x,1.743,.118),Vector3(.252,2.245,.029),Basis.IDENTITY,.003)
	# Folded brass channels under each timber shelf protect the apertures.
	for row in 3:
		var y:=.71+row*.641
		_paint(CASE,.47,.04,WOOD)
		f.soft_box(Vector3(0,y-.025,.314),Vector3(3.31,.048,.373),.007)
		_paint(Color("865f37"),.44,.65)
		f.bevel(Vector3(0,y-.022,.502),Vector3(3.32,.031,.012),Basis.IDENTITY,.005)
		var columns:=6 if flowers and row==1 else 5
		for i in columns:
			var p:=Vector3((i-(columns-1)*.5)*3.17/columns,y-.001,.294)
			var k:=row*(6 if flowers else 5)+i
			if flowers:
				p+=X*.045*sin(k*3.52)+Z*.013*cos(k*4.27)
				Stock.grow(f,p,k,coarse)
			else:
				var frame:=Basis(Y,.113*sin(k*2.812))
				f.at=Transform3D(frame,p)
				_paint(Color("654233") if k%2==0 else Color("353832"),.88,.01,FELT)
				f.soft_box(Y*.008+Z*.031,Vector3(.453,.016,.299),.006)
				f.at.origin+=Y*.016
				if k==7 or k==3 or k==11:_phones(k)
				elif k==1 or k==13:_deck()
				elif k==10 or k==4:_receiver()
				else:_rangefinder(k)
				f.at=Transform3D.IDENTITY
		if not coarse:
			for j in 7:_stud(Vector3((j-3)*.525,y-.022,.508),Z,.005,1.93*j+row)

func _rangefinder(k:int):
	var cap:=METAL if k%3!=0 else Color("4b4844")
	var hide:Color=[Color("412821"),Color("19312e"),Color("242322")][k%3]
	_paint(hide,.53,.08,HIDE)
	f.soft_box(Y*.119,Vector3(.367,.205,.174),.042)
	f.soft_box(Vector3(.13,.12,.054),Vector3(.089,.174,.094),.032)
	_paint(cap,.32,.73)
	f.soft_box(Y*.014,Vector3(.369,.028,.173),.013)
	f.soft_box(Y*.221,Vector3(.372,.057,.177),.021)
	_paint(DARK,.5,.32)
	f.soft_box(Y*.193,Vector3(.366,.004,.171),.0016)
	f.bevel(Vector3(-.099,.251,-.004),Vector3(.061,.012,.071),Basis.IDENTITY,.003)
	var viewer:=Vector3(.099,.22,.088)
	_paint(Color("403e37"),.48,.54)
	f.soft_box(viewer,Vector3(.083,.048,.019),.008)
	_paint(Color("253431"),.18,.34,SCREEN)
	f.soft_box(viewer+Z*.009,Vector3(.068,.035,.009),.004)
	_dial(Vector3(.122,.247,-.007),Y,.031,.027,cap)
	_dial(Vector3(.054,.248,.017),Y,.014,.014,BRASS)
	_dial(Vector3(-.14,.248,-.002),Y,.026,.022,cap)
	for s:float in [-1.,1.]:
		var point:=Vector3(.18*s,.176,.009)
		_paint(cap,.32,.77)
		_disc(point,X*s,.012,.014,14)
		if not coarse:
			f.ring(point+X*s*.017,Y,.015,.0028,16,5)
			_stud(Vector3(s*.144,.225,.088),Z,.005,s*1.83)
	# Film advance lever, hot shoe rails and strap guides.
	if not coarse:
		_paint(cap,.31,.67)
		for h:float in [-.024,.024]:
			f.bevel(Vector3(-.095+h,.26,-.006),Vector3(.01,.011,.065),Basis.IDENTITY,.002)
		f.bevel(Vector3(.093,.257,-.051),Vector3(.094,.009,.018),Basis(Y,-.55),.004)
		_paint(DARK,.57,.06)
		f.soft_box(Vector3(.052,.258,-.075),Vector3(.047,.013,.019),.005)
		_paint(Color("533921"),.38,.46)
		f.rod(Vector3(-.136,.139,.084),Vector3(-.136,.139,.096),.015,.013,16)
		_stud(Vector3(-.136,.139,.096),Z,.008,.64)
		for h:float in [-.111,.057]:
			_stud(Vector3(h,.223,.089),Z,.004,h*18.)
	var lens:=Vector3(-.022,.111,.083)
	_paint(DARK,.39,.68)
	_turn(lens,Z,[93,0,94,8,87,12,86,32,81,49,81,107,83,116,82,124,76,125],40)
	_paint(cap,.29,.79)
	_disc(lens+Z*.012,Z,.088,.008,40)
	_paint(Color("363433"),.45,.61,KNURL)
	_disc(lens+Z*.031,Z,.089,.035,44)
	_disc(lens+Z*.081,Z,.084,.017,44)
	if not coarse:
		for j in 38:
			var frame:=Basis(Z,j*TAU/38.)
			var outer:=lens+frame.y*.084+Z*.075
			_paint(BRASS if j%5==0 else METAL,.39,.66)
			f.box(outer,Vector3(.0016,.0019,.009 if j%5==0 else .0045),frame)
		for j in 4:
			_paint(cap if j%2==0 else Color("65513a"),.33,.76)
			f.ring(lens+Z*[.028,.069,.103,.123][j],Z,[.087,.083,.082,.08][j],.0024,40,5)
	_paint(Color("171819"),.61,.18,RIM)
	f.ring(lens+Z*.124,Z,.077,.002,24 if coarse else 44,5)
	# Reverse the normals of the recessed barrel by drawing its inner wall.
	f.turned(lens,[Vector2(.064,.103),Vector2(.077,.125)],12 if coarse else 44,Basis(X,PI*.5),true)
	_paint(Color("101717"),.13,.28,GLASS)
	f.pivot=Vector2((f.at*lens).x,(f.at*lens).y)
	_turn(lens,Z,[66,104,59,108,44,112,26,115,.11,116],40)
	f.pivot=Vector2.INF

func _receiver():
	_paint(Color("674029"),.43,.11,WOOD)
	f.soft_box(Y*.131,Vector3(.392,.249,.203),.041)
	_paint(DARK,.51,.08,HIDE)
	f.soft_box(Vector3(0,.13,.089),Vector3(.352,.211,.043),.018)
	_paint(BRASS,.38,.65)
	f.soft_box(Vector3(-.035,.111,.111),Vector3(.247,.138,.015),.007)
	_paint(Color("967044"),.62,.23,GRILLE)
	f.soft_box(Vector3(-.035,.111,.118),Vector3(.236,.127,.01),.004)
	_paint(Color("b18152"),.24,.19,SCALE)
	f.soft_box(Vector3(-.035,.206,.111),Vector3(.232,.032,.006),.002)
	_dial(Vector3(.122,.165,.108),Z,.038,.029,METAL)
	_dial(Vector3(.122,.084,.108),Z,.024,.026,BRASS)
	for s:float in [-1.,1.]:
		_paint(DARK,.61,.03)
		_disc(Vector3(s*.135,0,0),Y,.02,.014)
		_paint(BRASS,.41,.59)
		_disc(Vector3(s*.188,.196,0),X*s,.021,.014)
	_paint(Color("482a1d"),.59,.06,HIDE)
	Details.bend(f,Vector3(-.201,.196,0),Vector3(-.207,.398,0),Vector3(.202,.361,0),Vector3(.201,.196,0),.013,10 if coarse else 22,7)

func _deck():
	var shell:=f.at
	f.at*=Transform3D(Basis(X,-.34),Vector3(0,.048,.018))
	_paint(CASE,.41,.0,WOOD)
	f.soft_box(Vector3(0,.134,0.),Vector3(.418,.291,.113),.024)
	_paint(Color("604d39"),.45,.55)
	f.soft_box(Vector3(0,.145,.057),Vector3(.386,.25,.016),.008)
	for s:float in [-1.,1.]:
		var hub:=Vector3(s*.09,.175,.065)
		_paint(Color("362019"),.53,.11)
		_disc(hub,Z,.075 if s>0. else .055,.022)
		_paint(Color("736f68"),.38,.74)
		if coarse:_disc(hub+Z*.022,Z,.081,.006)
		else:_spool(hub+Z*.022)
		_dial(hub+Z*.028,Z,.02,.01,METAL)
		_dial(Vector3(s*.092,.066,.067),Z,.014,.019,BRASS)
		if not coarse:
			_stud(Vector3(.177*s,.248,.066),Z,.005,s)
			_stud(Vector3(.177*s,.035,.066),Z,.005,2.7*s)
			_paint(Color("221911"),.47,.03)
			f.box(Vector3(s*.123,.117,.079),Vector3(.003,.128,.012),Basis(Z,-s*.48))
	_paint(DARK,.48,.21)
	f.bevel(Vector3(0,.072,.083),Vector3(.118,.037,.047),Basis.IDENTITY,.008)
	f.bevel(Vector3(0,.028,.075),Vector3(.21,.032,.029),Basis.IDENTITY,.004)
	for j in 6:
		_paint(Color("bcad89").darkened(.034*j),.47,.06)
		f.bevel(Vector3((j-2.5)*.032,.031,.092),Vector3(.029,.023,.032),Basis(X,-.12),.003)
	f.at=shell
	_paint(CASE,.51,.01,WOOD)
	f.bevel(Vector3(0,.018,-.011),Vector3(.416,.036,.221),Basis.IDENTITY,.008)
	_paint(Color("4c3022"),.64,.06,CORD)
	Details.bend(f,Vector3(-.137,.025,.093),Vector3(-.121,.017,.195),Vector3(.126,.016,.182),Vector3(.137,.026,.093),.009,16,6)

func _spool(hub:Vector3):
	# Five annular sectors. Connect each boundary to a circular cut-out
	# and roll its inside wall back to the tape instead of painting a dot.
	var axis:=TAU/5.
	for i in 5:
		var k:=f._pos.size()
		var theta:=i*axis
		var middle:=Basis(Z,theta).x*.048
		for j in 21:
			var a:=theta+axis*(-.5+clampf(j/6.,.0,1.)-clampf((j-10)/6.,.0,1.))
			var r:=.081-.066*(clampf((j-6)/4.,.0,1.)-clampf((j-16)/4.,.0,1.))
			var d:=Basis(Z,theta+TAU*(j-3)/20.).x
			var dir:=Basis(Z,a).x
			f._v(hub+dir*r+Z*.005,Z,Vector2.ZERO,Vector2.ONE)
			f._v(hub+middle+d*.018+Z*.005,Z,Vector2.ZERO,Vector2.ONE)
			if j:
				var n:=k+2*j-2
				f._idx.append_array(PackedInt32Array([n,n+1,n+2,n+1,n+3,n+2]))
		_paint(Color("665b4e"),.4,.6)
		f.turned(hub+middle,[Vector2(.018,0.),Vector2(.018,.005)],20,Basis(X,PI*.5),true)
		_paint(Color("736f68"),.38,.74)
	f.rod(hub,hub+Z*.005,.081,-1.,30,false)
	f.ring(hub+Z*.005,Z,.08,.0018,30,5)
	f.ring(hub+Z*.005,Z,.024,.0018,24,5)

func _phones(k:int):
	var pad:=Color("54272b") if k==7 else (Color("52361f") if k==3 else Color("192a2c"))
	_paint(CASE,.38,.02,WOOD)
	f.soft_box(Y*.015,Vector3(.295,.03,.214),.014)
	f.soft_box(Y*.205,Vector3(.032,.349,.046),.014)
	f.soft_box(Y*.37,Vector3(.097,.043,.083),.018)
	# Leather follows an oval arch and compresses at the sliding yokes.
	_paint(METAL,.31,.76)
	var steps:=10 if coarse else 26
	for side:float in [-1.,1.]:
		var top:=Vector3(side*.16,.252,0)
		var end:=Y*.412
		Details.bend(f,top,top+Y*.097,end+X*.119*side,end,.009,steps,7)
		_paint(pad,.53,.04,HIDE)
		var base:=f._pos.size()
		var count:=6 if coarse else 12
		for i in steps+1:
			var theta:=1.208*i/steps
			var point:=Vector3(.163*side*sin(theta),.252+.16*cos(theta),0)
			var outward:=Vector3(sin(theta)*side,cos(theta),0)
			for j in count+1:
				var a:=TAU*j/count
				var normal:=outward*cos(a)+Z*side*sin(a)
				var fold:=.0013*sin(theta*44.)*cos(a)
				f._v(point+outward*cos(a)*(.021+fold)+Z*side*sin(a)*.041,normal,Vector2(theta*.16,a*.029),Vector2.ONE)
				if i and j:
					var n:=base+(i-1)*(count+1)+j-1
					f._idx.append_array(PackedInt32Array([n,n+count+1,n+1,n+1,n+count+1,n+count+2]))
		if not coarse:
			_paint(Color("b48c65"),.69,.04,CORD)
			for j in 26:
				var a:=j*1.194/26.
				var v:=Vector3(sin(a)*side,cos(a),0)
				var point:=Y*.252+v*.165+Z*.04
				f.rod(point,point+Vector3(side*cos(a),-sin(a),0)*.004,.00086,-1.,4)
		var at:=f.at
		var hinge:=Vector3(.15*side,.178,.009)
		_paint(METAL,.31,.75)
		f.rod(top+Y*.057,hinge+X*.005*side,.011,-1.,9)
		_paint(BRASS,.29,.71)
		_disc(top-Y*.011,Y,.017,.073,14)
		_disc(hinge,X*side,.023,.013)
		var rot:=Basis(Z,-.16*side)*Basis(Y,-.28*side)
		f.at=at*Transform3D(rot,hinge-X*side*.058)
		var axis:=X*side
		_paint(pad,.56,.05,HIDE)
		_turn(Vector3.ZERO,axis,[54,-38,65,-43,77,-42,87,-31,90,-17,87,-5,74,4],36)
		_paint(DARK,.8,.09,FELT)
		_disc(-axis*.032,axis,.062,.03)
		_paint(Color("352e28"),.39,.56)
		_turn(Vector3.ZERO,axis,[83,0,87,6,86,22,79,33,69,37],36)
		_paint(BRASS,.36,.71)
		f.ring(axis*.027,axis,.081,.003,16 if coarse else 32,5)
		_paint(Color("6c6257"),.48,.5,GRILLE)
		_turn(Vector3.ZERO,axis,[74,34,67,38,55,43,32,47,.1,49],32)
		_paint(METAL,.33,.76)
		for s:float in [-1.,1.]:
			var stud:=axis*.016+Z*s*.086
			f.rod(stud,stud+Z*s*.009,.013,-1.,14)
			Details.bend(f,stud,stud+Y*.076,axis*.038+Y*.111+Z*s*.046,axis*.068+Y*.082,.006,8,6)
		f.at=at

func sash():
	# Match the fixed pair of glass leaves. The central public door uses
	# a different assembly and keeps its own working locks and tracks.
	for side:float in [-1.,1.]:
		var p:=Vector3(.145*side,1.21,.011)
		_paint(DARK,.63,.06)
		f.bevel(Vector3(side*.036,1.261,.021),Vector3(.036,2.522,.046),Basis.IDENTITY,.006)
		f.bevel(Vector3(side*.5,.019,.055),Vector3(.942,.034,.061),Basis.IDENTITY,.005)
		_paint(Color("275253"),.47,.48,LOCK)
		f.soft_box(Vector3(.116*side,1.26,.048),Vector3(.183,2.52,.077),.013)
		f.soft_box(Vector3(.949*side,1.26,.047),Vector3(.086,2.52,.069),.012)
		f.soft_box(Vector3(.553*side,.211,.04),Vector3(.763,.351,.076),.013)
		_paint(Color("8c8780"),.42,.72,KICK)
		f.soft_box(Vector3(.495*side,.187,.088),Vector3(.914,.301,.014),.005)
		for dx:float in [.077,.503,.875]:
			for h:float in [.062,.312]:
				_stud(Vector3(dx*side,h,.095),Z,.008,dx*4.+side*h*9.)
		for sign_y:float in [-1.,1.]:
			var shoe:=Vector3(.978*side,1.248+sign_y*1.095,.099)
			_paint(METAL,.41,.67,KICK)
			f.soft_box(shoe-X*side*.042,Vector3(.143,.133,.044),.012)
			_disc(shoe-Y*.076,Y,.034,.152,24)
			_paint(BRASS,.32,.73)
			_disc(shoe-Y*.136,Y,.025,.06)
			_disc(shoe+Y*.076,Y,.026,.054)
			for y:float in [-.041,.041]:_stud(shoe-X*side*.08+Y*y+Z*.022,Z,.008,y*16.)
			var foot:=p+Y*(sign_y*.263)+Z*.076
			_paint(DARK,.6,.07)
			_disc(foot-Z*.004,Z,.06,.008)
			_paint(METAL,.39,.75,CHROME)
			_turn(foot,Z,[58,4,57,11,54,15,36,18,27,24,26,31],32)
			for dx:float in [-.041,.041]:_stud(foot+X*dx+Z*.016,Z,.005,side*sign_y*.76)
			_paint(METAL,.33,.72,CHROME)
			Details.bend(f,foot+Z*.029,foot+Z*.099,foot+Z*.128,foot+Z*.128-Y*.066*sign_y,.022,6 if coarse else 15,10 if coarse else 22)
		_paint(METAL,.29,.77,CHROME)
		f.rod(p+Z*.204-Y*.197,p+Z*.204+Y*.197,.022,-1.,12 if coarse else 22,false)
		var pin:=Vector3(.978*side,.0,.099)
		_paint(METAL,.42,.72,KICK)
		_turn(pin,Y,[75,0,73,6,68,9,43,10,37,13,32,17,25,18],28)
		for dx:float in [-.054,.054]:_stud(pin+Y*.01+X*dx,Y,.007,side*1.91)
		if not coarse:
			for y:float in [.421,2.09]:
				_stud(Vector3(.113*side,y,.087),Z,.009,y)
		if side<0.:continue
		var lock:=Vector3(.148*side,.798,.087)
		_paint(DARK,.47,.13)
		_disc(lock,Z,.048,.008)
		_paint(BRASS,.39,.71)
		_turn(lock,Z,[44,7,44,12,41,16,29,17,28,15,27,12],30)
		_disc(lock+Z*.008,Z,.026,.012)
		_paint(Color("503620"),.43,.68)
		f.ring(lock+Z*.02,Z,.023,.0019,28,5)
		_paint(Color("a07239"),.37,.69)
		_disc(lock+Z*.02,Z,.021,.003)
		_paint(Color("211b16"),.66,.06)
		f.soft_box(lock+Z*.0233,Vector3(.009,.034,.002),.0007)
		for i in 3:
			var p0:=lock+Vector3(.003*(1 if i%2 else -1),.008-i*.008,.024)
			_paint(BRASS,.35,.72)
			f.box(p0,Vector3(.005,.003,.001),Basis(Z,.29 if i%2 else -.29))
		for s:float in [-1.,1.]:_stud(lock+X*s*.034+Z*.016,Z,.004,s+.43)
