extends Node3D
## A few shared metre-scale shop assemblies. A block stores just the mounting
## transforms until a camera approaches. Display stock is not collectible.
const Details = preload("res://scripts/vesper/street_details.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const F = preload("res://scripts/relay_forge.gd")
const Cast = preload("res://scripts/vesper/street_cast.gd")
const Works = preload("res://scripts/relay_works.gd")
const Night = preload("res://scripts/relay_night_row.gd")
const Cellar = preload("res://scripts/prop_cellar.gd")
const Bakery = preload("res://scripts/meridian_bakery.gd")
const Counter = preload("res://scripts/vesper/counter_machines.gd")
const Fittings = preload("res://scripts/vesper/stall_fittings.gd")
const Wares = preload("res://scripts/vesper/merchant_wares.gd")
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
	HOOD, RACK, FASCIA, SERVICE, SASH, SILL, LIGHTBOX, SOFFIT, END_CHANNEL, CASE_FRAME, CANVAS, CANVAS_BLUE, SHUTTER, GUARD, STANDARD, CRATE, BAG, COUNT }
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
		if kind==CASE_FRAME:reach=34.
		if kind==CANVAS or kind==CANVAS_BLUE:reach=65.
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
			if kind in [ENTRY,TILL,CANVAS,CANVAS_BLUE,FLORIST,OPTICS]:
				var inset:=Kit.mi(mi,_parts[kind][-2],_parts[kind][-1])
				inset.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if kind==TILL:
					inset.visibility_range_end=26.
					inset.visibility_range_end_margin=2.
					var tray:=Kit.mi(mi,_parts[kind][2],_parts[kind][3])
					tray.visibility_range_end=26.
					tray.visibility_range_end_margin=2.
			if kind==TILL: preload("res://scripts/vesper/counter_orders.gd").hang(mi)
			if kind>=CRATE:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if pose.origin.y < .15:
					Kit.mi(mi,_parts[kind][2],_parts[kind][3],Y*.003,Vector3.ZERO,Vector3.ONE,false)
				continue
			# Only live, close-up cases compete for the station's four lights.
			# The actual beam follows its fitting when the world shifts origin.
			if kind == BROILER:
				var grill_key:=Task.mount(mi,mi.material_override,Vector3(-.13,1.018,.262),Vector3(0,.14,0),
					Color("ffd39e"),1.12,2.35,58.,.148,Color("ac6839"),1.58)
				grill_key.light_specular=.17
			elif kind in [TAPS,COFFEE]:
				# Aim past the hanging glassware. The short brass tower is
				# much closer to the fixture than the trays on the counter.
				var key:=Task.mount(mi,mi.material_override,Vector3(-.39,1.26,.71),Vector3(0,.13,0),
					Color("ffdaa7"),.84 if kind==TAPS else 1.86,2.62,55.,.15,Color("a47546"),1.68)
				key.light_specular=.113 if kind==TAPS else .21
			elif kind in [NOODLES,SPIRITS,BREAD]:
				Task.mount(mi,mi.material_override,Vector3(.14,1.30,.68),Vector3(0,.05,0),
					Color("ffd09a"),2.75,2.9,52.,.16,Color("b28152"),1.76)
			elif kind <= FLORIST:
				var energy:=.97 if kind==FLORIST else (1.67 if kind==OPTICS else 2.55)
				var spot:=Task.mount(mi,mi.material_override,Vector3(0,2.75,.81),Vector3(0,1.06,.23),
					Color("daebff") if kind == OPTICS else Color("ffd6ac"),energy,3.1,54.,.18,Color("9e785c"),1.57)
				if kind in [FLORIST,OPTICS]:spot.light_specular=.31
			if kind in [BROILER,NOODLES,COFFEE]:
				# Every pan has its own emission point. Stagger the plumes
				# between stalls while keeping animation phase across rebases.
				var spots:=[]
				var plumes:=[]
				var phase:=fposmod(pose.origin.x*.179+pose.origin.z*.113,1.)
				for j in (3 if kind==NOODLES else 2):
					var source:=Vector3(-.37+.64*j,.31,.0)
					if kind==NOODLES:
						source=Vector3((j-1)*.592,[.342,.302,.369][j],-.056)
						if j==1:source+=Vector3(-.179,0.,-.043)
					if kind==COFFEE:source=Vector3(-.17+.172*(2*j-1),.157,.115)
					spots.append(Transform3D(Basis.IDENTITY,source))
					var strength:=.26 if kind==NOODLES and j==1 else .71+.21*sin(3.92*j+phase)
					plumes.append(Color(phase+.387*j,strength,0.,0.))
				F.many(mi,"Steam",_parts[kind][2],_parts[kind][3],spots,plumes,40.,false,1.)

