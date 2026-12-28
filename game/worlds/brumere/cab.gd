extends RefCounted
## Station cab and parcels dray, both on the same rear-boiler steam chassis.
## Local forward is -Z, tyre contact y=0. Paint and trim are shared by batch.
const Batch = preload("batch.gd")
const Instruments = preload("instruments.gd")
const Coach = preload("coachwork.gd")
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
	Coach.prepare(b.palette.meshes)
	Coach.plant(b.palette)
	b.palette["cab_glass"] = glass
	b.palette["mohair"] = velvet
	t = Transform3D(Basis(Y,yaw),at)
	enamel = Color("62392b") if freight else Color("22483f")
	b.footprint(at,3.73,6.67,.53,.74,yaw)
	for z: float in [-1.49,1.41]:
		for side: float in BOTH:
			var patch := t*Vector3(.899*side,0.,z)
			b.footprint(patch,.69,1.54,.42,1.,yaw)
			# The turned hoop touches at its 38 mm central tread. Its curved
			# surface rises away more gradually along the direction of travel.
			var radius := .678 if z>0. else .548
			b.footprint(patch,.23,.59,.89,.44,yaw,Vector2(.051,2.*sqrt(.006*radius)))
	_chassis()
	_plant()
	_driving_box()
	if freight: _parcels()
	else: _saloon()
	b = null

func _part(kind: String, p: Vector3, size: Vector3, color: Color, mat: String, basis := Basis.IDENTITY,
		wear := Batch.Wear.GENERAL) -> void:
	b.part(kind,t*p,size,color,mat,t.basis*basis,wear)

func _box(p: Vector3, size: Vector3, color: Color, mat := "iron") -> void:
	_part("box",p,size,color,mat)

func _drum(p: Vector3, dia: float, width: float, c: Color, mat := "brass", basis := Basis.IDENTITY) -> void:
	_part("pipe" if dia>.113 else "turned",p,Vector3(dia,width,dia),c,mat,basis)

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
		_part("cylinder",p,Vector3(.304,.62,.304),enamel,"iron",Z_AXIS,Batch.Wear.GREASE)
		for dz: float in [-.302,-.18,.179,.3]:
			_drum(p+Z*dz,.338,.047,RIM,"brass",Z_AXIS)
		var q := p+Z*.871
		_rod(p,q,.047,GILT)
		_part("box",q,Vector3(.134,.194,.21),IRON,"iron",Basis.IDENTITY,Batch.Wear.GREASE)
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

	var main := b
	b = main.detail(t*Vector3(0,.71,0),17.)
	for side: float in BOTH:
		var face := Basis(Y,side*PI*.5)
		for z: float in [-2.016,-.971,.854,1.992]:
			# Frame fishplates are seated against the channel and clamp its bead.
			var joint := Vector3(side*.76,.746,z)
			_part("cab_cleat",joint,Vector3(.67,1.02,1.74),Color("655647"),"iron",face,Batch.Wear.GREASE)
			for dz: float in [-.073,.073]:
				_part("cab_bolt",joint+Z*dz+face.z*.017,Vector3.ONE*.84,RIM,"brass",face*Z_AXIS)
		var oil := Vector3(side*.837,.432,-.411)
		_part("cab_cleat",oil,Vector3(.95,.94,1.8),Color("685943"),"iron",face,Batch.Wear.GREASE)
		for dz: float in [-.116,.116]:
			_part("cab_bolt",oil+Z*dz+face.z*.019,Vector3.ONE*.85,GILT,"brass",face*Z_AXIS)
		_rod(oil,oil+face.z*.052,.022,COPPER)
		_drum(oil+face.z*.046+Y*.031,.037,.079,RIM)
		_drum(oil+face.z*.046+Y*.076,.051,.02,GILT)
	b = main

