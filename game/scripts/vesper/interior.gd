extends Node3D
## A floor is local to the same door as its street address. Only the current
## storey exists, at the elevation of the corresponding tower window band.
const Access = preload("res://scripts/vesper/access.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Atlas = preload("res://scripts/vesper/atlas.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Lobby = preload("res://scripts/vesper/lobby.gd")
const DARK := Color("18212c")
const BONE := Color("fff1d7")
const STEEL := Color("485869")
const BRASS := Color("b6905e")
const Y := Vector3.UP
const Z := Vector3.BACK
static var panel: ShaderMaterial
static var glass: ShaderMaterial
var tint: Color
var suites := preload("res://scripts/vesper/suites.gd").new()
var lift_at: Vector3

func build(palette: Dictionary, cell: Vector2i, corner: int, level: int) -> void:
	if not panel:
		panel = ShaderMaterial.new()
		panel.shader = preload("res://shaders/vesper/interior.gdshader")
		panel.set_shader_parameter("cement",preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
		panel.set_shader_parameter("grain",preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))
		panel.set_shader_parameter("scuff",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		panel.set_shader_parameter("marble",preload("res://assets/surfaces/marble_01_diff_1k.jpg"))
		panel.set_shader_parameter("polish",preload("res://assets/surfaces/marble_01_rough_1k.jpg"))
		panel.set_shader_parameter("relief",preload("res://assets/surfaces/concrete_floor_nor_gl_1k.jpg"))
		panel.set_shader_parameter("wood_normal",preload("res://assets/surfaces/wood_table_001_nor_gl_1k.jpg"))
		glass = ShaderMaterial.new()
		glass.shader = preload("res://shaders/vesper/window_rain.gdshader")
	name = "Level_%03d" % level
	position.y = Access.level_y(level)
	var district := Plan.district(cell)
	var address := Access.address(cell,corner)
	var seed_id := hash(Vector3i(cell.x,cell.y,corner))
	tint = Plan.INK[district]
	var b := Batch.new(palette)
	var span := 76.5 if level == 1 else 38.
	var centre := Vector3(0,0,-Access.DEPTH)
	b.box(centre-Y*.095,Vector3(span,.2,span),Color(Color("566274"),.25 if level==1 else .5),panel)
	if level == 1:
		_hall(b)
		Lobby.new().decorate(self,district,seed_id,address,Access.title(cell))
	else:
		b.solid(centre-Y*.1,Vector3(span,.2,span))
		_skywalk(b,centre,level,address)
		Lobby.new().gardens(self,district)
	_lift(b,level,Access.title(cell))
	suites.build(b,panel,district,tint,seed_id,level)
	Lobby.new().corridors(self,district,suites.rooms)
	add_child(b.finish(true))

func _hall(b) -> void:
	for s: float in [-1.,1.]:
		# The twin brass strips frame the main path right through
		# the hall. The gap at the midpoint leads into the side galleries.
		for x: float in [1.91,2.11,10.41]:
			var gap := sqrt(maxf(0.,3.18*3.18-x*x))
			var length := 10.675-gap
			for end: float in [-1.,1.]:
				b.box(Vector3(s*x,.007,-11.+end*(gap+length*.5)),Vector3(.047,.003,length),BRASS)
		for z in [-4.6,-17.3]:
			b.box(Vector3(s*11.,4.35,z),Vector3(.19,8.7,8.6),Color("6c4d40"),panel)
			b.solid(Vector3(s*11.,4.35,z),Vector3(.19,8.7,8.6))
			for j in 14:
				b.box(Vector3(s*10.85,6.69,z+3.9-j*.6),Vector3(.2,3.98,.071),BRASS)
			b.box(Vector3(s*10.71,5.16,z),Vector3(.068,.041,8.32),tint,b.glow)
		b.box(Vector3(s*11.,6.34,-11.),Vector3(.31,4.72,4.1),STEEL,panel)
		b.box(Vector3(s*11.,3.94,-11.),Vector3(.35,.071,3.67),BONE,b.glow)
		var rooms := "101 - 106" if s<0. else "107 - 112"
		_sign(b,rooms,Vector3(s*10.81,4.38,-11.),80,tint,-s*PI*.5)
		_sign(b,"LOBBY",Vector3(s*11.19,4.38,-11.),80,BONE,s*PI*.5)
		b.box(Vector3(s*1.86,1.87,-.68),Vector3(.37,3.74,.34),BRASS)
		b.box(Vector3(s*1.68,1.87,-.873),Vector3(.041,3.56,.051),tint,b.glow)
		# Service ceiling above the vaulted arcades; skylights have deep ribs.
		for j in 12:
			var z := -3.55-6.24*j
			b.box(Vector3(s*21.1,8.29,z),Vector3(34.,.61,.28),DARK)
			b.box(Vector3(s*23.,7.96,z),Vector3(22.,.073,.084),tint,b.glow)
		for z in [-11.,-24.7,-49.,-73.]:
			b.box(Vector3(s*23.,3.98,z),Vector3(29.7,.56,.72),STEEL,panel)
			for j in 18:
				var rail := Vector3(s*(9.25+j*1.605),3.64,z)
				b.box(rail,Vector3(1.59,.097,.88),DARK)
				for k: float in [-1.,1.]:
					b.box(rail+Vector3(0,-.06,k*.239),Vector3(1.43,.044,.07),BONE,b.glow)
					b.box(rail+Vector3(0,-.058,k*.412),Vector3(1.56,.086,.037),BRASS)
				b.box(rail-Y*.051,Vector3(.84,.038,.028),tint,b.glow)
			for x in [14.,29.]: _light(Vector3(s*x,3.09,z),BONE,11.,10.)
			_light(Vector3(s*36.,2.85,z),tint,4.3,7.)
			b.box(Vector3(s*38.1,1.9,z),Vector3(.13,3.8,3.06),DARK)
			b.box(Vector3(s*38.,1.9,z),Vector3(.066,3.8,.085),tint,b.glow)
			for sign_side in [-1.,1.]:
				b.box(Vector3(s*38.,1.9,z+sign_side*1.14),Vector3(.07,3.8,.12),BRASS)
			for edge in [-1.,1.]:
				b.box(Vector3(s*23.,.008,z+edge*1.37),Vector3(29.,.005,.064),BRASS)
		for z in [-31.,-41.,-57.,-66.]:
			var at := Vector3(s*6.6,0.,z)
			b.box(at+Y*3.95,Vector3(1.2,7.9,1.13),STEEL,panel)
			b.solid(at+Y*3.95,Vector3(1.2,7.9,1.13))
			b.box(at+Vector3(-s*.61,4.41,0.),Vector3(.05,6.78,.112),tint,b.glow)
			_bench(b,at+Vector3(-s*1.39,0.,0.),-s*PI*.5)
		b.box(Vector3(s*2.6,.01,-51.),Vector3(.08,.01,49.),BRASS)
		for j in 6:
			b.box(Vector3(s*2.73,8.,-30.-j*8.),Vector3(.5,.16,7.26),BONE,b.glow)
	b.box(Vector3(0,3.63,-.69),Vector3(4.22,.68,.45),DARK)
	_sign(b,"STREET    /    EXIT",Vector3(0,3.63,-.93),73,tint,PI)
	for z in [-2.,-15.,-26.,-38.,-49.,-61.,-73.]:
		_light(Vector3(0,4.93,z),BONE,14.,12.)
	_sign(b,"01    /    SOUTH GALLERY",Vector3(0,3.,-76.64),148,tint)

func _skywalk(b, o: Vector3, level: int, address: String) -> void:
	b.box(o+Y*3.91,Vector3(38.5,.22,38.5),Color("665346"),panel)
	b.solid(o+Y*3.91,Vector3(38.5,.22,38.5))
	for i in 4:
		var yaw := i*PI*.5
		var axes := Basis(Y,yaw)
		var at := o+axes.z*18.86
		var size := Vector3(38.,3.8,.11) if i%2 == 0 else Vector3(.11,3.8,38.)
		b.solid(at+Y*1.9,size)
		b.box(at+Y*1.9,Vector3(37.66,3.8,.076),Color.WHITE,glass,yaw)
		for j in 11:
			var post := at+axes.x*(j-5)*3.76
			b.box(post+Y*1.9,Vector3(.148,3.8,.33),DARK,null,yaw)
			b.box(post+Y*1.9-axes.z*.18,Vector3(.046,3.8,.033),BRASS,null,yaw)
		for h in [.15,1.01,3.59]:
			b.box(at+Y*h-axes.z*.12,Vector3(38.,.079 if h==1.01 else .31,.36),STEEL,null,yaw)
		b.box(at+Y*.29-axes.z*.37,Vector3(37.8,.031,.056),tint,b.glow,yaw)
		if i != 2:
			for s: float in [-1.,1.]:
				_bench(b,at+axes.x*s*9.6-axes.z*4.26,yaw)
				_light(at+axes.x*s*9.6-axes.z*4.26+Y*3.12,BONE,7.,9.)
			for d in [2.9,5.86]:
				b.box(at+Y*3.73-axes.z*d,Vector3(31.,.068,.097),BONE,b.glow,yaw)
				b.box(at+Y*.01-axes.z*d,Vector3(31.,.008,.057),BRASS,null,yaw)
	for s: float in [-1.,1.]:
		b.box(o+Vector3(s*1.84,.009,-3.8),Vector3(.058,.006,27.),BRASS)
		b.box(o+Vector3(s*2.34,3.65,-3.8),Vector3(.09,.13,27.),tint,b.glow)
		for j in 14:
			b.box(o+Vector3(s*1.32,3.71,-16.5+j*1.96),Vector3(2.54,.16,.25),STEEL,null,0.)
	for z in [-32.,-41.,-51.]:
		_light(Vector3(0,3.12,z),BONE,8.,8.)
	_sign(b,"%s    /    %02d" % [address,level],Vector3(0,1.84,-21.93),74,tint)

func _lift(b, level: int, title: String) -> void:
	var ground := level == 1
	var h := 8.7 if ground else 3.8
	var yaw := 0. if ground else PI
	var core := Vector3(0,h*.5,-24.25)
	var axes := Basis(Y,yaw)
	var front := core-Y*h*.5+axes.z*2.25
	lift_at = front+axes.z*2.2
	b.box(core,Vector3(6.4,h,4.5),Color("3a4957"),panel)
	b.solid(core,Vector3(6.4,h,4.5))
	b.box(front+Y*1.86+axes.z*.044,Vector3(4.14,3.72,.11),DARK)
	for s: float in [-1.,1.]:
		var x := axes.x*s
		b.box(front+Y*1.42+x*.705+axes.z*.116,Vector3(1.388,2.84,.075),Color("778c9a"),panel)
		b.box(front+Y*1.42+x*1.5+axes.z*.128,Vector3(.12,2.84,.09),BRASS)
		b.box(front+Y*1.42+x*1.67+axes.z*.128,Vector3(.056,2.84,.09),tint,b.glow)
		for j in 9:
			b.box(front+Y*(h*.5)+x*(2.02+j*.13)+axes.z*.11,Vector3(.06,h,.26),BRASS)
		b.box(front+Y*1.4+x*1.89+axes.z*.137,Vector3(.19,.52,.12),STEEL)
		for j in 3:
			b.box(front+Y*(1.31+j*.09)+x*1.89+axes.z*.207,Vector3(.105,.031,.012),tint,b.glow)
	b.box(front+Y*2.92+axes.z*.11,Vector3(3.27,.064,.16),BONE,b.glow)
	_sign(b,"LIFTS     /     %02d" % level,front+Y*3.31+axes.z*.126,89,BONE,yaw)
	_light(front+Y*2.91+axes.z*1.16,tint,6.,6.)
	if ground:
		_sign(b,title.to_upper(),front+Y*5.76+Z*.05,175,tint)
		_sign(b,"LIFTS    /    EXIT",Vector3(0,2.96,-26.54),112,BONE,PI)
		for j in 12:
			var x := (j-5.5)*.33
			b.box(Vector3(x,.012,-28.),Vector3(.17,.009,1.12),BRASS)

func _bench(b, at: Vector3, yaw: float) -> void:
	var a := Basis(Y,yaw)
	b.solid(at+Y*.29,Vector3(3.12,.58,.88) if absf(a.z.z)>.5 else Vector3(.88,.58,3.12))
	b.box(at+Y*.21,Vector3(2.79,.42,.61),DARK,null,yaw)
	for j in 3:
		b.box(at+Y*.48+a.x*(j-1)*1.04,Vector3(1.01,.16,.87),Color("a27854"),panel,yaw)
	b.box(at+Y*.33+a.z*.32,Vector3(2.67,.034,.03),tint,b.glow,yaw)

func _light(pos: Vector3, color: Color, energy: float, radius: float) -> void:
	var lamp := Kit.omni(self,pos,color,energy,radius)
	lamp.light_specular = .52
	lamp.light_volumetric_fog_energy = .04
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 21.
	lamp.distance_fade_length = 11.

func _sign(b, text: String, pos: Vector3, px: int, color: Color, yaw := 0.) -> void:
	Kit.label(b.root,text,pos,px,color,1.,Vector3(0,rad_to_deg(yaw),0),Atlas.TEXT)