func _prepare(kind: int) -> void:
	if _parts.has(kind): return
	if kind==SHUTTER:
		_parts[kind]=preload("res://scripts/vesper/shutter_tracks.gd").prepare()
		return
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
		if kind==CANVAS or kind==CANVAS_BLUE:
			lamps=[[Vector3(-1.664,-.621,.657),2.34,Color("ffc36b"),3.4],
				[Vector3(1.664,-.594,.657),2.34,Color("ffcf91"),2.97]]
	elif kind in [HOOD,FASCIA]:
		lamps = [[Vector3(-.37,.85,.94),2.3,Color("ffe2b7"),1.47]]
		settings.grime = .48
		settings.wear = .63
	var item: Array
	match kind:
		CHINA, DRINKS, GIFT:
			Night.window(f, kind)
			settings.display_case = kind
		OPTICS, FLORIST: _cabinet(f, kind)
		COFFEE: item=Counter.equipment(f,_coffee)
		BREAD:
			f.at.origin = Vector3(0., -Bakery.TOP, 1.661)
			Bakery._tray(f, -.56, 0)
			Bakery._tray(f, .56, 1)
		BROILER: item=Counter.equipment(f,_grill)
		TAPS: item=Counter.equipment(f,_tap)
		SPIRITS: _cellar(f)
		NOODLES: _pots(f)
		VEND:
			_parts[kind]=_vending(f)
			return
		LANTERN: item=Details.part(Details.lantern)
		ENTRY: _threshold(f)
		TILL: _till(f)
		HOOD: _extractor(f)
		RACK: item=_stemware()
		FASCIA: _nosing(f)
		SERVICE: item=_service_hatch()
		SASH:
			var sash:=Wares.new()
			item=sash.mesh(sash.sash)
		SILL: _sill(f)
		LIGHTBOX: _lightbox(f)
		SOFFIT: _soffit(f)
		CASE_FRAME: _case_frame(f)
		CANVAS, CANVAS_BLUE: _canvas(f,kind==CANVAS_BLUE)
		END_CHANNEL: _end_channel(f)
		GUARD: _guard(f)
		STANDARD: _standard(f)
	if kind in [STANDARD,GUARD]:
		var iron := Cast.finish()
		iron.set_shader_parameter("standard",kind==STANDARD)
		_parts[kind]=[Batch.near_mesh(f),iron,{}]
		return
	if item.is_empty():
		var material:=_pot_finish() if kind==NOODLES else Works.lit(lamps,settings)
		item=[Batch.near_mesh(f), material]
	if kind==ENTRY:
		var faces:=F.new()
		var rake:=Basis(X,.22)
		for s:float in [-1.,1.]:
			# Deck directory on the left, transit map on the right.
			Print.display(faces,7 if s<0. else 9,Vector3(s*2.74,2.98,.409)+rake.z*.089,1.128,.536,rake)
		item.append(Batch.near_mesh(faces))
		item.append(Mats.sm("vesper/route_screen",{"panel_faces":preload("res://assets/ui/panel_faces.png")}))
		item.append_array(Details.part(Details.entry))
	if kind==TILL:
		var tray:=Fittings.new()
		item.append_array(tray.build(tray.cruets))
		item.append_array(Details.part(Details.terminal))
	if kind in [CANVAS,CANVAS_BLUE]:
		var other:=CANVAS_BLUE if kind==CANVAS else CANVAS
		item.append_array(_parts[other].slice(-2) if _parts.has(other) else Details.part(Details.canopy))
	if kind in [OPTICS,FLORIST]:
		var display:=Wares.new()
		item.append_array(display.mesh(display.shelf.bind(kind==FLORIST)))
	if kind==SOFFIT: item.append({})
	if kind in [BROILER, NOODLES, COFFEE]:
		var plume := QuadMesh.new()
		plume.size = Vector2(.23,.448) if kind==COFFEE else Vector2(.69,1.15)
		plume.center_offset = Y * .5*plume.size.y
		item.append(plume)
		item.append(Mats.sm("relay_steam", {"power":.16 if kind==COFFEE else .265,"tint":Color("f8d9af")}))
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
	# The cruet carrier uses a separate glass surface on the same transform.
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

