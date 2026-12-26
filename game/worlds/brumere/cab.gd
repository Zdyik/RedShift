extends RefCounted
## Station cab and parcels dray, both on the same rear-boiler steam chassis.
## Local forward is -Z, tyre contact y=0. Paint and trim are shared by batch.
const Batch = preload("batch.gd")
const Instruments = preload("instruments.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const BLACK := Color("17191a")
const IRON := Color("424242")
const RIM := Color("aa7b46")
const GILT := Color("d6a35c")
const NUT := Color("74431d")
const COPPER := Color("ad622e")
const WALNUT := Color("573626")
const VELVET := Color("772539")
const WINE := Color("450f1d")
const X_AXIS := Basis(Vector3.BACK,PI*.5)
const Z_AXIS := Basis(Vector3.RIGHT,PI*.5)
var b: Batch
var t := Transform3D.IDENTITY
var enamel: Color
var velvet: Material
var glass: Material

func _init() -> void:
	var windows := StandardMaterial3D.new()
	windows.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	windows.albedo_color = Color(.36,.49,.52,.27)
	windows.roughness = .091
	windows.metallic = .41
	glass = windows
	var mohair := StandardMaterial3D.new()
	mohair.vertex_color_use_as_albedo = true
	mohair.roughness = .89
	mohair.rim_enabled = true
	mohair.rim = .42
	mohair.rim_tint = .81
	mohair.normal_enabled = true
	mohair.normal_texture = preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg")
	mohair.uv1_scale = Vector3(4.,3.,1.)
	mohair.normal_scale = .56
	velvet = mohair

func build(batch: Batch, at: Vector3, yaw: float, freight: bool) -> void:
	b = batch
	b.palette["cab_glass"] = glass
	b.palette["mohair"] = velvet
	t = Transform3D(Basis(Y,yaw),at)
	enamel = Color("62392b") if freight else Color("22483f")
	_chassis()
	_plant()
	_driving_box()
	if freight: _parcels()
	else: _saloon()
	b = null

func _part(kind: String, p: Vector3, size: Vector3, color: Color, mat: String, basis := Basis.IDENTITY) -> void:
	b.part(kind,t*p,size,color,mat,t.basis*basis)

func _box(p: Vector3, size: Vector3, color: Color, mat := "iron") -> void:
	_part("box",p,size,color,mat)

func _drum(p: Vector3, dia: float, width: float, c: Color, mat := "brass", basis := Basis.IDENTITY) -> void:
	_part("cylinder",p,Vector3(dia,width,dia),c,mat,basis)

func _ring(p: Vector3, dia: float, width: float, c: Color, mat := "brass", basis := Basis.IDENTITY) -> void:
	_part("torus",p,Vector3(dia,width*10.,dia),c,mat,basis)

func _rod(p: Vector3, q: Vector3, r: float, c: Color, mat := "brass") -> void:
	b.rod(t*p,t*q,r,c,mat)

func _bar(p: Vector3, q: Vector3, w: float, d: float, c: Color, mat := "iron") -> void:
	b.beam(t*p,t*q,w,d,c,mat)

func _solid(p: Vector3, size: Vector3) -> void:
	b.solid_basis(t*p,size,t.basis)

func _light(lamp: Light3D, p: Vector3, pitch: float, power: float) -> void:
	lamp.position = t*p+b.shift
	lamp.basis = t.basis*Basis(X,pitch)
	lamp.light_color = Color("ffc17b")
	lamp.light_energy = power
	lamp.light_volumetric_fog_energy = .38
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 17.
	lamp.distance_fade_length = 17.
	b.root.add_child(lamp)

func _chassis() -> void:
	_box(Vector3(0,.751,.02),Vector3(1.46,.125,4.32),BLACK)
	_box(Vector3(0,.81,.02),Vector3(1.52,.066,4.24),WALNUT,"wood")
	_solid(Vector3(0,.55,.025),Vector3(1.55,.84,4.45))
	# Twin longitudinal channel sections and the end buffers.
	for s: float in BOTH:
		_box(Vector3(s*.48,.603,0),Vector3(.12,.18,4.46),IRON)
		_rod(Vector3(s*.736,.746,-2.15),Vector3(s*.736,.746,2.18),.026,GILT)
		_box(Vector3(0,.62,s*2.227),Vector3(1.61,.204,.13),enamel)
		_rod(Vector3(-.81,.66,s*2.304),Vector3(.81,.66,s*2.304),.028,RIM)
		for x: float in [-.62,-.46,.46,.62]:
			_drum(Vector3(x,.61,s*2.296),.051,.035,GILT,"brass",Z_AXIS)
		for z: float in [-2.,2.]:
			_bar(Vector3(.59*s,.59,z),Vector3(.59*s,.61,1.12*z),.13,.09,BLACK)
	for rear in [false,true]:
		var z := 1.41 if rear else -1.49
		var radius := .678 if rear else .548
		_rod(Vector3(-.96,radius,z),Vector3(.96,radius,z),.078,BLACK,"iron")
		_drum(Vector3(0,radius,z),.36,.39,IRON,"iron",X_AXIS)
		for s: float in BOTH:
			_wheel(Vector3(s*.899,radius,z),s,radius)
			_solid(Vector3(s*.887,radius,z),Vector3(.264,radius*1.92,radius*1.66))
			# Stacked half-elliptic springs with a brass shackle at either end.
			for j in 3:
				var a := Vector3(s*.63,.422+j*.032,z)
				for side: float in BOTH:
					var tip := a+Z*side*(.57-j*.08)+Y*.165
					_bar(a,tip,.08,.029,IRON)
					if j == 0: _drum(tip,.091,.13,RIM,"brass",X_AXIS)
	for s: float in BOTH:
		# Crosshead, guides and the eccentric link to the rear crank.
		var p := Vector3(s*.685,.414,-.411)
		_drum(p,.304,.62,enamel,"iron",Z_AXIS)
		for dz: float in [-.302,-.18,.179,.3]:
			_drum(p+Z*dz,.338,.047,RIM,"brass",Z_AXIS)
		var q := p+Z*.871
		_rod(p,q,.047,GILT)
		_box(q,Vector3(.134,.194,.21),IRON)
		for h: float in BOTH:
			_rod(p+Y*h*.113,q+Y*h*.113+Z*.14,.026,IRON,"iron")
		var pin := Vector3(.69*s,.548,1.41+s*.145)
		_bar(q,pin,.077,.123,IRON)
		for r: Vector3 in [q,pin]: _drum(r,.125,.2,GILT,"brass",X_AXIS)
		_rod(pin,Vector3(.69*s,.678,1.41),.054,IRON,"iron")
		_box(Vector3(s*.905,.356,.258),Vector3(.37,.069,.868),BLACK)
		_solid(Vector3(s*.905,.216,.258),Vector3(.37,.388,.868))
		for j in 7:
			_box(Vector3(s*.91,.397,.258+(j-3)*.12),Vector3(.327,.015,.019),RIM,"brass")
		for dz: float in [-.072,.58]:
			_bar(Vector3(s*.707,.709,dz),Vector3(s*.8,.344,dz),.063,.082,IRON)

func _wheel(p: Vector3, s: float, r: float) -> void:
	_ring(p,r*2.,.146,BLACK,"base",X_AXIS)
	_ring(p,r*1.78,.117,NUT,"wood",X_AXIS)
	_ring(p+X*s*.049,r*1.831,.043,RIM,"brass",X_AXIS)
	_drum(p,.298,.242,enamel,"iron",X_AXIS)
	_drum(p+X*s*.115,.249,.065,GILT,"brass",X_AXIS)
	_drum(p+X*s*.149,.168,.042,BLACK,"iron",X_AXIS)
	_drum(p+X*s*.17,.11,.033,RIM,"brass",X_AXIS)
	for i in 16:
		var axis := Y.rotated(X,i*PI/8.)
		_bar(p+axis*.116,p+axis*(r*.841),.041,.049,RIM,"wood")
		if i%2 == 0: _drum(p+axis*.106+X*s*.144,.033,.041,IRON,"iron",X_AXIS)
	# Curved mudguards and rolled, polished outer bead.
	var old := p+Y.rotated(X,-1.18)*(r+.085)
	for i in range(1,15):
		var q := p+Y.rotated(X,-1.18+i*2.36/14.)*(r+.085)
		_bar(old,q,.232,.035,enamel)
		_rod(old+X*.11*s,q+X*.11*s,.012,RIM)
		if i in [2,6,12]: _rod(q,p-X*s*.189+Y*.064,.021,BLACK,"iron")
		old = q

func _plant() -> void:
	# Vertical fire-tube boiler, copper manifold and flared stack.
	var p := Vector3(0,0,1.925)
	_solid(p+Y*1.33,Vector3(1.39,1.66,.88))
	_drum(p+Y*1.06,.851,.46,BLACK,"iron")
	_drum(p+Y*1.62,.774,1.19,COPPER)
	_part("sphere",p+Y*2.17,Vector3(.78,.46,.78),WALNUT,"brass")
	for y: float in [.91,1.14,1.27,1.88,2.16]:
		_drum(p+Y*y,.824,.065,BLACK,"iron")
		_drum(p+Y*(y+.041),.838,.027,RIM)
	_drum(p+Y*2.524,.228,.47,BLACK,"iron")
	for y: float in [2.33,2.42,2.714,2.825]:
		_drum(p+Y*y,.299,.056,GILT)
	_part("cone",p+Y*2.83,Vector3(.46,.55,.46),BLACK,"iron",Basis(X,PI))
	_ring(p+Y*3.097,.482,.064,GILT)
	_drum(p+Y*3.105,.397,.011,BLACK,"base")
	_drum(p+Y*1.459+Z*.393,.476,.075,BLACK,"iron",Z_AXIS)
	_ring(p+Y*1.459+Z*.434,.455,.048,RIM,"brass",Z_AXIS)
	for i in 6:
		_box(p+Vector3(0,1.33+i*.046,.437),Vector3(.228,.019,.014),Color("cb521f"),"glow")
	for side: float in BOTH:
		var foot := p+X*.552*side
		_drum(foot+Y*1.237,.276,.78,enamel,"iron")
		for y: float in [.93,1.49,1.611]: _drum(foot+Y*y,.304,.045,RIM)
		_rod(foot+Y*1.6,foot+Y*2.043,.048,COPPER)
		_rod(foot+Y*2.043,p+Y*2.043,.049,COPPER)
		_part("sphere",foot+Y*2.043,Vector3.ONE*.135,GILT,"brass")
		var valve := foot+Y*1.836
		_rod(valve,valve+Z*.208,.035,IRON,"iron")
		_ring(valve+Z*.21,.242,.055,VELVET,"iron",Z_AXIS)
		for i in 3:
			var arm := X.rotated(Z,i*PI/3.)*.111
			_rod(valve+Z*.21-arm,valve+Z*.21+arm,.011,RIM)
		var red := foot+Y*1.26+Z*.183
		_drum(red,.168,.104,IRON,"iron",Z_AXIS)
		_drum(red+Z*.065,.122,.035,Color("b5371c"),"glow",Z_AXIS)
		for y: float in [1.25,1.88,2.161]:
			for j in 7:
				var u := Z.rotated(Y,side*(j+.5)*PI/8.)
				_part("sphere",p+Y*y+u*.413,Vector3.ONE*.034,GILT,"brass")

func _driving_box() -> void:
	# Padded driver's perch, inclined steering column, hand throttle and
	# pressure gauges on a varnished dashboard ahead of the glazed saloon.
	_box(Vector3(0,1.053,-1.024),Vector3(1.28,.46,.464),enamel)
	_box(Vector3(0,1.299,-1.024),Vector3(1.28,.154,.477),WALNUT,"wood")
	_solid(Vector3(0,1.09,-1.444),Vector3(1.34,.71,1.429))
	for i in 8:
		_part("sphere",Vector3((i-3.5)*.155,1.356,-1.031),Vector3(.194,.17,.505),WALNUT,"leather")
	_box(Vector3(0,1.25,-1.991),Vector3(1.32,.792,.133),enamel)
	_box(Vector3(0,1.644,-1.991),Vector3(1.4,.069,.179),WALNUT,"wood")
	_box(Vector3(0,1.45,-1.91),Vector3(1.15,.28,.046),NUT,"wood")
	_dashboard()
	var steering := Vector3(.244,1.585,-1.53)
	var incline := Basis(X,.58)
	_rod(steering,steering-incline.y*.868,.037,IRON,"iron")
	_ring(steering,.422,.044,WALNUT,"wood",incline)
	_drum(steering,.117,.097,RIM,"brass",incline)
	for j in 4: _rod(steering,steering+incline*X.rotated(Y,j*PI*.5)*.184,.013,RIM)
	_drum(steering+incline.y*.051,.09,.012,enamel,"enamel",incline)
	_drum(steering+incline.y*.061,.038,.011,GILT,"brass",incline)
	for j in 6:
		var pin := steering+incline.y*.06+incline*X.rotated(Y,j*PI/3.)*.036
		_drum(pin,.009,.006,RIM,"brass",incline)
	for side: float in BOTH:
		var foot := Vector3(side*.6,.849,-1.473)
		var top := foot+Vector3(0,.68,side*.132)
		_drum(foot+Y*.035,.132,.08,IRON,"iron")
		_drum(foot+Y*.08,.115,.026,GILT)
		_rod(foot,top,.023,RIM)
		_drum(top-Y*.057,.063,.022,GILT)
		_part("sphere",top,Vector3(.097,.134,.097),WALNUT,"leather")
		_drum(top+Y*.061,.052,.012,GILT)
		_rod(foot+Y*.027,foot+Y*.027+Z*.37,.029,BLACK,"iron")
		var light := Vector3(side*.592,1.434,-2.149)
		_drum(light,.319,.192,BLACK,"iron",Z_AXIS)
		_ring(light-Z*.096,.353,.069,GILT,"brass",Z_AXIS)
		_part("sphere",light-Z*.102,Vector3(.29,.29,.103),Color("ffb969"),"glow")
		for x: float in [-.079,0.,.079]:
			var p := light-Z*.156+X*x
			_rod(p-Y*.132,p+Y*.132,.007,RIM)
		_drum(light+Y*.187,.126,.07,RIM)
		_rod(light-Y*.143,light-Y*.44,.041,RIM)
		_rod(light-Y*.423,light-Y*.423+Z*.152,.039,RIM)
		var beam := SpotLight3D.new()
		beam.spot_angle = 31.
		beam.spot_range = 6.8
		_light(beam,light-Z*.194,-.447,3.3)
	# Horseshoe grille and drive head badge.
	_box(Vector3(0,1.247,-2.076),Vector3(.801,.653,.055),BLACK)
	for j in range(-7,8):
		_box(Vector3(j*.048,1.247,-2.113),Vector3(.017,.58,.02),RIM,"brass")
	for y: float in [.937,1.562]: _rod(Vector3(-.403,y,-2.133),Vector3(.403,y,-2.133),.026,GILT)
	_drum(Vector3(0,1.235,-2.146),.283,.059,enamel,"iron",Z_AXIS)
	_ring(Vector3(0,1.235,-2.181),.286,.033,GILT,"brass",Z_AXIS)
	_crest(Vector3(0,1.235,-2.184),X)

func _dashboard() -> void:
	var main := b
	var board := Vector3(0,1.46,-1.85)
	b = main.detail(t*board,24.)
	for i in range(-2,3):
		var dial := board+X*i*.196
		_drum(dial-Z*.018,.177,.048,BLACK,"iron",Z_AXIS)
		Instruments.dial(b,t*dial,t.basis.z,.083,[.77,-.57,.37,-.88,1.31][i+2],
				["LB / IN²","GAL","M.P.H.","IN / HG","LB / IN²"][i+2])
	for y: float in [1.32,1.58]:
		_rod(Vector3(-.55,y,-1.884),Vector3(.55,y,-1.884),.005,RIM)
	for s: float in BOTH:
		for h: float in [1.347,1.556]:
			var stud := Vector3(s*.544,h,-1.884)
			_drum(stud,.026,.008,GILT,"brass",Z_AXIS)
			_bar(stud+Z*.004-X*.008,stud+Z*.004+X*.008,.0025,.0025,BLACK)
		for i in 8:
			var knot := Vector3((i-3.5)*.155,1.438,-1.031+s*.058)
			_drum(knot,.024,.008,COPPER,"brass")
		_rod(Vector3(-.625,1.37,-1.031+s*.229),Vector3(.625,1.37,-1.031+s*.229),.007,NUT,"leather")
	_box(Vector3(0,1.352,-1.879),Vector3(.94,.038,.007),enamel,"enamel")
	Instruments.print_mark(b,t*Vector3(0,1.352,-1.873),t.basis.z,Y,
		"STEAM        WATER        SPEED        DRAFT         OIL",.874,.031,Color("ffdc99"),false)
	# A hooded lamp mounted to the dash, its filament over the enamel faces.
	var foot := Vector3(-.50,1.689,-1.972)
	var lamp := Vector3(-.372,1.971,-1.592)
	_drum(foot,.127,.034,BLACK,"iron")
	_drum(foot+Y*.019,.113,.017,RIM)
	var elbow := foot+Y*.34
	_rod(foot,elbow,.014,RIM)
	_rod(elbow,lamp+Y*.058,.014,GILT)
	_part("sphere",elbow,Vector3.ONE*.052,GILT,"brass")
	_drum(lamp+Y*.063,.079,.073,BLACK,"enamel")
	_part("cone",lamp+Y*.037,Vector3(.197,.101,.197),enamel,"enamel")
	_ring(lamp-Y*.012,.199,.012,RIM)
	_part("sphere",lamp-Y*.017,Vector3(.116,.081,.116),Color("ffd198"),"glow")
	b.task(t*(lamp-Y*.064),t*(board+Z*.018),Color("ffda9b"),.63,1.39,61.,.046,Color("986241"),.69,t.basis.z)
	b = main

func _crest(p: Vector3, along: Vector3) -> void:
	for i in 8:
		var theta := PI*i*.25
		var q := p+(.11 if i%2 == 0 else .07)*(Y*cos(theta)+along*sin(theta))
		_rod(p,q,.012,GILT)

func _saloon() -> void:
	# A berlina with facing benches, doors centred between the axles,
	# varnished waist rail, fully glazed top lights and a cambered roof.
	var centre := Vector3(0,0,.307)
	_solid(centre+Y*1.832,Vector3(1.526,2.09,2.177))
	_box(centre+Y*.971,Vector3(1.454,.265,2.177),enamel)
	for y: float in [.861,1.423,1.524,2.364,2.615]:
		var w := .058 if y == 1.524 else .031
		for side: float in BOTH:
			_box(centre+Y*y+X*.737*side,Vector3(.062,w,2.225),RIM,"brass")
			_box(centre+Y*y+Z*1.079*side,Vector3(1.536,w,.069),RIM,"brass")
	for s: float in BOTH:
		var end := centre+Z*s*1.067
		_box(end+Y*1.285,Vector3(1.428,.45,.079),enamel)
		_box(end+Y*2.046,Vector3(1.42,1.045,.014),Color.WHITE,"cab_glass")
		for x: float in [-.728,-.243,.243,.728]:
			_box(end+Vector3(x,2.047,0),Vector3(.056,1.145,.056),enamel)
			_box(end+Vector3(x,2.046,.031*s),Vector3(.017,1.145,.012),RIM,"brass")
		var seat := centre+Z*s*.802
		var panel := end+Y*1.814
		_box(panel,Vector3(1.34,.627,.07),WALNUT,"wood")
		for h: float in [-.25,.25]:
			_rod(panel+Vector3(-.627,h,.051*s),panel+Vector3(.627,h,.051*s),.014,RIM)
		for x: float in [-.623,-.179,.179,.623]:
			_rod(panel+Vector3(x,-.25,.051*s),panel+Vector3(x,.25,.051*s),.016,GILT)
		_crest(panel+Z*.059*s,X)
		_box(seat+Y*1.474,Vector3(1.34,.269,.483),WINE,"mohair")
		_box(seat+Y*1.814+Z*s*.152,Vector3(1.319,.661,.155),WINE,"mohair")
		for j in 8:
			var section := seat+X*(j-3.5)*.159
			_part("sphere",section+Y*1.605,Vector3(.214,.166,.518),VELVET,"mohair")
			_part("sphere",section+Y*1.842+Z*s*.094,Vector3(.214,.624,.219),VELVET,"mohair")
			for h: float in [1.755,1.974]:
				_part("sphere",section+Y*h-Z*s*.009,Vector3.ONE*.036,GILT,"brass")
		for sign_z: float in BOTH:
			var endrest := seat+X*sign_z*.631
			_rod(endrest+Y*1.791-Z*s*.232,endrest+Y*1.791+Z*s*.133,.054,WALNUT,"wood")
			_rod(endrest+Y*1.791-Z*s*.212,endrest+Y*1.56-Z*s*.212,.024,RIM)
		var edge := centre+X*s*.722
		_box(edge+Y*1.285,Vector3(.049,.45,2.128),enamel)
		_box(edge+X*s*.096+Y*.618,Vector3(.253,.066,.786),RIM,"brass")
		_box(edge+Y*2.057,Vector3(.014,1.051,2.116),Color.WHITE,"cab_glass")
		for dz: float in [-1.057,-.39,.39,1.057]:
			var stile := edge+Z*dz
			_box(stile+Y*1.745,Vector3(.077,1.744,.076),enamel)
			_box(stile+Y*1.748+X*s*.042,Vector3(.015,1.734,.019),GILT,"brass")
			for h: float in [1.48,2.333,2.532]:
				_box(stile+Y*h,Vector3(.089,.076,.109),RIM,"brass")
		for q: float in BOTH:
			var lower := edge+Z*q*.725
			_box(lower+Y*1.146+X*s*.009,Vector3(.052,.472,.535),BLACK)
			_box(lower+Y*1.146+X*s*.042,Vector3(.033,.423,.487),enamel)
			# Folded mohair curtains, tied back at waist height.
			for j in 5:
				var upper := lower+Vector3(-s*.049,2.571,q*(.066+.042*j))
				var tie := lower+Vector3(-s*.049,1.819,q*(.188+.018*j))
				_rod(upper,tie,.034,VELVET,"mohair")
				_rod(tie,tie-Y*.278-Z*q*j*.02,.031,WINE,"mohair")
			_box(lower+Vector3(-s*.032,1.824,q*.223),Vector3(.097,.039,.15),GILT,"brass")
		var door := edge+X*s*.054
		_box(door+Y*1.152,Vector3(.063,.521,.68),enamel)
		_drum(door+Y*1.152+X*s*.035,.332,.042,BLACK,"iron",X_AXIS)
		_ring(door+Y*1.152+X*s*.058,.342,.051,GILT,"brass",X_AXIS)
		_crest(door+Y*1.152+X*s*.066,Z)
		for y: float in [.963,1.364]: _drum(door+Y*y-Z*.348,.05,.124,GILT)
		var latch := door+Y*1.36+Z*.285
		_rod(latch,latch+X*s*.097,.031,RIM)
		_rod(latch+X*s*.097,latch+X*s*.097-Z*.139,.021,GILT)
		_rod(door+Y*.772-Z*.447,door+Y*1.389-Z*.447,.021,GILT)
		for z: float in [-1.,1.]:
			var lamp := edge+X*s*.085+Z*z*.963+Y*2.413
			_drum(lamp,.117,.193,Color("e3a551"),"glow")
			_drum(lamp-Y*.096,.14,.059,RIM)
			_part("cone",lamp+Y*.144,Vector3(.185,.111,.185),BLACK,"iron")
	_roof(centre,2.57,2.53)
	_drum(centre+Y*2.631,.36,.112,RIM)
	_part("sphere",centre+Y*2.557,Vector3(.293,.19,.293),Color("e99d52"),"glow")
	var ceiling := OmniLight3D.new()
	ceiling.omni_range = 1.76
	_light(ceiling,centre+Y*2.409,0.,.58)
	for s: float in BOTH:
		for j in range(-5,6):
			var h := .177-.00329*j*j
			_box(centre+Vector3(j*.123,2.539+.5*h,s*1.069),Vector3(.124,h,.066),enamel)
		var p := centre+X*s*.624
		_rod(p+Y*2.848-Z*.951,p+Y*2.848+Z*.951,.022,GILT)
		for i in 7:
			var a := p+Z*(i-3)*.317
			_rod(a+Y*2.626,a+Y*2.848,.017,RIM)
		var end := centre+Z*s*.951+Y*2.848
		_rod(end-X*.624,end+X*.624,.022,GILT)

func _roof(p: Vector3, y: float, depth: float) -> void:
	for i in range(-7,7):
		var a := p+Vector3(i*.123,y+.161-.00329*i*i,0)
		var c := p+Vector3((i+1)*.123,y+.161-.00329*(i+1)*(i+1),0)
		_bar(a,c,depth,.077,BLACK,"base")
		for s: float in BOTH:
			_rod(a+Z*depth*.5*s,c+Z*depth*.5*s,.025,RIM)
	for s: float in BOTH:
		var edge := p+Y*y+X*.862*s
		_rod(edge-Z*depth*.5,edge+Z*depth*.5,.037,GILT)

func _parcels() -> void:
	# Under a shallow driver's canopy the cab gives way to an open
	# slatted bed. Rolled carpets and steamer trunks are secured at each side.
	var bed := Vector3(0,.89,.284)
	_box(bed,Vector3(1.508,.112,2.244),WALNUT,"wood")
	_solid(bed+Y*.6,Vector3(1.499,1.321,2.22))
	for s: float in BOTH:
		for j in 4:
			var row := bed+Y*(.139+j*.183)
			_box(row+X*s*.728,Vector3(.063,.159,2.175),enamel,"wood")
			_box(row+Z*s*1.088,Vector3(1.509,.159,.064),enamel,"wood")
		for u: float in [-1.02,-.338,.338,1.02]:
			var post := bed+Vector3(.754*s,.398,u)
			_box(post,Vector3(.068,.862,.076),BLACK)
			for i in 4:
				_drum(post+X*s*.036+Y*(i*.183-.255),.047,.023,RIM,"brass",X_AXIS)
		_rod(bed+Vector3(s*.746,.824,-1.112),bed+Vector3(s*.746,.824,1.112),.03,RIM)
		_rod(bed+Vector3(-.744,.824,s*1.094),bed+Vector3(.744,.824,s*1.094),.03,RIM)
		for i: float in [-1.899,-.741]:
			var foot := Vector3(.645*s,0,i)
			_rod(foot+Y*1.447,foot+Y*2.56,.024,IRON,"iron")
			_rod(foot+Y*2.193,foot+Y*2.53+Z*(.348 if i < -1. else -.348),.018,RIM)
	_roof(Vector3(0,0,-1.313),2.485,1.571)
	for s: float in BOTH:
		for j in 2:
			var p := bed+Vector3(0,.324+.537*j,s*.526)
			_trunk(p,Color("532f21") if j else Color("92633e"))
	var lid := bed+Y*1.31
	for i in 3:
		var roll := lid+X*(i-1)*.341
		var red := Color("753833") if i != 1 else Color("2f5151")
		_drum(roll,.321,1.871-i*.116,red,"cloth",Z_AXIS)
		for s: float in BOTH:
			var end := roll+Z*s*(.938-i*.058)
			_drum(end,.294,.024,Color("b18652"),"wood",Z_AXIS)
			_drum(end+Z*s*.019,.19,.029,red,"mohair",Z_AXIS)
			_drum(end+Z*s*.035,.087,.022,BLACK,"base",Z_AXIS)
			_drum(roll+Z*s*.56,.329,.068,WALNUT,"leather",Z_AXIS)
	for z: float in [-.367,.386]:
		var top := bed+Y*1.482+Z*z
		_box(top,Vector3(1.024,.023,.069),WALNUT,"leather")
		for s: float in BOTH:
			var hook := bed+Vector3(.79*s,.41,z)
			_bar(top+X*s*.5,hook,.067,.026,WALNUT,"leather")
			_ring(hook,.121,.025,GILT,"brass",X_AXIS)
			var buckle := hook.lerp(top+X*s*.5,.53)
			var d := (top+X*s*.5-hook).normalized()
			for side: float in BOTH:
				_rod(buckle+Z*side*.047-d*.057,buckle+Z*side*.047+d*.057,.007,GILT)
				_rod(buckle-Z*.047+d*side*.057,buckle+Z*.047+d*side*.057,.007,GILT)
			_rod(buckle+X*s*.011-d*.066,buckle+X*s*.011+d*.045,.006,RIM)

func _trunk(p: Vector3, leather: Color) -> void:
	_box(p,Vector3(1.306,.498,.953),leather,"leather")
	_box(p+Y*.092,Vector3(1.318,.035,.961),RIM,"brass")
	for s: float in BOTH:
		_box(p+X*.429*s,Vector3(.088,.537,.968),WALNUT,"leather")
		var latch := p+X*s*.66
		_box(latch+Y*.088,Vector3(.049,.148,.156),RIM,"brass")
		_box(latch+Y*.076+X*s*.027,Vector3(.027,.074,.069),IRON)
		_rod(latch-Y*.089+X*s*.049-Z*.121,latch-Y*.089+X*s*.049+Z*.121,.032,BLACK,"wood")
		for u: float in BOTH:
			_rod(latch-Y*.09+Z*u*.151,latch-Y*.089+X*s*.059+Z*u*.118,.025,GILT)
			for h: float in BOTH:
				_box(p+Vector3(s*.614,h*.214,u*.439),Vector3(.092,.083,.097),RIM,"brass")
