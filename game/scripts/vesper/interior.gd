extends Node3D
## A floor is local to the same door as its street address. Only the current
## storey exists, at the elevation of the corresponding tower window band.
const Access = preload("res://scripts/vesper/access.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Type = preload("res://scripts/vesper/typecase.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Lobby = preload("res://scripts/vesper/lobby.gd")
const Task = preload("res://scripts/task_lighting.gd")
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
var contacts := preload("res://scripts/relay_block_kit.gd").new()
var _seats: Array[Transform3D] = []
var _travel_seat := -1
var _handrails: Array[Transform3D] = []

func build(palette: Dictionary, cell: Vector2i, corner: int, level: int, crown:=false) -> void:
	if not panel:
		panel = ShaderMaterial.new()
		panel.shader = preload("res://shaders/vesper/interior.gdshader")
		panel.set_shader_parameter("terrazzo",preload("res://assets/finishes/ceramic.png"))
		panel.set_shader_parameter("inlays",preload("res://assets/finishes/carving.png"))
		panel.set_shader_parameter("satin",preload("res://assets/finishes/vesper_2.png"))
		panel.set_shader_parameter("cement",preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
		panel.set_shader_parameter("grain",preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))
		panel.set_shader_parameter("scuff",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		panel.set_shader_parameter("marble",preload("res://assets/surfaces/marble_01_diff_1k.jpg"))
		panel.set_shader_parameter("polish",preload("res://assets/surfaces/marble_01_rough_1k.jpg"))
		panel.set_shader_parameter("relief",preload("res://assets/surfaces/concrete_floor_nor_gl_1k.jpg"))
		panel.set_shader_parameter("wood_normal",preload("res://assets/surfaces/wood_table_001_nor_gl_1k.jpg"))
		panel.set_shader_parameter("oak",preload("res://assets/surfaces/wood_cabinet_worn_long_diff_1k.jpg"))
		panel.set_shader_parameter("hairlines",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
		panel.set_shader_parameter("facing",preload("res://assets/surfaces/white_plaster_02_diff_1k.jpg"))
		glass = ShaderMaterial.new()
		glass.shader = preload("res://shaders/vesper/window_rain.gdshader")
	name = "Level_%03d" % level
	position.y = Access.level_y(level)
	var district := Plan.district(cell)
	var address := Access.address(cell,corner)
	var seed_id := hash(Vector3i(cell.x,cell.y,corner))
	tint = Plan.INK[district]
	var b := Batch.new(palette)
	# Sheltered trims still get contact wear but little atmospheric corrosion.
	b.exposure = .14
	var span := 76.5 if level == 1 else 38.
	var centre := Vector3(0,0,-Access.DEPTH)
	b.box(centre-Y*.095,Vector3(span,.2,span),Color(Color("566274"),.25 if level==1 else .5),panel)
	if level == 1:
		_hall(b)
		Lobby.new().decorate(self,district,seed_id,address,Access.title(cell))
	else:
		b.solid(centre-Y*.1,Vector3(span,.2,span))
		_skywalk(b,centre,level,address,district,crown)
		Lobby.new().gardens(self,district)
	_lift(b,level,Access.title(cell),district)
	Lobby.new().joinery(self,district,_seats,_handrails,seed_id+level,_travel_seat)
	suites.build(b,panel,district,tint,seed_id,level,contacts)
	Lobby.new().corridors(self,district,suites.rooms)
	add_child(b.finish(true))
	contacts.install_contacts(self)
	contacts = null

func _hall(b) -> void:
	# The suspended ceiling clears the original 8 m beams and pipe saddles.
	# Two rows of support rails run either side of the pendant's hanger.
	b.box(Vector3(0,8.456,-11.1),Vector3(21.7,.073,21.42),Color(Color("344353"),.60),panel)
	for s: float in [-1.,1.]:
		for z in [-4.69,-11.89,-19.09]:
			var cradle := Vector3(s*5.89,8.325,z)
			b.box(cradle,Vector3(5.87,.15,.115),STEEL)
			for x: float in [-2.81,-.78,2.81]:
				b.box(cradle+Vector3(x,-.048,0),Vector3(.183,.097,.184),BRASS)
		# The twin brass strips frame the main path right through
		# the hall. The gap at the midpoint leads into the side galleries.
		for x: float in [1.91,2.11,10.41]:
			var gap := sqrt(maxf(0.,3.18*3.18-x*x))
			var length := 10.675-gap
			for end: float in [-1.,1.]:
				b.box(Vector3(s*x,.007,-11.+end*(gap+length*.5)),Vector3(.047,.003,length),BRASS)
		for z in [-4.6,-17.3]:
			contacts.contact(Vector3(s*11.,0,z),Vector2(.2,8.6),.46,.62)
			b.box(Vector3(s*11.,4.35,z),Vector3(.19,8.7,8.6),Color("6c4d40"),panel)
			b.solid(Vector3(s*11.,4.35,z),Vector3(.19,8.7,8.6))
			for j in 14:
				b.box(Vector3(s*10.85,6.69,z+3.9-j*.6),Vector3(.2,3.98,.071),BRASS)
			b.box(Vector3(s*10.71,5.16,z),Vector3(.068,.041,8.32),tint,b.glow)
		b.box(Vector3(s*11.,6.34,-11.),Vector3(.31,4.72,4.1),STEEL,panel)
		# The high-level return above the passage shares the side
		# gallery's brass jambs. Leave the illuminated directory clear.
		b.box(Vector3(s*10.82,6.65,-11.),Vector3(.06,2.66,3.41),DARK)
		for j in 11:
			b.box(Vector3(s*10.765,5.46+j*.238,-11.),Vector3(.15,.069,3.35),Color(STEEL,.72),panel)
		for z: float in [-12.68,-11.,-9.32]:
			b.box(Vector3(s*10.724,6.65,z),Vector3(.095,2.76,.061),BRASS)
		b.box(Vector3(s*11.,3.94,-11.),Vector3(.35,.071,3.67),BONE,b.glow)
		# The former wall numbers sat above the visitor's sight line behind
		# the return duct. Suspend a two-sided blade under the light rail.
		var rooms := "101 – 106" if s<0. else "107 – 112"
		var blade := Vector3(s*9.91,3.155,-11.)
		var turn: float = -s*PI*.5
		b.box(blade,Vector3(2.67,.54,.137),Color(DARK,.72),panel,turn)
		for side: float in [-1.,1.]:
			b.box(blade+Vector3(0,.352,side*.969),Vector3(.054,.211,.042),BRASS)
		Type.raised(b.root,rooms,Type.ADDRESS,blade-Vector3.RIGHT*s*.0685,turn,
			Vector2(2.11,.239),.022,Type.PORCELAIN,.21)
		Type.transfer(b.root,"LOBBY",Type.CIVIC,blade+Vector3.RIGHT*s*.0685,-turn,2.11,.352,BONE,"glass")
		b.box(Vector3(s*1.86,1.87,-.68),Vector3(.37,3.74,.34),BRASS)
		b.box(Vector3(s*1.68,1.87,-.873),Vector3(.041,3.56,.051),tint,b.glow)
		# Service ceiling above the vaulted arcades; skylights have deep ribs.
		for j in 12:
			var z := -3.55-6.24*j
			b.box(Vector3(s*21.1,8.29,z),Vector3(34.,.61,.28),DARK)
			for i in 7:
				b.box(Vector3(s*(13.57+i*3.14),7.96,z),Vector3(2.97,.073,.084),tint,b.glow)
		for z in [-11.,-24.7,-49.,-73.]:
			b.box(Vector3(s*23.,3.98,z),Vector3(29.7,.56,.72),STEEL,panel)
			# The first arcade has a 4.06 m clear span between room shells.
			# Keep the double-height gallery elsewhere.
			if z == -11.:
				b.box(Vector3(s*24.5,3.696,z),Vector3(27.,.056,4.08),Color(Color("445469"),.60),panel)
				for side: float in [-1.,1.]:
					for j in 9:
						var bar := Vector3(s*(12.5+3.*j),3.625,z+side*1.51)
						b.box(bar,Vector3(2.946,.091,.082),STEEL)
						b.box(bar-Y*.05,Vector3(2.59,.01,.032),tint.darkened(.41),b.glow)
						b.box(bar+Vector3(s*1.49,-.014,0),Vector3(.111,.113,.113),BRASS)
			for j in 18:
				var rail := Vector3(s*(9.25+j*1.605),3.64,z)
				b.box(rail,Vector3(1.59,.097,.88),DARK)
				for k: float in [-1.,1.]:
					b.box(rail+Vector3(0,-.06,k*.239),Vector3(1.43,.044,.07),BONE,b.glow)
					b.box(rail+Vector3(0,-.058,k*.412),Vector3(1.56,.086,.037),BRASS)
					# Blackened baffles protect the long edge. The support
					# bar crosses all three apertures at each service joint.
					b.box(rail+Vector3(0,-.069,k*.291),Vector3(1.48,.046,.022),STEEL)
				b.box(rail-Y*.051,Vector3(.84,.038,.028),tint,b.glow)
				b.box(rail+Vector3(.758,-.068,0.),Vector3(.054,.058,.712),BRASS)
			for x in [14.,29.]:
				_light(Vector3(s*x,3.46,z),BONE,10.4,10.,true)
				if z == -11.:
					# Soft return from the floor under the low retail arcade.
					_light(Vector3(s*x,1.53,z),Color("ffdaae"),1.37,7.2)
			_light(Vector3(s*36.,2.85,z),tint,4.3,7.)
			b.box(Vector3(s*38.1,1.9,z),Vector3(.13,3.8,3.06),DARK)
			b.box(Vector3(s*38.,1.9,z),Vector3(.066,3.8,.085),tint,b.glow)
			for sign_side in [-1.,1.]:
				b.box(Vector3(s*38.,1.9,z+sign_side*1.14),Vector3(.07,3.8,.12),BRASS)
			for edge in [-1.,1.]:
				b.box(Vector3(s*23.,.008,z+edge*1.37),Vector3(29.,.005,.064),BRASS)
		for z in [-31.,-41.,-57.,-66.]:
			var at := Vector3(s*6.6,0.,z)
			contacts.contact(at,Vector2(1.2,1.13),.43,.63)
			b.box(at+Y*3.95,Vector3(1.2,7.9,1.13),STEEL,panel)
			b.solid(at+Y*3.95,Vector3(1.2,7.9,1.13))
			b.box(at+Vector3(-s*.61,4.41,0.),Vector3(.05,6.78,.112),tint,b.glow)
			_bench(b,at+Vector3(-s*1.39,0.,0.),-s*PI*.5)
		b.box(Vector3(s*2.6,.01,-51.),Vector3(.08,.01,49.),BRASS)
		for j in 6:
			b.box(Vector3(s*2.73,8.,-30.-j*8.),Vector3(.5,.16,7.26),BONE,b.glow)
	b.box(Vector3(0,3.63,-.69),Vector3(4.22,.68,.45),DARK)
	Type.transfer(b.root,"STREET EXIT",Type.CIVIC,Vector3(0,3.63,-.915),PI,3.72,.374,Type.PORCELAIN,"glass")
	for z in [-2.,-15.,-26.,-38.,-49.,-61.,-73.]:
		_light(Vector3(0,4.93,z),BONE,14.,12.)
	b.box(Vector3(0,3.,-76.68),Vector3(7.22,.969,.196),Color(DARK,.72),panel)
	Type.transfer(b.root,"01    SOUTH GALLERY",Type.CIVIC,Vector3(0,3.,-76.582),0.,6.64,.623,Type.PORCELAIN,"glass",88.)

func _skywalk(b, o: Vector3, level: int, address: String, district:int, crown:bool) -> void:
	b.box(o+Y*3.91,Vector3(38.5,.22,38.5),Color(Color("665346"),.66),panel)
	b.solid(o+Y*3.91,Vector3(38.5,.22,38.5))
	for i in 4:
		var yaw := i*PI*.5
		var axes := Basis(Y,yaw)
		var at := o+axes.z*18.86
		var size := Vector3(38.,3.8,.11) if i%2 == 0 else Vector3(.11,3.8,38.)
		b.solid(at+Y*1.9,size)
		b.box(at+Y*1.9,Vector3(37.66,3.8,.076),Color(Color.WHITE,0. if i==2 else 1.),glass,yaw)
		for j in 11:
			var post := at+axes.x*(j-5)*3.76
			b.box(post+Y*1.9,Vector3(.148,3.8,.33),DARK,null,yaw)
			b.box(post+Y*1.9-axes.z*.18,Vector3(.046,3.8,.033),BRASS,null,yaw)
			b.box(post+Y*.93-axes.z*.3,Vector3(.136,.124,.4),STEEL,null,yaw)
			if j<10:
				var rail := post+axes.x*1.88+Y*1.066-axes.z*.51
				_handrails.append(Transform3D(axes,rail))
				# Return air runs along the windows. Access fascia and toe light
				# terminate at each mullion instead of crossing the trim.
				var bay := post+axes.x*1.88
				b.box(bay+Y*.029-axes.z*.27,Vector3(3.755,.055,.115),DARK,null,yaw)
				for h in [.15,3.59]:
					b.box(bay+Y*h-axes.z*.12,Vector3(3.744,.31,.36),Color(STEEL,.72),panel,yaw)
					b.box(post+Y*h-axes.z*.12,Vector3(.119,.334,.41),DARK,null,yaw)
				b.box(bay+Y*.29-axes.z*.317,Vector3(3.58,.031,.043),tint,b.glow,yaw)
				b.box(bay+Y*3.427-axes.z*.234,Vector3(3.53,.03,.121),DARK,null,yaw)
				b.box(bay+Y*3.757-axes.z*.222,Vector3(3.45,.019,.109),BONE.darkened(.53),b.glow,yaw)
				for u: float in [-1.73,1.73]:
					b.box(bay+axes.x*u+Y*3.58-axes.z*.307,Vector3(.045,.29,.032),BRASS,null,yaw)
		b.box(at+Y*1.01-axes.z*.12,Vector3(38.,.049,.36),STEEL,null,yaw)
		contacts.contact(at-axes.z*.12,Vector2(37.8,.36),.45,.54,.1,axes)
		if i != 2:
			for s: float in [-1.,1.]:
				var stand:=at+axes.x*s*9.6-axes.z*4.26
				var exhibit:=i==1 and s>0. and crown
				if exhibit:
					Lobby.new().observatory(self,district,stand)
				else:
					_bench(b,stand,yaw)
				if not crown and i==1 and s>0. and (level+district)%5==1:
					_travel_seat = _seats.size()-1
					suites.place_travel_kit(self,Transform3D(axes,at+axes.x*s*9.6-axes.z*4.26+Y*.55))
				_light(at+axes.x*s*9.6-axes.z*4.26+Y*3.12,BONE,4.6,8.)
				Task.mount(self,null,at+axes.x*s*9.6-axes.z*5.86+Y*3.61,
					at+axes.x*s*9.6-axes.z*4.26+Y*.54,Color("ffe0ad"),5.1,5.6,41.,.085,BONE,1.5)
			for d: float in [2.9,5.86]:
				for j in 10:
					var fixture := at+axes.x*((j-4.5)*3.1)+Y*3.74-axes.z*d
					b.box(fixture,Vector3(3.08,.115,.152),STEEL,null,yaw)
					b.box(fixture-Y*.061,Vector3(2.88,.016,.094),BONE,b.glow,yaw)
				b.box(at+Y*.01-axes.z*d,Vector3(31.,.008,.057),BRASS,null,yaw)
	for s: float in [-1.,1.]:
		b.box(o+Vector3(s*1.84,.009,-3.8),Vector3(.058,.006,27.),BRASS)
		for j in 14:
			var lintel := o+Vector3(s*1.32,3.71,-16.5+j*1.96)
			b.box(lintel,Vector3(2.54,.16,.25),Color(STEEL,.72),panel)
			b.box(lintel+Vector3(-s*.82,-.025,0.),Vector3(.092,.204,.287),DARK)
			if j<13:
				b.box(lintel+Vector3(s*1.02,-.06,.98),Vector3(.07,.041,1.735),tint.darkened(.24),b.glow)
	for z in [-32.,-41.,-51.]:
		var bar := Vector3(0,3.54,z)
		b.box(bar,Vector3(1.48,.16,.48),DARK)
		for i in 6:
			b.box(bar+Vector3((i-2.5)*.229,-.084,0.),Vector3(.211,.015,.361),BONE,b.glow)
		_light(bar-Y*.51,BONE,5.,7.)
		Task.mount(self,null,bar-Y*.12,bar-Y*3.5,BONE,4.2,5.1,46.,.114,BONE,1.6)
	# One permanent address and a replaceable floor tile, under a hooded
	# picture light. The existing plaque sits on the rear wall of the lift.
	var datum:=Vector3(0,1.84,-21.912)
	b.box(datum-Z*.049,Vector3(4.14,.635,.098),Color(DARK,.72),panel)
	b.box(datum+Vector3(1.58,0,.008),Vector3(.76,.52,.016),BRASS)
	b.box(datum+Vector3(1.58,0,.018),Vector3(.738,.5,.008),Color(Color("382f28"),.72),panel)
	Type.raised(b.root,address,Type.ADDRESS,datum+Vector3.LEFT*.437,0.,Vector2(2.43,.274),.023,Type.NICKEL,0.)
	Type.raised(b.root,"%02d"%level,Type.BOLD,datum+Vector3(1.58,0,.022),0.,Vector2(.59,.35),.024,Type.BRASS,0.)
	b.box(datum+Vector3(0,.327,.139),Vector3(4.17,.056,.302),STEEL)
	b.box(datum+Vector3(0,.296,.201),Vector3(3.94,.012,.065),BONE,b.glow)
	# Distributed diffuse wash from the hood. The lens supplies the
	# specular strip, so the individual samples make no round highlights.
	for u:float in [-1.5,-.5,.5,1.5]:
		var wash:=_light(datum+Vector3(u,.271,.227),BONE,.27,1.84,true) as SpotLight3D
		wash.light_specular=0.
		wash.light_volumetric_fog_energy=0.
		wash.spot_attenuation=.53
		wash.spot_angle=85.
		wash.spot_angle_attenuation=.31
		wash.basis=Basis.looking_at(Vector3(0,-.62,-.78))

func _lift(b, level: int, title: String, district: int) -> void:
	var ground := level == 1
	var h := 8.7 if ground else 3.8
	var yaw := 0. if ground else PI
	var core := Vector3(0,h*.5,-24.25)
	var axes := Basis(Y,yaw)
	var front := core-Y*h*.5+axes.z*2.25
	contacts.contact(core,Vector2(6.4,4.5),.61,.66,.07)
	lift_at = front+axes.z*2.2
	b.box(core,Vector3(6.4,h,4.5),Color("3a4957"),panel)
	b.solid(core,Vector3(6.4,h,4.5))
	b.box(front+Y*1.86+axes.z*.044,Vector3(4.14,3.72,.11),DARK)
	for s: float in [-1.,1.]:
		var x := axes.x*s
		# Dedicated brushed sliding leaves with a folded hem and a replaceable kick guard.
		b.box(front+Y*1.42+x*.705+axes.z*.116,Vector3(1.388,2.84,.075),Color(Color("778c9a"),.76),panel,yaw)
		b.box(front+Y*1.42+x*.031+axes.z*.154,Vector3(.037,2.84,.016),STEEL,null,yaw)
		b.box(front+Y*.155+x*.716+axes.z*.156,Vector3(1.309,.251,.012),Color(Color("556371"),.76),panel,yaw)
		b.box(front+Y*1.42+x*1.5+axes.z*.128,Vector3(.12,2.84,.09),BRASS)
		b.box(front+Y*1.42+x*1.67+axes.z*.128,Vector3(.056,2.84,.09),tint,b.glow)
		for j in 9:
			b.box(front+Y*(h*.5)+x*(2.02+j*.13)+axes.z*.11,Vector3(.06,h,.26),BRASS)
		b.box(front+Y*1.4+x*1.89+axes.z*.137,Vector3(.19,.52,.12),STEEL)
		for j in 3:
			b.box(front+Y*(1.31+j*.09)+x*1.89+axes.z*.207,Vector3(.105,.031,.012),tint,b.glow)
	for j in 3:
		b.box(front+Y*.012+axes.z*(.202+j*.048),Vector3(2.856,.012,.042),STEEL,null,yaw)
	b.box(front+Y*2.92+axes.z*.11,Vector3(3.27,.064,.16),BONE,b.glow)
	Type.transfer(b.root,"LIFTS      %02d" % level,Type.CIVIC,front+Y*3.31+axes.z*.099,
			yaw,2.92,.392,BONE,"paint")
	# The recessed header washes the landing. Its baffle shields the
	# upper door panels from a direct image of the point source.
	_light(front+Y*2.84+axes.z*.61,tint.lerp(BONE,.31),3.65,5.4,true)
	if ground:
		# Keep every stroke between the inner edges of the fluted jambs.
		Type.nameplate(b.root,title,district,front+Y*5.76,0.,Vector2(3.42,.464),.041,Type.BRASS,0.)
		Type.transfer(b.root,"LIFTS   /   EXIT",Type.CIVIC,Vector3(0,2.96,-26.5),PI,4.66,.471,BONE,"paint")
		for j in 12:
			var x := (j-5.5)*.33
			b.box(Vector3(x,.012,-28.),Vector3(.17,.009,1.12),BRASS)

func _bench(b, at: Vector3, yaw: float) -> void:
	var a := Basis(Y,yaw)
	b.solid(at+Y*.29,Vector3(3.12,.58,.88) if absf(a.z.z)>.5 else Vector3(.88,.58,3.12))
	_seats.append(Transform3D(a,at))
	# Diffuse shade below the slats, with the narrower contact confined
	# to the two load-bearing runners which actually meet the paving.
	contacts.contact(at,Vector2(2.65,.52),.65,.31,.57,a)
	for s: float in [-1.,1.]:
		var foot := at+a.x*s*1.185
		contacts.contact(foot,Vector2(.135,.707),.101,.74,.17,a)
		contacts.contact(foot,Vector2(.164,.621),.33,.26,.39,a)

func _light(pos: Vector3, color: Color, energy: float, radius: float, downlight := false) -> Light3D:
	var lamp: Light3D
	if downlight:
		# The opaque tray blocks the upper hemisphere. The residual
		# grazing illumination on the brass comes from the twin tubes.
		var cone := SpotLight3D.new()
		cone.spot_range = radius
		cone.spot_angle = 77.
		cone.spot_angle_attenuation = .63
		cone.spot_attenuation = 1.11
		cone.basis = Basis.looking_at(Vector3.DOWN,Vector3.BACK)
		cone.position = pos
		cone.light_color = color
		cone.light_energy = energy
		add_child(cone)
		lamp = cone
	else:
		lamp = Kit.omni(self,pos,color,energy,radius)
	lamp.light_size = .44 if downlight else .27
	lamp.light_specular = .17 if downlight else .22
	lamp.light_volumetric_fog_energy = .04
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 21.
	lamp.distance_fade_length = 11.
	return lamp
