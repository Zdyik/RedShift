extends RefCounted
## Railway company buildings share a train shed and a passenger hall. Their
## north elevations carry each city's principal industry above the roofline.
const Batch = preload("batch.gd")
const Gas = preload("gas_pool.gd")
const Drive = preload("mill_drive.gd")
const Plant = preload("boiler_plant.gd")
const Type = preload("rail_type.gd")
const Belfry = preload("belfry.gd")
const Foundry = preload("foundry_stock.gd")
const Joinery = preload("joinery.gd")
const Atlas = preload("atlas.gd")
const Prints = preload("ticket_prints.gd")
const Platform = preload("platform_jobs.gd")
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
		glass.set_shader_parameter("grisaille",preload("prints/br_grisaille.png"))
		preload("res://scripts/finish_detail.gd").bind(glass)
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
		preload("res://scripts/finish_detail.gd").bind(enamel)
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
	preload("terminal_ends.gd").build(b,city,lod)
	preload("portal_works.gd").build(b,city,lod)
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

func _gaslight(p: Vector3, power: float, radius: float, arm := 0.,line:=-1) -> void:
	if lod != 0: return
	var lamp := Gas.Burner.new()
	if line<0:lamp.add_to_group(preload("res://scripts/surface_bounce.gd").SOURCE)
	lamp.light_color = Color("ffb978")
	# The gate lanterns light the soffit. Let the upper recesses fall
	# into shadow, while preserving the boarding and platform lights.
	var gate := p.z>19. and p.z<30.
	var square := p.z>=29. and p.y<9.
	lamp.light_energy = power*(.48 if gate else (.74 if square else .86))
	lamp.light_size = clampf(radius*.013,.068,.17)
	lamp.light_specular = .33
	lamp.omni_range = radius*(.76 if gate else (.83 if square else 1.))
	lamp.light_volumetric_fog_energy = 1.24 if gate else .65
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 74.
	lamp.distance_fade_length = 36.
	lamp.position = p+b.shift
	var shade:SpotLight3D
	if arm != 0.:
		# Light through the outer lens falls across the queue rail.
		# Keep the inner lamp as the broad fill for the three burners.
		lamp.light_energy = power*.71
		lamp.light_specular = .68
		lamp.light_volumetric_fog_energy = .43
		lamp.omni_range = radius*1.78
		lamp.omni_attenuation = 1.32
		shade=Gas.downlight(b,p+X*arm*1.12-Y*.63,lamp.light_color,power*.96)
		if shade:lamp.light_energy=power*.56
	if line<0:b.root.add_child(lamp)
	else:Gas.install(b,lamp,line,shade)

func _needle(p: Vector3, dia: float, h: float) -> void:
	if dia>=5.:
		Belfry.tower(b,p,dia,h,roof)
	else:
		Belfry.pinnacle(b,p,dia,h)

func _rad(t: float) -> Vector3:
	return X*cos(t) + Y*sin(t)

# Circular archivolts, clock rims, and bands of cast iron in the front plane.
func _arc(p: Vector3, r: float, w: float, d: float, c: Color, finish: String, full := false) -> void:
	# Keep each reveal tangent and each portal keystone at the same
	# position as the sector changes level. Large arches are landmarks.
	var n := 18 if r > 2.5 else 9
	var step := PI/n
	for i in (2*n if full else n):
		var t := (i+.5)*step
		b.part("box",p+_rad(t)*r,Vector3(w,2.*tan(step*.5)*(r+w*.5),d),c,finish,Basis(Z,t))

