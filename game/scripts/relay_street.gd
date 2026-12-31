extends RefCounted
const Cargo=preload("res://scripts/cargo_list.gd")
const Air = preload("res://scripts/local_air.gd")
## The trade canyon's architecture: two swept cliffs of ceramic and glass, a sky vault, the tram rail, bridges,
## floating canopies, street furniture and the holograms over the road. Shopfronts, signs and lights stay in
## ring_city.gd, which also hands over where the furniture goes. Swept with the tools of relay_exterior.gd.
const Exterior = preload("res://scripts/relay_exterior.gd")
const District = preload("res://scripts/relay_district.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Fittings = preload("res://scripts/relay_platform_kit.gd")
const TF := RingCity.TF
const SPAN := deg_to_rad(39.75)
const SEGS := 106
const LIFT_GAP := 5.45/TF
var host: Node3D
var globe: Node3D
var whale: Node3D
var rain: Node3D
var rain_skins: Array[ShaderMaterial] = []
var roof_map: Image
const TEXELS := 4
const MARKET_AREA := Rect2i(0,0,256*TEXELS,128*TEXELS)

func build(city: RingCity, canyon: Node3D, spots: Dictionary, loading = null):
	host = Node3D.new()
	host.name = "Street"
	canyon.add_child(host)
	# Nothing loose stands where a shop, a stair or the way out of the lift is.
	for kind in ["planters","stands","lamps","seats"]:
		spots[kind] = spots[kind].filter(func(f): return not District.taken(atan2(f.origin.x,RingCity.AY-f.origin.y)*TF,f.origin.z,3.2 if kind=="planters" else 2.))
	_cliffs()
	_vault()
	_rail()
	if loading: await loading.step()
	_bridges(spots.bridges)
	roof_map = Image.create(MARKET_AREA.size.x,MARKET_AREA.size.y,false,Image.FORMAT_RG8)
	roof_map.fill(Color.BLACK)
	_canopies()
	if loading: await loading.step()
	_furniture(spots, city.lamps)
	if loading: await loading.step()
	_holograms()
	_neon()
	_strung()
	if loading: await loading.step()
	_market_lights(city.lamps)
	_catch_basin()
	_vents()
	_whale()
	_rain(city)
	_rain_air()
	_runoff()

func _rain_air():
	# Follow the turning floor. The tram spray and lamps over the market
	# are lit by the physical lights, with no emission in the medium.
	for i in range(-3,4):
		var column:=Air.pocket(host,Vector3.ZERO,Vector3(92.,21.,40.),
			.0047,Color("a2bdda"),2.,float(i)*1.33)
		column.add_to_group(&"relay_high_fog")
		column.name="StreetRainAir%d"%i
		column.transform=District.street(76.*i,412.,0.,9.)
	var lamp_air:=Air.pocket(host,Vector3.ZERO,Vector3(19.,7.6,10.9),
		.0185,Color("e4d7c6"),2.,2.68)
	lamp_air.add_to_group(&"relay_high_fog")
	lamp_air.name="LanternRain"
	lamp_air.transform=District.street(.2,380.1,0.,3.38)

func _mi(mesh: Mesh, mat: Material, title: String, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.name = title
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else host).add_child(mi)
	return mi

func _many(mesh: Mesh, mat: Material, at: Array, title: String) -> MultiMeshInstance3D:
	if at.is_empty(): return null
	var mi := Kit.multi(host,mesh,mat,at,false)
	mi.name = title
	return mi

func _sweep(points: Array, side: float, title: String, mat: Material, out := Vector2.ZERO, from := -SPAN, to := SPAN):
	# Points are (metres into the cliff, metres above the street), low to high.
	var face := RingCity.TZ0 if side<0. else RingCity.TZ1
	var profile := PackedVector2Array()
	for p: Vector2 in points: profile.append(Vector2(TF-p.y,face+side*p.x))
	_mi(Exterior.sweep(profile,Vector2(.25,-side) if out==Vector2.ZERO else out,from,to,int(ceil(SEGS*(to-from)/(2.*SPAN)))),mat,title)

func _cliffs():
	var walls := []
	for i in 3:
		walls.append(Mats.sm("relay_facade",{"storey":[4.4,4.8,5.6][i],"bay":[11.,13.,17.][i],"lit":[.62,.50,.46][i]}))
	# Each deck runs its own colour, so a glance up says which one you are looking at.
	var runs := [Color(.10,.56,1.),Color(1.,.10,.52),Color(.06,.70,1.),Color(.50,.18,1.),Color(1.,.10,.52)]
	var noses := runs.map(func(c): return Mats.sm("relay_shell",{"haze":1.,"energy":c,"belt":Vector2(0,0),"rails":Vector2(.34,-1),"plate":24.,"hull":Color(.225,.245,.28),"flow":-160.,"drive":.9,"rail":.07,"carry":1.6}))
	var base := Mats.sm("relay_matte",{"paint":Color(.035,.045,.06),"rough":.5})
	var levels := RingCity.LEVELS
	for side in [-1.,1.]:
		for li in levels.size()-1:
			var h0: float = levels[li]
			var h1: float = levels[li+1]
			var d := li*9.
			var sill := h0+(8.6 if li==0 else 5.7)
			var head := h1-(5.6 if li<4 else 4.)
			# Behind the shopfronts.
			var lower:=[Vector2(d+.35,h0-.2),Vector2(d+.35,sill+1.)]
			if li==0 and side<0.:
				_sweep(lower,side,"ShopWall",base,Vector2.ZERO,-SPAN,105.3/TF)
				_sweep(lower,side,"ShopWall",base,Vector2.ZERO,113.3/TF,SPAN)
			else:_sweep(lower,side,"ShopWall",base)
			# The wall above swells out over them and tucks back under the next deck.
			var wall := []
			var rise: float = [5.4,4.,4.,3.4,5.][li]
			for k in 19:
				var t := .5-.5*cos(PI*k/18.)
				var out := pow(maxf(0.,1.-pow(absf(2.*t-1.),2.5)),1./2.5)
				wall.append(Vector2(d+.3-rise*out,lerpf(sill,head,t)))
			if li==0 and side<0.:
				# Open for the lift, which stands in the recess between its blades.
				_sweep(wall,side,"Wall0",walls[0],Vector2.ZERO,-SPAN,-LIFT_GAP)
				_sweep(wall,side,"Wall0",walls[0],Vector2.ZERO,LIFT_GAP,SPAN)
			else: _sweep(wall,side,"Wall%d" % li,walls[li%3])
			if li==0: continue
			# Deck edge: one rolled nose with the deck's own light in it.
			var n := d-9.
			_sweep([Vector2(n+.6,h0-6.),Vector2(n-1.9,h0-4.7),Vector2(n-3.6,h0-3.),Vector2(n-4.3,h0-1.7),Vector2(n-4.1,h0-.7),Vector2(n-3.3,h0-.12),Vector2(n-2.4,h0)],side,"Nose",noses[li])
			# The deck light, turned over in the wet street.
			_sweep([Vector2(n-4.3,-h0-3.6),Vector2(n-4.3,-h0+7.)],side,"NoseMirror",Mats.sm("relay_mirror",{"plain":true,"tint":runs[li],"energy":1.25}))
			_sweep([Vector2(n-2.4,h0),Vector2(d+.4,h0)],side,"Deck",base,Vector2(-1,0))

func _vault():
	var arch := PackedVector2Array()
	for k in 21:
		var t := k/20.
		arch.append(Vector2(TF-(178.+21.*sin(PI*t)),lerpf(286.,RingCity.TZ1+44.,t)))
	_mi(Exterior.sweep(arch,Vector2(1,0),-SPAN,SPAN,SEGS),Mats.sm("relay_sky"),"SkyVault")

func _rail():
	# The beams themselves, the trains and the stations are in relay_transit.gd.
	# Each support is one leaf standing on its point, as wide at the rail as the load needs.
	var path := Exterior.curve([Vector3(0,-.1,0),Vector3(0,3,0),Vector3(0,7,0),Vector3(0,10.3,0)],22)
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in path.size():
		var t := float(i)/(path.size()-1)
		face.append(Vector3(0,0,1))
		wide.append(lerpf(.55,3.8,pow(t,2.2))+.35*exp(-t*9.))
		thick.append(lerpf(.42,.9,t))
	var at := []
	for j in range(-26,27):
		var f := RingCity.Tf(j*1.5,TF,430)
		at.append(f)
		at.append(f*Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,-.02)))
	_many(Exterior.blade(path,face,wide,thick,16),Mats.sm("relay_arc",{"scales":4.,"comets":1.,"speed":.7,"drive":.5}),at,"RailLeaves")

