extends RefCounted
## Railway company buildings share a train shed and a passenger hall. Their
## north elevations carry each city's principal industry above the roofline.
const Batch = preload("batch.gd")
const Type = preload("rail_type.gd")
const Belfry = preload("belfry.gd")
const Joinery = preload("joinery.gd")
const Atlas = preload("atlas.gd")
const Prints = preload("ticket_prints.gd")
const BANNERS := [preload("prints/br_damask.png"),preload("prints/br_forge.png"),
	preload("prints/br_garden.png"),preload("prints/br_astral.png"),preload("prints/br_ocean.png"),
	preload("prints/br_union.png")]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1., 1.]
const IRON := Color("293135")
const INK := Color("121e23")
const GOLD := Color("c29b65")
const COPPER := Color("895e41")
const VERDIGRIS := Color("3b625b")
const SILVER := Color("a69c87")
const LIGHT := Color("efb86c")
const FACADE := [Color("794c40"), Color("60473d"), Color("958571"), Color("57535e"), Color("836552")]
const HERALD := [Color("5c262c"), Color("753522"), Color("254a3e"), Color("40334c"), Color("263a4d")]
const ROOFS := [Color("314043"), Color("3a3533"), Color("3f695f"), Color("34333c"), Color("36464e")]

class Rotor extends Node3D:
	var speed: float
	func _process(dt: float) -> void:
		rotate_object_local(Vector3.BACK, speed * dt)

var b: Batch
var city: int
var lod: int
var wall: Color
var roof: Color
var flag: Color
var fittings := preload("station_fittings.gd").new()

