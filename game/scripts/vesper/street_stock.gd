extends Node3D
## A few shared metre-scale shop assemblies. A block stores just the mounting
## transforms until a camera approaches. Display stock is not collectible.
const Batch = preload("res://scripts/vesper/batch.gd")
const F = preload("res://scripts/relay_forge.gd")
const Works = preload("res://scripts/relay_works.gd")
const Night = preload("res://scripts/relay_night_row.gd")
const Cellar = preload("res://scripts/prop_cellar.gd")
const Bakery = preload("res://scripts/meridian_bakery.gd")
const Market = preload("res://scripts/exchange_stalls.gd")
const Goods = preload("res://scripts/street_goods.gd")
const Print = preload("res://scripts/prop_print.gd")
const Task = preload("res://scripts/task_lighting.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const CHARCOAL := Color("172330")
const CHROME := Color("a1adb4")
const COPPER := Color("cb8a47")
const CREAM := Color("eadcba")
const OAK := Color("8c4928")
const TEAL := Color("12545b")
const AMBER := Color("ffbe75")
const ICE := Color("68f0eb")
enum { CHINA, DRINKS, GIFT, OPTICS, FLORIST, COFFEE, BREAD, BROILER, TAPS, SPIRITS, NOODLES, VEND, LANTERN, ENTRY, TILL,
	HOOD, RACK, FASCIA, SERVICE, SASH, SILL, LIGHTBOX, SOFFIT, END_CHANNEL, GUARD, STANDARD, CRATE, BAG, COUNT }
const LOADS := [preload("res://assets/vesper/plastic_crate_01/plastic_crate_01_1k.gltf"),
	preload("res://assets/vesper/trashbag/trashbag_1k.gltf")]

var _parts: Dictionary
var _pieces := PackedInt32Array()
var _poses: Array[Transform3D] = []
var _lamp_inks := {}
var _live := {}
var _last := Vector3.INF

func setup(parts: Dictionary) -> void:
	name = "StreetDisplays"
	_parts = parts
	# Build one reusable template per near block during the initial load.
	if parts.size() < COUNT:
		for kind in COUNT:
			if not parts.has(kind):
				_prepare(kind)
				break

func mount(kind: int, pose: Transform3D, light_ink:=Color.TRANSPARENT) -> void:
	if light_ink.a>0.: _lamp_inks[_poses.size()] = light_ink
	_poses.append(pose)
	_pieces.append(kind)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var at := to_local(camera.global_position)
	if at.distance_squared_to(_last) < 1.: return
	_last = at
	if _live.is_empty() and (at.y > 65. or absf(at.x - 96.) > 150. or absf(at.z - 96.) > 150.): return
	for i in _poses.size():
		var pose := _poses[i]
		var delta := at - pose.origin
		var kind := _pieces[i]
		var reach := 54. if kind == LANTERN or kind == ENTRY else 35.
		if kind >= SASH and kind < GUARD: reach = 20.
		if kind >= CRATE: reach = 16.
		if _live.has(i):
			if delta.length_squared() > (reach + 4.) * (reach + 4.) or (kind < GUARD and delta.dot(pose.basis.z) < -5.):
				_live[i].queue_free()
				_live.erase(i)
		elif delta.length_squared() < reach * reach and (kind >= GUARD or delta.dot(pose.basis.z) > -2.):
			_prepare(kind)
			var mi := MeshInstance3D.new()
			mi.mesh = _parts[kind][0]
			mi.material_override = _parts[kind][1]
			if _lamp_inks.has(i):
				mi.material_override = _fitting(kind,_lamp_inks[i])
			mi.transform = pose
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in [TILL,BROILER,NOODLES,TAPS,COFFEE] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_live[i] = mi
			if kind==ENTRY:
				# Both route displays share a single etched cover material.
				Kit.mi(mi,_parts[kind][2],_parts[kind][3]).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if kind==TILL: preload("res://scripts/vesper/counter_orders.gd").hang(mi)
			if kind>=CRATE:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if pose.origin.y < .15:
					Kit.mi(mi,_parts[kind][2],_parts[kind][3],Y*.003,Vector3.ZERO,Vector3.ONE,false)
				continue
			# Only live, close-up cases compete for the station's four lights.
			# The actual beam follows its fitting when the world shifts origin.
			if kind == BROILER:
				Task.mount(mi,mi.material_override,Vector3(.06,1.018,.322),Vector3(0,.14,0),
					Color("ffd39e"),2.18,2.35,58.,.115,Color("ac6839"),1.58)
			elif kind in [NOODLES,TAPS,SPIRITS,COFFEE,BREAD]:
				Task.mount(mi,mi.material_override,Vector3(.14,1.30,.68),Vector3(0,.05,0),
					Color("ffd09a"),2.75,2.9,52.,.16,Color("b28152"),1.76)
			elif kind <= FLORIST:
				Task.mount(mi,mi.material_override,Vector3(0,2.75,.81),Vector3(0,1.06,.23),
					Color("daebff") if kind == OPTICS else Color("ffd6ac"),2.55,3.1,54.,.18,Color("9e785c"),1.57)
			if kind == BROILER or kind == NOODLES:
				var spots := [Transform3D(Basis.IDENTITY,Vector3(-.28,.31,.0)),
					Transform3D(Basis.IDENTITY,Vector3(.12,.32,.02))]
				F.many(mi,"Steam",_parts[kind][2],_parts[kind][3],spots,
						[Color(.17,.83,0,0),Color(.69,.74,0,0)],40.,false,1.)

func _prepare(kind: int) -> void:
	if _parts.has(kind): return
	if kind>=CRATE:
		# Both glTFs have a single mesh at the origin, resting on the XZ plane.
		var model: Node = LOADS[kind-CRATE].instantiate()
		var piece: MeshInstance3D = model.find_children("*","MeshInstance3D",true,false)[0]
		var contact := PlaneMesh.new()
		contact.size = Vector2(.93,1.11) if kind == CRATE else Vector2(1.29,1.23)
		var shade := ShaderMaterial.new()
		shade.shader = preload("res://shaders/vesper/crate_contact.gdshader")
		shade.set_shader_parameter("flexible",kind==BAG)
		_parts[kind] = [piece.mesh,piece.get_active_material(0),contact,shade]
		model.free()
		return
	var f := F.new()
	var shelf := kind <= FLORIST or kind == ENTRY
	var lamps := [[Vector3(-.82, 2.31 if shelf else .93, .86), 3.5, AMBER, 2.3],
			[Vector3(.89, 1.43 if shelf else .62, .73), 3.0, Color("daf7ff"), 2.2]]
	var settings := {"wear":.33, "grime":.24, "shop_print":preload("res://assets/ui/prints/counter.png")}
	if kind >= SASH:
		lamps = []
		if kind == SILL or kind == END_CHANNEL:
			lamps = [[Vector3(.37,.88,.62),2.37,Color("c9ecfd"),.61]]
		settings.wear = .72
		settings.grime = .47
	elif kind in [HOOD,RACK,FASCIA,SERVICE]:
		lamps = [[Vector3(-.37,.85,.94),2.3,Color("ffe2b7"),1.47]]
		settings.grime = .48
		settings.wear = .63
	if kind in [FLORIST, OPTICS, BROILER]:
		settings.print_sheet = preload("res://assets/ui/prints/market.png")
		settings.street_stock = true
	match kind:
		CHINA, DRINKS, GIFT:
			Night.window(f, kind)
			settings.display_case = kind
		OPTICS, FLORIST: _cabinet(f, kind)
		COFFEE: _coffee(f)
		BREAD:
			f.at.origin = Vector3(0., -Bakery.TOP, 1.661)
			Bakery._tray(f, -.56, 0)
			Bakery._tray(f, .56, 1)
		BROILER: _grill(f)
		TAPS: _tap(f)
		SPIRITS: _cellar(f)
		NOODLES: _pots(f)
		VEND: _vending(f)
		LANTERN: _lantern(f)
		ENTRY: _threshold(f)
		TILL: _till(f)
		HOOD: _extractor(f)
		RACK: _stemware(f)
		FASCIA: _nosing(f)
		SERVICE: _service_hatch(f)
		SASH: _sash(f)
		SILL: _sill(f)
		LIGHTBOX: _lightbox(f)
		SOFFIT: _soffit(f)
		END_CHANNEL: _end_channel(f)
		GUARD: _guard(f)
		STANDARD: _standard(f)
	var item := [Batch.near_mesh(f), Works.lit(lamps,settings)]
	if kind==ENTRY:
		var faces:=F.new()
		var rake:=Basis(X,.22)
		for s:float in [-1.,1.]:
			# Deck directory on the left, transit map on the right.
			Print.display(faces,7 if s<0. else 9,Vector3(s*2.74,2.98,.409)+rake.z*.089,1.128,.536,rake)
		item.append(Batch.near_mesh(faces))
		item.append(Mats.sm("vesper/route_screen",{"panel_faces":preload("res://assets/ui/panel_faces.png")}))
	if kind in [STANDARD,GUARD,SOFFIT]: item.append({})
	if kind in [BROILER, NOODLES]:
		var plume := QuadMesh.new()
		plume.size = Vector2(.73,1.17)
		plume.center_offset = Y * .585
		item.append(plume)
		item.append(Mats.sm("relay_steam", {"power":.19,"tint":Color("f8e8c5")}))
	_parts[kind] = item

func _fitting(kind: int, ink: Color) -> ShaderMaterial:
	# Local strips follow the stock mesh, including instanced undersides.
	# Reuse one finish per colour, so a sodium lamp in the harbour never
	# leaves a blue return on its retaining ring. Only three dies use this.
	var finishes: Dictionary = _parts[kind][2]
	if not finishes.has(ink):
		var strips := []
		for side: float in [-1.,1.]:
			if kind == STANDARD:
				var a := Y*.82+X*.216*side
				var b := Y*.82+Z*.206*side
				var pan := Y*6.802+X*.147*side+Z*2.03
				strips.append([a-Z*.183,a+Z*.183,.029,.32,ink,1.86])
				strips.append([b-X*.193,b+X*.193,.029,.32,ink,1.86])
				strips.append([pan-Z*.77,pan+Z*.77,.058,.47,ink,1.83])
			elif kind == GUARD:
				for x: float in [-3.1,0.,3.1]:
					var p := X*x+Y*.82+Z*.088*side
					strips.append([p-X*.071,p+X*.071,.023,.22,ink,1.65])
			else:
				var spot := X*2.4*side-Y*.218+Z*1.16
				var glass := ink.lerp(Color("ffdbb0"),.18).darkened(.16)
				strips.append([spot-X*1.56,spot+X*1.56,.061,1.22,glass,1.62])
				var rim := X*2.45*side-Y*.244+Z*2.022
				strips.append([rim-X*2.41,rim+X*2.41,.018,.31,ink.darkened(.17),1.56])
		finishes[ink] = Mats.tubes(_parts[kind][1].duplicate(),strips)
	return finishes[ink]

# A single fitted wood insert for a whole row. Bake the shaded grain and
# reduced polish at the fixed bottle feet once, using the same centres as
# the glass. The routed perimeter drops into the supporting board.
static func _bottle_insert(f: F, top: Vector3, span: Vector2, feet: PackedVector2Array, radius: float) -> void:
	var cols := ceili(span.x / (radius*.52))
	var rows := ceili(span.y / (radius*.52))
	var half_span := span*.5
	for j in rows+1:
		for i in cols+1:
			var uv := span*Vector2(float(i)/cols-.5,float(j)/rows-.5)
			var pos := top + Vector3(uv.x,0.,-uv.y)
			var d := INF
			for foot in feet:
				d = minf(d,foot.distance_squared_to(Vector2(pos.x,pos.z)))
			var occlusion := 1.-smoothstep(radius*.8,radius*1.74,sqrt(d))
			if i==0 or j==0 or i==cols or j==rows:
				pos.y -= .004
			f.paint(OAK.darkened(occlusion*.49),.46+.35*occlusion,0.,0.,F.TIMBER)
			var k := f._pos.size()
			f._v(pos,Y,uv,half_span)
			if i>0 and j>0:
				var a := k-cols-2
				f._idx.append_array(PackedInt32Array([a,k-1,a+1,a+1,k-1,k]))

static func _till(f: F) -> void:
	# Small item scale reads across the counter. Keep the front of the
	# nameplate clear and seat everything on the same stainless worktop.
	f.paint(CHARCOAL,.59,.11)
	f.bevel(Vector3(0,.019,.04),Vector3(1.39,.038,.39),Basis.IDENTITY,.008)
	f.paint(COPPER,.31,.73)
	f.bevel(Vector3(0,.052,.09),Vector3(1.314,.028,.241),Basis.IDENTITY,.005)
	for s: float in [-1.,1.]:
		var post := X*.496*s+Z*.028
		f.paint(CHARCOAL,.64,.09)
		f.rod(post+Y*.065,post+Y*.07,.052,.049,12)
		f.bevel(post+Y*.107,Vector3(.119,.016,.11),Basis.IDENTITY,.004)
		f.paint(COPPER,.31,.73)
		f.rod(post+Y*.069,post+Y*.102,.028,.023,12)
		f.rod(post+Y*.069,post+Y*.081,.047,.033,12)
		for side: float in [-1.,1.]:
			var lock := Vector3(.615*s,.066,.09+.079*side)
			f.paint(CHARCOAL,.46,.18)
			f.rod(lock,lock+Y*.002,.015,-1.,8)
			f.paint(CHROME,.41,.61)
			f.rod(lock+Y*.002,lock+Y*.006,.011,-1.,6)
	# Glazed cruets with stainless spouts, grouped in a shallow oak tray.
	var tray := Vector3(-.989,0.,.071)
	f.paint(CHARCOAL,.71)
	f.bevel(tray+Y*.003,Vector3(.458,.006,.316),Basis.IDENTITY,.002)
	f.paint(OAK,.47,0.,0.,F.TIMBER)
	f.bevel(tray+Y*.0205,Vector3(.465,.029,.324),Basis.IDENTITY,.007)
	for side: float in [-1.,1.]:
		f.bevel(tray+Vector3(0,.048,.154*side),Vector3(.465,.035,.015),Basis.IDENTITY,.004)
		f.bevel(tray+Vector3(.225*side,.048,0),Vector3(.015,.035,.293),Basis.IDENTITY,.004)
		for dx: float in [-.195,.195]:
			f.paint(COPPER,.34,.61)
			var stud := tray+Vector3(dx,.05,.161*side)
			f.rod(stud,stud+Z*.003*side,.005,-1.,7)
		f.paint(OAK,.47,0.,0.,F.TIMBER)
	var feet := PackedVector2Array()
	for i in 3:
		var p := tray+Vector3((i-1)*.138,.038,.04 if i==1 else -.031)
		feet.append(Vector2(p.x,p.z))
		var h := .136+i*.029
		f.paint(CHARCOAL,.64)
		f.rod(p,p+Y*.006,.054,.055,14,false)
		f.paint([Color("983e20"),Color("244749"),Color("e6bf70")][i],.19,.12)
		f.turned(p,[Vector2(.055,.006),Vector2(.059,.018),Vector2(.055,h),
			Vector2(.03,h+.026),Vector2(.022,h+.056)],14)
		f.paint(COPPER,.31,.56)
		f.ring(p+Y*(h+.046),Y,.025,.0035,12,4)
		f.paint(CHROME,.22,.74)
		f.rod(p+Y*(h+.052),p+Y*(h+.078),.029,-1.,12)
		f.rod(p+Y*(h+.076),p+Y*(h+.112)+X*.039,.007,-1.,8)
		Print.wrap(f,i+1,p+Y*.037,.060,.076,2.21,-1.,10)
	_bottle_insert(f,tray+Y*.038,Vector2(.444,.302),feet,.053)
	# Angled payment terminal and a stack of hand-thrown side plates.
	f.paint(CHARCOAL,.32,.25)
	f.bevel(Vector3(.825,.005,.257),Vector3(.228,.01,.262),Basis.IDENTITY,.003)
	f.paint(TEAL,.36,.23)
	f.bevel(Vector3(.825,.049,.257),Vector3(.235,.078,.274))
	f.paint(CHARCOAL,.32,.25)
	var turn := Basis(X,-.87)
	var screen := Vector3(.825,.124,.257)
	f.bevel(screen,Vector3(.218,.286,.046),turn,.012)
	Print.display(f,7,screen+turn.z*.024,.196,.242,turn)
	for i in 4:
		# The foot of the next plate rests on the 24 mm inner floor.
		var p := Vector3(1.086,.024*i,.298)
		f.paint(CREAM,.2)
		f.turned(p,[Vector2(.068,0),Vector2(.071,.016),Vector2(.122,.049),
			Vector2(.12,.052),Vector2(.071,.024),Vector2(0,.024)],18)
		f.paint(TEAL,.24)
		f.ring(p+Y*.047,Y,.121,.004,18,4)
	# The rolled pressure jaws pinch the paper against the black rail.
	f.paint(CHARCOAL,.31,.63)
	f.bevel(Vector3(.518,-.069,.562),Vector3(.629,.053,.042),Basis.IDENTITY,.008)
	for j in 3:
		var clip := Vector3(.339+j*.172,-.069,.585)
		f.paint(CHROME,.26,.72)
		f.rod(clip-X*.031+Y*.011+Z*.009,clip+X*.031+Y*.011+Z*.009,.008,-1.,10)
		f.paint(COPPER,.34,.61)
		f.bevel(clip+Z*.011,Vector3(.041,.051,.009),Basis(X,.38),.003)
		f.rod(clip-X*.022-Y*.017+Z*.006,clip+X*.022-Y*.017+Z*.006,.006,-1.,10)
		for side:float in [-1.,1.]:
			f.bevel(clip+X*.024*side+Y*.012+Z*.003,Vector3(.006,.017,.021),Basis.IDENTITY,.002)
	# Porcelain chopstick caddy and lacquered chopsticks behind the trays.
	var cup := Vector3(.995,0.,-.171)
	f.paint(TEAL,.21)
	f.turned(cup,[Vector2(.074,0),Vector2(.082,.019),Vector2(.091,.222),
		Vector2(.08,.222),Vector2(.072,.035),Vector2(.0,.035)],18)
	f.paint(CREAM,.22)
	f.ring(cup+Y*.197,Y,.089,.009,18,4)
	for i in 17:
		var off := Basis(Y,i*2.4).z*(.017+.003*i)
		var tip := cup+off*1.48+Y*(.324+.014*sin(i*4.19))
		f.paint(OAK if i%3 else CREAM,.46,0.,0.,F.TIMBER)
		f.rod(cup+Y*.035+off*.51,tip,.004,.006,6)
		f.paint(CHARCOAL,.29)
		f.rod(tip-off*.112-Y*.028,tip,.0065,-1.,6)

static func _extractor(f: F) -> void:
	# The folded hood stops directly above the broiler. The bank of
	# tilted baffle filters drains into a brass grease trough.
	f.paint(CHARCOAL,.52,.49)
	f.bevel(Vector3(0,.152,-.001),Vector3(1.89,.279,.026),Basis.IDENTITY,.005)
	f.bevel(Vector3(0,.163,.355),Vector3(1.93,.302,.71),Basis.IDENTITY,.026)
	f.bevel(Vector3(0,.461,.128),Vector3(.683,.511,.26))
	f.paint(CHROME,.35,.73)
	for i in 4:
		f.bevel(Vector3(0,.324+i*.105,.128),Vector3(.711,.024,.282),Basis.IDENTITY,.008)
	f.bevel(Vector3(0,.188,.692),Vector3(1.97,.231,.342),Basis(X,-.29),.021)
	f.bevel(Vector3(0,.022,.864),Vector3(2.01,.122,.097))
	for s: float in [-1.,1.]:
		f.bevel(Vector3(s*.975,.113,.433),Vector3(.053,.305,.881))
		f.bevel(Vector3(s*.485,.009,.347),Vector3(.94,.026,.679))
		f.paint(CHARCOAL,.57,.57)
		for i in 17:
			f.box(Vector3(s*(.066+i*.052),-.012,.338),Vector3(.029,.039,.59),Basis(Z,-.48))
		f.paint(COPPER,.35,.7)
		f.rod(Vector3(s*.941,.037,.911),Vector3(s*.941,.037,.933),.028,-1.,8)
		f.paint(CHROME,.41,.62)
	f.paint(CHARCOAL,.47,.65)
	f.bevel(Vector3(0,-.042,.761),Vector3(1.89,.061,.116))
	f.paint(AMBER,.25,.1,1.73)
	f.box(Vector3(0,-.077,.754),Vector3(1.77,.016,.051))
	# Hinged lower grease tray. The clips reach around the trough and can
	# swing clear of the two filters without obscuring the gauge.
	for x:float in [-.591,.591]:
		f.paint(Color("765e49"),.45,.72)
		f.bevel(Vector3(x,-.016,.916),Vector3(.084,.097,.024),Basis.IDENTITY,.007)
		f.rod(Vector3(x-.055,-.006,.932),Vector3(x+.055,-.006,.932),.014,-1.,8)
		f.box(Vector3(x,-.057,.872),Vector3(.058,.024,.103))
		_screw(f,Vector3(x,.013,.929),.009,x*4.)
	f.paint(COPPER,.42,.66)
	f.rod(Vector3(-1.,-.045,.087),Vector3(1.,-.045,.087),.022,-1.,12)
	for i in 4:
		var p := Vector3(.20+i*.177,-.049,.087)
		f.ring(p,Y.cross(Z),.036,.006,12,5)
		f.paint(OAK,.45,0.,0.,F.TIMBER)
		f.rod(p-Y*.033,p-Y*.201,.018,.013,9)
		f.paint(CHROME,.27,.74)
		f.rod(p-Y*.201,p-Y*.304,.008,-1.,7)
		if i%2:
			f.ball(p-Y*.344,Vector3(.052,.072,.025),10,6)
		else:
			f.bevel(p-Y*.364,Vector3(.083,.126,.013),Basis(X,.21),.005)
	# A small analog temperature gauge and illuminated rocker switches.
	var dial := Vector3(-.744,.193,.84)
	f.paint(CHARCOAL,.5,.56)
	f.rod(dial,dial+Z*.056,.097,-1.,20)
	f.paint(CREAM,.46,.08)
	f.rod(dial+Z*.056,dial+Z*.062,.079,-1.,20)
	for i in 13:
		var direction := Basis(Z,2.22-.37*i).y
		f.paint(CHARCOAL if i<10 else Color("9f3021"),.55)
		f.rod(dial+direction*(.048 if i%3==0 else .058)+Z*.064,
			dial+direction*.071+Z*.064,.0027,-1.,5,false)
	f.paint(Color("8c291e"),.26)
	f.rod(dial+Z*.068,dial+Vector3(.039,.05,.068),.006,.003,7)
	for i in 3:
		f.paint(ICE if i==0 else CHARCOAL,.42,.08,.68 if i==0 else 0.)
		f.bevel(Vector3(.52+i*.094,.185,.877),Vector3(.066,.091,.059),Basis(X,-.3),.007)

static func _stemware(f: F) -> void:
	f.paint(CHARCOAL,.55,.39)
	f.bevel(Vector3(0,.217,.006),Vector3(1.90,.113,.037),Basis.IDENTITY,.006)
	for s: float in [-1.,1.]:
		f.bevel(Vector3(s*.912,.278,.031),Vector3(.067,.197,.092),Basis.IDENTITY,.007)
		_screw(f,Vector3(s*.912,.337,.077),.012,s*.76)
	f.paint(OAK,.46,0.,0.,F.TIMBER)
	f.board(Vector3(0,.223,.272),Vector3(1.96,.074,.55))
	f.paint(COPPER,.37,.67)
	for j in 9:
		var p := Vector3((j-4)*.213,.149,.041)
		f.pipe([p+Y*.042,p,p+Z*.464,p+Z*.486+Y*.032],.012)
	for j in 8:
		var p := Vector3((j-3.5)*.213,.168,.254+.12*sin(j*3.58))
		f.paint(Color("88b2b8"),.13,.15,0.,F.GLASS)
		f.turned(p,[Vector2(.101,0),Vector2(.104,.014),Vector2(.014,.022),Vector2(.011,.126),
			Vector2(.086,.175),Vector2(.071,.278),Vector2(.066,.278),Vector2(.078,.19)],
			16,Basis(X,PI))
		f.paint(CREAM,.2,.25,.32)
		f.ring(p-Y*.278,Y,.07,.003,14,4)

static func _nosing(f: F) -> void:
	# Three lengths of rolled stainless, with short splice covers.
	# Their front faces sit a few millimetres out of true at each join.
	for i in 3:
		var a: float = [-3.58,-1.64,1.85][i]
		var b: float = [-1.64,1.85,3.58][i]
		var start := Vector3((a+b)*.5,0.,-.0035+.002*i)
		f.paint(CHROME if i!=2 else Color("8e9691"),.29-.037*i,.77)
		f.soft_box(start,Vector3(b-a-.005,.107,.061),.023)
		if i == 0: continue
		f.paint(CHARCOAL,.55,.21)
		f.soft_box(Vector3(a,0.,-.004),Vector3(.157,.115,.079),.021)
		f.paint(COPPER if i==1 else CHROME,.43,.7)
		f.soft_box(Vector3(a,0.,0.),Vector3(.142,.117,.08),.022)
		for s: float in [-1.,1.]:
			_screw(f,Vector3(a+s*.043,.008,.04),.012,i+s)
	f.paint(COPPER,.31,.65)
	f.rod(Vector3(-3.535,-.021,.029),Vector3(3.535,-.021,.029),.009,-1.,8)
	for s: float in [-1.,1.]:
		f.bevel(Vector3(s*3.531,0,-.098),Vector3(.106,.122,.288),Basis.IDENTITY,.022)
		f.rod(Vector3(s*3.53,.023,.041),Vector3(s*3.53,.023,.055),.021,-1.,8)
	# Keep the rail 100 mm off the wood. The third delivery crate starts
	# 150 mm out, leaving room for the rounded collars on the rail.
	var line := Vector3(0,-.353,-.075)
	var reach := .102
	f.paint(CHROME,.24,.81)
	f.pipe([line-X*3.26-Z*reach,line-X*3.26,line+X*3.26,line+X*3.26-Z*reach],.024)
	for s:float in [-1.,1.]:
		var end := line+X*3.26*s-Z*reach
		f.paint(Color("50493e"),.5,.58)
		f.rod(end,end+Z*.021,.046,.038,12)
	for x: float in [-2.78,-.88,.88,2.78]:
		var p := line+X*x
		var foot := p-Z*reach
		f.paint(COPPER,.35,.73)
		f.rod(foot,p,.029,-1.,12)
		f.rod(foot,foot+Z*.051,.071,.059,14)
		f.rod(p-X*.047,p+X*.047,.037,-1.,12)
		for s:float in [-1.,1.]:
			_screw(f,foot+Z*.051+Y*(s*.044),.011,x+s)
	# Bag hook wound around the rail, tucked back under the overhang.
	for x:float in [-1.27,2.48]:
		var p := line + X*x
		f.paint(Color("906538"),.42,.74)
		f.ring(p,X,.032,.008,12,5)
		f.rod(p-Y*.027,p-Y*.14,.009,-1.,8)
		f.ring(p+Vector3(0,-.14,-.038),X,.038,.009,10,5,.0,PI)
	# Wrap the rail returns down to the cabinet base. Each retaining strap
	# is folded over the kick rail and fixed into a plug in the wood.
	for x:float in [-2.78,-.88,.88,2.78]:
		f.paint(Color("616c70"),.44,.68)
		f.bevel(Vector3(x,-1.123,-.117),Vector3(.112,.173,.025),Basis.IDENTITY,.006)
		f.bevel(Vector3(x,-1.042,-.139),Vector3(.112,.022,.073),Basis.IDENTITY,.006)
		f.bevel(Vector3(x,-1.002,-.166),Vector3(.112,.105,.022),Basis.IDENTITY,.006)
		_screw(f,Vector3(x,-.984,-.154),.014,x*1.19)
		_screw(f,Vector3(x,-1.156,-.104),.014,x*.74)
	# Cap the recessed light channel at each split beneath the rolled edge.
	for x:float in [-2.78,-1.64,-.88,.88,1.85,2.78]:
		f.paint(Color("4d4942"),.52,.56)
		f.bevel(Vector3(x,-.083,-.128),Vector3(.091,.079,.094),Basis.IDENTITY,.009)
		f.rod(Vector3(x,-.08,-.088),Vector3(x,-.08,-.07),.014,-1.,6)

static func _screw(f: F, p: Vector3, radius: float, twist: float) -> void:
	# Flush slotted fasteners with different driver positions.
	f.paint(Color("2d2925"),.61,.32)
	f.rod(p-Z*.002,p+Z*.002,radius*1.26,-1.,8)
	f.paint(CHROME,.33,.74)
	f.rod(p+Z*.002,p+Z*.006,radius,radius*.84,8)
	f.paint(CHARCOAL,.73,.19)
	f.panel(p+Z*.0066,Vector2(radius*1.53,.003),Basis(Z,twist))

static func _sash(f: F) -> void:
	# Glass sits behind the rubber seals. The pulls return to their own
	# through-fittings instead of hovering in front of the shop.
	for s:float in [-1.,1.]:
		f.paint(Color("161c22"),.68,.13)
		f.box(Vector3(s*.039,1.26,.017),Vector3(.032,2.52,.035))
		f.bevel(Vector3(s*.494,.148,.012),Vector3(.925,.29,.029))
		f.paint(Color("697477"),.48,.63)
		f.bevel(Vector3(s*.494,.152,.031),Vector3(.904,.261,.012))
		var p := Vector3(s*.147,1.19,-.001)
		f.paint(CHROME,.23,.79)
		f.pipe([p-Y*.259,p-Y*.259+Z*.074,p-Y*.219+Z*.12,
			p+Y*.219+Z*.12,p+Y*.259+Z*.074,p+Y*.259],.019,9)
		for t:float in [-1.,1.]:
			var foot := p+Y*(.259*t)
			f.paint(CHARCOAL,.62,.28)
			f.rod(foot,foot+Z*.014,.055,-1.,10)
			f.paint(COPPER,.42,.71)
			f.rod(foot+Z*.014,foot+Z*.039,.049,.031,10)
			f.bevel(Vector3(s*.914,1.26+t*1.04,.057),Vector3(.174,.11,.114))
			_screw(f,Vector3(s*.89,1.26+t*1.04,.114),.013,t*1.6+s)

static func _soffit(f: F) -> void:
	# A 10 m shopfront by 2 m deep. The structural canopy stops at y = -.105.
	# The drip lip carries the front light, the removable pans sit behind it.
	for i in 7:
		var x := (i-3)*1.403
		f.paint(Color("54616a") if i!=5 else Color("6a7577"),.52,.46)
		f.bevel(Vector3(x,-.116,1.056),Vector3(1.388,.026,1.605),Basis.IDENTITY,.006)
		f.paint(CHARCOAL,.61,.38)
		f.box(Vector3(x+.691,-.131,1.058),Vector3(.026,.014,1.598))
		for z:float in [.327,1.785]:
			var p := Vector3(x+.627,-.128,z)
			f.paint(CHROME,.4,.71)
			f.rod(p,p-Y*.011,.021,-1.,6)
	# Air inlets occupy the two pans over the ends of the window. Each
	# diffuser has a short retaining collar and a rolled aluminium stop.
	for s:float in [-1.,1.]:
		var hatch := Vector3(4.22*s,-.142,.696)
		f.paint(CHARCOAL,.63,.32)
		f.bevel(hatch,Vector3(.995,.028,.519),Basis.IDENTITY,.007)
		f.paint(Color("79837e"),.46,.62)
		for i in 7:
			f.box(hatch+Z*((i-3)*.063)-Y*.022,Vector3(.882,.019,.048),Basis(X,-.4))
		for t:float in [-1.,1.]:
			var lamp := Vector3(s*2.4+t*1.527,-.166,1.16)
			f.paint(Color("696963"),.42,.63)
			f.bevel(lamp,Vector3(.064,.099,.339),Basis.IDENTITY,.011)
			var clip := Vector3(s*(2.4+t*1.17),-.216,1.983)
			f.paint(Color("6b777c"),.49,.64)
			f.bevel(clip,Vector3(.102,.253,.115),Basis.IDENTITY,.012)
			_screw(f,clip+Z*.058+Y*.053,.014,s+t*.68)
		f.paint(CHARCOAL,.56,.48)
		f.bevel(Vector3(s*2.4,-.176,1.16),Vector3(.043,.084,.31),Basis.IDENTITY,.006)
		# Drop lead between cassettes, not a suspended cable across the path.
		f.paint(Color("20282e"),.71,.15)
		f.pipe([Vector3(.666*s,-.157,1.16),Vector3(.526*s,-.175,1.16),
			Vector3(.445*s,-.193,1.099),Vector3(.411*s,-.196,.992),
			Vector3(.411*s,-.145,.704)],.016,6)
		f.paint(COPPER,.45,.71)
		f.rod(Vector3(.411*s,-.18,.704),Vector3(.411*s,-.12,.704),.042,-1.,6)

static func _end_channel(f: F) -> void:
	# Fold the last glazing stop back against the wall. The lower length
	# is a separately replaceable stainless kick plate.
	f.paint(CHARCOAL,.6,.34)
	f.bevel(Vector3(.01,1.5,.025),Vector3(.115,3.,.108),Basis.IDENTITY,.011)
	f.paint(Color("637680"),.39,.68)
	f.bevel(Vector3(.021,1.52,.086),Vector3(.106,2.945,.033),Basis.IDENTITY,.008)
	f.paint(Color("978e7a"),.45,.67)
	f.soft_box(Vector3(.017,.288,.045),Vector3(.156,.526,.143),.014)
	for y:float in [.087,.473,1.46,2.674]:
		_screw(f,Vector3(.016,y,.117 if y<.5 else .104),.013,y*3.63)
	f.paint(Color("697477"),.46,.69)
	f.bevel(Vector3(.02,2.952,.232),Vector3(.123,.096,.486))
	f.rod(Vector3(.021,2.663,.087),Vector3(.021,2.919,.395),.024,-1.,8)

static func _sill(f: F) -> void:
	# Return on the rolled sill and the skirt below it. Three individual
	# service covers, an exposed seal and drainage slots at the low edge.
	f.paint(Color("101518"),.7,.09)
	f.box(Vector3(0,.494,.056),Vector3(4.,.026,.164))
	f.paint(CHROME,.46,.64)
	f.soft_box(Vector3(0,.481,.124),Vector3(4.01,.042,.049),.012)
	for i in 3:
		var x := (i-1)*1.324
		f.paint([Color("414c55"),Color("515964"),Color("3c4951")][i],.46,.56)
		f.bevel(Vector3(x,.244,.009),Vector3(1.314,.428,.022))
		for s:float in [-1.,1.]:
			var end := Vector3(x+.586*s,.414,.02)
			_screw(f,end,.016,s*2.4+i*.63)
			f.paint(CHARCOAL,.55,.29)
			f.bevel(Vector3(x+.478*s,.08,.026),Vector3(.222,.029,.016))
			f.paint(CHROME,.47,.63)
			f.bevel(Vector3(x+.478*s,.098,.032),Vector3(.224,.019,.038),Basis(X,.36))
		if i != 2:
			f.paint(Color("676965"),.39,.69)
			f.bevel(Vector3(x+.664,.421,.082),Vector3(.053,.151,.13),Basis(X,-.36))
			_screw(f,Vector3(x+.664,.397,.16),.015,x+.28)
	# Low drip returns on the outside edge of the sill, interrupted at the
	# light-box feet. Keep the drain slots clear of the glazing channel.
	for i in 4:
		var x := i-1.5
		f.paint(Color("5e6565") if i!=1 else Color("887f73"),.43,.68)
		f.bevel(Vector3(x,.539,.144),Vector3(.979,.084,.024),Basis.IDENTITY,.006)
		f.paint(CHARCOAL,.56,.32)
		f.box(Vector3(x,.581,.078),Vector3(.771,.009,.086))
		f.paint(Color("777a75"),.38,.72)
		for j in 8:
			f.box(Vector3(x+(j-3.5)*.09,.586,.078),Vector3(.051,.009,.087),Basis(Z,.08))
		for s:float in [-1.,1.]:
			_screw(f,Vector3(x+.411*s,.55,.156),.012,s*1.91+i)
	f.paint(Color("6c756e"),.39,.67)
	f.bevel(Vector3(1.979,.518,.068),Vector3(.053,.132,.19),Basis.IDENTITY,.009)

static func _lightbox(f: F) -> void:
	# Removable backlit posters sit 4 cm off the glass on a pair of shoes.
	# Bottom-fed flexible conduit runs through the right foot to the sill.
	for s:float in [-1.,1.]:
		var x := s*1.174
		f.paint(CHARCOAL,.43,.67)
		f.bevel(Vector3(x,-.266,-.093),Vector3(.068,1.843,.051))
		f.bevel(Vector3(x,-1.148,-.04),Vector3(.174,.091,.193))
		f.paint(Color("687171"),.41,.68)
		f.soft_box(Vector3(x,-.742,.002),Vector3(.188,.052,.199),.011)
		f.soft_box(Vector3(x,-.71,.087),Vector3(.188,.083,.023),.008)
		_screw(f,Vector3(x,-.704,.099),.013,s*1.2)
		f.paint(CHARCOAL,.37,.63)
		f.soft_box(Vector3(s*1.478,0.,.009),Vector3(.052,1.49,.18),.013)
		for t:float in [-1.,1.]:
			f.paint(Color("777a79"),.45,.66)
			f.soft_box(Vector3(s*1.463,t*.681,.081),Vector3(.085,.157,.051),.012)
			_screw(f,Vector3(s*1.463,t*.668,.107),.014,s*.62+t)
	f.paint(CHARCOAL,.56,.28)
	f.pipe([Vector3(.974,-.739,.026),Vector3(.974,-.865,.026),
		Vector3(1.009,-.989,.026),Vector3(1.083,-1.064,.024),
		Vector3(1.142,-1.103,.018)],.013,7)
	f.paint(Color("878584"),.43,.71)
	f.rod(Vector3(.974,-.738,.026),Vector3(.974,-.79,.026),.029,.023,9)

static func _service_hatch(f:F) -> void:
	f.paint(CHARCOAL,.39,.56)
	f.bevel(Vector3(0,-.121,.006),Vector3(1.29,.433,.052))
	f.paint(CHROME,.38,.71)
	f.bevel(Vector3(0,-.121,.032),Vector3(1.238,.382,.029),Basis.IDENTITY,.012)
	f.paint(CHARCOAL,.45,.51)
	f.box(Vector3(-.16,-.124,.051),Vector3(.811,.296,.019))
	for j in 7:
		f.paint(CHROME,.36,.65)
		f.bevel(Vector3(-.16,-.252+j*.042,.061),Vector3(.812,.013,.056),Basis(X,.49),.005)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var p := Vector3(.591*s,-.121+.146*t,.051)
			f.rod(p,p+Z*.014,.017,-1.,6)
	Print.face(f,18,Vector3(.402,-.139,.049),.201,.165)

static func _foot(f:F, p:Vector3, w:float) -> void:
	# The levelling grout straddles pavement joints. Keep the original
	# 48 mm stack so both collars stay seated against the post.
	f.paint(Color("514f48"),.81,.04)
	f.bevel(p+Y*.002,Vector3(w+.019,.014,w+.021),Basis.IDENTITY,.003)
	f.paint(Color("13181c"),.64,.08)
	f.bevel(p+Y*.011,Vector3(w+.004,.006,w+.004),Basis.IDENTITY,.002)
	f.paint(CHARCOAL,.56,.51)
	f.bevel(p+Y*.031,Vector3(w,.034,w),Basis.IDENTITY,.006)
	# Flared fillet against the welded upright. Downward runoff stays
	# on the lower plate, with a clamped washer under each nut.
	var seat := .166 if w<.3 else .425
	f.paint(Color("3a3e42"),.56,.57)
	f.bevel(p+Y*.049,Vector3(seat+.018,.013,seat+.015),Basis.IDENTITY,.003)
	for x: float in [-1.,1.]:
		for z: float in [-1.,1.]:
			var b := p+Vector3(x,.0,z)*(w*.5-.029)+Y*.048
			# Rusted zinc at the low side of the foot, where rain starts
			# the tracks continued by the kerb and road materials.
			f.paint(Color("7d4124") if z>0. else Color("473533"),.73,.17)
			f.rod(b-Y*.001,b+Y*.003,.024,.022,10)
			f.paint(Color("9a6545") if x*z>0. else Color("78838a"),.53,.56)
			f.rod(b+Y*.003,b+Y*.006,.021,-1.,10)
			f.paint(CHROME,.4,.69)
			f.rod(b+Y*.006,b+Y*.019,.016,-1.,6)
			f.paint(CHARCOAL,.48,.56)
			f.rod(b+Y*.019,b+Y*.024,.009,-1.,7)

static func _guard(f:F) -> void:
	for x:float in [-3.1,0.,3.1]:
		var post := X*x
		_foot(f,post,.284)
		f.paint(CHROME,.43,.62)
		f.bevel(post+Y*.119,Vector3(.165,.163,.166))
		f.paint(CHARCOAL,.38,.55)
		f.bevel(post+Y*.255,Vector3(.211,.136,.158))
		f.bevel(post+Y*1.022,Vector3(.19,.115,.165))
		for s:float in [-1.,1.]:
			f.paint(COPPER,.43,.66)
			for h:float in [.255,1.022]:
				var p := post+Y*h+Z*.079*s
				f.rod(p,p+Z*.016*s,.024,-1.,6)
			f.paint(AMBER,.35,.08,.36)
			f.box(post+Y*.642+Z*.066*s,Vector3(.096,.204,.005))
		for h: float in [.761,.886]:
			f.paint(CHARCOAL,.32,.54)
			f.bevel(post+Y*h,Vector3(.162,.044,.16),Basis.IDENTITY,.008)
			f.paint(CHROME,.27,.73)
			f.box(post+Y*(h+.021*signf(.82-h)),Vector3(.158,.006,.158))
		for s: float in [-1.,1.]:
			for t: float in [-1.,1.]:
				f.paint(CHARCOAL,.4,.42)
				f.rod(post+Vector3(s*.071,.781,t*.071),post+Vector3(s*.071,.864,t*.071),.009,-1.,6)
	for s:float in [-1.,1.]:
		f.paint(CHROME,.38,.71)
		f.rod(X*s*3.181+Y*1.02,X*s*3.237+Y*1.02,.081,.069,14)
		for j in 4:
			f.paint(AMBER if j%2==0 else CHARCOAL,.37,.24)
			f.bevel(X*s*(2.571+j*.123)+Y*1.02,Vector3(.113,.088,.112),Basis.IDENTITY,.009)
		f.paint(CHARCOAL,.41,.26)
		f.bevel(X*s*1.55+Y*1.023,Vector3(.421,.094,.112))
		f.paint(CREAM,.26,.1,.24)
		f.box(X*s*1.55+Y*1.023,Vector3(.365,.044,.114))

static func _standard(f:F) -> void:
	_foot(f,Vector3.ZERO,.534)
	f.paint(CHARCOAL,.39,.57)
	f.bevel(Y*.118,Vector3(.426,.164,.421))
	f.bevel(Y*.753,Vector3(.41,.051,.38))
	f.bevel(Y*.92,Vector3(.43,.096,.413))
	f.rod(Y*.968,Y*1.139,.201,.116,12)
	f.paint(CHROME,.37,.71)
	f.rod(Y*1.12,Y*1.21,.124,-1.,12)
	# Two pressed gaskets, steel corner straps and socket screws hold
	# the lens clear of the removable access panel under the post.
	for h: float in [.786,.86]:
		f.paint(CHARCOAL,.49,.22)
		f.bevel(Y*h,Vector3(.405,.012,.381),Basis.IDENTITY,.004)
		f.paint(CHROME,.26,.72)
		f.box(Y*(h+.006*signf(.82-h)),Vector3(.404,.004,.38))
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var corner := Vector3(.191*t,.82,.18*s)
			f.paint(CHARCOAL,.32,.53)
			f.bevel(corner,Vector3(.029,.078,.027),Basis.IDENTITY,.006)
			f.paint(CHROME,.34,.72)
			f.rod(corner+Y*.039,corner-Y*.039,.011,-1.,8)
			var pin := Vector3(.178*t,.922,.207*s)
			f.rod(pin,pin+Z*.006*s,.014,-1.,8)
			f.paint(CHARCOAL,.51,.41)
			f.box(pin+Z*.006*s,Vector3(.017,.003,.002),Basis(Z,.27*t-.54*s))
	# Sealed road optics. The narrow lower rims sit below the diffusers,
	# with expansion joints between the removable reflector trays.
	var centre := Y*6.85+Z*2.03
	for s: float in [-1.,1.]:
		f.paint(CHARCOAL,.35,.49)
		f.bevel(centre+X*.202*s,Vector3(.029,.092,1.671),Basis.IDENTITY,.007)
		f.bevel(centre+Z*.827*s,Vector3(.394,.086,.033),Basis.IDENTITY,.006)
		f.paint(CHROME,.25,.74)
		f.box(centre+X*.184*s-Y*.034,Vector3(.023,.017,1.621))
		for i in 5:
			var tab := centre+X*.193*s+Z*(i-2)*.402
			f.paint(CHARCOAL,.31,.52)
			f.bevel(tab-Y*.046,Vector3(.083,.022,.048),Basis.IDENTITY,.005)
			f.paint(CHROME,.29,.78)
			f.rod(tab-Y*.057,tab-Y*.065,.012,-1.,6)
	for z: float in [-.41,0.,.41]:
		f.paint(CHARCOAL,.34,.57)
		f.bevel(centre+Z*z-Y*.032,Vector3(.378,.018,.017),Basis.IDENTITY,.004)
		f.paint(CHROME,.31,.69)
		f.box(centre+Z*z-Y*.041,Vector3(.362,.004,.008))
	for s:float in [-1.,1.]:
		var p := Z*s*.186+Y*.467
		f.paint(CHARCOAL,.37,.53)
		f.bevel(p,Vector3(.32,.461,.037))
		f.paint(CHROME,.49,.63)
		f.bevel(p+Z*s*.022,Vector3(.288,.419,.025))
		for i in 4:
			f.paint(CHARCOAL,.53,.43)
			f.box(p+Z*s*.035-Y*(.071+.03*i),Vector3(.204,.015,.01))
		Print.face(f,53,p+Z*s*.036+Y*.084,.156,.173,Basis(Y,0. if s>0 else PI))
		var face := Y*.919+Z*.207*s
		f.paint(Color("293842"),.42,.65)
		f.bevel(face,Vector3(.273,.063,.013),Basis.IDENTITY,.004)
		for i in 11:
			var rib := face+X*((i-5)*.022)+Z*.008*s
			f.paint(CHARCOAL,.61,.22)
			f.box(rib,Vector3(.012,.039,.007),Basis(Z,.28))
			f.paint(Color("626e72"),.41,.61)
			f.box(rib+X*.005+Z*.003*s,Vector3(.002,.038,.004),Basis(Z,.28))
	f.paint(CHARCOAL,.49,.26)
	f.pipe([Y*.961+X*.137, Y*1.34+X*.137,Y*1.44+X*.094,Y*5.89+X*.094],.019)
	for h:float in [1.52,2.14,3.18,4.11,5.72]:
		f.paint(CHROME,.35,.73)
		f.bevel(Y*h,Vector3(.234,.059,.191),Basis.IDENTITY,.011)
		f.rod(Y*h+X*.114,Y*h+X*.136,.022,-1.,6)
	f.paint(COPPER,.54,.52)
	f.bevel(Y*1.845,Vector3(.177,.336,.173))
	for i in 4:
		f.paint(CHARCOAL,.42,.46)
		f.box(Y*(1.698+i*.083),Vector3(.18,.034,.176))

static func _cabinet(f: F, kind: int) -> void:
	f.paint(Color("171d21"),.72,.16)
	for y: float in [.265,2.83]:
		f.bevel(Vector3(0,y,-.005),Vector3(3.36,.132,.027),Basis.IDENTITY,.005)
	f.paint(CHARCOAL,.36,.47)
	f.bevel(Vector3(0,1.57,.058),Vector3(3.46,2.91,.113))
	for s: float in [-1.,1.]:
		f.bevel(Vector3(s*1.682,1.54,.227),Vector3(.084,2.88,.44))
	f.paint(OAK,.42,0.,0.,F.TIMBER)
	f.bevel(Vector3(0,.383,.245),Vector3(3.32,.531,.38))
	for j in 19:
		var x := (j-9)*.176
		f.box(Vector3(x,1.77,.111),Vector3(.163,2.19,.024))
	for row in 3:
		var y := .71 + row * .641
		# The rebated cleat interrupts the slats below each shelf.
		f.paint(Color("332723"),.68)
		f.bevel(Vector3(0,y-.077,.127),Vector3(3.29,.132,.044),Basis.IDENTITY,.004)
		f.paint(CHARCOAL,.33,.61)
		f.bevel(Vector3(0,y-.044,.278),Vector3(3.34,.086,.42))
		f.paint(COPPER,.27,.66)
		f.box(Vector3(0,y-.034,.49),Vector3(3.27,.033,.02))
		f.paint(ICE if kind == OPTICS else AMBER,.31,0.,1.11)
		f.box(Vector3(0,y-.069,.493),Vector3(3.26,.016,.021))
		for column in 5:
			var p := Vector3((column-2)*.634, y-.001, .294)
			var k := column + row * 5
			if kind == OPTICS:
				# A non-slip suede inlay sits proud of the folded shelf.
				var pad := Vector3(.409,.008,.247 if k%3 == 1 else .194)
				f.paint(Color("393633"),.87)
				f.bevel(p+Y*.003,pad,Basis.IDENTITY,.002)
				p.y += .007
				if k%3 == 1: Market._audio(f,p,k)
				else: Market._camera(f,p,k)
			else:
				var h := .186+.068*(k%3)
				f.paint(Color("4c3932"),.74)
				f.rod(p-Y*.001,p+Y*.006,h*.41,h*.44,18)
				f.paint(Color("7d5845"),.49)
				f.ring(p+Y*.007,Y,h*.426,.004,18,5)
				p.y += .006
				Goods.pot(f,p,h,k%4)
			Goods.tag(f,Vector3(p.x+.08,y-.022,.505),32 + k%4,.136,.072)
	f.paint(TEAL,.39,.38)
	f.bevel(Vector3(0,2.792,.241),Vector3(3.38,.331,.467))
	f.paint(CREAM,.31,0.,1.46)
	f.box(Vector3(0,2.621,.383),Vector3(3.23,.039,.1))
	for j in 3:
		Print.display(f, 2+j+kind, Vector3((j-1)*1.07,2.797,.48),.947,.244)

# Open-ended tube. Both ends seat inside a socket or a ferrule. Carry the
# frame along the tangent so a shallow change of curvature cannot flip it.
static func _bend(f: F, a: Vector3, b: Vector3, c: Vector3, d: Vector3, radius: float, steps := 12, sides := 10) -> void:
	if f.is_cached(): return
	var first := f._pos.size()
	var radial := X if absf((b-a).normalized().dot(X)) < .8 else Z
	var previous := a
	var arc := 0.
	for i in steps+1:
		var t := float(i)/steps
		var point := a.bezier_interpolate(b,c,d,t)
		var tangent := a.bezier_derivative(b,c,d,t).normalized()
		radial = radial.slide(tangent).normalized()
		var lateral := tangent.cross(radial)
		arc += point.distance_to(previous)
		previous = point
		for j in sides+1:
			var angle := TAU*j/sides
			var n := radial*cos(angle)+lateral*sin(angle)
			f._v(point+n*radius,n,Vector2(arc,angle*radius),Vector2(1e3,1e3))
			if i == 0 or j == 0: continue
			var q := first+(i-1)*(sides+1)+j-1
			f._idx.append_array(PackedInt32Array([q,q+sides+1,q+1,q+1,q+sides+1,q+sides+2]))

static func _coffee(f: F) -> void:
	var p := Vector3(-.17,0.,0.)
	f.paint(TEAL,.31,.41)
	f.bevel(p+Vector3(0,.27,-.155),Vector3(.984,.501,.204),Basis.IDENTITY,.034)
	f.bevel(p+Vector3(0,.415,.04),Vector3(.972,.215,.413),Basis.IDENTITY,.036)
	f.paint(CHROME,.22,.76)
	f.bevel(p+Y*.035,Vector3(.981,.07,.51))
	f.bevel(p+Vector3(0,.32,.048),Vector3(.983,.043,.405))
	for side: float in [-1.,1.]:
		var head := p + Vector3(side*.159,.241,.098)
		f.rod(head,head+Y*.068,.055,.078,16)
		f.rod(head+Y*.031,head+Vector3(side*.179,.044,.086),.017,-1.,9)
		f.paint(CHARCOAL,.26,.28)
		f.rod(head+Vector3(side*.102,.04,.048),head+Vector3(side*.181,.045,.092),.025,-1.,10)
		f.paint(CHROME,.22,.76)
		var socket := head+Vector3(side*.226,.064,.028)
		var nozzle := head+Vector3(side*.208,-.141,.113)
		f.rod(socket+Y*.013,socket-Y*.022,.019,.013,14)
		_bend(f,socket,socket-Y*.13,nozzle+Y*.074+X*side*.009,nozzle,.008)
		f.rod(nozzle+Y*.014,nozzle-Y*.014,.012,.009,12)
		Print.display(f, 2, head+Vector3(side*.081,.172,.151),.214,.102)
	f.rod(p+Vector3(0,.45,.237),p+Vector3(0,.45,.262),.064,-1.,22)
	f.paint(CREAM,.22)
	f.rod(p+Vector3(0,.45,.262),p+Vector3(0,.45,.266),.05,-1.,24)
	f.paint(CHARCOAL,.34)
	for j in 26: f.box(p+Vector3((j-12.5)*.035,.07,.103),Vector3(.013,.003,.246))
	Bakery._station(f,p)

static func _grill(f: F) -> void:
	f.paint(CHARCOAL,.45,.56)
	f.bevel(Y*.081,Vector3(1.66,.162,.68))
	f.paint(CHROME,.33,.76)
	f.bevel(Y*.16,Vector3(1.698,.075,.709))
	f.paint(Color("d32e0e"),.55,0.,1.88)
	f.box(Y*.203,Vector3(1.58,.02,.581))
	# Support both ends without screening off the glowing element.
	f.paint(Color("655650"),.56,.61)
	f.bevel(Vector3(0,.231,-.301),Vector3(1.538,.083,.016),Basis.IDENTITY,.004)
	for i in 9:
		f.bevel(Vector3((i-4)*.17,.229,.311),Vector3(.049,.079,.019),Basis.IDENTITY,.004)
	for j in 26:
		var x := (j-12.5)*.061
		f.paint(CHARCOAL,.38,.61)
		f.rod(Vector3(x,.22,-.317),Vector3(x,.22,.317),.008,-1.,6)
	for i in 9:
		var p := Vector3((i-4)*.17,.279,0.)
		f.paint(CREAM,.42)
		f.rod(p-Z*.314,p+Z*.43,.007,-1.,7)
		f.paint(OAK,.46,0.,0.,F.TIMBER)
		f.bevel(p+Z*.369,Vector3(.027,.023,.153))
		for j in 5:
			Goods.grilled(f,p+Z*((j-2)*.109),Basis(Z,.32*sin(i*3.+j)),i*5+j)
	for i in 4:
		var p := Vector3((i-1.5)*.36,.08,.35)
		f.paint(CHROME,.31,.69)
		f.rod(p,p+Z*.038,.054,.049,18)
		var setting := Basis(Z,.53*sin(i*4.1)-.14)
		f.paint(CHARCOAL,.38,.36)
		f.soft_box(p+Z*.039,Vector3(.025,.079,.021),.008,setting)
		f.paint(AMBER,.37,0.,1.3)
		f.box(p+setting*Vector3(0,.021,.05),Vector3(.006,.031,.004),setting)

static func _pots(f: F, booth := false) -> void:
	for i in 3:
		var p := Vector3((i-1)*.592,0.,-.056)
		f.paint(CHARCOAL,.39,.64)
		f.rod(p,p+Y*.062,.212,-1.,28)
		# A compression foot under the hotplate, a rolled stainless rim,
		# a projecting thermostat and its insulated control spindle.
		f.paint(CHARCOAL,.72)
		f.rod(p,p+Y*.009,.217,.213,28,false)
		f.paint(CHROME,.35,.67)
		f.rod(p+Y*.049,p+Y*.062,.216,.213,28,false)
		var dial := p+Y*.033+Z*.206
		f.rod(dial,dial+Z*.015,.031,-1.,12)
		f.paint(CHARCOAL,.49)
		f.rod(dial+Z*.014,dial+Z*.041,.026,.023,12)
		f.paint(CREAM,.49)
		f.box(dial+Z*.041,Vector3(.004,.035,.003),Basis(Z,.37-i*.32))
		f.paint(CHARCOAL,.39,.64)
		f.rod(p+Y*.061,p+Y*.072,.137,.125,24)
		f.paint(Color("fc4b21"),.38,0.,1.7)
		f.ring(p+Y*.059,Y,.151,.016,22,5)
		f.paint(CHROME,.36,.74,0.,28 if booth else F.PLAIN)
		var first := f._pos.size()
		var bowl := []
		for step in 9:
			bowl.append(Vector2(.124,.071).bezier_interpolate(Vector2(.184,.074),
				Vector2(.197,.101),Vector2(.202,.162),step/8.))
		bowl.append_array([Vector2(.218,.353),Vector2(.221,.364),Vector2(.228,.372),
			Vector2(.228,.377),Vector2(.224,.381),Vector2(.216,.383),
			Vector2(.209,.381),Vector2(.205,.375),Vector2(.202,.35),Vector2(.193,.32)])
		f.turned(p,bowl,32)
		if booth:
			for k in range(first,f._pos.size()):
				f._uv[k].x=float((k-first)%33)/32.
		f.paint(CHROME,.27,.76)
		f.ring(p+Y*.376,Y,.222,.0075,32,8)
		f.paint(COPPER,.39,.78)
		for s: float in [-1.,1.]:
			_bend(f,p+Vector3(s*.215,.273,0),p+Vector3(s*.298,.238,0),
				p+Vector3(s*.298,.361,0),p+Vector3(s*.215,.326,0),.012,16)
			for y: float in [.273,.326]:
				var stud := p+Vector3(s*.209,y,0)
				f.rod(stud,stud+X*s*.013,.021,-1.,10)
		f.paint(Color("813916"),.4)
		f.drink(p+Y*.327,.196,32,F.Drink.BROTH)
		for j in 15:
			var t := Basis(Y,2.4*j)
			f.paint(Color("8bab45") if j%2 else CREAM,.53)
			f.ball(p+t.z*(.044+.008*j)+Y*.328,Vector3(.032,.015,.026),8,5,t)
		var tip := p+X*(.12+.039*i)+Y*(.687+.014*i)
		var shaft := p+Z*.07+Y*.307
		f.paint(CHROME,.34,.69)
		f.rod(shaft,tip,.011,-1.,10)
		f.paint(OAK,.44,0.,0.,F.TIMBER)
		f.rod(shaft.lerp(tip,.69),tip,.017,.019,10)
		f.paint(COPPER,.39,.66)
		f.rod(shaft.lerp(tip,.69),shaft.lerp(tip,.73),.018,-1.,10)

static func _tap(f: F) -> void:
	f.paint(CHARCOAL,.36,.46)
	f.bevel(Y*.019,Vector3(1.77,.038,.66))
	f.paint(COPPER,.29,.71)
	for side: float in [-1.,1.]:
		var p := Vector3(side*.698,.038,-.163)
		f.rod(p,p+Y*.68,.052,-1.,18)
		f.rod(p,p+Y*.052,.116,.083,18)
		f.ring(p+Y*.092,Y,.052,.014,18,6)
	f.rod(Vector3(-.754,.686,-.16),Vector3(.754,.686,-.16),.075,-1.,22)
	for i in 5:
		var p := Vector3((i-2)*.298,.686,-.16)
		f.paint(CHROME,.26,.83)
		var neck := p+Z*.138
		var lip := p+Vector3(0,-.109,.222)
		f.rod(p,neck,.022,-1.,12,false)
		_bend(f,neck,neck+Z*.074,lip+Y*.073,lip,.022,12,12)
		f.rod(lip+Y*.01,lip-Y*.014,.026,.024,16,false)
		f.ring(lip-Y*.014,Y,.02,.004,16,8)
		f.paint(CHARCOAL,.58)
		f.rod(lip,lip-Y*.009,.019,-1.,16)
		f.rod(p+Z*.116,p+Vector3(0,.113,.131),.015,-1.,10)
		f.paint(TEAL if i%2 else Color("893e26"),.28)
		f.rod(p+Vector3(0,.107,.131),p+Vector3(0,.235,.149),.028,.043,14)
		f.paint(COPPER,.25,.74)
		f.rod(p+Z*.158,p+Z*.193,.062,-1.,18)
		Print.face(f,i,p+Z*.195,.077,.081)
		var stem := p+Y*(-.648)+Z*.231
		f.paint(Color("94b2b0"),.12,.13,.0,F.GLASS)
		f.turned(stem,[Vector2(.06,.0),Vector2(.063,.01),Vector2(.012,.02),Vector2(.012,.113),
			Vector2(.082,.175),Vector2(.073,.272),Vector2(.069,.272),Vector2(.081,.189)],22)
		f.paint(Color("872a15") if i%2 else Color("d77d1c"),.26)
		f.rod(stem+Y*.174,stem+Y*.255,.08,.073,22)
		f.paint(CREAM,.5)
		f.rod(stem+Y*.254,stem+Y*.268,.073,-1.,22)
	for j in 28:
		f.paint(CHROME,.36,.66)
		f.box(Vector3((j-13.5)*.061,.041,.217),Vector3(.016,.006,.14))

static func _cellar(f: F) -> void:
	for row in 2:
		var pos := Vector3(0,.044+row*.176,.206-row*.35)
		f.paint(OAK,.46,0.,0.,F.TIMBER)
		f.bevel(pos-Y*(pos.y+.003)*.5,Vector3(2.12,pos.y-.003,.346))
		f.paint(AMBER,.36,0.,.97)
		f.box(pos+Vector3(0,-.029,.177),Vector3(2.06,.013,.009))
		var feet := PackedVector2Array()
		for j in 8:
			var p := pos+X*((j-3.5)*.254)+Z*(.033*sin(j*2.4))
			feet.append(Vector2(p.x,p.z))
			Cellar.bottle(f,p,(j+row*3)%8,.078,.337+.071*sin(j*3.64),true,.23*sin(j*7.54))
		_bottle_insert(f,pos,Vector2(2.08,.306),feet,.066)

static func _vending(f: F) -> void:
	# Two rows of actual cans below the backlit product advertisement.
	f.paint(CHROME,.29,.61)
	f.bevel(Vector3(0,.963,-.006),Vector3(1.29,.693,.026))
	f.paint(CHARCOAL,.41,.57)
	f.bevel(Vector3(0,.965,.009),Vector3(1.25,.658,.029))
	f.bevel(Y*.307,Vector3(1.31,.614,.03))
	for s: float in [-1.,1.]:
		f.paint(CHROME,.33,.68)
		f.bevel(Vector3(.682*s,.426,.019),Vector3(.052,1.871,.094))
		f.bevel(Vector3(.632*s,-.332,.009),Vector3(.098,.291,.071))
		for i in 5:
			f.paint(CHARCOAL,.21,.64)
			f.box(Vector3(.631*s,-.39+i*.032,.047),Vector3(.079,.012,.008))
	f.paint(CHARCOAL,.33,.57)
	f.bevel(Vector3(.0,-.342,.01),Vector3(.865,.192,.064))
	f.paint(Color("05080c"),.53)
	f.box(Vector3(.0,-.342,.048),Vector3(.783,.135,.014))
	f.paint(CHROME,.31,.71)
	f.bevel(Vector3(.0,-.419,.037),Vector3(.822,.034,.111))
	for i in 2:
		var y := .048+.284*i
		f.paint(CHROME,.32,.61)
		f.bevel(Vector3(-.12,y-.018,.063),Vector3(1.02,.036,.139),Basis.IDENTITY,.006)
		f.paint(ICE,.31,0.,1.1)
		f.box(Vector3(-.12,y-.018,.142),Vector3(.967,.01,.016))
		for j in 6:
			var p := Vector3(-.12+(j-2.5)*.159,y,.075)
			f.paint(COPPER,.26,.53)
			f.turned(p,[Vector2(.045,0),Vector2(.055,.013),Vector2(.055,.192),
				Vector2(.046,.208),Vector2(.046,.214),Vector2(.0,.214)],18)
			Print.wrap(f,(i*3+j/2)%8,p+Y*.014,.0556,.174,2.74,-1.,14)
			f.paint(CHROME,.22,.73)
			f.ring(p+Y*.214,Y,.045,.003,18,5)
	Print.display(f,3,Vector3(.524,.45,.021),.206,.221)
	for i in 9:
		f.paint(ICE if i == 7 else CHROME,.29,.39,.36 if i == 7 else 0.)
		f.bevel(Vector3(.52+(i%3-1)*.067,.27-.059*(i/3),.035),Vector3(.052,.04,.044),Basis.IDENTITY,.005)

static func _lantern(f: F) -> void:
	# Curved rice-paper shade, brass end caps and a small silk tassel.
	var profile := []
	for k in 23:
		var t := k/11. - 1.
		var radius := .126 + .11*sqrt(maxf(0.,1.-t*t))
		profile.append(Vector2(radius,t*.325))
		if k%2:
			f.paint(Color("853725"),.6,.02,.45)
			f.rod(Y*(t*.325-.005),Y*(t*.325+.005),radius+.003,-1.,24,false)
	f.paint(Color("ff6129"),.63,.02,1.72)
	f.turned(Vector3.ZERO,profile,28)
	f.paint(CHARCOAL,.32,.58)
	for d: float in [-1.,1.]:
		f.rod(Y*d*.322,Y*d*.388,.131,.103,22)
		f.ring(Y*d*.352,Y,.119,.007,22,4)
	f.paint(COPPER,.31,.67)
	f.rod(Y*.385,Y*.779,.019,-1.,9)
	f.ring(-Y*.418,Z,.035,.008,14,5)
	f.paint(Color("ab3424"),.63)
	f.rod(-Y*.449,-Y*.58,.014,.046,11)

static func _threshold(f: F) -> void:
	# Coordinates match the 8 m public bay. Only the outer wall is
	# dressed here, leaving the complete opening and both pockets clear.
	for s: float in [-1.,1.]:
		var x := 1.723*s
		f.paint(CHARCOAL,.35,.63)
		f.bevel(Vector3(x,.31,.396),Vector3(.222,.38,.24))
		f.bevel(Vector3(x,3.231,.396),Vector3(.222,.31,.24))
		for k in 12:
			f.paint(COPPER if k%3==0 else CHROME,.26,.69)
			var p := Vector3(x+.073*s,.205+k*.278,.478)
			f.rod(p-Z*.019,p+Z*.018,.017,-1.,8)
		for dx in [2.051,3.439]:
			f.paint(CHROME,.31,.66)
			var q := Vector3(s*dx,.51,.287)
			f.rod(q,q+Y*2.84,.021,-1.,10)
			for t in [.23,1.97,2.72]:
				f.paint(CHARCOAL,.58,.27)
				f.bevel(q+Y*(t+.045)-Z*.036,Vector3(.08,.082,.041),Basis.IDENTITY,.006)
				f.paint(CHROME,.31,.66)
				f.rod(q+Y*t,q+Y*(t+.091),.034,-1.,10)
		f.paint(Color("151b1e"),.72,.13)
		# Bridge the stand-off from the corrugated wall to the sign and
		# screen housings. Keep the enamel faces and lettering untouched.
		f.bevel(Vector3(s*2.74,2.98,.246),Vector3(1.17,.587,.031),Basis.IDENTITY,.007)
		if s>0.:
			f.bevel(Vector3(2.73,2.16,.238),Vector3(1.56,.526,.015),Basis.IDENTITY,.004)
		else:
			# The left jamb carries a weatherproof speaker, on the same
			# shared mesh as the conduit. No duplicate entrance icon.
			var g:=Vector3(-2.53,1.524,.235)
			f.bevel(g+Z*.042,Vector3(.451,.681,.086),Basis.IDENTITY,.022)
			f.paint(Color("748086"),.42,.63)
			f.bevel(g+Z*.091,Vector3(.42,.65,.021),Basis.IDENTITY,.009)
			f.paint(CHARCOAL,.67,.14)
			f.box(g+Z*.103,Vector3(.334,.44,.01))
			f.paint(Color("495359"),.38,.52)
			for k in 11:
				f.box(g+Y*(k-5)*.039+Z*.123,Vector3(.326,.013,.042),Basis(X,.31))
			f.bevel(g+Y*.35+Z*.085,Vector3(.516,.034,.182),Basis(X,.073),.008)
			for x_side:float in [-1.,1.]:
				for y_side:float in [-1.,1.]:
					var pin:=g+Vector3(x_side*.168,y_side*.27,.1)
					f.rod(pin,pin+Z*.009,.013,.01,8)
			f.pipe([g-X*.192+Z*.029,g-X*.41+Z*.029,g-X*.41+Z*.029-Y*.81,Vector3(-3.44,.714,.291)],.015,7)
		# The displays sit above eye level. A downward rake keeps the
		# reflection of the street-side lamps out of the reading position.
		var turn := Basis(X,.22)
		var body := Vector3(s*2.74,2.98,.409)
		f.paint(CHARCOAL,.39,.56)
		f.bevel(body-Z*.091+Y*.074,Vector3(1.106,.425,.127))
		f.bevel(body,Vector3(1.21,.616,.166),turn)
		f.paint(Color("515c61"),.47,.59)
		f.bevel(body+Y*.315+Z*.041,Vector3(1.265,.029,.379),Basis(X,.067),.008)
		f.paint(CHARCOAL,.57,.31)
		f.bevel(body+Y*.289+Z*.225,Vector3(1.262,.039,.018),Basis.IDENTITY,.005)
		f.paint(COPPER,.36,.63)
		f.pipe([Vector3(s*2.74,2.73,.32),Vector3(s*2.74,2.563,.32),Vector3(s*3.44,2.563,.32)],.026,10)
		for i in 7:
			f.paint(CHROME,.32,.61)
			f.bevel(Vector3(s*2.81,.234+i*.033,.394),Vector3(1.47,.012,.044),Basis.IDENTITY,.004)
		for i in 9:
			f.paint(CHROME,.46,.53)
			f.bevel(Vector3(s*3.543,.824+i*.253,.29),Vector3(.111,.221,.132),Basis.IDENTITY,.009)
		# Bolted sacrificial stainless cuffs over the exposed entry corners.
		f.paint(Color("716f67"),.48,.62)
		f.soft_box(Vector3(3.79*s,.417,.444),Vector3(.353,.584,.039),.013)
		f.soft_box(Vector3(3.63*s,.417,.338),Vector3(.037,.58,.229),.009)
		for t:float in [-1.,1.]:
			_screw(f,Vector3((3.79+t*.118)*s,.636,.463),.018,s*1.1+t*.47)
	# Reader was refitted to a smaller box. The old flange, blanking screw
	# and rain lip remain, with a flexible feed to the right conduit.
	var reader := Vector3(2.37,1.38,.25)
	f.paint(CHARCOAL,.59,.21)
	f.soft_box(reader,Vector3(.57,.818,.046),.016)
	f.paint(Color("79766f"),.43,.72)
	f.soft_box(reader+Z*.023,Vector3(.545,.786,.023),.009)
	f.soft_box(reader+Vector3(.0,.366,.131),Vector3(.493,.033,.281),.011,Basis(X,.082))
	for s:float in [-1.,1.]:
		_screw(f,reader+Vector3(.241*s,.299,.034),.014,s*.76)
		_screw(f,reader+Vector3(.241*s,-.307,.034),.014,s*1.28)
	f.paint(CHARCOAL,.54,.18)
	f.pipe([Vector3(2.37,1.05,.322),Vector3(2.37,.928,.322),
		Vector3(2.413,.831,.32),Vector3(2.546,.784,.304),
		Vector3(2.872,.774,.297),Vector3(3.44,.894,.287)],.017,8)
	f.paint(COPPER,.43,.67)
	f.rod(Vector3(2.37,.954,.322),Vector3(2.37,1.043,.322),.032,-1.,8)
	f.bevel(Vector3(2.87,.772,.278),Vector3(.051,.092,.094))
	f.bevel(Vector3(3.44,.895,.281),Vector3(.092,.104,.09))
	for i in 5:
		var p := Vector3((i-2)*.57,3.478,1.20)
		f.paint(CHARCOAL,.32,.58)
		f.bevel(p,Vector3(.49,.033,1.58),Basis.IDENTITY,.01)
		f.paint(COPPER,.33,.65)
		f.rod(p-Y*.015,p-Y*.046,.123,.099,18)
		f.paint(CREAM,.32,0.,2.13)
		f.rod(p-Y*.046,p-Y*.051,.074,-1.,18)
	# The separate OPEN insert is removable. Fold four catches around
	# its top and bottom rims; the central field remains clear of hardware.
	for s:float in [-1.,1.]:
		for x:float in [1.834,3.027]:
			var clip := Vector3(x,4.37+s*.412,2.232)
			f.paint(Color("778281"),.41,.64)
			f.bevel(clip,Vector3(.117,.129,.054),Basis.IDENTITY,.008)
			f.rod(clip-X*.076,clip+X*.076,.03,-1.,9)
			_screw(f,clip+Y*(.042*s)+Z*.027,.011,s*.93+x)
		# Retaining straps for the outer light tray sit clear of the lettering.
		for x:float in [.81,2.49,3.57]:
			var p := Vector3(s*x,3.593,2.211)
			f.paint(Color("56606a"),.44,.63)
			f.bevel(p,Vector3(.096,.162,.076),Basis.IDENTITY,.012)
			_screw(f,p+Z*.038+Y*.052,.011,s*x)
