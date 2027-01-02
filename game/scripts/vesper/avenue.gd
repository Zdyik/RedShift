extends RefCounted
## Cast sections, glass lanterns and cableways shared between each district's
## gates. Both through lanes pass below the gate between the kerbs.
const Plan = preload("res://scripts/vesper/plan.gd")
const F = preload("res://scripts/relay_forge.gd")
const Type = preload("res://scripts/vesper/typecase.gd")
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
var feeders := {}
var vents: ShaderMaterial
var card := QuadMesh.new()

static func bind_plinth(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("masonry_ao",preload("res://assets/vesper/wear/concrete_layers_02_ao_2k.jpg"))
	mat.set_shader_parameter("plinth_stone",preload("res://assets/vesper/wear/concrete_layers_02_diff_2k.jpg"))
	mat.set_shader_parameter("masonry_n",preload("res://assets/vesper/wear/concrete_layers_02_nor_gl_2k.jpg"))

static func bind_wear(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("enamel",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	mat.set_shader_parameter("scale_normal",preload("res://assets/vesper/wear/rusty_metal_03_nor_gl_2k.jpg"))
	mat.set_shader_parameter("scale_rough",preload("res://assets/vesper/wear/rusty_metal_03_rough_2k.jpg"))
	mat.set_shader_parameter("scrapes",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))

func _init() -> void:
	if not finish:
		finish = ShaderMaterial.new()
		finish.shader = preload("res://shaders/vesper/foundry.gdshader")
		finish.set_shader_parameter("brush",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		finish.set_shader_parameter("micro",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		bind_wear(finish)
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
			var yaw := 0. if s>0 else PI
			# The civic address is a small enamel stop plate on the upright.
			# Keep the view down the canyon open beneath the eaves.
			Type.raised(b.root,Plan.NAMES[district].to_upper(),Type.house(district),
				at+Vector3(8.85*s,3.35,s*.545),yaw,Vector2(1.09,.161),.018,WARM,.24,true,32.)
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
		# The two 28 metre bays either side of the service alley are between
		# lamp posts, away from the festoon chains and above the road.
		var runs := []
		for side in 4:
			var frame := Basis(Y,side*PI*.5)
			for along: float in [-38.,38.]:
				var line := hash(Vector3i(c.x,c.y,side*128+int(along)))
				if line%5 >= [3,4,1,2,1,4][district] and not (station and side==3 and along<0.): continue
				runs.append(Transform3D(frame,Plan.CENTRE+frame*Vector3(along,0.,87.)))
		if not runs.is_empty():
			var gauge := district%3
			if not feeders.has(gauge): feeders[gauge] = _line(gauge)
			F.many(b.root,"Service lines",feeders[gauge],finish,runs,[],88.,false,0.,77.)
	var vents_at := []
	for j in 4:
		var axes := Basis(Y,j*PI*.5)
		var x := 64. if (key>>j)&1 else -64.
		if station and j==3: x = -64.
		vents_at.append(Transform3D(axes,Plan.CENTRE+axes*Vector3(x,.08,88.18)))
	F.many(b.root,"Street vents",card,vents,vents_at,[],52.,false,0.,48.)

func _line(gauge: int) -> Mesh:
	var f := F.new()
	var dark := Color("161b24")
	for s: float in [-1.,1.]:
		var lug := X*14.*s+Y*5.94
		f.paint(STEEL,.33,.68)
		f.bevel(lug,Vector3(.192,.31,.61),Basis.IDENTITY,.022)
		for i in 3:
			var centre := lug+Z*((i-1)*.205)
			f.paint(dark,.61,.18)
			f.rod(centre,centre+Y*.245,.043,-1.,7)
			f.paint(BRONZE,.42,.48)
			for h in [.17,.204]: f.ring(centre+Y*h,Y,.044,.012,8,4)
	for i in 3:
		var sag := [.95,1.08,1.51][i] as float
		var prev := Vector3(-14.,6.155,(i-1)*.205)
		for j in range(1,17):
			var t := j/16.
			var at := Vector3(28.*t-14.,6.155-4.*t*(1.-t)*(sag+.11*gauge),(i-1)*.205)
			f.paint(dark,.47,.27)
			f.rod(prev,at,.033 if i==0 else .018,-1.,5,false)
			if i==0 and j in [3,4,10,13]:
				f.paint(BODY,.39,.34)
				f.bevel(at,Vector3(.264,.167,.137),Basis.IDENTITY,.017)
				f.paint(WARM,.38,.21,.67)
				f.box(at-Y*.078,Vector3(.19,.025,.066))
			prev = at
	return preload("res://scripts/vesper/batch.gd").near_mesh(f)

func _lamp(f: F, pos: Vector3, col: Color, r: float) -> void:
	f.paint(BRONZE,.3,.6)
	f.rod(pos-Y*r*1.25,pos+Y*r*1.25,r*.51,-1.,12)
	var hero := r>.4
	var steps := 32 if hero else 16
	var first := f._pos.size()
	f.paint(col,.42,.05,1.83,F.PULSE)
	f.ball(pos,Vector3(r,r*1.09,r),steps,20 if hero else 10)
	for i in range(first,f._pos.size()):
		f._uv2[i] = Vector2(1010.,r)
	f.paint(BODY,.3,.65)
	for j in [-2,-1,0,1,2]:
		var h: float = j*.344
		f.ring(pos+Y*r*h,Y,r*sqrt(1.-h*h/1.188),r*.021,steps,5)
	if hero:
		for j in 8:
			var a := j*PI*.25
			var spoke := Vector3(cos(a),0,sin(a))
			var points := []
			for k in 13:
				var b := (k-6)*.175
				points.append(pos+r*(spoke*cos(b)+Y*1.09*sin(b)))
			f.paint(BODY,.37,.54)
			f.pipe(points,.007,5)
		for side: float in [-1.,1.]:
			var cap := pos+Y*r*side
			f.paint(BODY,.52,.38)
			f.rod(cap-Y*.052,cap+Y*.052,.302,-1.,24)
			f.paint(BRONZE,.26,.72)
			f.ring(cap,Y,.304,.014,32,6)
			for j in 12:
				var turn := Basis(Y,j*TAU/12.)
				f.box(cap+turn.z*.304+Y*.029*side,Vector3(.062,.017,.006),turn)
	f.paint(WARM,.22,.32,.68)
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
	for face: float in [-1.,1.]:
		var stop:=Vector3(8.85*face,3.35,.455*face)
		f.paint(STEEL,.34,.65)
		for lift:float in [-.125,.125]:
			f.ring(stop-Z*.455*face+Y*lift,Y,.343,.026,16,6)
			f.box(stop-Z*.103*face+Y*lift,Vector3(.32,.056,.159))
		f.paint(BRONZE,.28,.62)
		f.bevel(stop,Vector3(1.325,.361,.136),Basis.IDENTITY,.032)
		f.paint(BODY,.33,.41)
		f.bevel(stop+Z*.076*face,Vector3(1.276,.316,.028),Basis.IDENTITY,.012)
		f.paint(STEEL,.29,.71)
		for s:float in [-1.,1.]:
			f.rod(stop+X*s*.592,stop+X*s*.592+Z*.102*face,.018,-1.,7)
		# A suspended maintenance rail and braided feeds to the lamps.
		f.bevel(Y*12.67+Z*.48*face,Vector3(19.2,.22,.25),Basis.IDENTITY,.038)
		for j in 3:
			f.paint(Color("14191e"),.48,.24)
			var loom:=[]
			for section in 25:
				var u:=section/24.
				var drop:=sin(PI*u)*(.77+j*.23)+.096*sin(4.*PI*u+j)
				loom.append(Vector3(17.7*u-8.85,12.69-drop,face*(.19+.114*j)))
			f.pipe(loom,.046 if j==0 else .021,6)
		for j in 9:
			var hanger:=Vector3((j-4)*2.12,12.64,.523*face)
			f.paint(BODY,.41,.68)
			f.bevel(hanger,Vector3(.144,.41,.353),Basis.IDENTITY,.022)
			if j%3==1:
				f.paint(STEEL,.37,.72)
				f.bevel(hanger-Y*.192,Vector3(.85,.155,.41),Basis.IDENTITY,.032)
				f.paint(WARM if j!=4 else tint,.25,.17,2.84)
				f.bevel(hanger-Y*.259+Z*.073*face,Vector3(.729,.074,.265),Basis.IDENTITY,.022)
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
