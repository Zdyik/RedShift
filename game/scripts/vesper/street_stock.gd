extends Node3D
## A few shared metre-scale shop assemblies. A block stores just the mounting
## transforms until a camera approaches. Display stock is not collectible.
const Batch = preload("res://scripts/vesper/batch.gd")
const F = preload("res://scripts/relay_forge.gd")
const Works = preload("res://scripts/relay_works.gd")
const Night = preload("res://scripts/relay_night_row.gd")
const Cellar = preload("res://scripts/prop_cellar.gd")
const Bakery = preload("res://scripts/meridian_bakery.gd")
const Market = preload("res://scripts/exchange_stalls.gd")
const Goods = preload("res://scripts/street_goods.gd")
const Print = preload("res://scripts/prop_print.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const CHARCOAL := Color("172330")
const CHROME := Color("a1adb4")
const COPPER := Color("cb8a47")
const CREAM := Color("eadcba")
const OAK := Color("8c4928")
const TEAL := Color("12545b")
const AMBER := Color("ffbe75")
const ICE := Color("68f0eb")
enum { CHINA, DRINKS, GIFT, OPTICS, FLORIST, COFFEE, BREAD, BROILER, TAPS, SPIRITS, NOODLES, VEND, LANTERN, ENTRY, COUNT }

var _parts: Dictionary
var _pieces := PackedInt32Array()
var _poses: Array[Transform3D] = []
var _live := {}
var _last := Vector3.INF

func setup(parts: Dictionary) -> void:
	name = "StreetDisplays"
	_parts = parts
	# Build one reusable template per near block during the initial load.
	if parts.size() < COUNT:
		for kind in COUNT:
			if not parts.has(kind):
				_prepare(kind)
				break

func mount(kind: int, pose: Transform3D) -> void:
	_poses.append(pose)
	_pieces.append(kind)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var at := to_local(camera.global_position)
	if at.distance_squared_to(_last) < 1.: return
	_last = at
	if _live.is_empty() and (at.y > 65. or absf(at.x - 96.) > 150. or absf(at.z - 96.) > 150.): return
	for i in _poses.size():
		var pose := _poses[i]
		var delta := at - pose.origin
		var kind := _pieces[i]
		var reach := 54. if kind == LANTERN or kind == ENTRY else 35.
		if _live.has(i):
			if delta.length_squared() > (reach + 4.) * (reach + 4.) or delta.dot(pose.basis.z) < -5.:
				_live[i].queue_free()
				_live.erase(i)
		elif delta.length_squared() < reach * reach and delta.dot(pose.basis.z) > -2.:
			_prepare(kind)
			var mi := MeshInstance3D.new()
			mi.mesh = _parts[kind][0]
			mi.material_override = _parts[kind][1]
			mi.transform = pose
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_live[i] = mi
			if kind == BROILER or kind == NOODLES:
				var spots := [Transform3D(Basis.IDENTITY,Vector3(-.28,.31,.0)),
					Transform3D(Basis.IDENTITY,Vector3(.12,.32,.02))]
				F.many(mi,"Steam",_parts[kind][2],_parts[kind][3],spots,
						[Color(.17,.83,0,0),Color(.69,.74,0,0)],40.,false,1.)

func _prepare(kind: int) -> void:
	if _parts.has(kind): return
	var f := F.new()
	var shelf := kind <= FLORIST or kind == ENTRY
	var lamps := [[Vector3(-.82, 2.31 if shelf else .93, .86), 3.5, AMBER, 2.3],
			[Vector3(.89, 1.43 if shelf else .62, .73), 3.0, Color("daf7ff"), 2.2]]
	var settings := {"wear":.24, "grime":.19, "shop_print":preload("res://assets/ui/shop_transfer.png")}
	if kind in [FLORIST, OPTICS, BROILER]:
		settings.print_sheet = preload("res://assets/ui/street_goods.png")
		settings.street_stock = true
	match kind:
		CHINA, DRINKS, GIFT:
			Night.window(f, kind)
			settings.display_case = kind
		OPTICS, FLORIST: _cabinet(f, kind)
		COFFEE: _coffee(f)
		BREAD:
			f.at.origin = Vector3(0., -Bakery.TOP, 1.661)
			Bakery._tray(f, -.56, 0)
			Bakery._tray(f, .56, 1)
		BROILER: _grill(f)
		TAPS: _tap(f)
		SPIRITS: _cellar(f)
		NOODLES: _pots(f)
		VEND: _vending(f)
		LANTERN: _lantern(f)
		ENTRY: _threshold(f)
	var item := [Batch.near_mesh(f), Works.lit(lamps,settings)]
	if kind in [BROILER, NOODLES]:
		var plume := QuadMesh.new()
		plume.size = Vector2(.73,1.17)
		plume.center_offset = Y * .585
		item.append(plume)
		item.append(Mats.sm("relay_steam", {"power":.19,"tint":Color("f8e8c5")}))
	_parts[kind] = item

static func _cabinet(f: F, kind: int) -> void:
	f.paint(CHARCOAL,.36,.47)
	f.bevel(Vector3(0,1.57,.058),Vector3(3.46,2.91,.113))
	for s: float in [-1.,1.]:
		f.bevel(Vector3(s*1.682,1.54,.227),Vector3(.084,2.88,.44))
	f.paint(OAK,.42,0.,0.,F.TIMBER)
	f.bevel(Vector3(0,.383,.245),Vector3(3.32,.531,.38))
	for j in 19:
		var x := (j-9)*.176
		f.box(Vector3(x,1.77,.111),Vector3(.163,2.19,.024))
	for row in 3:
		var y := .71 + row * .641
		f.paint(CHARCOAL,.33,.61)
		f.bevel(Vector3(0,y-.044,.278),Vector3(3.34,.086,.42))
		f.paint(COPPER,.27,.66)
		f.box(Vector3(0,y-.034,.49),Vector3(3.27,.033,.02))
		f.paint(ICE if kind == OPTICS else AMBER,.31,0.,1.11)
		f.box(Vector3(0,y-.069,.493),Vector3(3.26,.016,.021))
		for column in 5:
			var p := Vector3((column-2)*.634, y, .294)
			var k := column + row * 5
			if kind == OPTICS:
				if k%3 == 1: Market._audio(f,p,k)
				else: Market._camera(f,p,k)
			else:
				Goods.pot(f,p,.186+.068*(k%3),k%4)
			Goods.tag(f,p+Vector3(.08,-.022,.217),32 + k%4,.136,.072)
	f.paint(TEAL,.39,.38)
	f.bevel(Vector3(0,2.792,.241),Vector3(3.38,.331,.467))
	f.paint(CREAM,.31,0.,1.46)
	f.box(Vector3(0,2.621,.383),Vector3(3.23,.039,.1))
	for j in 3:
		Print.display(f, 2+j+kind, Vector3((j-1)*1.07,2.797,.48),.947,.244)

static func _coffee(f: F) -> void:
	var p := Vector3(-.17,0.,0.)
	f.paint(TEAL,.31,.41)
	f.bevel(p+Vector3(0,.27,-.155),Vector3(.984,.501,.204),Basis.IDENTITY,.034)
	f.bevel(p+Vector3(0,.415,.04),Vector3(.972,.215,.413),Basis.IDENTITY,.036)
	f.paint(CHROME,.22,.76)
	f.bevel(p+Y*.035,Vector3(.981,.07,.51))
	f.bevel(p+Vector3(0,.32,.048),Vector3(.983,.043,.405))
	for side: float in [-1.,1.]:
		var head := p + Vector3(side*.159,.241,.098)
		f.rod(head,head+Y*.068,.055,.078,16)
		f.rod(head+Y*.031,head+Vector3(side*.179,.044,.086),.017,-1.,9)
		f.paint(CHARCOAL,.26,.28)
		f.rod(head+Vector3(side*.102,.04,.048),head+Vector3(side*.181,.045,.092),.025,-1.,10)
		f.paint(CHROME,.22,.76)
		f.pipe([head+X*side*.226,head+Vector3(side*.235,-.1,.114),head+Vector3(side*.208,-.141,.113)],.008)
		Print.display(f, 2, head+Vector3(side*.081,.172,.151),.214,.102)
	f.rod(p+Vector3(0,.45,.237),p+Vector3(0,.45,.262),.064,-1.,22)
	f.paint(CREAM,.22)
	f.rod(p+Vector3(0,.45,.262),p+Vector3(0,.45,.266),.05,-1.,24)
	f.paint(CHARCOAL,.34)
	for j in 26: f.box(p+Vector3((j-12.5)*.035,.07,.103),Vector3(.013,.003,.246))
	Bakery._station(f,p)

static func _grill(f: F) -> void:
	f.paint(CHARCOAL,.45,.56)
	f.bevel(Y*.081,Vector3(1.66,.162,.68))
	f.paint(CHROME,.33,.76)
	f.bevel(Y*.16,Vector3(1.698,.075,.709))
	f.paint(Color("d32e0e"),.55,0.,1.88)
	f.box(Y*.203,Vector3(1.58,.02,.581))
	for j in 26:
		var x := (j-12.5)*.061
		f.paint(CHARCOAL,.38,.61)
		f.rod(Vector3(x,.22,-.317),Vector3(x,.22,.317),.008,-1.,6)
	for i in 9:
		var p := Vector3((i-4)*.17,.279,0.)
		f.paint(CREAM,.42)
		f.rod(p-Z*.314,p+Z*.43,.007,-1.,7)
		f.paint(OAK,.46,0.,0.,F.TIMBER)
		f.bevel(p+Z*.369,Vector3(.027,.023,.153))
		for j in 5:
			Goods.grilled(f,p+Z*((j-2)*.109),Basis(Z,.32*sin(i*3.+j)),i*5+j)
	for i in 4:
		var p := Vector3((i-1.5)*.36,.08,.35)
		f.paint(CHROME,.31,.69)
		f.rod(p,p+Z*.038,.054,.049,18)
		f.paint(AMBER,.37,0.,1.3)
		f.box(p+Vector3(0,.021,.041),Vector3(.006,.031,.004))

static func _pots(f: F) -> void:
	for i in 3:
		var p := Vector3((i-1)*.592,0.,-.056)
		f.paint(CHARCOAL,.39,.64)
		f.rod(p,p+Y*.062,.212,-1.,28)
		f.paint(Color("fc4b21"),.38,0.,1.7)
		f.ring(p+Y*.059,Y,.151,.016,22,5)
		f.paint(CHROME,.29,.83)
		f.turned(p,[Vector2(.124,.071),Vector2(.202,.162),Vector2(.218,.353),
			Vector2(.228,.374),Vector2(.209,.381),Vector2(.193,.32)],32)
		f.paint(COPPER,.39,.78)
		for s: float in [-1.,1.]:
			f.pipe([p+Vector3(s*.2,.273,0),p+Vector3(s*.276,.3,0),p+Vector3(s*.201,.326,0)],.014)
		f.paint(Color("b7641d"),.12)
		f.rod(p+Y*.316,p+Y*.327,.196,-1.,32)
		for j in 15:
			var t := Basis(Y,2.4*j)
			f.paint(Color("8bab45") if j%2 else CREAM,.53)
			f.ball(p+t.z*(.044+.008*j)+Y*.328,Vector3(.032,.015,.026),8,5,t)
		f.paint(CHROME,.23,.79)
		f.rod(p+Z*.07+Y*.32,p+X*.19+Y*.714,.011,-1.,10)

static func _tap(f: F) -> void:
	f.paint(CHARCOAL,.36,.46)
	f.bevel(Y*.019,Vector3(1.77,.038,.66))
	f.paint(COPPER,.29,.71)
	for side: float in [-1.,1.]:
		var p := Vector3(side*.698,.038,-.163)
		f.rod(p,p+Y*.68,.052,-1.,18)
		f.rod(p,p+Y*.052,.116,.083,18)
		f.ring(p+Y*.092,Y,.052,.014,18,6)
	f.rod(Vector3(-.754,.686,-.16),Vector3(.754,.686,-.16),.075,-1.,22)
	for i in 5:
		var p := Vector3((i-2)*.298,.686,-.16)
		f.paint(CHROME,.26,.83)
		f.pipe([p,p+Z*.21,p+Vector3(0,-.121,.21)],.022,12)
		f.rod(p+Z*.116,p+Vector3(0,.113,.131),.015,-1.,10)
		f.paint(TEAL if i%2 else Color("893e26"),.28)
		f.rod(p+Vector3(0,.107,.131),p+Vector3(0,.235,.149),.028,.043,14)
		f.paint(COPPER,.25,.74)
		f.rod(p+Z*.158,p+Z*.193,.062,-1.,18)
		Print.face(f,i,p+Z*.195,.077,.081)
		var stem := p+Y*(-.647)+Z*.231
		f.paint(Color("94b2b0"),.12,.13,.0,F.GLASS)
		f.turned(stem,[Vector2(.06,.0),Vector2(.063,.01),Vector2(.012,.02),Vector2(.012,.113),
			Vector2(.082,.175),Vector2(.073,.272),Vector2(.069,.272),Vector2(.081,.189)],22)
		f.paint(Color("872a15") if i%2 else Color("d77d1c"),.26)
		f.rod(stem+Y*.174,stem+Y*.255,.08,.073,22)
		f.paint(CREAM,.5)
		f.rod(stem+Y*.254,stem+Y*.268,.073,-1.,22)
	for j in 28:
		f.paint(CHROME,.36,.66)
		f.box(Vector3((j-13.5)*.061,.041,.217),Vector3(.016,.006,.14))

static func _cellar(f: F) -> void:
	for row in 2:
		var pos := Vector3(0,.044+row*.176,.206-row*.35)
		f.paint(OAK,.46,0.,0.,F.TIMBER)
		f.bevel(pos-Y*pos.y*.5,Vector3(2.12,pos.y,.346))
		f.paint(AMBER,.36,0.,.97)
		f.box(pos+Vector3(0,-.029,.177),Vector3(2.06,.013,.009))
		for j in 8:
			var p := pos+X*((j-3.5)*.254)+Z*(.033*sin(j*2.4))
			Cellar.bottle(f,p,(j+row*3)%8,.078,.337+.071*sin(j*3.64),true,.23*sin(j*7.54))

static func _vending(f: F) -> void:
	# Two rows of actual cans below the backlit product advertisement.
	f.paint(CHROME,.29,.61)
	f.bevel(Vector3(0,.963,-.006),Vector3(1.29,.693,.026))
	f.paint(CHARCOAL,.41,.57)
	f.bevel(Vector3(0,.965,.009),Vector3(1.25,.658,.029))
	f.bevel(Y*.307,Vector3(1.31,.614,.03))
	for s: float in [-1.,1.]:
		f.paint(CHROME,.33,.68)
		f.bevel(Vector3(.682*s,.426,.019),Vector3(.052,1.871,.094))
		f.bevel(Vector3(.632*s,-.332,.009),Vector3(.098,.291,.071))
		for i in 5:
			f.paint(CHARCOAL,.21,.64)
			f.box(Vector3(.631*s,-.39+i*.032,.047),Vector3(.079,.012,.008))
	f.paint(CHARCOAL,.33,.57)
	f.bevel(Vector3(.0,-.342,.01),Vector3(.865,.192,.064))
	f.paint(Color("05080c"),.53)
	f.box(Vector3(.0,-.342,.048),Vector3(.783,.135,.014))
	f.paint(CHROME,.31,.71)
	f.bevel(Vector3(.0,-.419,.037),Vector3(.822,.034,.111))
	for i in 2:
		var y := .048+.284*i
		f.paint(CHROME,.32,.61)
		f.bevel(Vector3(-.12,y-.02,.063),Vector3(1.02,.036,.139),Basis.IDENTITY,.006)
		f.paint(ICE,.31,0.,1.1)
		f.box(Vector3(-.12,y-.018,.142),Vector3(.967,.01,.016))
		for j in 6:
			var p := Vector3(-.12+(j-2.5)*.159,y,.075)
			f.paint(COPPER,.26,.53)
			f.turned(p,[Vector2(.045,0),Vector2(.055,.013),Vector2(.055,.192),
				Vector2(.046,.208),Vector2(.046,.214),Vector2(.0,.214)],18)
			Print.wrap(f,(i*3+j/2)%8,p+Y*.014,.0556,.174,2.74,-1.,14)
			f.paint(CHROME,.22,.73)
			f.ring(p+Y*.214,Y,.045,.003,18,5)
	Print.display(f,3,Vector3(.524,.45,.021),.206,.221)
	for i in 9:
		f.paint(ICE if i == 7 else CHROME,.29,.39,.36 if i == 7 else 0.)
		f.bevel(Vector3(.52+(i%3-1)*.067,.27-.059*(i/3),.035),Vector3(.052,.04,.044),Basis.IDENTITY,.005)

static func _lantern(f: F) -> void:
	# Curved rice-paper shade, brass end caps and a small silk tassel.
	var profile := []
	for k in 23:
		var t := k/11. - 1.
		var radius := .126 + .11*sqrt(maxf(0.,1.-t*t))
		profile.append(Vector2(radius,t*.325))
		if k%2:
			f.paint(Color("853725"),.6,.02,.45)
			f.rod(Y*(t*.325-.005),Y*(t*.325+.005),radius+.003,-1.,24,false)
	f.paint(Color("ff5a24"),.63,.02,2.85)
	f.turned(Vector3.ZERO,profile,28)
	f.paint(CHARCOAL,.32,.58)
	for d: float in [-1.,1.]:
		f.rod(Y*d*.322,Y*d*.388,.131,.103,22)
		f.ring(Y*d*.352,Y,.119,.007,22,4)
	f.paint(COPPER,.31,.67)
	f.rod(Y*.385,Y*.779,.019,-1.,9)
	f.ring(-Y*.418,Z,.035,.008,14,5)
	f.paint(Color("ab3424"),.63)
	f.rod(-Y*.449,-Y*.58,.014,.046,11)

static func _threshold(f: F) -> void:
	# Coordinates match the 8 m public bay. Only the outer wall is
	# dressed here, leaving the complete opening and both pockets clear.
	for s: float in [-1.,1.]:
		var x := 1.723*s
		f.paint(CHARCOAL,.35,.63)
		f.bevel(Vector3(x,.31,.396),Vector3(.222,.38,.24))
		f.bevel(Vector3(x,3.231,.396),Vector3(.222,.31,.24))
		for k in 12:
			f.paint(COPPER if k%3==0 else CHROME,.26,.69)
			var p := Vector3(x+.073*s,.205+k*.278,.478)
			f.rod(p-Z*.019,p+Z*.018,.017,-1.,8)
		for dx in [2.051,3.439]:
			f.paint(CHROME,.31,.66)
			var q := Vector3(s*dx,.51,.287)
			f.rod(q,q+Y*2.84,.021,-1.,10)
			for t in [.23,1.97,2.72]: f.rod(q+Y*t,q+Y*(t+.091),.034,-1.,10)
		f.paint(CHARCOAL,.32,.58)
		f.bevel(Vector3(s*2.74,2.98,.34),Vector3(1.21,.616,.166))
		Print.display(f,3 if s<0 else 9,Vector3(s*2.74,2.98,.429),1.128,.536)
		f.paint(COPPER,.36,.63)
		f.pipe([Vector3(s*2.74,2.73,.32),Vector3(s*2.74,2.563,.32),Vector3(s*3.44,2.563,.32)],.026,10)
		for i in 7:
			f.paint(CHROME,.32,.61)
			f.bevel(Vector3(s*2.81,.234+i*.033,.394),Vector3(1.47,.012,.044),Basis.IDENTITY,.004)
		for i in 9:
			f.paint(CHROME,.46,.53)
			f.bevel(Vector3(s*3.543,.824+i*.253,.29),Vector3(.111,.221,.132),Basis.IDENTITY,.009)
	for i in 5:
		var p := Vector3((i-2)*.57,3.478,1.20)
		f.paint(CHARCOAL,.32,.58)
		f.bevel(p,Vector3(.49,.033,1.58),Basis.IDENTITY,.01)
		f.paint(COPPER,.33,.65)
		f.rod(p-Y*.015,p-Y*.046,.123,.099,18)
		f.paint(CREAM,.32,0.,2.13)
		f.rod(p-Y*.046,p-Y*.051,.074,-1.,18)