static func _stemware()->Array:
	var rack:=Fittings.new()
	return rack.build(rack.rack)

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

static func _case_frame(f:F):
	for side:float in [-1.,1.]:
		f.paint(CHARCOAL,.46,.7)
		f.bevel(Vector3(side*2.779,0.,-.251),Vector3(.086,1.417,.627))
		f.bevel(Vector3(.0,side*.69,-.262),Vector3(5.622,.067,.636))
		f.box(Vector3(side*2.39,-.719,-.281),Vector3(.278,.114,.532))
		f.paint(Color("847c6c"),.41,.72)
		f.box(Vector3(side*2.822,0.,-.443),Vector3(.026,1.411,.092))
		f.box(Vector3(0.,side*.683,.061),Vector3(5.571,.026,.019))
		f.paint(Color("413c36"),.61,.57)
		for j in 4:
			f.box(Vector3(side*2.823,-.36+j*.078,-.207),Vector3(.023,.051,.25),Basis(Z,-.27*side))
		for d:float in [-1.,1.]:
			_screw(f,Vector3(side*2.779,d*.57,.065),.021,d*side)
	f.paint(Color("393433"),.54,.46)
	f.box(Vector3(.0,.701,-.123),Vector3(5.776,.045,.671),Basis(X,.075))
	f.box(Vector3(.0,.655,.208),Vector3(5.776,.059,.028))
	f.paint(CHARCOAL,.63)
	_bend(f,Vector3(2.234,.693,.107),Vector3(2.36,.378,.176),
		Vector3(2.82,.016,.183),Vector3(2.79,-.114,.031),.012,9,5)

static func _valance(f:F,blue:bool):
	# The rail and short curtains share one surface with the outer fly.
	# Gather each panel at different points and leave the pass slightly higher.
	const SEAMS:=[0.,.096,.41,.76,.891,.946,1.]
	f.paint(COPPER,.37,.62)
	f.rod(Vector3(-3.49,-.16,-.28),Vector3(3.49,-.16,-.28),.023,.023,10)
	for pin:float in [-3.46,0.,3.46]:
		f.rod(Vector3(pin,-.17,-.28),Vector3(pin,-.072,-.28),.022,.022,8)
	for pin:float in [-2.8,2.8]:
		# Socket for the distinct scale-invariant rice paper lantern.
		f.bevel(Vector3(pin,.013,.012),Vector3(.125,.117,.156))
	var base:=Color("175360") if blue else Color("983a1f")
	for panel in 6:
		var centre:=(panel-2.5)*7./6.
		var phase:=1.57*panel+(.74 if blue else .19)
		var drop:=.703+.043*sin(phase*2.61)-(.146 if panel in [2,3] else .0)
		for face:int in [1,-1]:
			var first:=f._pos.size()
			for i in 21:
				var x:=(i-10)*.055
				var crest:=x*18.+phase
				for j in 7:
					var t:float=SEAMS[j]
					var fold:=crest+.42*t*sin(phase)
					var width:=.039+.016*sin(.39*crest)
					var dent:=sin(fold)*width+.013*cos(crest*1.54+t*.8)
					var p:=Vector3(centre+x+t*.019*cos(phase),-.158-t*(drop+.43*dent),-.28+dent*(.3+t*.32))
					var slope:=(18.*width*cos(fold)-.36*sin(crest*1.54+t*.8))*(.3+t*.32)
					var tint:=Color("d49750") if j==5 else base
					var dull:=.14+.125*cos(phase)+.124*(1.-t)+(.18 if i==0 or i==20 else 0.)
					f.paint(tint.darkened(dull),.76)
					f._v(p,Vector3(-slope,.68*dent,1.).normalized()*face,Vector2(x+.44*phase,t*drop),Vector2(-14.,t))
					if i==0 or j==0:continue
					var a:=first+(i-1)*7+j-1
					if face==1:f._idx.append_array(PackedInt32Array([a,a+7,a+1,a+7,a+8,a+1]))
					else:f._idx.append_array(PackedInt32Array([a,a+1,a+7,a+7,a+1,a+8]))

