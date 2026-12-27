extends RefCounted
## Each district uses one multi-mesh per finish. All positions are station-local.
const Garden = preload("res://scripts/relay_garden.gd")
const District = preload("res://scripts/relay_district.gd")
const Transit = preload("res://scripts/relay_transit.gd")
const Market = preload("res://scripts/relay_market.gd")
var finishes := {}
var batches := {}
var frame := Transform3D.IDENTITY
var unit := BoxMesh.new()
var supports: StaticBody3D

func _init():
	finishes = {
		# Only scaled unit boxes use the beam finish. Round trim and
		# rings keep their own surface, without a rectangular flange.
		"alloy": Mats.sm("interior",{"kind":8,"col":Color(.46,.54,.63),"rough":.391,"alloy":.72}),
		"alloy_tube": Mats.std(Color(.46,.54,.63),.35,.65),
		"porcelain": Mats.sm("interior",{"kind":8,"col":Color(.709,.747,.762),"rough":.463,"alloy":.033}),
		"bronze": Mats.std(Color(.67,.42,.22),.34,.74),
		"shadow": Mats.sm("interior",{"kind":8,"col":Color(.092,.122,.159),"rough":.534,"alloy":.14}),
		"rib": Mats.sm("interior",{"kind":8,"col":Color(.175,.233,.294),"rough":.412,"alloy":.51}),
		"copper": Mats.sm("interior",{"kind":8,"col":Color(.54,.244,.123),"rough":.389,"alloy":.72}),
		# Light comes from fittings: a channel with a diffuser. Sizes are metres, so keep the boxes thin.
		"blue": Mats.sm("relay_lamp",{"tint":Color(.7,.86,1.),"power":1.7}),
		"warm": Mats.sm("relay_lamp",{"tint":Color(1.,.78,.5),"power":1.9}),
		"opal": Mats.sm("relay_lamp",{"tint":Color(.93,.96,1.),"power":1.9}),
		# Curved tubes and pendants use their own meshes, not the unit box.
		"warm_tube": Mats.std(Color(.68,.4,.2),.27,.2,Color(1.,.72,.42),2.2),
		"opal_tube": Mats.std(Color(.71,.8,.9),.26,.1,Color(.88,.94,1.),1.8),
		# Glass with rooms behind it.
		"windows": Mats.sm("relay_windows",{"pitch":4.5,"power":1.}),
		"lounge": Mats.sm("relay_windows",{"pitch":3.4,"power":1.,"lit":.8}),
		"teak": Mats.sm("relay_joinery",{"tint":Color(.37,.201,.105),"rough":.462}),
		"upholstery": Mats.sm("relay_joinery",{"finish":1,"tint":Color(.459,.192,.119),"rough":.796,"padded":true})}
	for key in ["alloy","rib","copper"]:
		finishes[key].set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_3.png"))
	finishes.porcelain.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_0.png"))
	finishes.shadow.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_2.png"))
	finishes.teak.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_1.png"))
	unit.size = Vector3.ONE

func box(key: String, centre: Vector3, size: Vector3, rotation := Basis.IDENTITY):
	if not batches.has(key): batches[key] = []
	batches[key].append(frame * Transform3D(rotation * Basis.from_scale(size), centre))

func bar(key: String, a: Vector3, b: Vector3, width: float, depth: float):
	# Local +X runs along the beam. Roll around depth is fixed for facade braces.
	var d := b-a
	var tangent := d.normalized()
	var side := Vector3.BACK.cross(tangent).normalized()
	if side.length_squared()<.001: side = Vector3.UP
	box(key,(a+b)*.5,Vector3(d.length(),width,depth),Basis(tangent,side,tangent.cross(side)))

func post(pos: Vector3, size: Vector3):
	box("alloy",pos,size)
	block(pos,size)

func block(pos: Vector3, size: Vector3):
	# Collision alone, for props built from several parts.
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	shape.shape = block
	shape.transform = frame * Transform3D(Basis.IDENTITY,pos)
	supports.add_child(shape)

func flush(parent: Node3D, district: String) -> Node3D:
	var node := Node3D.new()
	node.name = district
	parent.add_child(node)
	for key in batches:
		var mesh: Mesh = Kit.unit_box() if key=="upholstery" else unit
		var mi := Kit.multi(node,mesh,finishes[key],batches[key],false)
		mi.name = str(key).capitalize()
	batches.clear()
	frame = Transform3D.IDENTITY
	return node