func _shed() -> void:
	for side: float in BOTH:
		_block(Vector3(0,.1,side*8),Vector3(67,.2,7.2),Color("756960"),"flags")
		if lod == 0:
			b.box(Vector3(0,.206,side*4.78),Vector3(67,.015,.31),SILVER,"stone")
			# Two boards each way mark the boarding groups, leaving the
			# transfer throat and the yard crane visible from the other side.
			for i in [-28,-7,7,28]:
				var u := Vector3(i,0,side*8)
				b.box(u+Y*5.6,Vector3(4,.82,.13),INK,"iron")
				var face := u+Vector3(0,5.6,.065)
				Type.border(b,face,Basis.IDENTITY,4.,.82)
				Type.cast(b,face,Basis.IDENTITY,"PLATFORM   %s" % ("I" if side>0 else "II"),
					Type.ROMAN,3.38,.414,.039)
				Type.gas_rail(b,face,Basis.IDENTITY,4.,.82,side)
				for s: float in BOTH:
					b.rod(u+X*s*1.6+Y*5.9,u+X*s*1.6+Y*13.4,.04,IRON,"iron")
	var bays := 12
	var span := 67.2/bays
	preload("shed_works.gd").build(b,lod,roof)
	for i in bays+1:
		var x := i*span-33.6
		for side: float in BOTH:
			var p := Vector3(x,0,11.2*side)
			if is_zero_approx(x):
				# Transfer the centre truss to its neighbours over the passenger aisle.
				b.box(p+Y*8.23,Vector3(2.*span,.52,.52),IRON,"iron")
				continue
			_drum(p+Y*4.2,.49,8.4,IRON,"iron")
			b.solid(p+Y*4.2,Vector3(.54,8.4,.54))
			if lod <= 1:
				for h: float in [.42,1.45,6.75,8.14]: _drum(p+Y*h,.76,.24,GOLD)
		if lod <= 1:
			b.box(Vector3(x,8.45,0),Vector3(.19,.25,22.5),IRON,"iron")
			for j in 7:
				var t := (j+1)*PI/8.
				var p := Vector3(x,8.5,cos(t)*9.8)
				b.rod(p,p+Y*sin(t)*7.4,.045,GOLD,"brass")
			_drum(Vector3(x,7.7,0),.61,.96,LIGHT,"glow")
			_drum(Vector3(x,8.19,0),.94,.2,COPPER)
			if lod==0:
				b.part("turned",Vector3(x,7.253,0),Vector3(.677,.071,.677),GOLD,"brass")
				b.part("turned",Vector3(x,7.938,0),Vector3(.629,.026,.629),COPPER,"brass")
				for j in 4:
					var d := X.rotated(Y,j*PI*.5)*.309
					b.rod(Vector3(x,7.245,0)+d,Vector3(x,8.109,0)+d,.016,IRON,"iron")
			if i%3 == 0: _gaslight(Vector3(x,7.48,0),11.2,13.)

func _window(p: Vector3, w: float, h: float, tint: Color, panel := -1) -> void:
	var top := p+Y*h
	# Pin the head to the same 40-sided drum used up close. Letting
	# Batch choose by physics tier changed this into an octagon on zoom.
	# The square lower light carries the painting, the fanlight above
	# keeps its old quarry glass. Both share one instanced material.
	var insert := Color(tint,(panel+.5)*.25) if panel>=0 else tint
	b.box(p+Y*h*.5,Vector3(w,h,.16),insert,"leaded")
	b.part("pipe",top,Vector3(w,.14,w),tint,"leaded",Basis(X,PI*.5))
	_arc(top+Z*.06,w*.54,.12,.27,SILVER,"stone")
	for s: float in BOTH:
		b.box(p+X*s*w*.54+Y*h*.5,Vector3(.14,h,.26),SILVER,"stone")
	b.box(top+Z*.09,Vector3(w,.09,.09),IRON,"iron")
	b.box(p+Z*.07,Vector3(w+.5,.16,.38),SILVER,"stone")
	if lod > 0: return
	_arc(top+Z*.12,w*.42,.066,.054,IRON,"iron")
	b.box(top+Y*w*.55+Z*.13,Vector3(.33,.42,.33),SILVER,"stone")
	for s: float in BOTH:
		for m: float in [.16,.33]:
			b.box(p+X*s*w*m+Y*h*.5+Z*.09,Vector3(.067,h,.08),IRON,"iron")
		for t: float in [.49,.98]:
			b.rod(top+Z*.09,top+Z*.09+_rad(PI*.5+t*s)*w*.5,.04,IRON,"iron")
		b.box(p+Y*h*.83+X*s*w*.54,Vector3(.31,.24,.44),SILVER,"stone")
	b.box(top-Y*h*(.25 if panel>=0 else .48)+Z*.09,Vector3(w,.068,.09),IRON,"iron")
	b.rod(top+Z*.09,top+Z*.09+Y*w*.5,.04,IRON,"iron")

