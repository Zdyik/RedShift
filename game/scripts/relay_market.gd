extends RefCounted
const Cargo=preload("res://scripts/cargo_list.gd")
## The first storefront out of the market lift, and the lift itself.
##
## Kessari Leaf is one floating pavilion: a plinth, a counter in a single curve, five columns of tea under field,
## and a ribbed canopy. The lift is a gravity tube: a column of light with a platform riding in it.
##
## Shop frame: x along the ring, y up from the paving, z toward the street.
##   -z  lift side: counter, menus, standing tables  (warm light)
##   +z  street side: delivery port, grav pallet, hover sled, two drones  (white work light)
## Walk past on either side of the pavilion: 3.7 m clear to the canopy posts.
const Exterior = preload("res://scripts/relay_exterior.gd")
const Street = preload("res://scripts/relay_street.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const District = preload("res://scripts/relay_district.gd")
const Details = preload("res://scripts/market_details.gd")
const SHOP := District.TEA_SITE  # bay beside the lift
const HALF := 6.1                        # half the pavilion's width
const TO_LIFT := Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1))   # turns a panel to face the lift
const UPRIGHT := Basis(Vector3(1,0,0),Vector3(0,0,-1),Vector3(0,1,0))    # stands a loft's axis upright
const TEAS := [Color(1.,.42,.10),Color(.16,.85,.50),Color(1.,.16,.12),Color(1.,.66,.14),Color(.62,.24,1.)]

var lights
var a                                    # relay_architecture: frame, block, pool
var host: Node3D
var pearl: StandardMaterial3D
var dark: ShaderMaterial
var glass: StandardMaterial3D
var plate: StandardMaterial3D

static func shop_frame() -> Transform3D:
	var f := RingCity.Tf(0,RingCity.TF,SHOP.z)
	f.origin += f.basis*Vector3(SHOP.x,SHOP.y,0)
	return f

func build(architecture, canyon: Node3D, loading = null):
	a = architecture
	lights = canyon.get_parent().lamps
	_finishes()
	host = _node("TeaHouse",canyon,shop_frame())
	_pavilion()
	_counter()
	_teas()
	_roof()
	_signs()
	_street_side()
	_drones()
	_tables(loading)
	_way()
	host = _node("MarketLift",canyon,RingCity.Tf(0,RingCity.TF,335))
	_lift()

func _node(title: String, parent: Node3D, at: Transform3D) -> Node3D:
	var n := Node3D.new()
	n.name = title
	n.transform = at
	parent.add_child(n)
	a.frame = at
	return n

func _finishes():
	pearl = Mats.std(Color(.46,.51,.59),.28,.22)
	pearl.clearcoat_enabled = true
	pearl.clearcoat = .55
	pearl.clearcoat_roughness = .15
	pearl.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark = Mats.solid(Color(.018,.024,.036),.16,.35)
	glass = StandardMaterial3D.new()
	glass.albedo_color = Color(.5,.8,1.,.10)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .05
	glass.metallic_specular = .85
	glass.rim_enabled = true
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	plate = StandardMaterial3D.new()             # what a projection hangs in front of, so it stays readable
	plate.albedo_color = Color(.004,.007,.013,.82)
	plate.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plate.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	plate.render_priority = 4                    # over the neon across the street, under its own picture