func assemble(st: Station, loading = null):
	_airlock(st)
	if loading: await loading.step()
	_hall(st)
	if loading: await loading.step()
	await _concourse(st, loading)
	if loading: await loading.step()
	await _city(st, loading)

func _airlock(st: Station):
	# Inside the Bay 3 tunnel. The mouth itself, the shells and the relay are relay_exterior.gd.
	frame = Transform3D(Basis.IDENTITY,st.mouth)
	# Reinforced haunches, recessed work lights and utility conduits between frames.
	for i in 17:
		var z := -8.-12.*i
		for s in [-1.,1.]:
			for h in [-1.,1.]:
				var a := Vector3(s*48,h*28,z)
				var b := Vector3(s*60,h*16,z)
				bar("alloy",a,b,3,3.2)
				if i%3==1: bar("blue",a+Vector3(-s,-h,1.7),b+Vector3(-s,-h,1.7),.48,.4)
			if i in [5,6,7,8,9,10]: continue            # the lock crew's rooms look out here: relay_service.gd
			box("rib",Vector3(s*60,0,z-6),Vector3(2,29,8.8))
			box("warm",Vector3(s*58.9,-7,z-6),Vector3(.25,.42,6))
	for i in 17:
		for s in [-1.,1.]: box("alloy",Vector3(s*36,28,-14.-12.*i),Vector3(12,1.6,8))
	flush(st,"InboundAirlock")

func pool(st: Node3D, p: Vector3, tint: Color, energy: float, radius: float, attenuation := .46) -> OmniLight3D:
	var lamp := Kit.omni(st,p,tint,energy,radius)
	lamp.omni_attenuation = attenuation
	lamp.light_specular = .27
	lamp.light_indirect_energy = 0
	lamp.light_volumetric_fog_energy = .13
	lamp.light_cull_mask = 0xFFFFF & ~4
	return lamp

