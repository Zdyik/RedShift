extends RefCounted
## Reuse the project's geometry writer only. No station scenes, materials,
## lighting or gameplay are loaded. Each finished prop is a single surface.
const Forge = preload("res://scripts/relay_forge.gd")
const Goods = preload("street_wares.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const STONE := Color("aba696")
const SLATE := Color("5d6567")
const PAPER := Color("efd8a4")
const BRASS := Color("dfae59")
const BRONZE := Color("586b5e")
const WOOD := Color("723d26")
const DARK := Color("402620")
const PINE := Color("b07846")
const RED := Color("db3718")
const SILKS := [Color("ac2419"), Color("275166"), Color("904620")]
const ROAD := [Color("817d74"), Color("787e7b"), Color("887968")]
const STREETS := ["s_road", "s_alley", "s_plaza", "s_path"]
var _meshes := {}
var _finish := ShaderMaterial.new()
var _f: Forge
var _silk: Color
var _near: bool
var _far: bool
var _photo := false
var _period := 0

func _init() -> void:
	_finish.shader = preload("settlement_street.gdshader")
	_finish.set_shader_parameter("grain", preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	_finish.set_shader_parameter("relief", preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))

func set_photo(enabled: bool) -> void:
	if _photo == enabled: return
	_photo = enabled
	_meshes.clear()
	if enabled: preload("street_photo.gd").configure(_finish,false)
	else: _init()
	set_period(_period)

func set_period(index: int) -> void:
	_period = index
	_finish.set_shader_parameter("lamplight",[.0,.73,1.,.18][index])

func box(kind: String) -> Vector3:
	match kind:
		"s_stall": return Vector3(3.3, 2.4, 1.84)
		"s_cart": return Vector3(1.55, 1.31, 2.28)
		"s_lamp", "s_flag", "s_sign", "s_pole": return Vector3(0.38, 2.5, 0.38)
		"s_rail": return Vector3(8, 1.05, 0.24)
		"s_screen": return Vector3(12, 2.3, 0.43)
		"s_urn": return Vector3(1.51, 1.56, 1.51)
		"s_well": return Vector3(1.9, 1.18, 1.9)
		"s_pond": return Vector3(12, 0.32, 20)
		"s_terrace": return Vector3.ONE
		"s_drum": return Vector3(2.75, 3.05, 1.73)
		"s_canal": return Vector3(152, .3, 16)
		"s_bridge": return Vector3(7.8, .24, 2)
		"s_junk": return Vector3(10.8, 2.76, 2.6)
		"s_palisade": return Vector3(10, 3.17, .59)
		"s_target": return Vector3(1.68, 2.54, .66)
	return O

func mesh(kind: String, style: int, lod: int) -> Mesh:
	if kind in STREETS: lod = 2
	if kind not in ["s_stall", "s_flag", "s_sign", "s_road", "s_alley", "s_plaza", "s_path", "s_leaves"]:
		style = 0
	var key := "%s:%d:%d" % [kind, style, lod]
	if _meshes.has(key): return _meshes[key]
	_f = Forge.new()
	_silk = SILKS[style]
	_near = lod == 0
	_far = lod == 2
	match kind:
		"s_stall": _stall(style)
		"s_cart": _cart()
		"s_lamp": _post(4.14)
		"s_pole": _post(6.8)
		"s_swag": _swag()
		"s_flag": _flag()
		"s_sign": _sign()
		"s_rail": _rail()
		"s_screen": _screen()
		"s_urn": _urn()
		"s_well": _well()
		"s_pond": _pond()
		"s_field": _field()
		"s_leaves": _leaves(style)
		"s_terrace":
			_f.paint(Color("bdb5a2"), .68, 0., 0., 11)
			_f.box(Y * .5, Vector3.ONE)
		"s_drum": _drum()
		"s_canal": _canal()
		"s_bridge": _bridge()
		"s_junk": _junk()
		"s_palisade": _palisade()
		"s_target": _target()
		_:
			var index := STREETS.find(kind)
			assert(index >= 0, "Unknown street asset " + kind)
			_f.paint(ROAD[style], .71, 0., 0., 10 + index)
			_f.panel(Y * [0.052, 0.028, 0.041, 0.037][index], Vector2.ONE, Basis(X, -PI * .5))
	var data := _f.mesh()
	data.surface_set_material(0, _finish)
	_meshes[key] = data
	_f = null
	return data

func _drum() -> void:
	var centre := Y * 2.05
	var n := 20 if _near else 10
	_block(STONE, Y * .16, Vector3(3.1, .32, 1.84))
	for s: int in [-1,1]:
		_block(DARK, Vector3(1.35*s,1.81,0),Vector3(.22,3.1,.32))
		_block(WOOD, Vector3(1.35*s,.52,0),Vector3(.43,.48,1.5))
		_block(BRASS, Vector3(1.35*s,3.31,0),Vector3(.38,.15,.43))
	_block(WOOD, centre, Vector3(2.92,.23,.26))
	_f.paint(Color("aa2f1e"), .46)
	_f.turned(centre,[Vector2(1,-.75),Vector2(1.18,0),Vector2(1,.75)],n,Basis(X,PI*.5))
	for s: int in [-1,1]:
		var head := centre + Z * (.75 * s)
		_f.paint(PAPER, .7)
		_f.rod(head,head + Z * (.04 * s),1.03,1.03,n)
		if _far: continue
		_f.paint(BRASS.darkened(.2), .42, .59)
		_f.ring(head,Z,1.01,.063,n,5)
		_f.paint(RED.darkened(.35), .69)
		_f.ring(head + Z * (.042*s),Z,.5,.021,n,4)
		if _near:
			for j in 16:
				var d := Vector3(cos(j * TAU / 16),sin(j * TAU / 16),0)
				_f.paint(BRASS, .37, .51)
				_f.ball(head + .89*d + Z * (.047*s), Vector3.ONE*.047, 5, 3)

func _canal() -> void:
	_block(SLATE,Y*.145,Vector3(152,.29,16))
	_f.paint(Color("266761"),.13,.16,0.,4)
	_f.panel(Y*.303,Vector2(151.7,15.7),Basis(X,-PI*.5))
	for s: int in [-1,1]:
		_block(STONE,Vector3(75.82*s,.23,0),Vector3(.36,.46,16))
		_block(STONE,Vector3(0,.23,7.82*s),Vector3(151.28,.46,.36))
		if _far: continue
		for j in 24:
			var p := Vector3(s * (10 + j * 2.57), .317, 6.54 * sin(j * 2.39))
			_f.paint(Color("63904b").darkened(.1*(j%3)), .41)
			_f.rod(p, p + Y * .014,.35,.41,7)
			if _near and j % 3 == 0:
				_f.paint(Color("dea5ae"),.52)
				_f.ball(p + Y*.14,Vector3(.127,.16,.127),7,4)

func _bridge() -> void:
	_block(WOOD,Y*.096, Vector3(7.8,.192,2))
	for j in 5:
		_block(PINE.darkened(.21 + .06*(j%2)),Vector3(0,.21,(j-2)*.4),Vector3(7.84,.06,.385))
	for s: int in [-1,1]:
		_block(DARK,Vector3(3.54*s,-.142,0),Vector3(.32,.29,2))
		_block(BRASS,Vector3(3.78*s,.014,0),Vector3(.29,.085,2))

func _junk() -> void:
	# A shallow sampan with swept ends and a barrel-vaulted bamboo hood.
	_block(DARK,Y*.57, Vector3(9,.65,2.52))
	_block(PINE,Y*.87, Vector3(8.94,.17,2.17))
	for s: int in [-1,1]:
		_block(WOOD,Vector3(5.3*s,.98,0),Vector3(2.14,.59,2.3),Basis(Z,s*.37))
		_block(DARK,Vector3(0,1.03,s*1.21),Vector3(9.1,.32,.18))
		_block(BRASS,Vector3(0,1.2,s*1.21),Vector3(9.2,.071,.21))
	for j in 9:
		var a := j * PI / 8
		var p := Vector3(0,1.37+1.28*sin(a),1.28*cos(a))
		_block(PINE.darkened(.19 + .09*(j%2)), p,Vector3(5.6,.53,.13),Basis(X,-a))
		if _near:
			for x: float in [-2.72,-1.36,0,1.36,2.72]:
				_block(DARK,p+X*x,Vector3(.13,.56,.19),Basis(X,-a))
	_block(DARK,Vector3(4.18,2,0),Vector3(.106,2.42,.106))
	_block(WOOD,Vector3(4.65,3.12,0),Vector3(1.2,.11,.11))
	_lantern(Vector3(5.04,2.69,0),.32,false)

func _palisade() -> void:
	if _far:
		_block(WOOD,Y*1.61,Vector3(10,3.22,.52))
		return
	for j in 19:
		var p := X * ((j-9)*.524)
		var top := p + Y*(2.89 + .076 * (j % 3))
		_f.paint(WOOD.darkened(.07 * (j%4)))
		_f.rod(p,top,.256,.244,7,false)
		_f.paint(PINE)
		_f.rod(top,top + Y*.56,.244,.012,7,false)
	for s: int in [-1,1]:
		for y: float in [.77,2.33]:
			_block(DARK,Vector3(0,y,.261*s),Vector3(10,.19,.14))
			if _near:
				for j in 7:
					_f.paint(BRONZE,.53,.38)
					var p := Vector3((j-3)*1.53,y,.33*s)
					_f.rod(p,p+Z*.046*s,.061,.061,6)

func _target() -> void:
	for s: int in [-1,1]:
		_block(WOOD, Vector3(.56*s,.91,-.17),Vector3(.125,2.12,.169),Basis(Z,.264*s))
		_block(DARK, Vector3(.78*s,.13,0),Vector3(.31,.26,1.14))
	_f.paint(PINE, .82)
	_f.rod(Vector3(0,1.77,-.29),Vector3(0,1.77,.13),.94,.94,16)
	for j in 5:
		_f.paint(RED.darkened(.3) if j % 2 == 0 else PAPER)
		var p := Vector3(0,1.77,.131 + .014 * j)
		_f.rod(p,p+Z*.014,.841-j*.173,.841-j*.173,16)

func _leaves(style: int) -> void:
	# One small windrow. Its tips sit just above the 52 mm road surface.
	if _photo and _near:
		Goods.sweep(_f,Y*.055,104+style)
		Goods.sweep(_f,Vector3(1.45,.055,.43),341+style)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 412 + style
	var pigment: Color = [Color("b63e17"), Color("9f952d"), Color("94532e")][style]
	for i in (48 if _near else 13):
		var p := Vector3(rng.randf_range(-1.84, 1.84), .062, rng.randf_range(-.96, .96))
		var yaw := rng.randf() * TAU
		var length := rng.randf_range(.06, .138)
		_f.paint(pigment.lerp(Color("d18a29"), rng.randf()), .88)
		for j: int in [-1, 0, 1]:
			var b := Basis(Y, yaw + .67 * j) * Basis(X, -.08) * Basis(X, -.5 * PI)
			var long := length * (1. if j == 0 else .63)
			_f.panel(p + b.y * long * .43, Vector2(.026 + long * .15, long), b)

func _block(tint: Color, center: Vector3, size: Vector3, rotation := Basis.IDENTITY, cloth := false) -> void:
	if _photo:
		if cloth:
			_f.paint(tint,.78,0.,0.,3)
		elif tint in [BRONZE,BRASS]:
			_f.paint(tint,.46,.62)
		elif tint in [STONE,SLATE] or tint.s < .2:
			_f.paint(tint,.78,0.,0.,2)
		else:
			_f.paint(tint,.72,0.,0.,1)
	else:
		_f.paint(tint, .64)
	_f.box(center, size, rotation)

func _foot(h: float) -> void:
	_block(WOOD, Y * h * .5, Vector3(.17, h, .17))
	if _far: return
	_block(SLATE, Y * .21, Vector3(.39, .42, .39))
	if _near:
		_block(STONE, Y * .42, Vector3(.43, .11, .43))
		_block(STONE.darkened(.32), Y * .11, Vector3(.51, .18, .51))
		_f.paint(BRASS, .36, .49)
		for y: float in [.53, .68, h - .07, h - .27]:
			_f.box(Y * y, Vector3(.188, .06, .188))
		_f.ball(Y * (h + .08), Vector3(.101, .13, .101), 8, 4)

func _lantern(c: Vector3, r: float, ribs: bool) -> void:
	_f.paint(RED, .52, 0., 1.53, 6)
	if _far:
		_f.rod(c - Y * r, c + Y * r, r, r, 5, false)
		return
	if _photo and _near:
		_f.ball(c,r*Vector3(1,1.19,1),18 if ribs else 12,11 if ribs else 8)
	else:
		_f.ball(c, r * Vector3(1, 1.19, 1), 12 if ribs else 7, 7 if ribs else 4)
	if not _near: return
	_f.paint(BRASS, .32, .36)
	for s: int in [-1, 1]:
		_f.rod(c + Y * (s * r), c + Y * (s * 1.28 * r), .56 * r, .48 * r, 8)
		if ribs: _f.ring(c + Y * (.74 * s * r), Y, .79 * r, r * .036, 12, 4)
	_f.paint(RED.darkened(.21), .81)
	if not _photo:
		_f.rod(c - Y * 1.21 * r, c - Y * 2.06 * r, .038 * r, .175 * r, 6)
		return
	_f.rod(c-Y*r*1.22,c-Y*r*1.57,.042*r,.036*r,6)
	_f.paint(BRASS.darkened(.31),.42,.54)
	_f.ring(c-Y*r*1.32,Y,r*.36,r*.038,14,4)
	_f.ball(c-Y*r*1.54,Vector3.ONE*.123*r,8,4)
	for j in 12:
		var out := Basis(Y,TAU*j/12.).x
		_f.paint(RED.darkened(.19+.21*absf(cos(j*3.1))),.81)
		_f.rod(c+r*(out*.058-Y*1.59),c+r*(out*.16-Y*(2.18+.09*sin(7.*j))+X*.07),r*.026,r*.04,4)

func _post(h: float) -> void:
	_foot(h)
	if h > 6.: return
	_block(DARK, Vector3(0, 3.89, .45), Vector3(.14, .14, 1.52))
	_lantern(Vector3(0, 3.15, .93), .45, true)
	if not _near: return
	_block(WOOD, Vector3(0, 3.61, .28), Vector3(.1, .11, .78), Basis(X, -.74))
	_f.paint(BRASS, .31, .46)
	_f.rod(Vector3(0, 3.61, .93), Vector3(0, 3.91, .93), .027)
	_f.box(Vector3(0, 3.89, 1.19), Vector3(.17, .17, .07))

func _swag() -> void:
	var previous := Vector3(-8, 6.5, 0)
	for i in range(1, 13):
		var x := (i - 6) * (8. / 6.)
		var p := Vector3(x, 5.22 + .020 * x * x, 0)
		_f.paint(DARK)
		_f.rod(previous, p, .025, .025, 4, false)
		if i % 2 == 1: _lantern(p - Y * .43, .33, false)
		previous = p

func _flag() -> void:
	_foot(6.62)
	_block(BRASS, Vector3(.89, 6.24, 0), Vector3(2.4, .089, .089))
	# Split vertical cloth into strips so its lower edge ripples in the wind.
	var strips := 14 if _near else 5
	for j in strips:
		var h := 3.84 / strips
		var p := Vector3(1.01, 6.19 - h * (.5 + j), 0)
		_f.paint(_silk, .76, 0., 0., 5)
		_f.box(p, Vector3(1.56, h, .021))
		if _near:
			_f.paint(BRASS, .62, 0., 0., 5)
			for s: int in [-1, 1]:
				_f.box(p + X * (.706 * s), Vector3(.046, h, .03))
	if _far: return
	_f.paint(BRASS, .64, 0., 0., 5)
	for y: float in [6.06, 5.94, 2.64, 2.52]:
		_f.box(Vector3(1.01, y, 0), Vector3(1.56, .044, .031))
	var centre := Vector3(1.01, 4.62, 0)
	_f.ring(centre, Z, .51, .036, 24, 4)
	_f.ring(centre + X * .047, Z, .36, .084, 16, 4, 0.84, 5.41)
	_f.box(centre + X * .19, Vector3(.18, .18, .053), Basis(Z, PI * .25))
	for i in 5:
		_f.paint(_silk, .79, 0., 0., 5)
		_f.box(Vector3(.39 + .31 * i, 2.14, 0), Vector3(.245, .468, .02))

func _sign() -> void:
	_foot(2.89)
	_block(WOOD, Vector3(.51, 2.72, 0), Vector3(1.48, .105, .115))
	_block(_silk, Vector3(.66, 1.93, 0), Vector3(.89, 1.56, .11))
	if not _near: return
	_f.paint(BRASS, .39, .34)
	for s: int in [-1, 1]:
		_f.box(Vector3(.66 + s * .4, 1.93, 0), Vector3(.043, 1.56, .135))
		_f.box(Vector3(.66, 1.93 + s * .73, 0), Vector3(.89, .047, .135))
	# 茶 drawn as inset gold strokes, readable from either side.
	var strokes := [[-3, -4, 3, -4], [-2, -5, -1.6, -3], [2, -5, 1.5, -3],
			[.25, -3, -3.3, -.1], [-.2, -2.5, 3.3, -.15], [-2.4, 1, 2.4, 1],
			[0, -.32, 0, 4.5], [-.73, 2, -2.9, 4], [.84, 2, 2.9, 4]]
	for stroke in strokes:
		var a := Vector3(stroke[0], -stroke[1], 0) * .099 + Vector3(.66, 1.93, 0)
		var b := Vector3(stroke[2], -stroke[3], 0) * .099 + Vector3(.66, 1.93, 0)
		_f.box((a + b) * .5, Vector3((b-a).length(), .078, .135), Basis(Z, atan2(b.y-a.y,b.x-a.x)))

func _rail() -> void:
	for x: float in [-3.89, 0, 3.89]:
		_block(STONE, Vector3(x, .59, 0), Vector3(.22, 1.18, .22))
		if _near:
			_block(STONE, Vector3(x, 1.16, 0), Vector3(.28, .09, .28))
			_f.ball(Vector3(x, 1.27, 0), Vector3(.117, .141, .117), 8, 4)
	_block(STONE, Y * .95, Vector3(7.82, .14, .17))
	if _far: return
	_block(STONE.darkened(.22), Y * .22, Vector3(7.8, .27, .16))
	if _near:
		for j in 8:
			var p := Vector3(-3.42 + .975 * j, .62, 0)
			for sign_x: int in [-1, 1]:
				_block(STONE, p + X * .21 * sign_x, Vector3(.067, .69, .084), Basis(Z, sign_x * .68))

func _screen() -> void:
	_block(Color("d2c5a6"), Y * 1.15, Vector3(12, 2.26, .37))
	_block(SLATE.darkened(.41), Y * 2.34, Vector3(12, .22, .75))
	if _far: return
	_block(SLATE, Y * .18, Vector3(12, .36, .45))
	for x: int in [-5, 0, 5]:
		_block(WOOD, Vector3(x, 1.21, 0), Vector3(.21, 2.12, .44))
	if _near:
		_f.paint(SLATE.darkened(.24), .68)
		for i in 46:
			var p := Vector3(-5.85 + .26 * i, 2.45, 0)
			_f.rod(p - Z * .4, p + Z * .4, .065, .065, 6)

func _stall(style: int) -> void:
	_block(WOOD, Y * .43, Vector3(3.26, .86, 1.67))
	_block(PINE, Y * .88, Vector3(3.49, .11, 1.86))
	for s: int in [-1, 1]:
		_block(DARK, Vector3(s * 1.56, 1.72, -.76), Vector3(.11, 1.57 if _photo else 2.18, .11))
		_block(DARK, Vector3(s * 1.56, 1.53, .72), Vector3(.11, 1.8, .11))
		if _photo and _near:
			for strip in 10:
				var p := Vector3(0,2.782-(strip+.5)*.0384,(strip+.5)*s*.114)
				p.y -= .081*sin(PI*(strip+.5)/10.)
				var tilt := atan((.0384+.02545*cos(PI*(strip+.5)/10.))/.114)
				_block(_silk,p,Vector3(3.92,.023,.126/cos(tilt)),Basis(X,tilt*s),true)
		else:
			_block(_silk, Vector3(0, 2.59, s * .57), Vector3(3.92, .085, 1.23), Basis(X, .32 * s),true)
	if _far: return
	for j in 8:
		var c := Vector3(-1.68 + j * .48, 2.42, 1.10)
		_block(_silk.lightened(.13) if j % 2 == 0 else _silk, c - Y * .13, Vector3(.48, .31, .047), Basis.IDENTITY,true)
		if _near: _block(PAPER, c - Y * .236, Vector3(.46, .034, .052),Basis.IDENTITY,true)
	if not _near: return
	for s: int in [-1, 1]:
		if _photo:
			_block(PINE,Vector3(0,2.387,s*1.086),Vector3(3.82,.067,.084))
			_block(DARK,Vector3(s*1.56,2.212,.438),Vector3(.068,.72,.068),Basis(X,.81))
		else:
			_block(PINE, Vector3(s * 1.56, 1.72, .68), Vector3(.11, 2.12, .11))
		_lantern(Vector3(s * 1.56, 1.95, 1.11), .154, false)
	for j in 9:
		_block(PINE.darkened(.23 + .045 * (j % 3)), Vector3(-1.44 + j * .36, .45, .841), Vector3(.34, .69, .042))
	if _photo:
		# Different trades, within the original footprint of each stall.
		var top := Vector3(0,.935,.18)
		if style == 0:
			Goods.steamer(_f,top-X*.95,2)
			Goods.cakes(_f,top)
			Goods.steamer(_f,top+X*.95,1)
		elif style == 1:
			Goods.fish_board(_f,top-X*.95)
			Goods.tea(_f,top)
			Goods.cakes(_f,top+X*.95)
		else:
			Goods.tea(_f,top-X*.95)
			for j in [1,2]:
				var box := Vector3(j-1,1,.23)
				_block(PINE.darkened(.21),box,Vector3(.96,.16,.91))
				for s in [-1.,1.]:
					_block(PINE,box+Z*.44*s+Y*.068,Vector3(.96,.097,.06))
				_produce(box,Color("cb6b32") if j==1 else Color("bca048"),j)
		# Iron studs and straps, cloth ties and a strip of bound bamboo.
		for s in [-1.,1.]:
			_f.paint(Color("452f25"),.46,.63)
			var corner := Vector3(s*1.506,.448,.877)
			_f.bevel(corner,Vector3(.057,.76,.017),Basis.IDENTITY,.005)
			for j in 4:
				_f.ball(corner+Vector3(0,j*.208-.312,.01),Vector3(.014,.014,.009),7,4)
			_f.paint(Color("b79761"),.87,0.,0.,19)
			for i in 4: _f.ring(Vector3(s*1.56,2.155+i*.016,.72),Y,.082,.01,9,4)
		return
	for j in 3:
		var c := Vector3(j - 1, 1, .23)
		_block(PINE.darkened(.21), c, Vector3(.96, .16, .91))
		for s: int in [-1, 1]:
			_block(PINE, c + Vector3(0, .068, s * .44), Vector3(.96, .097, .06))
		var tint: Color = [Color("d45927"), Color("ca9230"), Color("a8ba5d")][(j + style) % 3]
		for k in 6:
			_f.paint(tint.darkened(.08 * (k % 2)), .48)
			_f.ball(c + Vector3(.263 * (k % 3 - 1), .17, .15 if k < 3 else -.15),
					Vector3(.135,.127,.136), 6, 4)

func _produce(c: Vector3,tint: Color,bin: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = bin*1891+201
	for k in 18:
		var high := k >= 12
		var x := (k%3-1)*.205 if high else (k%4-1.5)*.211
		var z := (k%2-.5)*.185 if high else (k/4-1)*.223
		var p := c + Vector3(x+rng.randf_range(-.017,.017),.321 if high else .177,z+rng.randf_range(-.014,.014))
		var r := rng.randf_range(.083,.114)
		_f.paint(tint.darkened(rng.randf_range(.06,.32)),.62)
		_f.ball(p,Vector3(r,r*.95,r*.94),8,5)
		if k%3: continue
		var tip := p+Y*r*.94
		_f.paint(Color("485534"),.87)
		_f.ball(tip+X*.03,Vector3(.055,.011,.029),5,3,Basis(Z,.29))

func _cart() -> void:
	_block(WOOD, Y * .58, Vector3(1.22,.13,2.18))
	_block(PINE, Vector3(0,.94,-.24), Vector3(1.17,.69,1.51))
	for s: int in [-1, 1]:
		_block(WOOD, Vector3(.5 * s,.47,1.4), Vector3(.11,.11,2.26), Basis(X,.344))
		var centre := Vector3(.717 * s,.52,-.13)
		_f.paint(DARK, .71)
		if _near:
			_f.ring(centre, X, .481, .056, 24, 6)
			_f.rod(centre - .17 * X, centre + .14 * X, .095)
			for j in 6:
				_f.box(centre, Vector3(.062,.944,.049), Basis(X,PI * j / 6.))
			for j in 4:
				var c := Vector3(.59 * s,.7 + j * .159,-.24)
				_block(PINE.darkened(.08 * (j % 2)), c, Vector3(.061,.149,1.51))
			for j in 3:
				_block(BRONZE, Vector3(.62 * s,.94,-.81 + j * .5), Vector3(.04,.74,.095))
		else:
			_f.rod(centre - X * .056, centre + X * .056, .511, .511, 8)
	if _near:
		for j in 3:
			_f.paint(PAPER.darkened(.2 + .06 * (j % 2)), .76)
			_f.ball(Vector3(0,1.31,-.69 + j * .44), Vector3(.51,.196,.257), 9, 5)

func _urn() -> void:
	# Three-legged bronze incense vessel, with loop handles above the lip.
	_f.paint(STONE.darkened(.27), .73)
	_f.rod(O, Y * .28, .95, .88, 8)
	_f.paint(BRONZE, .38, .54)
	if _far:
		_f.rod(Y * .28, Y * 1.51, .41, .84, 7)
		return
	for j in 3:
		var d := Vector3(cos(j * TAU / 3.), 0, sin(j * TAU / 3.))
		_f.rod(d * .57 + Y * .26, d * .44 + Y * .89, .091, .18, 8)
	_f.turned(O,[Vector2(.01,.71),Vector2(.52,.73),Vector2(.84,.96),
			Vector2(.77,1.25),Vector2(.69,1.39),Vector2(.81,1.51)], 20 if _near else 9)
	_f.paint(Color("725542"), .87)
	_f.rod(Y * 1.44, Y * 1.48, .79, .79, 12)
	_f.paint(BRASS.darkened(.22), .37, .56)
	for s: int in [-1, 1]:
		_f.ring(Vector3(.73 * s,1.54,0), X, .262, .058, 14 if _near else 7, 5)
	if _near:
		for h: float in [.96, 1.45]: _f.ring(Y * h, Y, .825 if h < 1. else .77, .048, 24, 5)
		for j in 17:
			var ang := j * 2.4
			var p := Vector3(.28 * cos(ang), 1.47, .28 * sin(ang))
			var tip := p + Y * (.52 + .057 * (j % 5)) + Vector3(.13 * cos(ang), 0, .13 * sin(ang))
			_f.paint(WOOD)
			_f.rod(p, tip, .012, .012, 4, false)
			_f.paint(Color("f7681e"), .8, 0., 2.7)
			_f.rod(tip, tip + .029 * Y, .012, .012, 4)

func _well() -> void:
	_f.paint(SLATE)
	_f.rod(O, Y * .92, .96, .96, 10)
	_f.paint(STONE)
	_f.rod(Y * .92, Y * 1.05, 1.04, 1.04, 10)
	if _far: return
	_f.paint(Color("1b3635"), .12)
	_f.rod(Y * 1.05, Y * 1.06, .81, .81, 12)
	_f.paint(WOOD)
	_f.rod(-X * 1.38 + Y * 2.09, X * 1.38 + Y * 2.09, .088, .088, 9)
	for s: int in [-1, 1]:
		_block(DARK, Vector3(s * 1., 1.19, 0), Vector3(.16,2.38,.16))
	if _near:
		_f.paint(PINE)
		for j in 8: _f.ring(Vector3(-.14 + .038 * j,2.09,0), X, .096, .021, 10, 4)
		_f.rod(Vector3(0, 2.09, .095), Vector3(0, 1, .095), .021)

func _pond() -> void:
	_block(SLATE, Y * .15, Vector3(12, .3, 20))
	_f.paint(Color("326860"), .13, .17, 0., 4)
	_f.panel(Y * .311, Vector2(11.7,19.7), Basis(X, -PI * .5))
	for s: int in [-1, 1]:
		_block(STONE, Vector3(s * 5.84, .32, 0), Vector3(.32,.16,20))
		_block(STONE, Vector3(0,.32,s * 9.84), Vector3(11.68,.16,.32))
	if _far: return
	for j in (35 if _near else 10):
		var d := j * 2.4
		var p := Vector3(3.89 * sin(d) + .76 * cos(j * .27), .32 + .012 * (j % 3), 7.8 * cos(d))
		_f.paint(Color("678a49").darkened(.12 * (j % 3)), .41)
		_f.rod(p, p + Y * .013, .26, .37, 7)
		if _near and j % 4 == 0:
			_f.paint(Color("e8a49c"), .57)
			_f.ball(p + Y * .146, Vector3(.115,.139,.115), 7, 5)

func _field() -> void:
	_block(Color("62492e"), Y * .04, Vector3(12,.08,20))
	for j in 10:
		var p := Vector3(-5.4 + j * 1.2, .11, 0)
		_block(Color("798043").darkened(.09 * (j % 3)), p, Vector3(.82,.21,19.5))
		if _near:
			_f.paint(Color("949940").darkened(.06 * (j % 4)))
			for k in 6:
				var c := p + Vector3(0, .23, (k - 2.5) * 3.21)
				_f.rod(c - Z * 1.6, c + Z * 1.6, .36, .36, 6)