func _wheel(p: Vector3, s: float, r: float) -> void:
	var hub := Basis(Z,-s*PI*.5)
	var size := Vector3(r,1.,r)
	_part("cab_tyre",p,size,Color("292727"),"iron",hub)
	_part("cab_felloe",p,size,NUT,"wood",hub)
	_part("cab_rim_band",p,size,RIM,"brass",hub,Batch.Wear.GREASE)
	_drum(p,.298,.242,enamel,"iron",X_AXIS)
	_drum(p+X*s*.115,.249,.065,GILT,"brass",X_AXIS)
	_drum(p+X*s*.149,.168,.042,BLACK,"iron",X_AXIS)
	_part("cylinder",p+X*s*.17,Vector3(.124,.044,.124),RIM,"brass",hub,Batch.Wear.FOUNDRY)
	_part("cab_bolt",p+X*s*.203,Vector3.ONE*2.39,IRON,"iron",hub,Batch.Wear.GREASE)
	for i in 16:
		var axis := Y.rotated(X,i*PI/8.)
		var timber := NUT.lerp(RIM,.41+.26*sin(i*3.52))
		_part("cab_spoke",p+axis*.118,Vector3(1.,r*.82-.118,.88),timber,"wood",Basis(X,i*PI/8.))
		if i%2!=0: continue
		_part("cab_bolt",p+axis*.106+X*s*.155,Vector3.ONE,IRON,"iron",Basis(X,i*.34)*hub)
		_part("stud",p+axis*(r*.85)+X*s*.062,Vector3(.007,.019,.019),GILT,"brass")
	_part("cab_guard",p,Vector3(1.,r+.085,r+.085),enamel,"iron",Basis(Y,0. if s>0. else PI))
	for theta: float in [-.835,-.179,.843]:
		var q := p+Y.rotated(X,theta)*(r+.085)
		_rod(q,p-X*s*.189+Y*.064,.021,BLACK,"iron")
		var tab := Basis(X,theta)*Basis(Y,s*PI*.5)
		_part("cab_cleat",q+X*s*.118-tab.y*.006,Vector3(.348,.38,.83),Color("7a644d"),"iron",tab)
		_part("cab_bolt",q+X*s*.128-tab.y*.006,Vector3.ONE*.68,GILT,"brass",hub)

func _plant() -> void:
	# Vertical fire-tube boiler, copper manifold and flared stack.
	var p := Vector3(0,0,1.925)
	_solid(p+Y*1.33,Vector3(1.39,1.66,.88))
	_part("pipe",p+Y*1.06,Vector3(.851,.46,.851),Color("343334"),"iron",Basis.IDENTITY,Batch.Wear.GREASE)
	_part("pressure_shell",p,Vector3.ONE,Color("b56033"),"heat_stain")
	for y: float in [.91,1.14,1.27,1.88,2.16]:
		_drum(p+Y*y,.824,.065,BLACK,"iron")
		_drum(p+Y*(y+.041),.838,.027,RIM)
	_drum(p+Y*2.524,.228,.47,BLACK,"iron")
	for y: float in [2.33,2.42,2.714,2.825]:
		_drum(p+Y*y,.299,.056,GILT)
	_part("cone",p+Y*2.83,Vector3(.46,.55,.46),BLACK,"iron",Basis(X,PI))
	_ring(p+Y*3.097,.482,.064,GILT)
	_drum(p+Y*3.105,.397,.011,BLACK,"base")
	_fire_door(p+Y*1.459+Z*.393)
	# The inspection plate lap follows the shell rather than hovering
	# tangent to the cylinder. Rivets close both ends against the band.
	var main := b
	b = main.detail(t*(p+Y*1.66),22.)
	_ash_pan(p+Y*1.087)
	for side: float in BOTH:
		var radial := Z.rotated(Y,side*.901)
		var joint := p+radial*.384
		_rod(joint+Y*1.31,joint+Y*1.85,.011,Color("875131"))
		for i in 7:
			var bolt := joint+Y*(1.344+i*.078)
			_rod(bolt+radial*.007,bolt+radial*.017,.011,RIM)
		var foot := p+X*.552*side
		_tail_bracket(foot,side)
		for i in 6:
			var screw := foot+Y*1.836+Z*.083+Y.rotated(Z,i*TAU/6.)*.056
			_rod(screw-Z*.007,screw+Z*.007,.008,IRON,"iron")
		for i in 8:
			var screw := foot-X*.146*side+Y*2.043+Y.rotated(X,i*TAU/8.)*.066
			_rod(screw-X*.031*side,screw+X*.003*side,.007,GILT)
	b = main
	for side: float in BOTH:
		var foot := p+X*.552*side
		_part("cylinder",foot+Y*1.237,Vector3(.276,.78,.276),enamel,"iron",Basis.IDENTITY,Batch.Wear.FOUNDRY)
		for y: float in [.93,1.49,1.611]: _drum(foot+Y*y,.304,.045,RIM)
		_part("cab_elbow",p,Vector3.ONE,Color("9c5c30"),"brass",Basis(Y,0. if side>0. else PI),Batch.Wear.FOUNDRY)
		var valve := foot+Y*1.836
		_part("valve_stem",valve,Vector3.ONE,RIM,"brass",Z_AXIS,Batch.Wear.GREASE)
		_part("torus",valve+Z*.21,Vector3(.242,.32,.242),VELVET,"enamel",Z_AXIS,Batch.Wear.HAND)
		_drum(valve+Z*.209,.062,.043,VELVET,"enamel",Z_AXIS)
		_drum(valve+Z*.235,.029,.013,GILT,"brass",Z_AXIS)
		_bar(valve+Z*.242-X*.009,valve+Z*.242+X*.009,.003,.003,BLACK)
		for i in 3:
			var arm := X.rotated(Z,i*PI/3.)*.111
			_rod(valve+Z*.21-arm,valve+Z*.21+arm,.011,RIM)
		var red := foot+Y*1.26+Z*.183
		_drum(red,.168,.104,IRON,"iron",Z_AXIS)
		_drum(red+Z*.061,.143,.019,GILT,"brass",Z_AXIS)
		_drum(red+Z*.073,.118,.02,Color("972817"),"glow",Z_AXIS)
		for k in 5:
			var guard := red+Z*.086+X*(k-2)*.019
			var reach := .060-.0045*(k-2)*(k-2)
			_rod(guard+Y*reach,guard-Y*reach,.0031,IRON,"iron")
		for y: float in [1.25,1.88,2.161]:
			for j in 7:
				var u := Z.rotated(Y,side*(j+.5)*PI/8.)
				_part("sphere",p+Y*y+u*.413,Vector3.ONE*.034,GILT,"brass")

