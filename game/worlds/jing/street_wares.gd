extends RefCounted
## Detail meshes share the street shader. Coordinates are metres relative to
## the counter top, the bottom of a basket or a shop's existing prop anchor.
const Forge = preload("res://scripts/relay_forge.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BAMBOO := Color("c99351")
const SHADE := Color("735030")
const LACQUER := Color("632a20")
const TEAL := Color("629184")
const PORCELAIN := Color("d0d9cf")
const INDIGO := Color("224364")
const BRASS := Color("ae7946")
const ROPE := Color("ac8f65")
const IRON := Color("504944")

static func _line(f: Forge,p: Vector3,rad: float,thick:float,c: Color,n := 16) -> void:
	f.paint(c,.31,.05)
	f.ring(p,Y,rad,thick,n,4)

static func _join(f: Forge,base: int,n: int) -> void:
	for i in n:
		var k := base+i
		f._idx.append_array(PackedInt32Array([k,k+1,k+n+1,k+1,k+n+2,k+n+1]))

# Each profile follows the outside from the cut foot to the lip and then
# descends into the throat. Preserve the brush pattern through neck changes.
static func vase(f: Forge,p: Vector3,h: float,c: Color,form: int) -> void:
	const N := 36
	var profile := [Vector2(.138,0),Vector2(.145,.009),Vector2(.145,.042),Vector2(.132,.048)]
	match form:
		0: # High shoulders, a short neck and a narrow mouth
			profile.append_array([Vector2(.16,.09),Vector2(.18,.24),Vector2(.205,.39),
				Vector2(.266,.595),Vector2(.275,.66),Vector2(.263,.73),Vector2(.236,.772),
				Vector2(.184,.81),Vector2(.098,.85),Vector2(.075,.885),Vector2(.071,.942)])
		1: # Pear body and trumpet lip
			profile.append_array([Vector2(.175,.064),Vector2(.217,.112),Vector2(.25,.201),
				Vector2(.257,.296),Vector2(.232,.405),Vector2(.181,.51),Vector2(.106,.64),
				Vector2(.079,.722),Vector2(.076,.821),Vector2(.087,.89),Vector2(.114,.949)])
		_:
			profile.append_array([Vector2(.199,.087),Vector2(.258,.154),Vector2(.294,.25),
				Vector2(.301,.355),Vector2(.276,.46),Vector2(.227,.543),Vector2(.142,.602),
				Vector2(.082,.658),Vector2(.068,.716),Vector2(.066,.89),Vector2(.079,.952)])
	var mouth: float = [.098,.145,.09][form]
	profile.append_array([Vector2(mouth,.981),Vector2(mouth+.003,.992),Vector2(mouth,.999),
		Vector2(mouth-.015,1.),Vector2(mouth-.02,.987),Vector2(.056,.925),Vector2(.051,.84)])
	var start := f._pos.size()
	for i in profile.size(): profile[i] *= h
	f.paint(c,.19,.0,0.,22)
	f.turned(p,profile,N)
	for i in range(start,f._pos.size()):
		var row := (i-start)/(N+1)
		f._uv[i] = Vector2(float((i-start)%(N+1))/N,profile[row].y/h)
		if row >= profile.size()-3: f._col[i] = c.darkened(.42+.21*(row-profile.size()+3))
	f.paint(Color("201913"),.7)
	f.rod(p+Y*(h*.842),p+Y*(h*.848),h*.052,h*.052,16)
	_line(f,p+Y*(h*.989),h*(mouth+.003),h*.004,Color("937345"),N)

# Model porcelain with a shadowed foot, rolled edge and a real interior.
static func _cup(f: Forge,p: Vector3,c: Color,full: bool) -> void:
	f.paint(c,.24,0.,0.,16)
	f.turned(p,[Vector2(.034,0),Vector2(.035,.011),Vector2(.051,.024),
		Vector2(.066,.067),Vector2(.065,.076),Vector2(.06,.076),
		Vector2(.047,.03),Vector2(.033,.02),Vector2(0,.02)],24)
	_line(f,p+Y*.068,.0662,.0023,INDIGO,24)
	if full:
		f.paint(Color("71351a"),.065,0.,0.,20)
		f.turned(p,[Vector2(.056,.058),Vector2(.056,.063),Vector2(.052,.061),Vector2(0,.061)],24)

static func _plate(f: Forge,p: Vector3,r: float,c: Color) -> void:
	f.paint(c,.27,0.,0.,16)
	f.turned(p,[Vector2(.53,.0)*r,Vector2(.57,.07)*r,Vector2(.91,.163)*r,
		Vector2(1.,.239)*r,Vector2(.965,.253)*r,Vector2(.84,.18)*r,
		Vector2(.58,.12)*r,Vector2(.0,.106)*r],28)
	_line(f,p+Y*.218*r,.9*r,.0024,INDIGO,28)

static func teapot(f: Forge,p: Vector3,angle: float,c: Color) -> void:
	var axis := Basis(Y,angle)
	var spout := axis.x
	f.paint(c,.285,0.,0.,16)
	f.turned(p,[Vector2(.077,.0),Vector2(.08,.014),Vector2(.091,.021),Vector2(.118,.035),
		Vector2(.134,.061),Vector2(.139,.086),Vector2(.137,.113),
		Vector2(.128,.135),Vector2(.117,.155),Vector2(.102,.169),Vector2(.077,.182),
		Vector2(.074,.187),Vector2(.074,.196),Vector2(.068,.198),
		Vector2(.078,.202),Vector2(.078,.208),Vector2(.047,.224),Vector2(.0,.231)],36)
	f.paint(c,.23,0.,0.,23)
	f.rod(p+Y*.222,p+Y*.24,.013,.016,10)
	f.ball(p+Y*.244,Vector3(.025,.014,.025),12,5)
	var base := f._pos.size()
	var end := Vector3.ZERO
	var tangent := Vector3.ZERO
	for i in 13:
		var t := i/12.
		end = p+spout*(.105+.15*t)+Y*(.081+.116*t*t*(2.55-1.55*t))
		tangent = (spout*.15+Y*(.116*t*(5.1-4.65*t))).normalized()
		var radius := .020+.032*pow(1.-t,2.)+.003*smoothstep(.83,1.,t)
		for j in 17:
			var a := TAU*j/16.
			var side := axis.z*cos(a)+axis.z.cross(tangent)*sin(a)
			f._v(end+side*radius,(side+tangent*(1.-t)*.28).normalized(),Vector2(a*radius,t*.18),Vector2.ONE)
		if i>0: _join(f,base+(i-1)*17,16)
	f.ring(end,tangent,.019,.004,16,6)
	f.ring(p-spout*.139+Y*.12,axis.z,.088,.014,32,12)
	f.paint(Color("281611"),.55)
	f.rod(end-tangent*.012,end-tangent*.004,.019,.018,16)
	_line(f,p+Y*.198,.078,.0033,BRASS,21)
	_line(f,p+Y*.036,.119,.0024,INDIGO,21)

static func tea(f: Forge,p: Vector3) -> void:
	f.paint(LACQUER,.42)
	f.bevel(p+Y*.019,Vector3(.813,.038,.617),Basis.IDENTITY,.01)
	for s in [-1.,1.]:
		f.box(p+Z*s*.302+Y*.041,Vector3(.813,.044,.016))
		f.box(p+X*s*.4+Y*.041,Vector3(.012,.044,.604))
	f.paint(SHADE,.79)
	for i in 19:
		f.box(p+X*(i-9)*.039+Y*.044,Vector3(.034,.012,.55))
	var table := p+Y*.05
	teapot(f,table+Vector3(.133,0,-.076),.47,TEAL)
	for i in 3:
		var q := table+Vector3(.203-i*.219,0,.167+sin(i*4.)*.022)
		_plate(f,q,.091,PORCELAIN)
		_cup(f,q+Y*.012,PORCELAIN,i!=1)
	_cup(f,table+Vector3(-.207,0,-.081),TEAL,false)
	f.paint(BAMBOO,.68)
	for i in 2:
		var a := table+Vector3(-.36,0,-.13+i*.02)
		f.rod(a,a+Z*.055+X*.28,.006,.003,5)

# A steamed bun follows a folded profile and pinches shut at the crown.
static func _bun(f: Forge,p: Vector3,yaw: float,r: float) -> void:
	const N := 20
	var base := f._pos.size()
	for i in 7:
		var u := i/6.
		var h := r*(.89+.89*sin((u-.5)*PI))
		var radius := r*sqrt(maxf(.0001,1.-pow((u-.5)*1.98,2.)))
		for j in N+1:
			var a := j*TAU/N+yaw
			var pinch := smoothstep(.35,.84,u)*(.5+.5*cos(a*8.+u*4.))
			var n := Vector3(cos(a),0,sin(a))
			var t := Vector3(-sin(a),0,cos(a))
			var top := h-r*(.103*pinch+.13*smoothstep(.84,1.,u))
			var point := p+n*radius*(1.-.23*pinch)+Y*top
			var normal := (n*(1.-u*.45)+Y*(u-.48)*3.3+t*(pinch-.5)*u).normalized()
			f.paint(Color("efd9ac").darkened(.19*pinch+.19*(1.-u)),.79,0.,0.,17)
			f._v(point,normal,Vector2(a*r,top),Vector2.ONE)
		if i>0: _join(f,base+(i-1)*(N+1),N)
	f.paint(Color("c4ae89"),.73)
	f.ball(p+Y*r*1.57,Vector3(.13,.07,.13)*r,5,3)

static func steamer(f: Forge,p: Vector3,tiers: int) -> void:
	for t in tiers:
		var row := p+Y*t*.139
		f.paint(BAMBOO.darkened(.046*t),.76,0.,0.,14)
		f.turned(row,[Vector2(.32,.0),Vector2(.323,.124),Vector2(.328,.139),
			Vector2(.307,.139),Vector2(.302,.028),Vector2(0,.028)],22)
		for h in [.016,.121]: _line(f,row+Y*h,.323,.008,SHADE,22)
		for j in 6:
			var b := Basis(Y,j*TAU/6.)
			f.paint(SHADE,.71)
			f.box(row+b.z*.324+Y*.064,Vector3(.013,.108,.006),b)
	var top := p+Y*((tiers-1)*.139+.028)
	f.paint(Color("b0885d"),.76)
	for j in 11:
		var x := (j-5)*.051
		f.box(top+X*x+Y*.007,Vector3(.043,.014,2.*sqrt(.292*.292-x*x)))
	for j in 7:
		var a := TAU*j/6.+.33*tiers
		var centre := top+Vector3(cos(a),0,sin(a))*(.186 if j<6 else .0)
		_bun(f,centre+Y*.014,j*.41,.073+.006*sin(j*7.))

static func cakes(f: Forge,p: Vector3) -> void:
	_plate(f,p,.31,PORCELAIN)
	for i in 7:
		var a := TAU*i/6.+.064*cos(4.*i)
		var body := p+Y*.039+Vector3(sin(a),0,cos(a))*((.178+.008*sin(i*6.7)) if i!=6 else 0.)
		f.paint(Color("be722e").darkened(.12*sin(7.*i)),.62,0.,0.,17)
		f.turned(body,[Vector2(.061,.0),Vector2(.074,.012),Vector2(.073,.032),Vector2(.066,.044),
				Vector2(.058,.053),Vector2(.045,.057),Vector2(.031,.061),Vector2(.0,.062)],20)
		for j in 17:
			var q := body+Y*(.062-j*.00031)+Basis(Y,j*2.4+i).z*.0106*sqrt(j)
			f.paint(Color("f8d492") if j%5 else Color("633718"),.75)
			f.ball(q,Vector3(.006,.0019,.0025),5,3,Basis(Y,a+j*8.1))

static func fish(f: Forge,p: Vector3,angle: float,length: float,shade: Color) -> void:
	var b := Basis(Y,angle)
	var profile := [Vector2(-.49,.004),Vector2(-.466,.049),Vector2(-.41,.088),Vector2(-.28,.134),
		Vector2(-.13,.154),Vector2(.074,.143),Vector2(.251,.09),Vector2(.353,.035),
		Vector2(.487,.124)]
	var start := f._pos.size()
	for i in profile.size():
		var band: Vector2 = profile[i]
		var slope: Vector2 = profile[mini(i+1,profile.size()-1)]-profile[maxi(i-1,0)]
		var tail := i==profile.size()-1
		for j in 17:
			var a := j*TAU/16.
			var normal := b*Vector3(0. if tail else -.68*slope.y/slope.x,sin(a),cos(a)*(.13 if tail else .68)).normalized()
			var notch := .089*(1.-absf(cos(a))) if tail else .0
			var q := Vector3(band.x-notch,band.y*sin(a)*(.13 if tail else .68),band.y*cos(a))
			var tint := shade.lerp(Color("d6cfb6"),smoothstep(-.53,.93,cos(a)))
			f.paint(tint.darkened(.24 if i>6 else .0),.27,.26,0.,18)
			f._v(p+b*q*length,normal,Vector2(band.x,a*.11),Vector2.ONE)
		if i>0: _join(f,start+(i-1)*17,16)
	var eye := p+b*Vector3(-.399,.061,-.017)*length
	f.paint(Color("b0a788"),.26,.21)
	f.ball(eye,Vector3.ONE*(length*.023),7,4)
	f.paint(Color("182022"),.16)
	f.ball(eye+Y*length*.016,Vector3.ONE*(length*.014),6,4)
	f.paint(shade,.36,.16)
	for i in 6:
		var t := i/5.
		var root := p+b*Vector3(-.224,.098,.021)*length
		var tip := p+b*Vector3(-.066-.041*t,.085,.075+.066*t)*length
		f.paint(shade.lightened(.04*t),.42,.11)
		f.rod(root,tip,.012*length,.0035*length,4,false)

static func fish_board(f: Forge,p: Vector3) -> void:
	f.paint(BAMBOO,.67,0.,0.,1)
	f.bevel(p+Y*.029,Vector3(.815,.058,.74),Basis.IDENTITY,.021)
	for i in 4:
		var length := .487-.036*i
		fish(f,p+Vector3(-.076+.032*sin(i*5.),.058+.102*length,.162*(i-1.5)),.119*sin(i*2.)+i*PI,length,Color("446366"))
	f.paint(IRON,.38,.48)
	f.bevel(p+Vector3(.281,.063,.075),Vector3(.114,.009,.205),Basis(Y,-.25),.003)
	f.paint(SHADE,.71)
	f.rod(p+Vector3(.306,.073,.163),p+Vector3(.262,.079,.32),.02,.021,7)
	f.paint(BRASS,.43,.54)
	f.rod(p+Vector3(.305,.073,.167),p+Vector3(.298,.074,.19),.022,.021,7)

# Raised bamboo stakes follow the taper of the strips. Fine crossed weave
# and grain are shaded from the metric cylindrical coordinates underneath.
static func basket(f: Forge,p: Vector3) -> void:
	f.paint(BAMBOO.darkened(.2),.83,0.,0.,14)
	f.turned(p,[Vector2(.347,0),Vector2(.405,.313),Vector2(.491,.714),
		Vector2(.506,.759),Vector2(.474,.759),Vector2(.44,.649),Vector2(0,.636)],26)
	for i in 25:
		var b := Basis(Y,i*TAU/25.)
		f.paint(BAMBOO.darkened(.13+.08*sin(i)),.77)
		f.rod(p+b.z*.351+Y*.023,p+b.z*.499+Y*.731,.013,.013,4,false)
	for i in 7:
		var h: float = [.042,.114,.282,.475,.664,.712,.753][i]
		_line(f,p+Y*h,.352+h*.202,.012 if i<5 else .021,SHADE.lightened(.1),24)
	for s in [-1.,1.]:
		f.paint(ROPE,.81,0.,0.,19)
		f.ring(p+X*.481*s+Y*.687,X,.112,.016,14,5)
	for i in 6:
		var q := p+Y*(.681+.013*(i%2))+Basis(Y,i*1.28).z*(.255 if i!=5 else .0)
		fish(f,q,i*1.28,.417+.04*cos(i),Color("375557"))

static func hawser(f: Forge,p: Vector3) -> void:
	var last := p+X*.163+Y*.046
	for i in range(1,107):
		var a := i*.28
		var r := .163+i*.0034
		var q := p+Vector3(cos(a)*r,.042+.003*sin(a*3.),sin(a)*r*.93)
		f.paint(ROPE.darkened(.13+.09*sin(a*3.)),.85,0.,0.,19)
		f.rod(last,q,.043,.043,6,false)
		last = q
	f.pipe([last,last+X*.096-Y*.001,p+Vector3(.65,.043,-.275),p+Vector3(.79,.043,.024)],.038,5)

static func sweep(f: Forge,p: Vector3,key: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = key
	for i in 53:
		var yaw := dice.randf()*TAU
		var length := dice.randf_range(.058,.138)
		var base := p+Vector3(dice.randfn(0.,.47),dice.randf_range(.0,.007),dice.randfn(0.,.196))
		var b := Basis(Y,yaw)
		f.paint(Color("9e562b").lerp(Color("c9a464"),dice.randf()).darkened(.24*dice.randf()),.84,0.,0.,21)
		var k := f._pos.size()
		for j in 4:
			for side in [-1.,1.]:
				var point: Vector3 = base+b.x*(sin(PI*j/3.)*length*side*.241)+b.z*(j*length/3.)
				point.y += .011*absf(float(j)-1.5)*.68
				f._v(point,Y,Vector2(side*.5,float(j)/3.),Vector2.ONE)
		for j in 3: _join(f,k+j*2,1)
		if i%6 == 0:
			f.paint(SHADE,.81)
			f.rod(base,base+b.z*length*2.16,.006,.002,4,false)