static func _canvas(f:F,blue:bool):
	_valance(f,blue)
	f.paint(Color("6e5c41"),.47,.63)
	for x:float in [-3.45,0.,3.45]:
		f.rod(Vector3(x,0.,-.08),Vector3(x,-.36,1.1),.027,.021,8)
		f.box(Vector3(x,-.054,.021),Vector3(.114,.184,.075))
	f.rod(Vector3(-3.48,-.36,1.1),Vector3(3.48,-.36,1.1),.024,.024,8)
	# The black supply follows the eave. Both drops are above head height.
	f.paint(Color("28201a"),.65)
	_bend(f,Vector3(-3.45,-.066,-.046),Vector3(-3.24,-.403,.36),
		Vector3(-2.137,-.661,.657),Vector3(-1.664,-.367,.657),.014,11,6)
	_bend(f,Vector3(-1.664,-.367,.657),Vector3(-.83,-.634,.69),
		Vector3(.89,-.431,.684),Vector3(1.664,-.359,.657),.012,14,6)
	for side:float in [-1.,1.]:
		var core:=Vector3(side*1.664,-.551+.014*side,.657)
		f.paint(CHARCOAL,.53)
		f.rod(core+Y*.082,core+Y*.364,.014,.014,7)
		f.paint(Color("70513c"),.48,.54)
		f.rod(core+Y*.027,core+Y*.111,.054,.044,12)
		f.paint(Color("9a7043"),.46,.68)
		f.turned(core,[Vector2(.208,-.068),Vector2(.207,-.057),Vector2(.156,-.013),
			Vector2(.104,.024),Vector2(.061,.039),Vector2(.048,.058)],20)
		f.paint(Color("eca764"),.49,.1,.66)
		f.turned(core,[Vector2(.203,-.068),Vector2(.152,-.018),Vector2(.098,.019),
			Vector2(.034,.031)],20,Basis.IDENTITY,true)
		f.paint(Color("ffce82"),.28,.0,3.72)
		f.ball(core-Y*.062,Vector3(.084,.067,.084),14,7)
		f.paint(COPPER,.35,.45)
		f.ring(core-Y*.067,Y,.21,.009,20,5)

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

static func _service_hatch()->Array:
	var door:=Fittings.new()
	return door.build(door.hatch)

static func _foot(f:F, p:Vector3, w:float) -> void:
	# The 48 mm grout / isolator / iron stack preserves the anchor locations
	# used by curb_leach, including the stain continued over the kerb.
	f.paint(Color("58564f"),.81,.04)
	f.bevel(p+Y*.002,Vector3(w+.019,.014,w+.021),Basis.IDENTITY,.003)
	f.paint(Cast.RUBBER,.65)
	f.bevel(p+Y*.011,Vector3(w+.004,.006,w+.004),Basis.IDENTITY,.002)
	f.paint(Cast.IRON,.42,.54,0.,Cast.PLATE)
	Cast.press(f,p+Y*.031,Cast.oblong(w,w,.024,3),.034,.006,Cast.FLOOR)
	for x: float in [-1.,1.]:
		for z: float in [-1.,1.]:
			var b := p+Vector3(x,.0,z)*(w*.5-.029)+Y*.048
			f.paint(Color("7d4124") if z>0. else Color("473533"),.73,.17)
			f.rod(b-Y*.001,b+Y*.003,.026,.024,12)
			f.paint(Color("9a6545") if x*z>0. else Color("78838a"),.53,.56)
			f.rod(b+Y*.003,b+Y*.007,.023,.022,12)
			f.paint(Color("88735a"),.4,.69)
			f.rod(b+Y*.007,b+Y*.024,.018,.017,6)
			f.paint(Cast.RIM,.43,.66)
			f.rod(b+Y*.024,b+Y*.031,.011,.009,9)