func _ash_pan(p: Vector3) -> void:
	# Ash drop and primary air shutters below the grate, with a rolled
	# copper gasket, two anchored gudgeons and a short dog on the catch.
	_part("ash_door",p,Vector3.ONE,Color("925d39"),"brass",Basis.IDENTITY,Batch.Wear.GREASE)
	_part("ash_door",p,Vector3(1.018,.878,1.018),Color("535456"),"iron",Basis.IDENTITY,Batch.Wear.GREASE)
	for h: float in [-.054,-.013,.028]:
		_part("ash_slot",p+Y*h,Vector3(1.007,1.17,1.007),Color("65594b"),"iron")
		_part("ash_slot",p+Y*(h-.01),Vector3(.998,1.,.998),BLACK,"iron")
	var hinge := Basis(Y,-.585)
	var eye := p+hinge.z*.45
	_rod(eye-Y*.089,eye+Y*.08,.012,IRON,"iron")
	for h: float in [-.058,.045]:
		_drum(eye+Y*h,.04,.049,RIM)
		_part("cab_cleat",eye+Y*h-hinge.z*.017,Vector3(.405,.38,1.57),Color("826548"),"brass",hinge)
		for side: float in BOTH:
			var fix := Basis(Y,-.585+side*.109)
			_part("cab_bolt",p+fix.z*(.442+side*.012)+Y*h,Vector3.ONE*.72,IRON,"iron",fix*Z_AXIS)
	var catch := Basis(Y,.565)
	var pin := p+catch.z*.449
	_part("cab_cleat",pin-catch.z*.015,Vector3(.42,.53,1.34),RIM,"brass",catch)
	_rod(pin-catch.z*.025,pin+catch.z*.035,.023,IRON,"iron")
	var dog := pin+catch.z*.028
	_rod(dog,dog+catch.x*.083-Y*.024,.012,GILT)
	_part("cab_bolt",dog+catch.z*.012,Vector3.ONE*.86,COPPER,"brass",catch*Z_AXIS)