func _bridges(at: Array):
	if at.is_empty(): return
	# A closed glass gallery on one long blade, hooped every eleven metres.
	var path := PackedVector3Array()
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in 25:
		var t := i/24.
		path.append(Vector3(0,-1.4+2.6*sin(PI*t),lerpf(-116.,116.,t)))
		face.append(Vector3.DOWN)
		wide.append(4.9)
		thick.append(.75)
	_many(Exterior.blade(path,face,wide,thick,18),Mats.sm("relay_arc",{"scales":22.,"comets":3.,"speed":.35,"drive":.8}),at,"BridgeDecks")
	var skin := []
	for i in 25:
		var t := i/24.
		skin.append([4.5,3.,lerpf(-116.,116.,t),2.3,.9+2.6*sin(PI*t)])
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.3,.6,.85,.13)
	glass.roughness = .06
	glass.metallic_specular = .8
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.rim_enabled = true
	_many(Exterior.loft(skin,true,28),glass,at,"BridgeGlass")
	var hoop := PackedVector3Array()
	var out := PackedVector3Array()
	var hw := PackedFloat32Array()
	var ht := PackedFloat32Array()
	for i in 41:
		var a := TAU*i/40.
		hoop.append(Vector3(4.6*cos(a),3.1*sin(a),0))
		out.append(Vector3(cos(a),sin(a),0))
		hw.append(.34)
		ht.append(.16)
	var ring := Exterior.blade(hoop,out,hw,ht,10)
	var hoops := []
	for f: Transform3D in at:
		for i in range(1,21):
			var t := i/21.
			hoops.append(f*Transform3D(Basis.IDENTITY,Vector3(0,.9+2.6*sin(PI*t),lerpf(-116.,116.,t))))
	_many(ring,Mats.sm("relay_arc",{"scales":6.,"comets":1.,"speed":.4,"drive":.9}),hoops,"BridgeHoops")

func _canopies():
	# Leaves of shade that hang over both walks, each on the field of a single post.
	var path := Exterior.curve([Vector3(-9.4,7.0,0),Vector3(-5,7.75,0),Vector3(0,8.05,0),Vector3(5,7.75,0),Vector3(9.4,7.0,0)],26)
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in path.size():
		var t := float(i)/(path.size()-1)
		var body := pow(sin(PI*clampf(t,.012,.988)),.45)
		face.append(Vector3.DOWN)
		wide.append(.5+2.6*body)
		thick.append(.05+.15*body)
	var leaves := []
	var posts := []
	for j in range(-10,11):
		var f := RingCity.Tf(j*1.5,TF-RingCity.PAVING,430)
		for s in [-1.,1.]:
			for k in 5:
				var x := -39.9+k*19.95
				posts.append(f*Transform3D(Basis.IDENTITY,Vector3(x-9.2,0,s*60.3)))
				if j==0 and k==1 and s<0.: continue        # the tea house has its own roof
				leaves.append(f*Transform3D(Basis(Vector3.RIGHT,s*.10),Vector3(x,0,s*58.)))
				if abs(j)<=1:
					# Project the sections of the actual tilted wing, including
					# the shift along z caused by its pitch about the deck.
					for n in range(1,path.size()):
						var half_width := (wide[n-1]+wide[n])*.5*cos(.10)
						var h := (path[n-1].y+path[n].y)*.5
						var z:float = s*(58.+h*sin(.10))
						var base := j*District.FACET+x
						_shelter(base+path[n-1].x,base+path[n].x,z-half_width,z+half_width,h+.12)
	_many(Exterior.blade(path,face,wide,thick,18),Mats.sm("relay_arc",{"scales":9.,"comets":1.,"speed":.25,"drive":.45}),leaves,"Canopies").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var up := Exterior.curve([Vector3(0,-.05,0),Vector3(0,1.6,0),Vector3(0,4.2,0),Vector3(0,6.1,0)],16)
	face.clear()
	wide.clear()
	thick.clear()
	for i in up.size():
		var t := float(i)/(up.size()-1)
		face.append(Vector3(0,0,1))
		wide.append(lerpf(.13,.045,pow(t,1.4))+.10*exp(-t*14.))
		thick.append(lerpf(.10,.035,t)+.08*exp(-t*14.))
	_many(Exterior.blade(up,face,wide,thick,12),Mats.sm("relay_arc",{"scales":3.,"comets":1.,"speed":.6,"drive":1.}),posts,"Posts")
	var tip := SphereMesh.new()
	tip.radius = .11
	tip.height = .22
	tip.radial_segments = 12
	tip.rings = 6
	var tips := []
	for f: Transform3D in posts: tips.append(f*Transform3D(Basis.IDENTITY,Vector3(0,6.32,0)))
	_many(tip,Mats.fixture(Color(.3,.6,.9),.3,0.,Color(.55,.85,1.),3.),tips,"PostLights")

## A dished form afloat on its own light: planters, tables, stools and stands share it at different sizes.
static func dish(r: float, h: float, lip := .08) -> ArrayMesh:
	return Geo.lathe(PackedVector2Array([Vector2(.02,0),Vector2(r*.34,.01*h),Vector2(r*.66,h*.18),Vector2(r*.90,h*.52),Vector2(r,h*.88),Vector2(r*.985,h),Vector2(r-lip,h*.985),Vector2(r-lip*1.6,h*.9),Vector2(.02,h*.9)]),40)

static func halo(r: float) -> ArrayMesh:
	# A flat ring of light, brightest at the middle radius. UV.x across.
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in 49:
		var a := TAU*i/48.
		for j in 2:
			var q: float = r*[.25,1.35][j]
			pos.append(Vector3(cos(a)*q,0,sin(a)*q))
			nor.append(Vector3.UP)
			uv.append(Vector2(j,i/48.))
			uv2.append(Vector2(1,j))
	return Exterior._surface(pos,nor,uv,uv2,49,2)

static func glow_mat(tint: Color, power := .5) -> ShaderMaterial:
	return Mats.sm("relay_beam",{"form":5,"tint":tint,"power":power})