func _mi(mesh: Mesh, mat: Material, title: String, at := Transform3D.IDENTITY, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.name = title
	mi.transform = at
	if title in ["Plinth", "BackShell", "Counter", "RoofTop", "Sled", "Pallet", "SledCanopy", "Body"]:
		mi.layers |= RingCity.StreetLights.MIRROR
	else:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if title in ["RoofEdge", "PortRing", "PortField", "RoofUnder"] or title.begins_with("Tea"):
		mi.layers |= RingCity.StreetLights.MIRROR
	(parent if parent else host).add_child(mi)
	return mi

func _many(mesh: Mesh, mat: Material, at: Array, title: String, parent: Node3D = null) -> MultiMeshInstance3D:
	var solid := title in ["Pods", "Pod", "Tables", "TableFeet", "TeaCollars"]
	var mi := Kit.multi(parent if parent else host,mesh,mat,at,solid)
	if solid or title in ["BrewRings", "TeaRings", "SledLamps"]: mi.layers |= RingCity.StreetLights.MIRROR
	mi.name = title
	return mi

static func _at(p: Vector3, turn := Basis.IDENTITY) -> Transform3D:
	return Transform3D(turn,p)

static func _lit(tint: Color, power: float) -> ShaderMaterial:
	return Mats.fixture(tint*.35,.3,0.,tint,power)

func _holo(art: String, centre: Vector3, size: Vector2, turn := Basis.IDENTITY, energy := 1.1, backed := true, single := true) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	if backed: _mi(quad,plate,"Plate",_at(centre-turn.z*.03,turn))
	var picture := Mats.sm("relay_holo",{"art":load("res://assets/ui/signs/%s.png" % art),"energy":energy,"lines":size.y*46.,"depth":.012 if not backed else .004,"flip_back":not single,"single":single})
	picture.render_priority = 5
	return _mi(quad,picture,art.to_pascal_case(),_at(centre,turn))

func _pool(p: Vector3, tint: Color, energy: float, radius: float, attenuation: float):
	# Fittings are drawn; these stand for the light they give, so they leave no glint of their own.
	a.pool(host.get_parent(),host.transform*p,tint,energy,radius,attenuation).light_specular = 0.

func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r*2
	s.radial_segments = 24
	s.rings = 12
	return s

func _aura(hx: float, hz: float, grow: float, n: float) -> ArrayMesh:
	# Light spilling out from under something, as a flat band round its footprint.
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in 97:
		for j in 2:
			var g := grow*(1.35*j-.55)
			var p := Exterior._super(TAU*i/96.,hx+g,hz+g,n)
			pos.append(Vector3(p.x,0,p.y))
			nor.append(Vector3.UP)
			uv.append(Vector2(j,i/96.))
			uv2.append(Vector2(1,j))
	return Exterior._surface(pos,nor,uv,uv2,97,2)

func _ribbon(outline: Vector2, n: float, from: float, to: float, profile: Array, segs := 96, v := []) -> ArrayMesh:
	# Sweep a profile of (outward, up) along part of a rounded plan. Angle 0 is +x, a quarter turn is -z.
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var nor := PackedVector3Array()
	var cols := profile.size()
	for i in segs+1:
		var t := lerpf(from,to,float(i)/segs)
		var p := Exterior._super(t,outline.x,outline.y,n)
		var q := Exterior._super(t+.004,outline.x,outline.y,n)-Exterior._super(t-.004,outline.x,outline.y,n)
		var out := Vector2(q.y,-q.x).normalized()
		for j in cols:
			var k: Vector2 = profile[j]
			pos.append(Vector3(p.x+out.x*k.x,k.y,-(p.y+out.y*k.x)))
			var d: Vector2 = profile[mini(j+1,cols-1)]-profile[maxi(j-1,0)]
			var m := Vector2(d.y,-d.x).normalized()
			nor.append(Vector3(out.x*m.x,m.y,-out.y*m.x))
			uv.append(Vector2(float(i)/segs,v[j] if not v.is_empty() else float(j)/(cols-1)))
			uv2.append(Vector2(1,float(j)/(cols-1)))
	return Exterior._surface(pos,nor,uv,uv2,segs+1,cols)

# ------------------------------------------------------------------ the pavilion
func _pavilion():
	var mid := Vector3(0,0,.3)
	var base := [[5.7,2.1,.06,3.6],[6.05,2.45,.075,3.6],[6.1,2.5,.115,3.6],[6.02,2.42,.148,3.6],[5.6,2.,.155,3.6],[.2,.1,.155,3.6]]
	_mi(Exterior.loft(base,true,96),dark,"Plinth",_at(mid,UPRIGHT))
	_mi(_aura(6.,2.4,1.1,3.6),Street.glow_mat(Color(1.,.45,.16),.75),"PlinthGlow",_at(mid+Vector3(0,.02,0)))
	a.block(Vector3(0,1.95,.3),Vector3(HALF*2,3.9,5),"metal")
	# The street side is one curved wall, pearl outside, with the delivery port let into it.
	_mi(_ribbon(Vector2(5.6,2.15),3.2,PI*1.03,PI*1.97,[Vector2(0,.14),Vector2(.12,1.),Vector2(.16,2.),Vector2(.12,3.),Vector2(0,3.62)]),Mats.sm("relay_arc",{"scales":15.,"comets":1.,"speed":.16,"drive":.6,"pearl":Color(.17,.19,.235),"energy":Color(1.,.46,.14),"energy_b":Color(1.,.08,.5)}),"BackShell",_at(mid))
	_mi(_ribbon(Vector2(5.5,2.05),3.2,PI*1.03,PI*1.97,[Vector2(0,3.62),Vector2(.12,2.),Vector2(0,.14)]),Mats.solid(Color(.030,.026,.028),.72,.1),"BackLining",_at(mid))

func _counter():
	var lip := [Vector2(-.05,.15),Vector2(.02,.20),Vector2(.10,.46),Vector2(.20,.78),Vector2(.31,1.0),Vector2(.34,1.07),Vector2(.31,1.12),Vector2(.24,1.135),Vector2(-.40,1.135),Vector2(-.44,1.11)]
	_mi(_ribbon(Vector2(5.72,2.2),3.2,-PI*.03,PI*1.03,lip,120,[.30,.36,.42,.50,.575,.615,.66,.72,.94,1.]),Mats.sm("relay_arc",{"scales":26.,"comets":2.,"speed":.14,"drive":1.1,"energy":Color(1.,.46,.14),"energy_b":Color(1.,.08,.5)}),"Counter",_at(Vector3(0,0,.3)))
	# Brews on show, each held over its own ring. The ring says which are being poured.
	var orbs := [[],[],[],[],[]]
	var rings := []
	for i in 11:
		var t := lerpf(PI*.16,PI*.84,i/10.)
		var p := Exterior._super(t,5.72,2.2,3.2)
		var at := Vector3(p.x,0,.3-p.y+.08)
		orbs[i%5].append(_at(at+Vector3(0,1.46,0)))
		rings.append(_at(at+Vector3(0,1.15,0)))
	for i in 5: _many(_ball(.135),Mats.sm("relay_brew",{"tint":TEAS[i],"bob":.035,"power":1.1,"infusion":true}),orbs[i],"Brew%d" % i)
	_many(Geo.torus(.12,.016,32,6),_lit(Color(1.,.74,.46),2.4),rings,"BrewRings")
	_many(Street.halo(.17),Street.glow_mat(Color(1.,.6,.3),.5),rings.map(func(f): return f.translated(Vector3(0,.004,0))),"BrewGlow")
	var service:=Forge.new()
	Details.tea_service(service,Vector3(.54,1.135,-1.845))
	Details.scale_and_caddies(service,Vector3(1.61,1.135,-1.84))
	Details.register(service,Vector3(-.764,1.135,-1.824))
	var service_mat:=District.art_mat([[Vector3(.47,2.02,-2.66),3.51,Color("ffcf9f"),1.58]],{"wear":.16})
	service.place(host,"TeaService",service_mat,41.,true)
	preload("res://scripts/task_lighting.gd").mount(host,service_mat,
		Vector3(1.576,2.517,-2.434),Vector3(.42,1.135,-1.88),Color("ffda9f"),1.13,3.81,53.,.059,
		Color("d7885f"),1.42)
	var fittings:=District.art_mat([],{"wear":.14,"grime":.07})
	Forge.many(host,"InductionPorts",Details.brew_seat(),fittings,rings,[],55.)
	# Cups set out for the people at the counter.
	var cups := []
	for p in [Vector3(-1.9,1.135,-2.02),Vector3(-1.45,1.135,-1.92),Vector3(1.1,1.135,-2.),Vector3(3.6,1.135,-1.86)]: cups.append(_at(p))
	for cup in cups:Cargo.display(host,[[Cargo.TEA,cup.origin]])
	# Backlight the infusion jars, then graze the lacquer from the front rim.
	for side in [-1., 1.]:
		lights.mount(2, host.transform, Vector3(side*3.7,3.64,-2.28), Vector3(side*2.4,.94,-.6),
			Color("ffddaa"), 4.6, 6.35, 52., .093)
		preload("res://scripts/relay_lighting.gd").strip(host, Vector3(side*2.6,1.06,-2.03),
			Vector3(side*2.6,.15,-3.3), Vector2(3.34,.085), Color("ff995e"), 1.18, 2.82)

func _teas():
	# Each brew has its own fill line. The pressure jackets share a die,
	# independent of the liquid, with real space for the inlet above it.
	var shell := CylinderMesh.new()
	shell.height=2.92
	shell.radial_segments=48
	shell.cap_top=false
	shell.cap_bottom=false
	shell.top_radius = .335
	shell.bottom_radius = .335
	var sight:=glass.duplicate() as StandardMaterial3D
	sight.albedo_color=Color(.54,.73,.73,.155)
	sight.rim=.39
	sight.roughness=.132
	var levels:=[.756,.337,.972,.527,.169]
	var caps := []
	var lamps := []
	var jackets := []
	for i in 5:
		var p := Vector3(-4.+2.*i,1.9,.95+.12*absf(i-2.))
		var top:float=levels[i]
		var tube:=Forge.new()
		tube.paint(Color.WHITE)
		# Rolled meniscus. Keep vertex space fixed at the centre of
		# the vessel so the depth shading and gauge share one datum.
		tube.turned(Vector3.ZERO,[Vector2(.302,-1.442),Vector2(.306,-1.39),
				Vector2(.306,top-.028),Vector2(.306,top+.009),Vector2(.301,top+.012),
				Vector2(.287,top+.001),Vector2(.262,top),Vector2(0,top)],48)
		_mi(tube.mesh(),Mats.sm("relay_brew",{"tint":TEAS[i],"power":.48,"infusion":true,
				"fill_height":top}),"Tea%d" % i,_at(p))
		jackets.append(_at(p))
		caps.append(_at(p+Vector3(0,-1.76,0)))
		caps.append(_at(p+Vector3(0,1.78,0),Basis(Vector3.RIGHT,PI)))
		for s in [-1.,1.]: lamps.append(_at(p+Vector3(0,s*1.50,0)))
	_many(shell,sight,jackets,"TeaJackets")
	_many(Street.dish(.46,.26,.05),pearl,caps,"TeaCollars")
	_many(Geo.torus(.36,.014,36,6),_lit(Color(1.,.86,.68),2.),lamps,"TeaRings")
	Forge.many(host,"PressureControls",Details.brewer(),District.art_mat([],{"wear":.19}),jackets,[],75.)

func _roof():
	var mid := Vector3(0,0,-.25)
	var top := [[District.TEA_EAVE.x,District.TEA_EAVE.y,4.02,2.9],[7.2,3.6,4.13,2.9],[6.4,3.,4.31,2.8],[4.6,2.,4.46,2.6],[2.2,.9,4.53,2.4],[.1,.05,4.54,2.2]]
	_mi(Exterior.loft(top,true,112),pearl,"RoofTop",_at(mid,UPRIGHT))
	var under := [[7.35,3.72,4.02,2.9],[7.3,3.68,3.94,2.9],[6.9,3.4,3.87,2.9],[6.,2.75,3.83,2.8],[4.6,1.9,3.81,2.6],[2.4,.9,3.80,2.4],[.1,.05,3.80,2.2]]
	under.reverse()
	_mi(Exterior.loft(under,true,112,true),Mats.sm("relay_port",{"lanes":false,"idle":Color(1.,.58,.28),"drive":.55}),"RoofUnder",_at(mid,UPRIGHT))
	var edge := PackedVector3Array()
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in 113:
		var t := TAU*i/112.
		var p := Exterior._super(t,7.4,3.77,2.9)
		edge.append(Vector3(p.x,0,p.y))
		face.append(Vector3(p.x/7.4,0,p.y/3.77).normalized())
		wide.append(.045)
		thick.append(.03)
	_mi(Exterior.blade(edge,face,wide,thick,8),Mats.sm("relay_arc",{"scales":1.,"comets":2.,"speed":.12,"drive":1.6,"energy":Color(1.,.46,.14)}),"RoofEdge",_at(mid+Vector3(0,4.02,0)))
	# Three distinct pools across the customer tables. Keep the sources
	# just clear of the sign and aim out from under the overhang.
	for x in [-3.6, 0., 3.4]:
		lights.mount(2, host.transform, Vector3(x-.58,3.81,-3.49), Vector3(x,1.08,-6.67),
			Color("ffd29c"), 6.26, 7.65, 36., .14, .053)

func _signs():
	# The name hangs over the roof and reads from both sides. Menus hang over the counter, tipped to the queue.
	var smoke := plate.duplicate() as StandardMaterial3D
	smoke.albedo_color.a = .90
	_mi(Exterior.loft([[5.75,1.32,0,2.8],[5.7,1.28,.03,2.8],[.1,.05,.05,2.8]],false,72),smoke,"SignLens",_at(Vector3(0,5.82,-1.06)))
	_holo("holo_tea",Vector3(0,5.80,-1.12),Vector2(10.2,2.55),TO_LIFT,2.1,false)
	_holo("holo_tea",Vector3(0,5.80,-.96),Vector2(10.2,2.55),Basis.IDENTITY,2.1,false)
	var tip := TO_LIFT*Basis(Vector3.RIGHT,.12)
	for m in [["holo_menu_a",3.45],["holo_menu_c",0.],["holo_menu_b",-3.45]]:
		_holo(m[0],Vector3(m[1],2.98,-2.35),Vector2(2.1,1.18),tip)

# ------------------------------------------------------------------ street side
var pod_shell: ArrayMesh
var pod_finish: ShaderMaterial

func _pods(at: Array, title: String, parent: Node3D = null):
	# One reusable pressure vessel for the pallet, sled and both drones.
	# The red shipping seal belongs to the Last Light order.
	if pod_shell==null:
		var f := Forge.new()
		const AXIS := Vector3.RIGHT
		f.paint(Color(.44,.54,.54),.35,.59)
		f.turned(Vector3.ZERO,[Vector2(.246,-.45),Vector2(.30,-.38),Vector2(.312,-.31),Vector2(.312,.31),Vector2(.30,.38),Vector2(.246,.45)],20,Basis(Vector3.FORWARD,PI*.5))
		f.paint(Color(.82,.084,.035),.3,.21,.55)
		f.rod(-AXIS*.072,AXIS*.072,.318,.318,20,false)
		Details.pod_badges(f)
		for side in [-1.,1.]:
			var n: Vector3 = AXIS*side
			f.paint(Color(.135,.16,.18),.47,.54)
			f.rod(n*.305,n*.40,.331,.326,20)
			f.rod(n*.421,n*.474,.274,.256,20)
			f.paint(Color(.63,.65,.61),.32,.68)
			f.rod(n*.365,n*.414,.337,.311,20)
			f.ring(n*.454,n,.269,.023,20,5)
			f.rod(n*.472,n*.488,.165,.154,12)
			f.paint(Color(.82,.23,.078),.46,.27)
			f.rod(n*.486,n*.51,.11,.095,6)
			f.paint(District.DARK,.4,.42)
			f.box(n*.511,Vector3(.018,.038,.13))
			for j in 6:
				var b := Basis(AXIS,TAU*j/6.)
				var bolt := n*.469+b.y*.215
				f.rod(bolt,bolt+n*.025,.025,.023,6)
			f.paint(Color(.85,.74,.48),.4,.29)
			f.rod(n*.236,n*.257,.316,.316,20,false)
		pod_shell = f.mesh()
		pod_finish = District.art_mat([],{"grime":.62})
		pod_finish.set_shader_parameter("wear",.62)
	_many(pod_shell,pod_finish,at,title,parent)

func _pallet_cradle(p: Vector3):
	# Two saddles transfer the load to the hover disk. Rigid tie-downs
	# leave the end valves accessible from either side.
	var f := Forge.new()
	for side in [-1.,1.]:
		var x: float = .275*side
		f.paint(Color(.24,.28,.29),.4,.54)
		f.bevel(Vector3(x,.25,0),Vector3(.15,.14,1.95))
		for end in [-1.,1.]:
			var a0 := Vector3(x,.30,.925*end)
			var a1 := Vector3(x,.695,1.006*end)
			var a2 := Vector3(x,1.47,.544*end)
			f.paint(Color(.53,.34,.15),.68,.12)
			f.rod(a0,a1,.034,.034,6)
			f.rod(a1,a2,.034,.034,6)
			f.paint(District.STEEL,.42,.6)
			f.bevel(a1,Vector3(.13,.16,.082))
			f.bevel(a2,Vector3(.125,.115,.102))
			var bracket:=a1+Vector3(0,0,end*.045)
			f.paint(Color("c0c2ba"),.29,.69)
			for u:float in [-1.,1.]:
				f.rod(bracket+Vector3(-.059,u*.046,0),bracket+Vector3(.059,u*.046,0),.011,-1.,8)
				f.rod(bracket+Vector3(.049*u,-.051,0),bracket+Vector3(.049*u,.051,0),.008,-1.,8)
			f.paint(Color("bd5627"),.46,.31)
			f.bevel(bracket+Vector3(0,-.012,.014*end),Vector3(.05,.069,.017),Basis.IDENTITY,.002)
		f.rod(Vector3(x,1.47,-.54),Vector3(x,1.47,.54),.039,.039,6)
	f.place(host,"LoadRetainers",pod_finish,83.,true).position=p

func _street_side():
	# The delivery port: a lit iris in the back wall.
	var port := Vector3(-2.7,1.66,2.60)
	var mouth := [[1.02,1.02,-.02,2.],[1.05,1.05,.06,2.],[1.14,1.14,.16,2.],[1.28,1.28,.24,2.],[1.42,1.42,.27,2.],[1.52,1.52,.20,2.],[1.56,1.56,-.12,2.]]
	_mi(Exterior.loft(mouth,true,72),Mats.sm("relay_port",{"lanes":false,"idle":Color(.75,.90,1.),"drive":.6}),"PortRing",_at(port))
	var hatch := QuadMesh.new()
	hatch.size = Vector2.ONE
	_mi(hatch,Mats.sm("relay_lock",{"size":Vector2(2.1,2.1),"depth":7.,"pitch":.8}),"PortField",Transform3D(Basis.from_scale(Vector3(2.1,2.1,1)),port+Vector3(0,0,.03)))
	_holo("holo_deliveries",Vector3(1.05,1.95,2.92),Vector2(1.7,1.17))
	# The bay, drawn in the floor by light, clear of the hover lane twelve metres out.
	var line := []
	for x in [-5.7,.3]: line.append(Transform3D(Basis.from_scale(Vector3(.05,.012,7)),Vector3(x,.006,6.7)))
	for z in [3.2,10.2]: line.append(Transform3D(Basis.from_scale(Vector3(6.05,.012,.05)),Vector3(-2.7,.006,z)))
	var unit := Kit.unit_box()
	_many(unit,_lit(Color(1.,.62,.18),1.5),line,"BayLine")
	# A grav pallet waiting to go in.
	var p := Vector3(2.75,0,4.55)
	_mi(Street.dish(1.,1.,.06),dark,"Pallet",Transform3D(Basis.from_scale(Vector3(1.22,.17,.80)),p+Vector3(0,.12,0)))
	_mi(_aura(1.1,.72,.5,2.4),Street.glow_mat(Color(.2,.65,1.),.7),"PalletGlow",_at(p+Vector3(0,.02,0)))
	var pods := []
	for i in 3: pods.append(_at(p+Vector3(0,.62,-.68+.68*i)))
	for i in 2: pods.append(_at(p+Vector3(.04,1.20,-.34+.68*i)))
	a.block(p+Vector3(0,.8,0),Vector3(2.35,1.6,1.5),"metal")
	# The sled: a blade with a cradle, half unloaded from the shop end.
	var s := Vector3(-2.7,0,7.35)
	var path := PackedVector3Array()
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in 25:
		var t := i/24.
		path.append(s+Vector3(0,.50+.16*pow(t,3.),lerpf(-1.95,2.3,t)))
		face.append(Vector3.UP)
		wide.append(.98*pow(sin(PI*clampf(.12+.86*t,0.,1.)),.42))
		thick.append(.10+.16*sin(PI*t))
	_mi(Exterior.blade(path,face,wide,thick,20),Mats.sm("relay_arc",{"scales":6.,"comets":1.,"speed":.5,"drive":.8}),"Sled")
	_mi(_ball(1.),dark,"SledCanopy",Transform3D(Basis.from_scale(Vector3(.52,.40,.78)),s+Vector3(0,.86,1.32)))
	_mi(_aura(.8,1.9,.7,2.6),Street.glow_mat(Color(.2,.65,1.),.9),"SledGlow",_at(s+Vector3(0,.02,0)))
	var eyes := []
	for x in [-.42,.42]: eyes.append(Transform3D(Basis.from_scale(Vector3(.30,.035,.05)),s+Vector3(x,.62,2.17)))
	_many(unit,_lit(Color(.9,.97,1.),4.),eyes,"SledLamps")
	for row in 3:
		for x in [0.]:
			pods.append(_at(s+Vector3(x,1.02,-1.42+.70*row)))
			if row>0: pods.append(_at(s+Vector3(x,1.60,-1.77+.70*row)))
	a.block(s+Vector3(0,1.05,.1),Vector3(1.95,2.1,3.95),"metal")
	_pods(pods,"Pods")
	_pallet_cradle(p)
	_pool(Vector3(-2.72,2.45,3.13),Color(.70,.87,1),.96,4.6,.87)
	for x in [-2.7,2.72]:
		lights.mount(2, host.transform, Vector3(x+.51,3.72,3.17), Vector3(x,.27,6.23),
			Color("bce2ff"), 10., 9.3, 43., .135, .086)

func _drones():
	# Two drones work the sled. Each takes a pod to the port, goes back empty, and gives way to the other.
	var sensors:=Details.sensors()
	var enamel:=District.art_mat([],{"wear":.26})
	for i in 2:
		var d := Node3D.new()
		d.name = "Drone%d" % i
		host.add_child(d)
		_mi(Street.dish(.40,.20,.05),pearl,"Body",_at(Vector3(0,.42,0)),d)
		_mi(Geo.torus(.50,.028,40,8),_lit(Color(.35,.78,1.),2.6),"Lift",_at(Vector3(0,.52,0)),d)
		_mi(_ball(.10),_lit(Color(1.,.35,.12),2.),"Eye",_at(Vector3(0,.50,.34)),d)
		_mi(sensors,enamel,"Gimbal",Transform3D.IDENTITY,d).visibility_range_end=53.
		var load := Node3D.new()
		load.name = "Load"
		d.add_child(load)
		_pods([_at(Vector3.ZERO)],"Pod",load)
		var beam := _mi(Street.cone_mesh(.34,.10,.30),Mats.sm("relay_beam",{"form":6,"tint":Color(.3,.75,1.),"power":1.4}),"Grip",_at(Vector3(0,.12,0)),load)
		beam.name = "Grip"
		var off := .35 if i==0 else -.35
		var pick := Vector3(-2.7+off,2.55,6.4)
		var over := Vector3(-2.7+off*2.6,3.35,4.7)
		var port := Vector3(-2.7,1.66,3.05)
		var away := Vector3(-2.7-off*3.6,3.1,4.4)
		# Eleven seconds a round, the second drone half a round behind the first.
		d.position = pick
		var loop := d.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		loop.tween_callback(load.show)
		loop.tween_interval(.8)
		loop.tween_property(d,"position",over,1.7)
		loop.tween_property(d,"position",port,1.8)
		loop.tween_callback(load.hide)
		loop.tween_interval(.5)
		loop.tween_property(d,"position",away,1.7)
		loop.tween_interval(2.6)
		loop.tween_property(d,"position",pick,1.9)
		if i==1: loop.custom_step(5.5)

# ------------------------------------------------------------------ lift side
func _tables(loading):
	var tops := []
	var pucks := []
	var beams := []
	var tables := [Vector3(-3.9,0,-6.5),Vector3(-.4,0,-7.1),Vector3(3.3,0,-6.4)]
	for p:Vector3 in tables:
		tops.append(_at(p+Vector3(0,1.02,0)))
		pucks.append(_at(p))
		beams.append(_at(p+Vector3(0,.04,0)))
		Kit.col_cylinder(host,.46,.09,p+Vector3(0,1.04,0))
		Kit.col_cylinder(host,.20,.06,p+Vector3.UP*.03)
	_many(Street.dish(.46,.075,.04),pearl,tops,"Tables")
	_many(Street.dish(.20,.05,.03),dark,pucks,"TableFeet")
	_many(Street.cone_mesh(.10,.30,.98),Mats.sm("relay_beam",{"form":6,"tint":Color(1.,.55,.25),"power":.9}),beams,"TableFields")
	# A flush insert bridges the centre hole in the dished table shell.
	# Keep its cap exactly on the foot plane of the cups (1.095 m).
	var trim:=Forge.new()
	trim.paint(Color("5a3a29"),.53,.02,0.,Forge.TIMBER)
	trim.rod(Vector3.UP*1.085,Vector3.UP*1.095,.392,.409,48)
	trim.paint(Color("c59060"),.34,.71)
	trim.ring(Vector3.UP*1.093,Vector3.UP,.414,.005,48,5)
	trim.ring(Vector3.UP*1.076,Vector3.UP,.447,.009,48,5)
	trim.rod(Vector3.UP*.042,Vector3.UP*.062,.171,.151,28)
	trim.paint(Color("232d3d"),.36,.57)
	trim.rod(Vector3.UP*.97,Vector3.UP*1.033,.231,.322,36)
	trim.paint(Color("ffc572"),.31,.25,.91)
	trim.ring(Vector3.UP*.062,Vector3.UP,.127,.006,24,5)
	trim.ring(Vector3.UP*.971,Vector3.UP,.205,.011,36,5)
	trim.paint(Color("171d22"),.52,.28)
	for j in 24:
		var turn:=Basis(Vector3.UP,TAU*j/24.)
		trim.box(turn.z*.146+Vector3.UP*.061,Vector3(.012,.007,.015),turn)
	Forge.many(host,"TableFittings",trim.mesh(),District.art_mat([]),pucks,[],49.,true)
	preload("res://scripts/kessari_pavilion.gd").dress(host,tables,loading)
	Cargo.display(host,[[Cargo.BOX,Vector3(-4.75,.013,-6.1),-.2],[Cargo.BOX,Vector3(4.15,.013,-6.),.28]])

func _way():
	# Over the line between the street and the lift. LIFTS from the street, MARKET from the lift.
	_holo("holo_way_lifts",Vector3(20,5.3,.06),Vector2(6.2,1.2),Basis.IDENTITY,1.2,false)
	_holo("holo_way_market",Vector3(20,5.3,-.06),Vector2(6.2,1.2),TO_LIFT,1.2,false)
	# A path of light in the floor from the lift to the counter. It runs both ways, so it also leads back.
	var line := Exterior.curve([Vector3(19.2,.014,-34.3),Vector3(19.1,.014,-30),Vector3(17.6,.014,-24.6),Vector3(12.4,.014,-18.6),Vector3(6.,.014,-12.8),Vector3(2.2,.014,-8.6),Vector3(1.5,.014,-4.6)],72)
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var run := 0.
	for i in line.size():
		if i>0: run += line[i].distance_to(line[i-1])
		var d := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var side := d.cross(Vector3.UP)
		for j in 2:
			pos.append(line[i]+side*(j-.5)*.62)
			nor.append(Vector3.UP)
			uv.append(Vector2(j,run))
			uv2.append(Vector2(1,j))
	_mi(Exterior._surface(pos,nor,uv,uv2,line.size(),2),Mats.sm("relay_beam",{"form":4,"tint":Color(1.,.50,.18),"power":.8}),"Path")
	var toward := (Vector2(19.2,-25)-Vector2(1.5,-9)).normalized()
	var flat := Basis(Vector3(-toward.y,0,toward.x),Vector3(toward.x,0,toward.y),Vector3.UP)
	_holo("holo_floor_lifts",Vector3(8.4,.018,-17.6),Vector2(3.1,1.24),flat,.9,false)

# ------------------------------------------------------------------ the lift
func _arch(at: Vector3):
	# The way in: a rounded mouth in the finish of the docks, with a field across it.
	var mouth := [[2.30,2.30,-.10,3.4],[2.34,2.34,.06,3.4],[2.46,2.44,.28,3.3],[2.66,2.60,.55,3.2],[2.90,2.80,.76,3.1],[3.14,3.,.84,3.],[3.34,3.16,.76,3.],[3.42,3.22,.40,3.],[3.42,3.22,-.2,3.]]
	_mi(Exterior.loft(mouth,true,112),Mats.sm("relay_port",{"lanes":false,"idle":Color(.30,.76,1.),"drive":.8}),"Arch",_at(at+Vector3(0,1.95,0)))
	var quad := QuadMesh.new()
	quad.size = Vector2(4.6,4.3)
	_mi(quad,Mats.sm("forcefield",{"half_size":Vector2(2.3,2.15),"strength":.10,"col":Color(.25,.7,1.)}),"Field",_at(at+Vector3(0,2.0,.02)))

func _lift():
	# Recessed between two tall blades that carry current up to the deck above.
	_arch(Vector3.ZERO)
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	_mi(unit,Mats.boxed(dark),"Back",Transform3D(Basis.from_scale(Vector3(11.4,25.2,.4)),Vector3(0,12.5,-4.3)))
	for s in [-1.,1.]: _mi(unit,Mats.boxed(dark),"Cheek",Transform3D(Basis.from_scale(Vector3(.4,25.2,4.6)),Vector3(s*5.5,12.5,-2.2)))
	var path := PackedVector3Array()
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in 33:
		var t := i/32.
		path.append(Vector3(0,lerpf(-.1,24.6,t),-.55+.9*sin(PI*t)))
		face.append(Vector3(0,0,1))
		wide.append(1.42-.55*sin(PI*pow(t,.7)))
		thick.append(1.15-.35*t)
	var fins := []
	for s in [-1.,1.]:
		fins.append(_at(Vector3(s*4.12,0,0)))
		a.block(Vector3(s*4.3,2.1,.42),Vector3(3,4.2,.86),"metal")
	_many(Exterior.blade(path,face,wide,thick,20),Mats.sm("relay_arc",{"scales":13.,"comets":2.,"speed":.22,"drive":.9}),fins,"Blades")
	# The tube: glass, hoops, and the column of light inside.
	var axis := Vector3(0,0,-2.05)
	var tube := CylinderMesh.new()
	tube.top_radius = 2.02
	tube.bottom_radius = 2.02
	tube.height = 24.6
	tube.radial_segments = 48
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	_mi(tube,glass,"Tube",_at(axis+Vector3(0,12.3,0)))
	var core := tube.duplicate()
	core.top_radius = 1.72
	core.bottom_radius = 1.72
	_mi(core,Mats.sm("relay_beam",{"form":3,"tint":Color(.16,.60,1.),"power":.5}),"Column",_at(axis+Vector3(0,12.3,0)))
	var hoops := []
	for k in 6: hoops.append(_at(axis+Vector3(0,4.9+3.85*k,0)))
	_many(Geo.torus(2.08,.11,56,10),pearl,hoops,"Hoops")
	_many(Geo.torus(2.0,.03,56,6),_lit(Color(.5,.85,1.),3.),hoops,"HoopLights")
	_holo("holo_lifts",Vector3(0,6.75,1.7),Vector2(9.2,2.3),Basis.IDENTITY,1.5,true)
	_holo("holo_levels",Vector3(-4.72,2.2,.98),Vector2(1.62,2.18))
	_holo("holo_deliveries",Vector3(4.72,2.3,.98),Vector2(1.66,1.14))
	# Call plate.
	_mi(_ball(.06),_lit(Color(.6,.9,1.),2.6),"Call",_at(Vector3(3.02,1.3,.92)))
	lights.mount(2,host.transform,Vector3(0,3.84,.33),Vector3(0,0,3.3),Color("b5e6ff"),8.05,9.,46.,.11,.085)
	for side in [-1.,1.]:
		lights.mount(2, host.transform, Vector3(side*3.36,5.41,1.1), Vector3(side*3.85,0,7.27),
			Color("a0d6ff"), 12.55, 13.78, 47., .148,.064)
		preload("res://scripts/relay_lighting.gd").strip(host, Vector3(side*2.7,1.98,.5),
			Vector3(side*1.42,1.33,4.3), Vector2(.24,3.), Color("8cbaff"), 2.6, 5.91)
	_platform(axis)

func _platform(axis: Vector3):
	# Rides between the street and the deck above, with a stop at each end.
	var car := Node3D.new()
	car.name = "LiftPlatform"
	host.add_child(car)
	var ground := axis+Vector3(0,.30,0)
	car.position = ground
	_mi(Street.dish(1.62,.20,.08),pearl,"Disc",_at(Vector3(0,-.18,0)),car)
	_mi(Geo.torus(1.55,.035,56,8),_lit(Color(.6,.88,1.),3.4),"Edge",_at(Vector3(0,.03,0)),car)
	_mi(Street.halo(1.35),Street.glow_mat(Color(.3,.8,1.),.8),"Glow",_at(Vector3(0,.05,0)),car)
	var lamp := Kit.omni(car,Vector3(0,1.4,.3),Color(.7,.9,1),1.6,5.5)
	lamp.light_cull_mask = 0xFFFFF & ~4
	lamp.light_specular = 0.
	var ride := car.create_tween().set_loops()
	ride.tween_interval(7.)
	ride.tween_property(car,"position",ground+Vector3(0,22.5,0),8.).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ride.tween_interval(5.)
	ride.tween_property(car,"position",ground,8.).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func terrace_doors(architecture, terrace: Node3D):
	# The other end of the same lift, on the park.
	a = architecture
	if pearl==null: _finishes()
	host = _node("TerraceLift",terrace,RingCity.Tf(0,RingCity.LF,RingCity.PZ0-3))
	_arch(Vector3(0,0,.05))
	for s in [-1.,1.]: a.block(Vector3(s*3.4,2.1,.42),Vector3(1.1,4.2,.86),"metal")
	var core := CylinderMesh.new()
	core.top_radius = 1.7
	core.bottom_radius = 1.7
	core.height = 11.
	core.cap_top = false
	core.cap_bottom = false
	_mi(core,Mats.sm("relay_beam",{"form":3,"tint":Color(.20,.66,1.),"power":.7}),"Column",_at(Vector3(0,17.,-2.)))
	_holo("holo_lifts",Vector3(0,6.6,.6),Vector2(7.6,1.9),Basis.IDENTITY,1.3,false)
