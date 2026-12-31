extends RefCounted
## Reuse the project's geometry writer only. No station scenes, materials,
## lighting or gameplay are loaded. Each finished prop is a single surface.
const Forge = preload("res://scripts/relay_forge.gd")
const Goods = preload("street_wares.gd")
const Frontage = preload("avenue_trades.gd")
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
var _lamp_seats := PackedVector4Array()
var _far: bool
var _photo := false
var _period := 0

func _init() -> void:
	_finish.shader = preload("settlement_street.gdshader")
	_finish.set_shader_parameter("grain", preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	_finish.set_shader_parameter("relief", preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	_finish.set_shader_parameter("tea_sheet",preload("materials/artisan/tea.png"))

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
		"s_loading": return Vector3(3.48,1.24,1.69)
		"s_dyer": return Vector3(4.05,1.96,1.27)
		"s_tea_rest": return Vector3(2.41,.72,1.25)
		"s_court_seat": return Vector3(2.94,.83,.82)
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
	if kind not in ["s_stall", "s_flag", "s_sign", "s_road", "s_alley", "s_plaza", "s_path", "s_leaves"] and not (_photo and kind=="s_terrace" and lod==0):
		style = 0
	var key := "%s:%d:%d" % [kind, style, lod]
	if _meshes.has(key): return _meshes[key]
	_f = Forge.new()
	_silk = SILKS[style]
	_near = lod == 0
	_far = lod == 2
	match kind:
		"s_stall": _stall(style)
		"s_loading": Frontage.loading(_f,_near)
		"s_tea_rest": Frontage.tea(_f,_near)
		"s_court_seat": Frontage.seat(_f,_near)
		"s_dyer":
			Frontage.silk(_f,_near)
			if not _far:_lantern(Vector3(1.81,2.83,.512),.22,_near,1)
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
		"s_drain": _drain()
		"s_treepit": _treepit()
		"s_terrace":
			if _photo and _near:
				preload("worn_steps.gd").terrace(_f,style)
			else:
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
			if index==0 and _photo:
				_roadbed()
			else:
				_f.panel(Y * [0.052, 0.028, 0.041, 0.037][index], Vector2.ONE, Basis(X, -PI * .5))
	var data := _f.mesh()
	if not _lamp_seats.is_empty():
		# Street posts already own a key and a warm source. Only collect
		# the extra lamps on stalls, rigging and the overhead festoons.
		if kind!="s_lamp": data.set_meta(&"jing_shades",_lamp_seats)
		_lamp_seats = PackedVector4Array()
	data.surface_set_material(0, _finish)
	_meshes[key] = data
	_f = null
	return data

func _drum() -> void:
	if _photo:
		_hide_drum()
		return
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

func _hide_drum() -> void:
	var c := Y*2.05
	var n := 64 if _near else (36 if not _far else 18)
	_f.paint(STONE,.85,0.,0.,2)
	_f.bevel(Y*.16,Vector3(3.1,.32,1.84),Basis.IDENTITY,.042)
	for side: float in [-1.,1.]:
		var foot := X*side*1.35
		_f.paint(DARK,.71,0.,0.,1)
		_f.bevel(foot+Y*1.81,Vector3(.233,3.1,.323),Basis.IDENTITY,.023)
		_f.bevel(foot+Y*.482,Vector3(.416,.324,1.56),Basis.IDENTITY,.043)
		_f.bevel(foot+Y*.703,Vector3(.336,.152,1.28),Basis.IDENTITY,.022)
		for end: float in [-1.,1.]:
			_f.bevel(foot+Y*.954+Z*end*.316,Vector3(.146,.777,.15),Basis(X,-end*.59),.015)
		_f.paint(Color("97703e"),.39,.64)
		for h: float in [.83,3.22]:
			_f.bevel(foot+Y*h,Vector3(.272,.088,.361),Basis.IDENTITY,.014)
		_f.bevel(foot+Y*3.355,Vector3(.319,.117,.422),Basis.IDENTITY,.027)
		_f.rod(c+X*side*1.115,c+X*side*1.52,.122,.122,12)
		_f.rod(c+X*side*1.484,c+X*side*1.573,.171,.109,10)
	_f.pivot = Vector2(1.,0.)
	_f.paint(Color("9c2e1e"),.49,0.,0.,32)
	_f.turned(c,[Vector2(1.,-.75),Vector2(1.088,-.532),Vector2(1.154,-.268),
		Vector2(1.175,0.),Vector2(1.154,.268),Vector2(1.088,.532),Vector2(1.,.75)],n,Basis(X,PI*.5))
	for s: float in [-1.,1.]:
		var head := c+Z*.75*s
		_f.pivot = Vector2(0.,0.)
		_f.paint(Color("d0aa73"),.75,0.,0.,32)
		_f.rod(head,head+Z*s*.049,1.014,1.014,n)
		_f.turned(head,[Vector2(1.108,-.187),Vector2(1.069,-.066),
			Vector2(1.045,.032),Vector2(1.011,.05)],n,Basis(X,s*PI*.5))
		_f.pivot = Vector2.INF
		if _far: continue
		_f.paint(Color("443227"),.54,.25)
		_f.ring(head-Z*s*.188,Z,1.109,.025,n,5)
		_f.paint(Color("9e6231"),.43,.53)
		_f.ring(head-Z*s*.225,Z,1.103,.014,n,5)
		_f.ring(head-Z*s*.404,Z,1.144,.018,n,5)
		var count := 36 if _near else 18
		for j in count:
			var d := X.rotated(Z,j*TAU/count)
			_f.paint(Color("483427"),.47,.59)
			var tack := head+d*1.081-Z*s*.108
			_f.rod(tack-d*.012,tack+d*.021,.046,.038,8)
			_f.ball(tack+d*.021,Vector3.ONE*.032,7,4)
			if _near:
				_f.paint(Color("9c682c"),.39,.67)
				_f.ball(head+d*.962+Z*s*.049,Vector3(.022,.022,.016),7,4)
	_f.pivot = Vector2.INF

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
	if _photo:
		_reed_target()
		return
	for s: int in [-1,1]:
		_block(WOOD, Vector3(.56*s,.91,-.17),Vector3(.125,2.12,.169),Basis(Z,.264*s))
		_block(DARK, Vector3(.78*s,.13,0),Vector3(.31,.26,1.14))
	_f.paint(PINE, .82)
	_f.rod(Vector3(0,1.77,-.29),Vector3(0,1.77,.13),.94,.94,16)
	for j in 5:
		_f.paint(RED.darkened(.3) if j % 2 == 0 else PAPER)
		var p := Vector3(0,1.77,.131 + .014 * j)
		_f.rod(p,p+Z*.014,.841-j*.173,.841-j*.173,16)

func _reed_target() -> void:
	var c := Vector3(0,1.77,0)
	var n := 48 if _near else (32 if not _far else 16)
	_f.paint(DARK,.74,0.,0.,1)
	for s: float in [-1.,1.]:
		_f.bevel(Vector3(.56*s,.91,-.218),Vector3(.135,2.11,.16),Basis(Z,.264*s),.013)
		_f.bevel(Vector3(.78*s,.13,0),Vector3(.29,.229,1.1),Basis.IDENTITY,.024)
		_f.bevel(Vector3(.781*s,.39,-.007),Vector3(.105,.623,.125),Basis(X,-.72),.01)
	_f.bevel(c-Y*1.17-Z*.24,Vector3(1.61,.128,.109),Basis.IDENTITY,.016)
	_f.paint(Color("a78041"),.84,0.,0.,14)
	_f.rod(c-Z*.174,c+Z*.093,.935,.942,n)
	_f.pivot = Vector2(2.,0.)
	_f.paint(Color("c29454"),.82,0.,0.,32)
	_f.rod(c+Z*.086,c+Z*.148,.946,.913,n)
	_f.pivot = Vector2.INF
	if _far: return
	_f.paint(Color("754027"),.85,0.,0.,19)
	for h in [-.139,.034,.115]:
		_f.ring(c+Z*h,Z,.927,.032,n,5)
	_f.paint(Color("c4a16a"),.82,0.,0.,19)
	for j in 12:
		var ray := X.rotated(Z,j*TAU/12.)
		var start := c+ray*.886+Z*.161
		_f.rod(start,c+ray*.969+Z*.034,.018,.02,6)
		_f.rod(c+ray*.969+Z*.034,c+ray*.951-Z*.143,.019,.02,6)
		if _near:
			for k in 3:
				var tip := start+ray*(.079+.051*cos(j*5.+k))+ray.cross(Z)*(.054*sin(2.*j+9.*k))
				_f.rod(start,tip,.009,.001,4,false)

func _treepit() -> void:
	# The stone curb rises 9 cm above the slabs. All trees in one street
	# block share this prototype. The soil shader varies in world space.
	_f.paint(Color("644732"),.94,0.,0.,24)
	_f.box(Y*.045,Vector3(1.93,.089,1.93))
	for side in 4:
		var turn := Basis(Y,side*PI*.5)
		for j in 3:
			var stone := turn*Vector3((j-1)*.696-.089,.071,1.04)
			_f.paint(STONE.darkened(.24+.1*sin(side*2.+j)),.81,0.,0.,2)
			_f.bevel(stone,Vector3(.687,.157+.011*sin(j*1.2+side),.178),turn,.018)
	if not _near: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4974
	for i in 48:
		var a := Basis(Y,PI*.5*(i%4))
		var p := a*Vector3(rng.randf_range(-.86,.86),.088,rng.randf_range(.62,.92))
		_f.paint(Color("79603a").darkened(rng.randf_range(.02,.5)),.89)
		_f.ball(p,Vector3(.062,.021,.04)*rng.randf_range(.55,1.2),5,3,a)
		if i%3: continue
		for j in 6:
			var d := Basis(Y,j*2.4+i)
			var h := rng.randf_range(.054,.201)
			_f.paint(Color("657236").darkened(.3*absf(cos(i+j))),.76)
			_f.rod(p,p+(d.x*.64+Y)*h,.012,.0008,3,false)

func _roadbed() -> void:
	# The central paving and the two shoulders share one draw. Measurements
	# between the outside vertices stay in metres for both street widths.
	var profile := PackedVector2Array([Vector2(-14.5,.052)])
	for center: float in [-5.76,5.76]:
		for v in [Vector2(-.23,.052),Vector2(-.145,.058),Vector2(-.117,.05),
				Vector2(-.096,.012),Vector2(.096,.012),Vector2(.117,.05),
				Vector2(.145,.058),Vector2(.23,.052)]:
			profile.append(v+Vector2(center,0.))
	profile.append(Vector2(14.5,.052))
	for j in range(1,profile.size()):
		var a := profile[j-1]
		var b := profile[j]
		var n := Vector3(a.y-b.y,b.x-a.x,0.).normalized()
		var k := _f._pos.size()
		for v in [a,b]:
			for z in [-.5,.5]:
				_f._v(Vector3(v.x/29.,v.y,z),n,Vector2(v.x,z),Vector2.ONE)
		_f._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	# A shallow runnel sits on the 12 mm invert below the crossing
	# grates (22.5 mm underside). Keep the meniscus in the road batch.
	for center: float in [-5.76,5.76]:
		var k := _f._pos.size()
		for side: float in [-.099,-.086,.086,.099]:
			for z: float in [-.5,.5]:
				var y := .02 if absf(side)>.09 else .016
				_f._v(Vector3((center+side)/29.,y,z),Y,Vector2(side,z),Vector2(3.,1.))
		for j in 3:
			var a := k+j*2
			_f._idx.append_array(PackedInt32Array([a,a+2,a+1,a+1,a+2,a+3]))

func _drain() -> void:
	# Slotted stone crossing, shallow enough to avoid an extra stair collider.
	for end: float in [-1.,1.]:
		_f.paint(Color("696659"),.84,0.,0.,2)
		_f.box(Vector3(0,.04,end*.51),Vector3(.28,.05,.079))
		_f.paint(Color("514f43"),.82,0.,0.,2)
		_f.box(Vector3(end*.147,.055,0),Vector3(.061,.031,1.056))
	for j in 8:
		var p := Vector3(0,.047,(j-3.5)*.119)
		_f.paint(Color("868171").darkened(.2*absf(sin(j*1.42))),.7,0.,0.,2)
		var size := Vector3(.248,.049,.089+.005*sin(j*3.2))
		if _near:
			_f.soft_box(p,size,.006)
		else:
			_f.box(p,size)
	if _near:
		Goods.sweep(_f,Vector3(-.59,.055,.76),963,true)
		Goods.sweep(_f,Vector3(-.81,.054,-1.17),936,true)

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
		if _photo:
			_f.turned(Y*h,[Vector2(.089,.0),Vector2(.102,.027),Vector2(.074,.053),
					Vector2(.101,.092),Vector2(.091,.141),Vector2(.042,.179),Vector2(.009,.236)],14)
			_f.ring(Y*(h+.039),Y,.089,.012,14,5)
		else:
			_f.ball(Y * (h + .08), Vector3(.101, .13, .101), 8, 4)

func _lantern(c: Vector3, r: float, ribs: bool, swatch := 0) -> void:
	_f.paint(RED, .52, 0., 1.53, 6)
	if _photo:
		if _near: _lamp_seats.append(Vector4(c.x,c.y-.11*r,c.z,r))
		# The join in the paper is behind the lamp. Keep a continuous
		# metric chart for the fibre normals and unwrap the art separately.
		var sides := 24 if _near else (6 if _far else 12)
		var rings := 16 if _near else (2 if _far else 6)
		var profile := []
		for i in rings+1:
			var t := 2.*i/rings-1.
			profile.append(Vector2(r*(.47+.53*pow(1.-t*t,.74)),t*r*1.09))
		var start := _f._pos.size()
		_f.turned(c,profile,sides,Basis(Y,PI*.5))
		for row in rings+1:
			var v := 1.-float(row)/rings
			for j in sides+1:
				var u := 1.-float(j)/sides
				var k := start+row*(sides+1)+j
				_f._uv[k] = Vector2(u*TAU*r,(.5-v)*2.18*r)
				_f._uv2[k] = Vector2(swatch*2.+u,v)
	elif _far:
		_f.rod(c - Y * r, c + Y * r, r, r, 5, false)
		return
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
	const PAPERS := [0,1,2,1,0,2]
	var previous := Vector3(-8, 6.5, 0)
	for i in range(1, 13):
		var x := (i - 6) * (8. / 6.)
		var p := Vector3(x, 5.22 + .020 * x * x, 0)
		_f.paint(DARK)
		_f.rod(previous, p, .025, .025, 4, false)
		if i % 2 == 1:
			if _photo:
				var r := .283+.041*cos(i*2.15)
				var drop := .21+.098*sin(2.39*i)
				_f.paint(DARK,.81)
				_f.rod(p,p-Y*drop,.014,.013,5,false)
				_lantern(p-Y*(drop+r*1.23),r,false,PAPERS[i >> 1])
			else: _lantern(p - Y * .43, .33, false)
		previous = p

func _flag() -> void:
	_foot(6.62)
	if _photo:
		if _near:
			_hanging_banner()
		else:
			_block(WOOD,Vector3(.89,6.24,0),Vector3(2.4,.103,.103))
			_banner_sheet(2 if _far else 10,5 if _far else 9)
		return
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

func _hanging_banner() -> void:
	# Round timber arm, two bronze sleeves, then six loops taking the weight
	# of one continuous sheet. Its bound hems share the cloth's vertices.
	var bar := Y*6.24
	_f.paint(WOOD,.71,0.,0.,1)
	_f.rod(bar-X*.31,bar+X*2.09,.059,.048,10)
	_f.paint(BRASS,.46,.63)
	for end: float in [-.31,1.93]:
		_f.rod(bar+X*end,bar+X*(end+.16),.066,.063,12)
		_f.ring(bar+X*(end+.036),X,.063,.009,12,5)
		_f.ring(bar+X*(end+.127),X,.063,.009,12,5)
	for j in 6:
		var x := .23+j*.312
		_f.paint(BRONZE,.51,.53)
		_f.ring(bar+X*x-Y*.026,X,.079,.013,10,5)
		_f.paint(_silk.darkened(.24),.76,0.,0.,5)
		_f.soft_box(Vector3(x,6.112,0.),Vector3(.061,.163,.028),.007)
	_banner_sheet(20,20)

func _banner_sheet(cols: int, rows: int) -> void:
	# UV2 distinguishes the complete, printed length of silk from the
	# unprinted straps and tails, which use the same wind and ground dye.
	_f.paint(_silk,.78,0.,0.,5)
	for j in rows+1:
		for i in cols+1:
			var u := float(i)/cols
			var v := float(j)/rows
			var fold := 5.*TAU*u
			var hang := sin(fold*.5)
			var sag := .047*hang*hang*(1.-v)
			var z := .032*(1.-.65*v)*sin(fold)
			var point := Vector3(.23+1.56*u,6.153-v*3.803-sag,z)
			var n := Vector3(-.64*(1.-.65*v)*cos(fold),-.005*hang,1.).normalized()
			var k := _f._pos.size()
			_f._v(point,n,Vector2(point.x-1.01,point.y-4.252),Vector2(10.+u,v))
			if i and j: _cloth_quad(k,cols)
	if _far: return
	for i in 5:
		_f.box(Vector3(.39+.31*i,2.143,0),Vector3(.239,.46+.034*sin(i*4.1),.013))

func _cloth_quad(k: int, cols: int) -> void:
	var a := k-cols-2
	_f._idx.append_array(PackedInt32Array([a,a+1,k,a,k,k-1]))

func _sign() -> void:
	_foot(2.89)
	_block(WOOD, Vector3(.51, 2.762, 0), Vector3(1.48, .105, .115))
	# Each side has its own left-to-right chart so the brushwork
	# reads correctly from both directions along the street. The
	# original 3:8 proportions include a hand-painted border.
	var start := _f._pos.size()
	var centre := Vector3(.66,1.873,0)
	var size := Vector3(.61,1.593,.11)
	_f.paint(DARK,.65,0.,0.,1)
	if _near:
		_f.bevel(centre,size,Basis.IDENTITY,.011)
	else:
		_f.box(centre,size)
	_f.paint(DARK,.65,0.,0.,8)
	for i in range(start,_f._pos.size()):
		if absf(_f._nor[i].z)<.999: continue
		_f._pay[4*i+3] = _f._p[3]
		_f._uv2[i] = Vector2(.5,.5)+_f._uv[i]/(_f._uv2[i]*Vector2(2.,-2.))
	_f.paint(BRONZE,.38,.55)
	for s: int in [-1,1]:
		var hanger := Vector3(.66+s*.187,2.698,0)
		_f.rod(hanger-Y*.06,hanger+Y*.06,.014,.014,8)
		if not _near: continue
		_f.ring(hanger,Y,.021,.006,12,5)
		for t: int in [-1,1]:
			var pin := centre+Vector3(s*.277,t*.767,0)
			_f.rod(pin-Z*.061,pin+Z*.061,.011,.011,8)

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

func _market_cloth(side: int) -> void:
	# One chart for the entire roof across the ridge and down both
	# eaves. The central four drops carry a second, panoramic imprint.
	var cols := 24 if _near else (2 if _far else 8)
	var rows := 9 if _near else (2 if _far else 4)
	_f.paint(_silk,.79,0.,0.,9)
	for j in rows+1:
		var t := float(j)/rows
		var slack := .081*sin(PI*t)
		for i in cols+1:
			var u := float(i)/cols
			var wave := 8.*TAU*u+side*.91+t*.83
			var crease := slack*.148*sin(wave)
			var drop := .384*t+slack+crease
			var p := Vector3(side*(3.92*u-1.96),2.782-drop,side*1.14*t)
			var dx := side*slack*.148*8.*TAU*cos(wave)/3.92
			var dz := side*(.384+.081*PI*cos(PI*t)*(1.+.148*sin(wave))+.83*slack*.148*cos(wave))/1.14
			var k := _f._pos.size()
			var cloth := Vector2(.5+side*(u-.5),.5+side*t*.31)
			_f._v(p,Vector3(dx,1.,dz).normalized(),cloth*3.92,cloth)
			if i and j: _cloth_quad(k,cols)
	# The stock is cut slightly shorter above the two lamps.
	const CUTS := 8
	cols = 6 if _near else (1 if _far else 3)
	rows = 4 if _near else 1
	for panel in CUTS:
		var printed := panel>=2 and panel<=5
		_f.paint(_silk,.79,0.,0.,7 if printed else 9)
		var rise := sin(panel*4.31+1.2*side)*.017
		var reach := .406 if printed else (.304 if panel==0 or panel==7 else .366)
		for j in rows+1:
			var t := float(j)/rows
			for i in cols+1:
				var f := float(i)/cols
				var u := (panel+f)/CUTS
				var phase := panel*3.73+side*1.64
				var wave := TAU*f+phase
				var edge := sin(PI*f)
				var fall := t*(reach+rise+.024*edge-.014*cos(wave))
				var billow := .019*sin(PI*t)+(.029*sin(wave)+.016*cos(phase))*t
				var p := Vector3(side*(u*3.92-1.96+(.5-f)*t*.008),2.398-fall,side*(1.14+billow))
				var dx := -.029*t*TAU*cos(wave)*CUTS/3.92
				var dy := (.019*PI*cos(PI*t)+.029*sin(wave)+.016*cos(phase))/reach
				var k := _f._pos.size()
				var n := Vector3(side*dx,dy,side).normalized()
				var cloth := Vector2(.5+side*(u-.5),.5+side*(.31+t*reach/3.92))
				var art := Vector2((u-.25)*2.,t) if printed else cloth
				_f._v(p,n,cloth*3.92,art)
				if i and j: _cloth_quad(k,cols)

func _stall(style: int) -> void:
	_block(WOOD, Y * .43, Vector3(3.26, .86, 1.67))
	_block(PINE, Y * .88, Vector3(3.49, .11, 1.86))
	for s: int in [-1, 1]:
		_block(DARK, Vector3(s * 1.56, 1.72, -.76), Vector3(.11, 1.43 if _photo else 2.18, .11))
		_block(DARK, Vector3(s * 1.56, 1.53, .72), Vector3(.11, 1.8, .11))
		if _photo:
			_market_cloth(s)
		else:
			_block(_silk, Vector3(0, 2.59, s * .57), Vector3(3.92, .085, 1.23), Basis(X, .32 * s),true)
	if _far: return
	if not _photo:
		for j in 8:
			var c := Vector3(-1.68 + j * .48, 2.42, 1.10)
			_block(_silk.lightened(.13) if j % 2 == 0 else _silk, c - Y * .13, Vector3(.48, .31, .047), Basis.IDENTITY,true)
			if _near: _block(PAPER, c - Y * .236, Vector3(.46, .034, .052),Basis.IDENTITY,true)
	if not _near: return
	if _photo:
		_block(DARK,Vector3(0,2.729,0),Vector3(3.85,.076,.076))
	for s: int in [-1, 1]:
		if _photo:
			_block(PINE,Vector3(0,2.364,s*1.086),Vector3(3.82,.067,.084))
			_block(DARK,Vector3(s*1.56,2.212,.438),Vector3(.068,.72,.068),Basis(X,.81))
			# Tie both eave rails to the ridge. Suspend the two lanterns
			# below and a little behind the fluttering lower edge.
			_f.paint(WOOD,.67,0.,0.,1)
			for z: int in [-1,1]:
				_f.rod(Vector3(s*1.56,2.70,0),Vector3(s*1.56,2.337,z*1.086),.035,.026,8)
			var lamp := Vector3(s*1.56,1.832,1.033)
			_f.paint(DARK,.73,0.,0.,1)
			_f.rod(lamp+Y*.18,Vector3(s*1.56,2.36,1.082),.008,.009,6)
			_lantern(lamp,.154,false,(style+int(s>0))%3)
		else:
			_block(PINE, Vector3(s * 1.56, 1.72, .68), Vector3(.11, 2.12, .11))
			_lantern(Vector3(s * 1.56, 1.95, 1.11), .154, false)
	for j in 9:
		_block(PINE.darkened(.23 + .045 * (j % 3)), Vector3(-1.44 + j * .36, .45, .841), Vector3(.34, .69, .042))
	if _photo:
		# Different trades, within the original footprint of each stall.
		var top := Vector3(0,.935,.18)
		Goods.parcels(_f,Vector3(.126,.935,-.435),[3,6,0][style])
		Goods.runner(_f,Vector3(-.937,.935,.93),style,.609)
		Goods.runner(_f,Vector3(.897,.935,.93),style+3,.553)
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
	if _photo and _near:
		_cast_censer()
		return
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

func _cast_censer() -> void:
	# A low stone seat, three splayed legs and a cast lip thick enough to
	# see from the top of the stairs. Ring handles sit in collared sockets.
	_f.paint(SLATE,.76,0.,0.,27)
	# Close the flat upper course with the same azimuth and radius as the
	# moulding to eliminate daylight between the top and the bevel.
	_f.rod(Y*.238,Y*.272,.858,.843,36)
	_f.turned(O,[Vector2(.956,.0),Vector2(.962,.054),Vector2(.948,.069),
			Vector2(.91,.082),Vector2(.902,.095),Vector2(.882,.105),
			Vector2(.874,.131),Vector2(.875,.165),Vector2(.899,.174),
			Vector2(.903,.193),Vector2(.894,.201),Vector2(.888,.235),
			Vector2(.843,.272)],36)
	for i in 3:
		var d := X.rotated(Y,i*TAU/3.+.27)
		var p := d*.581+Y*.265
		var q := d*.459+Y*.847
		_f.paint(BRONZE,.57,.55,0.,25)
		_f.rod(p,q,.091,.148,13)
		_f.rod(p,p+Y*.052,.125,.128,13)
		_f.ring(p.lerp(q,.27),(q-p).normalized(),.106,.014,13,5)
		_f.ring(p.lerp(q,.78),(q-p).normalized(),.144,.025,13,5)
	_f.paint(BRONZE,.56,.51,0.,25)
	_f.turned(O,[Vector2(.02,.704),Vector2(.43,.714),Vector2(.602,.754),
		Vector2(.713,.818),Vector2(.819,.944),Vector2(.839,1.018),Vector2(.832,1.112),
		Vector2(.805,1.216),Vector2(.738,1.317),Vector2(.709,1.387),
		Vector2(.751,1.455),Vector2(.824,1.49),Vector2(.818,1.526),Vector2(.74,1.529)],38)
	_f.turned(O,[Vector2(.696,1.39),Vector2(.74,1.53)],38,Basis.IDENTITY,true)
	_f.paint(Color("aa8551"),.47,.61,0.,26)
	for row in [Vector3(.827,.983,.023),Vector3(.841,1.045,.009),
			Vector3(.728,1.373,.017),Vector3(.821,1.512,.022)]:
		_f.ring(Y*row.y,Y,row.x,row.z,38,6)
	_f.paint(BRONZE,.49,.58,0.,25)
	_f.ring(Y*.926,Y,.807,.016,38,6)
	_f.ring(Y*.757,Y,.596,.013,38,6)
	_f.paint(Color("aa8551"),.47,.61,0.,26)
	for s in [-1.,1.]:
		var pivot := Vector3(.74*s,1.526,0)
		var axis := Vector3(s,.11,.023).normalized()
		_f.ring(pivot+Y*.038,axis,.249,.039,27,8)
		for j: float in [-1.,1.]:
			var foot := pivot+Z*.212*j-Y*.105
			_f.rod(foot-axis*.055,foot+axis*.047,.078,.068,12)
			_f.ring(foot+axis*.045,axis,.047,.009,12,5)
	# Small lugs cast into the shoulder and a dusty, dished bed of ash.
	for i in 19:
		var d := X.rotated(Y,i*TAU/19.+.004*sin(7.*i))
		var r := .032+.002*sin(i*7.24)
		_f.ball(d*.829+Y*(1.101+.0022*cos(i*5.4)),Vector3.ONE*r,9,5)
	_f.paint(Color("847564"),.9,0.,0.,2)
	_f.rod(Y*1.38,Y*1.412,.681,.69,32)
	_f.turned(O,[Vector2(.69,1.412),Vector2(.49,1.427),Vector2(.31,1.423),Vector2(.008,1.417)],32)
	for i in 17:
		var ang := i*2.39996
		var spoke := Vector3(cos(ang),0.,sin(ang))
		var p := spoke*(.065+.018*i)+Y*1.38
		var tip := p+Y*(.51+.17*sin(3.39*i)+.061*cos(5.*i))+spoke*(.045+.113*absf(cos(i*3.61)))
		_f.paint(Color("6f4329"))
		_f.rod(p,tip,.008,.008,5,false)
		_f.paint(Color("ea5620"),.76,0.,1.9)
		_f.rod(tip,tip+Y*.013,.008,.008,5)
		_f.paint(Color("a7a19a"),.94)
		_f.rod(tip+Y*.013,tip+Y*(.034+.018*cos(ang))+spoke*.007,.008,.006,5)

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