# Threaded mounting collar, access catches, radial fins and a wash light.
# The original light discs stay visible as the finer cladding is culled.
static func _street_base(radius:float,y:float,display:bool)->Mesh:
	var f:=Forge.new()
	var top:=Vector3.UP*y
	var tint:=Color("ff9455") if display else Color("6ce1e6")
	f.paint(Fittings.FRAME,.47,.32)
	f.rod(Vector3.ZERO,Vector3.UP*(.12 if display else .54),radius*.6,radius*.51,32)
	f.paint(Fittings.COPPER,.34,.7)
	f.ring(Vector3.UP*.125,Vector3.UP,radius*.595,.029,32,5)
	f.ring(top-Vector3.UP*.083,Vector3.UP,radius,.018,40,5)
	f.paint(Fittings.STEEL,.39,.51)
	f.ring(top-Vector3.UP*.012,Vector3.UP,radius*.985,.026,40,5)
	for j in 16:
		var turn:=Basis(Vector3.UP,j*TAU/16.)
		var p:=top+turn*Vector3(0,-.164,radius*1.002)
		f.paint(Fittings.FRAME,.48,.17)
		f.bevel(p,Vector3(radius*.303,.12,.039),turn,.006)
		f.paint(Fittings.ALLOY,.36,.56)
		f.box(p+turn*Vector3(0,.034,.021),Vector3(radius*.29,.009,.008),turn)
		f.paint(tint,.32,.09,.84)
		for k in 3:
			f.panel(p+turn*Vector3((k-1)*radius*.085,-.006,.021),Vector2(radius*.065,.022),turn)
		if j%2==0:
			f.paint(Fittings.COPPER,.36,.64)
			var heel:=turn.z*radius*.55+Vector3.UP*.129
			f.rod(heel,heel+Vector3.UP*.048,.052,.041,8)
	if display:
		# Raise the centre pad to the actual height of the purchase slots.
		f.paint(Fittings.FRAME,.49,.14)
		f.rod(Vector3.UP*.91,Vector3.UP*1.024,1.362,1.321,36)
		f.paint(Fittings.STEEL,.38,.55)
		f.ring(Vector3.UP*1.019,Vector3.UP,1.321,.009,36,5)
		for k in 6:
			var p:=Basis(Vector3.UP,k*TAU/6.)*Vector3(0,1.024,1.036)
			f.paint(Fittings.STEEL,.37,.57)
			f.rod(p,p+Vector3.UP*.056,.169,.146,18)
			f.paint(tint,.31,.14,1.18)
			f.ring(p+Vector3.UP*.047,Vector3.UP,.155,.008,18,4)
		for s:float in [-1.,1.]:
			var post:=Vector3(radius*.845*s,1.015,0)
			f.paint(Fittings.STEEL,.34,.62)
			f.rod(post,post+Vector3.UP*2.071,.051,.033,10)
			f.paint(Fittings.COPPER,.31,.69)
			f.rod(post,post+Vector3.UP*.19,.084,.068,10)
			f.rod(post+Vector3.UP*1.942,post+Vector3.UP*2.104,.063,.087,10)
	else:
		# Irrigation deck and segmented collar around the lumen-tree trunk.
		f.paint(Fittings.FRAME,.69,.05)
		f.rod(top-Vector3.UP*.11,top-Vector3.UP*.076,2.29,-1.,36)
		for j in 36:
			var turn:=Basis(Vector3.UP,j*TAU/36.)
			f.paint(Fittings.STEEL,.48,.51)
			f.box(top+turn*Vector3(0,-.066,1.459),Vector3(.06,.022,1.533),turn)
		f.paint(Fittings.COPPER,.34,.64)
		for r in [.63,2.183]:
			f.ring(top-Vector3.UP*.055,Vector3.UP,r,.025,40,6)
	return f.mesh()

func _furniture(spots: Dictionary, lamps):
	var pearl := Mats.std(Color(.44,.49,.57),.3,.25)
	pearl.clearcoat_enabled = true
	pearl.clearcoat = .5
	var lift := func(at: Array, y: float) -> Array: return at.map(func(f): return f*Transform3D(Basis.IDENTITY,Vector3(0,y,0)))
	# Planters and lumen trees.
	_many(dish(2.5,1.),pearl,lift.call(spots.planters,.42),"Planters")
	Forge.many(host,"Irrigation",_street_base(2.5,1.42,false),District.art_mat([]),spots.planters,[],76.,false,0.,190.)
	_many(halo(2.),glow_mat(Color(.1,.75,.9),.5),lift.call(spots.planters,.03),"PlanterGlow")
	var stems := []
	var shells := [[],[]]
	for n in spots.planters.size():
		var f: Transform3D = spots.planters[n]
		for k in 3:
			var a: float = TAU*k/3.+n*1.3
			stems.append(f*Transform3D(Basis(Vector3.UP,a),Vector3(0,1.2,0)))
			var tip := Vector3(cos(-a)*1.75,5.3+.5*sin(n*2.+k*2.4),sin(-a)*1.75)
			var size := 1.5+.35*sin(n*3.1+k*1.7)
			shells[n%2].append(f*Transform3D(Basis.from_scale(Vector3(size,size*.62,size)),tip))
			shells[n%2].append(f*Transform3D(Basis.from_scale(Vector3(size,size*.55,size)*.66),tip+Vector3(0,.75,0)))
	var path := Exterior.curve([Vector3(0,0,0),Vector3(.12,1.3,0),Vector3(.7,2.9,0),Vector3(1.75,4.1,0)],14)
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in path.size():
		var t := float(i)/(path.size()-1)
		face.append(Vector3(1,.3,0).normalized())
		wide.append(lerpf(.17,.04,t))
		thick.append(lerpf(.12,.03,t))
	_many(Exterior.blade(path,face,wide,thick,10),Mats.solid(Color(.10,.14,.17),.4,.3),stems,"Stems")
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 24
	ball.rings = 12
	_many(ball,Mats.sm("relay_bloom",{}),shells[0],"LeavesTeal")
	_many(ball,Mats.sm("relay_bloom",{"inner":Color(.09,.02,.13),"tip":Color(.85,.30,1.)}),shells[1],"LeavesViolet")
	# Stands retain the lens, cell and tonic purchase positions on the
	# centre pad. Six sealed samples sit on the surrounding plinths.
	_many(dish(1.75,1.02,.32),pearl,spots.stands,"Stands")
	_many(halo(1.7),glow_mat(Color(1.,.5,.2),.55),lift.call(spots.stands,.04),"StandGlow")
	var roof := Geo.lathe(PackedVector2Array([Vector2(.02,0),Vector2(1.5,.02),Vector2(2.1,.12),Vector2(2.16,.2),Vector2(1.7,.34),Vector2(.02,.5)]),40)
	_many(roof,pearl,lift.call(spots.stands,3.05),"StandRoofs")
	_many(Geo.torus(1.42,.035,40,8),Mats.fixture(Color(.9,.6,.3),.3,0.,Color(1.,.68,.38),2.6),lift.call(spots.stands,3.03),"StandLamps")
	var wares:={Cargo.CITRUS:[],Cargo.BREW:[],Cargo.WATER:[]}
	Forge.many(host,"StandHardware",_street_base(1.75,1.02,true),District.art_mat([[Vector3(0,2.71,0),4.1,Color("ffcca6"),1.32]]),spots.stands,[],82.,false,0.,190.)
	for spot in spots.stands:
		lamps.mount(2, spot, Vector3(.66, 2.96, -.82), Vector3(0, 1., .5),
			Color("ffd194"), 3.22, 5.5, 53., .105)
		Cargo.stand(host,spot,[[Cargo.CELL,Vector3(-.33,1.025,0.)],[Cargo.LENS,Vector3(.33,1.025,0.)],[Cargo.TONIC,Vector3(0.,1.025,.53)]],Vector3(0,1.42,0))
		for k in 6:
			var rot:=Basis(Vector3.UP,k*TAU/6.)
			var id:int=[Cargo.CITRUS,Cargo.BREW,Cargo.WATER][k%3]
			wares[id].append(spot*Transform3D(rot,rot*Vector3(0,1.08,1.036)))
	var catalogue:=preload("res://scripts/cargo_models.gd").new()
	var finish:=Mats.sm("cargo_finish")
	for id:int in wares:
		Forge.many(host,"Sample"+str(id),catalogue.get_mesh(id),finish,wares[id],[],54.,false,0.,70.)
	var bench:=Forge.new()
	Fittings.bench(bench,Vector3.ZERO,3.4,.731,.526)
	bench.paint(Color("a8e6ff"),.38,.08,.97)
	bench.box(Vector3(0,.416,0),Vector3(3.09,.016,.528))
	Forge.many(host,"Seats",bench.mesh(),District.art_mat([]),spots.seats,[],121.,false,0.,185.)
	# Street light: rings that hang in the air. Under each, the pool it throws.
	_many(Geo.torus(.85,.045,48,8),Mats.fixture(Color(.7,.8,.9),.3,0.,Color(1.,.86,.70),3.),lift.call(spots.lamps,6.),"LampRings")
	_many(Geo.torus(1.02,.09,48,8),pearl,lift.call(spots.lamps,6.04),"LampHousings")
	var lamp:=Forge.new()
	for k in 12:
		var b:=Basis(Vector3.UP,TAU*k/12.)
		lamp.paint(Fittings.FRAME,.43,.36)
		lamp.box(b*Vector3(0,5.998,1.003),Vector3(.117,.137,.291),b)
		lamp.paint(Fittings.COPPER,.33,.62)
		lamp.rod(b*Vector3(0,5.929,1.021),b*Vector3(0,5.909,1.021),.038,.03,8)
	Forge.many(host,"LampSplices",lamp.mesh(),District.art_mat([]),spots.lamps,[],61.,false,0.,145.)
	for f in spots.lamps:
		lamps.mount(2, f, Vector3.UP * 5.92, Vector3.ZERO, Color("ffe4c6"), 9.6, 12., 52., .19, .13)

