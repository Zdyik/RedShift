extends RefCounted
## All details are authored in metres. Repeated fittings share their geometry
## and one material. Deck origin is the WALKING surface, not the pile foot.
const Forge = preload("res://scripts/relay_forge.gd")
const Worn = preload("worn_steps.gd")
const Craft = preload("quay_detail.gd")
const Goods = preload("street_wares.gd")
const BAMBOO := Goods.BAMBOO
const SHADE := Goods.SHADE
const IRON := Goods.IRON
const LACQUER := Color("853e2b")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const WOOD := Color("895637")
const PINE := Color("b17d4e")
const DARK := Color("522f22")
const ROPE := Color("be9b67")
const METAL := Color("42463d")
const RED := Color("bf3925")
const SLATE := Color("776f66")
const CLOTH := Color("185566")
const BRASS := Color("cc934f")
const PALE := Color("dfdebe")
var _f: Forge
var _finish := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()
var _photo := false
var _period := 0

func _init() -> void:
	_finish.shader = preload("quay_finish.gdshader")
	_finish.set_shader_parameter("stone",preload("res://assets/surfaces/concrete_diff_1k.jpg"))

func set_photo(enabled: bool) -> void:
	if _photo == enabled: return
	_photo = enabled
	if enabled:
		preload("street_photo.gd").configure(_finish,true)
		set_period(_period)
	else:
		_init()

func set_period(index: int) -> void:
	_period = index
	if _photo: _finish.set_shader_parameter("lamplight",[0.,.73,1.,.18][index])

func mesh(kind: String) -> Mesh:
	_f = Forge.new()
	_rng.seed = hash(kind)
	match kind:
		"deck": _platform(12,14,6)
		"pier": _platform(5.2,12,2)
		"crossing": _platform(15,4,6)
		"tread": _platform(5.2,.78,0)
		"path":
			for i in 6:
				_f.paint(SLATE.lightened(_rng.randf()*.31),.68,0.,0.,2)
				_f.box(Vector3(0,-.021,(i-2.5)*.91),Vector3(.973,.109,.891))
		"lilies": _lotus()
		"bollard":
			_rod(DARK,-Y*5,Y*.73,.143)
			if _photo: _socket(.143)
			_rod(METAL,Y*.62,Y*.72,.153)
			for i in 4: _rope(Y*(.26+i*.05),.155,.028)
		"coil":
			if _photo: Goods.hawser(_f,O)
			else:
				for i in 6: _rope(Y*.044,.2+i*.077,.041)
				_rod(ROPE,Vector3(.25,.057,.49),Vector3(.84,.053,.031),.037)
		"board":
			_beam(DARK,Y*1.56,Vector3(.123,3.12,.122))
			_beam(WOOD,Vector3(.451,2.81,0),Vector3(1.19,.095,.106))
			_f.paint(Color("193637"),.71)
			_f.box(Vector3(.44,1.91,0),Vector3(.816,1.66,.111))
			_f.paint(BRASS,.31,.4)
			for s: int in [-1,1]:
				_f.box(Vector3(.44+s*.38,1.91,0),Vector3(.037,1.66,.122))
				_f.box(Vector3(.44,1.91+s*.797,0),Vector3(.816,.038,.122))
		"stringer":
			_beam(DARK,Vector3(0,-1.97,5.85),Vector3(.246,.307,12.16),Basis(X,.275))
			for j in 3:
				var a := Vector3(0,.327-j*.88,.39+j*3.12)
				var b := a+Vector3(0,-.88,3.12)
				_rod(ROPE,a,a.lerp(b,.5)-Y*.17,.035)
				_rod(ROPE,a.lerp(b,.5)-Y*.17,b,.035)
		"barrel": _barrel()
		"crate": _crates()
		"wares": _wares()
		"counter": _counter()
		"tea_goods":
			Goods.runner(_f,Vector3(-.638,.768,.507),0,.572)
			Goods.parcels(_f,Vector3(-.624,.768,-.386),0)
			Goods.tea(_f,Vector3(-.62,.768,.04))
			Goods.cakes(_f,Vector3(.156,.768,.10))
			Goods.teapot(_f,Vector3(.86,.768,-.18),2.94,LACQUER)
			for i in 3: Goods._cup(_f,Vector3(.6+.186*i,.768,.172),Goods.TEAL,i%2==1)
		"fish_goods":
			Goods.runner(_f,Vector3(.814,.768,.507),1,.547)
			Goods.parcels(_f,Vector3(.907,.768,-.319),6)
			Goods.fish_board(_f,Vector3(-.714,.768,.055))
			Goods.fish_board(_f,Vector3(.148,.768,-.025),true)
			Goods._plate(_f,Vector3(.91,.768,.09),.24,Goods.PORCELAIN)
			Goods.fish(_f,Vector3(.91,.824,.085),.33,.316,Color("6a6052"))
		"cakes":
			Goods.runner(_f,Vector3(.716,.768,.507),3,.624)
			Goods.parcels(_f,Vector3(.716,.768,-.374),3)
			Goods.steamer(_f,Vector3(-.77,.768,.02),2)
			Goods.steamer(_f,Vector3(.0,.768,-.055),1)
			Goods.cakes(_f,Vector3(.716,.768,.073))
		"leaves": Goods.sweep(_f,O,6371)
		"porcelain": _fine_ceramics()
		"pigments": _bins()
		"tackle": _tackle()
		"kiln": _kiln()
		"awning": _awning(CLOTH,0)
		"madder": _awning(Color("923826"),1)
		"ocher": _awning(Color("ae7233"),2)
		"pine_cloth": _awning(Color("305644"),3)
		"net": _net()
		"winch": _winch()
		"basket": _basket(O)
		_: return null
	var result := _f.mesh()
	result.surface_set_material(0,_finish)
	_f = null
	return result

