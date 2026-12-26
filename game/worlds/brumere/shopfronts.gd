extends RefCounted
## Display counters share a single detailed mesh per trade across all districts.
## Model space +Z faces the street. The plinth and carcass stay in the block
## batch, so their footprint and the pavement clearance survive detail culling.
const Batch = preload("batch.gd")
const F = preload("res://scripts/relay_forge.gd")
const Works = preload("res://scripts/relay_works.gd")
const Night = preload("res://scripts/relay_night_row.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const OAK := Color("75432a")
const DARK := Color("38231e")
const IRON := Color("2c3436")
const GOLD := Color("d9aa61")
const COPPER := Color("b5643c")
const BONE := Color("f0dfb8")
const INK := Color("1f2120")
const GAS := Color("ffce8b")
const LININGS := [Color("601e24"),Color("344443"),Color("19514e"),Color("375046"),Color("382d41"),Color("423630")]
const TITLES := ["CLOCKS   &   WATCHES", "BRASS   FITTINGS", "TEAS   &   CHINA",
	"THE   DISPENSARY", "BOOKS   &   PAPERS", "POST   &   TELEGRAPH"]
enum { CLOCKS, IRONWARE, CHINA, DISPENSARY, BOOKS, POST, ENTRY, MAIL, BENCH, DRAY, LAMP }
# Corresponds to Streets.SHOPS, so the stock follows the fascia.
const TRADES := [CLOCKS,CLOCKS,IRONWARE,CHINA,BOOKS,IRONWARE,DISPENSARY,CLOCKS,
	CHINA,CLOCKS,DISPENSARY,POST,IRONWARE,POST,BOOKS,CHINA]
var _models := {}
var _material: ShaderMaterial
var _street_mat: ShaderMaterial
var _face := SystemFont.new()
var _lettering := {}

func _init() -> void:
	_face.font_names = PackedStringArray(["Georgia","Times New Roman","Liberation Serif","Serif"])
	_face.font_weight = 700

func install(b: Batch, door: Vector3, x: Vector3, f: Vector3, bay: float, seed: int) -> void:
	var trade: int = TRADES[seed%TRADES.size()]
	var basis := Basis(x,Y,f)
	var at := door-x*bay
	var yaw := atan2(f.x,f.z)
	b.box(at+Y*.412+f*.401,Vector3(2.32,.584,.55),DARK,"wood",yaw)
	b.box(at+Y*.732+f*.409,Vector3(2.39,.056,.61),OAK,"wood",yaw)
	b.box(at+Y*1.456+f*.08,Vector3(2.31,1.426,.126),LININGS[trade].darkened(.34),"cloth",yaw)
	b.box(at+Y*2.219+f*.398,Vector3(2.4,.104,.691),DARK,"wood",yaw)
	for side: float in [-1.,1.]:
		b.box(at+x*1.121*side+Y*1.464+f*.362,Vector3(.065,1.408,.455),OAK,"wood",yaw)
	b.solid(at+Y*1.19+f*.363,Vector3(2.34,2.14,.69),yaw)
	_place(b,Transform3D(basis,at+b.shift),trade,32.)
	_place(b,Transform3D(basis.scaled_local(Vector3(bay/3.25,1,1)),door+b.shift),ENTRY,26.)
	# Shadow the upper shelf. The shelf itself screens the lower return, which
	# has a separate reflected fill baked into the counter's shared material.
	var light = b.task(at+Y*2.053+f*.856,at+Y*1.462+f*.318,GAS,.98,2.25,
		60.,.163,Color("98633e"),.536)
	light.receiver = _material

# Build one shared model per job under the initial arrival screen, even
# when entering the world from the coast or a country siding.
func remaining() -> int:
	return LAMP+1-_models.size()

func warm_next() -> void:
	for model in LAMP+1:
		if not _models.has(model):
			_prepare(model)
			return

func _prepare(model: int) -> void:
	if not _material:
		_material = Works.lit([[Vector3(-.62,2.04,.74),2.34,GAS,.91],
			[Vector3(.69,1.48,.87),2.2,Color("ffe5c3"),.92],
			[Vector3(-.21,1.276,.901),1.88,Color("ffd7a7"),1.37]],
			{"wear":.19,"grime":.19,"shop_print":preload("res://assets/ui/shop_transfer.png")})
	if not _models.has(model):
		var f := F.new()
		if model < ENTRY: _frame(f,model)
		match model:
			CLOCKS: _clockmaker(f)
			IRONWARE: _ironmonger(f)
			CHINA: _tea(f)
			DISPENSARY: _chemist(f)
			BOOKS: _stationer(f)
			POST: _telegraph(f)
			ENTRY: _entry(f)
			MAIL: _postbox(f)
			BENCH: _bench(f)
			DRAY: _dray(f)
			LAMP: _lamp(f)
		_models[model] = f.mesh()
		_lettering.clear()

func _place(b: Batch, pose: Transform3D, model: int, distance: float) -> void:
	if not _models.has(model): _prepare(model)
	var mi := MeshInstance3D.new()
	mi.mesh = _models[model]
	if model >= MAIL and not _street_mat:
		_street_mat = Works.lit([],{"wear":.29,"grime":.32})
	mi.material_override = _material if model<MAIL else _street_mat
	mi.transform = pose
	mi.visibility_range_end = distance
	mi.visibility_range_end_margin = 2.
	b.root.add_child(mi)

# Bake the relief lettering into the same surface as the fixtures. This keeps
# the door plates and ticket text shaded by their own lamp and avoids adding
# a label node or a separate draw for every word, every time the shop repeats.
func _type(f: F, p: Vector3, title: String, width: float, height: float, ink := BONE,
		curve := 0.) -> void:
	if not _lettering.has(title):
		var text := TextMesh.new()
		text.font = _face
		text.text = title
		text.font_size = 48
		text.depth = 0.
		text.curve_step = .9
		var a := text.get_mesh_arrays()
		_lettering[title] = [text.get_aabb(),a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_INDEX]]
	var run: Array = _lettering[title]
	var rect: AABB = run[0]
	var vertices: PackedVector3Array = run[1]
	var indices: PackedInt32Array = run[2]
	var k := f._pos.size()
	var scale := Vector3(width/maxf(rect.size.x,.001),height/maxf(rect.size.y,.001),1.)
	var centre := rect.get_center()
	f.paint(ink,.64 if curve>0. else .47,.0 if curve>0. else .12)
	for v: Vector3 in vertices:
		var d := (v-centre)*scale
		if curve>0.:
			var normal := Z.rotated(Y,d.x/curve)
			f._v(p+Y*d.y+(normal-Z)*curve,normal,Vector2.ZERO,Vector2(999,999))
		else:
			f._v(p+d,Z,Vector2.ZERO,Vector2(999,999))
	for i in indices: f._idx.append(k+i)

