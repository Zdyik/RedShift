extends RefCounted
## Cast sections, glass lanterns and cableways shared between each district's
## gates. Keep the traffic envelope at 9.38 m clear, including on the bends.
const Plan = preload("res://scripts/vesper/plan.gd")
const F = preload("res://scripts/relay_forge.gd")
const Atlas = preload("res://scripts/vesper/atlas.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BODY := Color("23354a")
const STEEL := Color("778598")
const WARM := Color("ffdfa5")
const BRONZE := Color("b27846")
const LACQUER := [Color("b13526"),Color("a84c16"),Color("dbdbcf"),Color("702645"),Color("1c765f"),Color("85442c")]
const LANTERN := [Color("ff4620"),Color("ff9226"),Color("83ddff"),Color("ff3a93"),Color("86ffd7"),Color("ffbb54")]
static var finish: ShaderMaterial
var gates := {}
var wires := {}
var vents: ShaderMaterial
var card := QuadMesh.new()

func _init() -> void:
	if not finish:
		finish = ShaderMaterial.new()
		finish.shader = preload("res://shaders/vesper/foundry.gdshader")
		finish.set_shader_parameter("brush",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		finish.set_shader_parameter("micro",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		finish.set_shader_parameter("oxide",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	vents = ShaderMaterial.new()
	vents.shader = preload("res://shaders/vesper/vapor.gdshader")
	card.size = Vector2(3.82,3.75)
	card.center_offset = Vector3(0,1.84,0)

func build(b, c: Vector2i, district: int, lod: int) -> void:
	if lod>0: return
	var key := hash(Vector2i(c.y,c.x))
	var station: bool = c==Plan.STOPS[district]
	var gate: bool = station or (key%11 == 6 and Plan.valid(c+Vector2i.LEFT) and not Plan.square(c) and not Plan.square(c+Vector2i.LEFT))
	if gate:
		if not gates.has(district): gates[district] = _arch(district)
		var at := Z*34.
		var mesh := Kit.mi(b.root,gates[district],finish,at)
		mesh.name = "Market viaduct"
		mesh.visibility_range_end = 330.
		# Street furniture stays inside its own curb. Existing traffic paths,
		# crosswalks and the central carriageway pass between the supports.
		for s: float in [-1.,1.]:
			b.solid(at+Vector3(s*8.85,6.44,0),Vector3(.85,12.88,1.16))
			var rot := Vector3(0,0 if s>0 else 180,0)
			var label := Kit.label(b.root,Plan.NAMES[district].to_upper(),at+Vector3(0,13.76,s*.61),196,WARM,1.18,rot,Atlas.TEXT)
			label.pixel_size = 8.62 / maxf(1.,Atlas.TEXT.get_string_size(label.text,HORIZONTAL_ALIGNMENT_CENTER,-1,196).x)
			label.visibility_range_end = 260.
			var sub := Kit.label(b.root,"N A C R E      /      %02d" % (district+1),at+Vector3(0,12.81,s*.614),114,Plan.INK[district],1.,rot,Atlas.MONO)
			sub.visibility_range_end = 158.
	# Short cable chains between lamp standards stop short of the street.
	if not Plan.square(c):
		if not wires.has(district): wires[district] = _festoon(district)
		var chains := []
		for j in 4:
			if (key>>(j*4))%3 == 0 and not station: continue
			var axes := Basis(Y,j*PI*.5)
			for x in [-64.,64.]:
				var dest := Plan.CENTRE+axes*Vector3(x,0.,87.)
				if gate and dest.x < 12. and dest.z < 55.: continue
				chains.append(Transform3D(axes,dest))
		if not chains.is_empty():
			F.many(b.root,"Lanterns",wires[district],finish,chains,[],125.,false,0.,72.)
	var vents_at := []
	for j in 4:
		var axes := Basis(Y,j*PI*.5)
		var x := 64. if (key>>j)&1 else -64.
		if station and j==3: x = -64.
		vents_at.append(Transform3D(axes,Plan.CENTRE+axes*Vector3(x,.08,88.18)))
	F.many(b.root,"Street vents",card,vents,vents_at,[],52.,false,0.,48.)

func _lamp(f: F, pos: Vector3, col: Color, r: float) -> void:
	f.paint(BRONZE,.3,.6)
	f.rod(pos-Y*r*1.25,pos+Y*r*1.25,r*.51,-1.,12)
	f.paint(col,.42,.05,2.6,F.PULSE)
	f.ball(pos,Vector3(r,r*1.09,r),14,9)
	f.paint(BODY,.3,.65)
	for j in [-2,-1,0,1,2]:
		var h: float = j*.344
		f.ring(pos+Y*r*h,Y,r*sqrt(1.-h*h/1.188),r*.028,14,4)
	f.paint(WARM,.22,.32,1.4)
	f.ring(pos-Y*r*1.24,Y,r*.49,r*.046,12,4)
	f.paint(col,.52,.22,.36)
	f.rod(pos-Y*r*1.24,pos-Y*r*1.91,r*.055,r*.11,6)

func _festoon(id: int) -> Mesh:
	var f := F.new()
	var color: Color = LANTERN[id]
	for j in 12:
		var a := Vector3(-12.+j*2.,5.56-1.14*sin(j*PI/12.),0.)
		var b := Vector3(-10.+j*2.,5.56-1.14*sin((j+1)*PI/12.),0.)
		f.paint(BODY,.39,.69)
		f.rod(a,b,.028,-1.,6,false)
		f.rod(a+Y*.47,b+Y*.47,.018,-1.,5,false)
		if j%2==1:
			f.rod(a+Y*.47,a-Y*.34,.024,-1.,5)
			_lamp(f,a-Y*.53,color if j%4==1 else WARM,.227)
		else:
			f.paint(color,.26,.06,1.47)
			f.ball(a-Y*.081,Vector3(.06,.11,.06),8,5)
	return f.mesh()

func _arch(id: int) -> Mesh:
	var f := F.new()
	var tint: Color = Plan.INK[id]
	var paint: Color = LACQUER[id]
	for s: float in [-1.,1.]:
		var foot := X*8.85*s
		f.paint(STEEL,.25,.66)
		f.rod(foot,foot+Y*1.42,.48,.37,18)
		f.paint(paint,.32,.45)
		f.rod(foot+Y*1.39,foot+Y*15.7,.34,.23,18)
		for i in [1.45,2.31,4.9,8.34,10.45,12.46,14.33,15.68]:
			f.paint(BODY,.31,.55)
			f.rod(foot+Y*(i-.13),foot+Y*(i+.13),.41,-1.,16)
			f.paint(BRONZE,.22,.72)
			f.ring(foot+Y*i,Y,.416,.035,16,6)
		for face: float in [-1.,1.]:
			var upright := foot+Z*.4*face
			f.paint(tint,.19,.18,2.38)
			f.rod(upright+Y*1.51,upright+Y*4.81,.039,-1.,6)
			f.rod(upright+Y*5.,upright+Y*8.28,.043,-1.,6)
			f.paint(STEEL,.24,.77)
			f.rod(upright+Y*8.44,upright-X*s*3.+Y*12.91,.153,.224,10)
			f.rod(upright+Y*9.74,upright-X*s*2.+Y*12.69,.07,-1.,8)
			f.paint(WARM,.23,.16,1.67)
			f.rod(upright+Y*8.44+Z*face*.153,upright-X*s*3.+Y*12.91+Z*face*.217,.032,-1.,6)
		f.paint(BODY,.3,.4)
		f.rod(foot+Y*8.34,foot+Y*8.34-X*1.46*s,.074)
		f.rod(foot+Y*8.34-X*1.29*s,foot+Y*7.72-X*1.29*s,.028)
		_lamp(f,foot+Y*7.16-X*1.29*s,LANTERN[id],.55)
	f.paint(BODY,.33,.63)
	f.truss(Vector3(-10.,13.6,0.),Vector3(10.,13.6,0.),.66,1.78,.081,16)
	f.bevel(Y*13.6,Vector3(10.32,2.37,1.12),Basis.IDENTITY,.14)
	for face: float in [-1.,1.]:
		f.paint(BRONZE,.28,.62)
		f.bevel(Y*13.6+Z*.519*face,Vector3(10.57,2.61,.102),Basis.IDENTITY,.041)
		f.paint(BODY,.37,.34)
		f.box(Y*13.6+Z*.58*face,Vector3(10.35,2.39,.034))
		for j in [-1.,1.]:
			f.paint(tint,.25,.33,2.)
			f.box(Vector3(0.,13.6+j*1.32,face*.54),Vector3(11.18,.063,.11))
	# Laminated eaves sweep up at the ends, with separate cap and drip rails.
	for j in 32:
		var x := j*.75-12.
		var a := Vector3(x,15.01+1.41*pow(x/12.,4.),0.)
		var next := x+.75
		var b := Vector3(next,15.01+1.41*pow(next/12.,4.),0.)
		var turn := Basis(Z,atan2(b.y-a.y,.75))
		f.paint(paint,.32,.54)
		f.box((a+b)*.5,Vector3(.84,.39,2.47),turn)
		f.paint(BRONZE,.23,.72)
		f.rod(a+Y*.25-Z*1.44,a+Y*.25+Z*1.44,.081,-1.,7)
		for face: float in [-1.,1.]:
			f.paint(WARM if j%4 else tint,.2,.3,2.8)
			f.rod(a+Z*1.26*face,b+Z*1.26*face,.047,-1.,6,false)
	return f.mesh()