func _holograms():
	# The world below, with the relay riding over it. Hung in the gap between the hover lanes.
	globe = Node3D.new()
	globe.name = "Globe"
	globe.transform = RingCity.Tf(-3.3,TF-100.,430)
	host.add_child(globe)
	var ball := SphereMesh.new()
	ball.radius = 21.
	ball.height = 42.
	ball.radial_segments = 64
	ball.rings = 32
	_mi(ball,Mats.sm("relay_globe",{"power":.70}),"World",globe)
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for half in 2:
		pos.clear()
		nor.clear()
		uv.clear()
		uv2.clear()
		for i in 33:
			var a := PI*i/32.+PI*half
			for j in 2:
				pos.append(Vector3(cos(-a)*25.5,(j-.5)*3.75,sin(-a)*25.5))
				nor.append(Vector3(cos(-a),0,sin(-a)))
				uv.append(Vector2(i/32.,1.-j))
				uv2.append(Vector2(1,j))
		var band := _mi(Exterior._surface(pos,nor,uv,uv2,33,2),Mats.sm("relay_holo",{"art":load("res://assets/ui/signs/holo_band.png"),"energy":.84,"depth":0.,"lines":26.,"flip_back":false}),"Band%d" % half,globe)
		band.rotation_degrees = Vector3(0,0,0)
	var orbit := Node3D.new()
	orbit.name = "Orbit"
	orbit.rotation = Vector3(.42,0,.30)
	globe.add_child(orbit)
	_mi(Geo.torus(29.,.10,128,6),Mats.fixture(Color(.1,.25,.4),.4,0.,Color(.3,.75,1.),2.2),"Track",orbit)
	var mark := Node3D.new()
	orbit.add_child(mark)
	var small := _mi(Geo.torus(2.,.22,48,8),Mats.fixture(Color(.4,.25,.1),.4,0.,Color(1.,.62,.22),3.),"RelayMark",mark)
	small.position = Vector3(29,0,0)
	small.rotation_degrees = Vector3(90,0,0)
	var spin := mark.create_tween().set_loops()
	spin.tween_property(mark,"rotation:y",TAU,46.).from(0.)
	var turn := globe.create_tween().set_loops()
	turn.tween_property(globe.get_node("Band0"),"rotation:y",-TAU,70.).from(0.)
	turn.parallel().tween_property(globe.get_node("Band1"),"rotation:y",-TAU,70.).from(0.)
	# Projector: a cone of light up from the tram rail.
	var cone := _mi(cone_mesh(1.2,15.,64.),Mats.sm("relay_beam",{"form":6,"tint":Color(.18,.6,1.),"power":.37}),"Projector",globe)
	cone.position = Vector3(0,-87,0)

func _quads(list: Array, cells: Vector2, flip: bool) -> ArrayMesh:
	# Every sign of one sheet in one mesh. Each entry: angle, height, z, size, yaw, cell. Flipped ones hang below.
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for e in list:
		var f := RingCity.Tf(e[0],TF-e[1]*(-1. if flip else 1.),e[2])*Transform3D(Basis(Vector3.UP,e[4]),Vector3.ZERO)
		var c := Vector2(e[5]%int(cells.x),e[5]/int(cells.x))
		var k := pos.size()
		for q in [[-.5,-.5],[.5,-.5],[-.5,.5],[.5,.5]]:
			# In the water a sign draws out into a streak, so its image is hung taller than it is.
			pos.append(f*Vector3(q[0]*e[3].x*(1.25 if flip else 1.),q[1]*e[3].y*(-2.3 if flip else 1.),0))
			nor.append(f.basis.z)
			uv.append((c+Vector2(.5+q[0],.5-q[1]))/cells)
			uv2.append(Vector2(fposmod(sin(e[0]*91.7+e[1]*3.1)*437.5,1.),0))
		if flip: idx.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))
		else: idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _neon():
	# Blade signs stand off both walls, thick at street level and thinning toward the vault. Long ones run along
	# the deck edges. Each has a shop, a deck or a hall behind it. The street below shows every one again.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2077
	var blades := []
	var longs := []
	var per := 180./(PI*TF)
	for side in [-1.,1.]:
		var face: float = RingCity.TZ0 if side<0. else RingCity.TZ1
		for li in 4:
			var h0: float = RingCity.LEVELS[li]
			var h1: float = RingCity.LEVELS[li+1]
			var x: float = -1050.+rng.randf()*14.
			while x<1050.:
				var phi := x*per
				var near := absf(phi)<9.
				if rng.randf()<(.80 if near else .5):
					var tall: float = [9.6,14.,17.,20.][li]*rng.randf_range(.72,1.18)*(1.7 if li>0 and rng.randf()<.22 else 1.)
					var wide := tall/3.01
					var h: float = h0+[11.2,9.,9.,10.][li]+tall*.5+rng.randf()*maxf(0.,h1-h0-tall-19.)
					# The tea house keeps its corner to itself, and so do the lift doors.
					if not (side<0. and li==0 and x>-48. and x<16.):
						blades.append([phi,h,face+side*li*9.-side*(5.9+wide*.5),Vector2(wide,tall),PI*.5*(1. if x<0. else -1.),rng.randi()%12])
				x += rng.randf_range(11.,30.) if near else rng.randf_range(26.,60.)
			if li>0:
				x = -900.+rng.randf()*50.
				while x<900.:
					var w := rng.randf_range(16.,27.)
					if not (li==1 and (absf(x)<26. if side<0. else x>-200. and x<30.)): longs.append([x*per,h0-3.1,face+side*(li-1)*9.-side*5.4,Vector2(w,w*.25),0. if side<0. else PI,rng.randi()%8])
					x += rng.randf_range(48.,150.)
	for sheet in [["neon_blades",Vector2(6,2),blades,1.95],["neon_wide",Vector2(2,4),longs,1.69]]:
		var art := load("res://assets/ui/signs/%s.png" % sheet[0])
		var tubes := Mats.sm("relay_neon",{"art":art,"cells":sheet[1],"energy":sheet[3]})
		tubes.render_priority = -4         # one mesh for the whole street, so it cannot be sorted sign by sign
		_mi(_quads(sheet[2],sheet[1],false),tubes,sheet[0].to_pascal_case())
		_mi(_quads(sheet[2],sheet[1],true),Mats.sm("relay_mirror",{"art":art,"cells":sheet[1],"energy":2.26}),sheet[0].to_pascal_case()+"Mirror")