func _beam(c: Color,p: Vector3,size: Vector3,b := Basis.IDENTITY) -> void:
	_f.paint(c,.71,0.,0.,1)
	_f.box(p,size,b)

func _rod(c: Color,a: Vector3,b: Vector3,r: float) -> void:
	if _photo and c in [WOOD,PINE,DARK]:
		_f.paint(c,.74,0.,0.,1)
	elif _photo and c in [METAL,BRASS]:
		_f.paint(c,.49,.61)
	else:
		_f.paint(c,.69)
	_f.rod(a,b,r,r,8)

func _rope(p: Vector3,r: float,t: float) -> void:
	_f.paint(ROPE,.84,0.,0.,19 if _photo else 0)
	_f.ring(p,Y,r,t,14,5)

func _socket(radius: float) -> void:
	# A tarred oak bedding pad and a forged, tapered shoe spread the
	# load into the deck. The pad extends below bowed boards.
	_f.paint(Color("473024"),.91)
	_f.rod(-Y*.026,Y*.019,radius+.089,radius+.079,12)
	_f.paint(METAL,.63,.64)
	_f.rod(Y*.017,Y*.039,radius+.077,radius+.071,12)
	_f.rod(Y*.039,Y*.116,radius+.028,radius+.008,12)
	_f.paint(Color("756450"),.49,.47)
	_f.ring(Y*.113,Y,radius+.009,.008,12,4)
	for i in 4:
		var at := X.rotated(Y,PI*(i*.5+.25))*(radius+.05)
		_f.rod(at+Y*.038,at+Y*.058,.019,.016,6)

func _platform(w: float,d: float,legs: int) -> void:
	var n := ceili(d/.384)
	var wide := 2 if w > 7 else 1
	var seam := -d*.5
	for i in n:
		var z := (i+.5)*d/n-d*.5
		var off := .38 * sin(i*6.77) if wide == 2 else 0.
		var breadth := d/n
		if _photo:
			# Jitter the internal seams while keeping each deck module watertight.
			var wobble := (.055*sin(i*1.72)+.023*sin(i*8.))*(1. if legs else .49)
			var joint := ((i+1.)*d/n-d*.5)+(wobble if i<n-1 else 0.)
			breadth = joint-seam
			z = (joint+seam)*.5
			seam = joint
			if wide==2: off += .86*sin(i*4.22)+.72*cos(i*1.49)
		for j in wide:
			var length := w / wide + off*(1 if j == 0 else -1)
			var c := -w*.5+length*.5 if j == 0 else w*.5-length*.5
			var oak := WOOD.lerp(PINE,_rng.randf_range(.12,.61))
			var plank := Vector3(c,-.073,z)
			if _photo:
				plank.y += sin(i*4.1+j)*.003
				var patch := legs>0 and (i+5*j)%13==3
				Worn.plank(_f,plank,length-.012,breadth-.011,oak,i*wide+j,patch)
				continue
			_beam(oak,plank,Vector3(length-.012,.146,d/n-.011))
			if i % 2 == 0:
				for s: int in [-1,1]:
					var p := Vector3(c+s*(length*.5-.16),0,z)
					_rod(METAL,p-Y*.018,p+Y*.004,.022)
	_beam(DARK,Vector3(0,-.194,0),Vector3(w-.11,.107,d-.08))
	if not legs: return
	for sign_z: int in [-1,1]:
		var edge := d*.5-.26
		_beam(DARK,Vector3(0,-.359,edge*sign_z),Vector3(w,.28,.27))
		for j in legs:
			var x := (w-.67)*(float(j)/(legs-1)-.5)
			var p := Vector3(x,-.41,edge*sign_z)
			_rod(DARK,p,p-Y*12,.149)
			_rod(METAL,p-Y*.45,p-Y*.31,.165)
			if j < legs-1:
				_rod(WOOD,p-Y*1.82,p+X*((w-.67)/(legs-1)),.084)