func _entry(f: F) -> void:
	for side: float in [-1.,1.]:
		var leaf := X*side*.595
		f.paint(DARK,.51,0.,0.,F.TIMBER)
		f.bevel(leaf+Vector3(0,.721,.26),Vector3(.944,.528,.051))
		f.paint(Color("4f3828"),.52,0.,0.,F.TIMBER)
		f.bevel(leaf+Vector3(0,.721,.286),Vector3(.84,.43,.028))
		f.paint(GOLD,.42,.69)
		f.bevel(leaf+Vector3(0,.277,.266),Vector3(1.058,.183,.044))
		for y: float in [1.261,2.9]:
			f.box(leaf+Vector3(0,y,.293),Vector3(1.09,.039,.04))
		for sign_x: float in [-1.,1.]:
			f.box(leaf+Vector3(sign_x*.531,2.08,.291),Vector3(.038,1.728,.045))
			for y: float in [.218,.329]:
				f.rod(leaf+Vector3(sign_x*.477,y,.288),leaf+Vector3(sign_x*.477,y,.292),.012,-1.,8)
		var handle := Vector3(side*.132,1.17,.247)
		f.paint(IRON,.34,.7)
		f.bevel(handle,Vector3(.105,.39,.039))
		f.paint(GOLD,.3,.76)
		for y: float in [-.125,.125]:
			f.rod(handle+Y*y,handle+Y*y+Z*.126,.038,.022,14)
			f.ball(handle+Y*y+Z*.126,Vector3.ONE*.034,10,6)
		f.rod(handle-Y*.123+Z*.126,handle+Y*.123+Z*.126,.024,-1.,12)
		f.paint(DARK,.42,0.,0.,F.TIMBER)
		f.box(leaf+Vector3(0,2.578,.307),Vector3(1.,.036,.042))
		for t: float in [-.258,.258]:
			f.box(leaf+Vector3(t,2.738,.3),Vector3(.032,.303,.032))
	var sign_at := Vector3(.595,1.728,.339)
	f.paint(GOLD,.35,.73)
	for s: float in [-1.,1.]:
		f.rod(sign_at+X*s*.238+Y*.074,sign_at+Y*.352-Z*.023,.005,-1.,5)
	f.bevel(sign_at,Vector3(.677,.193,.032))
	f.paint(Color("1b3737"),.23,.14)
	f.bevel(sign_at+Z*.017,Vector3(.648,.166,.004))
	_type(f,sign_at+Z*.022,"OPEN",.426,.101)
	f.paint(GOLD,.45,.59)
	f.bevel(Vector3(-.595,1.163,.265),Vector3(.512,.144,.045))
	f.paint(INK,.48)
	f.box(Vector3(-.595,1.153,.287),Vector3(.428,.052,.013))
	f.paint(COPPER,.33,.65)
	f.bevel(Vector3(-.595,1.175,.297),Vector3(.437,.045,.017))

func _frame(f: F, trade: int) -> void:
	var tint: Color = LININGS[trade]
	f.paint(DARK,.51,0.,0.,F.TIMBER)
	f.bevel(Vector3(0,.181,.667),Vector3(2.376,.122,.097))
	f.bevel(Vector3(0,.636,.667),Vector3(2.36,.133,.093))
	f.paint(tint,.42,0.,0.,F.TIMBER)
	for j in 3:
		var mid := Vector3((j-1)*.755,.413,.691)
		f.paint(OAK,.43,0.,0.,F.TIMBER)
		f.bevel(mid,Vector3(.728,.307,.051))
		f.paint(tint,.46,0.,0.,F.TIMBER)
		f.bevel(mid+Z*.021,Vector3(.642,.227,.045))
		f.paint(GOLD,.34,.74)
		f.rod(mid+Z*.041,mid+Z*.058,.041,.034,16)
		f.ring(mid+Vector3(0,-.04,.067),Z,.05,.008,16,5)
	for j in 15:
		f.paint(tint.lightened(.024*(j%3)),.62,0.,0.,F.TIMBER)
		f.box(Vector3((j-7)*.145,1.464,.15),Vector3(.141,1.408,.018))
	for sign_x: float in [-1.,1.]:
		var base := Vector3(sign_x*1.121,.76,.631)
		f.paint(DARK,.43,0.,0.,F.TIMBER)
		f.turned(base,[Vector2(.069,0),Vector2(.069,.09),Vector2(.047,.14),
			Vector2(.031,1.218),Vector2(.065,1.294),Vector2(.065,1.41)],14)
		f.paint(GOLD,.32,.75)
		for j: float in [.091,.138,1.26,1.304]:
			f.rod(base+Y*j,base+Y*(j+.017),.065 if j==.138 else .073,-1.,14)
		f.rod(base+Y*.047,base+Y*.047-X*sign_x*.126+Y*.125,.011)
		f.rod(base+Y*.089,base+Y*.089-X*sign_x*.303,.008)
		f.rod(base+Y*.089-X*sign_x*.3,base-X*sign_x*.3,.01)
		f.bevel(base+Y*1.32,Vector3(.183,.095,.16))
	# A hooded gas mantle projects below the soffit and grazes the goods.
	f.paint(COPPER,.29,.61)
	f.bevel(Vector3(0,2.147,.685),Vector3(.565,.062,.121))
	f.paint(GAS,.33,.08,1.88)
	f.rod(Vector3(-.245,2.112,.692),Vector3(.245,2.112,.692),.028,-1.,12)
	f.paint(GOLD,.35,.69)
	for h: float in [.73,2.185,2.255]:
		f.box(Vector3(0,h,.744 if h>1. else .718),Vector3(2.392,.015,.016))
	f.paint(tint,.23,.25)
	f.bevel(Vector3(0,.633,.72),Vector3(1.28,.12,.024))
	_type(f,Vector3(0,.633,.734),TITLES[trade],1.108,.061)

func _shelf(f: F, y: float, x := 0., width := 2.18) -> void:
	var p := Vector3(x,y,.4)
	f.paint(OAK,.43,0.,0.,F.TIMBER)
	f.bevel(p-Y*.036,Vector3(width,.072,.493))
	f.paint(GOLD,.33,.71)
	for h: float in [-.013,-.063]:
		f.box(p+Z*.25+Y*h,Vector3(width,.007,.015))
	for side: float in [-1.,1.]:
		var edge := p+X*(width*.49-.025)*side-Y*.074
		f.rod(edge-Z*.241-Y*.17,edge+Z*.123,.016,-1.,7)