func _strung():
	# Cables cross the street under the first bridges and carry small lamps, the way any market does it.
	var path := PackedVector3Array()
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	var sag := func(t: float) -> float: return 27.2-10.*4.*t*(1.-t)
	for i in 41:
		var t := i/40.
		path.append(Vector3(0,sag.call(t),lerpf(-96.,96.,t)))
		face.append(Vector3.UP)
		wide.append(.045)
		thick.append(.045)
	var cable := Exterior.blade(path,face,wide,thick,6)
	var at := []
	var lamps := [[],[],[]]
	var n := 0
	# Each hangs in a gap between two shops.
	for phi in [-9.7,-7.9,-6.6,-5.135,-3.79,-2.11,-1.0,.75,1.93,3.534,4.7,6.1,7.6,9.3]:
		var f := RingCity.Tf(phi,TF,430)*Transform3D(Basis(Vector3.UP,.16*sin(phi*3.)),Vector3.ZERO)
		at.append(f)
		at.append(f*Transform3D(Basis(Vector3.UP,.05),Vector3(1.2,-.7,0)))
		for i in 23:
			var t := (i+1.)/24.
			lamps[(i+n)%3].append(f*Transform3D(Basis.IDENTITY,Vector3(0,sag.call(t)-.62,lerpf(-96.,96.,t))))
		n += 1
	_many(cable,Mats.solid(Color(.02,.022,.028),.6,.2),at,"Cables")
	var ball := CapsuleMesh.new()
	ball.radius = .24
	ball.height = .86
	ball.radial_segments = 12
	ball.rings = 4
	for i in 3:
		var tint: Color = [Color(1.,.16,.50),Color(.12,.74,1.),Color(1.,.62,.16)][i]
		_many(ball,Mats.sm("relay_brew",{"tint":tint,"power":1.18}),lamps[i],"StreetLamps%d" % i)

func _market_lights(lamps):
	# The only anchors are the weather drum and the vending bank. Nothing
	# stands on the walk to the tram. Lamps and their images share centres.
	var f := Forge.new()
	f.at = District.street(0.,0.)
	var left := Vector3(-9.5,7.45,381.)
	var right := Vector3(9.02,7.16,379.5)
	var images := []
	# One continuous folded shade for both lamp sizes. The cap, cord
	# and tassel remain in their existing metal and fabric batch.
	var skins:=[]
	var hues:=[]
	var paper:=Forge.new()
	var folds:=[]
	for j in 25:
		var angle:=(j-12)*.098
		folds.append(Vector2(cos(angle)*(1.+.02*(j%2)),sin(angle)*1.15))
	paper.paint(Color.WHITE,.68,0.,2.21)
	paper.turned(Vector3.ZERO,folds,28)
	for p in [left,right]:
		f.paint(District.STEEL,.34,.65)
		f.rod(Vector3(p.x,4.1 if p.x<0. else 2.1,p.z),p+Vector3.UP*.16,.079,.049,10)
		f.paint(Color(.67,.33,.13),.35,.66)
		f.rod(p-Vector3.UP*.23,p+Vector3.UP*.06,.104,.104,10)
		f.paint(District.WARM,.4,0.,2.2)
		f.ball(p+Vector3.UP*.15,Vector3.ONE*.092,10,5)
	var last := left
	for i in range(1,33):
		var t := i/32.
		var p := left.lerp(right,t)-Vector3.UP*(4.*.83*t*(1.-t))
		f.paint(Color(.19,.16,.14),.54,.24)
		f.rod(last,p,.022,.022,6,false)
		last = p
		if i not in [3,5,9,12,15,19,21,25,28,30]: continue
		var warm := i in [5,12,21,28]
		var radius := .258 if warm else .332
		var centre := p-Vector3.UP*(.5+radius*1.2)
		if i in [12,19]:
			_lantern_spill(lamps,f.at,centre,radius,warm)
		f.rod(centre+Vector3.UP*radius,p,.015,.015,6,false)
		skins.append(f.at*Transform3D(Basis.from_scale(Vector3.ONE*radius),centre))
		hues.append(Color(1. if warm else 0.,0.,0.,1.))
		f.paint(Color(.34,.12,.055),.46,.35)
		for s in [-1.,1.]:
			f.ring(centre+Vector3.UP*(radius*.64*s),Vector3.UP,.832*radius,.012,16,4)
			var cap:Vector3 = centre+Vector3.UP*(radius*1.065*s)
			f.rod(cap-Vector3.UP*.027,cap+Vector3.UP*.027,radius*.50,radius*.50,12)
		var tail := centre-Vector3.UP*(radius*1.12)
		f.rod(tail,tail-Vector3.UP*.16,.014,.014,6)
		f.paint(Color(.72,.175,.085),.67)
		f.rod(tail-Vector3.UP*.14,tail-Vector3.UP*.34,.026,.052,8)
		if warm and i != 12:
			lamps.mount(2, f.at, centre - Vector3.UP * .32, centre * Vector3(1., 0., 1.),
				Color("ff9c55"), 4.7, 8.6, 56., .16 if i == 28 else 0., .17)
		images.append([rad_to_deg(centre.x/TF),centre.y,centre.z,Vector2(radius*4.6,4.65),.08,1 if warm else 0])
	f.place(host,"MarketLights",District.art_mat([]),85.,true).layers |= RingCity.StreetLights.MIRROR
	var stock:=Mats.sm("relay_exchange_lantern",{"market":true,"fibre":preload("res://assets/surfaces/rough_linen_diff_1k.jpg")})
	Forge.many(host,"MarketShades",paper.mesh(),stock,skins,hues,85.,false,0.,160.,&"street_reflector")
	var mat := Mats.sm("relay_mirror",{"bulb":true,"energy":2.48})
	_mi(_quads(images,Vector2(2,1),true),mat,"MarketReflections").visibility_range_end = 85.
	# The brightest boxes make a short broken reflection, aligned to the
	# real face of each bay. Reuse the two-colour lantern shader and atlas.
	var row_glow:=[]
	for bay in District.night_bays():
		var dx:=sin(float(bay[2]))
		var dz:=cos(float(bay[2]))
		var distance:=1.48 if bay[5] else .32
		row_glow.append([rad_to_deg((bay[0]+dx*distance)/TF),2.11,bay[1]+dz*distance,Vector2(bay[3]*1.44,3.73),bay[2],0 if bay[4]==0 else 1])
	_mi(_quads(row_glow,Vector2(2,1),true),Mats.sm("relay_mirror",{"bulb":true,"energy":1.46}),"NightWindowReflections").visibility_range_end=139.