func _barrel() -> void:
	_f.paint(WOOD,.77,0.,0.,1)
	_f.turned(O,[Vector2(.324,0),Vector2(.39,.51),Vector2(.325,1.036)],16)
	for h: float in [.11,.27,.796,.951]:
		var r := .4 - absf(.51-h)*.13
		if _photo:
			_f.paint(METAL,.47,.67)
			_f.rod(Y*h,Y*(h+.052),r+.012,r+.012,20)
		else:
			_rod(METAL,Y*h,Y*(h+.052),r)
	_rod(PINE,Y*1.018,Y*1.04,.317)
	_beam(DARK,Y*1.066,Vector3(.623,.048,.092))

func _crates() -> void:
	for centre: Vector3 in [Vector3(-.584,.39,0),Vector3(.576,.39,0),Vector3(.116,1.17,.023)]:
		for i in 4:
			_beam(PINE.darkened(.078*i),centre+Y*((i-1.5)*.186),Vector3(1.047,.181,1.03))
		for s: int in [-1,1]:
			for t: int in [-1,1]:
				_beam(DARK,centre+Vector3(.465*s,0,.52*t),Vector3(.077,.753,.079))
				_beam(WOOD,centre+Vector3(0,.34*s,.524*t),Vector3(1.11,.08,.084))
			_beam(WOOD,centre+Z*.54*s,Vector3(1.02,.089,.058),Basis(Z,.58))
			_f.paint(ROPE,.79)
			_f.box(centre+X*.275*s,Vector3(.045,.78,1.116))

func _jar(p: Vector3,h: float,c: Color) -> void:
	if _photo:
		Goods.vase(_f,p,h,c,posmod(roundi(2.*p.x)+3,3))
		return
	_f.paint(c,.22,.066,0.,5)
	_f.turned(p,[Vector2(.183,0)*h, Vector2(.18,.094)*h,Vector2(.317,.46)*h,
			Vector2(.3,.624)*h,Vector2(.135,.749)*h,Vector2(.108,.92)*h,
			Vector2(.149,.966)*h,Vector2(.149,1)*h],16)
	_rod(Color("1a2731"),p+Y*.947*h,p+Y*.956*h,.132*h)
	_f.paint(BRASS,.31,.63)
	_f.ring(p+Y*.993*h,Y,.146*h,.012,16,4)