func _ticket(f: F, x: float, y: float, title: String, w: float) -> void:
	var p := Vector3(x,y-.041,.669)
	f.paint(GOLD,.34,.7)
	f.bevel(p,Vector3(w,.1,.033),Basis.IDENTITY,.007)
	f.paint(BONE,.67)
	f.box(p+Z*.018,Vector3(w-.022,.083,.006))
	_type(f,p+Z*.023,title,w-.056,.041,INK)

func _dial(f: F, front: Vector3, r: float, phase: float, gauge := false) -> void:
	f.paint(IRON,.29,.6)
	f.rod(front-Z*r*.515,front-Z*.008,r*1.13,-1.,28)
	f.paint(GOLD,.28,.76)
	f.ring(front-Z*.004,Z,r*1.03,.063*r,36,6)
	f.paint(Color("d7c69f"),.48)
	f.rod(front-Z*.012,front,r,-1.,36)
	f.paint(INK,.42)
	for j in 60:
		if gauge and absi(j-30)<10: continue
		var axis := Basis(Z,-TAU*j/60.)
		var tick := .119 if j%5==0 else .051
		f.box(front+axis.y*(r*.894)+Z*.001,Vector3(.023*r,r*tick,.002),axis)
		if j%5 != 0: continue
		var numeral: String = (["40","50","60","70","80","","","","0","10","20","30"] if gauge
			else ["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"])[j/5]
		_type(f,front+axis.y*(r*.68)+Z*.002,numeral,.088*r*numeral.length(),.148*r,INK)
	if gauge:
		_type(f,front-Y*r*.417+Z*.002,"LB / SQ IN",.61*r,.095*r,INK)
		_type(f,front-Y*r*.61+Z*.002,"B. & CO.",.503*r,.081*r,INK)
	else:
		_type(f,front-Y*r*.362+Z*.002,"BELFORD",.539*r,.083*r,INK)
		f.paint(Color("8d5b36"),.31,.48)
		f.ring(front+Z*.001,Z,r*.518,.002,32,4)
	for j in (1 if gauge else 2):
		var axis := Basis(Z,phase if j==0 else -1.076-phase*.3)
		var arm := r*(.863 if j==0 else .594)
		f.paint(Color("882823") if gauge else INK,.33,.22)
		f.box(front+axis.y*arm*.35+Z*(.007+.004*j),Vector3(r*(.037+j*.02),arm,.004),axis)
	f.paint(COPPER,.24,.68)
	f.rod(front,front+Z*.019,r*.083,r*.057,12)

func _clockmaker(f: F) -> void:
	# A weight-driven regulator between two instrument shelves.
	var foot := Vector3(0,.76,.344)
	f.paint(OAK,.42,0.,0.,F.TIMBER)
	f.bevel(foot+Y*.622,Vector3(.686,1.244,.292))
	f.paint(INK,.46)
	f.bevel(foot+Y*.389+Z*.153,Vector3(.518,.599,.027))
	for s: float in [-1.,1.]:
		f.paint(OAK,.4,0.,0.,F.TIMBER)
		f.turned(foot+X*.302*s+Z*.145,[Vector2(.033,.072),Vector2(.033,.149),
			Vector2(.021,.171),Vector2(.021,.609),Vector2(.043,.642),Vector2(.043,.696)],12)
		f.paint(GOLD,.27,.75)
		var weight := foot+X*.165*s+Z*.194+Y*(.425+s*.039)
		f.rod(weight,foot+X*.165*s+Y*.681+Z*.194,.005,-1.,6)
		f.rod(weight-Y*.117,weight+Y*.078,.034,-1.,14)
		f.rod(weight+Y*.078,weight+Y*.093,.034,.008,14)
		f.ring(weight-Y*.102,Y,.034,.004,14,4)
	for h: float in [.046,.705,1.26]:
		f.paint(DARK,.39,0.,0.,F.TIMBER)
		f.bevel(foot+Y*h+Z*.025,Vector3(.745,.092,.378))
		f.paint(GOLD,.4,.61)
		f.box(foot+Y*h+Z*.215,Vector3(.713,.009,.008))
	var bob := foot+Y*.231+Z*.2
	f.rod(bob,bob+Y*.48,.012,-1.,10)
	f.ball(bob,Vector3(.104,.104,.03),24,8)
	f.ring(bob+Z*.024,Z,.076,.007,24,5)
	_dial(f,foot+Y*.984+Z*.243,.238,.93)
	for s: float in [-1.,1.]:
		_shelf(f,1.405,s*.72,.74)
		_ticket(f,s*.72,1.405,"EIGHT DAY" if s<0. else "FRENCH",.39)
		for level in 2:
			var p := Vector3(s*.721,1.405 if level else .76,.371)
			f.paint(DARK if s<0. else Color("26514d"),.39,0.,0.,F.TIMBER)
			f.bevel(p+Y*.172,Vector3(.484,.326,.317))
			f.rod(p+Y*.32-Z*.133,p+Y*.32+Z*.132,.24,-1.,32)
			f.paint(OAK,.41,0.,0.,F.TIMBER)
			f.bevel(p+Y*.048,Vector3(.577,.096,.353))
			f.paint(GOLD,.3,.74)
			for sx: float in [-1.,1.]:
				f.rod(p+X*.204*sx+Y*.096+Z*.16,p+X*.204*sx+Y*.307+Z*.16,.012)
				f.ball(p+X*.204*sx+Y*.33+Z*.16,Vector3.ONE*.022,10,5)
			f.box(p+Vector3(0,.051,.181),Vector3(.544,.011,.01))
			_dial(f,p+Vector3(0,.311,.213),.173,.87+s*(level+1)*.596)

