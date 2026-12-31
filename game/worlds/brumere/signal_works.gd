extends RefCounted
## The operating floor is visible from all four elevations. Low shutters
## and the locking room remain opaque; glass only spans open sash bays.
const Batch = preload("batch.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Roof = preload("roof_works.gd")
const Foundry = preload("foundry_stock.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const LACQUER := Color("583933")
const OAK := Color("594938")
const FINISH := Color("988d73")
const INK := Color("232a2b")
const IRON := Color("343f3e")
const EDGE := Color("686960")
const BRONZE := Color("a57a45")
const BRICK := Color("6e5249")
const GREEN := Color("45504b")
const SLATE := Color("3c4348")
const TILE := 1 as Batch.Wear
const PAINT := 2 as Batch.Wear
var b: Batch
var lod: int
var p := Vector3.ZERO

func build(host: Batch, base: Vector3, level: int) -> void:
	b = host
	lod = level
	p = base
	if not host.palette.has("signal_stock"): _install(host.palette)
	b.box(p+Y*2.,Vector3(10,4.,5.4),BRICK,"signal_stock")
	b.box(p+Y*.25,Vector3(10.22,.48,5.57),Color("504b42"),"stone")
	b.box(p+Y*.53,Vector3(10.31,.115,5.65),EDGE,"stone")
	if lod==0: b.footprint(p,11.85,7.22,.47,0.,0.,Vector2(10.22,5.57))
	b.box(p+Y*4.32-Z*.39,Vector3(13.,.26,7.44),OAK,"wood")
	b.box(p+Y*4.32+X*4.83+Z*3.74,Vector3(3.34,.26,.74),OAK,"wood")
	_wood(p+Y*4.797,Vector3(11.52,.696,5.90),LACQUER)
	_wood(p+Y*7.596,Vector3(11.53,.426,5.949),LACQUER)
	b.box(p+Y*7.864,Vector3(11.67,.155,6.11),OAK,"wood")
	for s: float in BOTH:
		_sash(p+Z*2.942*s,Basis(X*s,Y,Z*s),12)
		_sash(p+X*5.691*s,Basis(-Z*s,Y,X*s),6)
		_pitch(s)
		_gable(s)
		if lod<=1: _balcony(s)
	_wood(p-X*5.517+Y*1.56,Vector3(1.213,3.11,1.657),OAK)
	_door(p-X*6.15,Basis(Z,Y,-X))
	if lod<=1:
		_window(p-X*3.82-Z*2.71,Basis(-X,Y,-Z))
		_window(p+X*1.61-Z*2.71,Basis(-X,Y,-Z))
		_window(p+X*5.01,Basis(-Z,Y,X))
		_window(p+Z*2.71,Basis.IDENTITY)
		_door(p+X*3.77-Z*2.716,Basis(-X,Y,-Z))
		_room()
		_stair()
	else:
		b.box(p+Y*6.29,Vector3(11.37,2.37,5.891),Color("644329"),"glow")
	b = null

static func _install(stock: Dictionary) -> void:
	var exterior := ShaderMaterial.new()
	exterior.shader = preload("signal_stock.gdshader")
	exterior.set_shader_parameter("brick",preload("res://assets/botanical/red_brick_03_diff_1k.jpg"))
	exterior.set_shader_parameter("brick_n",preload("res://assets/surfaces/red_brick_03_nor_gl_1k.jpg"))
	exterior.set_shader_parameter("sheet",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
	exterior.set_shader_parameter("slate_n",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	exterior.set_shader_parameter("grain",preload("res://assets/surfaces/weathered_brown_planks_diff_1k.jpg"))
	exterior.set_shader_parameter("grain_n",preload("res://assets/surfaces/weathered_brown_planks_nor_gl_1k.jpg"))
	exterior.set_shader_parameter("grime",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	exterior.set_shader_parameter("oxide",preload("wear/rusty_metal_06_diff_1k.jpg"))
	stock.signal_stock = exterior
	var glass := ShaderMaterial.new()
	glass.shader = preload("signal_glass.gdshader")
	glass.set_shader_parameter("grit",exterior.get_shader_parameter("grime"))
	glass.set_shader_parameter("film",stock.surface.get_shader_parameter("deposits"))
	glass.set_shader_parameter("streaks",exterior.get_shader_parameter("slate_n"))
	stock.signal_glass = glass
	stock.meshes.signal_pane = QuadMesh.new()
	var f := Forge.new()
	for i in 10:
		var q := X*(i-4.5)*.312
		f.paint(Color.WHITE.darkened(.25*(1.+sin(9.67*i))))
		f.box(q+Y*.0023*sin(i*8.31),Vector3(.309,.046,.369))
	stock.meshes.signal_tiles = f.mesh()
	f = Forge.new()
	for i in 4:
		var q := X*(i-1.5)*.241
		f.rod(q+Y*.128,q+Y*.944,.016,-1.,6)
		f.ring(q+Y*.677,Z,.126,.015,12,5)
		f.rod(q+Y*.51,q+X*.122+Y*.319,.013,-1.,5)
		f.rod(q+X*.122+Y*.319,q+Y*.141,.013,-1.,5)
	f.rod(X*-.50+Y*.137,X*.50+Y*.137,.027,-1.,7)
	f.rod(X*-.50+Y*.936,X*.50+Y*.936,.04,-1.,8)
	stock.meshes.signal_guard = f.mesh()
	# Pierced bargeboard. The top fillet and end droplet meet the next
	# casting, so the pattern reads as a lace edge in silhouette.
	f = Forge.new()
	f.box(Vector3.ZERO,Vector3(.591,.063,.069))
	f.ring(-Y*.334,Z,.286,.023,16,5,PI,TAU)
	for hand: float in BOTH:
		var root := X*.287*hand
		f.rod(root-Y*.009,root-Y*.33,.024,.017,6,false)
		f.ring(root-X*.069*hand-Y*.113,Z,.056,.013,10,4)
		f.rod(root-Y*.312,root-Y*.382,.036,.003,5)
	stock.meshes.signal_lace = f.mesh()
	Foundry.install(stock)
	if not stock.meshes.has("weather_tip"): stock.meshes.weather_tip=preload("foundry/weather_tip.res")

func _wood(c: Vector3, size: Vector3, tint: Color, frame:=Basis.IDENTITY) -> void:
	b.part("box",c,size,tint,"signal_stock",frame,PAINT)

func _sash(wall: Vector3, frame: Basis, count: int) -> void:
	var width := count*.928
	var centre := wall+Y*6.284
	_wood(wall+Y*7.518+frame.z*.099,Vector3(width+.415,.139,.139),LACQUER,frame)
	_wood(wall+Y*5.04+frame.z*.107,Vector3(width+.416,.082,.163),OAK,frame)
	for h: float in [5.112,7.411]:
		_wood(wall+Y*h,Vector3(width+.41,.144,.281),FINISH,frame)
	for i in count+1:
		var q := centre+frame.x*(i-count*.5)*.928
		var pier := i%3==0
		_wood(q,Vector3(.14 if pier else .064,2.346,.211 if pier else .122),LACQUER if pier else FINISH,frame)
		if i==count or lod>1: continue
		var bay := q+frame.x*.464
		b.part("signal_pane",bay,Vector3(.897,2.261,1.),Color.WHITE,"signal_glass",frame)
		_wood(bay+Y*.409,Vector3(.916,.054,.101),FINISH,frame)
		_wood(bay,Vector3(.029,2.22,.072),FINISH,frame)
		if lod!=0: continue
		_wood(bay-Y*1.484+frame.z*.032,Vector3(.811,.446,.077),LACQUER,frame)
		_wood(bay-Y*1.491+frame.z*.087,Vector3(.678,.344,.052),Color("4f322b"),frame)
		b.part("box",bay+Y*.394+frame.z*.064,Vector3(.083,.068,.039),BRONZE,"brass",frame)
	for side: float in BOTH:
		_wood(centre+frame.x*side*(width*.5+.063),Vector3(.223,3.31,.269),LACQUER,frame)

func _pitch(s: float) -> void:
	var frame := Basis(X,s*.48)
	var mid := p+Z*s*1.76+Y*8.68
	b.part("box",mid,Vector3(13.,.25,4.14),INK,"slate",frame)
	if lod==0:
		for j in 13:
			for i in 4:
				var x := (i-1.5)*3.208+(.077 if j%2 else -.077)
				var q := mid+frame.y*.161+frame.z*s*(j-6)*.316+X*x
				b.part("signal_tiles",q,Vector3(1.029,1.,1.),SLATE.darkened(.074*sin(i+1.27*j)),
						"signal_stock",frame*Basis(X,s*.098),TILE)
	var lip := p+Z*s*3.57+Y*7.69
	_wood(lip,Vector3(13.04,.254,.219),LACQUER)
	b.rod(lip-X*6.44+Z*s*.163,lip+X*6.44+Z*s*.163,.111,IRON,"iron")
	if lod>1: return
	for i in 13:
		var shoe := lip+X*(i-6.)
		b.rod(shoe-X*.044+Z*s*.161,shoe+X*.044+Z*s*.161,.135,EDGE,"iron")
		b.beam(shoe-Y*.067,shoe-Z*s*.679-Y*.344,.128,.142,OAK,"wood")
	var flue := p+X*3.9
	if s>0.:
		b.rod(flue+Y*9.34,flue+Y*11.24,.216,IRON,"iron")
		for h: float in [9.68,10.03,11.17]:
			b.rod(flue+Y*h,flue+Y*(h+.105),.293,EDGE,"iron")
		Roof.crest(b,p+Y*9.785,X,12.82,14)
	var mouth := lip+X*s*5.43+Z*s*.157
	b.rod(mouth,mouth-Y*.161,.137,IRON,"iron")
	var drain := p+X*4.813*s+Z*2.85*s+Y*3.87
	var seat := mouth-Y*3.41
	b.rod(mouth,seat,.091,IRON,"iron")
	b.rod(seat,drain,.091,IRON,"iron")
	b.rod(drain,drain-Y*3.78,.092,IRON,"iron")
	for q: Vector3 in [seat,drain,drain-Y*1.83,drain-Y*3.65,mouth-Y*.77]:
		b.rod(q-Y*.071,q+Y*.071,.117,EDGE,"iron")

func _gable(s: float) -> void:
	var wall := p+X*s*5.691
	for i in 10:
		var breadth := 5.908-(i*.542)
		_wood(wall+Y*(7.927+i*.169),Vector3(.148,.175,breadth),GREEN)
	var verge := p+X*s*6.443
	_wood(wall+X*s*.089+Y*8.58,Vector3(.161,1.529,.167),LACQUER)
	for end: float in BOTH:
		var frame := Basis(X,end*.48)
		_wood(verge+Z*end*1.781+Y*8.68,Vector3(.175,.352,4.14),OAK,frame)
		if lod!=0: continue
		for j in 7:
			var q := verge+X*s*.084+Y*9.572+frame.z*end*(.29+j*.587)
			var seat := Basis(-frame.z*s,frame.y,X*s)
			b.part("signal_lace",q,Vector3.ONE,Color("837c67"),"wood",seat)
	if lod<=1:
		b.part("weather_tip",verge+Y*9.58,Vector3.ONE*.766,IRON,"iron")

func _balcony(s: float) -> void:
	var deck := p+Y*4.45
	var frame := Basis(-Z*s,Y,X*s)
	for i in 8:
		var side := deck+X*s*6.352+Z*(i-3.5)*.997
		b.part("signal_guard",side,Vector3(.998,1.,1.),IRON,"iron",frame)
		if i%2==0:
			var foot := side-Z*.496
			b.rod(foot,foot+Y*1.052,.059,IRON,"iron")
			b.part("stud",foot+Y*1.11,Vector3.ONE*.151,EDGE,"iron")
	for x in 13:
		if s>0. and x<10: continue
		var foot := deck+X*(x-6.)+Z*s*4.013
		b.part("signal_guard",foot,Vector3.ONE,IRON,"iron")
		var post := foot-X*.487
		b.rod(post,post+Y*1.057,.054,IRON,"iron")
		b.part("stud",post+Y*1.087,Vector3.ONE*.152,EDGE,"iron")
		var nosing := foot-Y*.143+Z*s*.094
		b.box(nosing,Vector3(1.,.178,.122),IRON,"iron")
	for x: float in [-4.71,-2.56,.05,2.573,4.71]:
		var heel := p+X*x+Y*3.03+Z*s*2.723
		b.box(heel+Y*.538,Vector3(.186,1.294,.171),IRON,"iron")
		var head := heel+Z*s*(1.219 if s<0. or x>3.4 else .519)+Y*1.164
		b.beam(heel,head,.153,.162,IRON,"iron")
		b.box(heel.lerp(head,.5)+Y*.501,Vector3(.216,.19,absf(head.z-heel.z)),IRON,"iron")
		b.rod(heel-Z*s*.019,heel+Z*s*.111,.099,EDGE,"iron")
	for z: float in [-2.41,2.41]:
		var heel := p+X*s*5.036+Y*2.951+Z*z
		b.beam(heel,heel+X*s*1.343+Y*1.251,.167,.148,IRON,"iron")
		b.box(heel+Y*.492,Vector3(.171,1.314,.221),IRON,"iron")

func _window(mid: Vector3, frame: Basis) -> void:
	var centre := mid+Y*2.063
	b.part("box",centre,Vector3(1.44,1.724,.123),INK,"wood",frame)
	b.part("box",centre+frame.z*.071,Vector3(1.232,1.52,.055),Color("553b2a"),"glow",frame)
	b.part("signal_pane",centre+frame.z*.119,Vector3(1.22,1.52,1.),Color.WHITE,"signal_glass",frame)
	for i in range(-1,2):
		b.part("box",centre+frame.x*i*.31+frame.z*.122,Vector3(.036,1.538,.078),OAK,"wood",frame)
	for i in BOTH:
		b.part("box",centre+Y*i*.303+frame.z*.122,Vector3(1.237,.05,.082),OAK,"wood",frame)
		b.part("box",centre+frame.x*i*.676+frame.z*.122,Vector3(.089,1.67,.104),OAK,"wood",frame)
	b.part("box",centre-Y*.886,Vector3(1.74,.171,.476),EDGE,"stone",frame)
	for i in range(-4,5):
		var head := centre+frame.x*i*.181+Y*(1.012-.0064*i*i)
		b.part("box",head,Vector3(.176,.293,.25),Color("716553"),"stone",frame*Basis(Z,-.067*i))

func _door(foot: Vector3, frame: Basis) -> void:
	var front := foot+Y*1.382
	b.part("box",front,Vector3(1.49,2.77,.158),INK,"wood",frame)
	_wood(front+frame.z*.087,Vector3(1.293,2.61,.086),LACQUER,frame)
	if lod>1: return
	for i: float in BOTH:
		_wood(front+frame.x*i*.696+frame.z*.104,Vector3(.123,2.797,.149),OAK,frame)
		_wood(front+frame.x*i*.273-Y*.563+frame.z*.142,Vector3(.477,1.115,.069),LACQUER,frame)
	var pane := front+frame.z*.154+Y*.574
	b.part("box",pane,Vector3(1.105,.987,.044),Color("6a4127"),"glow",frame)
	b.part("signal_pane",pane+frame.z*.026,Vector3(1.105,.987,1.),Color.WHITE,"signal_glass",frame)
	for i in range(-1,2):
		b.part("box",pane+frame.x*i*.274+frame.z*.042,Vector3(.038,.982,.053),OAK,"wood",frame)
	b.part("box",pane+frame.z*.041,Vector3(1.123,.045,.061),OAK,"wood",frame)
	b.part("box",foot+Y*.083,Vector3(1.639,.149,.517),EDGE,"stone",frame)
	var latch := front+frame.x*.536-Y*.157+frame.z*.196
	b.rod(latch-frame.z*.078,latch+frame.z*.047,.067,BRONZE,"brass")
	b.part("sphere",latch+frame.z*.062,Vector3.ONE*.119,BRONZE,"brass")
	var bulb := foot+frame.z*.442+Y*3.214
	b.rod(bulb+Y*.179,bulb+Y*.179-frame.z*.465,.04,IRON,"iron")
	b.rod(bulb+Y*.179-frame.z*.413,bulb+Y*.179-frame.z*.487,.13,IRON,"iron")
	b.part("cylinder",bulb,Vector3(.21,.32,.21),Color("ffbd6a"),"glow")
	for key in ["gas_cage","gas_shade"]:
		b.part(key,bulb,Vector3.ONE*.383,IRON,"iron",frame)
	if lod==0:
		b.task(bulb-Y*.181,front+Y*.721,Color("ffc883"),.77,3.78,61.,.19,LACQUER,1.14,frame.z)

func _stair() -> void:
	var bottom := p+Vector3(-4.46,.059,3.97)
	for s: float in BOTH:
		var end := bottom+Z*s*.595
		b.beam(end-X*.163,end+Vector3(7.88,4.172,0.),.092,.249,OAK,"wood")
		if s<0. or lod>0: b.rod(end+Y*1.315,end+Vector3(7.806,5.517,0.),.053,IRON,"iron")
		for i in range(0,21,2):
			var q := end+Vector3(i*.39,i*.21,0.)
			if s<0. or lod>0: b.rod(q,q+Y*1.326,.039,IRON,"iron")
			b.part("stud",q+Y*1.324,Vector3.ONE*(.127 if i%10 else .181),IRON,"iron")
		for i: int in [9,18]:
			var leg := end+X*i*.39
			b.box(leg+Y*i*.105,Vector3(.166,i*.21,.176),OAK,"wood")
			b.box(leg+Y*.092,Vector3(.31,.205,.32),EDGE,"stone")
			b.box(leg+Y*.231,Vector3(.221,.108,.228),IRON,"iron")
			b.footprint(leg,.85,.86,.52,.22)
			b.beam(leg+Y*.35,leg+X*1.43+Y*(i*.21+.689),.126,.139,OAK,"wood")
	for i in 21:
		var c := bottom+Vector3(.39*i,.185+i*.21,0.)
		b.box(c-X*.167,Vector3(.074,.037,1.186),IRON,"iron")
		if lod>0: b.box(c-Y*.104,Vector3(.41,.18,1.19),OAK,"wood")
	b.box(p+X*3.823+Z*4.32+Y*4.324,Vector3(1.356,.236,.56),OAK,"wood")
	b.box(bottom-X*.239,Vector3(.426,.181,1.385),EDGE,"stone")

func _room() -> void:
	var bed := p+Y*4.456
	for s: float in BOTH:
		b.box(bed+X*s*4.197+Y*1.613,Vector3(.168,3.225,.174),OAK,"wood")
		b.box(bed+X*s*4.197+Y*3.111,Vector3(.196,.174,5.819),OAK,"wood")
	# Cabinet and block instruments at the back, clear of the windows.
	b.box(bed+Z*2.209+Y*.857,Vector3(6.421,1.72,.673),OAK,"wood")
	b.box(bed+Z*2.209+Y*1.749,Vector3(6.602,.094,.757),LACQUER,"wood")
	b.box(bed-Z*1.577+Y*.524,Vector3(6.924,.964,.597),IRON,"iron")
	b.box(bed-Z*1.577+Y*1.011,Vector3(7.014,.184,.711),OAK,"wood")
	for i in 14:
		var lever := bed+X*(i-6.5)*.469-Z*1.584+Y*1.116
		var reach := Y.rotated(X,.27 if i%4 else -.335)
		b.rod(lever,lever+reach*.682,.043,[LACQUER,BRONZE,GREEN,IRON][i%4],"enamel")
		b.rod(lever+reach*.614,lever+reach*.863,.051,FINISH,"brass")
		b.part("stud",lever+reach*.88,Vector3.ONE*.111,OAK,"wood")
		if lod==0:
			b.rod(lever-X*.164,lever+X*.164,.117,EDGE,"iron")
			b.rod(lever+reach*.349,lever+reach*.453,.056,BRONZE,"brass")
	for i in 7:
		var q := bed+X*(i-3.)*.83+Z*2.16+Y*2.01
		b.box(q,Vector3(.67,.479,.437),IRON,"iron")
		b.rod(q-Z*.21,q-Z*.259,.193,BRONZE,"brass")
		b.rod(q-Z*.258,q-Z*.278,.153,Color("e4cf9d"),"enamel")
		b.rod(q-Z*.281,q-Z*.282+Y.rotated(Z,i*1.47)*.128,.01,INK,"iron")
	for x: float in [-3.46,0.,3.46]:
		var bulb := bed+Y*2.397+X*x-Z*.549
		b.rod(bulb,bulb+Y*.843,.028,BRONZE,"brass")
		b.part("cone",bulb+Y*.169,Vector3(.756,.23,.756),GREEN,"enamel")
		b.part("torus",bulb+Y*.073,Vector3(.792,.354,.792),BRONZE,"brass")
		b.part("sphere",bulb,Vector3(.185,.218,.185),Color("ffd595"),"glow")
		if lod==0: b.task(bulb-Y*.109,bulb-Y*1.171-Z*.9,Color("ffcb84"),1.96,3.82,58.,.172,OAK,1.27)

static func gantry(host: Batch, root: Vector3, level: int) -> void:
	var centre := root-Z*2.75
	for s: float in BOTH:
		var foot := root+Z*(7.5 if s>0. else -13.)
		host.rod(foot,foot+Y*1.15,.427,Color("665f54"),"stone")
		host.rod(foot+Y*1.06,foot+Y*1.36,.483,IRON,"iron")
		for d: float in BOTH:
			var post := foot+X*.211*d
			host.rod(post+Y,post+Y*8.48,.094,IRON,"iron")
			var corner := post+Y*4.73-Z*s*2.31
			var last := post+Y*4.73
			for i in range(1,10):
				var arc := corner+Z.rotated(X,-s*i*PI/18.)*s*2.31
				host.beam(last,arc,.113,.157,IRON,"iron")
				last=arc
			if level>1 or s<0.: continue
			var walk := centre+Y*8.389+X*.592*d
			host.rod(walk-Z*10.47+Y*1.035,walk+Z*10.47+Y*1.035,.037,IRON,"iron")
			host.rod(walk-Z*10.47+Y*.49,walk+Z*10.47+Y*.49,.023,IRON,"iron")
			for i in 15:
				var stanchion := walk+Z*(i-7)*1.49
				host.rod(stanchion,stanchion+Y*1.048,.039,IRON,"iron")
				host.rod(stanchion-Y*.048,stanchion+Y*.131,.069,EDGE,"iron")
		if level>1: continue
		for i in 14:
			var rung := foot+Y*(1.315+i*.476)
			host.rod(rung-X*.222,rung+X*.222,.031,EDGE,"iron")
			if i%3==0: host.box(rung,Vector3(.659,.132,.285),INK,"iron")
		var q := foot+Y*7.655
		for d: float in BOTH:
			var plate := q+X*d*.378
			host.box(plate,Vector3(.099,1.53,.55),IRON,"iron")
			for y in 6:
				host.part("stud",plate+X*d*.064+Y*(y-2.5)*.229,Vector3.ONE*.089,EDGE,"iron")
	for j in 21:
		var a := root+Z*(j-13.)
		for d: float in BOTH:
			var base := a+X*.264*d
			host.beam(base+Y*7.06,base+Y*8.3+Z,.103,.11,IRON,"iron")
			host.beam(base+Y*8.3+X*.105*d,base+Y*7.06+Z+X*.105*d,.09,.089,IRON,"iron")
			if level==0:
				host.box(base+Y*7.68+Z*.5+X*d*.13,Vector3(.071,.219,.213),EDGE,"iron")
				host.part("stud",base+Y*7.68+Z*.5+X*d*.174,Vector3.ONE*.082,BRONZE,"iron")
		if level==0: host.box(a+Y*8.375+Z*.266,Vector3(1.33,.062,.932),OAK,"wood")
	host.box(centre+Y*8.302,Vector3(1.396,.117,21.2),IRON,"iron")
	host.box(centre+Y*7.061,Vector3(.978,.116,21.2),IRON,"iron")

static func lamp(host: Batch, position: Vector3, colour: Color, level: int) -> void:
	var p := position
	host.rod(p-X*.19,p+X*.167,.41,IRON,"iron")
	host.rod(p-X*.229,p-X*.178,.322,EDGE,"iron")
	host.rod(p-X*.268,p-X*.223,.261,INK,"iron")
	host.part("sphere",p-X*.274,Vector3(.176,.409,.409),colour,"glow")
	host.rod(p+Y*.35,p+Y*1.194,.059,INK,"iron")
	if level>0: return
	host.part("torus",p-X*.253,Vector3(.518,.241,.518),BRONZE,"brass",Basis(Z,PI*.5))
	for i in 8:
		var pin := p-X*.213+Y.rotated(X,i*PI*.25)*.365
		host.rod(pin-X*.018,pin+X*.031,.036,EDGE,"iron")
	var leg := p+X*.26-Z*.276
	host.rod(leg-Y*2.07,leg+Y*.324,.047,IRON,"iron")
	host.beam(leg-Y*1.918,leg+Z*.337-Y*.411,.065,.044,IRON,"iron")
	host.rod(leg+Y*.114,leg+Y*.114+Z*.421,.05,EDGE,"iron")
	for offset: float in [-.926,-1.728]:
		host.rod(p+X*.213+Y*offset,p+X*.213+Y*(offset+.123),.156,EDGE,"iron")