func _counter() -> void:
	for s: int in [-1,1]:
		_beam(DARK,Vector3(s*.962,.354,0),Vector3(.144,.698,.851))
	if not _photo:
		for j in 3:
			_beam(PINE,Vector3(0,.715,(j-1)*.34),Vector3(2.55,.106,.334))
	else:
		# A narrow replacement board and two drawbored end caps. Keep the
		# bearing surface level for the pots, scales and draining boards.
		var edges := [-.507,-.211,-.037,.242,.507]
		for j in 4:
			var front: float = edges[j+1]
			var back: float = edges[j]
			var plank := Vector3(0,.715,(front+back)*.5)
			_f.paint(PINE.lerp(WOOD,.26+.24*cos(4.31*j)),.64,0.,0.,29)
			_f.bevel(plank,Vector3(2.322,.106,front-back-.003),Basis.IDENTITY,.006+.003*sin(j))
		for s: float in [-1.,1.]:
			var cap := Vector3(s*1.219,.715,0.)
			_f.paint(WOOD.lightened(.038+.021*s),.65,0.,0.,1)
			_f.soft_box(cap,Vector3(.112,.106,1.012+.005*s),.009+.003*s)
			for z: float in [-.392,-.117,.083,.394]:
				var pin := cap+Vector3(.004*sin(z*29.),.053,z)
				_f.paint(DARK,.54)
				_f.rod(pin-Y*.005,pin+Y*.00075,.010,.009,8)
			# The wedge at the front joint is exposed end-grain.
			var peg := Vector3(s*.961,.713,.506)
			_f.paint(DARK,.71,0.,0.,1)
			_f.bevel(peg,Vector3(.068,.041,.011),Basis.IDENTITY,.003)
			_f.paint(PINE,.58)
			_f.box(peg+Z*.006,Vector3(.007,.039,.002),Basis(Z,s*.08))
	if _photo:
		for s in [-1.,1.]:
			_f.paint(WOOD,.72,0.,0.,29)
			_f.bevel(Vector3(0,.558,.402*s),Vector3(2.234,.173,.052),Basis.IDENTITY,.007)
			# A thin lip catches splashes at the drip edge. Short, differently
			# worn lengths sit on either side of the mortise at each leg.
			for side: float in [-1.,1.]:
				var brace := Vector3(.79*side,.437,s*.412)
				_f.paint(DARK,.75,0.,0.,1)
				_f.bevel(brace,Vector3(.231,.054,.067),Basis(Z,.47*side),.007)
				_f.paint(METAL,.52,.53)
				_f.rod(brace+Z*(s*.028),brace+Z*(s*.041),.013,.011,8)
			_beam(DARK,Vector3(0,.136,.34*s),Vector3(2.284,.075,.081))
			_f.paint(METAL,.5,.59)
			for i in [-1.,1.]:
				_f.rod(Vector3(i*.954,.551,s*.41),Vector3(i*.954,.551,s*.439),.018,.02,8)

func _wares() -> void:
	_counter()
	for j in 5:
		var c: Color = [Color("cdf1e6"),Color("358577"),Color("e3e4cf"),Color("748ca5"),Color("bad9bf")][j]
		if _photo:
			_jar(Vector3((j-2)*.5,.768,-.196+.038*sin(j)),.503+.146*sin(j*2.5),c)
		else:
			_jar(Vector3((j-2)*.516,.768,.09*sin(j)),.69+.21*sin(j*2.5),c)
	_jar(Vector3(.26,.0,.78),.75,Color("268979"))
	_jar(Vector3(.93,.0,.81),.55,Color("a1603e"))

func _fine_ceramics() -> void:
	Goods.runner(_f,Vector3(.519,.768,.507),5,.687)
	for i in 4:
		var p := Vector3(-1.061+.256*i,.768,.224+.042*cos(i))
		for j in (i%3)+1: Goods._plate(_f,p+Y*.017*j,.114,Goods.PORCELAIN)
		Goods._cup(_f,p+Y*(.014+.017*(i%3)),Goods.PORCELAIN,false)
	Goods.teapot(_f,Vector3(.177,.768,.179),.42,Goods.PORCELAIN)
	Goods.teapot(_f,Vector3(.766,.768,.21),2.88,Goods.TEAL)

func _grain_height(i: int,q: Vector2) -> float:
	# The lip seats inside the woven rim. Displace only the loose centre,
	# using the same profile to seat scattered grains and the wooden spoon.
	var crown: float = [.126,.081,.113,.059][i]
	var bite: float = [.047,.071,.022,.076][i]
	var rim := clampf(1.-q.length_squared()/.047524,0.,1.)
	var direction := Vector2.from_angle(i*1.941+.63)
	var hollow := (q-direction*.071)*Vector2(1.17,.83)
	var scoop := 1.-smoothstep(.012,.107,hollow.length())
	var lumps := .0054*sin(q.x*52.+i)*cos(q.y*43.)+.003*sin(q.dot(Vector2(113.,86.)))
	return .231+rim*(crown-.21*q.dot(direction)-bite*scoop+lumps)