func _lantern_spill(lamps, frame: Transform3D, bulb: Vector3, radius: float, warm: bool) -> void:
	# Use the street light pool for the two close lamps. Offset each source
	# so the cap and tassel can cast a shadow through the rain.
	var axis := Vector3(.16 if warm else -.18,-1.,.11).normalized()
	var source := bulb+Vector3(-.072 if warm else .092,-radius*1.17,-.046)
	lamps.mount(2,frame,source,source+axis,Color("ffbe69") if warm else Color("ff7649"),
			3.46 if warm else 2.87,8.8,44.,.115 if warm else 0.,2.14 if warm else 1.45)

func _catch_basin():
	# Flush service cover where the short cross-drain meets the path.
	# Its address also masks the water in relay_pools.gdshaderinc.
	var f := Forge.new()
	var origin:=District.street(.035,375.42)
	# Cast insert is 1.305 m across. Preserve the width of the channel.
	f.at = origin.scaled_local(Vector3.ONE*.75)
	f.paint(Color(.075,.084,.089),.81,.14)
	f.rod(Vector3(0,-.01,0),Vector3(0,.004,0),.87,.87,48)
	f.paint(Color(.39,.39,.365),.54,.76)
	f.turned(Vector3.ZERO,[Vector2(.846,.003),Vector2(.83,.014),Vector2(.658,.014),Vector2(.64,.006)],48)
	f.paint(Color(.235,.27,.285),.48,.77)
	f.turned(Vector3.ZERO,[Vector2(.627,.005),Vector2(.612,.013),Vector2(.508,.013),Vector2(.493,.006)],48)
	f.paint(Color(.56,.535,.49),.31,.88)
	f.ring(Vector3(0,.011,0),Vector3.UP,.798,.008,48,5)
	f.ring(Vector3(0,.012,0),Vector3.UP,.606,.007,48,5)
	for i in 16:
		var t := Basis(Vector3.UP,i*TAU/16.)
		var p := t.z*.718
		# Paired lifting sockets interrupt the knurled bearing ring.
		if i==4 or i==12:
			f.paint(Color(.145,.14,.13),.65,.37)
			f.bevel(p+Vector3.UP*.014,Vector3(.152,.014,.073),t)
			f.paint(Color(.57,.56,.535),.27,.86)
			f.box(p+Vector3.UP*.026,Vector3(.026,.015,.08),t)
			continue
		f.paint(District.DARK,.61,.49)
		f.rod(p+Vector3.UP*.013,p+Vector3.UP*.016,.045,.045,10)
		f.paint(Color(.56,.53,.49) if i%5 else Color(.41,.269,.173),.39,.79 if i%5 else .25)
		f.rod(p+Vector3.UP*.015,p+Vector3.UP*.023,.026,.026,6)
		f.paint(Color(.405,.43,.414),.48,.65)
		for j in 3:
			var angle:=Basis(Vector3.UP,(j-1)*.11)
			var cl:=t*angle
			f.box(cl*Vector3(0,.014,.55),Vector3(.021,.014,.072),cl*Basis(Vector3.UP,.54))
	for i in range(-5,6):
		var x := i*.088
		var width := 2.*sqrt(.249-x*x)
		f.paint(Color(.36,.385,.38),.47,.61)
		f.bevel(Vector3(x,.009,0),Vector3(.045,.017,width),Basis.IDENTITY,.005)
	f.paint(Color(.27,.30,.32),.4,.56)
	f.bevel(Vector3(0,.016,0),Vector3(1.014,.014,.094),Basis.IDENTITY,.005)
	f.at=origin
	for side in [-1.,1.]:
		f.paint(Color(.32,.36,.35),.4,.65)
		f.box(Vector3(side*.129,.005,3.838),Vector3(.044,.014,6.424))
		for j in 4:
			var z := 1.55+j*1.56
			f.bevel(Vector3(side*.135,.011,z),Vector3(.082,.019,.19))
	var ferrule:=Mats.sm("relay_ironwork",{
		"metal_scan":load("res://assets/surfaces/metal_plate_02_diff_1k.jpg"),
		"metal_slope":load("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg")})
	f.place(host,"CatchBasin",ferrule,65.)
	# Retrofitted steel flanges sit flush with the existing plinth. Only
	# the shallow foot and fixings project beyond the weather drum.
	var shoe:=Forge.new()
	shoe.paint(Color(.099,.104,.101),.81,.08)
	shoe.rod(Vector3.DOWN*.01,Vector3.UP*.013,1.073,1.069,48)
	shoe.paint(Color(.316,.33,.317),.54,.73)
	shoe.turned(Vector3.ZERO,[Vector2(1.06,.011),Vector2(1.054,.027),Vector2(1.039,.033),Vector2(.974,.033),Vector2(.959,.046),Vector2(.939,.052)],48)
	shoe.paint(Color(.55,.54,.51),.31,.86)
	shoe.ring(Vector3.UP*.046,Vector3.UP,.957,.008,48,5)
	for i in 12:
		var arm:=Basis(Vector3.UP,i*TAU/12.)
		var bolt:=arm.z*1.007
		shoe.paint(Color(.146,.151,.141),.59,.32)
		shoe.rod(bolt+Vector3.UP*.032,bolt+Vector3.UP*.039,.034,.034,10)
		shoe.paint(Color(.455,.443,.423),.36,.76)
		shoe.rod(bolt+Vector3.UP*.038,bolt+Vector3.UP*.057,.023,.022,6)
		if i%2==0:
			shoe.paint(Color(.29,.28,.256),.52,.7)
			shoe.rod(arm.z*.935+Vector3.UP*.108,bolt+Vector3.UP*.033,.022,.016,6)
	var seats:=[]
	for point in District.COLUMN_SPOTS:
		seats.append(District.street(point[0],point[1],point[2]))
	Forge.many(host,"WeatherFeet",shoe.mesh(),ferrule,seats,[],46.)

