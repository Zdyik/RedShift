extends Node3D
## The railway supplies a local frame at each car centre. The railhead is
## y = 0, down the line is -Z. The separate drawbars let the consist bend.
const Batch = preload("batch.gd")
const Type = preload("rail_type.gd")
const Instruments = preload("instruments.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Foundry = preload("express_foundry.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SIDE := Basis(Z, PI * .5)
const END := Basis(X, PI * .5)
const SIDES := [-1., 1.]
const CAR_CENTRES := [0., 10.5, 22.5, 39.5, 56.5]
const DRIVER_Z := [-1.25, .74, 2.73]
const RADIUS := .94
const STROKE := .355
const ROD := 3.64
const SOOT := Color("171d20")
const GUN := Color("384246")
const STEEL := Color("9d998b")
const COPPER := Color("86583b")
const GOLD := Color("ad8755")
const RED := Color("6e342a")
const IVORY := Color("f4d28d")
const FIRED := Color("ffb452")
const GLASS := Color("355262")
const PAINT := [Color("32483b"), Color("54312a"), Color("304235"), Color("32404a"), Color("52353d")]

var cars: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _links: Array[Node3D] = []
var _rods: Array[Node3D] = []
var _sliders: Array[Node3D] = []
var _paint: Color
var _steam := ShaderMaterial.new()
var _last_mileage := INF
var _pace := 12.
var _furnace: Array[OmniLight3D] = []

func setup(palette: Dictionary, variant: int) -> void:
	_paint = PAINT[posmod(variant, PAINT.size())]
	Foundry.prepare(palette,RADIUS,STROKE,DRIVER_Z,ROD)
	var engine := Batch.new(palette)
	engine.root.name = "Pacific"
	_chassis(engine)
	_boiler(engine)
	_fittings(engine, 7304 + variant * 113)
	_inspection(engine.detail(Vector3(0.,2.65,-3.4), 29.))
	_headlights(engine)
	_cab(engine)
	_drivers(engine)
	_plume(engine.root)
	cars.append(engine.finish())
	var tender := Batch.new(palette)
	tender.root.name = "Tender"
	_coal(tender)
	cars.append(tender.finish())
	var coach := Batch.new(palette)
	_passenger(coach)
	_vestibule(coach.detail(Vector3(0.,1.9,0.), 26.))
	cars.append(coach.finish())
	for i in 2: cars.append(cars[2].duplicate())
	var tail := Batch.new(palette)
	for s: float in SIDES:
		tail.rod(Vector3(s, 2.07, 7.9), Vector3(s, 2.07, 8.1), .137, GOLD, "brass")
		tail.rod(Vector3(s, 2.07, 8.1), Vector3(s, 2.07, 8.16), .106, Color("ff3f22"), "glow")
	cars.back().add_child(tail.finish(false))
	for i in cars.size():
		if i >= 2:
			cars[i].name = "Coach%d" % (i - 1)
			for part in cars[i].get_children():
				if part is MultiMeshInstance3D and part.material_override==palette.pacific_glass:
					part.set_instance_shader_parameter("carriage",float(i+variant*5))
		add_child(cars[i])

func pose(sample: Callable, mileage: float) -> void:
	for i in cars.size(): cars[i].transform = sample.call(CAR_CENTRES[i])
	# Quartering: when one piston is at dead centre, the other can still
	# turn the axle. The crosshead slides along the cylinder axis.
	for side in 2:
		var angle := -fposmod(mileage / RADIUS, TAU) + side * PI * .5
		var pin := Vector3(0., cos(angle), sin(angle)) * STROKE
		for j in 3: _wheels[side * 3 + j].rotation.x = angle
		_links[side].position = Y * RADIUS + pin
		var crank := _links[side].position + Z * DRIVER_Z[1]
		_rods[side].position = crank
		_rods[side].rotation.x = asin(-pin.y / ROD)
		_sliders[side].position.z = crank.z - sqrt(ROD * ROD - pin.y * pin.y)
	var dt := get_process_delta_time()
	var fire := .61 + .092 * sin(4.37 * mileage) + .054 * sin(1.343 * mileage)
	for light in _furnace: light.light_energy = fire
	if is_finite(_last_mileage) and dt > 0.:
		var speed := absf(mileage - _last_mileage) / dt
		if speed < 60.:
			_pace = lerpf(_pace, speed, 1. - exp(-dt * 1.8))
			_steam.set_shader_parameter("pace", _pace)
	_last_mileage = mileage

func _drivers(b: Batch) -> void:
	for z: float in DRIVER_Z:
		b.rod(Vector3(-.77, RADIUS, z), Vector3(.77, RADIUS, z), .128, SOOT, "iron")
	for s: float in SIDES:
		# Reuse the same wheel meshes on each of the three coupled axles.
		var wheel := Batch.new(b.palette)
		var facing := Basis(Y,PI if s<0. else 0.)
		wheel.part("pacific_driver",Vector3.ZERO,Vector3.ONE,Color.WHITE,"pacific_iron",facing)
		var driver := wheel.finish(false)
		for i in 3:
			var axle := driver if i == 0 else driver.duplicate() as Node3D
			axle.position = Vector3(.77 * s, RADIUS, DRIVER_Z[i])
			b.root.add_child(axle)
			_wheels.append(axle)
		var link := Batch.new(b.palette)
		# Mirror the outboard face without mirroring the normal basis.
		# Both pin centres must stay on their original longitudinal stations.
		var shift := Z*(DRIVER_Z[0]+DRIVER_Z[-1]) if s<0. else Vector3.ZERO
		link.part("pacific_coupling",shift,Vector3.ONE,Color.WHITE,"pacific_iron",facing)
		_links.append(link.finish(false))
		b.root.add_child(_links.back())
		var rod := Batch.new(b.palette)
		rod.part("pacific_main",-Z*ROD if s<0. else Vector3.ZERO,Vector3.ONE,Color.WHITE,"pacific_iron",facing)
		_rods.append(rod.finish(false))
		b.root.add_child(_rods.back())
		var slide := Batch.new(b.palette)
		slide.box(Vector3(s * 1.062, RADIUS, 0), Vector3(.18, .321, .435), GUN, "iron")
		slide.rod(Vector3(s * 1.063, RADIUS, 0), Vector3(s * 1.063, RADIUS, -1.325), .081, STEEL, "iron")
		_sliders.append(slide.finish(false))
		b.root.add_child(_sliders.back())

func _truck(b: Batch, z: float) -> void:
	b.rod(Vector3(-1,.486,z),Vector3(1,.486,z),.097,GUN,"iron")
	for s:float in SIDES:
		b.part("pacific_axle",Vector3(.78*s,.486,z),Vector3.ONE,Color.WHITE,"pacific_iron",Basis(Y,PI if s<0. else 0.))

func _coupler(b: Batch, z: float) -> void:
	var s := signf(z)
	b.box(Vector3(0, 1.07, z), Vector3(2.71, .281, .19), RED, "iron")
	b.box(Vector3(0, .94, z + s * .246), Vector3(.277, .238, .507), SOOT, "iron")
	for side: float in SIDES:
		var p := Vector3(.901 * side, 1.07, z + .095 * s)
		b.rod(p, p + Z * s * .287, .109, GUN, "iron")
		b.rod(p + Z * s * .287, p + Z * s * .352, .193, SOOT, "iron")

func _chassis(b: Batch) -> void:
	b.box(Vector3(0, 1.309, 0), Vector3(1.23, .88, 12.94), SOOT, "iron")
	b.box(Vector3(0, 2., 0), Vector3(2.733, .133, 12.92), GUN, "iron")
	Foundry.buffer_beam(b)
	b.part("formed",Vector3(0,.984,-6.733),Vector3(.297,.257,.517),GUN,"iron")
	_coupler(b, 6.5)
	# Leading truck inspection plate, brake hoses, coupling eye and keeper.
	b.box(Vector3(0., 1.583, -6.511), Vector3(1.05, .548, .093), GUN, "iron")
	for k in 5:
		b.box(Vector3(0., 1.386 + k * .094, -6.574), Vector3(.821, .046, .13), STEEL, "iron")
	b.part("torus", Vector3(0., .738, -6.884), Vector3(.333, .42, .462), STEEL, "iron", END)
	b.rod(Vector3(0., 1.096, -6.829), Vector3(0., .8, -6.829), .072, GUN, "iron")
	for z: float in [-5.31, -3.93, 4.928]: _truck(b, z)
	for s: float in SIDES:
		var hose := Vector3(s * .45, 1.696, -6.551)
		b.rod(hose, hose - Z * .184, .067, GOLD, "brass")
		b.rod(hose - Z * .184, Vector3(s * .611, 1.31, -6.768), .056, SOOT, "iron")
		b.rod(Vector3(s * .611, 1.31, -6.768), Vector3(s * .564, 1.084, -6.721), .068, COPPER, "brass")
		var chest := Vector3(s * 1.063, RADIUS, -4.389)
		b.rod(chest - Z * .738, chest + Z * .738, .397, SOOT, "iron")
		for end: float in SIDES:
			b.rod(chest + Z * end * .61, chest + Z * end * .703, .42, GUN, "iron")
			b.rod(chest + Z * end * .738, chest + Z * end * .816, .238, GUN, "iron")
			b.box(Vector3(s * 1.063, RADIUS + .208 * end, -2.962), Vector3(.113, .065, 1.58), STEEL, "iron")
		b.rod(chest + .37 * Y, Vector3(1.063 * s, 1.95, -4.834), .155, COPPER, "brass")
		# Individual lengths of folded nosing. The expansion joints line up
		# with the fishplates fitted under the deck at the inspection end.
		for j in 10:
			var edge := Vector3(s*1.34,1.907,(j-4.5)*1.292)
			b.part("formed",edge,Vector3(.081,.083,1.283),GOLD.darkened(.12+.063*sin(j*7.1)),"brass")
		b.rod(Vector3(s * .98, 1.671, -1.76), Vector3(s * .98, 1.671, 2.209), .096, COPPER, "brass")
		b.beam(Vector3(s*.83,1.229,-6.463),Vector3(s*.601,1.932,-5.903),.158,.215,GUN,"iron")
		var valve := chest+Y*.477
		b.rod(valve-Z*.691,valve+Z*.58,.187,GUN,"iron")
		b.rod(valve-Z*.75,valve-Z*.69,.201,STEEL.darkened(.41),"iron")
		b.rod(valve+Z*.57,valve+Z*1.35,.048,STEEL,"iron")
		b.beam(valve+Z*1.345,valve+Z*1.345+Y*.512,.091,.092,GUN,"iron")

func _boiler(b: Batch) -> void:
	var axis := Y * 3.066
	if not b.palette.has("express_jacket"):
		var jacket := ShaderMaterial.new()
		jacket.shader = preload("express_jacket.gdshader")
		jacket.set_shader_parameter("oxide",preload("wear/rusty_metal_06_diff_1k.jpg"))
		jacket.set_shader_parameter("pitting",preload("wear/rusty_metal_06_nor_gl_1k.jpg"))
		jacket.set_shader_parameter("film",preload("wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
		jacket.set_shader_parameter("iron",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
		b.palette.express_jacket = jacket
	b.part("pipe",axis+Z*.041,Vector3(2.16,7.862,2.16),_paint,"express_jacket",END)
	b.part("pipe",axis-Z*4.89,Vector3(2.17,2.088,2.17),Color("393b3b"),"express_jacket",END)
	for z: float in [-5.901, -3.888, -2.636, -1.384, -.132, 1.12, 2.372, 3.624]:
		b.rod(axis + z * Z, axis + (z + .117) * Z, 1.126, GUN, "iron")
		b.rod(axis + (z + .028) * Z, axis + (z + .086) * Z, 1.138, Color("58534a"), "iron")
		for j in 28:
			var n := X * cos(j * TAU / 28.) + Y * sin(j * TAU / 28.)
			var head := axis + n * 1.135 + (z + .058) * Z
			b.rod(head - n * .045, head + n * .024, .029, STEEL, "iron")
	b.part("pacific_door",axis-Z*5.934,Vector3.ONE,Color.WHITE,"pacific_iron")
	b.part("pacific_funnel",-Z*4.942,Vector3.ONE,Color.WHITE,"pacific_iron")
	for z: float in [-2.04, 1.736]:
		b.part("pipe", Vector3(0, 4.236, z), Vector3(.921, .66, .921), _paint, "iron")
		b.part("lamp_glass", Vector3(0, 4.565, z), Vector3(.922, .692, .922), _paint, "iron")
		b.part("cylinder", Vector3(0, 4.54, z), Vector3(.959, .087, .959), GUN, "iron")
		b.part("cylinder", Vector3(0, 4.906, z), Vector3(.231, .095, .231), STEEL, "iron")
		b.part("cylinder", Vector3(0, 4.174, z), Vector3(1.041, .111, 1.041), GUN, "iron")
	for s: float in SIDES:
		b.rod(Vector3(.249 * s, 4., 3.137), Vector3(.249 * s, 4.76 + s * .138, 3.137), .102, GOLD, "brass")
		b.rod(Vector3(1.122 * s, 2.765, -5.644), Vector3(1.122 * s, 2.765, 3.983), .062, COPPER, "brass")
		b.rod(Vector3(1.133 * s, 3.412, -5.644), Vector3(1.133 * s, 3.412, 3.983), .036, GOLD, "brass")
		for i in 9:
			b.rod(Vector3(.94 * s, 3.412, i - 5.603), Vector3(1.158 * s, 3.412, i - 5.603), .049, GOLD, "brass")
		for y: float in [2.099, 2.271, 2.443]:
			b.rod(Vector3(1.16 * s, y, -.575), Vector3(1.16 * s, y, 3.803), .048, COPPER, "brass")

func _fittings(b: Batch, serial: int) -> void:
	for s: float in SIDES:
		# Cast builder's plate with raised rim, corner screws and fleet number.
		var plate := Vector3(s * 1.101, 3.086, -4.894)
		b.part("formed",plate,Vector3(.122,.491,1.253),GOLD,"brass",Basis.IDENTITY,Batch.Wear.FOUNDRY)
		b.part("formed",plate+X*s*.069,Vector3(.029,.432,1.192),Color("4d1712"),"enamel")
		for d: float in SIDES:
			var screw := plate + Z * d * .534 + X * s * .079
			b.rod(screw, screw + X * s * .035, .036, GOLD, "brass")
		Type.cast(b,plate+X*s*.0835,Basis(Y,s*PI*.5),str(serial),Type.TITLE,.935,.261,.012,IVORY)
		# Ribbed air pumps, feed line, steam tap and hand wheel.
		var pump := Vector3(s * 1.227, 2.085, -3.227)
		b.rod(pump, pump + Y * 1.235, .186, GUN, "iron")
		for k in 13:
			var ring := pump + Y * (.104 + k * .085)
			b.rod(ring, ring + Y * .041, .235, STEEL if k in [0, 12] else GUN, "iron")
		b.rod(pump + Y * .636, pump + Y * .791, .246, COPPER, "brass")
		b.rod(pump + Y * 1.197, pump + Y * 1.281, .215, GOLD, "brass")
		b.rod(pump + Y * 1.224, pump + Y * 1.574, .069, COPPER, "brass")
		b.rod(pump + Y * 1.574, pump + Y * 1.574 - X * s * .486, .069, COPPER, "brass")
		var valve := Vector3(1.283 * s, 2.576, -2.41)
		b.rod(valve, valve - X * .53 * s, .071, STEEL, "iron")
		b.part("torus", valve, Vector3(.451, .445, .451), RED, "iron", SIDE)
		for i in 3:
			var dir := Basis(X, PI * i / 3.) * Y * .195
			b.rod(valve - dir, valve + dir, .021, RED, "iron")
		b.rod(valve, pump + Y * .493, .051, COPPER, "brass")
		b.rod(pump + Y * .194, Vector3(s * 1.16, 2.27, -.574), .052, COPPER, "brass")
		for h in [2.099,2.443]:
			var end := Vector3(s * 1.16,h,-.575)
			b.rod(end,end-Z*.194-X*s*.167,.048,COPPER,"brass")
			b.rod(end-Z*.194-X*s*.167,end-Z*.194-X*s*.548,.048,COPPER,"brass")
		for z in [-1.76,2.209]:
			var end := Vector3(s*.98,1.671,z)
			b.rod(end,end-X*s*.419,.096,COPPER,"brass")
			b.rod(end-Z*.063,end+Z*.063,.108,STEEL,"iron")
		# Jacketing straps, steam lines and footplate edge rivets.
		for k in 40:
			var bolt := Vector3(s*1.359,2.,.323*k-6.2985)
			b.part("stud",bolt+X*s*.01,Vector3(.047,.061,.061),STEEL.darkened(.21),"iron")
		for k in 7:
			var z := .563 * k + .036
			b.box(Vector3(s * 1.21, 2.283, z), Vector3(.055, .497, .067), STEEL, "iron")
			b.rod(Vector3(s * 1.12, 2.765, z), Vector3(s * 1.12, 2.765, z + .093), .091, GOLD, "brass")
		var foot := Vector3(s * 1.272, 2.062, -5.679)
		b.rod(foot, foot + Y * 1.362, .04, GOLD, "brass")
		b.rod(foot + Y * 1.362, foot + Y * 1.362 - X * s * .38, .04, GOLD, "brass")
		b.rod(foot, Vector3(s * 1.283, 1.13, -6.442), .054, STEEL, "iron")
		# Furnace light escapes below the ash pan and catches the polished rods.
		b.box(Vector3(s * .637, 1.345, 2.819), Vector3(.071, .321, 1.346), Color("d55318"), "glow")
		for j in 9:
			b.box(Vector3(s * .689, 1.345, 2.179 + j * .16), Vector3(.048, .384, .105), SOOT, "iron")
		var fire := OmniLight3D.new()
		fire.position = Vector3(s * 1.38, 1.276, 2.935)
		fire.light_color = Color("ff813a")
		fire.light_volumetric_fog_energy = .31
		fire.omni_range = 2.93
		fire.light_size = .368
		fire.distance_fade_enabled = true
		fire.distance_fade_begin = 44.
		fire.distance_fade_length = 30.
		_furnace.append(fire)
		b.root.add_child(fire)

func _inspection(b: Batch) -> void:
	# The pump's lubricator, pressure dial and isolation cock form a single
	# assembly above the running board, with an amber inspection lamp.
	for s: float in SIDES:
		var out := X*s
		_running_board(b,s)
		_washout(b,s)
		var cylinder := Vector3(1.063*s,RADIUS,-4.389)
		for end:float in SIDES:
			var flange := cylinder+Z*end*.734
			b.part("turned",flange,Vector3(.824,.05,.824),GUN,"iron",END)
			for i in 14:
				var stud := flange+Y.rotated(Z,i*TAU/14.)*.35+Z*end*.039
				b.part("shaft",stud,Vector3(.051,.042,.051),STEEL.darkened(.22),"iron",END)
			var clamp_pos := cylinder+X*s*.387+Z*end*.505
			b.part("formed",clamp_pos,Vector3(.047,.17,.084),GUN,"iron")
			b.part("shaft",clamp_pos+X*s*.03,Vector3(.058,.028,.058),STEEL,"iron",SIDE)
		var gauge := Vector3(s*1.343,2.802,-3.829)
		var elbow := gauge-Y*.513
		b.rod(gauge-out*.111,elbow-out*.111,.046,COPPER,"brass")
		b.rod(elbow-out*.111,elbow+Z*.481-out*.111,.051,COPPER,"brass")
		Instruments.flange(b,elbow+Z*.181-out*.111,Z,.056)
		Instruments.flange(b,gauge-out*.111-Y*.318,Y,.048)
		Instruments.dial(b,gauge,out,.235,.624)
		for h in [-.271,.275]:
			b.rod(gauge-out*.116+Y*h,gauge-out*.414+Y*h,.027,GUN,"iron")
		var tap := elbow-out*.071
		b.rod(tap,tap+out*.145,.043,GOLD,"brass")
		b.rod(tap+out*.113-Y*.067,tap+out*.113+Y*.103,.018,RED,"enamel")
		var oil := Vector3(s*1.245,2.812,-2.806)
		b.rod(oil-Y*.135,oil+Y*.124,.071,Color("9d652d"),"bottle")
		for h in [-.14,.123]:
			b.rod(oil+Y*h,oil+Y*(h+.024),.092,GOLD,"brass")
		for j in range(-2,3):
			b.rod(oil+out*.07+Y*j*.039,oil+out*.071+Y*j*.039+Z*.029,.006,IVORY,"enamel")
		b.rod(oil-Y*.114,oil-Y*.114-Z*.286,.033,COPPER,"brass")
		b.rod(oil+Y*.122,oil+Y*.197,.038,STEEL,"iron")
		var light := Vector3(s*1.331,3.243,-3.83)
		b.rod(light-Y*.083,light+Y*.095,.066,Color("ffcd72"),"glow")
		b.rod(light+Y*.128,light+Y*.128-out*.31,.023,STEEL,"iron")
		b.rod(light-Y*.089,light-Y*.067,.089,GOLD,"brass")
		b.part("cone",light+Y*.096,Vector3(.248,.109,.248),_paint,"enamel")
		for j in 4:
			var offset := X.rotated(Y,PI*j*.5+.72)*.071
			b.rod(light+offset-Y*.075,light+offset+Y*.095,.009,GUN,"iron")
		var lantern := OmniLight3D.new()
		lantern.position = light+b.shift+out*.142-Y*.094
		lantern.light_color = Color("ffbd7a")
		lantern.light_energy = .246
		lantern.light_specular = .29
		lantern.omni_range = 1.751
		lantern.light_size = .083
		lantern.light_volumetric_fog_energy = .12
		lantern.distance_fade_enabled = true
		lantern.distance_fade_begin = 13.
		lantern.distance_fade_length = 12.
		b.root.add_child(lantern)

func _running_board(b: Batch, s: float) -> void:
	# Reuse a single cast bracket at each span. The curved web leaves a
	# clear opening for the brake pipe above the leading truck.
	if not b.palette.meshes.has("pacific_bracket"):
		var f := Forge.new()
		f.paint(Color.WHITE)
		f.bevel(Y*.328,Vector3(.286,.077,.713),Basis.IDENTITY,.009)
		f.ring(Vector3.ZERO,X,.306,.038,16,7,PI,TAU)
		for d: float in SIDES:
			f.rod(Y*.317+Z*.286*d,Z*.306*d,.062,.04,8)
			f.bevel(Y*.01+Z*.306*d,Vector3(.155,.103,.124),Basis.IDENTITY,.012)
			f.ring(Y*.243+Z*.224*d,X,.058,.012,10,5)
		b.palette.meshes.pacific_bracket = f.mesh()
	var out := X*s
	for k in 4:
		var splice := Vector3(1.386*s,1.959,-5.168+k*1.292)
		b.part("formed",splice,Vector3(.054,.224,.157),GUN,"iron",Basis.IDENTITY,Batch.Wear.FOUNDRY)
		b.part("formed",splice+Y*.108-out*.098,Vector3(.243,.031,.164),STEEL.darkened(.25),"iron")
		for h: float in [-.063,.056]:
			var pin := splice+out*.032+Y*h
			b.part("shaft",pin,Vector3(.054,.025,.054),STEEL,"iron",SIDE)
			b.part("stud",pin+out*.013,Vector3(.016,.027,.027),GUN,"iron")
	for k in 5:
		var rib := Vector3(1.049*s,1.568,-5.717+.696*k)
		b.part("pacific_bracket",rib,Vector3.ONE,Color("68655b"),"iron")
		b.rod(rib-out*.472+Y*.019,rib+out*.011+Y*.019,.046,GUN,"iron")
		var pivot := rib+out*.089+Z*.306+Y*.009
		b.part("shaft",pivot,Vector3(.064,.049,.064),STEEL,"iron",SIDE)
	var pipe := out*1.144+Y*1.526
	b.rod(pipe-Z*5.975,pipe-Z*2.279,.032,COPPER,"brass")
	for z: float in [-5.975,-2.279]:
		var bend := pipe+Z*z
		b.rod(bend,bend-out*.554,.032,COPPER,"brass")
		b.part("stud",bend,Vector3.ONE*.098,STEEL,"iron")
	for z: float in [-5.411,-4.719,-3.998,-3.32,-2.615]:
		var joint := pipe+Z*z
		b.rod(joint-Z*.044,joint+Z*.044,.049,GUN,"iron")
		b.part("shaft",joint+Z*.041,Vector3(.105,.021,.105),STEEL,"iron",END)

func _washout(b: Batch, s: float) -> void:
	var out := X*s
	# Handhole bosses seat on the barrel's actual radius. Keep the
	# copper line clear of the fleet number and the lubricator.
	var barrel := Y*3.066
	for z: float in [-5.38,-4.42,-2.062,-.826]:
		var chamber := z< -3.89
		var axis := (out-Y*(.666 if chamber else .02)).normalized()
		var base := barrel+Z*z+axis*1.073
		var rot := Basis(Quaternion(Y,axis))
		var radius := .186 if chamber else .11
		b.rod(base-axis*.034,base+axis*.051,radius,GUN,"iron")
		b.rod(base+axis*.049,base+axis*.074,radius*.796,STEEL.darkened(.27),"iron")
		b.rod(base+axis*.072,base+axis*.087,radius*.61,SOOT,"iron")
		b.part("shaft",base+axis*.103,Vector3(radius*.73,.054,radius*.73),GOLD.darkened(.24),"brass",rot)
		for j in 6:
			var nut := base+axis*.058+Z.rotated(axis,j*TAU/6.)*radius*.88
			b.part("shaft",nut,Vector3(.031,.023,.031),STEEL,"iron",rot)
	# The return runs back into the shell. The inspection end drops
	# through the deck beside the cylinder.
	var joint := out*1.066+Y*2.217-Z*4.913
	var drain := joint-Z*.662
	var feed := joint+Z*.913
	b.rod(drain,feed,.031,COPPER,"brass")
	b.rod(drain,drain-Y*.161,.031,COPPER,"brass")
	b.rod(feed,feed-out*.441,.031,COPPER,"brass")
	for bend: Vector3 in [drain,feed]:
		b.part("stud",bend,Vector3.ONE*.083,GUN,"iron")
	for z: float in [-.585,.534]:
		var clamp := joint+Z*z
		b.rod(clamp-Z*.037,clamp+Z*.037,.052,STEEL,"iron")
		b.rod(clamp,clamp-Y*.151,.027,STEEL,"iron")
		b.part("formed",clamp-Y*.133,Vector3(.148,.052,.134),GUN,"iron")
	for z: float in [-5.195,-4.173,-3.013,-2.053]:
		for h: float in [2.765,3.412]:
			var sleeve := Vector3(s*(1.122 if h<3. else 1.133),h,z)
			var r := .078 if h<3. else .051
			b.rod(sleeve-Z*.054,sleeve+Z*.054,r,GUN,"iron")
			b.part("shaft",sleeve+Z*.037,Vector3(r*2.4,.045,r*2.4),STEEL,"iron",END)
			b.rod(sleeve,sleeve-out*.191,.021,GUN,"iron")

func _headlights(b: Batch) -> void:
	var centre := Vector3(0, 4.485, -5.955)
	b.box(centre - Y * .383 + Z * .09, Vector3(.618, .155, .724), GUN, "iron")
	for x: float in [-1.095, 0., 1.095]:
		var lamp := centre if x == 0. else Vector3(x, 2.329, -6.013)
		var r := .389 if x == 0. else .214
		var lens := lamp - Z * r * 1.166
		b.rod(lamp - Y * r, lamp - Y * r * 1.32, r * .62, STEEL, "iron")
		b.part("sphere", lamp, Vector3.ONE * 1.853 * r, GUN, "iron")
		b.rod(lamp, lens, r, SOOT, "iron")
		b.rod(lamp - Z * r * .149, lamp - Z * r * .343, r * 1.051, COPPER, "brass")
		b.part("torus", lens, Vector3(2.14, 1.89, 2.14) * r, GOLD, "brass", END)
		b.part("torus", lens - Z * r * .061, Vector3(1.81, 1.61, 1.81) * r, GUN, "iron", END)
		# Lens bed, narrow rolled lip and the spring clips that actually
		# hold the cover against the flange.
		b.part("torus",lens-Z*r*.107,Vector3(1.58,.43,1.58)*r,COPPER,"brass",END)
		b.part("sphere", lens - Z * r * .034, Vector3(1.544, 1.544, .342) * r, IVORY if x == 0. else FIRED, "glow")
		for j in 4:
			var u := Vector3(cos(j * PI * .5), sin(j * PI * .5), 0)
			var clamp_pos := lens + u * r * .919
			b.rod(clamp_pos, clamp_pos - Z * .166 * r, .104 * r, STEEL, "iron")
			var seat := clamp_pos-Z*.164*r
			b.part("formed",seat-u*.052*r,Vector3(.318,.125,.047)*r,GUN,"iron",Basis(Z,j*PI*.5))
			b.part("shaft",seat-Z*.046*r,Vector3(.111,.067,.111)*r,GOLD,"brass",END)
			b.part("formed",seat-Z*.081*r,Vector3(.079,.014,.005)*r,SOOT,"iron",Basis(Z,j*1.91+.29))
		if x == 0.:
			for i in range(-2, 3):
				var half := sqrt(.59 - .073 * i * i) * r
				var guard := lens - Z * r * .233 + Y * r * .27 * i
				b.rod(guard - X * half, guard + X * half, .009, STEEL, "iron")
		else:
			var marker := OmniLight3D.new()
			marker.position = lens + Y * .095 - Z * .142
			marker.light_color = FIRED
			marker.light_energy = .244
			marker.light_size = .099
			marker.light_specular = .21
			marker.light_volumetric_fog_energy = .38
			marker.omni_range = 1.967
			marker.distance_fade_enabled = true
			marker.distance_fade_begin = 36.
			marker.distance_fade_length = 26.
			b.root.add_child(marker)
	var beam := SpotLight3D.new()
	beam.name = "Headlamp"
	beam.position = centre - Z * .582
	beam.rotation.x = deg_to_rad(-10.5)
	beam.light_color = Color("ffda9d")
	beam.light_energy = 76.
	beam.light_size = .208
	beam.light_specular = .52
	beam.light_volumetric_fog_energy = 1.12
	beam.spot_angle = 14.7
	beam.spot_angle_attenuation = .77
	beam.spot_attenuation = 1.046
	beam.spot_range = 46.
	beam.distance_fade_enabled = true
	beam.distance_fade_begin = 104.
	beam.distance_fade_length = 78.
	b.root.add_child(beam)
	# A small analytic volume fills the near-field scattering lost between
	# the fog grid's cells. The spot itself illuminates the rails and mist.
	var glass := CylinderMesh.new()
	glass.height = 21.
	glass.top_radius = .31
	glass.bottom_radius = 5.7
	glass.radial_segments = 28
	glass.rings = 0
	var rays := ShaderMaterial.new()
	rays.shader = preload("express_lens.gdshader")
	glass.material = rays
	var shaft := MeshInstance3D.new()
	shaft.mesh = glass
	shaft.position = -Z * 10.5
	shaft.basis = END
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.visibility_range_end = 128.
	beam.add_child(shaft)

func _cab(b: Batch) -> void:
	b.box(Vector3(0, 2.552, 5.009), Vector3(2.72, 1.052, 2.548), _paint, "iron")
	b.box(Vector3(0, 3.666, 5.009), Vector3(2.644, 1.218, 2.46), SOOT, "iron")
	b.part("cylinder", Vector3(0, 4.261, 5.009), Vector3(2.986, 2.955, .77), SOOT, "iron", END)
	for s: float in SIDES:
		for z: float in [4.248, 5.173, 5.861]:
			b.box(Vector3(s * 1.332, 3.58, z), Vector3(.044, .813, .631), Color.WHITE, "pacific_glass")
			b.box(Vector3(s * 1.362, 3.741, z), Vector3(.04, .044, .642), GUN, "iron")
		b.rod(Vector3(s * 1.106, 3.68, 3.782), Vector3(s * 1.106, 3.68, 3.711), .211, GOLD, "brass")
		b.rod(Vector3(s * 1.106, 3.68, 3.711), Vector3(s * 1.106, 3.68, 3.701), .162, GLASS, "glass")
		b.box(Vector3(s * 1.397, 4.255, 5.022), Vector3(.155, .082, 2.86), GOLD, "brass")
		for z: float in [3.808, 4.745, 6.217]:
			b.box(Vector3(s * 1.327, 3.681, z), Vector3(.09, 1.272, .126), GUN, "iron")
		for y: float in [2.131, 3.108, 3.939, 4.229]:
			b.box(Vector3(s * 1.366, y, 5.009), Vector3(.056, .059, 2.568), GOLD, "brass")
		for i in 4:
			b.box(Vector3(s * 1.292, .486 + .392 * i, 5.99), Vector3(.381, .065, .784), STEEL, "iron")
		b.rod(Vector3(s * 1.403, .486, 5.627), Vector3(s * 1.403, 3.611, 5.627), .031, GOLD, "brass")
		_crest(b, Vector3(s * 1.394, 2.589, 5.), s, .718)

func _crest(b: Batch, p: Vector3, s: float, scale: float) -> void:
	# Winged sun, with a shallow boss clear of the platform edge.
	b.part("pacific_crest",p,Vector3(.49,scale,scale),Color.WHITE,"pacific_iron",Basis(Y,PI if s<0. else 0.))

func _coal(b: Batch) -> void:
	b.box(Vector3(0, 1.014, 0), Vector3(2.264, .537, 6.303), SOOT, "iron")
	b.box(Vector3(0, 2.095, 0), Vector3(2.676, 1.831, 5.972), _paint, "iron")
	b.box(Vector3(0, 3.032, 0), Vector3(2.745, .159, 6.082), GUN, "iron")
	for s: float in SIDES:
		_coupler(b, 3. * s)
		_truck(b, 2.139 * s)
		_truck(b, .883 * s)
		for y: float in [1.343, 2.835]:
			b.box(Vector3(1.348 * s, y, 0), Vector3(.036, .059, 5.898), GOLD, "brass")
		for z: float in [-2.88, -2.02, 2.02, 2.88]:
			b.box(Vector3(1.354 * s, 2.095, z), Vector3(.071, 1.751, .06), GUN, "iron")
		_crest(b, Vector3(s * 1.352, 2.073, 0), s, .734)
		var lip := Vector3(1.213*s,3.25,0.)
		b.part("formed",lip,Vector3(.088,.419,4.924),_paint,"iron")
		b.box(lip+Y*.211,Vector3(.123,.043,4.972),GUN,"iron")
		b.box(Vector3(0,3.209,2.433*s),Vector3(2.417,.35,.086),GUN,"iron")
		for h:float in [1.435,2.743,3.369]:
			for k in range(-13,14):
				var upper := h>3.
				var rivet := Vector3((1.26 if upper else 1.34)*s,h,(.179 if upper else .214)*k)
				b.part("stud",rivet,Vector3(.033,.041,.041),Color("716859"),"iron")
		for k in 7:
			var y := 1.384+k*.236
			b.rod(Vector3(s*.799,y,-3.063),Vector3(s*1.162,y,-3.063),.022,GUN,"iron")
		for x:float in [.801,1.161]:
			b.rod(Vector3(s*x,1.234,-3.063),Vector3(s*x,3.112,-3.063),.033,GUN,"iron")
			for h:float in [1.33,2.933]:
				b.rod(Vector3(s*x,h,-3.063),Vector3(s*x,h,-2.958),.032,GUN,"iron")
	var rng := RandomNumberGenerator.new()
	rng.seed = 17319
	b.part("lamp_glass",Y*3.086,Vector3(2.302,1.032,4.798),SOOT,"iron")
	for i in 352:
		var x := rng.randf_range(-1.038,1.038)
		var z := rng.randf_range(-2.229,2.229)
		var y := 3.155+.503*sqrt(maxf(.0,1.-pow(x/1.151,2.)-pow(z/2.399,2.)))
		var axis := Vector3(rng.randf(),.779,rng.randf()).normalized()
		var scale_m := Vector3(1.,.761,1.16)*rng.randf_range(.125,.338)
		b.part("pacific_coal",Vector3(x,y,z),scale_m,SOOT.lightened(.083*rng.randf()),
			"pacific_iron",Basis(axis,rng.randf()*TAU))

func _passenger(b: Batch) -> void:
	b.box(Vector3(0, 1.106, 0), Vector3(2.762, .432, 15.952), SOOT, "iron")
	b.box(Vector3(0, 1.838, 0), Vector3(2.697, 1.141, 15.812), _paint, "wood")
	b.box(Vector3(0, 2.944, 0), Vector3(2.674, 1.233, 15.794), Color("65513c"), "wood")
	b.part("cylinder", Y * 3.616, Vector3(2.931, 16.138, .771), GUN, "iron", END)
	b.box(Y * 3.94, Vector3(1.37, .369, 14.094), Color("6f5431"), "glow")
	b.part("cylinder", Y * 4.115, Vector3(1.724, 14.534, .324), SOOT, "iron", END)
	for i in 15: b.box(Vector3(0, 4.016, i - 7.), Vector3(1.41, .241, .085), SOOT, "iron")
	# The coach roof ventilators sit on the clerestory rather than
	# clipping through the window rails.
	for z: float in [-5.98,-3.57,-1.23,1.23,3.57,5.98]:
		var vent := Y*4.259+Z*z
		b.rod(vent,vent+Y*.149,.135,GUN,"iron")
		b.rod(vent+Y*.131,vent+Y*.171,.218,SOOT,"iron")
		b.part("sphere",vent+Y*.17,Vector3(.42,.128,.42),GUN,"iron")
	for s: float in SIDES:
		_coupler(b, 8. * s)
		for z: float in [4.895, 6.791]: _truck(b, z * s)
		b.box(Vector3(0, 2.402, s * 8.19), Vector3(1.424, 2.47, .569), SOOT, "iron")
		b.box(Vector3(s * 1.086, .663, 0), Vector3(.093, .107, 6.711), GUN, "iron")
		# Air reservoir, straps and brake pipe under the central queen posts.
		var tank := Vector3(.668*s,.684,-1.161*s)
		b.rod(tank-Z*.756,tank+Z*.756,.224,GUN,"iron")
		for side:float in SIDES:
			var strap := tank+Z*side*.562
			b.rod(strap-Z*.034,strap+Z*.034,.246,STEEL.darkened(.43),"iron")
			b.box(strap+Y*.132,Vector3(.331,.264,.074),GUN,"iron")
		b.rod(tank-Z*.832,tank+Z*.832,.044,COPPER,"brass")
		b.rod(tank+Z*.832,tank+Z*.832+Y*.311,.044,COPPER,"brass")
		b.rod(tank-Z*.832,tank-Z*.832+Y*.311,.044,COPPER,"brass")
		for d: float in SIDES:
			b.beam(Vector3(1.086 * s, .663, d * 3.34), Vector3(1.086 * s, 1.12, d * 4.792), .094, .101, GUN, "iron")
			for i in 3:
				b.box(Vector3(s * 1.299, .594 + i * .287, d * 7.211), Vector3(.361, .047, 1.027), STEEL, "iron")
			b.box(Vector3(s * 1.36, 2.417, d * 7.211), Vector3(.082, 2.274, 1.072), GUN, "iron")
			b.box(Vector3(s * 1.412, 2.398, d * 7.211), Vector3(.031, 2.072, .949), _paint, "wood")
			b.box(Vector3(s * 1.438, 2.913, d * 7.211), Vector3(.032, .875, .67), Color.WHITE, "pacific_glass")
			b.rod(Vector3(s * 1.45, 1.169, d * 6.603), Vector3(s * 1.45, 2.823, d * 6.603), .03, GOLD, "brass")
		for y: float in [1.336, 2.274, 3.484]:
			b.box(Vector3(s * 1.359, y, 0), Vector3(.053, .056, 15.821), GOLD, "brass")
		for i in 12:
			var z := (i - 5.5) * 1.081
			b.box(Vector3(s * 1.351, 2.899, z), Vector3(.056, 1.025, .923), SOOT, "iron")
			b.box(Vector3(s * 1.385, 2.899, z), Vector3(.027,.911,.813),Color.WHITE,"pacific_glass")
			b.part("pacific_sash",Vector3(s*1.391,2.899,z),Vector3.ONE,Color.WHITE,
				"pacific_iron",Basis(Y,PI if s<0. else 0.))
			b.box(Vector3(s * 1.362, 1.809, z), Vector3(.044, .69, .966), _paint.lightened(.108), "wood")
			b.box(Vector3(s * 1.39, 1.809, z), Vector3(.034, .582, .846), _paint, "wood")
		b.box(Vector3(s * 1.423, 1.809, 0), Vector3(.034, .657, 2.061), SOOT, "iron")
		_crest(b, Vector3(s * 1.44, 1.809, 0), s, .653)

func _vestibule(b: Batch) -> void:
	# One prototype is shared by all three coaches. Nothing extends past
	# the outer edge of the folding steps or into the swept platform gap.
	for s: float in SIDES:
		for y:float in [.947,1.246]:
			b.box(Vector3(s*1.383,y,0),Vector3(.029,.031,15.919),GUN,"iron")
		for i in 12:
			var z := (i-5.5)*1.081
			for side:float in SIDES:
				var seat := Vector3(1.382*s,1.096,z+side*.432)
				b.part("shaft",seat,Vector3(.052,.031,.052),STEEL.darkened(.34),"iron",SIDE)
				if i not in [5,6]:
					b.box(Vector3(1.407*s,1.809+side*.298,z),Vector3(.017,.018,.87),GOLD.darkened(.31),"brass")
					b.box(Vector3(1.407*s,1.809,z+side*.428),Vector3(.017,.58,.016),GOLD.darkened(.31),"brass")
		for d: float in SIDES:
			var door := Vector3(1.444*s,1.95,7.211*d)
			for k in 3:
				var hinge := door+Y*(k*.727-.379)+Z*.438*d
				b.box(hinge,Vector3(.049,.095,.132),GOLD,"brass")
				b.rod(hinge+Y*.076,hinge-Y*.076,.028,STEEL,"iron")
				for j in 3:
					b.box(door+Y*(.594+.287*k-1.926)+X*s*(j*.109-.224),
						Vector3(.031,.011,.996),SOOT,"iron")
			var latch := door+Y*.223-Z*.314*d
			b.box(latch,Vector3(.028,.233,.094),GOLD,"brass")
			b.rod(latch,latch+X*s*.036,.032,GUN,"iron")
			b.rod(latch+X*s*.026,latch+X*s*.026+Z*d*.152,.019,GOLD,"brass")
			b.box(door-Y*.184,Vector3(.027,.408,.397),GOLD,"brass")
			b.box(door-Y*.184+X*s*.016,Vector3(.016,.364,.355),RED,"enamel")
			for j: float in SIDES:
				b.box(door-Y*.184+X*s*.032+Z*j*.052,Vector3(.012,.222,.036),IVORY,"enamel")
				b.box(door-Y*(.184+j*.116)+X*s*.032,Vector3(.012,.021,.218),IVORY,"enamel")

func _plume(engine: Node3D) -> void:
	_steam.shader = preload("express_steam.gdshader")
	var draw := MultiMeshInstance3D.new()
	var smoke := MultiMesh.new()
	smoke.transform_format = MultiMesh.TRANSFORM_3D
	smoke.mesh = QuadMesh.new()
	smoke.instance_count = 96
	for i in smoke.instance_count: smoke.set_instance_transform(i, Transform3D.IDENTITY)
	draw.multimesh = smoke
	draw.custom_aabb = AABB(Vector3(-11, -1, -8), Vector3(22, 24, 116))
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.material_override = _steam
	engine.add_child(draw)