func _hall() -> void:
	Belfry.wings(b,city,roof)
	_block(Vector3(0,9,-22.2),Vector3(59,18,16),wall,"brick")
	b.box(Vector3(0,18,-22.2),Vector3(60,1.1,16.8),SILVER,"stone")
	b.box(Vector3(0,19.4,-22.2),Vector3(59,2,16),roof,"slate")
	for i in range(-6,7):
		var staffed:bool=i in Platform.OPEN[city]
		var upper:bool=(i+1) in Platform.OPEN[city] and i%2==0
		_window(Vector3(i*4.5,.74,-14.13),2.8,4.1,Platform.GLOW[city] if staffed else Color("39474a"))
		_window(Vector3(i*4.5,8,-14.13),2.8,6.4,Color("886342") if upper else Color("516669"))
		_window(Vector3(i*4.5,1.,-30.27),2.5,5.,Color("57636d"))
		_window(Vector3(i*4.5,9.,-30.27),2.5,5.,Color("57636d"))
	for s: float in BOTH:
		var p := X*20.7*s + Z*17.4
		_block(p+Y*7.5,Vector3(17.4,15,11),wall,"brick")
		b.box(p+Y*16.1,Vector3(17.6,2.5,10.95),roof,"slate")
		for h: float in [.75,7.9,14.91]:
			b.box(p+Y*h,Vector3(17.9,.46,11.56),SILVER,"stone")
		for j in 4:
			var q := p+X*s*(j-1.5)*3.34+Z*5.57
			var motif := posmod(city+(0 if s<0 else 3),4) if j==1 else -1
			_window(q+Y*1.1,2.12,4.48,Color("9e714a") if (j*int(s)+city)%3 else Color("414c4c"),motif)
			_window(q+Y*8.74,2.12,3.77,Color("374647") if city == 2 or j%3 != 1 else Color("976942"))
			b.box(q+Y*7.45+X*s*1.65,Vector3(.4,14.7,.48),SILVER,"stone")
			b.box(q+Y*14.45+Z*.24,Vector3(1.95,.28,.47),COPPER,"brass")
		for x: float in [11.82,29.3]:
			var u := Vector3(x*s,0,20.)
			var h := 18.8 if x < 15 else 20.9
			_block(u+Y*h*.5,Vector3(4.9,h,7.8),wall,"brick")
			for belt: float in [.45,h-.16,h-5.88,7.9]:
				b.box(u+Y*belt,Vector3(5.3,.48,8.1),SILVER,"stone")
			var herald := posmod(city+(1 if s<0 else 2),4) if x<15 else -1
			_window(u+Y*2.1+Z*3.98,2.2,4.,Color("507076"),herald)
			_window(u+Y*(h-5.2)+Z*3.98,2.2,3.,Color("a87c50"))
			if lod <= 1:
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
			for dx:float in BOTH:
				_needle(u+Vector3(dx*2.245,h,3.872),.926,3.99 if x<15. else 5.416)
			u += Y*h
			if city in [1,2]:
				_drum(u+Y*1.18,4.72,2.4,roof,"slate")
				_drum(u+Y*2.32,5.,.38,GOLD)
			else:
				Belfry.corner_base(b,u)
			if city == 2:
				_dome(u+Y*2.34,2.6,4.,VERDIGRIS)
				_needle(u+Y*6.1,1.2,2.3)
			elif city == 1:
				Plant.new().stack(b,lod,wall,u+Y*2.32,1.87,7. if x < 15 else 14.)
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
		var bays:Array=Platform.BOARDS[city]
		for bay in bays.size():
			var x:float=bays[bay]
			var p := Vector3(s*x,0,10.91)
			b.box(p+Y*3.55,Vector3(3.71,4.96,.27),SILVER,"stone")
			b.box(p+Y*3.55-Z*.14,Vector3(3.33,4.7,.11),flag,"iron")
			var design:int=Platform.ART[city][(bay+(1 if s<0. else 0))%4]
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
		for z:float in [-9.65,9.65]:
			var bank:=(0 if z<0. else 2)+(0 if s>0. else 1)
			var hold:int=Platform.HOLD[city][bank]
			var bay_plan:Array=Platform.SEATS[city][bank]
			for slot:int in bay_plan:
				var seat:=Vector3(Platform.BAYS[slot]*s,.2,signf(z)*9.93)
				_bench(seat,-signf(z))
				if slot==bay_plan[0] and bank in [0,3]:
					fittings.waiting(b,seat,-signf(z),city,1 if bank==0 else 0)
			var p:=Vector3(Platform.BAYS[hold]*s,.2,z)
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
	Platform.new().build(b,city)