func _vents():
	# Steam from the floor, lit by whichever sign is nearest.
	var soft := Gradient.new()
	soft.set_color(0,Color(1,1,1,.55))
	soft.set_color(1,Color(1,1,1,0))
	var puff := GradientTexture2D.new()
	puff.gradient = soft
	puff.width = 64
	puff.height = 64
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(.5,.5)
	puff.fill_to = Vector2(1,.5)
	var skin := StandardMaterial3D.new()
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.vertex_color_use_as_albedo = true
	skin.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	skin.albedo_texture = puff
	skin.proximity_fade_enabled = true
	skin.proximity_fade_distance = .8
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7,1.7)
	quad.material = skin
	var vents:=[]
	var n := 0
	for spot in [[-.95,346.],[-.62,415.],[.42,352.],[.9,398.],[1.6,351.],[-1.8,349.],[-2.6,408.],[2.7,412.],[-.25,508.],[1.2,511.],[-3.6,352.],[3.9,349.],[-.173,382.4]]:
		var p := GPUParticles3D.new()
		p.amount = 16
		p.lifetime = 4.2
		p.preprocess = 4.
		p.visibility_aabb = AABB(Vector3(-4,-1,-4),Vector3(8,11,8))
		var tint: Color = Color(1.,.64,.35) if spot[1]==382.4 else [Color(1.,.35,.66),Color(.36,.74,1.),Color(1.,.62,.40)][n%3]
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.,.18,1.])
		fade.colors = PackedColorArray([Color(tint*.55,0.),Color(tint*.55,.20),Color(tint*.25,0.)])
		var ramp := GradientTexture1D.new()
		ramp.gradient = fade
		var grow := Curve.new()
		grow.add_point(Vector2(0,.35))
		grow.add_point(Vector2(1,1.9))
		var size := CurveTexture.new()
		size.curve = grow
		var motion := ParticleProcessMaterial.new()
		motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		motion.emission_box_extents = Vector3(.8,.02,.25)
		motion.direction = Vector3.UP
		motion.spread = 9
		motion.initial_velocity_min = .9
		motion.initial_velocity_max = 1.6
		motion.gravity = Vector3(.12,.05,.05)
		motion.scale_curve = size
		motion.color_ramp = ramp
		p.process_material = motion
		p.draw_pass_1 = quad
		p.transform = RingCity.Tf(spot[0],TF-RingCity.PAVING-.05,spot[1])
		# Project each emitter onto the walkable paving facet, rather
		# than following the ring's smooth curve through the pavement.
		vents.append(District.street(deg_to_rad(float(spot[0]))*TF,spot[1]))
		host.add_child(p)
		n += 1
	var grill:=Forge.new()
	grill.paint(Fittings.FRAME,.58,.24)
	grill.bevel(Vector3(0,.006,0),Vector3(1.816,.023,.648),Basis.IDENTITY,.004)
	for side:float in [-1.,1.]:
		grill.paint(Fittings.ALLOY,.39,.66)
		grill.box(Vector3(0,.021,side*.303),Vector3(1.823,.017,.039))
		grill.box(Vector3(.861*side,.021,0),Vector3(.076,.017,.57))
		for i in 3:
			var pin:=Vector3(.861*side,.029,(i-1)*.242)
			grill.paint(Fittings.COPPER,.34,.65)
			grill.rod(pin,pin+Vector3.UP*.008,.023,-1.,6)
	for j in 23:
		grill.paint(Fittings.STEEL,.44,.67)
		grill.box(Vector3((j-11)*.072,.019,0),Vector3(.034,.025,.559),Basis(Vector3.BACK,.176))
	Forge.many(host,"VapourGrilles",grill.mesh(),District.art_mat([]),vents,[],63.,false,0.,180.)

func _whale():
	# Nose toward +x. Body, flukes, fins and dorsal in one mesh; the swimming is in relay_whale.gdshader.
	whale = Node3D.new()
	whale.name = "Whale"
	host.add_child(whale)
	var parts := []
	var path := PackedVector3Array()
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in 61:
		var s := i/60.
		var body := pow(sin(PI*pow(clampf(s*.965+.012,0.,1.),.62)),.86)
		path.append(Vector3(32.-61.*s,-.6+2.2*s*s-1.1*sin(PI*minf(s*2.4,1.)),0))
		face.append(Vector3.DOWN)
		wide.append(maxf(.35,5.3*body*lerpf(1.,.55,s)))
		thick.append(maxf(.45,5.7*body*lerpf(1.,.72,s)))
	parts.append(Exterior.blade(path,face,wide,thick,40))
	for side in [-1.,1.]:
		# Pectoral fin, then one half of the flukes.
		parts.append(_fin([Vector3(15.,-3.2,side*4.),Vector3(12.6,-5.2,side*8.4),Vector3(8.4,-6.,side*13.),Vector3(3.2,-5.4,side*17.2)],[2.1,2.2,1.6,.15],[.6,.4,.25,.06]))
		parts.append(_fin([Vector3(-27.6,1.5,side*.1),Vector3(-30.2,1.7,side*4.),Vector3(-33.2,1.9,side*8.4),Vector3(-37.4,2.2,side*12.2)],[2.1,2.6,1.9,.12],[.55,.34,.2,.05]))
	parts.append(_fin([Vector3(-6.,4.2,0),Vector3(-8.2,5.6,0),Vector3(-10.6,6.5,0)],[1.9,1.1,.1],[.4,.25,.05],Vector3(0,0,1)))
	var skin := Mats.sm("relay_whale",{"power":1.05})
	for i in parts.size(): _mi(parts[i],skin,"Part%d" % i,whale)
	# It rises from the far end, passes over the market and goes down the other way, about two minutes a pass.
	var swim := whale.create_tween().set_loops()
	swim.tween_method(func(u: float): _swim(u,skin),0.,1.,128.)
	swim.custom_step(48.)          # well under way when the street is first seen

func _swim(u: float, skin: ShaderMaterial):
	var at := func(v: float) -> Vector3:
		return RingCity.A(lerpf(17.,-19.,v),TF-(66.+8.*sin(v*TAU*1.5)),430.+30.*sin(v*TAU*1.25+.6))
	var p: Vector3 = at.call(u)
	var d: Vector3 = (at.call(u+.004)-p).normalized()
	var up := (Vector3(0,Station.AY,p.z)-p).normalized()
	var right := d.cross(up).normalized()
	whale.transform = Transform3D(Basis(d,right.cross(d),right).rotated(d,.16*sin(u*TAU*2.5)).scaled(Vector3.ONE*1.45),p)
	skin.set_shader_parameter("fade",smoothstep(0.,.07,u)*smoothstep(1.,.93,u))

func _fin(points: Array, half: Array, thickness: Array, out := Vector3.UP) -> ArrayMesh:
	var path := Exterior.curve(points,18)
	var face := PackedVector3Array()
	var wide := PackedFloat32Array()
	var thick := PackedFloat32Array()
	for i in path.size():
		var u := float(i)/(path.size()-1)*(half.size()-1)
		var k := mini(int(u),half.size()-2)
		face.append(out)
		wide.append(lerpf(half[k],half[k+1],smoothstep(0.,1.,u-k)))
		thick.append(lerpf(thickness[k],thickness[k+1],u-k))
	return Exterior.blade(path,face,wide,thick,14)

# Rasterise the fixed roofs once. Red is the roof height in 20 m units,
# green the coverage, so filtering across a drip edge preserves height.
func _shelter(x0:float,x1:float,z0:float,z1:float,h:float):
	var lo:=Vector2i(roundi(x0*TEXELS),roundi(z0*TEXELS))
	var hi:=Vector2i(roundi(x1*TEXELS),roundi(z1*TEXELS))
	var region:=Rect2i(lo+MARKET_AREA.size/2,hi-lo).intersection(MARKET_AREA)
	if region.has_area():roof_map.fill_rect(region,Color(h/20.,1.,0.))