func _ironmonger(f: F) -> void:
	_shelf(f,1.44)
	for s: float in [-1.,1.]:
		_ticket(f,s*.553,1.44,"STEAM VALVES" if s<0. else "MANOMETERS",.521)
	# Pipe gauges on ebonised display stands. Flanged ends and red isolators.
	for i in 4:
		var p := Vector3((i-1.5)*.527,1.44,.373)
		var r := .151+i*.009
		f.paint(IRON,.41,.63)
		f.bevel(p+Y*.036,Vector3(.372,.072,.277))
		f.paint(GOLD,.27,.73)
		f.rod(p+Y*.07,p+Y*.26,.037,-1.,14)
		f.rod(p+Y*.075,p+Y*.114,.089,.056,16)
		f.rod(p+Y*.151,p+Y*.209,.064,-1.,6)
		_dial(f,p+Y*.374+Z*.077,r,1.43-i*.71,true)
	for i in 3:
		var p := Vector3((i-1)*.664,.76,.398)
		f.paint(DARK,.5,0.,0.,F.TIMBER)
		f.bevel(p+Y*.039,Vector3(.589,.078,.374))
		f.paint(IRON,.44,.64)
		for side: float in [-1.,1.]:
			f.bevel(p+Vector3(side*.212,.108,0),Vector3(.093,.072,.221))
		var pipe := p+Y*.221
		f.paint(COPPER,.31,.67)
		f.rod(pipe-X*.263,pipe+X*.263,.089,-1.,20)
		f.ball(pipe,Vector3(.157,.133,.133),16,10)
		f.rod(pipe+Y*.06,pipe+Y*.207,.105,.057,16)
		f.paint(GOLD,.32,.73)
		for side: float in [-1.,1.]:
			var edge := pipe+X*side*.268
			f.rod(edge-X*side*.023,edge+X*side*.018,.139,-1.,20)
			f.paint(INK,.42)
			f.rod(edge+X*side*.018,edge+X*side*.02,.069,-1.,16)
			f.paint(GOLD,.32,.73)
			for j in 8:
				var bolt := edge+Y.rotated(X,j*TAU/8.)*.114
				f.rod(bolt-X*.037,bolt+X*.027,.013,-1.,6)
		f.rod(pipe+Y*.16,pipe+Y*.213,.109,-1.,16)
		f.rod(pipe+Y*.213,pipe+Y*.283,.069,-1.,6)
		f.rod(pipe+Y*.283,pipe+Y*.355,.024,-1.,12)
		var top := pipe+Y*.324
		f.paint(Color("99372a") if i!=1 else IRON,.41,.37)
		f.ring(top,Y,.156,.018,24,6)
		for j in 5:
			f.rod(top-Y*.026,top+X.rotated(Y,j*TAU/5.)*.155,.011,-1.,7)

func _tea(f: F) -> void:
	_shelf(f,1.38)
	_shelf(f,1.813)
	_ticket(f,-.578,1.38,"FINE BONE CHINA",.647)
	_ticket(f,.597,1.38,"FAMILY SET",.469)
	_ticket(f,0,1.813,"LOOSE LEAF",.476)
	for i in 6:
		Night._vessel(f,Vector3((i-2.5)*.346,1.38,.383),i,i%3,.37*i)
	for i in 8:
		var p := Vector3((i-3.5)*.253,1.813,.375)
		var tint: Color = [Color("782b23"),Color("204744"),Color("292739"),Color("8e5b2b")][i/2]
		var h := .246+(i%2)*.025
		f.paint(tint,.31,.32)
		f.rod(p,p+Y*h,.097,-1.,12)
		f.paint(GOLD,.39,.69)
		for y: float in [.009,h-.019,h]:
			f.rod(p+Y*y,p+Y*(y+.006),.1,-1.,12)
		f.rod(p+Y*h,p+Y*(h+.017),.091,.066,12)
		f.rod(p+Y*(h+.017),p+Y*(h+.037),.014,.022,10)
		f.rod(p+Y*.118+Z*.085,p+Y*.118+Z*.101,.056,-1.,16)
		f.paint(tint,.42)
		f.rod(p+Y*.118+Z*.101,p+Y*.118+Z*.104,.048,-1.,16)
		_type(f,p+Y*.118+Z*.106,["A","B","C","D"][i/2],.042,.053)
	# A silver tray, a footed porcelain pot with pierced lid, gold-rimmed cups.
	var p := Vector3(0,.76,.408)
	f.paint(Color("aaa39a"),.33,.7)
	f.bevel(p+Y*.013,Vector3(2.047,.026,.446))
	f.paint(Color("322622"),.57,0.,0.,F.TIMBER)
	f.bevel(p+Y*.025,Vector3(2.006,.012,.415))
	p += Y*.031
	f.paint(BONE,.22)
	f.pivot = Vector2(999,993)
	f.turned(p,[Vector2(.109,0),Vector2(.118,.018),Vector2(.088,.048),
		Vector2(.15,.081)],28)
	f.pivot = Vector2.INF
	Night._transfer(f,p,[Vector2(.15,.081),Vector2(.188,.14),Vector2(.194,.218),
		Vector2(.162,.287),Vector2(.112,.332)],9,-.12)
	f.paint(BONE,.21)
	f.pivot = Vector2(999,993)
	f.turned(p,[Vector2(.112,.332),Vector2(.107,.345),Vector2(.127,.356),
		Vector2(.134,.369),Vector2(.095,.401),Vector2(.043,.42),Vector2(0,.421)],24)
	f.ring(p+Vector3(-.226,.233,0),Z,.119,.021,26,7,-1.04,1.227)
	f.rod(p+Vector3(-.289,.336,0),p+Vector3(-.096,.371,0),.02,.023,12)
	f.rod(p+Vector3(-.266,.119,0),p+Vector3(-.138,.103,0),.021,.037,12)
	var base := p+Vector3(.13,.173,0)
	var bend := p+Vector3(.269,.247,0)
	var tip := p+Vector3(.33,.346,0)
	var axis := Vector3(.061,.099,0).normalized()
	f.rod(base,bend,.069,.044,18)
	f.ball(bend,Vector3.ONE*.044,16,8)
	f.rod(bend,tip,.044,.029,16)
	f.rod(tip,tip+axis*.026,.029,.044,16)
	f.pivot = Vector2.INF
	f.paint(INK,.37)
	f.rod(tip+axis*.025,tip+axis*.028,.033,-1.,16)
	f.paint(GOLD,.27,.76)
	f.ring(tip+axis*.026,axis,.04,.005,16,5)
	f.ring(p+Y*.366,Y,.134,.006,28,5)
	f.ring(p+Y*.017,Y,.117,.005,24,5)
	f.rod(p+Y*.419,p+Y*.453,.028,.015,14)
	f.ball(p+Y*.464,Vector3(.036,.026,.036),16,8)
	for s: float in [-1.,1.]:
		for i in 2:
			var a := p+X*s*(.527+i*.31)+Z*(.049-.118*i)
			f.paint(BONE,.21)
			f.pivot = Vector2(999,993)
			f.turned(a,[Vector2(.063,0),Vector2(.127,.017),Vector2(.142,.033),
				Vector2(.14,.04),Vector2(.099,.028),Vector2(0,.021)],20)
			f.turned(a,[Vector2(.053,.022),Vector2(.06,.046),Vector2(.085,.073),
				Vector2(.099,.134),Vector2(.092,.134),Vector2(.079,.076),Vector2(.055,.051),
				Vector2(0,.038)],20)
			f.ring(a+Y*.091+X*s*.104,Z,.037,.009,16,6)
			f.pivot = Vector2.INF
			f.paint(GOLD,.29,.73)
			f.ring(a+Y*.132,Y,.096,.004,20,4)
			f.ring(a+Y*.037,Y,.14,.004,20,4)
			f.paint(Color("174848"),.22)
			f.rod(a+Y*.105,a+Y*.118,.094,.097,20,false)