func _tail_bracket(foot: Vector3, side: float) -> void:
	# Serviceable lamp saddle and protected sight glass on the outer wall.
	var lamp := foot+Y*1.26
	_part("ash_door",lamp,Vector3(.334,1.09,.334),Color("816045"),"brass")
	_part("ash_door",lamp,Vector3(.342,.98,.342),IRON,"iron")
	for h: float in [-.09,.094]:
		_part("cab_bolt",lamp+Z*.153+Y*h,Vector3.ONE*.59,GILT,"brass",Z_AXIS)
	var mount := Basis(Y,side*1.031)
	var glass_axis := foot+mount.z*.16
	for h: float in [1.061,1.392]:
		var seat := glass_axis+Y*h
		_rod(seat-mount.z*.033,seat+mount.z*.034,.029,RIM)
		_drum(seat,.054,.042,COPPER)
		_part("cab_bolt",seat+mount.z*.037,Vector3.ONE*.92,GILT,"brass",mount*Z_AXIS)
	_rod(glass_axis+Y*1.064,glass_axis+Y*1.397,.016,Color("86958b"),"enamel")
	for s: float in BOTH:
		var bar := glass_axis+mount.x*.02*s+mount.z*.011
		_rod(bar+Y*1.071,bar+Y*1.384,.0045,GILT)
	_drum(glass_axis+Y*1.026,.022,.06,RIM)
	_drum(glass_axis+Y*.997,.032,.015,IRON,"iron")

func _fire_door(p: Vector3) -> void:
	_part("oven_frame",p,Vector3.ONE,Color("312a24"),"iron",Z_AXIS)
	_part("oven_bead",p,Vector3.ONE,Color("966336"),"brass",Z_AXIS)
	_drum(p+Z*.069,.301,.007,Color("8b3115"),"glow",Z_AXIS)
	for i in range(-4,5):
		var sill := p+Y*i*.036+Z*.078
		var reach := sqrt(.163*.163-pow(i*.036,2))
		_part("cab_cast",sill,Vector3(reach*2.,.022,.025),IRON,"iron",Basis(X,.15+.036*sin(i*4.)))
	for j in 14:
		var d := Y.rotated(Z,TAU*j/14.)
		var stud := p+Z*.052+d*.219
		_drum(stud,.017,.014,COPPER,"brass",Z_AXIS)
		_rod(stud+Z*.008-d*.006,stud+Z*.008+d*.006,.0013,BLACK,"iron")
	for s: float in BOTH:
		var hinge := p-X*.249+Y*s*.092
		_part("box",hinge+X*.043+Z*.049,Vector3(.124,.046,.044),BLACK,"iron",Basis.IDENTITY,Batch.Wear.FOUNDRY)
		_rod(hinge+Z*.052-Y*.047,hinge+Z*.052+Y*.047,.021,GILT)
		_bar(hinge+Z*.046,hinge-Z*.152,.048,.041,IRON)
	var pin := p+X*.192+Z*.086
	_drum(pin,.059,.081,COPPER,"brass",Z_AXIS)
	_rod(pin+Z*.038,pin+Z*.038+X*.116,.016,GILT)
	b.rod(t*(pin+Z*.038+X*.101),t*(pin+Z*.038+X*.155),.021,BLACK,"wood",Batch.Wear.HAND)
	var plate := p+Y*.302-Z*.005
	_part("cab_cast",plate,Vector3(.284,.082,.043),RIM,"brass")
	for s: float in BOTH:
		_rod(plate+X*.121*s-Z*.041,plate+X*.121*s+Z*.026,.007,IRON,"iron")
	Instruments.print_mark(b,t*(plate+Z*.0219),t.basis.z,Y,"CINDERWICK",.207,.034,BLACK)

