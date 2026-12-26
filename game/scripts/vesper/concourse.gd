extends RefCounted
## Public amenities on the four outer terraces of a square. Coordinates are
## relative to its centre. The axial walks and corner-to-centre vistas stay open.

const Plan = preload("res://scripts/vesper/plan.gd")
const STEEL := Color("546278")
const PEARL := Color("b0bcc5")
const DARK := Color("1a2532")
const TIMBER := Color("98533a")
const LAMP := Color("ffcc83")
const STALLS := [[8,30], [9,20], [25,31], [28,23], [19,30], [9,8]]

var gardens := preload("res://scripts/vesper/gardens.gd").new()
var plots := []
var _type := ShaderMaterial.new()
var _glass := ShaderMaterial.new()
var _yaw := 0.
var _axes := Basis.IDENTITY

func _init() -> void:
	_type.shader = preload("res://shaders/vesper/shop_sign.gdshader")
	_type.set_shader_parameter("type_mask", preload("res://assets/vesper/shop_type.png"))
	_type.set_shader_parameter("posters", preload("res://assets/ui/signs/campaign.png"))
	_glass.shader = preload("res://shaders/vesper/shop_window.gdshader")
	_glass.set_shader_parameter("patina", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))

func _place(x: float, y: float, z: float) -> Vector3:
	return Plan.CENTRE + Vector3.UP*.12 + _axes * Vector3(x,y,z)

func _box(b, x: float, y: float, z: float, w: float, h: float, d: float, ink: Color,
		material: Material = null) -> void:
	b.box(_place(x,y,z), Vector3(w,h,d), ink, material, _yaw)

func _solid(b, x: float, y: float, z: float, w: float, h: float, d: float) -> void:
	b.solid(_place(x,y,z), Vector3(d,h,w) if absf(_axes.x.z) > .5 else Vector3(w,h,d))

func build(b, cell: Vector2i, district: int, lod: int) -> void:
	if lod >= 2: return
	plots.clear()
	var code := hash(cell)
	var tint: Color = Plan.INK[district]
	var main: bool = cell == Plan.STOPS[district] + Vector2i.UP
	for side in 4:
		_yaw = side * PI * .5
		_axes = Basis(Vector3.UP, _yaw)
		var sign_x := -1. if ((code >> side) & 1) else 1.
		var x := sign_x * 18.
		var retail := (side + code) % 2 == 0
		var trim := tint if not retail or district in [2,3,4] else LAMP
		_canopy(b, x, trim, retail, lod)
		if retail:
			_kiosk(b, x, STALLS[district][side >> 1], trim, lod)
		elif lod == 0:
			_bench(b, x, 40., tint)
		# The larger blocks leave room for a second bank of rain gardens.
		# One shelter per side faces back toward the central sculpture.
		if main:
			_canopy(b,-sign_x*37.,tint,false,lod,64.8)
		if lod != 0: continue
		# Recessed runners and flush markers pick out the paths in the rain.
		for sx: float in [-1.,1.]:
			_box(b, sx * 6.4, .006, 38., .23, .014, 23., DARK)
			for offset: float in [29., 37., 45.]:
				_box(b, sx * 6.4, .017, offset, .096, .015, 3.7, tint, b.glow)
			_box(b,sx*6.4,.006,65.,.23,.014,30.,DARK)
			for offset: float in [54.,62.,70.,78.]:
				_box(b,sx*6.4,.017,offset,.096,.015,3.7,tint,b.glow)
			var planter := sx*37.
			_reeds(b,planter,68.,tint)
			_bench(b,planter,64.8,tint)
			if main or sx == sign_x:
				_pylon(b,planter+sx*8.7,73.,tint,district)
		_reeds(b, -x, 38., tint)
		_bench(b, -x, 34.8, tint)
		_pylon(b, -x - sign_x * 8.7, 43., tint, district)
	gardens.build(b,cell,district,lod,plots)

func _canopy(b, x: float, tint: Color, retail: bool, lod: int, z := 40.) -> void:
	# Two wings drain into the centre gutter. Slim luminous edges face
	# the street and the square. The open shelters have a pair of Y posts.
	var width := 10.8 if retail else 14.4
	_box(b,x,3.62,z,width,.32,.52,DARK)
	for d: float in [-1.,1.]:
		var tip := _place(x,4.48,z+d*3.4)
		b.beam(_place(x,3.65,z),tip,width,.16,STEEL)
		_box(b,x,4.46,z+d*3.4,width+.09,.22,.21,DARK)
		_box(b,x,4.39,z+d*3.51,width,.081,.04,tint,b.glow)
		var foot := x + d * (3.78 if retail else 5.05)
		_box(b,foot,1.81,z,.38,3.62,.5,STEEL)
		if lod != 0: continue
		_solid(b,foot,1.81,z,.46,3.62,.58)
		_box(b,foot,.54,z,.47,1.08,.59,DARK)
		_box(b,foot,.98,z,.49,.068,.61,tint,b.glow)
		for wing: float in [-1.,1.]:
			b.beam(_place(foot,2.35,z),_place(foot,4.13,z+wing*2.24),.19,.28,PEARL)
			b.beam(_place(foot,3.61,z),_place(foot,4.36,z+wing*3.33),.32,.16,DARK)
		_box(b,x,3.98,z+d*1.87,width-.56,.12,.32,DARK)
		_box(b,x,3.9,z+d*1.87,width-.78,.05,.23,LAMP,b.glow)
	if lod == 0:
		for lane in 3:
			_solid(b,x,3.71 if lane == 1 else 4.19,z+(lane-1)*2.26,width,.41,2.28)