func _hall(st: Station):
	# Triangulated crane rails and elevated service rooms, clear of the six pads.
	var dock := st.hangar
	for s in [-1.,1.]:
		for k in 11:
			var z := 235.0+k*40
			box("shadow",Vector3(s*148,-171,z),Vector3(3.5,18,35))
			box("windows" if k%3 else "lounge",Vector3(s*145.8,-170,z),Vector3(1,9,31))
			for y in [-176.,-164.]:
				box("alloy",Vector3(s*144,y,z),Vector3(8,1.7,35))
			for j in 6:
				box("rib",Vector3(s*144.5,-170,z-15+j*6),Vector3(2,10,.48))
				box("alloy",Vector3(s*139.7,-174,z-15+j*6),Vector3(.19,2.8,.19))
			box("bronze",Vector3(s*139.7,-172.7,z),Vector3(.23,.24,35))
			box("warm",Vector3(s*139.7,-176,z),Vector3(.25,.22,23))
			for j in [-1.,1.]:
				bar("alloy",Vector3(s*144,-131,z+j*18),Vector3(s*123,-84,z+j*18),3,3)
				bar("rib",Vector3(s*145,-154,z+j*18),Vector3(s*140,-176,z+j*16),1.8,1.8)
				box("porcelain",Vector3(s*145,-115,z+j*15),Vector3(4,35,3))
				box("blue",Vector3(s*142.8,-113,z+j*15),Vector3(.32,17,.46))
			box("shadow",Vector3(s*148,-111,z),Vector3(3,24,26))
			for j in 6: box("rib",Vector3(s*145.6,-120+j*3.4,z),Vector3(2,1.65,26))
			box("opal", Vector3(s*143,-185,z),Vector3(.42,.54,14))
			box("rib",Vector3(s*146,-184.4,z),Vector3(6,1.2,20))
			if k%2==0:
				pool(dock,Vector3(s*125,-155,z),Color(.53,.74,1.),4.4,75,.31)
		for y in [-86,-94]:
			box("bronze",Vector3(s*125,y,435),Vector3(3,1.5,440))
		for c in [300.,520.]:
			for j in 11:
				var x: float = j*12.0
				bar("alloy",Vector3(x*s,-90,c+2.7),Vector3((x+6)*s,-83,c+2.7),.86,.64)
				bar("alloy",Vector3((x+6)*s,-83,c+2.7),Vector3((x+12)*s,-90,c+2.7),.86,.64)
			box("rib",Vector3(s*67,-82.7,c),Vector3(134,1,7))
		# Walkway lights at deck level are flush. A break marks each crossing.
		for k in 35:
			box("alloy",Vector3(s*47,-204.965,225.+k*12),Vector3(.38,.05,11.8))
			box("opal",Vector3(s*47,-204.92,225.+k*12),Vector3(.13,.046,3.2))
		for k in 10:
			var x: float = s * (7. + 14.*k)
			box("rib",Vector3(x,-116,216.3),Vector3(13.7,29,2))
			box("windows",Vector3(x,-108,217.6),Vector3(13.1,9,.8))
			box("alloy",Vector3(x,-115,218),Vector3(14,.9,5))
			if k>0:
				box("rib",Vector3(x,-180,216.6),Vector3(13.45,22,2))
				for h in 5: box("shadow",Vector3(x,-177+h*2,217.8),Vector3(10,.9,.6))
				box("opal",Vector3(x,-190,218),Vector3(9,.28,1.3))
		for k in 4:
			var x: float = s*(30.+k*30)
			bar("alloy",Vector3(x,-203,217),Vector3(x,-155,221),2.1,3.2)
			box("bronze",Vector3(x,-113,220),Vector3(2.2,60,3))
		for h in [-156.5,-144.4]:
			box("rib",Vector3(s*52,h,217),Vector3(104,1.45,5))
			box("blue",Vector3(s*52,h,219.7),Vector3(100,.23,.45))
		box("lounge",Vector3(s*53,-162.8,217),Vector3(96,7,.8))
		# Deep, chamfered canopy draws the eye to the concourse, without blocking the sliding doors.
		bar("alloy",Vector3(s*11,-192,218),Vector3(s*17,-185,218),2.4,6)
		box("warm",Vector3(s*11.3,-198,219),Vector3(.32,13.4,.45))
		box("rib",Vector3(s*10,-186,218),Vector3(13,1.5,7))
		pool(dock,Vector3(s*14,-195,224),Color(1.,.64,.36),3.6,24)
		pool(dock,Vector3(s*63,-156,240),Color(.46,.7,1),5.8,103,.29)
		pool(dock,Vector3(s*87,-129,620),Color(.45,.72,1),3.7,99,.28)
	for x in [-114.,114.]:
		box("shadow",Vector3(x,-134,221),Vector3(21,64,5))
		box("copper",Vector3(x,-108,224),Vector3(18,9,1))
		var badge := Kit.label(dock,"03",Vector3(x,-131,223.514),144,Color(.8,.89,1),1.,Vector3.ZERO,Kit.Type.DIN)
		badge.pixel_size = .097
	box("shadow",Vector3(0,-139,221.8),Vector3(69,8.6,.45))
	box("shadow",Vector3(0,-187.65,222),Vector3(62,4.2,.4))
	for i in 10:
		box("alloy",Vector3(0,-204.96,226+i*8),Vector3(.6,.055,6))
		box("warm",Vector3(0,-204.92,226+i*8),Vector3(.25,.034,3))
	flush(dock,"ServiceDecks")