func _portal() -> void:
	var spring := Vector3(0,8.,21.)
	_arc(spring,9.83,1.25,4.,wall,"brick")
	_arc(spring+Z*2.04,9.29,.44,.55,SILVER,"stone")
	var signboard := spring + Z*2.28
	b.box(signboard,Vector3(19.,2.12,.64),INK,"iron")
	for s: float in BOTH:
		b.box(signboard+Y*s*1.04,Vector3(19.15,.15,.82),GOLD,"brass")
		var p := Vector3(s*9.18,0,23.18)
		_drum(p+Y*3.92,.64,7.85,IRON,"iron")
		b.solid(p+Y*3.92,Vector3(.73,7.85,.73))
		for h: float in [.42,1.15,6.44,6.97]: _drum(p+Y*h,1.07,.37,GOLD)
	var face := signboard+Z*.32
	Type.cast(b,face,Basis.IDENTITY," ".join(Atlas.NAMES[city].to_upper().split("")),
		Type.TITLE,15.75,1.218,.086,Type.OLD_GOLD)
	if lod==0:
		Type.border(b,face,Basis.IDENTITY,19.,2.12)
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
			# Recess the small flames in their tarnished mounting cups.
			var lamp_tip := spring+Z*2.4+axis*8.02
			if i%3==0:
				b.part("sphere",lamp_tip,Vector3.ONE*.172,LIGHT,"glow")
			else:
				b.part("sphere",lamp_tip,Vector3.ONE*.168,COPPER,"brass")
	var hub := spring+Vector3(0,3.96,3.07)
	Drive.new().train(b,hub,lod)
	if lod==0:
		var lantern := hub+Vector3(0,3.19,1.18)
		_shop_lamp(lantern,1.08,6.6,8.9)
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
	# Raise the four dials and bell gallery together. Preserve the foundation
	# and shaft sill, and leave both lateral wheel houses on the hall roof.
	var p := Vector3(0,45,-22)
	if not b.palette.meshes.has("spandrel"):
		b.palette.meshes.spandrel = Belfry.spandrel()
		b.palette.meshes.clock_frieze = Belfry.frieze()
	b.box(p-Y*8.3,Vector3(15.4,35.,15.4),wall,"stock" if lod == 0 else "brick")
	b.box(p+Y*12.,Vector3(11.4,6.2,11.4),IRON,"iron")
	for h: float in [-9.,-7.7,7.8,9.1]:
		b.box(p+Y*h,Vector3(16.8,.74,16.8),SILVER,"stone")
	for s: float in BOTH:
		for z: float in BOTH:
			var corner := p+Vector3(7.47*s,0,7.47*z)
			b.box(corner-Y*6.9,Vector3(1.,35.,1.),SILVER,"stone")
			if lod == 0:
				# Bond alternating courses back into the corner piers.
				for k in range(-4,5):
					b.box(corner+Y*k*1.57,Vector3(1.17,.615,1.17),Color("938670"),"stone")
				for k: float in [-9.1,-7.7,7.8,9.1]:
					b.box(corner+Y*k,Vector3(2.1,.94,2.1),SILVER,"stone")
					b.box(corner+Y*(k+.38),Vector3(2.25,.193,2.25),Color("756c5d"),"stone")
				_drum(corner+Y*10.01,1.61,.91,IRON,"iron")
			Belfry.buttress(b,corner,Vector3(s,0,z))
			Belfry.lookout(b,corner,Vector3(s,0,z),lod)
	_needle(p+Y*14.8,15.,11.)
	b.box(p+Y*14.469,Vector3(15.62,.41,15.62),Color("49483d"),"iron")
	for i in 4:
		var face := Basis(Y,i*PI*.5)
		Belfry.gallery(b,p,face)
		var hub := p+face.z*8.45
		var plate := face*Basis(X,PI*.5)
		for q in 4:
			b.part("spandrel",p+face.z*7.88,Vector3.ONE,Color.WHITE,"brass",face*Basis(Z,q*PI*.5))
		for k: float in [-8.4,8.45]:
			b.part("clock_frieze",p+face.z*8.207+Y*k,Vector3.ONE,Color.WHITE,"iron",face)
		if lod == 0:
			# Raised lip around the chapter ring, with recessed panel joints.
			b.part("dial",hub+face.z*.037,Vector3(13.81,.119,13.81),Color("89704b"),"brass",plate)
			for q in 12:
				var seam := face*Basis(Z,(q+.5)*PI/6.)
				b.part("box",hub+seam.y*7.064+face.z*.009,Vector3(.044,.361,.035),IRON,"iron",seam)
		b.part("dial",hub-face.z*.5,Vector3(14.56,1.,14.56),GOLD,"brass",plate)
		b.part("dial",hub+face.z*.075,Vector3(13.46,.15,13.46),INK,"iron",plate)
		b.part("dial",hub+face.z*.14,Vector3(12.44,.28,12.44),Color("c58b52"),"opal",plate)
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
			arm.basis = face*Basis(Z,rate*(36600.+float(b.palette.get("timetable_seconds",0.))))
			var hand := Batch.new(b.palette)
			if j<2:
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
			b.part("box",foot-Y*16.5,Vector3(1.52,13.8,.24),Color("846040"),"leaded",face)
			b.part("box",foot-Y*16.5,Vector3(.21,14.,.47),IRON,"iron",face)
			Belfry.reveal(b,foot-Y*23.4,face,lod)
			b.part("box",foot+Y*11.7-face.z*2.,Vector3(1.38,3.65,.23),Color("9c774c"),"leaded",face)
	for s: float in BOTH:
		var q := Vector3(16.*s,20.,p.z)
		b.box(q+Y*5.,Vector3(8.,11.,9.),wall,"brick")
		_drum(q+Y*10.32,10.36,.53,SILVER,"stone")
		if lod == 0:
			_drum(q+Y*9.974,9.97,.207,IRON,"iron")
			for j in 20:
				var support := Basis(Y,j*TAU/20.)
				b.part("box",q+Y*9.827+support.z*4.417,Vector3(.36,.528,1.17),SILVER,"stone",support)
		_needle(q+Y*10.6,10.4,14.7)
		var centre := q+Vector3(0,5.4,5.23)
		Drive.new().engine(b,centre,lod,s)
		if lod==0:
			_shop_lamp(centre+Vector3(2.49*s,-3.28,1.47),1.28,8.6,8.7)