static func _guard(f:F) -> void:
	var hood := PackedVector2Array([Vector2(-.102,1.028),Vector2(.102,1.028)])
	for i in 13:
		var a := PI*i/12.
		hood.append(Vector2(.102*cos(a),1.044+.085*sin(a)))
	for x:float in [-3.1,0.,3.1]:
		var post := X*x
		_foot(f,post,.284)
		f.paint(Cast.IRON,.43,.39)
		f.soft_box(post+Y*.094,Vector3(.187,.105,.183),.025)
		f.soft_box(post+Y*.415,Vector3(.153,.711,.153),.022)
		f.soft_box(post+Y*.963,Vector3(.155,.218,.16),.024)
		Cast.press(f,post,hood,.18,.008,Cast.ACROSS)
		f.paint(Cast.RUBBER,.56)
		f.soft_box(post+Y*.25,Vector3(.216,.139,.17),.025)
		for h:float in [.762,.88]:
			f.paint(Cast.IRON,.44,.51)
			f.soft_box(post+Y*h,Vector3(.174,.076,.173),.016)
		f.paint(Color.WHITE,.24,.1,.0,Cast.LENS)
		f.soft_box(post+Y*.82,Vector3(.159,.055,.161),.009)
		for s:float in [-1.,1.]:
			Cast.screw(f,post+Y*.25+Z*s*.085,Z*s,.018)
			for h:float in [.985,.679,.592]:
				f.paint(Color("ee9625"),.38,.04,0.,Cast.REFLECTOR)
				f.bevel(post+Y*h+Z*.078*s,Vector3(.11,.029,.006),Basis.IDENTITY,.002)
			if x*s>0.: continue
			# Split clamps over rubber ferrules. A rippled weld ties the
			# inboard end of each socket to the upright.
			var hub := post+Y*1.02
			f.paint(Color("745e4c"),.48,.71,0.,Cast.WELD)
			f.ring(hub+X*s*.083,X,.058,.01,16,5)
			f.paint(Cast.RIM,.44,.68)
			f.rod(hub+X*s*.081,hub+X*s*.146,.058,.054,16,false)
			f.paint(Cast.RUBBER,.72)
			f.rod(hub+X*s*.127,hub+X*s*.224,.063,.057,16)
			f.paint(Color("a49583"),.33,.76,0.,Cast.SOCKET)
			f.turned(hub,[Vector2(.06,.136),Vector2(.066,.141),Vector2(.065,.207),
					Vector2(.062,.211),Vector2(.057,.212)],16,Basis(Z,-s*PI*.5))
			for t:float in [-1.,1.]:
				var axis := Vector3(0.,.437*t,.899).normalized()
				Cast.screw(f,hub+X*s*.175+axis*.063,axis,.011,Cast.RIM)
	for s:float in [-1.,1.]:
		for j in 4:
			f.paint(Color("e5aa48") if j%2==0 else Cast.RUBBER,.45,.1)
			f.rod(Y*1.02+X*s*(2.368+.121*j),Y*1.02+X*s*(2.488+.121*j),.0515,-1.,18,false)
		f.paint(Cast.RUBBER,.47)
		f.soft_box(X*s*1.55+Y*1.018,Vector3(.421,.095,.108),.023)
		f.paint(CREAM,.26,.1,.0,Cast.REFLECTOR)
		f.bevel(X*s*1.55+Y*1.018,Vector3(.365,.044,.114),Basis.IDENTITY,.004)

static func _standard(f:F) -> void:
	_foot(f,Vector3.ZERO,.534)
	Cast.lamp_shell(f)
	for s:float in [-1.,1.]:
		# Flexible waterproof gland from the service door into the barrel.
		var turn := Basis(Y,0. if s>0. else PI)
		var point := Y*.284+turn*Vector3(.134,0.,.204)
		f.paint(Color("876746"),.38,.7)
		f.rod(point-turn.x*.005,point+turn.x*.019,.023,-1.,6)
		f.rod(point+turn.x*.019,point+turn.x*.034,.019,.017,12)
		f.paint(Color("373840"),.41,.39,0.,Cast.FLEX)
		_bend(f,point+turn.x*.03,point+turn.x*.108,
				turn*Vector3(.218,.386,.039),turn*Vector3(.179,.385,.034),.014,16,9)
		f.paint(Cast.RIM,.4,.67)
		var nipple := turn*Vector3(.184,.385,.035)
		f.rod(nipple,nipple+turn.x*.036,.023,.018,8)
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
	# Rounded pole over the existing distance mesh. Crimp bands also carry
	# the protected cable against the shaft all the way to the lantern.
	f.paint(Color("6e7e85"),.37,.62)
	f.rod(Y*1.16,Y*5.89,.092,.082,18)
	f.paint(Cast.RUBBER,.49,.14)
	f.rod(Y*.942+X*.14,Y*1.34+X*.14,.017,-1.,10)
	_bend(f,Y*1.34+X*.14,Y*1.41+X*.14,Y*1.39+X*.1,Y*1.47+X*.1,.017,9,10)
	f.rod(Y*1.47+X*.1,Y*5.89+X*.1,.017,-1.,10)
	for h:float in [1.52,2.14,3.18,4.11,5.72]:
		f.paint(Cast.RIM,.34,.7)
		f.rod(Y*(h-.023),Y*(h+.023),.102,-1.,18)
		f.bevel(Y*h+X*.1,Vector3(.056,.046,.062),Basis.IDENTITY,.009)
		f.rod(Y*h+X*.126,Y*h+X*.138,.018,-1.,6)
	for i in 4:
		f.paint(Color("c07b3a") if i!=2 else Cast.RUBBER,.45,.14)
		f.rod(Y*(1.698+i*.083),Y*(1.757+i*.083),.094,-1.,18,false)