func _concourse(st: Station, loading = null):
	var inside := st.interiors
	# Echo the wheel overhead, with two suspended rails and a brass inlay
	# around the existing hologram. Leave the aisle and lift triggers clear.
	frame.origin = Vector3(0,-205,158)
	await preload("res://scripts/relay_airside.gd").new().build(inside,frame,loading)
	if loading: await loading.step()
	for item in [[11.4,16.8,.29,"bronze"],[11.4,16.5,.065,"warm_tube"],[9.7,17.7,.17,"alloy_tube"],[9.7,17.5,.07,"opal_tube"],[10.45,.01,.04,"bronze"],[10.8,.01,.03,"warm_tube"]]:
		Kit.mi(inside,Geo.torus(item[0],item[2],128,8),finishes[item[3]],frame*Vector3(0,item[1],0),Vector3.ZERO,Vector3.ONE,false)
	for i in 72:
		var rot := Basis(Vector3.UP,TAU*i/72)
		box("bronze",rot*Vector3(10.02,.03,0),Vector3(.69 if i%6==0 else .25,.027,.065),rot)
	# Inlaid collars at the base of the projection.
	for r in [4.8,5.15,5.23]:
		Kit.mi(inside,Geo.torus(r,.033,96,6),finishes.bronze,frame*Vector3(0,.018,0),Vector3.ZERO,Vector3.ONE,false)
	for i in 36:
		var angle := TAU*i/36
		var rot := Basis(Vector3.UP,angle)
		box("bronze",rot*Vector3(10.55,17.25,0),Vector3(1.96,.12,.13),rot*Basis(Vector3.BACK,-.49))
		if i%3==0:
			box("rib",rot*Vector3(11.4,20.4,0),Vector3(.1,7.2,.1),rot)
			box("warm",rot*Vector3(11.4,16.25,0),Vector3(.24,.52,.24),rot)
	for i in 6:
		for j in 4:
			var centre := Vector3(-50+i*20,23.25,-26+j*21)
			for k in 5:
				box("rib",centre+Vector3(-6+3*k,0,0),Vector3(1.2,.58,14.8))
			for s in [-1.,1.]:
				box("alloy",centre+Vector3(0,-.12,s*7.1),Vector3(14.7,.94,.5))
	for s in [-1.,1.]:
		for x in [5.7,6.05]:
			for z in [-24,28]:
				box("bronze" if x>6 else "opal",Vector3(s*x,.018,z),Vector3(.12,.026,26))
		for z in [-38.,-22.,-6.,10.,26.,42.]:
			bar("porcelain", Vector3(s*28,9,z), Vector3(s*18,22.3,z),1.2,1.1)
			bar("warm",Vector3(s*27.33,9,z),Vector3(s*17.33,22.3,z),.1,1.2)
			box("rib",Vector3(s*36,22.6,z),Vector3(37,1.3,1.4))
		box("shadow",Vector3(s*29,14,2),Vector3(2,8,80))
		box("lounge",Vector3(s*27.8,14,2),Vector3(.5,6.4,78))
		box("alloy",Vector3(s*28,10.1,2),Vector3(4,.9,80))
		box("warm",Vector3(s*26,9.6,2),Vector3(.16,.12,75))
		for x in [15.,22.,29.,36.,43.,50.,57.]:
			box("rib",Vector3(x*s,12,-39.45),Vector3(1.35,23.6,.8))
			box("warm",Vector3(x*s,14,-39),Vector3(.13,14,.15))
		box("windows",Vector3(s*14,15,-39.4),Vector3(26,6,1))
		for x in [6.35,11.65]:
			box("bronze",Vector3(x*s,3.25,-39.2),Vector3(.42,6.5,.6))
		pool(inside,frame*Vector3(s*9.5,6,-35),Color(.52,.78,1),4.,16.)
		pool(inside,frame*Vector3(s*19,9,7),Color(1,.72,.48),1.94,24.)
	pool(inside,frame*Vector3(0,6,1),Color(.26,.72,1),3.82,16.)
	# The Last Light. Slatted timber, low pendants and a curved ceiling cove.
	frame.origin = Vector3(-56,-205,162)
	preload("res://scripts/relay_last_light.gd").new().build(inside,frame)
	var fittings:=Kit.collision_body(inside,frame.origin,frame.basis)
	for i in 33:
		box("teak",Vector3(9,6.72,i*1.48-23.68),Vector3(35,.4,.36))
	for s in [-1.,1.]:
		for i in 28:
			var slat:=Vector3(-7+i*1.24,3.5,s*25.42)
			box("teak",slat,Vector3(.75,7,.4))
			Kit.box_part(fittings,slat,Vector3(.75,7,.4))
		for y in [.35,2.8,5.95]:
			box("warm",Vector3(10,y,s*25.16),Vector3(33,.04,.1))
		box("bronze",Vector3(11,5.7,s*17.5),Vector3(33,.65,.58))
		box("warm",Vector3(11,5.34,s*17.5),Vector3(32,.09,.38))
	for k in 11:
		var z := -14.+2.8*k
		box("bronze",Vector3(-3.1,2.6,z),Vector3(.13,5.2,.24))
		box("teak",Vector3(.74,.66,z),Vector3(.09,.8,2.72))
		for j in 6:
			box("bronze",Vector3(.798,.71,z-1.2+j*.43),Vector3(.04,.72,.05))
		box("bronze",Vector3(.12,5.3,z),Vector3(.042,3.4,.042))
		Kit.cyl(inside,.25,.43,finishes.bronze,frame*Vector3(.12,3.65,z),Vector3.ZERO,16)
		Kit.cyl(inside,.225,.28,finishes.warm_tube,frame*Vector3(.12,3.36,z),Vector3.ZERO,16)
	for x in [0.,9.,17.]:
		for z in [-10.,0.,10.]:
			pool(inside,frame*Vector3(x,4.3,z),Color(1,.51,.24) if x<15 else Color(.7,.36,.54),1.52,13,.8)
	for x in [10.,19.]:
		for z in [-16.,10.]:
			box("bronze",Vector3(x,4.95,z),Vector3(.064,3.2,.064))
			Kit.cyl(inside,.77,.34,finishes.teak,frame*Vector3(x,3.45,z),Vector3.ZERO,24)
			Kit.cyl(inside,.69,.09,finishes.warm_tube,frame*Vector3(x,3.24,z),Vector3.ZERO,24)
	for z in [-16.,10.]:
		for x in [10.,19.]:
			# Upholstered bench backs and brass table rims, aligned with the existing seats.
			box("bronze",Vector3(x,.77,z),Vector3(2.5,.05,2.5))
			for side in [-1.,1.]:
				Kit.box_part(fittings,Vector3(x,.638,z+side*2.),Vector3(2.46,.925,.17))
				Kit.box_part(fittings,Vector3(x,.47,z+side*1.7),Vector3(2.36,.09,.52))
				box("upholstery",Vector3(x,.62,z+side*2.),Vector3(2.42,.89,.13))
				box("bronze",Vector3(x,1.08,z+side*2.),Vector3(2.48,.04,.17))
				box("upholstery",Vector3(x,.47,z+side*1.7),Vector3(2.36,.09,.52))
			box("warm",Vector3(x,.97,z),Vector3(.11,.28,.11))
	# A recessed runner leads from the entrance to the counter.
	for s in [-1.,1.]:
		box("bronze",Vector3(14,.022,s*4.4),Vector3(27,.016,.13))
		for j in 10:
			box("warm",Vector3(2.+j*2.6,.035,s*4.13),Vector3(.62,.02,.036))
	for z in [-12.,12.]:
		# Span the upright faces. Previously the uprights passed right
		# through the name. The teak and brass return are real geometry.
		box("bronze",Vector3(-2.99,4.95,z),Vector3(.102,1.32,5.62))
		box("teak",Vector3(-2.91,4.95,z),Vector3(.068,1.23,5.51))
		for side in [-1.,1.]:
			box("warm",Vector3(-2.868,4.95+side*.564,z),Vector3(.024,.014,5.32))
			box("bronze",Vector3(-2.867,4.95,z+side*2.592),Vector3(.03,.96,.023))
		var logo := Kit.label(inside,"Last Light",frame*Vector3(-2.873,5.076,z),144,Color("ffcf86"),1.,Vector3(0,90,0),Kit.Type.SCRIPT,"brass")
		logo.pixel_size = .00585
	flush(inside,"Promenade")