func _shop_lamp(p: Vector3, size: float, power: float, reach: float, depth := 2.62) -> void:
	Foundry.install(b.palette)
	var fit := Vector3.ONE*size
	var post := p-Y*.49*size
	b.globe(p,Vector3(.45,.794,.45)*size,LIGHT,b.gas_line(p),true)
	b.part("gas_shade",p,fit,IRON,"iron")
	b.part("gas_copper",p,fit,COPPER,"brass")
	b.part("gas_cage",p,fit,IRON,"iron")
	b.rod(post,post+Y*.19,.146*size,COPPER,"brass")
	b.rod(post,post-Z*depth,.08*size,IRON,"iron")
	b.rod(post-Z*.16,post-Z*depth+Y*.69,.046*size,GOLD,"brass")
	_gaslight(p+Z*.15*size,power,reach,0.,b.gas_line(p))

func _foundry() -> void:
	Plant.new().build(b,lod,wall)
	Drive.new().train(b,Vector3(0,38,-12.),lod,true)
	if lod==0:
		for dir: float in BOTH:
			_shop_lamp(Vector3(dir*6.58,26.37,-10.44),1.4,10.8,11.7,3.96)
		_gaslight(Vector3(0,40,-13.74),11.6,12.)

func _dome(p: Vector3, r: float, h: float, c: Color) -> void:
	b.part("cupola",p,Vector3(2.*r,h,2.*r),c,"glass")
	_drum(p,r*2.09,.47,GOLD)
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
			_window(q+X*dx*1.42+Z*3.5+Y*2.,1.62,14.,Color("7199ae"))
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
		# Stone-and-iron edges to the public square. The carriage stops
		# and lateral entries have a full opening, clear of the cab doors.
		if lod<2:
			var west:=s<0.
			var gaps:=[Vector2(48.,60.),Vector2(72.,92.),Vector2(98.,111.)] if west else [Vector2(48.,67.),Vector2(72.,81.),Vector2(94.,111.)]
			for span:Vector2 in gaps:
				preload("road_iron.gd").run(b,Vector3(s*31.32,.12,span.x),Vector3(s*31.32,.12,span.y),lod,city+int(span.x))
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
			preload("wrought.gd").queue(b,p)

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
	_leaf_drift(kit,drain,side,rng)

