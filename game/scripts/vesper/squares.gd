extends RefCounted
const Plan = preload("res://scripts/vesper/plan.gd")
const BASE := Plan.CENTRE
const ALLOY := Color("919dad")
const INK := Color("293648")
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BRASS := Color("c59357")
const GUIDE := Color("c0ae92")
# Brushed steel, copper, ceramic, nickel, patinated brass and bronze.
# The plaza's trim follows each district's materials under the same sky.
const TRIM := [Color("899fad"),Color("a76845"),Color("c2c3bc"),
	Color("a0a2a6"),Color("5e8079"),Color("b68755")]
var sphere := SphereMesh.new()
var globe := ShaderMaterial.new()
var facade := ShaderMaterial.new()
var stacks := ShaderMaterial.new()
var boilers := {}
var concourse := preload("res://scripts/vesper/concourse.gd").new()
var interchange := preload("res://scripts/vesper/interchange_court.gd").new()

func _init() -> void:
	sphere.radius = 7.
	sphere.height = 14.
	globe.shader = preload("res://shaders/vesper/orb.gdshader")
	for mat: ShaderMaterial in [facade,stacks]:
		mat.shader = preload("res://shaders/vesper/plant.gdshader")
		mat.set_shader_parameter("brass",preload("res://assets/finishes/vesper_2.png"))
		mat.set_shader_parameter("steel",preload("res://assets/finishes/vesper_0.png"))
		mat.set_shader_parameter("machinery",preload("res://assets/finishes/windows.png"))
		mat.set_shader_parameter("oxide",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	stacks.set_shader_parameter("lathe",true)

func build(b, cell: Vector2i, district: int, lod: int) -> void:
	if Plan.flyover(cell)>=0:
		interchange.build(b,cell,district,lod,concourse,facade)
		return
	concourse.build(b,cell,district,lod)
	var tint: Color = TRIM[district]
	var main: bool = cell == Plan.STOPS[district]+Vector2i(0,-1)
	if not main:
		_local_court(b,cell,tint,lod)
		return
	b.box(BASE+UP*1.2, Vector3(22.,2.4,22.),INK)
	b.box(BASE+UP*2.16, Vector3(22.2,.13,22.2),tint)
	if lod == 0: b.solid(BASE+UP*1.2,Vector3(22.,2.4,22.))
	if lod == 0:
		for i in 4:
			var turn := Basis(UP,i*PI*.5)
			for j in 17:
				var p := BASE+turn*Vector3((j-8)*1.25,1.14,11.)
				b.box(p,Vector3(1.12,1.55,.24),BRASS if district == 5 else ALLOY,null,i*PI*.5)
				if j%4==0:
					b.box(p+turn.z*.14,Vector3(.68,.082,.08),GUIDE,b.glow,i*PI*.5)
	match district:
		0: _orrery(b,tint,lod)
		1: _furnace(b,tint,lod)
		2: _spire(b,tint,lod)
		3: _pulse(b,tint,lod)
		4: _grove(b,tint,lod)
		5: _gate(b,tint,lod)

func _local_court(b, cell: Vector2i, tint: Color, lod: int) -> void:
	# Neighbourhood courts leave both cross-alley axes open. The six
	# monumental sculptures only appear at express stops.
	if lod == 2: return
	var code := hash(Vector2i(cell.y,cell.x))
	var span := 12. if code%2 else 16.
	var height := 7.+(code>>6)%15
	for i in 4:
		var axis := Basis(UP,PI*.5*i)
		var corner := BASE+axis*Vector3(span,0.,span)
		var rise := height+((code>>(i*3))%5)*1.8
		b.box(corner+UP*rise*.5,Vector3(3.,rise,3.),INK,facade)
		b.box(corner+UP*.76,Vector3(4.,1.52,4.),ALLOY)
		if lod == 0:
			b.solid(corner+UP*.76,Vector3(4.,1.52,4.))
			b.solid(corner+UP*rise*.5,Vector3(3.,rise,3.))
			for j in 4:
				var p := corner+X.rotated(UP,PI*.5*j)*1.52
				b.box(p+UP*rise*.5,Vector3(.18,rise,.18),tint)
			for j in 3:
				b.box(corner+UP*(rise-j*1.2),Vector3(3.2,.16,3.2),tint)
		match code%3:
			0:
				b.box(corner+UP*5.,Vector3(14.,.55,14.),ALLOY)
				b.box(corner+UP*4.72,Vector3(13.8,.08,13.8),INK)
				for j in 4:
					var p := X.rotated(UP,PI*.5*j)
					b.beam(corner+UP*2.4,corner+p*6.+UP*4.83,.53,.7,INK)
					if lod==0:
						var bar:=corner+UP.cross(p)*1.18+UP*4.62
						b.beam(bar+p*4.92,bar+p*5.88,.22,.14,GUIDE,b.glow)
			1:
				var p := corner+UP*height
				var q := p-axis.x*span*2.
				b.beam(p,q,2.5,2.8,ALLOY)
				b.beam(p-UP*1.48,q-UP*1.48,.2,.2,tint)
				b.beam(p-UP*5.,p-axis.x*6.,.85,1.1,INK)
			2:
				for j in 3:
					_ring(b,corner+UP*(rise-2.*j),3.+j*1.35,.22,tint,16)

func _orrery(b, tint: Color, lod: int) -> void:
	var centre := BASE + UP*36.
	if lod < 2:
		Kit.mi(b.root,sphere,globe,centre,Vector3(14.,8.,-24.),Vector3.ONE,false)
	for i in 4:
		var arm := Basis(UP,PI*.5*i)*Vector3(8.,0.,8.)
		b.beam(BASE+arm,centre+arm*.42-UP*(16.),2.7,3.,ALLOY,facade)
		b.beam(BASE+arm*1.1,centre+arm*.62-UP*(16.),.32,.4,tint)
	for j in 3:
		var axis := Basis(UP,PI*.33+j*PI*.25) * Basis(Vector3.RIGHT,.48*j-.37)
		var r := (24.-j*4.)
		var count := 64 if lod == 0 else 28
		for i in count:
			var a := TAU*i/count
			var t := TAU*(i+1)/count
			var v := axis*Vector3(cos(a),sin(a),0.)
			var u := axis*Vector3(cos(t),sin(t),0.)
			b.beam(centre+v*r,centre+u*r,1.1,1.1,ALLOY)
			b.beam(centre+v*(r-.84),centre+u*(r-.84),.42,.42,BRASS)

func _ring(b, at: Vector3, r: float, width: float, tint: Color, n: int, axis := Basis.IDENTITY) -> void:
	for i in n:
		var a := axis*X.rotated(UP,TAU*i/n)
		var v := axis*X.rotated(UP,TAU*(i+1)/n)
		b.beam(at+a*r,at+v*r,width,width,tint)

func _boilers(lod: int) -> ArrayMesh:
	if boilers.has(lod): return boilers[lod]
	var f := preload("res://scripts/relay_forge.gd").new()
	var sides: int = [40,20,12][lod]
	for i in 9:
		var p := Vector3(i%3-1,0.,floori(i/3.)-1)*6.
		var top := 50.+(i*17)%37
		var first := f._pos.size()
		f.paint(Color(BRASS.darkened(.07*(i%4)),(i+.5)/9.))
		f.turned(p,[Vector2(2.35,2.3),Vector2(2.35,3.04),Vector2(2.32,3.16),
			Vector2(2.11,3.61),Vector2(2.06,3.82),Vector2(2.04,4.1),
			Vector2(2.04,top-9.),Vector2(2.01,top-8.5),Vector2(1.78,top-7.),
			Vector2(1.74,top-6.4),Vector2(1.74,top)],sides)
		# Exactly four sections per course, including along the tapered neck.
		for k in range(first,f._pos.size()):
			f._uv[k].x = 12.8*((k-first)%(sides+1))/sides
	boilers[lod] = preload("res://scripts/vesper/batch.gd").near_mesh(f)
	return boilers[lod]

func _furnace(b, tint: Color, lod: int) -> void:
	var tanks := MeshInstance3D.new()
	tanks.name = "Induction stacks"
	tanks.mesh = _boilers(lod)
	tanks.material_override = stacks
	tanks.position = BASE
	if lod>0: tanks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(tanks)
	for i in 9:
		var p := BASE+Vector3(i%3-1,0.,floori(i/3.)-1)*6.
		var top := 3.+(47.+(i*17)%37)
		b.box(p+UP*top,Vector3(4.4,2.,4.4),INK)
		b.box(p+UP*(top+1.),Vector3(3.8,.45,3.8),tint)
		if lod == 0:
			for k in 5:
				b.box(p+UP*(top-1.7-k*1.35),Vector3(4.1,.35,4.1),tint)
			for j in [-1.,1.]:
				var riser := p+Vector3(1.44*j,0.,1.62)
				b.box(riser+UP*(top*.5-2.),Vector3(.23,top-7.,.23),ALLOY)
				for k in range(6,int(top-5.),7):
					b.box(riser+UP*k,Vector3(.54,.24,.52),INK)
			for k in range(6,int(top-7.),7):
				b.box(p+UP*k,Vector3(4.23,.18,4.23),INK)
				b.box(p+UP*(k+.14),Vector3(4.16,.073,4.16),BRASS)
	for i in 3:
		var floor_at := BASE+UP*(10.+14.*i)
		b.box(floor_at,Vector3(21.,1.4,21.),INK)
		b.box(floor_at+UP*.69,Vector3(21.2,.16,21.2),ALLOY)
		if lod == 0:
			for side in 4:
				var axis := Basis(UP,PI*.5*side)
				var edge := floor_at+axis.z*10.34+UP*.74
				for j in 11:
					b.box(edge+axis.x*((j-5)*2.06)+UP*.57,Vector3(.084,1.16,.084),ALLOY)
				for h in [.52,1.14]:
					b.beam(edge+UP*h-axis.x*10.34,edge+UP*h+axis.x*10.34,.087,.087,BRASS)
		for s in [-1.,1.]:
			b.beam(floor_at+Vector3(-9.,0.,9.8*s),floor_at+Vector3(9.,14.,9.8*s),.63,.77,ALLOY)
			b.beam(floor_at+Vector3(9.8*s,0.,9.),floor_at+Vector3(9.8*s,14.,-9.),.63,.77,ALLOY)
	_ring(b,BASE+UP*42.,15.,.35,tint,36)

func _spire(b, tint: Color, lod: int) -> void:
	b.box(BASE+UP*84.,Vector3(3.,168.,3.),ALLOY,facade)
	for i in 8:
		var angle := i*TAU/8.
		var axis := Basis(UP,angle)
		var top := (110.+21.*cos(angle*2.))
		var p := BASE+axis.z*7.7
		b.beam(p,p+UP*top-axis.z*4.1,3.8,2.9,ALLOY,facade)
		b.beam(p+axis.z*2.,p+UP*top-axis.z*2.1,.42,.4,tint)
		if lod < 2:
			for j in 12:
				var h := top*(.12+.07*j)
				b.box(p+UP*h-axis.z*4.1*h/top,Vector3(4.,.58,4.),INK,null,angle)
	for h:float in [29.,31.,96.,102.,140.]:
		var radius:=18. if h<100. else 9.
		var hub:=BASE+UP*h
		_ring(b,hub,radius,.48,tint,36)
		# Tie the metal hoops back to the central shaft at the four seats.
		for j in 4:
			var arm:=X.rotated(UP,j*PI*.5)
			b.beam(hub+arm*1.36-UP*1.16,hub+arm*radius,.31,.35,ALLOY)

func _pulse(b, tint: Color, lod: int) -> void:
	var stages := 52 if lod == 0 else 24
	for j in 3:
		var angle := j*TAU/3.
		var p := BASE+X.rotated(UP,angle)*7.+UP*2.
		for i in range(1,stages+1):
			var t := i/float(stages)
			var axis := X.rotated(UP,angle+t*TAU*1.3)
			var q := BASE+axis*(7.+sin(t*PI)*14.)+UP*(2.+64.*t)
			b.beam(p,q,1.75,1.82,INK,facade)
			b.beam(p+UP,q+UP,.62,.62,tint if j != 2 else BRASS)
			p = q
	_ring(b,BASE+UP*66.,7.,.84,tint,32)
	_ring(b,BASE+UP*34.,22.,.48,tint,48)

func _grove(b, tint: Color, lod: int) -> void:
	# Cantilevered rain collectors with bronze downpipes and patinated rims.
	# Raise the lamp above the twenty ribs meeting at the centre.
	b.box(BASE+UP*65.35,Vector3(1.61,.87,1.61),INK,facade)
	b.box(BASE+UP*65.81,Vector3(1.79,.12,1.79),BRASS)
	for i in 7:
		var direction := X.rotated(UP,TAU*i/6.) if i < 6 else Vector3.ZERO
		var h := (31.+i%3*10. if i < 6 else 65.)
		var p := BASE+direction*7.
		var q := BASE+direction*15.+UP*h
		b.beam(p,q,1.8,1.8,ALLOY,facade)
		b.beam(p+direction,q+direction,.35,.35,BRASS)
		var n := 20 if lod == 0 else 10
		for j in n:
			var arm := X.rotated(UP,j*TAU/n)
			var end := q+(UP*4.+arm*9.)
			b.beam(q,end,.59,.47,tint)
			if lod == 0:
				b.beam(end,end-UP*(1.5+j%5),.09,.09,ALLOY)
		_ring(b,q+UP*4.,9.,.38,tint,n)

func _gate(b, tint: Color, lod: int) -> void:
	var axes := Basis(UP,-PI*.25)
	var center := BASE+UP*26.
	for sign_v: float in [-1.,1.]:
		var p := BASE+axes.x*sign_v*9.
		b.box(p+UP*10.,Vector3(4.,20.,6.),BRASS,facade,-PI*.25)
		for h in [5.,10.,15.]:
			b.box(p+UP*h,Vector3(4.5,.32,6.6),tint,null,-PI*.25)
	var plane := axes*Basis(X,PI*.5)
	for i in 4:
		_ring(b,center,(12.+i*1.7),.72,tint,60,plane)
	for i in 36:
		var radial := plane*X.rotated(UP,TAU*i/36.)
		var extent := (23. if i%3 == 0 else 19.)
		b.beam(center+radial*12.,center+radial*extent,.84,1.25,BRASS)
		if lod == 0:
			b.beam(center+radial*extent,center+radial*(extent+1.),.46,.46,tint)