func _driving_box() -> void:
	# Padded driver's perch, inclined steering column, hand throttle and
	# pressure gauges on a varnished dashboard ahead of the glazed saloon.
	_box(Vector3(0,1.053,-1.024),Vector3(1.28,.46,.464),enamel)
	_part("cab_cast",Vector3(0,1.299,-1.024),Vector3(1.28,.154,.477),WALNUT,"wood")
	_solid(Vector3(0,1.09,-1.444),Vector3(1.34,.71,1.429))
	_part("cab_quilt",Vector3(0,1.368,-1.031),Vector3.ONE,Color("714633"),"leather")
	_box(Vector3(0,1.25,-1.991),Vector3(1.32,.792,.133),enamel)
	_part("box",Vector3(0,1.644,-1.991),Vector3(1.4,.069,.179),WALNUT,"wood",Basis.IDENTITY,Batch.Wear.HAND)
	_part("cab_cast",Vector3(0,1.45,-1.91),Vector3(1.15,.28,.046),NUT,"wood")
	_dashboard()
	var steering := Vector3(.244,1.585,-1.53)
	var incline := Basis(X,.58)
	_rod(steering,steering-incline.y*.868,.037,IRON,"iron")
	_part("cab_rim",steering,Vector3.ONE,Color("8c5230"),"wood",incline,Batch.Wear.HAND)
	_part("pipe",steering,Vector3(.117,.097,.117),RIM,"brass",incline)
	for side: float in BOTH:
		_part("turned",steering+incline.y*.041*side,Vector3(.124,.009,.124),GILT,"brass",incline)
	for j in 4:
		var axis := incline*X.rotated(Y,j*PI*.5)
		_rod(steering,steering+axis*.187,.01,GILT)
		_rod(steering+axis*.044,steering+axis*.076,.017,RIM)
		_rod(steering+axis*.15,steering+axis*.166,.016,COPPER)
		_rod(steering+axis*.164,steering+axis*.182,.017,GILT)
		# Brass ferrules meet the rim at the spokes. The retaining bolt
		# and its slot follow the incline of the driver-facing surface.
		var pad := steering+axis*.19+incline.y*.0188
		_part("turned",pad,Vector3(.017,.004,.017),GILT,"brass",incline)
		_rod(pad+incline.y*.002-axis*.005,pad+incline.y*.002+axis*.005,.0008,BLACK,"iron")
	for d: float in [.092,.116,.313,.642]:
		var collar := steering-incline.y*d
		_part("turned",collar,Vector3(.084,.012,.084),RIM,"brass",incline)
	_part("pipe",steering+incline.y*.051,Vector3(.09,.012,.09),enamel,"enamel",incline)
	_part("turned",steering+incline.y*.061,Vector3(.038,.011,.038),GILT,"brass",incline)
	_rod(steering+incline.y*.066-X*.014,steering+incline.y*.066+X*.014,.0018,BLACK,"iron")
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
		_part("cab_knob",top,Vector3.ONE,Color("784835"),"wood",Basis.IDENTITY,Batch.Wear.HAND)
		_drum(top-Y*.034,.062,.004,RIM)
		_part("turned",top+Y*.061,Vector3(.052,.012,.052),GILT,"brass")
		_ring(top+Y*.067,.041,.003,COPPER)
		_rod(top+Y*.068-X*.012,top+Y*.068+X*.012,.0013,BLACK,"iron")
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
		_light(beam,light-Z*.194,-.384,6.7)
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
	_rod(Vector3(-.55,1.32,-1.884),Vector3(.55,1.32,-1.884),.005,RIM)
	# Lift-out instrument board. Knuckles alternate between the board and
	# its fixed capping rail, leaving clear access above the clock bezels.
	for span: Vector2 in [Vector2(-.55,-.345),Vector2(-.243,.243),Vector2(.345,.55)]:
		_rod(Vector3(span.x,1.58,-1.884),Vector3(span.y,1.58,-1.884),.005,RIM)
	for side: float in BOTH:
		var joint := Vector3(side*.294,1.58,-1.884)
		_rod(joint-X*.058,joint+X*.058,.007,IRON,"iron")
		for i in range(-1,2):
			var knuckle := joint+X*i*.033
			_drum(knuckle,.022,.031,GILT if i else RIM,"brass",X_AXIS)
			if i:
				_part("cab_cast",knuckle-Y*.011-Z*.005,Vector3(.031,.028,.008),RIM,"brass")
		var strap := joint+Y*.064-Z*.019
		_part("cab_cast",strap,Vector3(.057,.069,.012),Color("856541"),"brass")
		_part("cab_cast",strap+Y*.035-Z*.083,Vector3(.057,.009,.173),RIM,"brass")
		_part("cab_cast",joint+Y*.017-Z*.01,Vector3(.029,.04,.023),RIM,"brass")
		for h: float in [-.016,.018]:
			var pin := strap+Y*h+Z*.007
			_drum(pin,.014,.005,GILT,"brass",Z_AXIS)
			_rod(pin+Z*.003-X*.004,pin+Z*.003+X*.004,.00085,BLACK,"iron")
		_part("cab_bolt",strap+Y*.04-Z*.092,Vector3.ONE*.63,IRON,"iron")
		# An end return protects the vulnerable end grain below the lamp.
		var end := Vector3(side*.673,1.644,-1.991)
		_part("cab_cast",end,Vector3(.061,.077,.187),Color("967142"),"brass")
		_part("cab_bolt",end+Z*.095,Vector3.ONE*.74,IRON,"iron",Z_AXIS)
	for s: float in BOTH:
		for h: float in [1.347,1.556]:
			var stud := Vector3(s*.544,h,-1.884)
			_drum(stud,.026,.008,GILT,"brass",Z_AXIS)
			_bar(stud+Z*.004-X*.008,stud+Z*.004+X*.008,.0025,.0025,BLACK)
		var cushion := Vector3(0,1.368,-1.031)
		for i in 8:
			var knot := cushion+Coach.button(i,s)
			_part("turned",knot,Vector3(.023,.006,.023),COPPER,"brass")
			_part("sphere",knot+Y*.003,Vector3(.019,.009,.019),NUT,"leather")
		var welt := cushion+Y*.009+Z*.239*s
		_rod(welt-X*.582,welt+X*.582,.0065,Color("79472b"),"leather")
		for i in 41:
			var thread := welt+X*((i-20)*.027)-Y*.012-Z*s*.006
			_rod(thread-X*.008,thread+X*.008,.0009,Color("bc996e"),"rope")
	_box(Vector3(0,1.342,-1.879),Vector3(.94,.034,.007),Color("112324"),"cloth")
	Instruments.print_mark(b,t*Vector3(0,1.342,-1.8752),t.basis.z,Y,
		"STEAM        WATER        SPEED        DRAFT         OIL",.86,.024,Color("ffdc99"),false)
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
	_part("cab_bowl",lamp,Vector3.ONE,enamel,"enamel")
	_drum(lamp+Y*.059,.086,.009,COPPER)
	_drum(lamp+Y*.091,.076,.006,RIM)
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
	var fittings := b
	var seats: Batch = b.detail(t*(centre+Y*1.75),41.)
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
		b = seats
		var fabric := Color("682338")
		_part("cab_quilt",seat+Y*1.602,Vector3(1.062,1.,1.),fabric,"cloth")
		var angle := Basis(X,-s*PI*.5)
		var back := seat+Y*1.826+Z*s*.08
		_part("cab_quilt",back,Vector3(1.062,1.,1.34),fabric,"cloth",angle)
		for i in 8:
			for sign_y: float in BOTH:
				var hole := Coach.button(i,sign_y)*Vector3(1.062,1.,1.34)
				_part("sphere",back+angle*hole,Vector3.ONE*.029,GILT,"brass")
		b = fittings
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
		b.rod(t*(latch+X*s*.097),t*(latch+X*s*.097-Z*.139),.021,GILT,"brass",Batch.Wear.HAND)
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
	preload("dray_joinery.gd").prepare(b.palette)
	_part("dray_sides",bed,Vector3.ONE,Color.WHITE,"dray_oak")
	var main := b
	b = main.detail(t*bed,29.)
	_ironwork(bed)
	b = main
	for s: float in BOTH:
		for u: float in [-1.02,-.338,.338,1.02]:
			var post := bed+Vector3(.754*s,.398,u)
			_part("cab_cast",post,Vector3(.068,.862,.076),BLACK,"iron")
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
	for z: float in [-.338,.338]:
		var top := bed+Y*1.481+Z*z
		_box(top,Vector3(1.024,.014,.071),WALNUT,"leather")
		for s: float in BOTH:
			# The strap wraps the carpet, runs over the rolled rail and
			# passes through a brass eye bolted to the upright.
			var crown := top+X*s*.505
			var shoulder := bed+Vector3(.549*s,1.404,z)
			var rail := bed+Vector3(.795*s,.856,z)
			var hook := bed+Vector3(.824*s,.422,z)
			_bar(crown,shoulder,.071,.015,WALNUT,"leather")
			_bar(shoulder,rail,.071,.015,WALNUT,"leather")
			_bar(rail,hook+Y*.043,.071,.015,WALNUT,"leather")
			_ring(hook,.126,.021,GILT,"brass",X_AXIS)
			_rod(hook-Y*.055-X*s*.048,hook-Y*.055+X*s*.012,.02,IRON,"iron")
			_rod(hook-Y*.055+X*s*.012,hook-Y*.055+X*s*.023,.024,COPPER)
			var clasp := rail.lerp(hook,.442)+X*s*.013
			var d := (rail-hook).normalized()
			for side: float in BOTH:
				_rod(clasp+Z*side*.044-d*.054,clasp+Z*side*.044+d*.054,.006,GILT)
				_rod(clasp-Z*.044+d*side*.054,clasp+Z*.044+d*side*.054,.007,GILT)
			_rod(clasp+X*s*.005-d*.055,clasp+X*s*.005+d*.064,.004,RIM)
			for i in 4:
				var hole := clasp-d*(.079+i*.031)-X*s*.005
				_drum(hole,.01,.004,BLACK,"leather",X_AXIS)