func _city(st: Station, loading = null):
	# Attach the station furniture to the rotating gravity frame, not world up.
	var city := st.city as RingCity
	supports = StaticBody3D.new()
	supports.name = "ArcadeSupports"
	city.add_child(supports)
	# The posts of the walk canopies (relay_street.gd) are solid. Everything else on the street is swept there.
	for j in range(-10,11):
		frame = RingCity.Tf(j*1.5,RingCity.TF,430)
		for s in [-1.,1.]:
			for k in 5: block(Vector3(-39.9+k*19.95-9.2,3.42,s*60.3),Vector3(.36,6.84,.36))
	frame = Transform3D.IDENTITY
	var market := Market.new()
	if loading: await loading.step(0.60)
	market.build(self,city.canyon)
	if loading: await loading.step(0.61)
	await District.new().build(self,city.canyon,st.detail,loading)
	if loading: await loading.step(0.62)
	city.transit = Transit.new()
	await city.transit.build(self,city.canyon,loading)
	if loading: await loading.step(0.63)
	market.terrace_doors(self,city.terrace)
	await Garden.new().build(self,city.terrace,st.detail,city.M["grass"],loading)
	if loading: await loading.step(0.64)
	# Four hanging gardens a side run along the high wall in one sweep each, with their light under the lip.
	var ledge := Mats.std(Color(.40,.35,.29),.85,.0)
	const Shell := preload("res://scripts/relay_exterior.gd")
	for s in [-1.,1.]:
		for k in 4:
			var height := 99.+k*17
			var lip := PackedVector2Array()
			for p in [Vector2(131,-5.),Vector2(123.5,-3.6),Vector2(120.4,-1.9),Vector2(119.6,-.4),Vector2(120.2,.9),Vector2(121.6,1.4),Vector2(131,1.4)]: lip.append(Vector2(RingCity.LF-height-p.y,430.+s*p.x))
			var mi := MeshInstance3D.new()
			mi.name = "HangingGarden"
			mi.mesh = Shell.sweep(lip,Vector2(.2,-s),deg_to_rad(-8.6),deg_to_rad(8.6),48)
			mi.material_override = ledge
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			city.terrace.add_child(mi)