func _chemist(f: F) -> void:
	_shelf(f,1.417)
	_ticket(f,-.507,1.417,"TINCTURES",.478)
	_ticket(f,.517,1.417,"ESSENCES",.427)
	for i in 8:
		_bottle(f,Vector3((i-3.5)*.261,1.417,.364),i,.474+(i*3%5)*.023)
	for s: float in [-1.,1.]:
		var x := .798*s
		_shelf(f,1.087,x,.576)
		for j in 2:
			for k in 2:
				_bottle(f,Vector3(x+(k-.5)*.242,.76+.327*j,.401),
					(j*2+k)+(4 if s>0. else 0),.214+.017*k)
	var p := Vector3(0,.76,.398)
	# The pans hang from three fine wires each, clear of the wooden foot.
	f.paint(OAK,.36,0.,0.,F.TIMBER)
	f.bevel(p+Y*.036,Vector3(.88,.072,.351))
	f.paint(DARK,.38,0.,0.,F.TIMBER)
	f.bevel(p+Y*.076,Vector3(.825,.045,.334))
	f.paint(GOLD,.29,.74)
	f.turned(p,[Vector2(.104,.098),Vector2(.1,.118),Vector2(.05,.143),
		Vector2(.025,.16),Vector2(.021,.472),Vector2(.045,.498),Vector2(.013,.533),
		Vector2(.012,.565),Vector2(0,.582)],14)
	f.rod(p+Y*.166,p+Y*.178,.047,-1.,14)
	var axle := p+Y*.494+Z*.029
	f.rod(axle-Z*.037,axle+Z*.034,.039,-1.,16)
	f.paint(IRON,.33,.7)
	f.rod(axle+Z*.033,axle+Z*.046,.021,-1.,6)
	f.paint(GOLD,.25,.76)
	for s: float in [-1.,1.]:
		var hook := axle+X*s*.286
		var bowl := hook-Y*.311
		f.rod(axle,hook,.023,.009,10)
		f.ring(hook-Y*.016,Z,.021,.005,12,5)
		for j in 3:
			f.rod(hook-Y*.031,bowl+X.rotated(Y,TAU*j/3.)*.14+Y*.048,.003,-1.,5)
		f.turned(bowl,[Vector2(0,0),Vector2(.048,.001),Vector2(.099,.019),
			Vector2(.14,.048),Vector2(.142,.059),Vector2(.126,.048),Vector2(.08,.022),
			Vector2(.048,.007),Vector2(0,.007)],22)
		f.ring(bowl+Y*.055,Y,.143,.004,22,4)
	# Graduated brass weights stored on a strip of green baize.
	f.paint(LININGS[3],.74)
	f.bevel(p+Z*.126+Y*.108,Vector3(.323,.02,.078))
	f.paint(GOLD,.25,.74)
	for i in 4:
		var wt := p+Z*.126+Y*.118+X*(i-1.5)*.072
		var size := .029-i*.004
		f.rod(wt,wt+Y*size*1.9,size,-1.,12)
		f.rod(wt+Y*size*1.9,wt+Y*size*2.47,size*.23,size*.61,12)

func _bottle(f: F, p: Vector3, index: int, height: float) -> void:
	var tint: Color = [Color("9b4821"),Color("173c44"),Color("315337"),Color("2b3c72")][index%4]
	var r := .098 if height>.35 else .073
	var lip := r*(.33 if index%2==0 else .545)
	f.paint(tint.darkened(.17),.235,.19)
	f.turned(p,[Vector2(.88*r,0),Vector2(r,.013),Vector2(r,height*.62),
		Vector2(r*.91,height*.683),Vector2(lip,height*.743),Vector2(lip,height*.824),
		Vector2(lip+.007,height*.826),Vector2(lip+.007,height*.884),Vector2(lip*.82,height*.895)],28)
	f.paint(OAK,.63,0.,0.,F.TIMBER)
	f.rod(p+Y*height*.866,p+Y*height,lip*.789,lip*.922,12)
	f.paint(GOLD,.39,.63)
	f.rod(p+Y*height*.783,p+Y*height*.816,lip+.002,-1.,18)
	f.rod(p+Y*.012,p+Y*.022,r+.002,-1.,28)
	# Printer's ink and rules share the curvature of the paper. The fractional
	# separation accommodates both the type's chord and the swept bottle wall.
	f.paint(Color("e4d3ad"),.73)
	f.rod(p+Y*height*.213,p+Y*height*.557,r+.0008,-1.,32,false)
	f.paint(tint.darkened(.25),.61)
	for h: float in [.226,.509]:
		f.rod(p+Y*height*h,p+Y*height*(h+.013),r+.0013,-1.,32,false)
	f.rod(p+Y*height*.278,p+Y*height*.479,r+.0014,-1.,32,false)
	var title: String = ["CLOVE","SENNA","ANISE","MINT","ALOE","ROSE","MYRRH","SAGE"][index]
	var wrap := r+.0026
	_type(f,p+Y*height*.378+Z*wrap,title,r*1.509,minf(.037,height*.136),BONE,wrap)