func _ironwork(bed: Vector3) -> void:
	for s: float in BOTH:
		var out := X*s
		for z: float in [-1.02,-.338,.338,1.02]:
			var post := bed+Vector3(.754*s,0,z)
			var foot := post+Y*.054
			_part("box",foot,Vector3(.093,.103,.104),IRON,"iron",Basis.IDENTITY,Batch.Wear.FOUNDRY)
			_drum(post+Y*.824,.093,.101,IRON,"iron",Z_AXIS)
			for i in 4:
				var pitch := sin(z*83.+i*3.05)
				var centre := post+out*.036+Y*(.139+i*.183+pitch*.004)
				_drum(centre,.051,.008,COPPER,"brass",X_AXIS)
				_part("cab_bolt",centre+out*.011,Vector3.ONE,RIM,"brass",Basis(X,pitch)*Basis(Z,-s*PI*.5))
		# Leaned, re-riveted sister plate, offset from the next strap.
		var patch := bed+Vector3(.769*s,.322,-.655*s)
		_repair(patch,s,.064*s,IRON)
		var badge := bed+Vector3(.77*s,.688,0.)
		_repair(badge,s,-.023*s,RIM)
		Instruments.print_mark(b,t*(badge+out*.009),t.basis*out,t.basis*Y,
			"B.R.    067" if s>0. else "B.R.    068",.17,.043,BLACK,false)