func _grain_pile(i: int,p: Vector3,c: Color) -> void:
	const N := 30
	const ROWS := 10
	_f.paint(c,.85,0.,0.,31)
	var centre := _f._pos.size()
	_f._v(p+Y*_grain_height(i,Vector2.ZERO),Y,Vector2(.5,.5),Vector2(i,1.))
	for row in range(1,ROWS+1):
		for column in N:
			var q := Vector2.from_angle(column*TAU/N)*(.218*row/ROWS)
			var top := _grain_height(i,q)
			var dx := _grain_height(i,q+Vector2(.004,0.))-top
			var dz := _grain_height(i,q+Vector2(0.,.004))-top
			var normal := Vector3(-dx,.004,-dz).normalized()
			_f._v(p+Vector3(q.x,top,q.y),normal,Vector2(.5,.5)+q/.46,Vector2(i,1.))
			var k := centre+1+(row-1)*N+column
			var next := k+1 if column+1<N else k+1-N
			if row==1: _f._idx.append_array(PackedInt32Array([centre,k,next]))
			else: _f._idx.append_array(PackedInt32Array([k-N,k,next,next,next-N,k-N]))
	var shape: Vector3 = [Vector3(.011,.008,.009),Vector3(.009,.003,.004),
		Vector3(.014,.006,.008),Vector3(.012,.007,.008)][i]
	for j in 78:
		# Concentrate grains on the visible shoulder, leave a few on the
		# counter where a scoop has been dragged over the front edge.
		var a := i*2.781+j*2.39996
		var r := .197*sqrt((j+.45)/68.)
		var q := Vector2.from_angle(a)*r
		var h := _grain_height(i,q)
		if j>=68:
			q = Vector2(.098*sin(a*2.1),.278+.069*cos(a))
			if i==1: q.x+=.11
			h = shape.y*.94
		var variation := .92+.19*cos(31.*a)
		_f.paint(c.darkened(.13+.13*sin(3.1*a)),.74)
		_f.ball(p+Vector3(q.x,h,q.y),shape*variation,5,3,Basis(Y,2.91*a))
	var tilt := Basis(Y,.46*i-.68)
	var bowl := p+Vector3(.025,.0,-.047)
	bowl.y += _grain_height(i,Vector2(.025,-.047))-.022
	_f.paint(WOOD,.65,0.,0.,1)
	_f.ball(bowl,Vector3(.052,.036,.084),10,5,tilt*Basis(X,.66))
	var hilt := bowl+tilt*Vector3(.011,.173+.023*cos(3.*i),-.189)
	_f.rod(bowl,hilt,.016,.022,9)
	_f.paint(SHADE,.71,0.,0.,19)
	_f.ring(hilt.lerp(bowl,.088),(hilt-bowl).normalized(),.023,.004,10,4)

func _bins() -> void:
	Goods.runner(_f,Vector3(-.316,.768,.507),4,.607)
	Goods.parcels(_f,Vector3(-.597,.768,-.373),6)
	for i in 4:
		var p := Vector3(-.9+.6*i,.768,0)
		_f.paint(BAMBOO,.81,0.,0.,14)
		_f.pivot = Vector2(8.,0.)
		_f.turned(p,[Vector2(.194,0.),Vector2(.242,.248),Vector2(.22,.259),Vector2(.196,.21)],17)
		_f.pivot = Vector2.INF
		_rope(p+Y*.24,.233,.012)
		var c: Color = [Color("d8c580"),Color("e7dfca"),Color("9e3b24"),Color("b18a57")][i]
		_grain_pile(i,p,c)

func _tackle() -> void:
	Goods.runner(_f,Vector3(-.634,.768,.507),2,.576)
	for j in 3:
		var p := Vector3(-.87+.358*j,.773,.187-.111*j)
		_f.paint(ROPE,.79,0.,0.,19)
		for i in 6:
			_f.ring(p+Y*(i*.021+.012),Y,.136,.013,16,5)
		_f.paint(IRON,.55,.59)
		_f.ring(p+Y*.076+X*.148,Z,.039,.006,10,4,-.2,PI*1.57)
	for i in 4:
		var a := Vector3(.192,.793,(i-1.5)*.165)
		var b := a+Vector3(.919,.0,.064*sin(i))
		_rod(SHADE,a,b,.015)
		_f.paint(BAMBOO,.66,0.,0.,14)
		_f.ball(a.lerp(b,.36),Vector3(.121,.042,.042),9,4)
		_f.paint(RED,.57)
		_f.ring(a.lerp(b,.36),X,.042,.009,10,4)

