extends RefCounted
## The visible fittings are baked once per district. A street address, a
## concierge and the two exhibition labels belong to the individual lobby.
const F = preload("res://scripts/relay_forge.gd")
const Furniture = preload("res://scripts/relay_furniture.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GRAPHITE := Color("172027")
const SLATE := Color("445567")
const STEEL := Color("a7b6bf")
const BONE := Color("f2ecd7")
const WARM := Color("ffda9a")
const DESK := Vector3(5.89,0,-5.42)
const DESK_TURN := -0.69
const SIGN := Vector3(0,3.705,-14.86)
const HUES := [Color("ff4c28"),Color("ffcd56"),Color("49f0ff"),Color("9856ff"),Color("e6bc52"),Color("ed653c")]
const TRIM := [Color("a57b4c"),Color("b06942"),Color("bad5dd"),Color("b18eac"),Color("bc9657"),Color("d49842")]
const VELVET := [Color("95342a"),Color("855138"),Color("365978"),Color("822658"),Color("16765f"),Color("843818")]
const ART := ["TIDE INDEX","HELIOS DRIVE","THE AXIS","NOCTURNE","SEED BANK","PERIHELION"]
static var _layouts := {}
static var _frames := {}
static var _gardens := {}
static var _surface: ShaderMaterial
var _parts: Array = []
var _district: int
var _ink: Color
var _accent: Color
var _edge: Color


func _prepare(district: int) -> void:
	_district = district
	_ink = Plan.INK[district]
	_accent = HUES[district]
	_edge = TRIM[district]
	if not _surface:
		_surface = ShaderMaterial.new()
		_surface.shader = preload("res://shaders/vesper/lobby.gdshader")
		_surface.set_shader_parameter("poster", preload("res://assets/vesper/skyboards.png"))
		_surface.set_shader_parameter("metal", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_surface.set_shader_parameter("fabric", preload("res://assets/botanical/wool_boucle_diff_1k.jpg"))
		_surface.set_shader_parameter("timber", preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))

# The door modules carry the same joinery and instrument finish as the desk.
# Their working depth is 20 cm, inside the depth of the existing jambs.
func corridors(parent: Node3D, district: int, rooms: Array[Transform3D]) -> void:
	_prepare(district)
	if not _frames.has(district):
		var f := F.new()
		for side: float in [-1.,1.]:
			f.paint(GRAPHITE,.29,.38)
			f.bevel(Vector3(side*2.81,1.92,4.334),Vector3(2.67,3.12,.056),Basis.IDENTITY,.024)
			for j in 11:
				var pos := Vector3(side*(1.69+j*.218),1.92,4.375)
				f.paint(_edge if j%5==0 else Color("92603c"),.31,.36,0.,0 if j%5==0 else 23)
				f.box(pos,Vector3(.078,3.09,.057))
			for y in [.47,3.28]:
				f.paint(_edge,.25,.69)
				f.box(Vector3(side*2.88,y,4.417),Vector3(2.37,.024,.032))
			var badge := Vector3(side*1.82,1.41,4.445)
			f.paint(GRAPHITE,.22,.62)
			f.bevel(badge,Vector3(.32,.601,.107),Basis.IDENTITY,.028)
			f.paint(_ink,.26,.08,1.37,F.SCREEN)
			f.box(badge+Z*.061+Y*.088,Vector3(.254,.33,.018))
			f.paint(_edge,.24,.68)
			f.box(badge+Z*.067-Y*.136,Vector3(.214,.027,.018))
			# Split brass shades protect vertical wash lights.
			var glow := Vector3(side*3.72,1.97,4.46)
			f.paint(WARM,.27,.12,1.84)
			f.rod(glow-Y*.541,glow+Y*.541,.087,-1.,10)
			f.paint(_edge,.27,.81)
			for h in [-.53,-.35,.35,.53]:
				f.rod(glow+Y*(h-.034),glow+Y*(h+.034),.116,-1.,10)
			# A sculpted lunar dial holds a different district colour in its core.
			var c := Vector3(side*2.84,1.94,4.43)
			f.paint(GRAPHITE,.28,.37)
			f.rod(c-Z*.049,c+Z*.023,.629,-1.,28)
			f.paint(_edge,.25,.69)
			f.ring(c+Z*.038,Z,.607,.026,35,6)
			f.ring(c+Z*.034,Z,.529,.014,33,5)
			for i in 14:
				var a := i*TAU/14.
				var direction := X*cos(a)+Y*sin(a)
				f.rod(c+direction*.447+Z*.044,c+direction*.519+Z*.044,.012,-1.,5)
			f.paint(_ink,.31,.38,.91,F.PULSE)
			f.ring(c+Z*.054,Z,.357,.021,32,6,.2,5.13)
			f.paint(_accent,.27,.29,.6)
			f.ball(c+Z*.074,Vector3(.145,.145,.059),16,9)
			f.paint(BONE,.2,.61)
			f.ring(c+Z*.157,Z,.216,.014,26,5)
			f.rod(c+Vector3(-.31,-.179,.18),c+Vector3(.39,.225,.18),.014,-1.,7)
		_frames[district] = Batch.near_mesh(f)
	F.many(parent,"Suite portals",_frames[district],_surface,rooms,[],27.,false,0.,14.)


func decorate(parent: Node3D, district: int, seed_id: int, address: String, title: String) -> void:
	_prepare(district)
	if not _layouts.has(district):
		_parts = []
		var f := F.new()
		_foyer(f)
		_counter(f)
		_lounge(f)
		_mobile(f)
		_gallery(f)
		_layouts[district] = [Batch.near_mesh(f), _parts]
	var layout: Array = _layouts[district]
	var mesh := Kit.mi(parent,layout[0],_surface)
	mesh.name = "Atrium fittings"
	var body := Kit.collision_body(parent)
	body.name = "Atrium furniture"
	_attach(body,layout[1])
	_concierge(parent,seed_id)
	var desk := Transform3D(Basis(Y,DESK_TURN),DESK)
	_label(parent, title.to_upper(),desk * Vector3(0,.657,.501),.261,BONE,DESK_TURN)
	_label(parent, address,desk * Vector3(0,.331,.506),.146,_ink,DESK_TURN)
	_label(parent, "LIFTS    ↑",SIGN+Z*.127,.286,BONE)
	_label(parent, "STREET    ↑",SIGN-Z*.127,.269,_ink,PI)
	_label(parent, "RECEPTION",desk * Vector3(0,2.48,-1.862),.237,_ink,DESK_TURN)
	_label(parent, ART[district],Vector3(6.23,.497,-14.838),.152,BONE)
	_label(parent, "01    /    "+Plan.NAMES[district].to_upper(),Vector3(-10.688,3.96,-4.7),.277,_ink,PI*.5)
	for p: Vector3 in [Vector3(5.57,2.92,-4.63),Vector3(-6.44,2.69,-4.9)]:
		Kit.omni(parent,p,WARM,5.4,5.8).light_volumetric_fog_energy = .04
	Kit.omni(parent,Vector3(0,4.81,-10.96),_ink,7.5,8.0).light_volumetric_fog_energy = .10
	Kit.omni(parent,Vector3(6.23,2.55,-16.14),_accent,3.5,4.2).light_volumetric_fog_energy = .06


func _attach(body: StaticBody3D, parts: Array, at := Transform3D.IDENTITY) -> void:
	for part: Array in parts:
		var owner := body.create_shape_owner(body)
		body.shape_owner_set_transform(owner,at * part[0])
		body.shape_owner_add_shape(owner,part[1])


func gardens(parent: Node3D, district: int) -> void:
	_prepare(district)
	if not _gardens.has(district):
		var f := F.new()
		_parts = []
		# A shallow, ribbed reservoir under each pot. The glow is confined
		# to the two narrow diffusers, leaving the view through the glass clear.
		f.paint(GRAPHITE,.34,.42)
		f.rod(Vector3.ZERO,Y*.137,.498,.443,32)
		f.paint(_edge,.25,.71)
		f.rod(Y*.129,Y*.208,.451,.404,32)
		f.paint(_ink,.28,.12,1.78)
		f.ring(Y*.091,Y,.471,.014,32,5)
		f.ring(Y*.203,Y,.386,.013,32,5)
		_round(f,Vector3.ZERO,.208,.49)
		_planter(f,Y*.208,.74)
		for i in 18:
			var spoke := Vector3(cos(i*TAU/18.),0,sin(i*TAU/18.))
			f.paint(_edge,.29,.69)
			f.rod(Y*.217+spoke*.266,Y*.685+spoke*.363,.013,.009,6,false)
			f.paint(_accent if i%3 else _ink,.27,.15,1.24)
			f.ball(Y*.746+spoke*.285,Vector3(.018,.018,.018),6,4)
		_gardens[district] = [Batch.near_mesh(f),_parts]
	var garden: Array = _gardens[district]
	var body := Kit.collision_body(parent)
	body.name = "Sky planters"
	var poses := []
	for x: float in [-15.,15.]:
		for z: float in [-24.,-51.]:
			var pose := Transform3D(Basis(Y,poses.size()*2.4),Vector3(x,0,z))
			poses.append(pose)
			_attach(body,garden[1],pose)
	Kit.multi(parent,garden[0],_surface,poses).name = "Window gardens"


func _concierge(parent: Node3D, seed_id: int) -> void:
	var idx := posmod(seed_id,4)
	var at := Transform3D(Basis(Y,DESK_TURN), DESK)
	var host := Actor.make("Reception",{
		"resident":true,"female":idx < 2,"height":1.69 + idx * .037,
		"hair":["bun","ponytail","short","short"][idx],"hair_col":Color(["42282b","261f38","3d3a39","1c1814"][idx]),
		"top":VELVET[_district].lerp(GRAPHITE,.28),"pants":GRAPHITE,
		"skin":Color(["e6b095","aa7051","714431","c08a71"][idx])})
	host.position = at * Vector3(0,0,-.849)
	host.rotation.y = DESK_TURN + PI
	host.phase = idx * 1.4
	parent.add_child(host)
	Kit.box(host.J.chest, Vector3(.082,.041,.013), Mats.glow(_ink,.72),
			Vector3(.098,.124,-.139),Vector3.ZERO,.005,false)


func _label(parent: Node3D, caption: String, at: Vector3, height: float, color: Color, yaw := 0.) -> void:
	var plate := Kit.label(parent,caption,at,80,color)
	plate.pixel_size = height / 80.
	plate.rotation.y = yaw


func _solid(f: F, p: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_parts.append([f.at * Transform3D(turn,p),shape])


func _round(f: F, p: Vector3, h: float, r: float) -> void:
	var shape := CylinderShape3D.new()
	shape.height = h
	shape.radius = r
	_parts.append([f.at * Transform3D(Basis.IDENTITY,p + Y*h*.5),shape])


func _foyer(f: F) -> void:
	for s: float in [-1.,1.]:
		for i in 4:
			var x := (8.42+i*.49) * s
			f.paint(_edge if i == 0 else SLATE,.34,.68)
			f.rod(Vector3(x,7.93,-.01),Vector3(x,7.93,-18.95),.052+.041*i,-1.,12)
			for j in 6:
				f.paint(GRAPHITE,.48,.42)
				f.rod(Vector3(x,7.93,-.63-j*3.51),Vector3(x,7.93,-.74-j*3.51),.084+.041*i,-1.,12)
		for z: float in [-4.72,-16.2]:
			var wall := Vector3(s*10.89,0,z)
			var turn := Basis(Y,-s*PI*.5)
			f.at = Transform3D(turn,wall)
			f.paint(GRAPHITE,.39,.24)
			f.bevel(Y*2.51,Vector3(4.42,4.95,.204),Basis.IDENTITY,.087)
			f.paint(_edge,.28,.73)
			f.box(Y*3.61+Z*.125,Vector3(4.26,.06,.07))
			for i in 2:
				var pos := Vector3(1.013 if i else -1.013,1.992,.127)
				f.paint(STEEL,.32,.64)
				f.bevel(pos,Vector3(1.621,3.14,.082))
				f.paint(BONE,.23,.12,1.,F.ART)
				f.panel(pos+Z*.048,Vector2(1.523,3.032),Basis.IDENTITY,
						posmod(_district+i+(2 if s>0 else 0)+(1 if z < -10 else 0),4),Vector2(4,1))
			_solid(f,Y*2.5,Vector3(4.42,5.0,.323))
			f.at = Transform3D.IDENTITY
		for z: float in [-1.03,-7.98,-14.12,-18.51]:
			f.paint(SLATE,.34,.48)
			f.box(Vector3(s*5.65,8.081,z),Vector3(10.63,.49,.36))
			f.paint(WARM,.24,.25,2.59)
			f.box(Vector3(s*5.73,7.831,z),Vector3(8.28,.041,.147))
		f.paint(STEEL,.27,.73)
		f.rod(SIGN+Vector3(s*.914,.18,0),SIGN+Vector3(s*.914,4.97,0),.019)
		_planter(f,Vector3(s*8.99,0,-1.65),1.02)
		# The steel shell runs to z = -0.30. Mount the ribs on its inner face.
		f.paint(GRAPHITE,.34,.29)
		f.bevel(Vector3(s*7.45,.173,-.38),Vector3(5.79,.31,.25))
		f.box(Vector3(s*7.45,1.026,-.343),Vector3(5.79,.085,.12))
		for i in 23:
			var x := (4.7 + i*.252)*s
			var high := 3.7 + .83*sin(i*.28+_district) + .53*cos(i*.74)
			f.paint(_edge,.32,.73)
			f.rod(Vector3(x,.22,-.39),Vector3(x,high,-.39),.048,-1.,8)
			f.paint(_ink if i%3 else _accent,.22,.39,1.53,F.PULSE)
			f.rod(Vector3(x,high,-.39),Vector3(x,high+.171,-.39),.05,-1.,8)
		_solid(f,Vector3(s*7.45,2.5,-.399),Vector3(5.79,5.,.196))
	f.paint(GRAPHITE,.28,.26)
	f.bevel(SIGN,Vector3(2.51,.521,.239),Basis.IDENTITY,.068)
	f.paint(_ink,.23,.28,2.01)
	f.box(SIGN-Y*.247,Vector3(2.13,.035,.247))


func _counter(f: F) -> void:
	f.at = Transform3D(Basis(Y,DESK_TURN),DESK)
	f.paint(GRAPHITE,.33,.42)
	f.bevel(Y*.092,Vector3(4.379,.181,.813),Basis.IDENTITY,.064)
	f.paint(_edge,.29,.75)
	f.bevel(Y*.18,Vector3(4.171,.094,.816))
	f.paint(SLATE,.36,.32)
	f.bevel(Y*.551,Vector3(4.48,.778,.906),Basis.IDENTITY,.13)
	f.paint(GRAPHITE,.33,.46)
	f.bevel(Vector3(0,.55,.46),Vector3(2.72,.621,.07))
	for s: float in [-1.,1.]:
		for i in 8:
			f.paint(_edge,.31,.74)
			f.box(Vector3(s*(1.438+i*.092),.554,.464),Vector3(.034,.712,.066))
	f.paint(_ink,.27,.17,2.42)
	f.bevel(Y*.93,Vector3(4.541,.057,.958))
	f.paint(Color("533728"),.32,.08,0.,23)
	f.bevel(Y*1.00,Vector3(4.68,.118,1.067),Basis.IDENTITY,.043)
	_solid(f,Y*.527,Vector3(4.68,1.055,1.067))
	_round(f,-Z*.849,1.76,.294)
	# Freestanding privacy screen, reveal lighting, sign and suspended canopy.
	f.paint(GRAPHITE,.39,.31)
	f.bevel(Vector3(0,1.58,-2.045),Vector3(3.759,3.16,.187),Basis.IDENTITY,.076)
	f.bevel(Vector3(0,3.213,-1.002),Vector3(4.191,.169,2.349),Basis.IDENTITY,.059)
	f.paint(_edge,.28,.63)
	for i in 21:
		f.box(Vector3((i-10)*.172,1.548,-1.938),Vector3(.048,3.083,.053))
	f.paint(GRAPHITE,.35,.24)
	f.bevel(Vector3(0,2.48,-1.905),Vector3(2.61,.453,.061))
	f.paint(WARM,.29,.12,1.97)
	f.box(Vector3(0,3.127,-.264),Vector3(3.449,.027,.144))
	_solid(f, Vector3(0,1.58,-2.012),Vector3(3.759,3.16,.257))
	for s: float in [-1.,1.]:
		var screen := Vector3(.76*s,1.394,-.147)
		f.paint(STEEL,.25,.72)
		f.rod(screen-Y*.33,screen,.028)
		f.bevel(screen-Y*.319,Vector3(.294,.032,.157))
		f.paint(GRAPHITE,.33,.27)
		f.bevel(screen,Vector3(.571,.371,.064),Basis.IDENTITY,.027)
		f.paint(_ink,.24,.23,2.46,F.SCREEN)
		f.panel(screen+Z*.034,Vector2(.527,.324))
		f.paint(_edge,.24,.73)
		f.rod(Vector3(s*1.73,1.063,-.165),Vector3(s*1.73,1.62,-.165),.025)
		f.paint(WARM,.22,.14,1.85)
		f.rod(Vector3(s*1.73,1.481,-.165),Vector3(s*1.73,1.64,-.165),.167,.122,24)
		f.paint(_edge,.28,.75)
		f.rod(Vector3(s*1.73,1.639,-.165),Vector3(s*1.73,1.658,-.165),.135,-1.,24)
		f.rod(Vector3(s*1.73,1.061,-.165),Vector3(s*1.73,1.102,-.165),.123,.075,16)
		f.paint(_ink,.25,.18,1.86)
		f.box(Vector3(s*1.846,1.562,-1.944),Vector3(.035,2.79,.043))
	_cup(f,Vector3(-.275,1.061,-.142))
	_cup(f,Vector3(1.447,1.061,.188))
	for i in 4:
		f.paint(SLATE if i%2 else _accent,.41,.15)
		f.bevel(Vector3(-1.352,1.084+i*.045,.116),Vector3(.359,.044,.236),Basis(Y,.047*i),.007)
		f.paint(BONE,.61,.08)
		f.box(Vector3(-1.341,1.084+i*.045,.122),Vector3(.338,.03,.237),Basis(Y,.047*i))
	f.paint(GRAPHITE,.34,.3)
	f.bevel(Vector3(.157,1.079,.262),Vector3(.387,.04,.256))
	f.paint(_accent,.27,.15,2.31,F.SCREEN)
	f.panel(Vector3(.157,1.101,.262),Vector2(.339,.227),Basis(X,-PI*.5))
	f.at = Transform3D.IDENTITY


func _cup(f: F, p: Vector3) -> void:
	f.paint(BONE,.24,.08)
	f.rod(p,p+Y*.129,.042,.056,16)
	f.paint(_accent,.36,.08)
	f.rod(p+Y*.034,p+Y*.092,.047,.054,16)
	f.paint(GRAPHITE,.39,.05)
	f.rod(p+Y*.125,p+Y*.141,.059,.057,16)
	f.rod(p+Y*.139,p+Y*.15,.053,.049,16)


func _lounge(f: F) -> void:
	f.paint(VELVET[_district].darkened(.48),.73,.05,0.,24)
	f.bevel(Vector3(-6.32,.008,-5.29),Vector3(4.15,.016,5.32),Basis.IDENTITY,.006)
	for s: float in [-1.,1.]:
		f.paint(_edge,.42,.38)
		f.box(Vector3(-6.32+1.969*s,.017,-5.29),Vector3(.033,.004,5.122))
		f.box(Vector3(-6.32,.017,-5.29+2.551*s),Vector3(3.966,.004,.031))
	for side: float in [-1.,1.]:
		var pos := Vector3(-6.32,0,-5.29+side*1.81)
		f.at = Transform3D(Basis(Y,0. if side < 0 else PI),pos)
		f.paint(GRAPHITE,.34,.38)
		f.bevel(Y*.19,Vector3(3.23,.32,.796),Basis.IDENTITY,.114)
		f.paint(_edge,.31,.67)
		f.box(Y*.31,Vector3(3.239,.047,.817))
		for i in 4:
			var x := (i-1.5)*.745
			var tint: Color = VELVET[_district]
			Furniture.pad(f,Vector3(x,.424,.074),Vector3(.722,.221,.72),Basis.IDENTITY,tint,.094)
			Furniture.pad(f,Vector3(x,.737,-.291),Vector3(.73,.197,.748),Basis(X,1.411),tint,.081)
		for end: float in [-1.,1.]:
			Furniture.pad(f,Vector3(end*1.564,.527,.017),Vector3(.156,.442,.765),
					Basis.IDENTITY,GRAPHITE,.061)
		_solid(f,Vector3(0,.258,.024),Vector3(3.28,.516,.838))
		_solid(f,Vector3(0,.747,-.3),Vector3(3.02,.697,.206))
		f.at = Transform3D.IDENTITY
		var table := Vector3(-6.35+side*.818,0.,-5.29)
		Furniture.pedestal(f,table,.475,.291,_edge)
		f.paint(_edge,.26,.68)
		f.rod(table+Y*.459,table+Y*.511,.611,-1.,32)
		f.paint(GRAPHITE,.19,.46,0.,F.GLASS)
		f.rod(table+Y*.509,table+Y*.53,.58,-1.,32)
		_round(f,table,.53,.611)
		_cup(f,table+Vector3(-.153,.531,.128))
		f.paint(_ink,.32,.18,1.84,F.SCREEN)
		f.panel(table+Vector3(.194,.535,-.132),Vector2(.219,.293),Basis(X,-PI*.5))


func _mobile(f: F) -> void:
	var hub := Vector3(0,5.85,-11.46)
	f.paint(GRAPHITE,.31,.58)
	f.rod(hub+Y*2.483,hub+Y*2.821,2.64,-1.,40)
	for i in 4:
		var radius := 1.47+.514*i
		var axis := Vector3(.19*sin(i*1.47+_district),1.,.19*cos(i*1.47+_district)).normalized()
		var ring := hub + Y * (i*.417-.53)
		f.paint(_edge,.24,.78)
		f.ring(ring,axis,radius,.077,64,6)
		f.paint(_ink if i%2 else _accent,.27,.26,2.92,F.PULSE)
		f.ring(ring-Y*.085,axis,radius,.029,64,5)
	for i in 29:
		var a := TAU*i/29.
		var radial := Vector3(cos(a),0,sin(a))
		var top := hub + radial*2.35+Y*2.5
		var end := hub + radial*2.35 - Y*(1.02+sin(a*(2+_district%3))*.834)
		f.paint(_edge,.32,.77)
		f.rod(top,end,.008,-1.,5,false)
		f.rod(end+Y*.386,end+Y*.481,.068,.042,8)
		f.paint(WARM if i%3 else _ink,.27,.14,2.47,F.PULSE)
		f.rod(end,end+Y*.389,.037,-1.,8)
		f.ball(end,Vector3.ONE*.068,8,5)
	f.paint(_accent,.31,.37,1.16,F.PULSE)
	f.ball(hub,Vector3.ONE*.637,24,12)
	f.pivot = Vector2(hub.x,hub.z)
	for i in 3:
		f.paint(_ink if i else WARM,.28,.5,1.83,F.SPIN_Y)
		f.ring(hub,Vector3(.17+.38*i,.29,1.).normalized(),.896+i*.16,.027,48,5)
	f.pivot = Vector2.INF


func _gallery(f: F) -> void:
	for s: float in [-1.,1.]:
		var center := Vector3(s*6.23,0,-16.19)
		f.paint(GRAPHITE,.35,.45)
		f.rod(center,center+Y*.772,1.34,1.142,32)
		f.paint(_edge,.31,.69)
		f.rod(center+Y*.71,center+Y*.809,1.269,1.294,32)
		f.paint(_ink,.27,.15,2.38)
		f.ring(center+Y*.77,Y,1.298,.021,32,5)
		_round(f,center,.816,1.34)
		if s<0:
			_planter(f,center+Y*.809,1.63)
			continue
		f.paint(GRAPHITE,.31,.37)
		f.bevel(center+Vector3(0,.497,1.265),Vector3(1.91,.316,.156))
		f.paint(_edge,.22,.71)
		f.rod(center+Y*.804,center+Y*1.174,.586,.299,24)
		_sculpture(f,center + Y*2.229)
		_round(f,center,3.57,1.12)


func _sculpture(f:F, hub:Vector3) -> void:
	f.pivot = Vector2(hub.x,hub.z)
	match _district:
		0: # A ticker of luminous bars runs around a miniature exchange.
			for i in 26:
				var angle := TAU*i/26.
				var v := Vector3(cos(angle),0,sin(angle))
				var p := hub + v*.818 - Y*.939
				var height := .42+.54*(1.+sin(angle*3.))+.38*cos(angle*5.0)
				f.paint(_edge,.31,.71,.23,F.SPIN_Y)
				f.rod(p,p+Y*height,.067,-1.,6)
				f.paint(_ink if i%5 else _accent,.28,.24,1.92,F.SPIN_Y)
				f.rod(p+Y*height,p+Y*(height+.171),.068,-1.,6)
			for i in 5:
				f.paint(_accent,.31,.56,.82,F.SPIN_Y)
				f.ring(hub+Y*(i*.281-.448),Y,.441,.045,24,5)
		1: # Rotor extracted from one of the harbour induction pumps.
			for i in 12:
				var turn := Basis(Y,TAU*i/12.)
				f.paint(_edge,.29,.76,.29,F.SPIN_Y)
				f.box(hub+turn.z*.73,Vector3(.111,.773,.624),turn*Basis(Z,.42))
			f.paint(_ink,.22,.42,1.32,F.SPIN_Y)
			f.rod(hub-Y*.82,hub+Y*.82,.427,-1.,22)
			for s: float in [-1.,1.]:
				f.paint(SLATE,.24,.72,.18,F.SPIN_Y)
				f.ring(hub+Y*.378*s,Y,.743,.071,32,6)
		2: # A crystal of tapered navigation needles.
			for i in 13:
				var axis := Vector3(cos(i*2.394),.674,sin(i*2.394)).normalized()
				var tone := _ink if i%3 else STEEL
				f.paint(tone,.25,.41,.78,F.SPIN_Y)
				f.rod(hub,hub+axis*1.253,.171,.004,5)
				f.rod(hub,hub-axis*1.253,.171,.004,5)
		3: # Three light trails through a mirrored prism.
			for j in 3:
				f.paint([_ink,_accent,WARM][j],.21,.32,1.97,F.SPIN_Y)
				var point := hub
				for i in 34:
					var a := i*(TAU/33.)
					var angle := (a+j*TAU/3.)
					var next := hub + Vector3(cos(angle)*.995,sin(a*2.)*.841,sin(angle)*.995)
					if i: f.rod(point,next,.043,-1.,6,false)
					point = next
			f.paint(STEEL,.18,.81)
			f.ball(hub,Vector3.ONE*.459,7,5)
		4: # Curled seed pods around an amber core.
			for i in 9:
				var turn := Basis(Y,TAU*i/9.) * Basis(X,.611)
				f.paint(_ink,.22,.22,.61,F.SPIN_Y)
				f.ball(hub+turn.z*.624,Vector3(.219,.933,.069),8,6,turn)
			f.paint(WARM,.28,.33,1.89,F.SPIN_Y)
			f.ball(hub+Y*.257,Vector3.ONE*.436,16,9)
		5: # Clockmaker's brass armillary.
			for i in 4:
				f.paint(_ink if i%2 else _edge,.28,.64,.879,F.SPIN_Y)
				var axis := Vector3(sin(i*1.06),.362,cos(i*1.06)).normalized()
				f.ring(hub,axis,.61+i*.136,.035,36,6)
			f.paint(_edge,.24,.74)
			f.ball(hub,Vector3.ONE*.437,20,12)
	f.pivot = Vector2.INF


func _planter(f: F, p: Vector3, scale_factor: float) -> void:
	var t := scale_factor
	f.paint(SLATE,.36,.31)
	f.rod(p,p+Y*(.703*t),.349*t,.494*t,20)
	f.paint(_edge,.25,.68)
	f.rod(p+Y*(.643*t),p+Y*(.717*t),.498*t,.508*t,20)
	f.paint(GRAPHITE,.71,.08)
	f.rod(p+Y*(.71*t),p+Y*(.724*t),.472*t,-1.,20)
	for i in 26:
		var angle := i*2.39996
		var side := Vector3(cos(angle),0,sin(angle))
		var span := side.cross(Y)
		var spread := .22 + (i%7)*.126
		var foot := p + Y*(.711*t) + side*.136*t
		var base := foot + (Y*(1.20-spread*.623)+side*spread*.38)*t
		f.paint(Color("275442"),.48,.03)
		f.rod(foot,base,.017*t,.009*t,5,false)
		var green := Color("136152").lerp(Color("8cb96b"),(i%7)/9.)
		var width := .092 + .042*sin(i*1.43)
		# Two folded halves, curling down towards the tips.
		for j in 6:
			var u := j*.2
			var bend := .588+spread*.295
			var point := base+t*(side*(u*spread*.83)+Y*(u*(1.23-.22*spread)-u*u*bend))
			var along := (side*(spread*.83)+Y*(1.23-.22*spread-2.*u*bend)).normalized()
			var normal := span.cross(along)
			var w := .006 + width*sin(PI*u)
			for edge in 3:
				var q := float(edge-1)
				f.paint(green if edge else green.darkened(.24),.53,.07)
				var leaf := point+t*w*(q*span+normal*absf(q)*.31)
				f._v(leaf,(normal-span*q*.31).normalized(),Vector2(q,u),Vector2(9,9))
				if j and edge:
					var k := f._pos.size()-1
					f._idx.append_array(PackedInt32Array([k-4,k-1,k,k,k-3,k-4, k-4,k-3,k,k,k-1,k-4]))
	_round(f,p,.726*t,.493*t)