# One instanced blade for the loose litter nearest the eye. The foot of the
# stalk and the middle of the blade touch the paving; its two edges curl up.
static func _fallen_leaf() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var widths:=PackedFloat32Array([.001,.0014,.019,.029,.032,.03,.024,.017,.009,.001])
	for i in widths.size():
		var v:=i/9.
		var width:=widths[i]
		for j in 5:
			var u:=(j-2)*.5
			var x:=width*u*(1.+.123*sin(4.1*i+u))+.007*sin(PI*v)
			var curl:=.43+.28*sin(PI*v*2.3+u)
			var y:=u*u*width*curl+.019*pow(v,6.)+.0014*absf(sin(8.*v))
			st.set_normal(Vector3(-2.*u*curl,1.,-.76*pow(v,5.)).normalized())
			st.set_uv(Vector2(u,v))
			st.set_uv2(Vector2(3.,0.))
			st.add_vertex(Vector3(x,y,(v-.5)*.137))
			if i>0 and j>0:
				var k:=i*5+j
				for index in [k-6,k-5,k-1,k-1,k-5,k]:st.add_index(index)
	return st.commit()

static func _leaf_drift(kit:Batch, drain:Vector3, side:float, rng:RandomNumberGenerator) -> void:
	if not kit.palette.meshes.has("fallen_leaf"):
		kit.palette.meshes.fallen_leaf=_fallen_leaf()
	var colours:=[Color("a7682b"),Color("644126"),Color("9f4d17"),Color("885332"),
		Color("977331"),Color("643725"),Color("685b29"),Color("bb893c")]
	var drift_z:=rng.randf_range(-.38,.39)
	for i in 54:
		var angle:=rng.randf_range(-PI,PI)
		var pos:=drain
		var lift:=.0023
		if i<13:
			# Wet leaf tips bridge the slots and curl over the end of the rim.
			pos.x+=side*rng.randf_range(.064,.223)
			pos.z+=clampf(drift_z+.16*sin(i*2.4)+rng.randf_range(-.08,.08),-.45,.45)
			lift=.0188+rng.randf_range(0.,.003)
			angle*=.34
		elif i<31:
			pos.x+=side*rng.randf_range(.254,.473)
			pos.z+=drift_z+rng.randf_range(-.38,.34)
		elif i<46:
			var radius:=rng.randf_range(.09,.23)
			pos.x+=side*(.64+cos(angle)*radius)
			pos.z+=(-.81 if i%2 else .99)+sin(angle)*radius
			angle+=rng.randf_range(-1.,1.)
		else:
			pos.x+=side*rng.randf_range(-.24,.29)
			pos.z+=(-1. if i%2 else 1.)*rng.randf_range(.56,.94)
		var size:=rng.randf_range(.61,1.27)
		var shape:=Vector3(rng.randf_range(.71,1.34),rng.randf_range(.29,1.61),1.)*size
		var colour:Color=colours[rng.randi_range(0,colours.size()-1)]
		if i<13:
			shape.y*=.72
			colour=colour.darkened(.22)
		else:
			kit.footprint(pos,.121*shape.x,.197*shape.z,.37,.96,angle)
		kit.part("fallen_leaf",pos+Y*lift,shape,colour,"cloth",Basis(Y,angle))