func _curved_roof(x:float,z:float,r:Vector2,exponent:float,h:float,rise:float):
	for i in range(roundi((x-r.x)*TEXELS),roundi((x+r.x)*TEXELS)):
		var u:=absf((i+.5)/TEXELS-x)/r.x
		var k:=pow(maxf(0.,1.-pow(u,exponent)),1./exponent)
		_shelter(float(i)/TEXELS,float(i+1)/TEXELS,z-k*r.y,z+k*r.y,h+rise*k)

# Local GPU particles at the low edge of each canopy. Standing rain is
# already masked by its roof map. Drips leave the gutter just outside it.
func _runoff():
	var motion:=ParticleProcessMaterial.new()
	motion.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents=Vector3(.31,.016,.044)
	motion.direction=Vector3.DOWN
	motion.spread=9.
	motion.initial_velocity_min=.09
	motion.initial_velocity_max=.38
	motion.gravity=Vector3(.22,-9.8,.14)
	var quad:=QuadMesh.new()
	quad.size=Vector2(.011,.047)
	var skin:=StandardMaterial3D.new()
	skin.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.albedo_color=Color(.67,.83,1.,.47)
	skin.metallic=.27
	skin.roughness=.15
	skin.emission_enabled=true
	skin.emission=Color(.25,.39,.54)
	skin.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
	quad.material=skin
	for kind in ["noodle","wash","parts","seeds","clinic","arcade","velvet"]:
		var site:Array=District.PLAN[kind][0]
		for side in [-1.,1.]:
			var p:=GPUParticles3D.new()
			p.name="EaveDrips"
			p.local_coords=true
			p.amount=17
			p.lifetime=.79
			p.randomness=.46
			p.visibility_aabb=AABB(Vector3(-.7,-3.29,-.4),Vector3(1.4,3.4,.8))
			p.visibility_range_end=24.
			p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.draw_pass_1=quad
			p.process_material=motion
			p.transform=District.street(site[0],site[1],site[2]).translated_local(
				Vector3(side*(District.SIZE[kind].x*.5-.81),3.21,District.awning_depth(kind)+.16))
			host.add_child(p)
			p.add_to_group(&"relay_runoff")

func _rain(city:RingCity):
	_curved_roof(District.TEA_SITE.x,District.TEA_SITE.z-430.25,District.TEA_EAVE,2.9,4.02,.44)
	for p in District.COLUMN_SPOTS:
		if absf(p[0])<126.:
			_curved_roof(p[0],p[1]-430.,Vector2.ONE*District.COLUMN_EAVE,2.,3.50,.48)
	for kind in District.PLAN:
		if kind=="stalls":continue
		for entry in District.PLAN[kind]:
			if absf(entry[0])>120.:continue
			var w:float=District.SIZE[kind].x*.5-.26
			var z:float=entry[1]-430.
			_shelter(entry[0]-w,entry[0]+w,z-District.awning_depth(kind),z+.15,3.51)
			_shelter(entry[0]-w,entry[0]+w,z,z+District.SIZE[kind].y,3.8)
	for bay in District.night_bays():
		if not bay[5]:continue
		var edge:float=bay[0]+signf(bay[2])*1.72
		var z:float=bay[1]-430.
		_shelter(minf(edge,bay[0]),maxf(edge,bay[0]),z-bay[3]*.5,z+bay[3]*.5,3.53)
	for stall in District.PLAN["stalls"]:
		if absf(stall[0])<100.:
			_shelter(stall[0]-9.14,stall[0]+9.14,stall[1]-430.53,stall[1]-427.36,5.36)
	# The station deck is solid. Keep the openings between track beams.
	for side:float in [-1.,1.]:
		_shelter(-128.,128.,side*3.5-.95,side*3.5+.95,11.55)
		_shelter(6.,82.,side*7.32-2.2,side*7.32+2.2,12.75)
	roof_map.generate_mipmaps()
	var cover:=ImageTexture.create_from_image(roof_map)
	roof_map=null
	city.M["deckway"].set_shader_parameter("street_canopy",cover)
	var aggregate:=preload("res://assets/surfaces/worn_asphalt_disp_1k.jpg")
	city.M["deckway"].set_shader_parameter("pool_relief",aggregate)
	city.waves.bind(city.M["deckway"],.04)
	var mirror:=Mats.shader("res://shaders/relay_mirror.gdshader")
	for child in host.get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial and child.material_override.shader==mirror:
			child.material_override.set_shader_parameter("street_canopy",cover)
			child.material_override.set_shader_parameter("pool_relief",aggregate)
			city.waves.bind(child.material_override,.04)
	rain = Node3D.new()
	rain.name = "ScrubRain"
	host.add_child(rain)
	# Nearby world-locked drops disintegrate at the same point as their
	# surface waves. Keep the long-exposure shells for the distant haze.
	var beads := MultiMeshInstance3D.new()
	beads.name = "Market drops"
	var grid := MultiMesh.new()
	grid.transform_format = MultiMesh.TRANSFORM_3D
	grid.mesh = QuadMesh.new()
	grid.instance_count = 22*22+2*12*12
	for i in grid.instance_count: grid.set_instance_transform(i,Transform3D.IDENTITY)
	grid.custom_aabb = AABB(Vector3(-11.,-12.,-11.),Vector3(22.,24.,22.))
	beads.multimesh = grid
	beads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drops := Mats.sm("relay_drops",{"street_canopy":cover})
	beads.material_override = drops
	rain_skins.append(drops)
	rain.add_child(beads)
	for shell in [[6.5,.004,.11,.17],[13.,.007,.15,.12],[27.,.013,.24,.10],[58.,.026,.46,.08]]:
		var pos := PackedVector3Array()
		var nor := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for i in 49:
			var a: float = TAU*i/48.
			for j in 2:
				var y: float = [-16.,24.][j]
				pos.append(Vector3(cos(a)*shell[0],y,sin(a)*shell[0]))
				nor.append(Vector3(cos(a),0,sin(a)))
				uv.append(Vector2(i/48.*TAU*shell[0],y))
				uv2.append(Vector2(1,j))
		var skin:=Mats.sm("relay_rain",{"width":shell[1],"gap":shell[2],"power":shell[3],"street_canopy":cover})
		rain_skins.append(skin)
		_mi(Exterior._surface(pos,nor,uv,uv2,49,2),skin,"Rain%d" % int(shell[0]),rain)

## The rain keeps pace with the eye. ring_city.gd calls this while the street is in view.
func tick(eye: Vector3):
	var phi := atan2(eye.x,Station.AY-eye.y)
	rain.transform = Transform3D(Station.ring_basis(phi),eye)
	var polar:=Vector3(phi,Vector2(eye.x,Station.AY-eye.y).length(),eye.z-430.)
	for skin in rain_skins:skin.set_shader_parameter("eye_polar",polar)

static func cone_mesh(r0: float, r1: float, h: float) -> ArrayMesh:
	# Open cone about +y. UV.x round, UV.y 1 at the foot and 0 at the top.
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in 49:
		var a := TAU*i/48.
		for j in 5:
			var t := j/4.
			var r := lerpf(r0,r1,t)
			pos.append(Vector3(cos(a)*r,h*t,sin(a)*r))
			nor.append(Vector3(cos(a),0,sin(a)))
			uv.append(Vector2(i/48.,1.-t))
			uv2.append(Vector2(1,t))
	return Exterior._surface(pos,nor,uv,uv2,49,5)