func _stationer(f: F) -> void:
	_shelf(f,1.345)
	_shelf(f,1.777)
	_ticket(f,-.52,1.345,"ATLASES",.416)
	_ticket(f,.52,1.345,"JOURNALS",.448)
	_ticket(f,.0,1.777,"CLOTH BOUND",.523)
	for row in 2:
		for i in 24:
			var section := (i%6)
			var h := .236+(.016 if not row else .002)*(section%3)+.027*((i/6+row)%4)
			_book(f,Vector3((i-11.5)*.087,1.345+row*.432,.382),h,
				.218+.017*(i%3),(i/6+row*2)%5,section,row==1)
	# Three stacked folios with a leather cover, silk marker and gilt fore-edge.
	for i in 3:
		var pose := f.at
		f.at = Transform3D(Basis(Y,(i-1)*.085)*Basis(Z,PI*.5),Vector3(-.432,.8015+i*.083,.42))
		_book(f,Vector3.ZERO,.461,.282,i+1,i,false)
		f.at = pose
	# A blotting pad, wax seal and little bottle of ink by the clerk's ledger.
	f.paint(Color("612c24"),.5)
	f.pivot = Vector2(999,995)
	f.bevel(Vector3(.355,.779,.418),Vector3(1.159,.038,.418))
	f.pivot = Vector2.INF
	var desk := Vector3(.423,.798,.419)
	for s: float in [-1.,1.]:
		var page := desk+X*s*.132
		f.paint(BONE,.62)
		f.bevel(page+Y*.027,Vector3(.262,.054,.354),Basis.IDENTITY,.008)
		f.paint(INK,.7)
		for j in 11:
			f.box(page+Y*.054+Z*(j-5)*.026,Vector3(.209,.001,.0018))
		f.paint(Color("802b21"),.64)
		f.box(page+Y*.055-X*.067,Vector3(.002,.001,.291))
	f.paint(Color("1a2b36"),.14,.14,0.,F.GLASS)
	var ink := desk+Vector3(.41,0,-.034)
	f.turned(ink,[Vector2(.061,0),Vector2(.087,.021),Vector2(.084,.104),
		Vector2(.043,.127),Vector2(.04,.156),Vector2(.036,.159)],8)
	f.paint(GOLD,.29,.74)
	f.ring(ink+Y*.151,Y,.04,.005,16,5)
	var pen := ink+Y*.109
	var up := Vector3(.218,.953,.016).normalized()
	f.rod(pen,pen+up*.312,.006,.01,8)
	f.paint(Color("85ab93"),.48)
	for j in 18:
		var stem := pen+up*(.132+j*.01)
		var wide := .055*sin(float(j+1)*PI/19.)
		for s: float in [-1.,1.]:
			f.rod(stem,stem+Vector3(s*wide+.018,.069,.0),.007,.002,6)
	f.paint(COPPER,.34,.63)
	var seal := Vector3(-.062,.798,.469)
	f.rod(seal,seal+Y*.045,.06,.031,12)
	f.paint(OAK,.49,0.,0.,F.TIMBER)
	f.turned(seal,[Vector2(.031,.045),Vector2(.023,.089),Vector2(.043,.148),
		Vector2(.04,.184),Vector2(0,.206)],12)

func _book(f: F, p: Vector3, h: float, d: float, tint: int, index: int, cloth: bool) -> void:
	var cover: Color = [Color("6f2926"),Color("1b3a42"),Color("905132"),Color("4d2c34"),Color("245547")][tint]
	f.paint(BONE.darkened(.19),.69)
	f.box(p+Y*h*.5,Vector3(.071,h-.017,d-.015))
	f.paint(cover.lightened(.012*index),.54)
	f.pivot = Vector2(999,996 if cloth else 995)
	for s: float in [-1.,1.]:
		f.box(p+Y*h*.5+X*s*.038,Vector3(.007,h,d))
	var spine := p+Z*(d*.5)
	f.bevel(spine+Y*h*.5,Vector3(.083,h,.024),Basis.IDENTITY,.009)
	f.pivot = Vector2.INF
	f.paint(GOLD,.42,.59)
	for frac: float in [.077,.152,.612,.899]:
		f.box(spine+Y*frac*h+Z*.012,Vector3(.074,.005,.004))
	f.box(spine+Y*.424*h+Z*.012,Vector3(.022,.022,.004),Basis(Z,.785))
	var number: String = ["I","II","III","IV","V","VI"][index]
	_type(f,spine+Y*h*.751+Z*.014,number,.014*number.length(),.026,GOLD)

func _telegraph(f: F) -> void:
	_shelf(f,1.421)
	_ticket(f,-.513,1.421,"EXPRESS MAIL",.541)
	_ticket(f,.513,1.421,"PARCEL POST",.536)
	for i in 4:
		var p := Vector3((i-1.5)*.508,1.421,.404)
		var short := i%2 == 0
		for j in (3 if short else 2):
			var h := (.171 if short else .258)+i*.006
			var size := Vector3(.468-j*.043,h,.337)
			f.at = Transform3D(Basis(Y,.063*sin(4*i+j)),p+Y*(j+.5)*h)
			f.paint([Color("ad7851"),Color("885734"),Color("c59364")][(i+j)%3],.7)
			f.pivot = Vector2(999,996)
			f.bevel(Vector3.ZERO,size,Basis.IDENTITY,.013)
			f.pivot = Vector2.INF
			var front := Z*size.z*.5
			f.paint(BONE,.65)
			f.box(front+X*.044,Vector3(.219,.113,.007))
			_type(f,front+Vector3(.044,.021,.005),["BELFORD","CAPEHAVEN","VERDANT","CINDERWICK"][i],.182,.029,INK)
			f.paint(INK,.61)
			for line in 3:
				f.box(front+Vector3(.028,-.009-.013*line,.005),Vector3(.106+line*.019,.003,.002))
			f.paint(Color("ddc59a"),.73)
			f.rod(Vector3(-.106,h*.5,-.172),Vector3(-.106,h*.5,.172),.005,-1.,6)
			for s: float in [-1.,1.]:
				f.rod(Vector3(-.106,-h*.5,.172*s),Vector3(-.106,h*.5,.172*s),.005,-1.,6)
				f.rod(Vector3(s*size.x*.5,-h*.5,-.064),Vector3(s*size.x*.5,h*.5,-.064),.005,-1.,6)
			f.rod(Vector3(-size.x*.5,h*.5,-.064),Vector3(size.x*.5,h*.5,-.064),.005,-1.,6)
			f.paint(Color("93302c"),.34)
			f.rod(front-X*.106,front-X*.106+Z*.018,.035,.029,14)
			f.ring(front-X*.106+Z*.018,Z,.019,.003,14,4)
	f.at = Transform3D.IDENTITY
	for i in 2:
		var base := Vector3((i-.5)*1.046,.76,.406)
		f.paint(DARK,.43,0.,0.,F.TIMBER)
		f.bevel(base+Y*.055,Vector3(.961,.11,.413))
		f.paint(OAK,.43,0.,0.,F.TIMBER)
		f.bevel(base+Y*.119,Vector3(.902,.048,.388))
		f.paint(GOLD,.34,.72)
		f.bevel(base+Vector3(0,.057,.209),Vector3(.413,.078,.014))
		_type(f,base+Vector3(0,.057,.218),"SOUNDER" if i==0 else "RECORDER",.307,.04,INK)
		var bed := base+Y*.143
		# The armature bridges a pair of wound electromagnets. A contact
		# key to their right sends the pulses to the recording instrument.
		if i==0:
			for s: float in [-1.,1.]:
				var axis := bed+X*(-.213+s*.113)
				f.paint(IRON,.33,.71)
				f.rod(axis,axis+Y*.239,.078,-1.,18)
				f.rod(axis+Y*.239,axis+Y*.275,.024,-1.,12)
				f.paint(COPPER,.38,.68)
				for j in 14:
					f.rod(axis+Y*(.021+j*.014),axis+Y*(.033+j*.014),.088,-1.,18,false)
				f.paint(GOLD,.35,.72)
				for y: float in [.011,.221]:
					f.rod(axis+Y*y,axis+Y*(y+.012),.098,-1.,18)
			f.rod(bed+X*.024,bed+X*.024+Y*.369,.018)
			f.bevel(bed+Vector3(-.164,.303,0),Vector3(.526,.037,.07))
			f.rod(bed+X*.024+Y*.356,bed+X*.024+Y*.386,.044,-1.,12)
			var key := bed+X*.189
			f.rod(key,key+Y*.153,.022)
			f.bevel(key+Vector3(.065,.165,0),Vector3(.347,.029,.062),Basis(Z,-.065))
			f.paint(INK,.23,.31)
			f.rod(key+Vector3(.175,.16,0),key+Vector3(.175,.204,0),.061,.076,16)
			f.paint(GOLD,.34,.69)
			f.rod(key+X*.17,key+X*.17+Y*.115,.02)
			f.rod(key+X*.17+Y*.098,key+X*.17+Y*.117,.032,-1.,12)
		else:
			for s: float in [-1.,1.]:
				var spool := bed+Vector3(.209*s,.225,0)
				f.paint(IRON,.33,.61)
				f.rod(spool-Y*.225-Z*.065,spool-Z*.065,.041)
				f.rod(spool-Z*.088,spool+Z*.079,.033,-1.,14)
				f.paint(BONE,.62)
				f.rod(spool-Z*.039,spool+Z*.039,.157 if s<0. else .117,-1.,32)
				f.paint(GOLD,.29,.74)
				for z: float in [-.045,.045]:
					f.ring(spool+Z*z,Z,.176,.009,32,6)
					for j in 5:
						f.rod(spool+Z*z,spool+Z*z+X.rotated(Z,j*TAU/5.)*.18,.009,-1.,6)
				f.rod(spool+Z*.047,spool+Z*.083,.029,.024,6)
			f.paint(BONE,.62)
			f.box(bed+Y*.362,Vector3(.449,.004,.068),Basis(Z,-.095))
		f.paint(COPPER,.31,.68)
		for s: float in [-1.,1.]:
			var pin := bed+Vector3(.319*s,0,.132)
			f.rod(pin,pin+Y*.092,.017)
			f.rod(pin+Y*.062,pin+Y*.081,.035,-1.,12)