static func _cabinet(f: F, kind: int) -> void:
	# The fixed steel and the emitters keep their task-light material.
	# Wares supplies the matching walnut, brass, glazing and merchandise.
	f.paint(Color("211d18"),.73,.05)
	f.bevel(Vector3(0,1.57,.047),Vector3(3.46,2.91,.102))
	for s: float in [-1.,1.]:
		f.paint(CHARCOAL,.42,.51)
		f.bevel(Vector3(s*1.682,1.54,.227),Vector3(.084,2.88,.44))
	for row in 3:
		var y:=.71+row*.641
		f.paint(CHARCOAL,.42,.61)
		f.bevel(Vector3(0,y-.065,.275),Vector3(3.34,.041,.42),Basis.IDENTITY,.008)
		f.paint(ICE if kind==OPTICS else AMBER,.39,0.,.43)
		f.bevel(Vector3(0,y-.077,.484),Vector3(3.24,.011,.014),Basis.IDENTITY,.004)
	f.paint(Color("223232"),.47,.54)
	f.bevel(Vector3(0,2.792,.241),Vector3(3.38,.331,.467))
	for j in 4:
		var p:=Vector3((j-1.5)*.79,2.625,.354)
		f.paint(Color("a0794a"),.32,.67)
		f.rod(p,p-Y*.026,.112,.102,22)
		f.paint(CREAM,.37,.0,1.12)
		f.rod(p-Y*.026,p-Y*.031,.084,-1.,22)

# Open-ended tube. Both ends seat inside a socket or a ferrule. Carry the
# frame along the tangent so a shallow change of curvature cannot flip it.
static func _bend(f: F, a: Vector3, b: Vector3, c: Vector3, d: Vector3, radius: float, steps := 12, sides := 10) -> void:
	Details.bend(f,a,b,c,d,radius,steps,sides)

static func _coffee(f: F, coarse:=false) -> void:
	Counter.new(f,_bend,coarse).coffee()

static func _grill(f: F, coarse:=false) -> void:
	Counter.new(f,_bend,coarse).grill()