func _basket(p: Vector3) -> void:
	if _photo:
		Goods.basket(_f,p)
		return
	_f.paint(Color("996233"),.75)
	_f.turned(p,[Vector2(.37,0),Vector2(.517,.73),Vector2(.506,.776)],16)
	for j in 9: _rope(p+Y*(j*.085+.04),.391+.017*j,.024)
	_rod(DARK,p+Y*.68,p+Y*.692,.48)
	for j in 7:
		var a := j*2.4
		var centre := p+Vector3(.31*cos(a),.765+.042*(j%3),.249*sin(a))
		_f.paint(Color("7a9f9f"),.26,.46)
		_f.ball(centre,Vector3(.202,.064,.076),8,4,Basis(Y,a*.26))
		_f.paint(Color("4b626a"))
		_f.rod(centre+X*.153,centre+X*.253,.018,.076,4)

func _awning(cloth: Color, swatch: int) -> void:
	for side: int in [-1,1]:
		_rod(WOOD,Vector3(side*3.84,0,1.48),Vector3(side*3.84,3.11,1.48),.073)
		_rod(DARK,Vector3(side*3.84,2.77,1.48),Vector3(side*3.84,3.49,-1.51),.069)
	_rod(DARK,Vector3(-4.29,2.8,1.48),Vector3(4.29,2.8,1.48),.074)
	if _photo: Craft.canopy(_f,swatch)
	for j in 12:
		var x := (j-5.5)*.69
		if _photo:
			Craft.drop(_f,x,swatch,j)
			continue
		var shade := cloth.lightened(.067*(j%2))
		_f.paint(shade,.79,0.,0.,3)
		_f.box(Vector3(x,3.136,.0),Vector3(.69,.045,3.43),Basis(X,.237))
		_f.box(Vector3(x,2.493,1.621),Vector3(.681,.506,.036))
		_f.paint(PALE,.73,0.,0.,3)
		_f.box(Vector3(x,2.302,1.621),Vector3(.683,.047,.043))
		_f.box(Vector3(x,2.391,1.621),Vector3(.683,.013,.044))
	for x in [-3.58,3.58]:
		var p := Vector3(x,2.037,1.672)
		_f.paint(RED,.41,0.,2.1,6 if _photo else 0)
		if _photo:
			Craft.lantern(_f,p,(swatch+int(x>0.))%3)
		else:
			_f.ball(p,Vector3(.204,.308,.204),12,7)
		_rod(BRASS,p+Y*.263,p+Y*.663,.026)
		_rod(RED,p-Y*.278,p-Y*.574,.03)
		for s: int in [-1,1]:
			_rod(BRASS,p+Y*.237*s,p+Y*.303*s,.106)

# Each knot is shared by the two diagonal cords and follows the weighted
# hem. The upper edge stays nailed to the crossbar. Leave the diamonds
# genuinely open, even when viewing the net from behind.
const HALF_ROWS := 24
const DIAMONDS := 18

static func _knot(x: int, row: int) -> Vector3:
	var side := x/float(DIAMONDS)-1.
	var drop := row/float(HALF_ROWS)
	var hem := .51+.181*side*side
	var bend := sin(PI*drop)
	var width := 2.-.22*drop-.052*bend
	var sag := .044*bend*(1.-side*side)
	var belly := .09*drop+.061*bend*sin(side*7.+drop*2.)
	return Vector3(side*width,lerpf(2.81,hem,drop)-sag,belly)

func _hemp_net() -> void:
	_f.paint(ROPE.darkened(.19),.84,0.,0.,19)
	for row in HALF_ROWS+1:
		for x in range(row%2,2*DIAMONDS+1,2):
			var knot := _knot(x,row)
			if row<HALF_ROWS:
				if x>0: _f.rod(knot,_knot(x-1,row+1),.0052,.0052,4,false)
				if x<2*DIAMONDS: _f.rod(knot,_knot(x+1,row+1),.0052,.0052,4,false)
			if x in [0,2*DIAMONDS] and row<HALF_ROWS:
				_f.rod(knot,_knot(x,row+2),.011,.011,5,false)
			if row==HALF_ROWS and x<2*DIAMONDS:
				_f.rod(knot,_knot(x+2,row),.012,.012,6,false)
			elif row>0:
				_f.rod(knot-Y*.009,knot+Y*.009,.0094,.008,4,false)