func kerb(b: Batch, key: int, cell: Vector2i) -> void:
	# Keep the back of the bench against the kerb and leave a full pavement
	# between the seat and the nearest projecting counter. Avoid telegraph boards.
	var side := 1. if key%2 else -1.
	if key%3==1 or cell==Vector2i(1,1):
		var p := Vector3(33.15*side,.12,-26.04)
		_place(b,Transform3D(Basis(Y,-PI*.5*side),p+b.shift),MAIL,69.)
		b.solid(p+Y*.744,Vector3(.661,1.488,.661))
	if key%5<3 or cell==Vector2i(1,1):
		var p := Vector3(-33.16*side,.12,13.46+float((key>>6)%5))
		_place(b,Transform3D(Basis(Y,PI*.5*side),p+b.shift),BENCH,57.)
		b.solid(p+Y*.489,Vector3(.653,.98,2.16))

func dray(b: Batch, p: Vector3) -> void:
	_place(b,Transform3D(Basis.IDENTITY,p+b.shift),DRAY,28.)

func lamp(b: Batch, p: Vector3) -> void:
	_place(b,Transform3D(Basis.IDENTITY,p+b.shift),LAMP,26.)

func _postbox(f: F) -> void:
	var red := Color("962726")
	f.paint(IRON,.38,.67)
	f.turned(Vector3.ZERO,[Vector2(.337,0),Vector2(.337,.066),Vector2(.295,.093),
		Vector2(.295,.233),Vector2(.321,.249),Vector2(.321,.273),Vector2(.291,.316)],32)
	f.paint(red,.33,.42)
	f.rod(Y*.31,Y*1.344,.29,-1.,32)
	f.turned(Vector3.ZERO,[Vector2(.291,1.32),Vector2(.311,1.339),Vector2(.31,1.38),
		Vector2(.372,1.409),Vector2(.377,1.452),Vector2(.34,1.491),Vector2(.26,1.512),
		Vector2(.103,1.53),Vector2(0,1.53)],32)
	f.paint(IRON,.43,.51)
	for y: float in [.323,1.373,1.415]:
		f.rod(Y*y,Y*(y+.014),.378 if y>1.4 else .314,-1.,32)
	f.bevel(Vector3(0,.84,.245),Vector3(.404,.975,.104))
	f.paint(red,.38,.36)
	f.bevel(Vector3(0,.84,.273),Vector3(.39,.947,.093))
	f.bevel(Vector3(0,1.222,.339),Vector3(.44,.045,.166),Basis(X,.13))
	f.paint(INK,.39,.22)
	f.bevel(Vector3(0,1.165,.324),Vector3(.312,.079,.021))
	f.paint(GOLD,.38,.61)
	f.bevel(Vector3(0,.81,.324),Vector3(.32,.379,.023))
	f.paint(BONE,.48)
	f.box(Vector3(0,.81,.337),Vector3(.296,.353,.008))
	_type(f,Vector3(0,1.058,.322),"POST",.236,.065,GOLD)
	_type(f,Vector3(0,.931,.343),"COLLECTIONS",.254,.033,INK)
	_type(f,Vector3(0,.827,.343),"8 AM     2 PM",.223,.029,INK)
	_type(f,Vector3(0,.738,.343),"LAST   POST",.197,.022,INK)
	_type(f,Vector3(0,.689,.343),"6  PM",.11,.031,INK)
	f.paint(INK,.48)
	for y: float in [.769,.891]:
		f.box(Vector3(0,y,.343),Vector3(.247,.003,.003))
	f.paint(GOLD,.31,.73)
	f.ring(Vector3(0,.476,.323),Z,.078,.006,22,5)
	f.rod(Vector3(0,.476,.32),Vector3(0,.476,.347),.032,-1.,12)
	for y: float in [.506,1.067]:
		f.rod(Vector3(-.201,y-.09,.272),Vector3(-.201,y+.09,.272),.023)
	f.paint(IRON,.34,.72)
	f.rod(Vector3(0,.476,.347),Vector3(0,.476,.351),.014,-1.,8)