static func _pot_finish()->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/vesper/stall_cookware.gdshader")
	mat.set_shader_parameter("burnish",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	mat.set_shader_parameter("scale",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	mat.set_shader_parameter("scoring",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	return mat

# Riveted tabs are tangent to the vessel. Spread the mounts along a chord
# rather than floating a single vertical ring off the two widest points.
static func _bail(f:F,p:Vector3,angle:float,top:float,booth:bool):
	var axis:=Basis(Y,angle)
	var start:=p+Y*(top-.067)
	var ends:=[]
	for sign_x:float in [-1.,1.]:
		var side:=axis*Basis(Y,sign_x*.296)
		var tab:=start+side.z*.214
		f.paint(CHARCOAL,.54,.39)
		f.soft_box(tab,Vector3(.044,.074,.009),.004,side)
		f.paint(CHROME.darkened(.19),.42,.64)
		f.soft_box(tab+side.z*.004,Vector3(.042,.072,.009),.004,side)
		for lift:float in [-.022,.022]:
			var rivet:=tab+Y*lift+side.z*.008
			f.paint(COPPER.darkened(.32),.44,.71)
			f.rod(rivet,rivet+side.z*.002,.009,-1.,8)
			f.paint(CHROME,.28,.82)
			f.rod(rivet+side.z*.002,rivet+side.z*.007,.007,.004,10)
		ends.append(tab+side.z*.006)
	var rise:=.046 if not booth else .03
	var bar:=start+axis.z*.274+Y*rise
	f.paint(Color("a19988"),.27,.76)
	for i in 2:
		var s:=2.*i-1.
		var a:Vector3=ends[i]
		var b:=bar+axis.x*.049*s
		_bend(f,a,a+axis.z*.034,b+axis.x*.043*s,b,.0115,7,8)
	f.rod(bar-axis.x*.049,bar+axis.x*.049,.0115,-1.,10,false)

static func _spigot(f:F,p:Vector3,angle:float):
	var axis:=Basis(Y,angle)
	var root:=p+Y*.155+axis.z*.194
	# Threaded bulkhead, compressed fibre seal and two spanner flats.
	f.paint(CHARCOAL,.67,.21)
	f.rod(root,root+axis.z*.013,.043,-1.,21)
	f.paint(Color("886839"),.34,.73)
	f.rod(root+axis.z*.012,root+axis.z*.016,.041,-1.,21)
	f.rod(root+axis.z*.016,root+axis.z*.034,.033,-1.,6)
	f.paint(COPPER,.33,.7)
	f.rod(root+axis.z*.033,root+axis.z*.061,.019,-1.,14)
	for h:float in [.037,.044,.049]:f.ring(root+axis.z*h,axis.z,.019,.002,14,4)
	var seat:=root+axis.z*.074
	f.rod(seat-axis.z*.02,seat+axis.z*.017,.026,-1.,8)
	f.rod(seat,seat+Y*.033,.021,.017,15)
	f.rod(seat+Y*.031,seat+Y*.044,.022,-1.,6)
	f.paint(CHARCOAL,.32,.55)
	f.rod(seat+Y*.044,seat+Y*.064,.009,-1.,9)
	var toggle:=axis*Basis(Y,.42)
	var head:=seat+Y*.065
	f.paint(COPPER,.3,.76)
	f.rod(head-toggle.x*.049,head+toggle.x*.049,.009,-1.,11)
	f.rod(head-Y*.009,head+Y*.011,.015,-1.,11)
	var nozzle:=seat+axis.z*.054-Y*.043
	_bend(f,seat+axis.z*.013,seat+axis.z*.044,nozzle+Y*.035,nozzle,.017,8,11)
	f.rod(nozzle+Y*.006,nozzle-Y*.005,.021,-1.,14)
	f.rod(nozzle-Y*.005,nozzle-Y*.026,.016,.014,14)
	f.paint(CHARCOAL,.7,.21)
	f.rod(nozzle-Y*.026,nozzle-Y*.027,.011,-1.,13)

static func _lid(f:F,p:Vector3):
	f.paint(Color("adab9f"),.33,.79)
	f.turned(p,[Vector2(.217,.0),Vector2(.22,.005),Vector2(.209,.012),
		Vector2(.186,.016),Vector2(.164,.029),Vector2(.108,.043),Vector2(.065,.048),Vector2(.006,.051)],46)
	f.rod(p+Y*.045,p+Y*.051,.013,.007,12)
	f.ring(p+Y*.008,Y,.218,.004,46,6)
	for s:float in [-1.,1.]:
		var root:=p+X*(s*.054)+Y*.047
		f.paint(CHARCOAL,.53,.42)
		f.rod(root,root+Y*.005,.017,-1.,12)
		f.paint(Color("958f7f"),.33,.8)
		_bend(f,root+Y*.003,root+Y*.039,p+Y*.086+X*.051*s,p+Y*.086,.009,9,8)
	f.paint(Color("332718"),.53,.37)
	f.ring(p+Y*.025+Z*.17,Y,.009,.003,14,6)

static func _pots(f: F, booth := false) -> void:
	for i in 3:
		var p := Vector3((i-1)*.592,0.,-.056)
		var high:float=[.383,.292,.412][i]
		f.paint(CHARCOAL,.39,.64)
		f.rod(p,p+Y*.062,.212,-1.,38)
		f.paint(CHARCOAL,.72)
		f.rod(p,p+Y*.009,.217,.213,36,false)
		f.paint(CHROME,.35,.67)
		f.turned(p,[Vector2(.212,.044),Vector2(.216,.049),Vector2(.215,.059),Vector2(.208,.063)],36)
		var dial:=p+Y*.033+Z*.206
		f.rod(dial,dial+Z*.015,.031,-1.,21)
		f.paint(CHARCOAL,.47,.21)
		f.rod(dial+Z*.014,dial+Z*.041,.026,.023,21)
		f.paint(Color("797568"),.34,.61)
		f.ring(dial+Z*.037,Z,.023,.002,22,5)
		for j in 11:
			var turn:=Basis(Z,j*TAU/11.)
			f.rod(dial+turn.y*.026+Z*.016,dial+turn.y*.023+Z*.036,.002,-1.,5,false)
		f.paint(CREAM,.49)
		f.box(dial+Z*.041,Vector3(.004,.035,.003),Basis(Z,.37-i*.32))
		f.paint(CHARCOAL,.39,.64)
		f.rod(p+Y*.061,p+Y*.072,.137,.125,28)
		f.paint(Color("ff7236"),.38,0.,.17 if i==1 else .49)
		f.ring(p+Y*.06,Y,.152,.011,40,6)
		f.paint(Color("383b33"),.48,.62)
		for j in 13:
			var turn:=Basis(Y,j*TAU/13.)
			f.box(p+Y*.065+turn.z*.161,Vector3(.017,.016,.041),turn)
		# Three vessels with different depths. The shape curls back inside
		# so the liquid and the lid both seat against formed steel.
		f.paint(Color("b7b4aa"),.32,.81,0.,28 if booth else 3)
		var first:=f._pos.size()
		var bowl:=[]
		for step in 8:
			bowl.append(Vector2(.124,.071).bezier_interpolate(Vector2(.184,.074),
				Vector2(.197,.101),Vector2(.202,.162),step/7.))
		bowl.append_array([Vector2(.216,high-.026),Vector2(.216,high-.013),Vector2(.222,high-.009),
			Vector2(.223,high-.006),Vector2(.221,high-.002),Vector2(.216,high),
			Vector2(.212,high-.002),Vector2(.210,high-.006),Vector2(.207,high-.026),Vector2(.199,high-.063)])
		var cuts:=32 if booth else 56
		f.turned(p,bowl,cuts)
		for k in range(first,f._pos.size()):
			f._uv[k].x=float((k-first)%(cuts+1))/cuts
		f.paint(CHROME,.23,.82)
		f.ring(p+Y*(high-.006),Y,.221,.0045,cuts,7)
		var spin:float=[1.031,-.482,1.893][i]
		_bail(f,p,spin,high,booth)
		_bail(f,p,spin+PI,high,booth)
		if i==1:
			_lid(f,p+Y*high)
			continue
		if not booth:_spigot(f,p,-.37 if i==2 else .28)
		var broth:=p+Y*(high-.043)
		f.paint(Color("c46a29"),.4)
		f.drink(broth,.204,cuts,F.Drink.BROTH)
		for j in 21:
			var t:=Basis(Y,2.4*j+i*.47)
			var piece:=broth+t.z*(.024+.007*j)
			if j%3==0:
				# The ends disappear under the stock. The highest point of
				# the bend stays below the rolled lip even on the low side.
				f.paint(CREAM,.37)
				_bend(f,piece-t.x*.042-Y*.007,piece+t.z*.023+Y*.029,
					piece-t.z*.017+Y*.022,piece+t.x*.037-Y*.009,.005,7,6)
			elif j%3==1:
				f.paint(Color("719840"),.47)
				f.ring(piece+Y*.004,(Y+t.x*.39).normalized(),.011,.003,10,4)
			else:
				f.paint(Color("bd7934").darkened((j%4)*.091),.42)
				f.soft_box(piece,Vector3(.045,.023,.026),.007,t*Basis(X,.16+.083*j))
		var tip:=p+X*(.157 if i==0 else -.105)+Y*(high+.211+.028*i)
		var shaft:=p+Z*.07+Y*(high-.082)
		f.paint(CHROME,.34,.69)
		f.rod(shaft,tip,.009,-1.,10)
		f.paint(OAK,.44,0.,0.,F.TIMBER)
		f.rod(shaft.lerp(tip,.63),tip,.017,.019,11)
		f.paint(COPPER,.39,.66)
		f.rod(shaft.lerp(tip,.63),shaft.lerp(tip,.69),.018,-1.,11)
		f.rod(tip,tip+(tip-shaft).normalized()*.005,.019,.016,11)

static func _tap(f: F, coarse:=false) -> void:
	Counter.new(f,_bend,coarse).taps()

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

static func _vending(f: F) -> Array:
	return preload("res://scripts/vesper/cold_equipment.gd").vending(f)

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