func _repair(origin: Vector3, side: float, tilt: float, paint: Color) -> void:
	var axis := Basis(Y,PI*.5*side)*Basis(Z,tilt)
	_part("cab_cleat",origin,Vector3.ONE,paint,"iron",axis)
	for s: float in BOTH:
		var bolt := origin+axis*(X*s*.128+Z*.009)
		_rod(bolt-axis.z*.005,bolt+axis.z*.003,.011,GILT)
		_rod(bolt+axis.z*.003-axis.x*.007,bolt+axis.z*.003+axis.x*.007,.0013,BLACK,"iron")

func _trunk(p: Vector3, leather: Color) -> void:
	_part("cab_cast",p,Vector3(1.306,.498,.953),leather,"leather")
	_box(p+Y*.092,Vector3(1.318,.035,.961),RIM,"brass")
	for s: float in BOTH:
		_box(p+X*.429*s,Vector3(.088,.537,.968),WALNUT,"leather")
		var latch := p+X*s*.66
		_part("cab_cast",latch+Y*.088,Vector3(.049,.148,.156),RIM,"brass")
		_part("cab_cast",latch+Y*.076+X*s*.027,Vector3(.027,.074,.069),IRON,"iron")
		var lock := latch+X*s*.041+Y*.076
		_drum(lock,.025,.005,BLACK,"iron",X_AXIS)
		_box(lock-Y*.012,Vector3(.005,.019,.012),BLACK)
		b.rod(t*(latch-Y*.089+X*s*.049-Z*.121),t*(latch-Y*.089+X*s*.049+Z*.121),.032,BLACK,"wood",Batch.Wear.HAND)
		for u: float in BOTH:
			_rod(latch-Y*.09+Z*u*.151,latch-Y*.089+X*s*.059+Z*u*.118,.025,GILT)
			for h: float in BOTH:
				var cap := p+Vector3(s*.614,h*.214,u*.439)
				_part("cab_cast",cap,Vector3(.092,.083,.097),RIM,"brass")
				_drum(cap+X*s*.045,.021,.008,COPPER,"brass",X_AXIS)
				_drum(latch+Vector3(s*.023,.088+h*.05,u*.055),.014,.007,GILT,"brass",X_AXIS)