func _bench(f: F) -> void:
	for s: float in [-1.,1.]:
		var rail := X*s*.956
		f.paint(IRON,.38,.66)
		f.pipe([rail+Vector3(0,.035,-.26),rail+Vector3(0,.413,-.168),
			rail+Vector3(0,.413,.18),rail+Vector3(0,.031,.273)],.039,9)
		f.rod(rail+Vector3(0,.39,-.19),rail+Vector3(0,.978,-.319),.029)
		f.rod(rail+Vector3(0,.644,-.243),rail+Vector3(0,.644,.164),.026)
		f.rod(rail+Vector3(0,.428,.164),rail+Vector3(0,.644,.164),.026)
		f.ring(rail+Vector3(0,.536,.019),X,.096,.013,18,6)
		f.ring(rail+Vector3(0,.247,0),X,.149,.021,20,6)
		f.paint(GOLD,.35,.68)
		f.ball(rail+Vector3(0,.644,.164),Vector3.ONE*.039,12,7)
		for t: float in [-1.,1.]:
			f.rod(rail+Z*t*.266,rail+Y*.039+Z*t*.266,.064,.06,12)
	f.paint(IRON,.51,.68)
	f.rod(Vector3(-.957,.097,0),Vector3(.957,.097,0),.019)
	for i in 8:
		var plank := Vector3(0,.469,(i-1.5)*.124) if i<4 else Vector3(0,.525+(i-4)*.122,-.187-(i-4)*.027)
		var turn := Basis.IDENTITY if i<4 else Basis(X,-1.356)
		f.paint(OAK.lightened(.034*(i%3)),.54,0.,0.,F.TIMBER)
		f.bevel(plank,Vector3(2.194,.047,.115),turn,.009)
		f.paint(GOLD,.41,.7)
		for s: float in [-1.,1.]:
			var pin := plank+X*s*.86
			f.rod(pin-turn.y*.027,pin+turn.y*.027,.011,-1.,8)
	# Folded evening paper, spine out. The type and column rules lie on the page.
	f.at = Transform3D(Basis(Y,-.124)*Basis(X,-PI*.5),Vector3(.436,.502,.021))
	f.paint(Color("c2ae88"),.68)
	f.bevel(Vector3.ZERO,Vector3(.378,.301,.019),Basis.IDENTITY,.005)
	f.paint(BONE,.66)
	f.box(Vector3(0,0,.011),Vector3(.375,.297,.004))
	_type(f,Vector3(0,.098,.014),"The Evening Star",.323,.049,INK)
	f.paint(INK,.61)
	for col in 3:
		for j in 17:
			var w := .09 if j%5 else .063
			f.box(Vector3((col-1)*.111,.029-.009*j,.014),Vector3(w,.002,.001))
	f.box(Vector3(0,.054,.014),Vector3(.337,.005,.001))
	f.at = Transform3D.IDENTITY

func _dray(f: F) -> void:
	for j in 3:
		var c := Vector3((j-1)*1.05,1.58,0)
		f.paint(OAK,.56,0.,0.,F.TIMBER)
		f.rod(c+Y*.6,c+Y*.617,.453,-1.,28)
		for i in 20:
			var turn := Basis(Y,i*PI*.1)
			f.paint(OAK.lightened(.052*((j*2+i)%3)),.51,0.,0.,F.TIMBER)
			f.bevel(c+turn.z*.474,Vector3(.148,1.21,.014),turn,.005)
			f.paint(Color("a49478"),.35,.74)
			for y: float in [-.485,0.,.485]:
				f.rod(c+turn.z*.49+Y*y,c+turn.z*.503+Y*y,.014,.011,7)
		f.paint(DARK,.42,0.,0.,F.TIMBER)
		for i in 5:
			var x := (i-2)*.151
			f.box(c+Vector3(x,.617,0),Vector3(.004,.002,2.*sqrt(.437*.437-x*x)))
		f.paint(IRON,.43,.67)
		f.ring(c+Y*.612,Y,.453,.017,28,6)
		f.rod(c+Y*.617+Z*.249,c+Y*.637+Z*.249,.071,-1.,14)
		f.paint(OAK,.51,0.,0.,F.TIMBER)
		f.rod(c+Y*.637+Z*.249,c+Y*.648+Z*.249,.055,-1.,14)
	for s: float in [-1.,1.]:
		for u in 4:
			var strut := Vector3(u*1.14-1.71,1.25,.72*s)
			f.paint(GOLD,.38,.62)
			for y: float in [-.122,.17]:
				f.rod(strut+Y*y,strut+Y*y+Z*.059*s,.028,-1.,6)
		for side: float in [-1.,1.]:
			var wheel := Vector3(side*1.17,.66,s*.83)
			f.paint(OAK,.49,0.,0.,F.TIMBER)
			f.ring(wheel,Z,.523,.046,28,6)
			f.paint(GOLD,.35,.75)
			f.ring(wheel+Z*s*.165,Z,.131,.011,18,5)
			f.rod(wheel+Z*s*.174,wheel+Z*s*.205,.074,-1.,6)

func _lamp(f: F) -> void:
	f.paint(IRON,.37,.71)
	f.turned(Vector3.ZERO,[Vector2(.28,.12),Vector2(.28,.182),Vector2(.217,.228),
		Vector2(.205,.293),Vector2(.201,.364)],16)
	f.turned(Y*1.6,[Vector2(.176,0),Vector2(.173,.048),Vector2(.102,.153),
		Vector2(.096,.284),Vector2(.074,.358)],16)
	for i in 12:
		var offset := Z.rotated(Y,TAU*i/12.)*.192
		f.rod(offset+Y*.319,offset+Y*1.329,.014,-1.,6)
		f.paint(GOLD,.35,.66)
		f.rod(offset*1.02+Y*.224,offset*1.181+Y*.224,.017,-1.,7)
		f.paint(IRON,.37,.71)
	for s: float in [-1.,1.]:
		f.rod(Y*3.961,Y*3.961+X*.409*s,.024)
		f.ring(Vector3(.208*s,3.821,0),Z,.128,.016,20,6)
		f.paint(GOLD,.31,.74)
		f.ball(Vector3(.411*s,3.961,0),Vector3.ONE*.042,10,6)
		f.paint(IRON,.37,.71)
	f.paint(GOLD,.3,.74)
	for y: float in [1.841,1.924,3.956,4.166]:
		f.rod(Y*y,Y*(y+.034),.096,-1.,12)