func _lamp(p: Vector3, s: float, banner: bool) -> void:
	_drum(p+Y*.48,.71,.96,IRON,"iron")
	_drum(p+Y*3.57,.22,5.82,IRON,"iron")
	b.solid(p+Y*2.2,Vector3(.53,4.4,.53))
	if lod > 0: return
	preload("lamp_seat.gd").mount(b,p,true)
	_drum(p+Y*.87,.8,.099,COPPER)
	_drum(p+Y*.31,.761,.088,COPPER)
	for j in 12:
		var q := p+Vector3(cos(j*PI/6.),0,sin(j*PI/6.))*.358
		b.rod(q+Y*.34,q+Y*.87,.033,COPPER,"brass")
	b.part("cone",p+Y*1.06,Vector3(.72,.39,.72),IRON,"iron")
	for h: float in [.14,.87,1.13,4.3,6.34]: _drum(p+Y*h,.41,.139,GOLD)
	Foundry.install(b.palette)
	b.part("gas_socket",p+Y*6.62,Vector3.ONE,COPPER,"brass")
	for j in range(-1,2):
		var q := p+X*j*1.08+Y*(6.62-absf(j)*1.4)
		if j != 0:
			b.rod(q-Y*.45,p+Y*4.75,.061,IRON,"iron")
			b.rod(q-Y*.45,p+Y*3.67,.06,COPPER,"brass")
		b.globe(q,Vector3(.54,.95,.54),LIGHT,b.gas_line(p),true)
		b.part("turned",q-Y*.45,Vector3(.7,.13,.7),COPPER,"brass")
		b.part("gas_shade",q,Vector3.ONE,IRON,"iron")
		b.part("gas_copper",q,Vector3.ONE,COPPER,"brass")
		b.part("sphere",q+Y*.99,Vector3.ONE*.19,GOLD,"brass")
		for i in 6:
			var d := Z.rotated(Y,i*TAU/6.)*.28
			b.rod(q+d-Y*.45,q+d+Y*.46,.026,IRON,"iron")
	_lamp_fittings(p)
	_gaslight(p+Y*5.26,12.2+float(hash(p)%38)*.1,13.,s,b.gas_line(p))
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
		# A sooted vent, service door catch and collar under the burner.
		kit.part("turned",q-Y*.493,Vector3(.716,.019,.716),IRON,"iron")
		kit.part("turned",q-Y*.408,Vector3(.701,.014,.701),GOLD,"brass")
		kit.part("turned",q+Y*.34,Vector3(.565,.061,.565),IRON,"iron")
		for k in 12:
			var a := TAU*(k+.5)/12.
			var vent := q+Y*.341+Z.rotated(Y,a)*.283
			kit.part("formed",vent,Vector3(.074,.031,.012),INK,"iron",Basis(Y,a))
		var clasp := q-Y*.402+Z*.323
		kit.part("formed",clasp,Vector3(.075,.183,.047),IRON,"iron")
		for h: float in [-.032,.059]:
			kit.part("stud",clasp+Y*h+Z*.023,Vector3(.035,.035,.02),GOLD,"brass")
		for i in 6:
			var d := Z.rotated(Y,i*TAU/6.)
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
	b.footprint(p,4.41,1.52,.57,.53)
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
		preload("res://scripts/rain_receivers.gd").register(detail.root,Transform3D(turn,plank+detail.shift+Y*.037),Vector2(1.62,.075))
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
		var face := Type.concession(title)
		var copy := "Tea Room" if face==Type.ITALIC else ("News Agent" if face==Type.BOOK else title)
		# Leave a little extra headroom for the italic ascenders, while the
		# rail company's Roman capitals keep their wide word spacing.
		Type.cast(b,fascia,trim,copy,face,5.54,.471 if face==Type.ITALIC else .418,.043)
		Type.gas_rail(b,fascia,trim,6.22,.78,s)
		for j in range(-5,6):
			var u := q+X*j*.56
			if s!=front or absi(j)>=3:
				b.box(u+Y*2.08,Vector3(.084,1.98,.17),IRON,"iron")
			b.box(u+Y*.53,Vector3(.059,.88,.11),GOLD,"brass")
		for dx: float in BOTH:
			_drum(q+X*dx*3.06+Y*1.58,.19,3.16,GOLD)
			b.box(q+Y*(3.54+dx*.386),Vector3(6.42,.069,.24),GOLD,"brass")