func _kiosk(b, x: float, page: int, tint: Color, lod: int) -> void:
	_box(b,x,1.72,40.,6.7,3.44,2.32,DARK)
	_box(b,x,3.42,40.,7.76,.26,3.52,STEEL)
	var letters := Color(tint,(page+.5)/128.)
	_box(b,x,3.03,40.,5.16,1.26,2.56,letters,_type)
	if lod != 0: return
	_solid(b,x,1.78,40.,6.75,3.56,2.56)
	var food := page in [8,9,20,23,28,30]
	for d: float in [-1.,1.]:
		var face := _yaw if d > 0 else _yaw + PI
		var glass := Color(tint,.72 if food else .46)
		b.box(_place(x,1.73,40.+1.18*d),Vector3(6.41,1.36,.066),glass,_glass,face)
		b.box(_place(x,.56,40.+1.31*d),Vector3(6.5,1.1,.4),Color(TIMBER,.92),_glass,face)
		_box(b,x,1.13,40.+1.53*d,6.62,.105,.9,PEARL)
		_box(b,x,1.06,40.+1.94*d,6.56,.055,.045,tint,b.glow)
		_solid(b,x,.59,40.+1.6*d,6.62,1.18,.76)
		_box(b,x+2.22*d,1.42,40.+1.56*d,.64,.49,.26,DARK)
		b.box(_place(x+2.22*d,1.42,40.+1.702*d),Vector3(.58,.41,.05),Color(tint,.86),_glass,face)
		for dx: float in [-2.96,2.96]:
			_box(b,x+dx,2.97,40.+d*1.57,.12,.84,.12,STEEL)
			_box(b,x+dx,2.68,40.+d*1.57,.4,.63,.4,Color(tint,89./128.),_type)

func _bench(b, x: float, z: float, tint: Color) -> void:
	# Two back-to-back rows. The lower seat can be stepped onto.
	_box(b,x,.76,z,7.18,.61,.13,STEEL)
	_box(b,x,1.08,z,7.24,.065,.18,PEARL)
	_solid(b,x,.76,z,7.2,.68,.18)
	_solid(b,x,.245,z,7.3,.49,1.35)
	for d: float in [-1.,1.]:
		_box(b,x+2.86*d,.21,z,.35,.42,1.24,DARK)
		_box(b,x,.37,z+.61*d,7.13,.042,.055,tint,b.glow)
		for i in 3:
			_box(b,x,.447,z+d*(.18+i*.2),7.3,.085,.18,TIMBER)
		for dx: float in [-2.86,0.,2.86]:
			_box(b,x+dx*d,.555,z+d*.35,.082,.21,.57,STEEL)

func _reeds(b, x: float, z: float, tint: Color) -> void:
	# Night-flowering reeds. Individual collars glow just below the tips.
	_box(b,x,.41,z,12.7,.82,2.84,STEEL)
	_box(b,x,.8,z,12.9,.17,3.,PEARL)
	_box(b,x,.91,z,12.51,.085,2.62,DARK)
	_box(b,x,.24,z,12.76,.087,2.9,tint,b.glow)
	_solid(b,x,.473,z,12.9,.946,3.)
	plots.append(Transform3D(_axes,_place(x,.95,z)))

func _pylon(b, x: float, z: float, tint: Color, district: int) -> void:
	# Paired folded light fins flank a suspended municipal display.
	var height := 6.35 + district * .31
	_box(b,x,.65,z,1.73,1.3,.97,STEEL)
	_box(b,x,.99,z,1.79,.11,1.03,tint,b.glow)
	_box(b,x,3.08,z,1.39,3.7,.45,DARK)
	_solid(b,x,.65,z,1.78,1.3,1.02)
	_solid(b,x,3.1,z,1.47,3.84,.52)
	_box(b,x,3.13,z,1.34,3.48,.49,Color(tint,(32.5+district)/128.),_type)
	for d: float in [-1.,1.]:
		var foot := _place(x+d*.79,1.27,z)
		var tip := _place(x+d*1.25,height+d*.68,z)
		b.beam(foot,tip,.27,.21,PEARL)
		b.beam(foot,tip,.29,.069,tint,b.glow)