func build(batch: Batch, place: int, level: int, resume := Signal()) -> void:
	b = batch
	city = place
	lod = level
	wall = FACADE[city]
	roof = ROOFS[city]
	flag = HERALD[city]
	if not b.palette.has("leaded"):
		var glass := ShaderMaterial.new()
		glass.shader = preload("terminal_glass.gdshader")
		glass.set_shader_parameter("scale_map",preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
		b.palette.leaded = glass
		var stock := ShaderMaterial.new()
		stock.shader = preload("terminal_stock.gdshader")
		stock.set_shader_parameter("brick_scan",preload("res://assets/botanical/red_brick_03_diff_1k.jpg"))
		stock.set_shader_parameter("brick_n",preload("res://assets/surfaces/red_brick_03_nor_gl_1k.jpg"))
		stock.set_shader_parameter("brick_r",preload("res://assets/surfaces/red_brick_03_rough_1k.jpg"))
		stock.set_shader_parameter("weather",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
		b.palette.stock = stock
		var cloth := PlaneMesh.new()
		cloth.size = Vector2.ONE
		cloth.orientation = PlaneMesh.FACE_Z
		cloth.subdivide_width = 30
		cloth.subdivide_depth = 19
		b.palette.meshes.pennant = cloth
		var brocade := ShaderMaterial.new()
		brocade.shader = preload("terminal_banner.gdshader")
		for i in BANNERS.size():
			brocade.set_shader_parameter("sheet%d"%i,BANNERS[i])
		brocade.set_shader_parameter("linen",preload("res://assets/surfaces/rough_linen_diff_1k.jpg"))
		brocade.set_shader_parameter("weave",preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
		b.palette.brocade = brocade
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("platform_enamel.gdshader")
		enamel.set_shader_parameter("works",preload("prints/br_plateworks.png"))
		enamel.set_shader_parameter("tours",preload("prints/br_platetours.png"))
		enamel.set_shader_parameter("scratches",preload("wear/Scratches001_1K-JPG_Opacity.jpg"))
		b.palette.enamel_ad = enamel
		b.palette.meshes.travel = QuadMesh.new()
		var dial := b.palette.meshes.cylinder.duplicate() as CylinderMesh
		dial.radial_segments = 60
		b.palette.meshes.dial = dial
		var face := ShaderMaterial.new()
		face.shader = preload("clock_glass.gdshader")
		face.set_shader_parameter("medallion",preload("prints/br_clock.png"))
		face.set_shader_parameter("smoke",preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
		b.palette.opal = face
		var cupola := b.palette.meshes.sphere.duplicate() as SphereMesh
		cupola.is_hemisphere = true
		cupola.radial_segments = 48
		cupola.rings = 20
		b.palette.meshes.cupola = cupola
	_shed()
	if not resume.is_null(): await resume
	_hall()
	if not resume.is_null(): await resume
	if lod == 0: _passenger_services()
	if not resume.is_null(): await resume
	match city:
		0: _belfry()
		1: _foundry()
		2: _winter_garden()
		3: _observatory()
		4: _aerodrome()
	if lod <= 1: await _square(resume)
	b = null

func _block(p: Vector3, s: Vector3, c: Color, finish := "stone") -> void:
	b.box(p,s,c,"stock" if finish == "brick" and lod == 0 else finish)
	b.solid(p,s)

func _drum(p: Vector3, dia: float, h: float, c: Color, finish := "brass") -> void:
	b.part("cylinder",p,Vector3(dia,h,dia),c,finish)

func _disc(p: Vector3, radius: float, depth: float, c: Color, finish: String) -> void:
	b.rod(p-Z*depth*.5,p+Z*depth*.5,radius,c,finish)

func _gaslight(p: Vector3, power: float, radius: float) -> void:
	if lod != 0: return
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffc485")
	lamp.light_energy = power*.86
	lamp.omni_range = radius
	lamp.light_volumetric_fog_energy = .65
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 74.
	lamp.distance_fade_length = 36.
	lamp.position = p+b.shift
	b.root.add_child(lamp)

func _needle(p: Vector3, dia: float, h: float) -> void:
	if dia >= 5. and lod == 0:
		Belfry.roofs(b.palette)
		b.part("tower_roof",p,Vector3(dia,h,dia),roof,"tower_slate")
		_drum(p-Y*.071,dia*1.036,.219,VERDIGRIS)
		_drum(p-Y*.184,dia*.992,.107,GOLD)
		# The vents are set over the four faces of each turret. Keep the
		# narrower hall roofs free of rear vents hidden by the main building.
		var scale := minf(1.27,minf(h*.115,dia*.13))
		for i in (4 if dia>8. else 1):
			var direction := Basis(Y,i*PI*.5)
			var centre := p+Y*h*.174+direction.z*dia*.444
			b.part("oxeye",centre,Vector3.ONE*scale,Color.WHITE,"brass",direction)
		_drum(p+Y*h*.969,.46,.39,COPPER)
		b.part("sphere",p+Y*h,Vector3(.68,.86,.68),GOLD,"brass")
		_drum(p+Y*(h+.42),.36,.127,COPPER)
		b.part("cone",p+Y*(h+.976),Vector3(.206,1.24,.206),GOLD,"brass")
		return
	b.part("cone",p+Y*h*.5,Vector3(dia,h,dia),roof,"slate")
	if lod >= 2: return
	_drum(p,dia+.1,.24,GOLD)
	_drum(p+Y*h*.4,dia*.63,.19,COPPER)
	b.part("sphere",p+Y*h,Vector3.ONE*minf(dia*.31,.68),GOLD,"brass")
	b.rod(p+Y*h,p+Y*(h+1.6),.07,GOLD,"brass")
	if lod == 0:
		for i in 8:
			var foot := p + (X*cos(i*PI/4.)+Z*sin(i*PI/4.))*dia*.5
			b.rod(foot,p+Y*h,.05,COPPER,"brass")

func _rad(t: float) -> Vector3:
	return X*cos(t) + Y*sin(t)

# Circular archivolts, clock rims, and bands of cast iron in the front plane.
func _arc(p: Vector3, r: float, w: float, d: float, c: Color, finish: String, full := false) -> void:
	var n := (18 if r > 2.5 else 9) if lod < 1 else 7
	var step := PI/n
	for i in (2*n if full else n):
		var t := (i+.5)*step
		b.part("box",p+_rad(t)*r,Vector3(w,2.*tan(step*.5)*(r+w*.5),d),c,finish,Basis(Z,t))

func _cog(p: Vector3, r: float, teeth: int, speed: float, paint := GOLD) -> void:
	if lod >= 2: return
	var parent := b
	var wheel := Rotor.new()
	wheel.speed = speed
	wheel.position = p + b.shift
	b.root.add_child(wheel)
	b = Batch.new(parent.palette)
	_arc(Vector3.ZERO,.86*r,r*.15,r*.13,paint,"brass",true)
	_disc(Vector3.ZERO,r*.27,r*.32,COPPER,"brass")
	_disc(Z*r*.16,r*.13,r*.12,IRON,"iron")
	for i in 6:
		var t := i*PI/3.
		b.beam(Vector3.ZERO,_rad(t)*r*.84,r*.125,r*.125,paint,"brass")
	for i in teeth:
		var t := i*TAU/teeth
		b.part("box",_rad(t)*.965*r,Vector3(.15,2.8/teeth,.12)*r,paint,"brass",Basis(Z,t))
	wheel.add_child(b.finish())
	b = parent

func _shed() -> void:
	for side: float in BOTH:
		_block(Vector3(0,.1,side*8),Vector3(67,.2,7.2),Color("756960"),"flags")
		if lod == 0:
			b.box(Vector3(0,.206,side*4.78),Vector3(67,.015,.31),SILVER,"stone")
			for i in range(-30,31,10):
				var u := Vector3(i,0,side*8)
				b.box(u+Y*5.6,Vector3(4,.82,.13),INK,"iron")
				var face := u+Vector3(0,5.6,.065)
				Type.border(b,face,Basis.IDENTITY,4.,.82)
				Type.cast(b,face,Basis.IDENTITY,"PLATFORM   %s" % ("I" if side>0 else "II"),
					Type.ROMAN,3.38,.414,.022)
				for s: float in BOTH:
					b.rod(u+X*s*1.6+Y*5.9,u+X*s*1.6+Y*13.4,.04,IRON,"iron")
	if not b.palette.has("roof_glass"):
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(.28,.36,.37,.55)
		glass.roughness = .2
		glass.metallic = .23
		b.palette.roof_glass = glass
	var panels := 20 if lod <= 1 else 10
	var bays := 12 if lod <= 1 else 6
	var span := 67.2/bays
	for j in panels:
		var a := PI*j/panels
		var c := PI*(j+1)/panels
		var u := Vector3(0,8.4+8.5*sin(a),11.2*cos(a))
		var v := Vector3(0,8.4+8.5*sin(c),11.2*cos(c))
		var slope := (v-u).normalized()
		var glass := "roof_glass" if lod < 2 else "glass"
		b.part("box",(u+v)*.5,Vector3(67.2,u.distance_to(v),.04),roof,glass,Basis(X,slope,X.cross(slope)))
		b.box(u,Vector3(67.32,.15,.15),IRON,"iron")
		if lod > 1: continue
		for i in bays+1:
			var off := X*(i*span-33.6)
			b.beam(off+u,off+v,.22,.21,IRON,"iron")
			if lod == 0:
				var inset := Z*cos(a) + Y*sin(a)
				var inset2 := Z*cos(c) + Y*sin(c)
				b.beam(off+u-inset*.86,off+v-inset2*.86,.13,.13,COPPER,"brass")
				b.rod(off+u,off+v-inset2*.86,.048,IRON,"iron")
				b.rod(off+u,off+u-inset*.86,.046,IRON,"iron")
	for i in bays+1:
		var x := i*span-33.6
		for side: float in BOTH:
			var p := Vector3(x,0,11.2*side)
			if is_zero_approx(x):
				# Transfer the centre truss to its neighbours over the passenger aisle.
				b.box(p+Y*8.23,Vector3(2.*span,.52,.52),IRON,"iron")
				for s: float in BOTH:
					b.beam(p+Y*4.2+X*s*span,p+Y*8.,.23,.23,COPPER,"brass")
				continue
			_drum(p+Y*4.2,.49,8.4,IRON,"iron")
			b.solid(p+Y*4.2,Vector3(.54,8.4,.54))
			if lod <= 1:
				b.beam(p+Y*4.8,p+Y*8.4-Z*side*3.,.19,.19,IRON,"iron")
				for h: float in [.42,1.45,6.75,8.14]: _drum(p+Y*h,.76,.24,GOLD)
		if lod <= 1:
			b.box(Vector3(x,8.45,0),Vector3(.19,.25,22.5),IRON,"iron")
			for j in 7:
				var t := (j+1)*PI/8.
				var p := Vector3(x,8.5,cos(t)*9.8)
				b.rod(p,p+Y*sin(t)*7.4,.045,GOLD,"brass")
			_drum(Vector3(x,7.7,0),.61,.96,LIGHT,"glow")
			_drum(Vector3(x,8.19,0),.94,.2,COPPER)
			if i%3 == 0: _gaslight(Vector3(x,7.12,0),11.2,13.)

func _window(p: Vector3, w: float, h: float, tint: Color, finish := "glass") -> void:
	var top := p+Y*h
	var mat := "leaded" if lod == 0 else finish
	b.box(p+Y*h*.5,Vector3(w,h,.16),tint,mat)
	_disc(top,w*.5,.14,tint,mat)
	if lod > 0: return
	_arc(top+Z*.06,w*.54,.12,.27,SILVER,"stone")
	_arc(top+Z*.12,w*.42,.066,.054,IRON,"iron")
	b.box(top+Y*w*.55+Z*.13,Vector3(.33,.42,.33),SILVER,"stone")
	for s: float in BOTH:
		b.box(p+X*s*w*.54+Y*h*.5,Vector3(.14,h,.26),SILVER,"stone")
		for m: float in [.16,.33]:
			b.box(p+X*s*w*m+Y*h*.5+Z*.09,Vector3(.067,h,.08),IRON,"iron")
		for t: float in [.49,.98]:
			b.rod(top+Z*.09,top+Z*.09+_rad(PI*.5+t*s)*w*.5,.04,IRON,"iron")
		b.box(p+Y*h*.83+X*s*w*.54,Vector3(.31,.24,.44),SILVER,"stone")
	b.box(top+Z*.09,Vector3(w,.09,.09),IRON,"iron")
	b.box(top-Y*h*.48+Z*.09,Vector3(w,.068,.09),IRON,"iron")
	b.box(p+Z*.07,Vector3(w+.5,.16,.38),SILVER,"stone")
	b.rod(top+Z*.09,top+Z*.09+Y*w*.5,.04,IRON,"iron")

func _hall() -> void:
	_block(Vector3(0,9,-22.2),Vector3(59,18,16),wall,"brick")
	b.box(Vector3(0,18,-22.2),Vector3(60,1.1,16.8),SILVER,"stone")
	b.box(Vector3(0,19.4,-22.2),Vector3(59,2,16),roof,"slate")
	if lod < 2:
		for i in range(-6,7):
			_window(Vector3(i*4.5,.74,-14.13),2.8,4.1,Color("8d5e3a") if i%3 else Color("465050"),"glass")
			_window(Vector3(i*4.5,8,-14.13),2.8,6.4,Color("516669"))
			if lod == 0:
				_window(Vector3(i*4.5,1.,-30.27),2.5,5.,Color("57636d"))
				_window(Vector3(i*4.5,9.,-30.27),2.5,5.,Color("57636d"))
	for s: float in BOTH:
		var p := X*20.7*s + Z*17.4
		_block(p+Y*7.5,Vector3(17.4,15,11),wall,"brick")
		b.box(p+Y*16.1,Vector3(17.6,2.5,10.95),roof,"slate")
		for h: float in [.75,7.9,14.91]:
			b.box(p+Y*h,Vector3(17.9,.46,11.56),SILVER,"stone")
		if lod <= 1:
			for j in 4:
				var q := p+X*s*(j-1.5)*3.34+Z*5.57
				_window(q+Y*1.1,2.12,4.48,Color("9e714a") if (j*int(s)+city)%3 else Color("414c4c"))
				_window(q+Y*8.74,2.12,3.77,Color("374647") if city == 2 or j%3 != 1 else Color("976942"))
				if lod == 0:
					b.box(q+Y*7.45+X*s*1.65,Vector3(.4,14.7,.48),SILVER,"stone")
					b.box(q+Y*14.45+Z*.24,Vector3(1.95,.28,.47),COPPER,"brass")
		for x: float in [11.82,29.3]:
			var u := Vector3(x*s,0,20.)
			var h := 18.8 if x < 15 else 20.9
			_block(u+Y*h*.5,Vector3(4.9,h,7.8),wall,"brick")
			for belt: float in [.45,h-.16,h-5.88,7.9]:
				b.box(u+Y*belt,Vector3(5.3,.48,8.1),SILVER,"stone")
			if lod <= 1:
				_window(u+Y*2.1+Z*3.98,2.2,4.,Color("507076"))
				_window(u+Y*(h-5.2)+Z*3.98,2.2,3.,Color("a87c50"))
				if lod == 0:
					var badge := u+Z*4.01+Y*(h*.5+1.07)
					_disc(badge,1.41,.24,IRON,"iron")
					_arc(badge+Z*.16,1.36,.13,.21,GOLD,"brass",true)
					for j in 8:
						b.rod(badge+Z*.21,badge+Z*.21+_rad(j*PI*.25)*(1.12 if j%2 == 0 else .68),.065,GOLD,"brass")
					_disc(badge+Z*.26,.27,.23,LIGHT,"glow")
					for j in 11:
						for dx: float in BOTH:
							b.box(u+Vector3(dx*2.05,j*1.71+.6,3.97),Vector3(.91,.67,.38),SILVER,"stone")
				for dx: float in BOTH:
					b.box(u+Vector3(dx*2.14,h*.5,3.97),Vector3(.42,h,.57),SILVER,"stone")
					_needle(u+Vector3(dx*2.12,h,3.57),1.,2.8)
			u += Y*h
			_drum(u+Y*1.18,4.72,2.4,roof,"slate")
			_drum(u+Y*2.32,5.,.38,GOLD)
			if city == 2:
				_dome(u+Y*2.34,2.6,4.,VERDIGRIS)
				_needle(u+Y*6.1,1.2,2.3)
			elif city == 1:
				_stack(u+Y*2.32,1.87,7. if x < 15 else 14.)
			else:
				_needle(u+Y*2.34,5.6,16. if city == 3 else (6. if x < 15 else 9.))
	_portal()

# Cast brackets, gutter pipes, station signage and porters' luggage stands.
func _passenger_services() -> void:
	for s: float in BOTH:
		for end: float in BOTH:
			var p := Vector3(20.7*s,0,17.4+5.57*end)
			for h: float in [7.41,14.38,17.36]:
				b.box(p+Y*h,Vector3(13.1,.14,.37),COPPER,"brass")
			for j in range(-8,9):
				var q := p+X*.75*j
				b.box(q+Y*14.6,Vector3(.29,.32,.59),SILVER,"stone")
				b.box(q+Y*16.44,Vector3(.082,2.32,.22),COPPER,"brass")
			for dx: float in BOTH:
				var q := p+X*dx*5.98+Z*end*.51
				b.rod(q+Y*.22,q+Y*15.22,.148,COPPER,"brass")
				for j in 9: _drum(q+Y*(.48+1.8*j),.41,.14,IRON,"iron")
		# Centre the art between the 5.6 m roof columns. Stand it proud
		# of the gutter downpipes, with edge brackets down to the platform.
		var bays := [14.,19.6,25.2,30.8]
		for bay in bays.size():
			var x: float = bays[bay]
			var p := Vector3(s*x,0,10.91)
			b.box(p+Y*3.55,Vector3(3.71,4.96,.27),SILVER,"stone")
			b.box(p+Y*3.55-Z*.14,Vector3(3.33,4.7,.11),flag,"iron")
			var design := posmod(city*3+bay+(4 if s>0. else 0),8)
			var panel := p+Y*3.55-Z*.202
			b.part("travel",panel,Vector3(3.19,4.57,1.),Color(1.,1.,1.,design/8.),
				"enamel_ad",Basis(Y,PI))
			for edge: float in BOTH:
				# The uprights fit between the two full-width brass rails.
				b.box(panel+X*edge*1.61,Vector3(.038,4.562,.049),COPPER,"brass")
				b.box(panel+Y*edge*2.3,Vector3(3.25,.038,.049),COPPER,"brass")
			for dx: float in BOTH:
				var q := p+X*dx*2.03-Z*.15
				b.rod(q,q+Y*7.7,.134,COPPER,"brass")
				for h: float in [.44,2.57,6.24]: _drum(q+Y*h,.4,.2,IRON,"iron")
		for x: float in [8.4,19.6,30.8]:
			var p := Vector3(x*s,.2,9.96)
			_bench(p,-1.)
			if x==8.4 and s<0.: fittings.waiting(b,p,-1.,city,0)
			p.z = -9.92
			_bench(p)
			if x==19.6 and s>0.: fittings.waiting(b,p,1.,city,1)
		for z: float in [-9.65,9.65]:
			var p := Vector3(14.*s,.2,z)
			b.solid(p+Y*.68,Vector3(2.87,1.34,1.28))
			for j in 3:
				var u := p+X*(j-1)*.86+Y*.36
				b.box(u,Vector3(.82,.72,1.17),Color("754327"),"wood")
				for dz: float in BOTH:
					# At the platform the straps wrap over the lid, rather
					# than sharing its upper face. Keep the feet on the paving.
					b.box(u+Z*dz*.41+Y*.004,Vector3(.84,.728,.048),IRON,"iron")
			for j in 2:
				var u := p+X*(j-.5)*1.26+Y*.995
				b.box(u,Vector3(1.17,.55,.74),Color("683b26") if j else flag,"leather")
				b.box(u+Y*.125,Vector3(1.181,.028,.751),COPPER,"brass")
				for dx: float in BOTH:
					b.box(u+X*dx*.37,Vector3(.063,.562,.767),Color("39271f"),"leather")
			fittings.luggage(b,p,city)

func _portal() -> void:
	var spring := Vector3(0,8.,21.)
	_arc(spring,9.83,1.25,4.,wall,"brick")
	_arc(spring+Z*2.04,9.29,.44,.55,SILVER,"stone")
	var signboard := spring + Z*2.28
	b.box(signboard,Vector3(19.,2.12,.64),INK,"iron")
	if lod > 1: return
	for s: float in BOTH:
		b.box(signboard+Y*s*1.04,Vector3(19.15,.15,.82),GOLD,"brass")
		var p := Vector3(s*9.18,0,23.18)
		_drum(p+Y*3.92,.64,7.85,IRON,"iron")
		b.solid(p+Y*3.92,Vector3(.73,7.85,.73))
		for h: float in [.42,1.15,6.44,6.97]: _drum(p+Y*h,1.07,.37,GOLD)
	if lod==0:
		var face := signboard+Z*.32
		Type.border(b,face,Basis.IDENTITY,19.,2.12)
		Type.cast(b,face,Basis.IDENTITY," ".join(Atlas.NAMES[city].to_upper().split("")),
			Type.TITLE,15.75,1.218,.086,Type.OLD_GOLD)
		for side: float in BOTH:
			var rose := face+X*side*8.44
			_disc(rose+Z*.012,.295,.042,GOLD,"brass")
			_disc(rose+Z*.033,.256,.025,VERDIGRIS,"enamel")
			for j in 8:
				var ray := Basis(Z,j*PI*.25)
				b.part("stud",rose+Z*.05+ray.y*.132,Vector3(.059,.215,.065),GOLD,"brass",ray)
			b.part("stud",rose+Z*.066,Vector3(.146,.146,.088),GOLD,"brass")
	_arc(spring+Z*2.14,10.48,.29,.68,GOLD,"brass")
	_arc(spring+Z*2.14,8.84,.23,.42,COPPER,"brass")
	# The fanlight is openwork. It frames the view into the trusses and clocks.
	for r: float in [4.76,6.67,7.1]: _arc(spring+Z*1.76,r,.14,.33,IRON,"iron")
	for i in range(1,24):
		var axis := _rad(PI*i/24.)
		b.rod(spring+Z*1.77,spring+Z*1.77+axis*9.2,.085 if i%2 else .135,IRON,"iron")
		b.part("sphere",spring+Z*2.47+axis*9.9,Vector3.ONE*.28,GOLD,"brass")
		if lod == 0:
			b.rod(spring+Z*1.8+axis*4.76,spring+Z*1.8+_rad(PI*(i+1)/24.)*6.67,.052,GOLD,"brass")
			b.part("sphere",spring+Z*2.4+axis*8.02,Vector3.ONE*.23,LIGHT,"glow")
	var hub := spring + Vector3(0,3.96,2.43)
	_disc(hub,2.68,.53,INK,"iron")
	_cog(hub+Z*.64,2.43,24,-.08)
	_disc(hub+Z*1.15,.47,.22,LIGHT,"glow")
	_gaslight(hub+Z*1.75,3.2,6.8)
	for s: float in BOTH:
		_cog(hub+X*3.75*s+Z*.64,1.48,15,.128,COPPER)
		_disc(hub+X*3.75*s,.35,1.,GOLD,"brass")
	_needle(spring+Y*10.,1.7,3.36)

func _hour_marks(hub: Vector3, face: Basis) -> void:
	# Build the whole ring once and instance it on all four clock faces.
	if not b.palette.meshes.has("hours"):
		var tool := SurfaceTool.new()
		var numerals := ["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"]
		for i in 12:
			var mesh := TextMesh.new()
			mesh.font = Type.ROMAN
			mesh.text = numerals[i]
			mesh.depth = .111
			mesh.font_size = 46
			mesh.curve_step = 2.6
			var bounds := mesh.get_aabb()
			var rot := Basis(Z,-i*TAU/12.)
			var scale := Vector3(minf(1.96/bounds.size.x,1.16/bounds.size.y),1.16/bounds.size.y,1.)
			var basis := rot.scaled_local(scale)
			tool.append_from(mesh,0,Transform3D(basis,rot.y*4.84-basis*bounds.get_center()))
		b.palette.meshes.hours = tool.commit()
	b.part("hours",hub,Vector3.ONE,INK,"iron",face)

func _belfry() -> void:
	var p := Vector3(0,40,-22)
	if lod==0 and not b.palette.meshes.has("spandrel"):
		b.palette.meshes.spandrel = Belfry.spandrel()
		b.palette.meshes.clock_frieze = Belfry.frieze()
	b.box(p-Y*5.8,Vector3(15.4,30.,15.4),wall,"stock" if lod == 0 else "brick")
	b.box(p+Y*12.,Vector3(11.4,6.2,11.4),IRON,"iron")
	for h: float in [-9.,-7.7,7.8,9.1]:
		b.box(p+Y*h,Vector3(16.8,.74,16.8),SILVER,"stone")
	for s: float in BOTH:
		for z: float in BOTH:
			var corner := p+Vector3(7.47*s,0,7.47*z)
			b.box(corner-Y*4.4,Vector3(1.,30.,1.),SILVER,"stone")
			if lod == 0:
				# Bond alternating courses back into the corner piers.
				for k in range(-4,5):
					b.box(corner+Y*k*1.57,Vector3(1.17,.615,1.17),Color("938670"),"stone")
				for k: float in [-9.1,-7.7,7.8,9.1]:
					b.box(corner+Y*k,Vector3(2.1,.94,2.1),SILVER,"stone")
					b.box(corner+Y*(k+.38),Vector3(2.25,.193,2.25),Color("756c5d"),"stone")
				_drum(corner+Y*10.01,1.61,.91,IRON,"iron")
			_needle(corner+Y*10.6,1.97,5.9)
	_needle(p+Y*14.8,15.,11.)
	_drum(p+Y*14.42,16.,.68,GOLD)
	for i in 4:
		var face := Basis(Y,i*PI*.5)
		var hub := p+face.z*8.45
		var plate := face*Basis(X,PI*.5)
		if lod == 0:
			for q in 4:
				b.part("spandrel",p+face.z*7.88,Vector3.ONE,Color.WHITE,"brass",face*Basis(Z,q*PI*.5))
			for k: float in [-8.4,8.45]:
				b.part("clock_frieze",p+face.z*8.207+Y*k,Vector3.ONE,Color.WHITE,"iron",face)
			# Raised lip around the chapter ring, with recessed panel joints.
			b.part("dial",hub+face.z*.037,Vector3(13.81,.119,13.81),Color("89704b"),"brass",plate)
			for q in 12:
				var seam := face*Basis(Z,(q+.5)*PI/6.)
				b.part("box",hub+seam.y*7.064+face.z*.009,Vector3(.044,.361,.035),IRON,"iron",seam)
		b.part("dial",hub-face.z*.5,Vector3(14.56,1.,14.56),GOLD,"brass",plate)
		b.part("dial",hub+face.z*.075,Vector3(13.46,.15,13.46),INK,"iron",plate)
		b.part("dial",hub+face.z*.14,Vector3(12.44,.28,12.44),Color("c58b52"),"opal" if lod<2 else "glow",plate)
		if lod >= 2: continue
		_hour_marks(hub+face.z*.334,face)
		hub += face.z*.41
		for j in 60:
			var rotation := face*Basis(Z,j*PI/30.)
			var major := j%5 == 0
			b.part("box",hub+rotation.y*(5.88 if major else 5.95),
				Vector3(.185,.54,.18) if major else Vector3(.098,.33,.18),INK,"iron",rotation)
			if major and lod == 0:
				b.part("box",hub+rotation.y*4.04,Vector3(.42,.12,.17),INK,"iron",rotation)
				b.rod(hub+rotation.y*2.53,hub+rotation.y*3.97,.044,IRON,"iron")
				b.rod(hub+rotation.y*2.53,hub+face*_rad(PI*.5+(j+5)*PI/30.)*2.53,.054,INK,"iron")
				b.part("sphere",hub+rotation.y*6.96-face.z*.41,Vector3.ONE*.34,COPPER,"brass")
		for j in 3:
			var arm := Rotor.new()
			arm.position = hub+face.z*(.21+.22*j)+b.shift
			# Ten past ten at epoch. All four faces agree across sector rebuilds.
			var rate: float = -TAU / [43200.,3600.,60.][j]
			arm.speed = rate
			arm.basis = face*Basis(Z,rate*(36600.+Time.get_ticks_msec()*.001))
			var hand := Batch.new(b.palette)
			if lod == 0 and j<2:
				# A pierced lozenge on a tapered pointer, all using the same
				# cylinder stream and pivot as the running clock.
				var reach: float = [3.57,5.33][j]
				var width: float = [.147,.104][j]
				var tip := Y*reach
				var shoulder := tip-Y*(.71 if j==0 else .98)
				hand.rod(-Y*.92,shoulder-Y*.475,width,INK,"iron")
				hand.rod(-Y*.96,-Y*.64,width*1.54,INK,"iron")
				for s: float in BOTH:
					var knee := shoulder+X*s*width*1.96
					hand.rod(shoulder-Y*.525,knee,width*.68,INK,"iron")
					hand.rod(knee,tip,width*.68,INK,"iron")
			else:
				hand.rod(-Y*.84,Y*[3.5,5.33,5.78][j],[.26,.18,.074][j],flag if j == 2 else INK,"iron")
			arm.add_child(hand.finish())
			b.root.add_child(arm)
		b.rod(hub,hub+face.z*.91,.55,COPPER,"brass")
		if lod == 0:
			b.rod(hub+face.z*.889,hub+face.z*.982,.48,GOLD,"brass")
			b.rod(hub+face.z*.962,hub+face.z*1.094,.363,IRON,"iron")
			b.part("sphere",hub+face.z*1.092,Vector3(.452,.452,.274),GOLD,"brass",face)
		for j in range(-2,3):
			var foot := p+face.x*j*2.5+face.z*7.83
			b.part("box",foot-Y*14.,Vector3(1.52,8.8,.24),Color("846040"),"leaded",face)
			b.part("box",foot-Y*14.,Vector3(.21,9.,.47),IRON,"iron",face)
			b.part("box",foot+Y*11.7-face.z*2.,Vector3(1.38,3.65,.23),Color("9c774c"),"leaded",face)
	for s: float in BOTH:
		var q := p+Vector3(16.*s,-20.,0)
		b.box(q+Y*5.,Vector3(8.,11.,9.),wall,"brick")
		_drum(q+Y*10.32,10.36,.53,SILVER,"stone")
		if lod == 0:
			_drum(q+Y*9.974,9.97,.207,IRON,"iron")
			for j in 20:
				var support := Basis(Y,j*TAU/20.)
				b.part("box",q+Y*9.827+support.z*4.417,Vector3(.36,.528,1.17),SILVER,"stone",support)
		_needle(q+Y*10.6,10.4,14.7)
		_cog(q+Vector3(0,5.4,5.),3.85,28,.13*s)

func _stack(p: Vector3, r: float, h: float) -> void:
	_drum(p+Y*h*.5,2.*r,h,wall,"brick")
	_drum(p+Y*h,2.21*r,.78,INK,"iron")
	_drum(p+Y*(h+.41),1.85*r,.09,Color("fe712d"),"glow")
	if lod >= 2: return
	for j in 6: _drum(p+Y*(j+1)*h/6.,2.12*r,.24,COPPER)
	for j in 8:
		var q := p+Vector3(cos(PI*j/4.),0,sin(PI*j/4.))*r
		b.rod(q,q+Y*(h-2.),r*.081,IRON,"iron")
	if lod == 0:
		var vent := CPUParticles3D.new()
		vent.position = p+Y*(h+.67)+b.shift
		vent.amount = 34
		vent.lifetime = 6.
		vent.preprocess = 5.
		vent.initial_velocity_min = 1.8
		vent.initial_velocity_max = 2.3
		vent.direction = Vector3.UP
		vent.spread = 10.
		vent.gravity = Vector3(.94,.69,.08)
		vent.scale_amount_min = r*2.
		vent.scale_amount_max = r*4.8
		vent.scale_amount_curve = Curve.new()
		vent.scale_amount_curve.add_point(Vector2(0,.55))
		vent.scale_amount_curve.add_point(Vector2(1,1))
		vent.color_ramp = Gradient.new()
		vent.color_ramp.colors = [Color(.22,.21,.20,.59),Color(.48,.44,.41,.0)]
		if not b.palette.has("steam"):
			var fade := GradientTexture2D.new()
			fade.fill = GradientTexture2D.FILL_RADIAL
			fade.fill_from = Vector2(.5,.5)
			fade.fill_to = Vector2(.5,1.)
			fade.gradient = Gradient.new()
			fade.gradient.colors = [Color.WHITE,Color(1,1,1,0)]
			fade.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
			var smoke := StandardMaterial3D.new()
			smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smoke.vertex_color_use_as_albedo = true
			smoke.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			smoke.billboard_keep_scale = true
			smoke.albedo_texture = fade
			var quad := QuadMesh.new()
			quad.material = smoke
			b.palette.steam = quad
		vent.mesh = b.palette.steam
		vent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.root.add_child(vent)

func _foundry() -> void:
	for s: float in BOTH:
		var p := Vector3(12*s,20,-22.)
		_stack(p,4.2,44. if s < 0 else 36.)
		_stack(p+X*s*11.,2.77,24. if s < 0 else 32.)
		for h: float in [11.,20.,31.]:
			_drum(p+Y*h,11.3,.58,IRON,"iron")
			_drum(p+Y*(h+.41),10.3,.26,GOLD)
			b.box(p-X*s*6.+Y*h,Vector3(12.,.64,3.3),IRON,"iron")
			b.beam(p+Y*h,p-X*s*12.+Y*(h-9.),.9,1.,IRON,"iron")
		for j in 4:
			var q := p+Vector3((j-1.5)*1.51,0,4.44)
			b.rod(q,q+Y*(24.+j),.62,COPPER,"brass")
			b.rod(q+Y*(24.+j),q+Y*(24.+j)-Z*4.,.62,COPPER,"brass")
			for k in 4: _drum(q+Y*(k*7.+2.),1.41,.6,INK,"iron")
	_disc(Vector3(0,38,-18.),9.,9.,IRON,"iron")
	_disc(Vector3(0,38,-13.4),7.7,.66,Color("ca642a"),"glow")
	_cog(Vector3(0,38,-12.),9.5,32,-.23)
	for s: float in BOTH:
		_cog(Vector3(s*10.87,30.,-12.),4.76,16,.46,COPPER)
		b.rod(Vector3(0,38,-18),Vector3(s*10.87,30.,-12.),1.53,IRON,"iron")

func _dome(p: Vector3, r: float, h: float, c: Color) -> void:
	b.part("cupola",p,Vector3(2.*r,h,2.*r),c,"glass")
	_drum(p,r*2.09,.47,GOLD)
	if lod >= 2: return
	var ribs := 24 if r > 4. else 12
	for i in ribs:
		var arm := Vector3(cos(i*TAU/ribs),0,sin(i*TAU/ribs))
		var last := p+arm*r
		for j in range(1,10):
			var angle := PI*j/18.
			var q := p+arm*cos(angle)*r+Y*h*sin(angle)
			b.rod(last,q,.011*r+.038,GOLD if i%2 == 0 else IRON,"brass")
			last = q

func _winter_garden() -> void:
	var p := Vector3(0,34.,-19.)
	_drum(p-Y*7.,28.,15.,VERDIGRIS,"iron")
	for i in 24:
		var face := Basis(Y,i*PI/12.)
		var q := p+face.z*13.9
		b.part("box",q-Y*6.54,Vector3(2.85,11.85,.31),Color("63977f"),"leaded",face)
		b.rod(q-Y*13.+face.x*1.71,q+face.x*1.71,.28,SILVER,"stone")
		for s: float in BOTH:
			b.beam(q-Y*3.+face.x*1.71*s,q,.24,.24,GOLD,"brass")
	_dome(p,14.54,17.6,Color("476c65"))
	_drum(p+Y*18.,6.,4.7,VERDIGRIS,"iron")
	_dome(p+Y*20.,3.4,4.52,Color("4a756b"))
	_needle(p+Y*24.4,1.6,5.5)
	for s: float in BOTH:
		var q := Vector3(21.5*s,28,-22.)
		_drum(q-Y*4.,14.,8.,SILVER,"stone")
		_dome(q,7.45,10.,VERDIGRIS)
		_needle(q+Y*9.6,1.31,3.9)
		for j in 12:
			var face := Basis(Y,j*PI/6.+PI/12.)
			var u := q + face.z*6.81 - Y*3.9
			b.part("box",u,Vector3(2.63,6.47,.18),Color("66917b"),"leaded",face)
			b.part("box",u,Vector3(.13,6.47,.31),IRON,"iron",face)

func _observatory() -> void:
	var p := Vector3(0,46.,-19.)
	_drum(p-Y*19.,17.,14.,wall,"stone")
	_drum(p-Y*12.,19.,1.,GOLD)
	b.part("sphere",p,Vector3.ONE*12.8,Color("35566a"),"glass")
	for j in 4:
		var orientation := Basis(Y,.18+.54*j)*Basis(X,.32+.53*j)
		var radius := 9.+j*1.55
		for i in 48:
			var q := p+orientation*_rad(i*TAU/48.)*radius
			var v := p+orientation*_rad((i+1)*TAU/48.)*radius
			b.rod(q,v,.24,GOLD if j%2 else COPPER,"brass")
			if i%12 == 0: b.part("sphere",q,Vector3.ONE*1.61,LIGHT,"glow")
	for s: float in BOTH:
		var q := Vector3(s*20.,20.,-20.)
		b.box(q+Y*9.8,Vector3(7.,20.,7.),wall,"stone")
		for dx: float in BOTH:
			_window(q+X*dx*1.42+Z*3.5+Y*2.,1.62,14.,Color("7199ae"),"glass")
			_needle(q+X*dx*3.1+Z*3.1+Y*19.9,1.5,10.)
		b.beam(q+Y*17.,p+X*s*10.,.75,1.1,SILVER,"stone")
		_needle(q+Y*20.,8.9,20.)

func _aerodrome() -> void:
	# A mail dirigible secured to a lattice mooring mast by nose and tail lines.
	for side: float in BOTH:
		var foot := Vector3(side*23.,20.,-19.)
		var top := foot+Y*(36. if side > 0. else 17.)
		for i in 4:
			var dir := Basis(Y,PI*.5*i)*Vector3(3.6,0,3.6)
			b.beam(foot+dir,top+dir*.17,.49,.49,IRON,"iron")
			for k in 6:
				var q := foot.lerp(top,k/6.)
				var v := foot.lerp(top,(k+1)/6.)
				var a := q+dir*(1.-.83*k/6.)
				var u := v+dir.rotated(Y,PI*.5)*(1.-.83*(k+1)/6.)
				b.beam(a,u,.24,.24,COPPER,"brass")
				if i == 0: b.box(q,Vector3(7.8,.23,7.8)*(1.-.83*k/6.),IRON,"iron")
		_drum(top,4.1,.67,GOLD)
		_drum(top+Y*1.2,1.46,1.76,LIGHT,"glow")
		b.rod(top,Vector3(16.*side-4.,47.,-20.),.114,IRON,"iron")
	var p := Vector3(-4.,51.,-20.)
	b.part("sphere",p,Vector3(44.,16.2,16.2),Color("ae9b7c"),"base")
	for i in range(-6,7):
		var t := i*PI/14.
		var radius := 8.14*cos(t)
		var q := p+X*22.*sin(t)
		b.rod(q-X*.27,q+X*.27,radius,flag if i%2 == 0 else COPPER,"iron")
	for j in 12:
		var radial := Vector3(0,cos(j*TAU/12.),sin(j*TAU/12.))
		var last := p-X*22.
		for k in range(1,17):
			var q := p-X*22.*cos(k*PI/16.)+radial*8.22*sin(k*PI/16.)
			b.rod(last,q,.102,COPPER,"brass")
			last = q
	for j in 4:
		var rot := Basis(X,j*PI*.5)
		b.part("box",p-X*19.+rot.y*6.9,Vector3(5.1,6.6,.61),flag,"iron",rot*Basis(Z,.37))
	b.box(p-Y*10.2,Vector3(16.4,2.9,4.54),COPPER,"wood")
	b.box(p-Y*8.74,Vector3(17.,.42,4.9),IRON,"iron")
	for j in range(-5,6):
		b.box(p+Vector3(j*1.36,-10.1,2.29),Vector3(1.1,1.29,.19),LIGHT,"glow")
	for s: float in BOTH:
		for dx: float in BOTH:
			b.rod(p+Vector3(dx*7.,-10.,s*2.3),p+Vector3(dx*12.,-3.,s*6.),.12,IRON,"iron")

func _square(resume: Signal) -> void:
	if not b.palette.has("meridian"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("terminal_square.gdshader")
		preload("setts.gd").bind(mat,b.palette.get("deep_setts",true))
		mat.set_shader_parameter("aggregate",preload("res://assets/surfaces/asphalt_01_diff_1k.jpg"))
		mat.set_shader_parameter("scour",preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
		mat.set_shader_parameter("weather",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
		mat.set_shader_parameter("grain",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
		b.palette.meridian = mat
	_block(Vector3(0,.05,80.),Vector3(68.,.14,68.),IRON,"meridian")
	for s: float in BOTH:
		_block(Vector3(0,.05,22.8*s),Vector3(68.,.14,22.4),Color("837868"))
		var posts := [29.,51.,76.,104.] if city==0 else [29.,55.,79.,103.]
		for z: float in posts:
			var x := 9. if city==0 and z==76. else (11.5 if city==0 or z==29. else 14.8)
			_lamp(Vector3(s*x,.12,z),s,z == 76. or z == 79. or z == 29.)
		await _kiosk(Vector3(s*23.,.12,57.),"ROYAL   MAIL" if s > 0 else "RAIL   TICKETS",resume)
		if lod > 0: continue
		await _kiosk(Vector3(s*23.,.12,98.),"NEWS   AGENT" if s > 0 else "TEA   ROOM",resume)
		for z: float in [30.,50.,80.,105.]:
			for dx: float in [15.8,28.]:
				var seat := Vector3(s*dx,.12,z)
				_bench(seat)
				if dx==15.8 and ((s<0. and z==30.) or (s>0. and z==80.)):
					fittings.waiting(b,seat,1.,city,2 if s<0. else 3)
		for dz: float in [57.,75.,97.]:
			var p := Vector3(s*12.5,.12,dz)
			_runoff(p,s)
			for j in 5:
				var u := p+Z*j*1.8
				_drum(u+Y*.52,.14,1.04,IRON,"iron")
				b.part("sphere",u+Y*1.09,Vector3.ONE*.22,GOLD,"brass")
				if j == 0: continue
				for h: float in [.24,.93]:
					b.rod(u+Y*h,u+Y*h-Z*1.8,.047,IRON,"iron")
				for k in 7:
					var v := u-Z*(k+1)*.225
					b.rod(v+Y*.24,v+Y*.93,.022,COPPER,"brass")
			b.solid(p+Y*.51+Z*3.6,Vector3(.14,1.02,7.36))

# Flush drains follow the queue rails. Wind has swept a few punched
# tickets against the bars. Keep all the small fittings off the walk mesh.
func _runoff(p: Vector3, side: float) -> void:
	var drain := p-X*side*.64+Z*2.61
	var kit: Batch = b.detail(drain,23.)
	kit.box(drain+Y*.003,Vector3(.47,.008,1.03),Color("0d100f"),"iron")
	for s: float in BOTH:
		kit.box(drain+Y*.01+X*s*.214,Vector3(.043,.016,1.04),IRON,"iron")
		kit.box(drain+Y*.01+Z*s*.494,Vector3(.4,.016,.05),IRON,"iron")
		for k: float in [-.46,.0,.46]:
			kit.part("stud",drain+Y*.018+X*.214*s+Z*k,Vector3(.026,.011,.026),COPPER,"brass")
	for i in 16:
		kit.box(drain+Y*.009+Z*(i-7.5)*.06,Vector3(.395,.016,.031),IRON,"iron")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p)+city
	for i in rng.randi_range(1,4):
		var q := p-X*side*rng.randf_range(.11,.31)+Z*rng.randf_range(.1,4.)
		var a := rng.randf_range(-PI,PI)
		Prints.place(kit,q+Y*.003,Vector3(.112,.058,.004),Basis(Y,a)*Basis(X,-PI*.5),
			Prints.TICKETS[(city+i)%Prints.TICKETS.size()])

func _lamp(p: Vector3, s: float, banner: bool) -> void:
	_drum(p+Y*.48,.71,.96,IRON,"iron")
	_drum(p+Y*3.57,.22,5.82,IRON,"iron")
	b.solid(p+Y*2.2,Vector3(.53,4.4,.53))
	if lod > 0: return
	b.footprint(p,1.89,1.89,.68,1.,0.,Vector2(.71,.71))
	_drum(p+Y*.12,.86,.18,IRON,"iron")
	_drum(p+Y*.87,.8,.099,COPPER)
	_drum(p+Y*.31,.761,.088,COPPER)
	for j in 12:
		var q := p+Vector3(cos(j*PI/6.),0,sin(j*PI/6.))*.358
		b.rod(q+Y*.34,q+Y*.87,.033,COPPER,"brass")
	b.part("cone",p+Y*1.06,Vector3(.72,.39,.72),IRON,"iron")
	for h: float in [.14,.87,1.13,4.3,5.66,6.34]: _drum(p+Y*h,.41,.139,GOLD)
	for j in range(-1,2):
		var q := p+X*j*1.08+Y*(6.62-absf(j)*1.4)
		if j != 0:
			b.rod(q-Y*.45,p+Y*4.75,.061,IRON,"iron")
			b.rod(q-Y*.45,p+Y*3.67,.06,COPPER,"brass")
		_drum(q,.54,.95,LIGHT,"glow")
		_drum(q-Y*.45,.7,.13,COPPER)
		b.part("cone",q+Y*.67,Vector3(.98,.53,.98),IRON,"iron")
		b.part("sphere",q+Y*.99,Vector3.ONE*.19,GOLD,"brass")
		for i in 6:
			var d := Vector3(cos(i*PI/3.),0,sin(i*PI/3.))*.28
			b.rod(q+d-Y*.45,q+d+Y*.46,.026,IRON,"iron")
	_lamp_fittings(p)
	_gaslight(p+Y*4.85,11.6+float(hash(p)%38)*.1,13.)
	if not banner: return
	var centre := p+Vector3(s*1.37,2.63,0)
	b.rod(p+Y*4.21,p+Y*4.21+X*s*2.6,.069,GOLD,"brass")
	var motif := (2 if p.z<40. else 0) + (1 if s>0. else 0)
	var design := city*3+motif if motif<3 else 15+city
	b.part("pennant",centre,Vector3(1.78,3.1,1.),Color(flag,design/32.),"brocade")
	for dx: float in BOTH:
		for j in 3:
			var clip := centre+X*dx*(.14+j*.317)+Y*1.55
			b.rod(clip-Y*.037,clip+Y*.18,.047,COPPER,"brass")
			b.part("torus",clip+Y*.028,Vector3.ONE*.22,GOLD,"brass",Basis(Z,PI*.5))

func _lamp_fittings(p: Vector3) -> void:
	var kit: Batch = b.detail(p+Y*3.,31.)
	var hatch := p+Y*.6+Z*.384
	kit.box(hatch,Vector3(.293,.392,.081),COPPER,"brass")
	kit.box(hatch+Z*.043,Vector3(.257,.356,.03),VERDIGRIS,"enamel")
	kit.box(hatch+Z*.059+Y*.072,Vector3(.211,.101,.009),INK,"enamel")
	preload("instruments.gd").print_mark(kit,hatch+Z*.06378+Y*.072,Z,Y,"GAS",.152,.077,GOLD)
	for side: float in BOTH:
		var hinge := hatch-X*.135+Y*.121*side+Z*.063
		kit.rod(hinge-Y*.036,hinge+Y*.036,.015,GOLD,"brass")
		for end: float in BOTH:
			kit.part("stud",hatch+X*.1*side+Y*.145*end+Z*.06,Vector3.ONE*.022,GOLD,"brass")
	var valve := hatch-Y*.066+Z*.078
	kit.rod(valve-Z*.025,valve+Z*.022,.019,GOLD,"brass")
	kit.part("torus",valve+Z*.022,Vector3.ONE*.103,COPPER,"brass",Basis(X,PI*.5))
	for i in 3:
		var v := X.rotated(Z,i*TAU/3.)*.043
		kit.rod(valve+Z*.022,valve+Z*.022+v,.006,GOLD,"brass")
	for j in range(-1,2):
		var q := p+X*j*1.08+Y*(6.62-absf(j)*1.4)
		for h: float in [-.394,.296,.431]:
			kit.part("cylinder",q+Y*h,Vector3(.591,.035,.591),COPPER,"brass")
		kit.part("cylinder",q+Y*.423,Vector3(.98,.042,.98),COPPER,"brass")
		for i in 6:
			var d := X.rotated(Y,i*TAU/6.)
			kit.rod(q+Y*.44+d*.478,q+Y*.94,.016,COPPER,"brass")
			kit.rod(q+Y*.31+d*.274,q+Y*.422+d*.417,.018,IRON,"iron")
		if j==0: continue
		var hub := p+X*j*.54+Y*4.476
		kit.part("torus",hub,Vector3.ONE*.386,COPPER,"brass",Basis(X,PI*.5))
		kit.rod(hub-X*.17,hub+X*.17,.018,GOLD,"brass")
		kit.rod(hub-Y*.259,hub+Y*.284,.018,GOLD,"brass")
		kit.part("stud",hub,Vector3.ONE*.106,GOLD,"brass")

func _bench(p: Vector3, facing := 1.) -> void:
	var front := Z*facing
	var turn := Basis(Y,0. if facing>0. else PI)
	var detail: Batch = b.detail(p,14.)
	if not b.palette.meshes.has("trestle"):
		b.palette.meshes.trestle = Joinery.trestle()
		b.palette.meshes.armrest = Joinery.grip()
		b.palette.meshes.ferrule = Joinery.ferrule()
		b.palette.meshes.seat_badge = Joinery.seat_badge()
		b.palette.meshes.bench_far = Joinery.distant_bench()
	detail.distant(b.palette.meshes.bench_far,turn,Color.WHITE,"wood")
	b.footprint(p,4.15,1.37,.34,.53)
	for s: float in BOTH:
		var foot := p+X*s*1.34
		b.footprint(foot,.53,1.06,.23,.58)
		detail.part("trestle",foot,Vector3.ONE,Color("34403c"),"iron",turn)
		var grip := foot+Y*.73-front*.066
		detail.part("armrest",grip,Vector3.ONE,Color("965837"),"wood",turn*Basis(X,PI*.5),Batch.Wear.HAND)
		for t: float in BOTH:
			var collar := grip+front*(.259 if t>0. else -.247)
			detail.part("ferrule",collar,Vector3.ONE,GOLD,"brass",turn*Basis(X,PI*.5*t),Batch.Wear.HAND)
		for t: float in BOTH:
			# Match the two splayed iron shoes in Joinery.trestle.
			b.footprint(foot+front*(t*.29),.29,.31,.78,.06,0.,Vector2(.132,.143))
			var stud := foot+Y*.04+front*t*.318
			detail.part("shaft",stud,Vector3(.043,.027,.043),SILVER,"iron")
	var index := posmod(roundi(p.x+p.z)+city,4)
	var stains := [Color("7b4b31"),Color("844e31"),Color("895639"),Color("724630")]
	var rake := turn*Basis(X,-.178)
	for j in 4:
		var k := (j+index)%4
		var plank := p+Y*.51+front*(j-1.5)*.174
		var back := p+Y*(.67+j*.142)-front*(.31+j*.026)
		Joinery.board(detail,"seat",plank,Vector3(3.24,.074,.15),turn,stains[k],k,Batch.Wear.SEAT)
		var repaired := j==1 and index!=1
		Joinery.board(detail,"crest" if j==3 else "back",back,Vector3(3.24,.125,.065),rake,stains[3-k],3-k,
			Batch.Wear.MENDED if repaired else Batch.Wear.RAIL)
		if j==3:
			detail.part("seat_badge",back+rake.y*.024+rake.z*.032,Vector3.ONE,GOLD,"brass",rake)
		if repaired:
			var patch := back-rake.x*1.496+rake.z*.034
			detail.part("formed",patch,Vector3(.049,.099,.007),Color("716755"),"iron",rake*Basis(Z,-.064))
			for t: float in BOTH:
				var pin := patch+rake.y*.032*t
				detail.rod(pin,pin+rake.z*.007,.008,COPPER,"brass")
				detail.part("box",pin+rake.z*.007,Vector3(.012,.0015,.001),INK,"iron",rake*Basis(Z,t*.88))
		for s: float in BOTH:
			for flat: bool in [false,true]:
				var axis := Y if flat else rake.z
				var bolt := (plank+Y*.037 if flat else back+axis*.033)+X*1.34*s
				detail.rod(bolt-axis*.004,bolt+axis*.001,.018,IRON,"iron")
				detail.rod(bolt,bolt+axis*.005,.0125,SILVER,"brass")
				detail.part("box",bolt+axis*.005,Vector3(.018,.002,.0019),INK,"iron",
					Basis(axis,s*1.43+j*2.4)*(Basis.IDENTITY if flat else rake*Basis(X,PI*.5)))
	b.solid(p+Y*.56-front*.04,Vector3(3.24,1.12,.74))

func _kiosk(p: Vector3, title: String, resume: Signal) -> void:
	var front := 1. if p.z<80. else -1.
	if lod>0:
		_block(p+Y*2.,Vector3(6.4,4.,4.6),roof,"wood")
	else:
		b.footprint(p,8.4,6.4,.65,.23)
		# Recess the service window into the existing solid kiosk footprint.
		b.solid(p+Y*2.,Vector3(6.4,4.,4.6))
		b.box(p+Y*2.-Z*front*.6,Vector3(6.4,4.,3.4),roof,"wood")
		var face := p+Z*front*1.7
		for s: float in BOTH:
			b.box(face+Y*2.+X*s*2.43,Vector3(1.54,4.,1.2),roof,"wood")
		b.box(face+Y*.495,Vector3(3.32,.99,1.2),roof,"wood")
		b.box(face+Y*3.45,Vector3(3.32,1.1,1.2),roof,"wood")
		Joinery.board(b,"oak",face+Y*1.07+Z*front*.153,Vector3(6.4,.16,1.522),
			Basis(Y,0. if front>0. else PI),Color("74492e"),posmod(int(p.x)+city,3),Batch.Wear.COUNTER)
		if not resume.is_null(): await resume
		await fittings.kiosk(b,p,front,title,city,resume)
		if not resume.is_null(): await resume
	b.box(p+Y*4.12,Vector3(7.2,.4,5.48),IRON,"iron")
	_dome(p+Y*4.34,2.26,1.47,roof)
	_needle(p+Y*5.8,.49,.99)
	if lod > 0: return
	for s: float in BOTH:
		var q := p+Z*s*2.33
		if s==front:
			for dx: float in BOTH:
				b.box(q+X*dx*2.245+Y*2.07,Vector3(1.13,1.94,.12),Color("956946"),"leaded")
		else:
			b.box(q+Y*2.07,Vector3(5.62,1.94,.12),Color("956946"),"leaded")
			b.box(q+Y*1.07,Vector3(6.4,.16,.57),COPPER,"wood")
		for dx: float in BOTH:
			var side := p+X*dx*3.22
			b.box(side+Y*2.07+Z*s*1.03,Vector3(.12,1.94,1.81),Color("776351"),"leaded")
			for j in 4:
				b.box(side+Y*2.07+Z*s*(.16+.57*j),Vector3(.16,2.1,.079),GOLD,"brass")
			b.box(side+Y*1.07+Z*s*1.06,Vector3(.29,.14,2.1),COPPER,"wood")
		b.box(q+Y*3.54,Vector3(6.22,.78,.19),flag,"iron")
		var fascia := q+Y*3.54+Z*s*.095
		var trim := Basis(Y,PI if s<0. else 0.)
		Type.border(b,fascia,trim,6.22,.78)
		var face := Type.TITLE if title in ["RAIL   TICKETS","NEWS   AGENT"] else Type.BOOK
		Type.cast(b,fascia,trim,title,face,5.58,.418,.027)
		for j in range(-5,6):
			var u := q+X*j*.56
			if s!=front or absi(j)>=3:
				b.box(u+Y*2.08,Vector3(.084,1.98,.17),IRON,"iron")
			b.box(u+Y*.53,Vector3(.059,.88,.11),GOLD,"brass")
		for dx: float in BOTH:
			_drum(q+X*dx*3.06+Y*1.58,.19,3.16,GOLD)
			b.box(q+Y*(3.54+dx*.386),Vector3(6.42,.069,.24),GOLD,"brass")