func _net() -> void:
	for s: int in [-1,1]:
		_rod(WOOD,X*2.12*s,Vector3(2.12*s,3.14,0),.068)
	_rod(DARK,Vector3(-2.28,2.83,0),Vector3(2.28,2.83,0),.062)
	if _photo: _hemp_net()
	for j in 19:
		var t := (j-9)/9.
		var a := Vector3(t*2.,2.81,0)
		if not _photo:
			var b := Vector3(t*1.78,.51+.181*t*t,.09)
			_f.paint(ROPE.darkened(.23))
			_f.rod(a,b,.012,.012,4,false)
		if j%3 == 0:
			if _photo:
				_f.paint(ROPE,.84,0.,0.,19)
				_f.rod(a,a-Y*.133,.006,.006,5,false)
			_f.paint(Color("829492"),.41,.48)
			_f.ball(a-Y*.324,Vector3(.081,.22,.054),7,4)
			_f.rod(a-Y*.198,a-Y*.084,.019,.095,4)
	if _photo: return
	for j in 13:
		var width := lerpf(1.79,2.,j/12.)
		var p := Vector3(0,.66+j*.178,.09-j*.0075)
		_f.paint(ROPE.darkened(.23))
		_f.rod(p-X*width,p+X*width,.011,.011,4,false)

func _winch() -> void:
	var centre := Vector3(.69,1.184,0)
	if _photo:
		Craft.winch(_f,centre)
		_socket(.184)
	else:
		_rod(DARK,-Y*3.6,Y*5.236,.181)
		for i in 6: _rope(Y*(.58+.064*i),.194,.037)
		_f.paint(PINE)
		_f.ring(centre,X,.74,.073,24,6)
	_beam(WOOD,Vector3(0,4.8,1.45),Vector3(.21,.246,4.61),Basis(X,-.108))
	_beam(WOOD,Vector3(0,3.83,.908),Vector3(.159,.17,2.64),Basis(X,-.814))
	_rod(METAL,Vector3(0,1.184,0),Vector3(.823,1.184,0),.06)
	for i in 6:
		_beam(WOOD,centre,Vector3(.063,.084,1.46 if _photo else 1.68),Basis(X,i*TAU/12))
	_rod(ROPE,centre,Vector3(.117,4.76,.0),.022)
	_rod(ROPE,Vector3(.117,4.76,.0),Vector3(.117,5.046,3.458),.022)
	_rod(ROPE,Vector3(.117,5.046,3.458),Vector3(.117,2.34,3.458),.027)
	var p := Vector3(.117,.806,3.458)
	for s: int in [-1,1]: _rod(ROPE,p+Y*1.553,p+Vector3(s*.48,.693,0),.026)
	_basket(p)

func _kiln() -> void:
	_f.paint(Color("945338"),.84,0.,0.,2)
	_f.turned(O,[Vector2(2.59,0),Vector2(2.46,1.66),Vector2(2.07,2.62),
		Vector2(1.21,3.42),Vector2(.667,3.78),Vector2(.51,6.71)],24)
	for h in [4.3,5.29,6.51]:
		_f.paint(SLATE)
		_f.ring(Y*h,Y,.859-.048*h,.077,24,5)
	_rod(DARK,Y*6.62,Y*6.69,.493)
	_beam(METAL,Vector3(0,.66,2.553),Vector3(1.76,1.34,.386))
	_f.paint(Color("ed7733"),.77,0.,2.44)
	_f.box(Vector3(0,.641,2.752),Vector3(1.434,.98,.028))
	for j in 7: _beam(DARK,Vector3((j-3)*.214,.64,2.809),Vector3(.055,1.21,.048))
	for j in 4:
		for k in 3:
			var p := Vector3(2.37,.16+j*.287,1.71+k*.342)
			_rod(PINE.darkened(.079*k),p-X*.81,p+X*.81,.156)

func _lotus() -> void:
	for j in 11:
		var c := Vector3(sin(j*2.4)*sqrt(j)*.63,.009*(j%4),cos(j*2.4)*sqrt(j)*.63)
		_f.paint(Color("64964c").darkened(.087*(j%4)),.43,0.,0.,4)
		_f.rod(c,c+Y*.017,.373,.41,10)
		if j%4 == 1:
			for i in 6:
				var axis := Basis(Y,i*TAU/6)
				_f.paint(Color("efa7aa").lightened(.064*(i%3)),.57,0.,0.,4)
				_f.ball(c+axis*Vector3(.087,.14,0),Vector3(.053,.118,.076),6,4,axis*Basis(Z,-.66))
			_f.paint(BRASS)
			_f.ball(c+Y*.148,Vector3(.062,.076,.062),8,4)
