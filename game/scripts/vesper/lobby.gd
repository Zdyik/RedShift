extends RefCounted
## The visible fittings are baked once per district. A street address, a
## concierge and the two exhibition labels belong to the individual lobby.
const F = preload("res://scripts/relay_forge.gd")
const Furniture = preload("res://scripts/relay_furniture.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Task = preload("res://scripts/task_lighting.gd")
const Bed = preload("rain_bed.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Type = preload("res://scripts/vesper/typecase.gd")
const Suites = preload("res://scripts/vesper/suites.gd")
const Exhibits = preload("res://scripts/vesper/district_exhibits.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GRAPHITE := Color("172027")
const SLATE := Color("445567")
const STEEL := Color("a7b6bf")
const BONE := Color("f2ecd7")
const WARM := Color("ffda9a")
const DESK := Vector3(5.89,0,-5.42)
const DESK_TURN := -0.69
const SIGN := Vector3(0,3.705,-14.86)
const HUES := [Color("ff4c28"),Color("ffcd56"),Color("49f0ff"),Color("9856ff"),Color("e6bc52"),Color("ed653c")]
const TRIM := [Color("a57b4c"),Color("b06942"),Color("bad5dd"),Color("b18eac"),Color("bc9657"),Color("d49842")]
const VELVET := [Color("95342a"),Color("855138"),Color("365978"),Color("822658"),Color("16765f"),Color("843818")]
const ART := ["TIDE INDEX","HELIOS DRIVE","THE AXIS","NOCTURNE","SEED BANK","PERIHELION"]
static var _layouts := {}
static var _frames := {}
static var _gardens := {}
static var _exhibits := {}
static var _surface: ShaderMaterial
static var _bench_mesh: ArrayMesh
static var _rail_mesh: ArrayMesh
var _parts: Array = []
var _district: int
var _ink: Color
var _accent: Color
var _edge: Color


func _prepare(district: int) -> void:
	_district = district
	_ink = Plan.INK[district]
	_accent = HUES[district]
	_edge = TRIM[district]
	if not _surface:
		_surface = ShaderMaterial.new()
		_surface.shader = preload("res://shaders/vesper/lobby.gdshader")
		_surface.set_shader_parameter("poster", preload("res://assets/vesper/adverts/wall.png"))
		_surface.set_shader_parameter("metal", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_surface.set_shader_parameter("satin", preload("res://assets/finishes/vesper_2.png"))
		_surface.set_shader_parameter("vinyl", preload("res://assets/finishes/vesper_3.png"))
		_surface.set_shader_parameter("fabric", preload("res://assets/botanical/wool_boucle_diff_1k.jpg"))
		_surface.set_shader_parameter("planter", preload("res://worlds/jing/materials/forest/island_tree_02_leaves_diff_1k.jpg"))
		_surface.set_shader_parameter("planter_n", preload("res://worlds/jing/materials/forest/island_tree_02_leaves_nor_gl_1k.jpg"))
		_surface.set_shader_parameter("planter_a", preload("res://worlds/jing/materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
		_surface.set_shader_parameter("timber", preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))
		_surface.set_shader_parameter("walnut", preload("res://assets/surfaces/wood_table_worn_diff_1k.jpg"))
		_surface.set_shader_parameter("walnut_n", preload("res://assets/surfaces/wood_table_worn_nor_gl_1k.jpg"))
		_surface.set_shader_parameter("walnut_r", preload("res://assets/surfaces/wood_table_worn_rough_1k.jpg"))
		_surface.set_shader_parameter("hairlines", preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))

# Two static profiles shared by all floors. The precision of the contact plane
# matters here, as the traveller's cup and camera stand on different boards.
func joinery(parent: Node3D, district: int, seats: Array[Transform3D], rails: Array[Transform3D], key: int, travel_seat := -1) -> void:
	_prepare(district)
	if not _bench_mesh:
		var f := F.new()
		_seat(f)
		_bench_mesh = Batch.near_mesh(f)
	var wear := []
	for i in seats.size():
		wear.append(Color(posmod(hash(Vector2i(key,i)),997)/997.,1. if i==travel_seat else 0.,0.))
	F.many(parent,"Slatted seats",_bench_mesh,_surface,seats,wear,0.,true,0.,200.)
	if rails.is_empty(): return
	if not _rail_mesh:
		var f := F.new()
		f.paint(Color("986843"),.32,.045,0.,27)
		f.soft_box(Vector3.ZERO,Vector3(3.747,.074,.098),.033)
		f.paint(Color("976d42"),.31,.71)
		f.bevel(-Y*.041,Vector3(3.76,.019,.072))
		for s: float in [-1.,1.]:
			var tip := X*1.832*s
			f.soft_box(tip-Y*.079,Vector3(.081,.099,.081),.014)
			f.soft_box(tip,Vector3(.047,.08,.104),.035)
			f.paint(SLATE,.41,.57)
			f.rod(tip-Y*.075-Z*.035,tip-Y*.075-Z*.046,.013,-1.,6)
			f.paint(Color("976d42"),.31,.71)
		_rail_mesh = Batch.near_mesh(f)
	F.many(parent,"Brass saddle rails",_rail_mesh,_surface,rails,[],0.,true,0.,200.)

func _seat(f: F) -> void:
	# Cast sleds and splayed legs under a pair of channels. The transverse
	# retainers line up with the two rows of countersunk screws.
	var bronze := Color("aa7946")
	for side: float in [-1.,1.]:
		var foot := X*1.185*side
		f.paint(GRAPHITE,.47,.56)
		f.soft_box(foot+Y*.038,Vector3(.174,.066,.737),.023)
		f.bevel(Z*side*.302+Y*.342,Vector3(2.93,.091,.074))
		f.paint(SLATE,.36,.61)
		f.soft_box(X*1.43*side+Y*.415,Vector3(.126,.062,.836),.019)
		for edge: float in [-1.,1.]:
			var base := foot+Y*.066+Z*(edge*.273)
			var top := foot+Y*.334+Z*(edge*.29)
			f.rod(base,top,.079,.047,10)
			f.paint(bronze,.34,.73)
			f.rod(base,base+Y*.028,.084,.082,12)
			f.paint(SLATE,.36,.61)
			f.rod(top-Y*.011,top-Y*.011+Z*edge*.059,.023,-1.,6)
	f.bevel(Y*.415,Vector3(.126,.062,.831))
	for j in 6:
		var seat := Vector3(.002*sin(j*1.49),.498,(j-2.5)*.146)
		var board := Color("90613f").darkened([.05,.16,.018,.03,.19,.07][j])
		f.paint(board,.32,.04,0.,26)
		# The ends were dressed separately. On two corners, nibble away the
		# rolled lip on the end grain without opening seams in the mesh.
		var first := f._pos.size()
		f.soft_box(seat,Vector3(3.092+.012*cos(j*3.7),.104,.134),.012+.003*cos(j))
		if j==1 or j==5:
			for k in range(first,f._pos.size()):
				var v := f._pos[k]
				if v.x < -1.5 and v.y>.535 and v.z-seat.z>.047:
					f._pos[k] = v+Vector3(.009,-.004,-.004)
		for s: float in [-1.,1.]:
			var screw := seat+Y*.052+X*(s*1.43)
			f.paint(GRAPHITE,.58,.27)
			f.rod(screw-Y*.002,screw+Y*.001,.019,.017,12)
			f.paint(bronze,.28,.68)
			f.rod(screw+Y*.0004,screw+Y*.003,.014,.012,12)
			f.paint(GRAPHITE,.58,.31)
			f.box(screw+Y*.003,Vector3(.016,.001,.003),Basis(Y,1.97*j+.91*s))

# The LED supply and reader wiring sit behind removable folded covers.
# The return runs over the junction between the jamb and the wall. Its
# inboard flange stops short of the diffuser, clear of the door opening.
func _jamb_covers(f: F, side: float) -> void:
	var hand := side > 0.
	for i in 3:
		var mid := .732+i*.782
		var wrap := Vector3(side*1.594,mid,4.364)
		f.paint(GRAPHITE,.44,.42)
		f.bevel(wrap,Vector3(.484,.705,.074),Basis.IDENTITY,.011)
		# The three joints are staggered, so the centre one clears the
		# service lock. A shorter removable section exposes the terminals.
		var split := mid+(.088 if i==1 else -.06)*side
		for part: float in [-1.,1.]:
			var end := mid+part*.348
			var size := absf(end-split)-.009
			var cover := Vector3(side*1.496,(split+end)*.5,4.408)
			var touch := i==1 and hand
			var enamel := SLATE.lerp(GRAPHITE,.12 if i==2 else .39)
			f.paint(enamel,.37 if touch else .51,.39,0.,29)
			f.bevel(cover,Vector3(.269,size,.045),Basis.IDENTITY,.009)
			# A pressed lip changes depth at each join. The cable raceway
			# alongside it is dulled above hand height, polished at the pad.
			var trim := _edge.darkened(.05 if touch else (.23 if i==0 else .14))
			f.paint(trim,.26 if touch else .46,.63,0.,29)
			f.bevel(cover+X*(side*.194)-Z*.001,Vector3(.069,size,.031),Basis.IDENTITY,.006)
			f.bevel(cover-X*(side*.119)+Z*.024,Vector3(.022,size-.038,.019),Basis.IDENTITY,.004)
			# Heat slots on the supply side, two finger recesses on the
			# cover most often opened to service the card reader.
			if not hand or i==2:
				f.paint(GRAPHITE,.56,.23)
				for j in 4:
					f.box(cover+Vector3(.008*side,part*(size*.5-.062-j*.04),.022),Vector3(.158,.017,.006))
			elif touch:
				f.paint(GRAPHITE,.41,.44)
				f.bevel(cover+Z*.021,Vector3(.105,.063,.015),Basis.IDENTITY,.003)
				f.paint(_edge,.3,.67,0.,29)
				f.bevel(cover+Z*.032+Y*.022,Vector3(.112,.019,.024),Basis.IDENTITY,.004)
		var tongue := Vector3(side*1.543,split,4.425)
		f.paint(STEEL.lerp(SLATE,.66),.41,.59,0.,29)
		f.bevel(tongue,Vector3(.423,.053,.043),Basis.IDENTITY,.007)
		for x: float in [1.407,1.689]:
			var stud := Vector3(side*x,split,4.446)
			f.paint(GRAPHITE,.49,.58)
			f.rod(stud-Z*.003,stud+Z*.004,.016,-1.,8)
			f.paint(_edge,.41,.61)
			f.rod(stud+Z*.003,stud+Z*.006,.01,-1.,6)

# The door modules carry the same joinery and instrument finish as the desk.
# Their working depth is 20 cm, inside the depth of the existing jambs.
func corridors(parent: Node3D, district: int, rooms: Array[Transform3D]) -> void:
	_prepare(district)
	if not _frames.has(district):
		var f := F.new()
		for side: float in [-1.,1.]:
			f.paint(GRAPHITE,.29,.38)
			f.bevel(Vector3(side*2.81,1.92,4.334),Vector3(2.67,3.12,.056),Basis.IDENTITY,.024)
			_jamb_covers(f,side)
			for j in range(1,11):
				var pos := Vector3(side*(1.69+j*.218),1.92,4.375)
				var timber := Color("92603c").lightened(.052+.052*cos(j*2.34+side))
				f.paint(_edge if j%5==0 else timber,.31,.36,0.,0 if j%5==0 else 23)
				f.bevel(pos,Vector3(.078,3.09,.057),Basis.IDENTITY,.009)
			for y in [.47,3.28]:
				f.paint(_edge,.25,.69)
				f.box(Vector3(side*2.88,y,4.417),Vector3(2.37,.024,.032))
			# The light channel clips to the jamb at the two diffuser
			# joints. The straps continue under the reader into the battens.
			for h: float in [1.123,1.905]:
				var pin := Vector3(side*1.31,h,4.25)
				f.paint(SLATE,.43,.52)
				f.bevel(pin,Vector3(.171,.073,.426),Basis.IDENTITY,.008)
				f.paint(_edge,.37,.65)
				f.bevel(pin+Z*.211,Vector3(.171,.04,.021),Basis.IDENTITY,.005)
				f.rod(pin+Z*.22,pin+Z*.23,.01,-1.,7)
				f.box(Vector3(side*1.77,h,4.424),Vector3(.762,.033,.034))
				f.paint(GRAPHITE,.43,.61)
				f.bevel(Vector3(side*1.69,h,4.386),Vector3(.115,.096,.077))
			# Breaks in the service skirting follow the cover joints below.
			for j in 2:
				var join := Vector3(side*(2.385+.97*j),.187,4.398)
				f.paint(SLATE,.46,.52)
				f.bevel(join,Vector3(.048,.372,.031),Basis.IDENTITY,.006)
				for up: float in [-.119,.119]:
					f.paint(_edge,.44,.64)
					f.rod(join+Y*up+Z*.014,join+Y*up+Z*.021,.013,-1.,7)
			var badge := Vector3(side*1.82,1.41,4.445)
			f.paint(GRAPHITE,.22,.62)
			f.bevel(badge,Vector3(.32,.601,.107),Basis.IDENTITY,.028)
			f.paint(_ink,.26,.08,1.37,F.SCREEN)
			f.box(badge+Z*.061+Y*.088,Vector3(.254,.33,.018))
			f.paint(_edge,.24,.68)
			f.box(badge+Z*.067-Y*.136,Vector3(.214,.027,.018))
			# Separate folded guards cover the shoe end of the jamb. Leave the
			# original reveal and passage clear.
			var toe := Vector3(side*1.32,.166,4.25)
			f.paint(_edge,.39,.58,0.,28)
			f.bevel(toe,Vector3(.177,.317,.395),Basis.IDENTITY,.012)
			f.paint(SLATE,.45,.51)
			f.bevel(toe+Y*.158,Vector3(.179,.022,.401),Basis.IDENTITY,.004)
			for up: float in [-.107,.107]:
				var stud := toe+Y*up+Z*.197
				f.paint(GRAPHITE,.32,.59)
				f.rod(stud-Z*.006,stud+Z*.004,.012,-1.,8)
				f.paint(STEEL,.35,.67)
				f.rod(stud+Z*.003,stud+Z*.005,.007,-1.,6)
			# Gusset between the lintel and jamb, with a small clearance
			# below the glass reader for its cable gland and a service lock.
			f.paint(_edge,.29,.69)
			f.bevel(Vector3(1.406*side,2.667,4.448),Vector3(.268,.083,.043),Basis(Z,-.785*side))
			f.rod(badge-Y*.334,badge-Y*.289,.039,-1.,8)
			var lock := badge-Y*.211+Z*.055+X*(.064*side)
			f.rod(lock-Z*.009,lock+Z*.007,.034,-1.,12)
			f.paint(GRAPHITE,.38,.57)
			f.box(lock+Z*.007,Vector3(.006,.029,.003))
			# Split brass shades protect vertical wash lights.
			var glow := Vector3(side*3.72,1.97,4.46)
			f.paint(WARM,.27,.12,1.84)
			f.rod(glow-Y*.541,glow+Y*.541,.087,-1.,10)
			f.paint(_edge,.27,.81)
			for h in [-.53,-.35,.35,.53]:
				f.rod(glow+Y*(h-.034),glow+Y*(h+.034),.116,-1.,10)
			# The companion panel carries a landscape inlay instead of a second dial.
			if side < 0.: continue
			# A sculpted lunar dial holds a different district colour in its core.
			var c := Vector3(side*2.84,1.94,4.43)
			f.paint(GRAPHITE,.28,.37)
			f.rod(c-Z*.049,c+Z*.023,.629,-1.,28)
			f.paint(_edge,.25,.69)
			f.ring(c+Z*.038,Z,.607,.026,35,6)
			f.ring(c+Z*.034,Z,.529,.014,33,5)
			for i in 14:
				var a := i*TAU/14.
				var direction := X*cos(a)+Y*sin(a)
				f.rod(c+direction*.447+Z*.044,c+direction*.519+Z*.044,.012,-1.,5)
			f.paint(_ink,.31,.38,.91,F.PULSE)
			f.ring(c+Z*.054,Z,.357,.021,32,6,.2,5.13)
			f.paint(_accent,.27,.29,.6)
			f.ball(c+Z*.074,Vector3(.145,.145,.059),16,9)
			f.paint(BONE,.2,.61)
			f.ring(c+Z*.157,Z,.216,.014,26,5)
			f.rod(c+Vector3(-.31,-.179,.18),c+Vector3(.39,.225,.18),.014,-1.,7)
		_frames[district] = Batch.near_mesh(f)
	F.many(parent,"Suite portals",_frames[district],_surface,rooms,[],27.,false,0.,14.)


# The four double light boxes share the district mesh. A private RNG keeps
# the print order tied to the building address, independent of load order.
func _posters(mesh: MeshInstance3D, seed_id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var general := [18,19,20,21,22,23]
	var guests := [0,1,2,3,4,5]
	guests.erase(_district)
	var pages: Array[int] = []
	# At most one visiting campaign per outside district. The two local
	# entrance pages stay outside, with the third facing the arriving guest.
	for i in rng.randi_range(4,5):
		pages.append(general.pop_at(rng.randi_range(0,general.size()-1)))
	while pages.size()<7:
		var area: int = guests.pop_at(rng.randi_range(0,guests.size()-1))
		pages.insert(rng.randi_range(0,pages.size()),area*3+rng.randi_range(0,2))
	pages.insert(rng.randi_range(4,7),_district*3+2)
	mesh.set_instance_shader_parameter("entry_prints",Vector4(pages[0],pages[1],pages[2],pages[3]))
	mesh.set_instance_shader_parameter("rear_prints",Vector4(pages[4],pages[5],pages[6],pages[7]))

func decorate(parent: Node3D, district: int, seed_id: int, address: String, title: String) -> void:
	_prepare(district)
	if not _layouts.has(district):
		_parts = []
		var f := F.new()
		_foyer(f)
		_counter(f)
		_lounge(f)
		_mobile(f)
		_gallery(f)
		_layouts[district] = [Batch.near_mesh(f), _parts]
	var layout: Array = _layouts[district]
	var mesh := Kit.mi(parent,layout[0],_surface)
	mesh.name = "Atrium fittings"
	_posters(mesh,seed_id)
	var body := Kit.collision_body(parent)
	body.name = "Atrium furniture"
	_attach(body,layout[1])
	_concierge(parent,seed_id)
	var desk := Transform3D(Basis(Y,DESK_TURN),DESK)
	var lounge := _lounge_pose()
	parent.contacts.contact(DESK,Vector2(4.34,.783),.156,.71,.18,desk.basis)
	parent.contacts.contact(DESK,Vector2(4.52,.924),.52,.29,.24,desk.basis)
	parent.contacts.contact(desk*Vector3(0,0,-2.045),Vector2(3.76,.187),.35,.67,.12,desk.basis)
	for side in [-1.,1.]:
		var hub := Vector3(side*6.23,0,-16.19)
		parent.contacts.contact(hub,Vector2.ONE*2.673,.197,.68,1.)
		parent.contacts.contact(hub,Vector2.ONE*2.62,.62,.25,1.)
		parent.contacts.contact(hub,Vector2.ONE*(1.134 if side<0. else 1.171),.147,.51,1.,Basis.IDENTITY,.8099)
		parent.contacts.contact(Vector3(side*8.99,0,-1.65),Vector2.ONE*.716,.29,.74,1.)
		for z: float in [-4.72,-16.2]:
			parent.contacts.contact(Vector3(side*10.82,0,z),Vector2(.165,4.38),.34,.44,.27)
		parent.contacts.contact(Vector3(side*7.45,0,-.38),Vector2(5.76,.246),.31,.51,.17)
		var sofa := Vector3(-6.32,0,-5.29+side*1.81)
		parent.contacts.contact(lounge*sofa,Vector2(3.09,.709),.295,.58,.29,lounge.basis,.0179)
		var table := Vector3(-6.35+side*.818,0.,-5.29)
		parent.contacts.contact(lounge*table,Vector2.ONE*.55,.117,.68,1.,lounge.basis,.0179)
		parent.contacts.contact(lounge*table,Vector2.ONE*.84,.388,.22,1.,lounge.basis,.0179)
		parent.contacts.contact(lounge*(table+Vector3(-.153,0,.128)),Vector2.ONE*.084,.047,.57,1.,lounge.basis,.5309)
		parent.contacts.contact(lounge*(table+Vector3(.194,0,-.132)),Vector2(.23,.304),.028,.52,.13,lounge.basis,.5309)
	Task.mount(parent,null,desk*Vector3(.58,3.03,-.264),desk*Vector3(-.24,1.06,0.),
			WARM,4.6,4.,48.,.052,BONE,1.49)
	Task.mount(parent,null,Vector3(-5.8,7.74,-7.98),Vector3(-6.32,.51,-5.29),
			WARM,16.,10.,24.,.18,VELVET[district],2.4)
	# Dimensions refer to the visible front surfaces, including the case
	# returns. The same tower identity repeats on the street and lift core.
	Type.nameplate(parent,title,district,desk*Vector3(0,.654,.495),
			DESK_TURN,Vector2(2.25,.188),.014,BONE,0.)
	# Both rows sit against the same dark plaque. The number is a separate
	# brass casting and receives the lamp above the desk, with no backlight.
	var number_face:=Type.ROMAN if district in [0,4,5] else Type.ADDRESS
	Type.raised(parent,address,number_face,desk*Vector3(0,.392,.495),DESK_TURN,
		Vector2(.89,.115),.011,Type.BRASS,0.).name="ConciergeAddress"
	Type.transfer(parent,"LIFTS",Type.CIVIC,SIGN+Vector3(-.153,0,.1195),0.,1.49,.341,BONE,"glass")
	Type.transfer(parent,"STREET",Type.CIVIC,SIGN+Vector3(.153,0,-.1195),PI,1.49,.335,Type.PORCELAIN,"glass")
	Type.raised(parent,"RECEPTION",Type.ADDRESS,desk*Vector3(0,2.48,-1.8745),DESK_TURN,
		Vector2(2.07,.195),.018,Type.BRASS,0.)
	Type.raised(parent,ART[district],Type.ROMAN,Vector3(6.23,.497,-14.847),
			0.,Vector2(1.461,.126),.006,Color("f5cb8a"),0.)
	# One shallow pool from the illuminated ring catches the satin face,
	# while the lettering remains entirely non-emissive.
	_wash(parent,Vector3(6.23,.757,-14.405),BONE,.55,1.28)
	Type.transfer(parent,"01   /   "+Plan.NAMES[district].to_upper(),Type.CIVIC,
			Vector3(-10.788,4.22,-4.72),PI*.5,3.65,.321,Type.PORCELAIN,"glass")
	# The two reception displays are real room directories using the same
	# building seed as the corresponding suite door plates.
	for side: float in [-1.,1.]:
		var monitor := desk * Vector3(.76*side,1.394,-.113)
		var first := 0 if side<0. else 6
		var heading := "LEVEL 01       %03d – %03d" % [first+101,first+106]
		Type.transfer(parent,heading,Type.SERIAL,monitor+Y*.126,DESK_TURN,.456,.034,Type.BRASS,"led",14.)
		Type.transfer(parent,Suites.directory(seed_id,first),Type.SERIAL,monitor-Y*.021-desk.basis.x*.207,
				DESK_TURN,.436,.031,Type.PORCELAIN,"glass",14.,true)
	for p: Vector3 in [Vector3(5.57,2.92,-4.63),Vector3(-6.44,2.69,-4.9)]:
		_wash(parent,p,WARM,3.95,5.)
	_wash(parent,Vector3(0,4.81,-10.96),_ink,5.6,8.)
	_wash(parent,Vector3(6.23,2.55,-16.14),_accent,2.8,4.2)

func _wash(parent: Node3D, pos: Vector3, hue: Color, energy: float, reach: float) -> void:
	var light := Kit.omni(parent,pos,hue,energy,reach)
	light.light_volumetric_fog_energy = .04
	light.light_specular = .21


func _attach(body: StaticBody3D, parts: Array, at := Transform3D.IDENTITY) -> void:
	for part: Array in parts:
		var owner := body.create_shape_owner(body)
		body.shape_owner_set_transform(owner,at * part[0])
		body.shape_owner_add_shape(owner,part[1])


func gardens(parent: Node3D, district: int) -> void:
	_prepare(district)
	if not _gardens.has(district):
		var f := F.new()
		_parts = []
		# A shallow, ribbed reservoir under each pot. The glow is confined
		# to the two narrow diffusers, leaving the view through the glass clear.
		f.paint(GRAPHITE,.34,.42)
		f.rod(Vector3.ZERO,Y*.137,.498,.443,32)
		f.paint(_edge,.25,.71)
		f.rod(Y*.129,Y*.208,.451,.404,32)
		f.paint(_ink,.28,.12,1.78)
		f.ring(Y*.091,Y,.471,.014,32,5)
		f.ring(Y*.203,Y,.386,.013,32,5)
		_round(f,Vector3.ZERO,.208,.49)
		_planter(f,Y*.208,.74)
		for i in 18:
			var spoke := Vector3(cos(i*TAU/18.),0,sin(i*TAU/18.))
			f.paint(_edge,.29,.69)
			f.rod(Y*.217+spoke*.266,Y*.685+spoke*.363,.013,.009,6,false)
			f.paint(_accent if i%3 else _ink,.27,.15,1.24)
			f.ball(Y*.746+spoke*.285,Vector3(.018,.018,.018),6,4)
		_gardens[district] = [Batch.near_mesh(f),_parts]
	var garden: Array = _gardens[district]
	var body := Kit.collision_body(parent)
	body.name = "Sky planters"
	var poses := []
	for x: float in [-15.,15.]:
		for z: float in [-24.,-51.]:
			var pose := Transform3D(Basis(Y,poses.size()*2.4),Vector3(x,0,z))
			poses.append(pose)
			_attach(body,garden[1],pose)
			parent.contacts.contact(pose.origin,Vector2.ONE*.99,.35,.72,1.)
	Kit.multi(parent,garden[0],_surface,poses).name = "Window gardens"


func observatory(parent:Node3D,district:int,at:Vector3):
	_prepare(district)
	if not _exhibits.has(district):
		var f:=F.new()
		_parts=[]
		Exhibits.new().build(self,f,district)
		_exhibits[district]=[Batch.near_mesh(f),_parts]
	var fixture:Array=_exhibits[district]
	var axes:=Basis(Y,-.24 if district in [1,2] else .12)
	var pose:=Transform3D(axes,at)
	var display:=Kit.mi(parent,fixture[0],_surface)
	display.name="Crown workspace"
	display.transform=pose
	var body:=Kit.collision_body(parent)
	_attach(body,fixture[1],pose)
	for part:Array in fixture[1]:
		var base:Transform3D=pose*part[0]
		var shape:Shape3D=part[1]
		var footprint:Vector2
		if shape is BoxShape3D:
			footprint=Vector2(shape.size.x,shape.size.z)
		elif shape is CylinderShape3D:
			footprint=Vector2.ONE*(2.*shape.radius)
		else:
			continue
		parent.contacts.contact(base.origin-Y*base.origin.y,footprint,.21,.64,.19,base.basis)

func _concierge(parent: Node3D, seed_id: int) -> void:
	var idx := posmod(seed_id,4)
	var at := Transform3D(Basis(Y,DESK_TURN), DESK)
	var host := Actor.make("Reception",{
		"resident":true,"female":idx < 2,"height":1.69 + idx * .037,
		"hair":["bun","ponytail","short","short"][idx],"hair_col":Color(["42282b","261f38","3d3a39","1c1814"][idx]),
		"top":VELVET[_district].lerp(GRAPHITE,.28),"pants":GRAPHITE,
		"skin":Color(["e6b095","aa7051","714431","c08a71"][idx])})
	host.position = at * Vector3(0,0,-.849)
	host.rotation.y = DESK_TURN + PI
	host.phase = idx * 1.4
	parent.add_child(host)
	Kit.box(host.J.chest, Vector3(.082,.041,.013), Mats.fixture(_ink,.24,.06,_ink,.92),
			Vector3(.098,.124,-.139),Vector3.ZERO,.005,false)


func _solid(f: F, p: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_parts.append([f.at * Transform3D(turn,p),shape])


func _round(f: F, p: Vector3, h: float, r: float) -> void:
	var shape := CylinderShape3D.new()
	shape.height = h
	shape.radius = r
	_parts.append([f.at * Transform3D(Basis.IDENTITY,p + Y*h*.5),shape])


func _foyer(f: F) -> void:
	for s: float in [-1.,1.]:
		for i in 4:
			var x := (8.42+i*.49) * s
			f.paint(_edge if i == 0 else SLATE,.34,.68)
			f.rod(Vector3(x,7.93,-.01),Vector3(x,7.93,-18.95),.052+.041*i,-1.,12)
			for j in 6:
				f.paint(GRAPHITE,.48,.42)
				f.rod(Vector3(x,7.93,-.63-j*3.51),Vector3(x,7.93,-.74-j*3.51),.084+.041*i,-1.,12)
		for z: float in [-4.72,-16.2]:
			var wall := Vector3(s*10.89,0,z)
			var turn := Basis(Y,-s*PI*.5)
			f.at = Transform3D(turn,wall)
			f.paint(GRAPHITE,.39,.24)
			f.bevel(Y*2.51,Vector3(4.42,4.95,.204),Basis.IDENTITY,.087)
			f.bevel(Vector3(0,.066,.041),Vector3(4.39,.129,.196),Basis.IDENTITY,.012)
			f.paint(SLATE,.43,.54,0.,28)
			f.bevel(Vector3(0,.134,.105),Vector3(4.38,.037,.078),Basis.IDENTITY,.005)
			f.paint(_edge,.28,.73)
			f.box(Y*3.61+Z*.125,Vector3(4.26,.06,.07))
			for i in 2:
				var pos := Vector3(1.013 if i else -1.013,1.992,.127)
				f.paint(STEEL,.32,.64)
				f.bevel(pos,Vector3(1.621,3.14,.082))
				# Keep a physical rubber seal between the glass and the bezel.
				f.paint(GRAPHITE,.64,.04)
				f.bevel(pos+Z*.041,Vector3(1.555,3.071,.011),Basis.IDENTITY,.002)
				var slot := i+(2 if s>0. else 0)+(4 if z < -10. else 0)
				f.paint(Color(BONE,(slot+.5)/8.),.23,.08,1.,F.ART)
				f.panel(pos+Z*.048,Vector2(1.516,3.032))
			_solid(f,Y*2.5,Vector3(4.42,5.0,.323))
			# Door to the poster light box, pull tabs and a louvred
			# convection outlet at the top of the frame.
			for x: float in [-1.96,1.96]:
				f.paint(SLATE,.32,.48)
				f.bevel(Vector3(x,1.937,.123),Vector3(.168,3.238,.054))
				f.paint(_edge,.43,.7)
				for up in [.49,1.32,2.8,3.4]:
					f.bevel(Vector3(x,up,.153),Vector3(.194,.124,.061))
			for j in 4:
				f.paint(SLATE,.39,.58)
				f.box(Vector3(0,4.315+.103*j,.136),Vector3(3.83,.038,.094),Basis(X,-.34))
			f.at = Transform3D.IDENTITY
		for z: float in [-1.03,-7.98,-14.12,-18.51]:
			f.paint(SLATE,.34,.48)
			f.box(Vector3(s*5.65,8.081,z),Vector3(10.63,.49,.36))
			f.paint(WARM,.24,.25,2.59)
			f.box(Vector3(s*5.73,7.831,z),Vector3(8.28,.041,.147))
		f.paint(STEEL,.27,.73)
		f.rod(SIGN+Vector3(s*.914,.18,0),SIGN+Vector3(s*.914,4.97,0),.019)
		_planter(f,Vector3(s*8.99,0,-1.65),1.02)
		# The steel shell runs to z = -0.30. Mount the ribs on its inner face.
		f.paint(GRAPHITE,.34,.29)
		f.bevel(Vector3(s*7.45,.165,-.38),Vector3(5.79,.326,.25))
		f.box(Vector3(s*7.45,1.026,-.343),Vector3(5.79,.085,.12))
		for i in 23:
			var x := (4.7 + i*.252)*s
			var high := 3.7 + .83*sin(i*.28+_district) + .53*cos(i*.74)
			f.paint(_edge,.32,.73)
			f.rod(Vector3(x,.22,-.39),Vector3(x,high,-.39),.048,-1.,8)
			f.paint(_ink if i%3 else _accent,.22,.39,1.53,F.PULSE)
			f.rod(Vector3(x,high,-.39),Vector3(x,high+.171,-.39),.05,-1.,8)
		_solid(f,Vector3(s*7.45,2.5,-.399),Vector3(5.79,5.,.196))
	f.paint(GRAPHITE,.28,.26)
	f.bevel(SIGN,Vector3(2.51,.521,.239),Basis.IDENTITY,.068)
	f.paint(_ink,.23,.28,2.01)
	f.box(SIGN-Y*.247,Vector3(2.13,.035,.247))
	# Die-cut arrows remain visible on both sides regardless of font glyphs.
	for s: float in [-1.,1.]:
		var root := SIGN+Vector3(.721*s,.011,.12*s)
		f.paint(_ink if s<0. else BONE,.32,.18,.62)
		f.box(root-Y*.025,Vector3(.035,.185,.008))
		for side: float in [-1.,1.]:
			f.box(root+Vector3(side*.047,.057,0),Vector3(.034,.147,.008),Basis(Z,side*PI*.25))


func _counter(f: F) -> void:
	f.at = Transform3D(Basis(Y,DESK_TURN),DESK)
	f.paint(GRAPHITE,.33,.42)
	f.bevel(Y*.092,Vector3(4.379,.181,.813),Basis.IDENTITY,.064)
	f.paint(_edge,.29,.75)
	f.bevel(Y*.18,Vector3(4.171,.094,.816))
	f.paint(SLATE,.36,.32)
	f.bevel(Y*.551,Vector3(4.48,.778,.906),Basis.IDENTITY,.13)
	f.paint(GRAPHITE,.33,.46)
	f.bevel(Vector3(0,.55,.46),Vector3(2.72,.621,.07))
	f.paint(_edge,.28,.68)
	for s: float in [-1.,1.]:
		f.box(Vector3(s*.83,.392,.495),Vector3(.558,.007,.004))
		for h: float in [.308,.793]:
			var pin := Vector3(1.281*s,h,.494)
			f.rod(pin,pin+Z*.005,.014,-1.,10)
	for s: float in [-1.,1.]:
		for i in 8:
			f.paint(_edge,.31,.74)
			f.box(Vector3(s*(1.438+i*.092),.554,.464),Vector3(.034,.712,.066))
	f.paint(_ink,.27,.17,2.42)
	f.bevel(Y*.93,Vector3(4.541,.057,.958))
	f.paint(Color("533728"),.32,.08,0.,23)
	f.bevel(Y*1.00,Vector3(4.68,.118,1.067),Basis.IDENTITY,.043)
	_solid(f,Y*.527,Vector3(4.68,1.055,1.067))
	_round(f,-Z*.849,1.76,.294)
	# Freestanding privacy screen, reveal lighting, sign and suspended canopy.
	f.paint(GRAPHITE,.39,.31)
	f.bevel(Vector3(0,1.58,-2.045),Vector3(3.759,3.16,.187),Basis.IDENTITY,.076)
	f.bevel(Vector3(0,3.213,-1.002),Vector3(4.191,.169,2.349),Basis.IDENTITY,.059)
	f.paint(_edge,.28,.63)
	for i in 21:
		f.box(Vector3((i-10)*.172,1.548,-1.938),Vector3(.048,3.083,.053))
	f.paint(GRAPHITE,.35,.24)
	f.bevel(Vector3(0,2.48,-1.905),Vector3(2.61,.453,.061))
	f.paint(WARM,.29,.12,1.97)
	f.box(Vector3(0,3.127,-.264),Vector3(3.449,.027,.144))
	_solid(f, Vector3(0,1.58,-2.012),Vector3(3.759,3.16,.257))
	for s: float in [-1.,1.]:
		var screen := Vector3(.76*s,1.394,-.147)
		f.paint(STEEL,.25,.72)
		f.rod(screen-Y*.33,screen,.028)
		f.bevel(screen-Y*.319,Vector3(.294,.032,.157))
		f.paint(GRAPHITE,.33,.27)
		f.bevel(screen,Vector3(.571,.371,.064),Basis.IDENTITY,.027)
		f.paint(Color("647785"),.31,.12,1.17,F.SCREEN)
		f.panel(screen+Z*.034,Vector2(.527,.324))
		f.paint(_edge,.24,.73)
		f.rod(Vector3(s*1.73,1.063,-.165),Vector3(s*1.73,1.62,-.165),.025)
		f.paint(WARM,.22,.14,1.85)
		f.rod(Vector3(s*1.73,1.481,-.165),Vector3(s*1.73,1.64,-.165),.167,.122,24)
		f.paint(_edge,.28,.75)
		f.rod(Vector3(s*1.73,1.639,-.165),Vector3(s*1.73,1.658,-.165),.135,-1.,24)
		f.rod(Vector3(s*1.73,1.059,-.165),Vector3(s*1.73,1.102,-.165),.123,.075,16)
		f.paint(_ink,.25,.18,1.86)
		f.box(Vector3(s*1.846,1.562,-1.944),Vector3(.035,2.79,.043))
	_cup(f,Vector3(-.275,1.059,-.142))
	var service:=Vector3(1.447,1.059,.188)
	match _district:
		1,2: # Dispatch / observatory, thermos and a rolled route sheet.
			f.paint(_edge,.32,.67)
			f.rod(service,service+Y*.243,.054,.052,16)
			f.paint(GRAPHITE,.49,.16)
			f.rod(service+Y*.231,service+Y*.293,.054,.041,16)
			f.paint(BONE,.72)
			f.rod(service+Vector3(-.311,.03,.17),service+Vector3(.063,.03,.195),.03,-1.,12)
		4:_planter(f,service,.227)
		5: # Concierge bell.
			f.paint(GRAPHITE,.37,.32)
			f.rod(service,service+Y*.039,.09,-1.,16)
			f.paint(_edge,.23,.76)
			f.ball(service+Y*.034,Vector3(.075,.069,.075),20,10)
			f.rod(service+Y*.101,service+Y*.125,.011,.022,12)
		_:_cup(f,service)
	for i in [4,2,1,3,1,5][_district]:
		f.paint(SLATE if i%2 else _accent,.41,.15)
		f.bevel(Vector3(-1.352,1.081+i*.044,.116),Vector3(.359,.044,.236),Basis(Y,.047*i),.007)
		f.paint(BONE,.61,.08)
		f.box(Vector3(-1.341,1.081+i*.044,.122),Vector3(.338,.03,.237),Basis(Y,.047*i))
	f.paint(GRAPHITE,.34,.3)
	f.bevel(Vector3(.157,1.079,.262),Vector3(.387,.04,.256))
	f.paint(_accent,.27,.15,2.31,F.SCREEN)
	f.panel(Vector3(.157,1.101,.262),Vector2(.339,.227),Basis(X,-PI*.5))
	f.at = Transform3D.IDENTITY


func _cup(f: F, p: Vector3) -> void:
	f.paint(BONE,.24,.08)
	f.rod(p,p+Y*.129,.042,.056,16)
	f.paint(_accent,.36,.08)
	f.rod(p+Y*.034,p+Y*.092,.047,.054,16)
	f.paint(GRAPHITE,.39,.05)
	f.rod(p+Y*.125,p+Y*.141,.059,.057,16)
	f.rod(p+Y*.139,p+Y*.15,.053,.049,16)


func _lounge_pose()->Transform3D:
	# Keep the aisle clear, even with both sofas facing the gallery.
	var anchor:=Vector3(-6.32,0,-5.29)
	var turn:=Basis(Y,[0.,PI*.5,-.39,.26,PI*.5,.0][_district])
	return Transform3D(turn,anchor-turn*anchor)

func _lounge(f: F) -> void:
	var layout:=_lounge_pose()
	f.at=layout
	f.paint(VELVET[_district].darkened(.48),.73,.05,0.,24)
	f.bevel(Vector3(-6.32,.008,-5.29),Vector3(4.15,.016,5.32),Basis.IDENTITY,.006)
	for s: float in [-1.,1.]:
		f.paint(_edge,.42,.38)
		f.box(Vector3(-6.32+1.969*s,.017,-5.29),Vector3(.033,.004,5.122))
		f.box(Vector3(-6.32,.017,-5.29+2.551*s),Vector3(3.966,.004,.031))
	for side: float in [-1.,1.]:
		var pos := Vector3(-6.32,0,-5.29+side*1.81)
		f.at = layout*Transform3D(Basis(Y,0. if side < 0 else PI),pos)
		# Recessed plinth bridges the gap from the rug to the curved shell.
		f.paint(GRAPHITE,.67,.14)
		f.bevel(Y*.047,Vector3(3.045,.066,.668),Basis.IDENTITY,.011)
		f.paint(GRAPHITE,.34,.38)
		f.bevel(Y*.19,Vector3(3.23,.32,.796),Basis.IDENTITY,.114)
		f.paint(_edge,.31,.67)
		f.box(Y*.31,Vector3(3.239,.047,.817))
		for i in 4:
			var x := (i-1.5)*.745
			var tint: Color = VELVET[_district]
			Furniture.pad(f,Vector3(x,.424,.074),Vector3(.722,.221,.72),Basis.IDENTITY,tint,.094)
			Furniture.pad(f,Vector3(x,.737,-.291),Vector3(.73,.197,.748),Basis(X,1.411),tint,.081)
		for end: float in [-1.,1.]:
			Furniture.pad(f,Vector3(end*1.564,.527,.017),Vector3(.156,.442,.765),
					Basis.IDENTITY,GRAPHITE,.061)
		_solid(f,Vector3(0,.258,.024),Vector3(3.28,.516,.838))
		_solid(f,Vector3(0,.747,-.3),Vector3(3.02,.697,.206))
		f.at = layout
		var table := Vector3(-6.35+side*.818,0.,-5.29)
		Furniture.pedestal(f,table,.475,.291,_edge)
		f.paint(_edge,.26,.68)
		f.rod(table+Y*.459,table+Y*.511,.611,-1.,32)
		f.paint(GRAPHITE,.19,.46,0.,F.GLASS)
		f.rod(table+Y*.509,table+Y*.53,.58,-1.,32)
		_round(f,table,.53,.611)
		_cup(f,table+Vector3(-.153,.53,.128))
		f.paint(STEEL,.39,.53)
		f.bevel(table+Vector3(.194,.534,-.132),Vector3(.234,.008,.309),Basis.IDENTITY,.002)
		f.paint(_ink,.32,.18,1.84,F.SCREEN)
		f.panel(table+Vector3(.194,.5386,-.132),Vector2(.219,.293),Basis(X,-PI*.5))
	f.at = Transform3D.IDENTITY


func _mobile(f: F) -> void:
	var hub := Vector3(0,5.85,-11.46)
	if _district!=5:
		Exhibits.new().pendant(self,f,hub,_district)
		return
	f.paint(GRAPHITE,.31,.58)
	f.rod(hub+Y*2.483,hub+Y*2.821,2.64,-1.,40)
	for i in 4:
		var radius := 1.47+.514*i
		var axis := Vector3(.19*sin(i*1.47+_district),1.,.19*cos(i*1.47+_district)).normalized()
		var ring := hub + Y * (i*.417-.53)
		f.paint(_edge,.24,.78)
		f.ring(ring,axis,radius,.077,64,6)
		f.paint(_ink if i%2 else _accent,.27,.26,1.74,F.PULSE)
		f.ring(ring-Y*.085,axis,radius,.029,80,8)
		# Bolted saddles wrap the opal tube, tracking each tilted hoop.
		var u := axis.cross(X).normalized()
		var v := axis.cross(u)
		for j in 12:
			var a := j*TAU/12.+i*.31
			var radial := u*cos(a)+v*sin(a)
			var socket := ring+radius*radial-Y*.085
			f.paint(GRAPHITE,.32,.63)
			f.rod(socket-axis.cross(radial)*.049,socket+axis.cross(radial)*.049,.043,-1.,10)
			f.paint(_edge,.23,.72)
			f.ring(socket,axis.cross(radial),.044,.008,10,5)
	for i in 29:
		var a := TAU*i/29.
		var radial := Vector3(cos(a),0,sin(a))
		var top := hub + radial*2.35+Y*2.5
		var end := hub + radial*2.35 - Y*(1.02+sin(a*(2+_district%3))*.834)
		f.paint(_edge,.32,.77)
		f.rod(top,end,.008,-1.,5,false)
		f.rod(end+Y*.386,end+Y*.481,.068,.042,8)
		f.paint(WARM if i%3 else _ink,.27,.14,1.63,F.PULSE)
		f.rod(end,end+Y*.389,.037,-1.,12)
		f.ball(end,Vector3.ONE*.068,14,8)
		f.paint(_edge,.32,.77)
		for y: float in [.069,.32]:
			f.rod(end+Y*y,end+Y*(y+.024),.048,-1.,10)
	f.paint(_accent,.31,.37,1.16,F.PULSE)
	f.ball(hub,Vector3.ONE*.637,24,12)
	f.pivot = Vector2(hub.x,hub.z)
	for i in 3:
		f.paint(_ink if i else WARM,.28,.5,1.83,F.SPIN_Y)
		f.ring(hub,Vector3(.17+.38*i,.29,1.).normalized(),.896+i*.16,.027,48,5)
	f.pivot = Vector2.INF


func _gallery(f: F) -> void:
	for s: float in [-1.,1.]:
		var center := Vector3(s*6.23,0,-16.19)
		f.paint(GRAPHITE,.35,.45)
		f.rod(center,center+Y*.772,1.34,1.142,32)
		# A rolled base covering the levelling screws. The shadow line
		# is tucked under the steel lip rather than painted onto the tile.
		f.paint(SLATE,.43,.53,0.,28)
		f.rod(center+Y*.038,center+Y*.119,1.344,1.319,32)
		f.paint(_edge,.33,.64)
		f.rod(center+Y*.115,center+Y*.128,1.319,1.313,32)
		f.paint(_edge,.31,.69)
		f.rod(center+Y*.71,center+Y*.809,1.269,1.294,32)
		f.paint(_ink,.27,.15,2.38)
		f.ring(center+Y*.77,Y,1.298,.021,32,5)
		_round(f,center,.816,1.34)
		if s<0:
			if _district in [1,2,3,5]:
				Exhibits.new().display(self,f,center+Y*.809,_district)
			else:
				_planter(f,center+Y*.809,1.63)
			continue
		f.paint(GRAPHITE,.31,.37)
		f.bevel(center+Vector3(0,.497,1.265),Vector3(1.91,.316,.156))
		f.paint(_edge,.29,.62)
		for side: float in [-1.,1.]:
			f.box(center+Vector3(0,.497+side*.119,1.343),Vector3(1.66,.006,.003))
			var pin := center+Vector3(.851*side,.497,1.341)
			f.rod(pin,pin+Z*.007,.019,-1.,12)
			f.paint(GRAPHITE,.46,.42)
			f.box(pin+Z*.007,Vector3(.028,.004,.001),Basis(Z,.47*side))
			f.paint(_edge,.29,.62)
		f.paint(_edge,.22,.71)
		f.rod(center+Y*.804,center+Y*1.174,.586,.299,24)
		# Connect the rotor to the thrust bearing. The ticker bars
		# specifically stand on a ring supported by four radial arms.
		f.paint(GRAPHITE,.45,.61)
		f.rod(center+Y*1.158,center+Y*1.226,.294,.216,24)
		f.paint(STEEL,.34,.68)
		f.rod(center+Y*1.207,center+Y*2.239,.072,-1.,12)
		if _district==0:
			var rim := center+Y*1.27
			f.paint(_edge,.34,.68,0.,F.SPIN_Y)
			f.pivot = Vector2(center.x,center.z)
			f.ring(rim,Y,.818,.044,36,6)
			for axis: Vector3 in [X,Z]:
				f.rod(rim-axis*.818,rim+axis*.818,.028,-1.,8)
		_sculpture(f,center + Y*2.229)
		_round(f,center,3.57,1.12)


func _sculpture(f:F, hub:Vector3) -> void:
	f.pivot = Vector2(hub.x,hub.z)
	match _district:
		0: # A ticker of luminous bars runs around a miniature exchange.
			for i in 26:
				var angle := TAU*i/26.
				var v := Vector3(cos(angle),0,sin(angle))
				var p := hub + v*.818 - Y*.939
				var height := .42+.54*(1.+sin(angle*3.))+.38*cos(angle*5.0)
				f.paint(_edge,.31,.71,.23,F.SPIN_Y)
				f.rod(p,p+Y*height,.067,-1.,6)
				f.paint(_ink if i%5 else _accent,.28,.24,1.92,F.SPIN_Y)
				f.rod(p+Y*height,p+Y*(height+.171),.068,-1.,6)
			for i in 5:
				f.paint(_accent,.31,.56,.82,F.SPIN_Y)
				f.ring(hub+Y*(i*.281-.448),Y,.441,.045,24,5)
		1: # Rotor extracted from one of the harbour induction pumps.
			for i in 12:
				var turn := Basis(Y,TAU*i/12.)
				f.paint(_edge,.29,.76,.29,F.SPIN_Y)
				f.box(hub+turn.z*.73,Vector3(.111,.773,.624),turn*Basis(Z,.42))
			f.paint(_ink,.22,.42,1.32,F.SPIN_Y)
			f.rod(hub-Y*.82,hub+Y*.82,.427,-1.,22)
			for s: float in [-1.,1.]:
				f.paint(SLATE,.24,.72,.18,F.SPIN_Y)
				f.ring(hub+Y*.378*s,Y,.743,.071,32,6)
		2: # A crystal of tapered navigation needles.
			for i in 13:
				var axis := Vector3(cos(i*2.394),.674,sin(i*2.394)).normalized()
				var tone := _ink if i%3 else STEEL
				f.paint(tone,.25,.41,.78,F.SPIN_Y)
				f.rod(hub,hub+axis*1.253,.171,.004,5)
				f.rod(hub,hub-axis*1.253,.171,.004,5)
		3: # Three light trails through a mirrored prism.
			for j in 3:
				f.paint([_ink,_accent,WARM][j],.21,.32,1.97,F.SPIN_Y)
				var point := hub
				for i in 34:
					var a := i*(TAU/33.)
					var angle := (a+j*TAU/3.)
					var next := hub + Vector3(cos(angle)*.995,sin(a*2.)*.841,sin(angle)*.995)
					if i: f.rod(point,next,.043,-1.,6,false)
					point = next
			f.paint(STEEL,.18,.81)
			f.ball(hub,Vector3.ONE*.459,7,5)
		4: # Curled seed pods around an amber core.
			for i in 9:
				var turn := Basis(Y,TAU*i/9.) * Basis(X,.611)
				f.paint(_ink,.22,.22,.61,F.SPIN_Y)
				f.ball(hub+turn.z*.624,Vector3(.219,.933,.069),8,6,turn)
			f.paint(WARM,.28,.33,1.89,F.SPIN_Y)
			f.ball(hub+Y*.257,Vector3.ONE*.436,16,9)
		5: # Clockmaker's brass armillary.
			for i in 4:
				f.paint(_ink if i%2 else _edge,.28,.64,.879,F.SPIN_Y)
				var axis := Vector3(sin(i*1.06),.362,cos(i*1.06)).normalized()
				f.ring(hub,axis,.61+i*.136,.035,36,6)
			f.paint(_edge,.24,.74)
			f.ball(hub,Vector3.ONE*.437,20,12)
	f.pivot = Vector2.INF


func _planter(f: F, p: Vector3, scale_factor: float) -> void:
	var t := scale_factor
	f.paint(SLATE,.36,.31)
	f.rod(p,p+Y*(.703*t),.349*t,.494*t,20)
	f.paint(_edge,.25,.68)
	f.rod(p+Y*(.643*t),p+Y*(.717*t),.498*t,.508*t,20)
	f.paint(GRAPHITE,.71,.08)
	f.rod(p+Y*(.71*t),p+Y*(.724*t),.472*t,-1.,20)
	# A small ring of clay granules covers the exposed planting mix.
	for j in 37:
		var az := j*2.39996
		var r := t*sqrt((j+.5)/37.)*.402
		f.paint(Color("3c281f").lerp(Color("98764e"),.4+.31*cos(az*4.)),.74,.01)
		var size := (.039+.012*sin(j*19.))*t
		f.ball(p+Vector3(r*cos(az),.723*t,r*sin(az)),Vector3(1.15,.63,.81)*size,6,3,Basis(Y,az))
	for i in 26:
		var chart: Rect2 = Bed.LAMINAE[(i+_district)%Bed.LAMINAE.size()]
		var angle := i*2.39996
		var side := Vector3(cos(angle),0,sin(angle))
		var span := side.cross(Y)
		var spread := .22 + (i%7)*.126
		var foot := p + Y*(.711*t) + side*.136*t
		var base := foot + (Y*(1.20-spread*.623)+side*spread*.38)*t
		f.paint(Color("275442"),.48,.03)
		f.rod(foot,base,.017*t,.009*t,5,false)
		var green := Color("136152").lerp(Color("8cb96b"),(i%7)/9.)
		var width := .093 + .044*sin(i*1.43)
		# Two folded halves, curling down towards the tips.
		for j in 6:
			var u := j*.2
			var bend := .588+spread*.295
			var point := base+t*(side*(u*spread*.83)+Y*(u*(1.23-.22*spread)-u*u*bend))
			var along := (side*(spread*.83)+Y*(1.23-.22*spread-2.*u*bend)).normalized()
			var normal := span.cross(along)
			var w := .006 + width*sin(PI*u)
			for edge in 3:
				var q := float(edge-1)
				f.paint(green if edge else green.darkened(.17),.48,.0,0.,25)
				var twist := .37*sin(i*1.7)*u
				var leaf := point+t*w*(q*span.rotated(along,twist)+normal*absf(q)*.31)
				var chart_uv := chart.position+chart.size*Vector2(.5+.48*q*sin(PI*u),1.-u)
				f._v(leaf,(normal-span*q*.31).normalized(),Vector2(q,u),chart_uv)
				if j and edge:
					var k := f._pos.size()-1
					f._idx.append_array(PackedInt32Array([k-4,k-1,k,k,k-3,k-4, k-4,k-3,k,k,k-1,k-4]))
	_round(f,p,.726*t,.493*t)
