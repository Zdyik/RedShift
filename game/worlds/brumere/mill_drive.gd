extends Node3D
## A single angle drives all followers. Positions and speeds survive a district
## rebuild because the phase comes from the same clock as the station dials.
const Batch = preload("batch.gd")
const Burner = preload("burner_light.gd")
const Casting = preload("mill_casting.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Instruments = preload("instruments.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const DARK := Color("242b2c")
const IRON := Color("464f4d")
const BRASS := Color("a17f55")
const BRIGHT := Color("c8ad7a")
const STEEL := Color("9d998d")
const THROW := 1.03
const LINK := 3.22
const TABLE := [Vector2i(42,24),Vector2i(60,30)]
const OFFSETS := [Vector2(3.75,0.),Vector2(10.87,-8.)]

var timeline: Dictionary
var wheel: MeshInstance3D
var followers: Array[MeshInstance3D] = []
var crank: MeshInstance3D
var rod: MeshInstance3D
var slide: MeshInstance3D
var speed: float
var pair: Vector2i

static func follower_phase(pairing: Vector2i, line: float, angle: float) -> float:
	# Tooth centre on one shaft faces the middle of a space on the other.
	return line+PI+((line-angle)*pairing.x-PI)/pairing.y

static func pin(angle: float) -> Vector3:
	return Vector3(cos(angle)*THROW,sin(angle)*THROW,1.16)

static func joint_y(pivot: Vector3) -> float:
	return pivot.y-sqrt(LINK*LINK-pivot.x*pivot.x)

func _process(_delta: float) -> void:
	var angle := float(timeline.get("timetable_seconds",0.))*speed
	wheel.rotation.z = fposmod(angle,TAU)
	for gear in followers:
		var line := atan2(gear.position.y,gear.position.x)
		gear.rotation.z = fposmod(follower_phase(pair,line,angle),TAU)
	if crank:
		crank.rotation.z = wheel.rotation.z
		rod.position = pin(angle)
		rod.rotation.z = asin(-rod.position.x/LINK)
		slide.position.y = joint_y(rod.position)

func _mount(b: Batch, p: Vector3, rate: float) -> void:
	position = p+b.shift
	b.root.add_child(self)
	speed = rate
	timeline = b.palette
	if not timeline.has("mill_finish"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("mill_finish.gdshader")
		mat.set_shader_parameter("iron_map",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		mat.set_shader_parameter("rust_map",preload("wear/rusty_metal_06_diff_1k.jpg"))
		mat.set_shader_parameter("pits",preload("wear/rusty_metal_06_nor_gl_1k.jpg"))
		mat.set_shader_parameter("scoring",preload("wear/Scratches001_1K-JPG_Opacity.jpg"))
		mat.set_shader_parameter("residue",preload("wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
		timeline.mill_finish = mat

func _piece(key: String, p := Vector3.ZERO, size := 1.) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = timeline.meshes[key]
	part.material_override = timeline.mill_finish
	part.position = p
	part.scale = Vector3.ONE*size
	add_child(part)
	return part

func _wheel(n: int, radius: float, p: Vector3, fine: bool, heavy: bool) -> MeshInstance3D:
	var key := "drive_%s_%s_%s"%[n,int(fine),int(heavy)]
	if not timeline.meshes.has(key):
		timeline.meshes[key] = Casting.new().wheel(n,fine,heavy)
	return _piece(key,p,radius)

func train(b: Batch, p: Vector3, lod: int, heavy := false) -> void:
	_mount(b,p,-.143 if heavy else -.081)
	pair = TABLE[int(heavy)]
	var offset: Vector2 = OFFSETS[int(heavy)]
	var module := 2.*offset.length()/(pair.x+pair.y)
	wheel = _wheel(pair.x,pair.x*module*.5,Vector3.ZERO,lod==0,heavy)
	var unit := 3.65 if heavy else 1.
	var back := p-Z*.669*unit
	# Both shafts are borne by the same girder. Keep the entire stationary
	# frame behind the rear face of the widest moving boss.
	if heavy:
		_firebox(b,p,lod)
	else:
		b.box(back,Vector3(11.85,.24,.29),DARK,"iron")
		for dir: float in BOTH:
			b.box(back+Y*dir*.13,Vector3(11.91,.042,.35),IRON,"iron")
			b.beam(back+X*dir*5.89,back+X*dir*7.92-Y*2.87,.14,.18,IRON,"iron")
			b.beam(back,back+X*dir*3.75-Y*2.87,.12,.16,IRON,"iron")
			b.box(back+X*dir*3.75-Y*1.42,Vector3(.28,2.91,.23),DARK,"iron")
	_bearing(b,p,unit,lod)
	for s: float in BOTH:
		var shift := Vector3(s*offset.x,offset.y,0.)
		followers.append(_wheel(pair.y,pair.y*module*.5,shift,lod==0,heavy))
		_bearing(b,p+shift,unit,lod)
		if heavy:
			var u := back+shift
			b.beam(back,u,1.05,1.1,DARK,"iron")
			b.beam(u,back+X*s*4.37-Y*14.7,.58,.65,IRON,"iron")
			b.box(u-Y*4.8,Vector3(1.64,9.65,1.55),IRON,"iron")
			b.box(u-Y*9.44-Z*.69,Vector3(3.18,.74,3.33),DARK,"iron")
			b.beam(u,u+X*s*4.7-Y*9.67,.62,.87,DARK,"iron")
			for j in 5:
				b.box(u-Y*(1.67+j*1.8),Vector3(1.85,.21,1.83),BRASS,"brass")
	_process(0.)

func _bearing(b: Batch, p: Vector3, u: float, lod: int) -> void:
	var base := p-Z*.674*u
	b.part("box",base,Vector3(1.08,.83,.29)*u,IRON,"iron",Basis.IDENTITY,Batch.Wear.GREASE)
	b.rod(base-Z*.18*u,p+Z*.091*u,.224*u,DARK,"iron",Batch.Wear.GREASE)
	b.rod(base+Z*.11*u,base+Z*.226*u,.331*u,BRASS,"brass",Batch.Wear.GREASE)
	if lod!=0: return
	for s: float in BOTH:
		var post := base+X*s*.419*u
		b.rod(post-Y*.48*u,post+Y*.5*u,.058*u,STEEL,"iron")
		b.rod(post+Y*.392*u,post+Y*.467*u,.091*u,BRASS,"brass")
		b.rod(post+Z*.124*u,post+Z*.184*u,.064*u,BRASS,"brass")
	# Drip feed and cap.
	b.rod(base+Y*.39*u,base+Y*.82*u,.047*u,BRASS,"brass")
	b.rod(base+Y*.54*u,base+Y*.77*u,.126*u,Color("75432b"),"brass")
	b.rod(base+Y*.76*u,base+Y*.81*u,.145*u,BRIGHT,"brass")

func _firebox(b: Batch, p: Vector3, lod: int) -> void:
	var furnace := p-Z*3.62
	_gallery(b,p,lod)
	b.rod(furnace-Z*6.85,furnace,8.17,DARK,"iron")
	var centre := furnace+Z*.095
	b.part("pipe",centre,Vector3(14.56,.19,14.56),Color.WHITE,Burner.grate(b.palette),Basis(X,PI*.5))
	if lod<=1:
		var coal := Burner.new(centre,2.8,true)
		coal.name = "FurnaceLight"
		coal.position = centre+b.shift+Z*1.31
		coal.light_color = Color("ff893c")
		coal.light_size = 2.71
		coal.light_volumetric_fog_energy = .14
		coal.omni_range = 10.8
		coal.distance_fade_enabled = true
		coal.distance_fade_begin = 46.
		coal.distance_fade_length = 26.
		b.root.add_child(coal)
	for s: float in BOTH:
		b.box(furnace+X*s*4.37-Y*11.7,Vector3(1.53,11.9,4.),DARK,"iron")
		b.beam(furnace+X*s*4.37-Y*9.,furnace+X*s*7.6-Y*17.58,1.,1.,IRON,"iron")
		b.box(furnace+X*s*4.37-Y*17.42,Vector3(2.79,.6,4.48),IRON,"iron")
	for i in range(-11,12):
		var x := float(i)*.63
		var h := sqrt(7.65*7.65-x*x)
		b.box(furnace+X*x+Z*.31,Vector3(.236,2.*h,.29),DARK,"iron")
	for i in range(-2,3):
		b.box(furnace+Y*i*2.4+Z*.57,Vector3(2.*sqrt(7.81*7.81-i*i*5.76),.214,.32),IRON,"iron")
	if lod<=1:
		for r: float in [5.2,7.46,8.05]:
			b.part("torus",furnace+Z*.56,Vector3.ONE*r*2.17,BRASS if r==7.46 else DARK,"iron",Basis(X,PI*.5))
		for i in 32:
			var foot := furnace+Vector3(cos(TAU*i/32.),sin(TAU*i/32.),0.)*7.47
			b.rod(foot+Z*.91,foot+Z*1.46,.124,IRON,"iron")

func _gallery(b: Batch, p: Vector3, lod: int) -> void:
	var deck := p-Y*13.96
	b.box(deck,Vector3(15.96,.31,4.96),DARK,"iron")
	for s: float in BOTH:
		var support := deck+X*s*6.58
		b.beam(support-Z*3.94-Y*3.65,support+Z*2.11,.369,.411,IRON,"iron")
		b.box(support-Z*3.94-Y*3.38,Vector3(.93,.51,1.18),DARK,"iron")
		b.rod(support+Z*1.56,support+Z*1.56+Y*1.69,.098,BRASS,"brass")
		b.box(deck+Z*2.44*s,Vector3(16.,.48,.1),IRON,"iron")
		if lod==0:
			for j in 5:
				var plate := support+Z*(j-2)*.94
				b.box(plate+Y*.156,Vector3(2.21,.1,.912),IRON,"iron")
		var upright := support-Z*2.4
		b.rod(upright,upright+Y*3.4,.22,BRASS,"brass")
		b.rod(upright+Y*3.4,upright+Y*3.4-X*s*2.21,.22,BRASS,"brass")
		b.rod(upright+Y*3.4-X*s*2.21,upright+Y*3.4-X*s*2.21-Z*1.1,.22,BRASS,"brass")
		if lod==0:
			Instruments.flange(b,upright+Y*1.5,Y,.226)
	# Guard the outer edge of the deck.
	if lod>1: return
	var rail := deck+Z*2.384
	for i in range(-4,5):
		var foot := rail+X*i*1.57
		b.rod(foot,foot+Y*1.47,.055,IRON,"iron")
		b.rod(foot+Y*.19,foot+Y*.43,.086,BRASS,"brass")
	for h: float in [.75,1.42]:
		b.rod(rail-X*7.85+Y*h,rail+X*7.85+Y*h,.061,BRASS if h>1. else IRON,"iron")
		for s: float in BOTH:
			b.rod(rail+X*s*7.85+Y*h,rail+X*s*7.85+Y*h-Z*4.78,.064,IRON,"iron")
	for s: float in BOTH:
		var end := rail+X*s*7.85
		for j in 4:
			b.rod(end-Z*j*1.58,end-Z*j*1.58+Y*1.47,.055,IRON,"iron")
	# Roof access is on the back edge. The shaft of the ladder rests
	# against the masonry rather than hanging below the projecting deck.
	var ladder := deck-X*7.19-Z*2.69
	for s: float in BOTH:
		var foot := ladder+X*s*.38
		b.rod(foot-Y*3.68,foot+Y*1.32,.059,IRON,"iron")
		b.rod(foot,foot+Z*.37,.057,BRASS,"brass")
	for j in 11:
		var rung := ladder-Y*j*.324
		b.rod(rung-X*.38,rung+X*.38,.037,STEEL,"iron")

func engine(b: Batch, p: Vector3, lod: int, s: float) -> void:
	_mount(b,p,.345*s)
	wheel = _wheel(0,3.66,Vector3.ZERO,lod==0,false)
	_bearing(b,p,1.,lod)
	b.rod(p-Z*.485,p+Z*.72,.315,IRON,"iron")
	_steam_return(b,p,s,lod)
	var back := p-Z*.582
	b.box(back,Vector3(7.93,.48,.234),DARK,"iron")
	for dir: float in BOTH:
		var foot := back+X*dir*3.79
		b.box(foot-Y*2.47,Vector3(.32,5.08,.28),IRON,"iron")
		b.beam(back,foot-Y*3.12,.27,.25,DARK,"iron")
		b.box(foot-Y*4.82,Vector3(.55,.62,.36),BRASS,"brass")
		# Outboard brackets support the guide without crossing the rim.
		var bracket := foot-Y*4.71
		b.rod(bracket,bracket+Z*1.39,.15,IRON,"iron")
		b.beam(bracket+Z*1.36,bracket+Y*.95,.143,.165,BRASS,"brass")
		var rail := p+X*dir*.48+Z*.829
		b.rod(rail-Y*4.8,rail-Y*1.66,.085,STEEL,"iron")
		b.rod(rail-Y*1.85,rail-Y*1.62,.126,BRASS,"brass")
		if lod==0:
			for j in 5:
				b.rod(foot-Y*(j+.3)+Z*.119,foot-Y*(j+.3)+Z*.188,.081,BRASS,"brass")
	b.box(p+Vector3(0,-4.73,.8),Vector3(7.94,.34,.37),IRON,"iron")
	b.box(p+Vector3(0,-1.71,.829),Vector3(1.18,.123,.18),IRON,"iron")
	var gland := p+Vector3(0,-4.54,.829)
	b.rod(gland-Y*.64,gland,.31,DARK,"iron")
	b.rod(gland-Y*.15,gland,.364,BRASS,"brass")
	b.rod(gland-Y*.67,gland-Y*.56,.394,IRON,"iron")
	if not timeline.meshes.has("throw"):
		_linkage()
	crank = _piece("throw")
	rod = _piece("conrod")
	slide = _piece("shoe",Z*.829)
	_process(0.)

func _steam_return(b: Batch, p: Vector3, s: float, lod: int) -> void:
	# Header, split steam chests and a return under the two guide bars.
	var foot := p+Vector3(2.49*s,-4.68,1.47)
	b.rod(foot,foot+Y*.91,.091,IRON,"iron")
	b.rod(foot,foot-Z*1.41,.101,IRON,"iron")
	var header := p+Vector3(0,3.81,-.549)
	b.rod(header-X*3.71,header+X*3.71,.116,BRASS,"brass")
	for dir: float in BOTH:
		var supply := header+X*dir*3.71
		var bottom := supply-Y*8.61
		var elbow := bottom+Z*1.66
		b.rod(supply,bottom,.119,BRASS,"brass")
		b.rod(bottom,elbow,.122,BRASS,"brass")
		b.rod(elbow,elbow-X*dir*3.52,.112,BRASS,"brass")
		b.part("sphere",elbow,Vector3.ONE*.29,BRASS,"brass")
		b.part("sphere",bottom,Vector3.ONE*.29,BRASS,"brass")
		b.rod(elbow-X*dir*3.32,elbow-X*dir*3.55,.159,IRON,"iron")
		for j in 3:
			var band := supply-Y*(j*3.61+.27)
			b.rod(band,band-Z*.29,.068,IRON,"iron")
			b.rod(band-Y*.081,band+Y*.081,.177,IRON,"iron")
		if lod==0:
			for h: float in [.96,6.46]:
				Instruments.flange(b,supply-Y*h,Y,.121)
			Instruments.flange(b,elbow-X*dir*1.84,X,.114)
	if lod!=0: return
	var gauge := p+Vector3(1.35*s,-3.91,1.349)
	var stem := gauge-Z*.101-Y*.89
	b.rod(gauge-Z*.101,stem,.064,BRASS,"brass")
	b.rod(stem,stem-Z*.188,.096,BRASS,"brass")
	b.rod(stem+Y*.17,stem+Y*.29,.104,IRON,"iron")
	Instruments.dial(b,gauge,Z,.273,s*.56)

func _linkage() -> void:
	var f := Forge.new()
	f.paint(IRON.srgb_to_linear())
	f.bevel(Vector3(.42,0,.8),Vector3(1.31,.354,.196),Basis.IDENTITY,.049)
	f.rod(Z*.68,Z*.914,.285,.258,24)
	f.paint(BRASS.srgb_to_linear())
	f.rod(Z*.909,Z*.971,.166,.149,8)
	f.rod(X*THROW+Z*.689,X*THROW+Z*1.15,.2,.172,24)
	timeline.meshes.throw = f.mesh()

	f = Forge.new()
	f.paint(STEEL.srgb_to_linear())
	f.bevel(-Y*LINK*.5,Vector3(.234,LINK,.16),Basis.IDENTITY,.051)
	f.paint(DARK.srgb_to_linear())
	f.bevel(-Y*LINK*.5+Z*.075,Vector3(.124,LINK-.4,.032),Basis.IDENTITY,.015)
	for y: float in [0.,-LINK]:
		var p := Y*y
		f.paint(IRON.srgb_to_linear())
		f.rod(p-Z*.155,p+Z*.142,.324,.317,32)
		f.paint(BRASS.srgb_to_linear())
		f.rod(p+Z*.14,p+Z*.196,.242,.227,32)
		f.ring(p+Z*.183,Z,.236,.033,32,6)
		f.paint(STEEL.srgb_to_linear())
		f.rod(p+Z*.19,p+Z*.244,.131,.131,6)
		f.rod(p+Z*.241,p+Z*.261,.064,.061,16)
		for dir: float in BOTH:
			f.rod(p+X*dir*.27+Z*.125,p+X*dir*.27+Z*.18,.035,.035,6)
	timeline.meshes.conrod = f.mesh()

	f = Forge.new()
	f.paint(IRON.srgb_to_linear())
	f.bevel(Vector3.ZERO,Vector3(1.02,.377,.257),Basis.IDENTITY,.047)
	f.rod(Z*.09,Z*.286,.18,.142,16)
	f.paint(BRASS.srgb_to_linear())
	for dir: float in BOTH:
		f.rod(X*dir*.48-Y*.204,X*dir*.48+Y*.204,.152,.152,16)
	f.paint(STEEL.srgb_to_linear())
	f.rod(Vector3.ZERO,-Y*2.59,.107,.107,20)
	timeline.meshes.shoe = f.mesh()
