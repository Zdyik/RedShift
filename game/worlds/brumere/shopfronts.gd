extends RefCounted
## Display counters share a single detailed mesh per trade across all districts.
## Model space +Z faces the street. The plinth and carcass stay in the block
## batch, so their footprint and the pavement clearance survive detail culling.
const Batch = preload("batch.gd")
const Type = preload("rail_type.gd")
const Footings = preload("counter_footings.gd")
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
const TITLES := ["CLOCKS  &  WATCHES", "BRASS  FITTINGS", "Teas & China",
	"The Dispensary", "Books  &  Papers", "POST  &  TELEGRAPH"]
const TRADE_FACES := [Type.ROMAN,Type.TITLE,Type.ITALIC,Type.ITALIC,Type.BOOK,Type.ROMAN]
enum { CLOCKS, IRONWARE, CHINA, DISPENSARY, BOOKS, POST, ENTRY, MAIL, BENCH, DRAY, LAMP, ACCESS, GRILLE }
# Corresponds to Streets.SHOPS, so the stock follows the fascia.
const TRADES := [CLOCKS,CLOCKS,IRONWARE,CHINA,BOOKS,IRONWARE,DISPENSARY,CLOCKS,
	CHINA,CLOCKS,DISPENSARY,POST,IRONWARE,POST,BOOKS,CHINA]
var _models := {}
var _window_stock := {}
var _reserve_stock := {}
var _showpieces := {}
var _material: ShaderMaterial
var _street_mat: ShaderMaterial
var _ironwork := ShaderMaterial.new()
var _bare_bench: ArrayMesh
var _lettering := {}
enum Print { BOTANY, TRADE, BINDING, FOLIO, POSTAGE, NEWSPAPER, CERAMIC }
var _ink := F.new()
var _press := ShaderMaterial.new()
var _seats := Footings.new()
var _seat_mat := Footings.material()

func _init() -> void:
	_press.shader = preload("stock_press.gdshader")
	_press.set_shader_parameter("tiles",preload("res://assets/patina/brume_1.png"))
	_press.set_shader_parameter("botany",preload("prints/stock_botanicals.png"))
	_press.set_shader_parameter("trade",preload("prints/stock_trades.png"))
	_press.set_shader_parameter("binding",preload("prints/stock_bindings.png"))
	_press.set_shader_parameter("folio",preload("prints/stock_folio.png"))
	_press.set_shader_parameter("postage",preload("prints/stock_post.png"))
	_press.set_shader_parameter("dispatch",preload("prints/br_dispatch.png"))
	_press.set_shader_parameter("news",preload("prints/stock_editions.png"))
	_press.set_shader_parameter("fibre",preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
	_ironwork.shader = preload("foundry_wear.gdshader")
	_ironwork.set_shader_parameter("foundry_stock",preload("res://assets/patina/brume_3.png"))
	_ironwork.set_shader_parameter("corrosion",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	_ironwork.set_shader_parameter("pitting",preload("res://assets/surfaces/rusty_metal_sheet_nor_gl_1k.jpg"))
	_ironwork.set_shader_parameter("patina_r",preload("res://assets/surfaces/rusty_metal_sheet_rough_1k.jpg"))
	_ironwork.set_shader_parameter("timber",preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))
	_ironwork.set_shader_parameter("fibres",preload("res://assets/surfaces/wood_table_001_nor_gl_1k.jpg"))
	_ironwork.set_shader_parameter("linen",preload("res://assets/surfaces/rough_linen_diff_1k.jpg"))
	_ironwork.set_shader_parameter("scratches",preload("wear/Scratches001_1K-JPG_Opacity.jpg"))
	_ironwork.set_shader_parameter("touch",preload("wear/Fingerprints001_1K-JPG_Opacity.jpg"))
	_ironwork.set_shader_parameter("flaking",preload("wear/rusty_metal_06_diff_1k.jpg"))

func install(b: Batch, door: Vector3, x: Vector3, f: Vector3, bay: float, seed: int,
		right_bay := false,open_door:=false) -> void:
	var trade: int = TRADES[seed%TRADES.size()]
	var basis := Basis(x,Y,f)
	var at := door-x*bay
	var yaw := atan2(f.x,f.z)
	b.box(at+Y*.412+f*.342,Vector3(2.32,.584,.667),DARK,"wood",yaw)
	b.box(at+Y*.732+f*.384,Vector3(2.39,.056,.736),OAK,"wood",yaw)
	b.box(at+Y*1.456+f*.08,Vector3(2.31,1.426,.126),LININGS[trade].darkened(.34),"cloth",yaw)
	b.box(at+Y*2.219+f*.38,Vector3(2.4,.104,.742),DARK,"wood",yaw)
	for side: float in [-1.,1.]:
		b.box(at+x*1.121*side+Y*1.464+f*.37,Vector3(.065,1.408,.718),OAK,"wood",yaw)
	b.solid(at+Y*1.19+f*.363,Vector3(2.34,2.14,.69),yaw)
	_place(b,Transform3D(basis,at+b.shift),trade,32.,seed)
	if not b.palette.has("watchglass"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("watchglass.gdshader")
		mat.set_shader_parameter("residue",preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
		b.palette.watchglass = mat
		b.palette.meshes.pane = QuadMesh.new()
	b.part("pane",at+Y*1.464+f*.736,Vector3(2.184,1.401,1.),Color.WHITE,"watchglass",basis)
	# Closed reveals and putty stop the cover from floating off the cabinet
	# when looking down the street at a grazing angle.
	for side: float in [-1.,1.]:
		b.box(at+x*1.114*side+Y*1.464+f*.734,Vector3(.075,1.408,.034),DARK,"wood",yaw)
	b.footprint(at+Y*.12+f*.421,2.84,1.06,.55,.3,yaw)
	if not open_door:
		_place(b,Transform3D(basis.scaled_local(Vector3(bay/3.25,1,1)),door+b.shift),ENTRY,26.,seed)
		for side: float in [-1.,1.]:
			b.part("pane",door+x*side*bay*.183+Y*2.085+f*.303,Vector3(bay*.306,1.599,1.),Color.WHITE,"watchglass",basis)
	if right_bay:
		_side_window(b,door+x*bay,basis,bay,trade,seed)
		_reserve(b,door+x*bay+Y*1.569,basis,bay,trade,seed)
	# Shadow the upper shelf. The shelf itself screens the lower return, which
	# has a separate reflected fill baked into the counter's shared material.
	var light = b.task(at+Y*2.053+f*.856,at+Y*1.462+f*.318,GAS,.98,2.25,
		60.,.163,Color("98633e"),.536)
	light.receiver = _material

# Build one shared model per job under the initial arrival screen, even
# when entering the world from the coast or a country siding.
func remaining() -> int:
	return GRILLE+1-_models.size()

var _pending := -1

func finish_pending() -> void:
	if _pending>=0:
		WorkerThreadPool.wait_for_task_completion(_pending)
		_pending = -1

func warm_next(resume := Signal()) -> void:
	for model in GRILLE+1:
		if not _models.has(model):
			await _prepare(model,resume)
			return

func _prepare(model: int, resume := Signal()) -> void:
	if model in [ACCESS,GRILLE]:
		_prepare_drains()
		_lettering.clear()
		return
	if not _material:
		_material = Works.lit([[Vector3(-.62,2.04,.74),2.34,GAS,.91],
			[Vector3(.69,1.48,.87),2.2,Color("ffe5c3"),.92],
			[Vector3(-.21,1.276,.901),1.88,Color("ffd7a7"),1.37]],
			{"wear":.19,"grime":.19,"shop_print":preload("res://assets/ui/prints/counter.png")})
		for parameter in ["lamps","lamp_c","lamp_n"]:
			_press.set_shader_parameter(parameter,_material.get_shader_parameter(parameter))
	if not _models.has(model):
		var f := F.new()
		if model < ENTRY:
			_frame(f,model)
			if not resume.is_null(): await resume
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
		# Only the immutable vertex buffers go to the worker. Text, print
		# materials and final surfaces stay on the loading thread.
		# Fixed-step headless tools can exhaust their frame budget polling.
		if not resume.is_null() and DisplayServer.get_name()!="headless":
			_pending = WorkerThreadPool.add_task(f.prepare_lods)
			while not WorkerThreadPool.is_task_completed(_pending): await resume
			finish_pending()
		_models[model] = _finish(f)
		if model<ENTRY:
			_window_stock[model] = [_wares(model,0),_wares(model,1)]
			_reserve_stock[model] = [_reserve_mesh(model,0),_reserve_mesh(model,1)]
			_showpieces[model] = _showcase(model)
		_lettering.clear()

# The second display fits above the existing sill. All depths below are
# measured from the masonry. The original sash projects 90 mm from it.
func _side_window(b: Batch, at: Vector3, basis: Basis, bay: float, trade: int, seed: int) -> void:
	var x := basis.x
	var f := basis.z
	var yaw := atan2(f.x,f.z)
	var width := bay*.71
	var tint: Color = LININGS[trade].lerp(OAK,float((seed>>6)%5)*.071)
	b.box(at+Y*1.063+f*.113,Vector3(width,.981,.036),tint.darkened(.43),"cloth",yaw)
	for y: float in [.556,1.016,1.541]:
		b.box(at+Y*y+f*.25,Vector3(width,.05,.335),DARK,"wood",yaw)
		b.box(at+Y*y+f*.42,Vector3(width,.016,.011),GOLD,"brass",yaw)
	for s: float in [-1.,1.]:
		b.box(at+x*s*(width*.5-.026)+Y*1.05+f*.25,Vector3(.052,1.01,.314),OAK,"wood",yaw)
		b.box(at+x*s*(width*.5-.026)+Y*1.05+f*.41,Vector3(.06,1.025,.026),tint,"enamel",yaw)
	b.part("pane",at+Y*1.048+f*.402,Vector3(width-.074,.956,1.),Color.WHITE,"watchglass",basis)
	b.solid(at+Y*1.049+f*.207,Vector3(width,1.036,.414),yaw)
	var stock := MeshInstance3D.new()
	stock.mesh = _window_stock[trade][(seed>>7)&1]
	stock.set_surface_override_material(0,_material)
	stock.set_instance_shader_parameter("print_lot",float((seed>>8)&15))
	stock.transform = Transform3D(basis.scaled_local(Vector3((width-.12)/2.18,1.,1.)),at+b.shift)
	stock.visibility_range_end = 36.
	stock.visibility_range_end_margin = 2.
	b.root.add_child(stock)

# The transom separates the clerestory from a pair of working shelves.
# A single shared insert stops just inside the pane and above the sill.
func reserve_bay(b:Batch,at:Vector3,basis:Basis,bay:float,seed:int,slot:int) -> void:
	var trade:int=TRADES[seed%TRADES.size()]
	_reserve(b,at+Y*.557,basis,bay,trade,seed+slot,.72)

func _reserve(b:Batch,at:Vector3,basis:Basis,bay:float,trade:int,seed:int,depth:=1.,glazed:=true,featured:=false) -> void:
	# A residential entrance can precede its neighbouring shop's build,
	# with no central display for this trade to prime the return cases.
	if not _reserve_stock.has(trade):_prepare(trade)
	var width:=bay*.711
	var insert:=MeshInstance3D.new()
	insert.mesh=_showpieces[trade] if featured else _reserve_stock[trade][seed&1]
	insert.set_surface_override_material(0,_material)
	insert.set_instance_shader_parameter("print_lot",float((seed>>6)&15))
	insert.transform=Transform3D(basis.scaled_local(Vector3(width/2.18,1.,depth)),at+b.shift)
	insert.visibility_range_end=34.
	insert.visibility_range_end_margin=2.
	b.root.add_child(insert)
	if glazed:b.part("pane",at+Y*.418+basis.z*(.397*depth),Vector3(width-.064,.777,1.),Color.WHITE,"watchglass",basis)

# Leave space around the goods above the transom. The projecting case is
# only 40 cm deep at the returns, so keep larger wares close to the centre.
func _showcase(trade:int)->ArrayMesh:
	var f:=F.new()
	var lining:Color=LININGS[trade].darkened(.39)
	f.paint(lining,.84)
	f.box(Vector3(0,.41,.079),Vector3(2.146,.83,.041))
	for i in 17:
		f.paint(lining.lightened(.013*(i%3)),.7)
		f.rod(Vector3((i-8)*.124,.01,.072),Vector3((i-8)*.124,.802,.072),.064,.062,8,false)
	for s:float in [-1.,1.]:
		f.paint(DARK,.42,0.,0.,F.TIMBER)
		f.bevel(Vector3(1.051*s,.409,.212),Vector3(.065,.814,.351),Basis.IDENTITY,.008)
		f.paint(GOLD,.3,.71)
		f.rod(Vector3(1.051*s,.018,.395),Vector3(1.051*s,.805,.395),.014,-1.,8)
	f.paint(OAK,.44,0.,0.,F.TIMBER)
	f.bevel(Vector3(0,.803,.233),Vector3(2.18,.055,.378),Basis.IDENTITY,.009)
	f.paint(GOLD,.34,.68)
	f.box(Vector3(0,.804,.424),Vector3(2.16,.009,.009))
	var base:=Vector3(0,0,.281)
	if trade in [CLOCKS,IRONWARE]:
		f.paint(DARK,.34,0.,0.,F.TIMBER)
		f.bevel(base+Y*.065,Vector3(1.21,.13,.279),Basis.IDENTITY,.018)
		f.bevel(base+Y*.242,Vector3(.812,.296,.23),Basis.IDENTITY,.017)
		f.paint(GOLD,.31,.62)
		f.box(base+Y*.094+Z*.141,Vector3(1.187,.018,.011))
		_dial(f,base+Y*.419+Z*.147,.274,-.916,trade==IRONWARE)
		for s:float in [-1.,1.]:
			var p:=base+X*.786*s
			_disc(f,p,.101)
			f.paint(COPPER,.29,.67)
			f.turned(p,[Vector2(.103,0),Vector2(.108,.038),Vector2(.069,.073),
				Vector2(.029,.206),Vector2(.039,.332),Vector2(.082,.361),Vector2(.062,.389)],12)
			f.paint(GOLD,.27,.71)
			f.ring(p+Y*.492,Z,.119,.023,18,6)
	elif trade in [DISPENSARY,CHINA]:
		for i in 5:
			var p:=base+X*(i-2)*.392
			var h:=float([.36,.524,.683,.462,.311][i])
			if trade==DISPENSARY:
				_bottle(f,p,i+3,h)
				continue
			_disc(f,p,.108)
			f.paint(BONE,.23,.08)
			f.turned(p,[Vector2(.104,0.),Vector2(.102,.032),Vector2(.073,h*.16),
				Vector2(.123,h*.35),Vector2(.129,h*.61),Vector2(.059,h*.83),
				Vector2(.056,h*.94),Vector2(.089,h)],16)
			_wrap(f,Print.CERAMIC,i+2,p+Y*h*.484,.13,h*.253)
			f.paint(GOLD,.28,.64)
			f.ring(p+Y*h,Y,.088,.007,16,5)
	else:
		for i in 3:
			var p:=base+X*(i-1)*.428
			var h:=.538 if i!=1 else .692
			f.paint(OAK,.5,0.,0.,F.TIMBER)
			f.bevel(p+Y*h*.5,Vector3(.388,h,.051),Basis.IDENTITY,.011)
			_panel(f,Print.FOLIO if trade==BOOKS else Print.POSTAGE,i*4+trade,p+Y*h*.5+Z*.026,Vector2(.345,h-.047))
		for i in 6:
			_book(f,base+X*((.742+.092*(i%3))*(-1. if i<3 else 1.)),.324+.045*(i%4),.189,i%5,i,true)
	return _finish(f)

func _reserve_mesh(trade:int,version:int) -> ArrayMesh:
	var f:=F.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=73462+trade*41+version*977
	var velvet:Color=LININGS[trade].darkened(.21)
	f.paint(velvet,.81)
	f.box(Vector3(0,.424,.129),Vector3(2.16,.827,.022))
	f.paint(OAK,.44,0.,0.,F.TIMBER)
	for s:float in [-1.,1.]:
		f.box(Vector3(1.067*s,.415,.256),Vector3(.046,.818,.294))
	for y:float in [.015,.411,.824]:
		f.paint(DARK,.39,0.,0.,F.TIMBER)
		f.bevel(Vector3(0,y,.25),Vector3(2.18,.03,.32),Basis.IDENTITY,.005)
		f.paint(GOLD,.34,.63)
		f.box(Vector3(0,y+.004,.412),Vector3(2.15,.007,.006))
	for row in 2:
		var level:=.03 if row==0 else .426
		for i in 7:
			var index:=row*7+i
			var x:=(i-3)*.291+rng.randf_range(-.009,.009)
			if index==(3 if version==0 else 9):continue
			f.at=Transform3D(Basis(Y,rng.randf_range(-.107,.107)),Vector3(x,level,rng.randf_range(.228,.272)))
			var paint:Color=LININGS[(i*3+trade+row)%LININGS.size()]
			if trade in [CLOCKS,IRONWARE] and index in ([1,2,6,7,11,12] if version==0 else [0,3,4,8,10,13]):
				# Mantel clocks, turned collars and pressure indicators.
				var r:=rng.randf_range(.071,.108)
				var front:=Y*(r+.057)+Z*.045
				_seat(f,Vector3.ZERO,.245,.147,.012)
				f.paint(OAK,.49,0.,0.,F.TIMBER)
				f.bevel(Y*.023,Vector3(.246,.046,.147),Basis.IDENTITY,.008)
				f.paint(paint,.34,.29)
				f.rod(front-Z*.117,front,r*1.13,-1.,16)
				f.paint(GOLD,.29,.72)
				f.rod(front,front+Z*.013,r*1.106,r*1.048,16)
				var blued:bool=(index+version)%3==0
				f.paint(IRON if blued else BONE.darkened(.134),.47)
				f.rod(front+Z*.013,front+Z*.016,r*.959,-1.,16)
				f.paint(BONE if blued else INK,.36)
				for j in 12:
					if trade==IRONWARE and j in [5,6,7]:continue
					var turn:=Basis(Z,j*TAU/12.)
					f.box(front+Z*.017+turn.y*r*.81,Vector3(.005,.015,.002),turn)
				for j in (2 if trade==CLOCKS else 1):
					var turn:=Basis(Z,index*1.74+j*2.3)
					f.box(front+Z*(.02+.003*j)+turn.y*r*.285,Vector3(.006,r*(.85-.22*j),.003),turn)
				f.paint(COPPER,.31,.72)
				f.rod(front+Z*.022,front+Z*.028,.011,-1.,8)
			elif trade in [DISPENSARY,CHINA] and (index+version)%4!=0:
				var h:=rng.randf_range(.174,.327)
				_disc(f,Vector3.ZERO,.074)
				var glaze:Color=BONE if (index+version)%3==0 else Color("617776")
				f.paint(velvet if trade==DISPENSARY else glaze,.22,.15)
				f.turned(Vector3.ZERO,[Vector2(.069,0.),Vector2(.081,h*.12),Vector2(.081,h*.64),
					Vector2(.073,h*.78),Vector2(.041,h*.86),Vector2(.039,h*.96)],12)
				f.paint(GOLD,.32,.64)
				f.rod(Y*h*.93,Y*h,.047,-1.,12)
				_wrap(f,Print.BOTANY,index,Y*h*.41,.082,h*.405)
			else:
				var height:=0.
				for j in 2+index%2:
					var size:=Vector3(.242-.016*j,rng.randf_range(.068,.102),.149)
					var c:=Y*(height+size.y*.5)+Z*(.008*j)
					f.paint(paint.lightened(.053*j),.59)
					f.bevel(c,size,Basis.IDENTITY,.005)
					f.paint(OAK,.38)
					f.box(c+Y*(size.y*.44),Vector3(size.x+.004,.012,.151))
					_panel(f,Print.BINDING,(index+j)%16,c+Z*.076,Vector2(size.y*.81,.218),Basis(Z,PI*.5))
					height+=size.y
	f.at=Transform3D.IDENTITY
	return _finish(f)

# A shallow pair of shelves carries each shop's reserve stock. Bake two
# layouts per trade during arrival. One extra printed surface per case
# handles all of the labels together and requires no additional lights.
func _wares(trade: int, version: int) -> ArrayMesh:
	var f := F.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4189 + trade*47 + version
	for row in 2:
		var level := .581 if row==0 else 1.041
		var parcels := trade in [POST,BOOKS] or (row==version and trade!=DISPENSARY)
		var count := (7+version) if parcels else (10+version)
		var pitch := 2.13/count
		for i in count:
			if i>0 and rng.randf()<.097: continue
			var p := Vector3((i-(count-1)*.5)*pitch,level,rng.randf_range(.241,.292))
			var paint: Color = [Color("743627"),Color("2a4845"),Color("644432"),Color("313346")][rng.randi_range(0,3)]
			f.at = Transform3D(Basis(Y,rng.randf_range(-.078,.078)),p)
			if parcels:
				var bottom := 0.
				for j in rng.randi_range(1,3):
					var w := pitch*rng.randf_range(.76,.94)
					var h := rng.randf_range(.077,.126)
					var c := Vector3(.01*sin(j+i),bottom+h*.5,0.)
					_seat(f,c-Y*h*.5,w,.17,.026,false,.34)
					if trade==POST: paint = Color("a0794c").darkened(.14*(j%2))
					f.paint(paint.lightened(.034*j),.61)
					f.pivot = Vector2(999,996)
					f.box(c,Vector3(w,h,.17))
					f.pivot = Vector2.INF
					if trade==BOOKS:
						f.paint(GOLD,.38,.61)
						for s: float in [-1.,1.]: f.box(c+X*w*.392*s+Z*.085,Vector3(.006,h,.003))
					else:
						f.paint(DARK,.53)
						f.box(c+Y*h*.39,Vector3(w+.005,h*.22,.174))
					var id := i+row*count+j*5+version*3
					if trade==POST:
						_panel(f,Print.POSTAGE,id%10,c+Z*.086,Vector2(w*.48,h*.58))
					elif trade==BOOKS:
						_panel(f,Print.BINDING,id%16,c+Z*.086,Vector2(h*.95,w*.98),Basis(Z,PI*.5))
					else:
						var logo := id%8 if trade==CHINA else (8 if trade==IRONWARE else 12)+id%4
						_panel(f,Print.TRADE,logo,c-Y*h*.086+Z*.086,Vector2.ONE*h*.65)
					bottom += h
			else:
				var h := rng.randf_range(.156,.339)
				var r := rng.randf_range(.059,.081)
				_disc(f,Vector3.ZERO,r*.8 if trade==DISPENSARY else r)
				if trade==DISPENSARY:
					f.paint(paint.darkened(.29),.18,.14,0.,F.GLASS)
					f.turned(Vector3.ZERO,[Vector2(.8*r,0.),Vector2(r,.014),Vector2(r,h*.71),
						Vector2(r*.42,h*.84),Vector2(r*.42,h*.951)],12)
					f.paint(OAK,.54,0.,0.,F.TIMBER)
					f.rod(Y*.94*h,Y*h,r*.4,r*.49,10)
				else:
					var metal := trade in [CLOCKS,IRONWARE]
					f.paint(COPPER if metal else paint,.39,.62 if metal else .17)
					f.rod(Vector3.ZERO,Y*h,r,-1.,12)
					f.paint(GOLD,.38,.69)
					f.rod(Y*h,Y*(h+.025),r+.004,r,12)
					f.rod(Y*.006,Y*.019,r+.002,-1.,12)
				var id := (i+row*count+version*3)
				if trade==DISPENSARY:
					_wrap(f,Print.BOTANY,id%16,Y*h*.38,r+.0012,minf(h*.52,r*1.93))
				else:
					var logo := id%8 if trade==CHINA else (8 if trade==IRONWARE else 12)+id%4
					_wrap(f,Print.TRADE,logo,Y*h*.51,r+.0012,minf(h*.68,r*1.93))
	f.at = Transform3D.IDENTITY
	for s: float in [-1.,1.]:
		f.paint(GOLD,.36,.71)
		f.rod(Vector3(s*1.076,.815,.14),Vector3(s*1.076,.991,.355),.012,-1.,8)
	return _finish(f)

# Bake all the paper into the same ArrayMesh as the case. Keep the relative
# transforms used to place individual vessels, packages and tilted volumes.
func _finish(f: F) -> ArrayMesh:
	var mesh := f.mesh()
	if not _ink.empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _ink._pos
		arrays[Mesh.ARRAY_NORMAL] = _ink._nor
		arrays[Mesh.ARRAY_TEX_UV] = _ink._uv
		arrays[Mesh.ARRAY_TEX_UV2] = _ink._uv2
		arrays[Mesh.ARRAY_INDEX] = _ink._idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(1,_press)
		_ink = F.new()
	_seats.apply_to(mesh,_seat_mat)
	return mesh

func _seat(f: F, p: Vector3, width: float, depth: float, radius := .043,
		round_base := false, strength := .42) -> void:
	_seats.mark(f.at*Transform3D(Basis.IDENTITY,p),width,depth,radius,round_base,strength)

func _disc(f: F, p: Vector3, r: float, strength := .42) -> void:
	_seat(f,p,r*2.,r*2.,minf(.052,r*.59),true,strength)

func _panel(f: F, kind: int, index: int, centre: Vector3, size: Vector2, turn := Basis.IDENTITY) -> void:
	_ink.at = f.at
	_ink.pivot = Vector2(kind,index)
	_ink.panel(centre,size,turn,0)
	_ink.pivot = Vector2.INF

func _wrap(f: F, kind: int, index: int, centre: Vector3, r: float, height: float) -> void:
	_ink.at = f.at
	var angle := minf(2.28,height*1.14/r)
	for i in 17:
		var u := i/16.
		var n := Z.rotated(Y,angle*(u-.5))
		var p := centre+n*r
		var tag := Vector2(kind,index)
		var k := _ink._pos.size()
		_ink._v(p-Y*height*.5,n,Vector2(u,1),tag)
		_ink._v(p+Y*height*.5,n,Vector2(u,0),tag)
		if i>0: _ink._idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))

func _place(b: Batch, pose: Transform3D, model: int, distance: float, lot := 0) -> void:
	if not _models.has(model): _prepare(model)
	var mi := MeshInstance3D.new()
	mi.mesh = _models[model]
	if model in [ENTRY,MAIL,BENCH,LAMP]:
		if model==BENCH and lot%4!=0: mi.mesh = _bare_bench
		mi.set_surface_override_material(0,_ironwork)
		var id := hash(Vector2i(lot,hash(pose.origin)))%1024
		mi.set_instance_shader_parameter("casting",Vector2(model-ENTRY,id/1024.))
	else:
		if model >= MAIL and not _street_mat:
			_street_mat = Works.lit([],{"wear":.29,"grime":.32})
		mi.set_surface_override_material(0,_material if model<MAIL else _street_mat)
	if mi.mesh.get_surface_count()>1:
		mi.set_instance_shader_parameter("print_lot",float((lot>>2)&15))
	mi.transform = pose
	mi.visibility_range_end = distance
	mi.visibility_range_end_margin = 2.
	b.root.add_child(mi)

# Bake the relief lettering into the same surface as the fixtures. This keeps
# the door plates and ticket text shaded by their own lamp and avoids adding
# a label node or a separate draw for every word, every time the shop repeats.
func _type(f: F, p: Vector3, title: String, width: float, height: float, ink := BONE,
		face: Font = Type.ROMAN) -> void:
	var cast := ink!=INK
	var key := hash([title,face.resource_path,cast])
	if not _lettering.has(key):
		var text := Type.mould(title,face,cast)
		var a := Type.rolled(text) if cast else text.get_mesh_arrays()
		_lettering[key] = [text.get_aabb(),a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_INDEX],a[Mesh.ARRAY_NORMAL]]
	var run: Array = _lettering[key]
	var rect: AABB = run[0]
	var vertices: PackedVector3Array = run[1]
	var indices: PackedInt32Array = run[2]
	var normals: PackedVector3Array = run[3]
	var k := f._pos.size()
	# Don't stretch a short word to fill a long card. Keep the typeface's
	# proportions and allow a little tracking room on each side.
	var fit := minf(width/maxf(rect.size.x,.001),height/maxf(rect.size.y,.001))
	var relief := clampf(height*.104,.0022,.011) if cast else 0.
	var size := Vector3(fit,fit,relief/.028 if cast else fit)
	var centre := rect.get_center()
	var seat := p+Z*(relief*.44 if cast else .00018)
	# Seat a dark return behind the cap. Give the arris its own strip of
	# rubbed brass, including the narrow counters in OPEN and POST.
	var stock := -1
	for i in vertices.size():
		var d := (vertices[i]-centre)*size
		var finish := (2 if normals[i].z>.99 else (1 if normals[i].z>.001 else 0)) if cast else 3
		if finish!=stock:
			stock=finish
			match finish:
				0: f.paint(Color("61402d"),.62,.54)
				1: f.paint(Color("bc905a"),.35,.76)
				2: f.paint(ink,.405,.29)
				_: f.paint(ink,.68)
		f._v(seat+d,(normals[i]/size).normalized(),Vector2(d.x,d.y),Vector2(999,999))
	for i in indices: f._idx.append(k+i)

# Brass screw heads have been turned by hand. Slots keep different clocking.
func _head(f: F, p: Vector3, r: float, alloy := GOLD) -> void:
	f.paint(alloy,.32,.74)
	f.rod(p-Z*r*.26,p+Z*r*.28,r,r*.88,9)
	f.paint(INK,.59,.21)
	f.box(p+Z*r*.31,Vector3(r*1.45,r*.176,r*.089),Basis(Z,hash(p)%79*.074))

# Raised field, cut in a single piece with an arched head. The three
# profiles below are the land, the sloping panel raise, and the face.
func _field(f: F, centre: Vector3, oak: Color) -> void:
	var first := f._pos.size()
	for layer in 3:
		var inset := [0.,.011,.033][layer] as float
		var r := .186-inset
		var depth := [.0,.008,.017][layer] as float
		f.paint(oak.darkened(.33 if layer==0 else .0),.49,0.,0.,F.TIMBER)
		for j in 15:
			var a := clampf((j-1)/12.,0.,1.)*PI
			var v := Vector2(r*cos(a),.047+r*.76*sin(a))
			var n := Vector3(cos(a),sin(a),0)
			if j==0 or j==14:
				v.y = -.19+inset
				n = (n-Y).normalized()
			f._v(centre+Vector3(v.x,v.y,depth),(Z+n*(1.-layer*.5)).normalized(),
				v,Vector2(.186,.19))
	# Counter-clockwise from the bottom right. Reverse the front winding.
	for j in 15:
		var next := (j+1)%15
		for layer in 2:
			var k := first+layer*15
			f._idx.append_array(PackedInt32Array([k+j,k+15+j,k+next,k+next,k+15+j,k+15+next]))
	for j in range(1,14):
		f._idx.append_array(PackedInt32Array([first+30,first+31+j,first+30+j]))

func _entry(f: F) -> void:
	for side: float in [-1.,1.]:
		var leaf := X*side*.595
		# A linen cafe curtain hangs behind the lower glazing. The upper
		# panes stay uncovered. Fold normals follow the actual stitched cloth.
		var first := f._pos.size()
		for i in 97:
			var u := i/96.
			var a := TAU*12.*u+.41*side+.62*sin(u*11.+side)
			var wave := sin(a)
			var depth := .292+.007*wave
			# Six scallops are cut into the lower lace edging. Cloth above
			# the tape hangs straight from individual sewn heading loops.
			var fall := 1.382+.016*sin(u*7.+side)+.004*wave
			var hem := fall-.021-.047*absf(sin(u*PI*6.))
			var normal := (Z-X*.53*cos(a)).normalized()
			var tone := Color("c2a377").darkened(.17-.155*wave)
			var row := [hem,hem+.009,fall,fall+.011,fall+.067,fall+.078,2.006,2.016,2.043]
			for j in 9:
				var y: float = row[j]
				var tape := j in [0,2,5,7]
				f.paint(tone.darkened(.36 if tape else .0),.83)
				f._v(leaf+Vector3(u-.5,y,depth+(.002 if tape else 0.)),normal,Vector2(u,y-fall),Vector2(999,996))
			if i==0: continue
			for j in 8:
				var k := first+(i-1)*9+j
				f._idx.append_array(PackedInt32Array([k,k+1,k+9,k+9,k+1,k+10]))
		f.paint(GOLD,.35,.61)
		f.rod(leaf+Vector3(-.515,2.043,.299),leaf+Vector3(.515,2.043,.299),.008,-1.,6)
		for i in 12:
			f.ring(leaf+Vector3((i-5.5)/12.,2.038,.299),X,.012,.003,8,4)
		f.paint(DARK,.51,0.,0.,F.TIMBER)
		f.bevel(leaf+Vector3(0,.721,.26),Vector3(.944,.528,.051))
		for s: float in [-1.,1.]:
			var inset := leaf+Vector3(.207*s,.72,.285)
			_field(f,inset,Color("784b30") if s<0. else Color("70452d"))
			f.paint(Color("b48754"),.46,.41)
			f.ring(inset+Y*.028+Z*.016,Z,.096,.003,20,4)
			f.paint(OAK,.42,0.,0.,F.TIMBER)
			for j in 6:
				var axis := Basis(Z,PI*j/3.)
				f.ball(inset+Y*.028+Z*.017+axis.y*.043,Vector3(.019,.036,.009),8,4,axis)
			f.paint(Color("bd8e5e"),.38,.64)
			f.rod(inset+Y*.028+Z*.017,inset+Y*.028+Z*.026,.017,.012,10)
			f.paint(OAK,.41,0.,0.,F.TIMBER)
			f.rod(leaf+Vector3(-.441,.721+s*.23,.304),leaf+Vector3(.441,.721+s*.23,.304),.011,-1.,6)
			f.rod(leaf+Vector3(.441*s,.49,.304),leaf+Vector3(.441*s,.95,.304),.011,-1.,6)
		f.turned(leaf+Vector3(0,.489,.3),[Vector2(.022,0),Vector2(.022,.038),Vector2(.012,.057),
			Vector2(.012,.402),Vector2(.022,.427),Vector2(.022,.465)],8)
		# The lock rail is tenoned into the stiles. A raised centre tablet on
		# the opening leaf balances the letter plate on the other leaf.
		f.paint(Color("483025"),.46,0.,0.,F.TIMBER)
		f.bevel(leaf+Vector3(0,1.148,.248),Vector3(.831,.157,.032))
		if side>0.:
			f.paint(Color("264340"),.39,.22)
			f.soft_box(leaf+Vector3(0,1.149,.27),Vector3(.487,.119,.023),.009)
			_type(f,leaf+Vector3(0,1.149,.2815),"PULL",.199,.048,Color("d4b174"))
			for v: float in [-1.,1.]: _head(f,leaf+Vector3(v*.214,1.149,.282),.009)
		f.paint(GOLD,.42,.69)
		f.soft_box(leaf+Vector3(0,.277,.266),Vector3(1.058,.183,.044),.009)
		for y: float in [1.261,2.9]:
			f.soft_box(leaf+Vector3(0,y,.293),Vector3(1.09,.039,.04),.008)
		for sign_x: float in [-1.,1.]:
			f.paint(GOLD,.42,.69)
			f.soft_box(leaf+Vector3(sign_x*.531,2.08,.291),Vector3(.038,1.728,.045),.007)
			for h: float in [1.261,2.08,2.579,2.9]:
				var joint := leaf+Vector3(sign_x*.531,h,.311)
				f.paint(Color("9f7952"),.39,.61)
				f.bevel(joint,Vector3(.053,.082,.018))
				_head(f,joint+Z*.009,.011)
			# Lead cames form an arched fanlight over each lower pane.
			var spring := leaf+Vector3(sign_x*.253,2.315,.308)
			f.paint(Color("876a43"),.36,.57)
			f.ring(spring,Z,.244,.009,24,6,PI,TAU)
			f.ring(spring,Z,.048,.009,10,5,PI,TAU)
			f.rod(spring-X*.245,spring+X*.245,.007,-1.,6)
			for j in range(-1,2):
				var ray := Y.rotated(Z,j*PI*.25)
				f.rod(spring+ray*.048,spring+ray*.244,.006,-1.,6)
			for y: float in [.218,.329]:
				_head(f,leaf+Vector3(sign_x*.477,y,.288),.011,Color("9f7952"))
		# A forged backplate and turned handle on two floral bosses. Lengths
		# allow the radial grip to clear the bars on the adjacent sash.
		var handle := Vector3(side*.132,1.17,.317)
		f.paint(Color("6b4528"),.41,.75)
		f.soft_box(handle-Z*.04,Vector3(.089,.35,.081),.014)
		for y: float in [-.125,.125]:
			var boss := handle+Y*y
			f.paint(GOLD,.34,.81)
			f.turned(boss,[Vector2(.067,-.012),Vector2(.061,.003),Vector2(.055,.007),
				Vector2(.046,.004),Vector2(.034,.019),Vector2(.019,.05),Vector2(.015,.098)],16,Basis(X,PI*.5))
			f.ball(boss+Z*.097,Vector3.ONE*.027,12,6)
			for s: float in [-1.,1.]: _head(f,boss+X*.046*s+Z*.006,.007)
		f.paint(Color("a47a42"),.32,.75)
		f.turned(handle+Z*.097,[Vector2(.018,-.126),Vector2(.016,-.102),Vector2(.027,-.098),
			Vector2(.024,-.09),Vector2(.019,-.073),Vector2(.023,.016),Vector2(.02,.073),
			Vector2(.024,.09),Vector2(.027,.098),Vector2(.016,.102),Vector2(.018,.126)],16)
		f.paint(GOLD,.31,.81)
		for s: float in [-1.,1.]: f.ring(handle+Z*.097+Y*s*.083,Y,.023,.003,14,4)
		f.paint(DARK,.42,0.,0.,F.TIMBER)
		f.box(leaf+Vector3(0,2.578,.307),Vector3(1.,.036,.042))
		for t: float in [-.258,.258]:
			f.box(leaf+Vector3(t,2.738,.3),Vector3(.032,.303,.032))
	var sign_at := Vector3(.595,1.728,.339)
	f.paint(GOLD,.35,.73)
	# The hanging wire wraps a hook in the door stile. Two brass eyelets
	# pick up the weight rather than vanishing through the enamel.
	var peg := sign_at+Y*.352-Z*.023
	f.rod(peg-Z*.089,peg+Z*.012,.009,-1.,8)
	f.ball(peg+Z*.013,Vector3.ONE*.013,8,4)
	for s: float in [-1.,1.]:
		var eye := sign_at+X*s*.238+Y*.099
		f.ring(eye,Z,.012,.0035,10,5)
		f.rod(eye+Y*.012,peg,.0034,-1.,6)
	f.bevel(sign_at,Vector3(.677,.193,.032))
	f.paint(Color("1b3737"),.23,.14)
	f.bevel(sign_at+Z*.017,Vector3(.648,.166,.004))
	for s: float in [-1.,1.]:
		var repair := sign_at+Z*.019+X*s*.29
		f.paint(COPPER,.49,.56)
		f.bevel(repair,Vector3(.03,.156,.004),Basis.IDENTITY,.001)
		for dy: float in [-.054,.054]:
			_head(f,repair+Y*dy+Z*.003,.0066)
	_type(f,sign_at+Z*.019,"OPEN",.426,.103,BONE,Type.TITLE)
	f.paint(GOLD,.45,.59)
	f.bevel(Vector3(-.595,1.163,.265),Vector3(.512,.144,.045))
	f.paint(INK,.48)
	f.box(Vector3(-.595,1.153,.287),Vector3(.428,.052,.013))
	f.paint(COPPER,.33,.65)
	f.bevel(Vector3(-.595,1.175,.297),Vector3(.437,.045,.017))
	_type(f,Vector3(-.595,1.175,.3055),"LETTERS",.187,.026,GOLD)
	for s: float in [-1.,1.]: _head(f,Vector3(-.595+s*.233,1.165,.288),.012)
	# The lock is on the opening leaf only.
	var lock := Vector3(.116,.891,.308)
	f.paint(COPPER,.42,.64)
	f.rod(lock-Z*.071,lock,.047,.043,16)
	f.paint(GOLD,.34,.71)
	f.ring(lock,Z,.033,.004,16,5)
	f.paint(INK,.55)
	f.rod(lock+Y*.008,lock+Y*.008+Z*.004,.011,-1.,10)
	f.box(lock-Y*.009+Z*.002,Vector3(.009,.022,.005))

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
		f.rod(mid+Z*.054,mid+Z*.073,.017,.012,9)
		var tilt := .054*sin(2.19*j+trade*.713)
		f.ring(mid+Vector3(.05*tilt,-.043,.072),Z,.05,.008,16,5)
		_head(f,mid+Z*.074,.009)
		# A pair of trade tiles flanks the centre pull. Two smaller
		# maker's marks occupy the outer ends of the remaining drawers.
		for side: float in [-1.,1.]:
			if j!=1 and side!=float(j-1): continue
			var width := .166 if j==1 else .126
			var mark := trade if j==1 else (6 if j==0 else 7)
			var bed := mid+Vector3(side*.194,0,.043)
			f.paint(Color("906838"),.45,.61)
			f.bevel(bed+Z*.003,Vector3(width+.023,width+.023,.009),Basis.IDENTITY,.002)
			f.paint(BONE,.31)
			f.bevel(bed+Z*.009,Vector3(width+.008,width+.008,.012),Basis.IDENTITY,.0025)
			_panel(f,Print.CERAMIC,mark,bed+Z*.0157,Vector2.ONE*width)
	for j in 15:
		f.paint(tint.lightened(.024*(j%3)),.62,0.,0.,F.TIMBER)
		f.box(Vector3((j-7)*.145,1.464,.15),Vector3(.141,1.408,.018))
	# A dentilled cornice below the canopy returns along the cabinet sides.
	f.paint(DARK,.46,0.,0.,F.TIMBER)
	f.bevel(Vector3(0,2.142,.172),Vector3(2.182,.05,.059))
	for j in 23:
		f.paint(OAK.lerp(tint,.54),.46,0.,0.,F.TIMBER)
		f.box(Vector3((j-11)*.094,2.106,.172),Vector3(.05,.036,.046))
	for sign_x: float in [-1.,1.]:
		var base := Vector3(sign_x*1.082,.76,.655)
		# Recessed side panels, glazing stops and a pair of hinged catches.
		f.paint(tint,.62,0.,0.,F.TIMBER)
		f.box(Vector3(sign_x*1.086,1.456,.381),Vector3(.012,1.316,.379))
		for h: float in [.846,2.03]:
			var clip := Vector3(sign_x*1.111,h,.755)
			f.paint(GOLD,.41,.69)
			f.bevel(clip,Vector3(.072,.124,.015),Basis.IDENTITY,.006)
			f.rod(clip-X*sign_x*.032-Y*.068,clip-X*sign_x*.032+Y*.068,.011,-1.,8)
			for offset: float in [-.037,.037]:
				_head(f,clip+Y*offset+Z*.008,.008,Color("7e704e"))
		f.paint(DARK,.43,0.,0.,F.TIMBER)
		f.turned(base,[Vector2(.069,0),Vector2(.069,.09),Vector2(.047,.14),
			Vector2(.053,.179),Vector2(.061,.205),Vector2(.056,.243),Vector2(.038,.296),
			Vector2(.036,1.094),Vector2(.057,1.161),Vector2(.049,1.209),
			Vector2(.065,1.294),Vector2(.065,1.41)],14)
		# Reeded shafts and stepped brass couplings engage the side stile.
		# The glazing itself is flat and still closes against the putty stop.
		for j in 5:
			var radial := Z.rotated(Y,-sign_x*j*.59)
			f.paint(OAK,.4,0.,0.,F.TIMBER)
			f.rod(base+Y*.259+radial*.038,base+Y*1.126+radial*.036,.007,-1.,6)
		for level: float in [.313,.647,1.082]:
			var collar := base+Y*level
			f.paint(Color("ab8049"),.29,.68)
			f.turned(collar,[Vector2(.038,-.027),Vector2(.056,-.017),Vector2(.049,-.009),
				Vector2(.05,.01),Vector2(.056,.017),Vector2(.038,.027)],12)
			f.bevel(collar+Vector3(.03*sign_x,0,.072),Vector3(.092,.048,.063))
			_head(f,collar+Vector3(.03*sign_x,0,.104),.011)
		# A cast spandrel hooks the column capital to the soffit.
		var spring := base+Vector3(-sign_x*.214,1.121,.05)
		f.paint(Color("af8858"),.38,.7)
		f.ring(spring,Z,.178,.012,14,6,PI if sign_x>0. else 1.5*PI,1.5*PI if sign_x>0. else TAU)
		f.ring(spring+Vector3(sign_x*.16,.149,0),Z,.048,.008,14,5)
		f.rod(spring+Y*.178,spring+Y*.178+X*sign_x*.194,.011,-1.,7)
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
	for s: float in [-1.,1.]:
		f.paint(Color("7b5434"),.34,.62)
		f.rod(Vector3(s*.224,2.112,.692),Vector3(s*.267,2.112,.692),.033,.038,12)
		f.rod(Vector3(s*.255,2.11,.692),Vector3(s*.255,2.154,.692),.019,-1.,8)
	# Short oiled glazing beads seat against the glass, with room at each
	# end for the cast dogs. Keep the lower rebate open at the two drains.
	var seats := [-1.047,-.803,-.538,-.278,.0,.278,.538,.803,1.047]
	for j in seats.size()-1:
		var a: float = seats[j]+.032
		var b: float = seats[j+1]-.032
		var bead := Vector3((a+b)*.5,.762,.748)
		f.paint(OAK.lerp(DARK,.18+.12*((trade+j)%3)),.48,0.,0.,F.TIMBER)
		f.bevel(bead,Vector3(b-a,.023,.024),Basis(X,.21),.004)
		f.paint(Color("b08650"),.41,.65)
		f.rod(Vector3(a,.73,.752),Vector3(b,.73,.752),.005,-1.,7)
	for j in range(1,seats.size()-1):
		var seat := Vector3(seats[j],.734,.754)
		var drain := j==1 or j==7
		var wide := j%2==0
		# Bronze feet lap the joints. Their rounded noses press a dark
		# leather packing against the pane, clear of the timber shelf.
		f.paint(Color("492d20"),.72)
		f.rod(seat+Vector3(0,.045,-.018),seat+Vector3(0,.045,-.011),.028,-1.,12)
		f.paint(Color("956936") if wide else Color("84562f"),.43,.61)
		f.bevel(seat,Vector3(.107 if wide or drain else .078,.054,.022),Basis.IDENTITY,.006)
		f.bevel(seat+Y*.031-Z*.002,Vector3(.057,.043,.026),Basis.IDENTITY,.005)
		f.rod(seat+Y*.045-Z*.012,seat+Y*.045+Z*.011,.029,.023,12)
		if drain:
			f.paint(Color("251e19"),.68,.19)
			f.bevel(seat+Vector3(0,-.006,.012),Vector3(.052,.012,.004))
			f.paint(Color("866041"),.54,.51)
			f.bevel(seat+Vector3(0,.003,.018),Vector3(.062,.008,.022),Basis(X,.23),.002)
		if wide or drain:
			for t: float in [-1.,1.]: _head(f,seat+X*t*.038+Z*.011,.008)
		else:
			_head(f,seat+Z*.011,.011)
		if wide:
			f.paint(Color("b58449"),.33,.68)
			f.rod(seat+Y*.045+Z*.01,seat+Y*.045+Z*.017,.014,.01,8)
	f.paint(GOLD,.35,.69)
	for h: float in [2.185,2.255]:
		f.rod(Vector3(-1.192,h,.753),Vector3(1.192,h,.753),.007,-1.,8)
	for s: float in [-1.,1.]:
		for h: float in [.73,2.218]:
			var joint := Vector3(s*1.112,h,.752)
			f.paint(Color("966738"),.39,.68)
			f.bevel(joint,Vector3(.179,.108 if h>1. else .062,.027))
			for t: float in [-1.,1.]: _head(f,joint+X*.059*t+Z*.014,.009)
		for j in 3:
			var stop := Vector3(s*(.685+j*.145),.632,.723)
			f.paint(OAK,.42,0.,0.,F.TIMBER)
			f.bevel(stop,Vector3(.118,.076,.022))
			f.paint(Color("ab8049"),.42,.69)
			f.rod(stop+Z*.009,stop+Z*.02,.023,.014,8)
	f.paint(tint,.23,.25)
	f.bevel(Vector3(0,.633,.72),Vector3(1.28,.12,.024))
	# Set against the ink bounds rather than the advance. An italic f can
	# reach past the advance and the display face needs space for its tail.
	var house: Font = TRADE_FACES[trade]
	_type(f,Vector3(0,.633,.732),TITLES[trade],1.108,.078 if house==Type.ITALIC else .064,BONE,house)

func _shelf(f: F, y: float, x := 0., width := 2.18) -> void:
	var p := Vector3(x,y,.4)
	f.paint(OAK,.43,0.,0.,F.TIMBER)
	f.bevel(p-Y*.036,Vector3(width,.072,.493))
	f.paint(GOLD,.33,.71)
	for h: float in [-.013,-.063]:
		f.rod(p+Z*.25+Y*h-X*width*.5,p+Z*.25+Y*h+X*width*.5,.004,-1.,7)
	if width>1.:
		# Low fiddle rail with sockets and turned finials. It protects the
		# glass when an instrument or a bottle slides towards the street.
		for s: float in [-1.,1.]:
			var start := p+Vector3(.046*s,.052,.26)
			f.paint(Color("b38a55"),.32,.67)
			f.rod(start,start+X*(width*.5-.161)*s,.006,-1.,7)
			for d: float in [.046,.529,.975]:
				var pin := p+Vector3(d*s,0,.26)
				f.paint(Color("b38a55"),.34,.68)
				f.turned(pin,[Vector2(.015,.012),Vector2(.015,.019),Vector2(.007,.027),
					Vector2(.007,.047),Vector2(.014,.056),Vector2(.009,.069),Vector2(.0,.073)],8)
				f.bevel(pin+Y*.009-Z*.019,Vector3(.029,.022,.057))
				_head(f,pin+Y*.013+Z*.01,.007)
	for side: float in [-1.,1.]:
		var edge := p+X*(width*.49-.025)*side-Y*.074
		f.paint(GOLD,.33,.71)
		f.rod(edge-Z*.241-Y*.17,edge+Z*.123,.016,-1.,7)
		f.bevel(edge-Z*.234-Y*.122,Vector3(.056,.187,.021))
		_head(f,edge-Z*.223-Y*.196,.009)

func _ticket(f: F, x: float, y: float, title: String, w: float, face: Font = Type.BOOK) -> void:
	var saved := f.at
	f.at = saved*Transform3D(Basis(Z,.027*sin(x*14.7+y*13.2+w*11.)),Vector3(x,y-.041,.667))
	f.paint(GOLD,.34,.7)
	f.bevel(Vector3.ZERO,Vector3(w,.1,.033),Basis.IDENTITY,.007)
	f.paint(BONE,.67)
	f.box(Z*.018,Vector3(w-.042,.083,.006))
	_type(f,Z*.021,title,w-.071,.053 if face==Type.ITALIC else .043,INK,face)
	for s: float in [-1.,1.]:
		_head(f,Vector3((w*.5-.011)*s,0,.017),.007,COPPER)
	f.at = saved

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
		_type(f,front+axis.y*(r*.68),numeral,.088*r*numeral.length(),.148*r,INK)
	if gauge:
		_type(f,front-Y*r*.417,"LB / SQ IN",.61*r,.095*r,INK)
		_type(f,front-Y*r*.61,"B. & CO.",.503*r,.081*r,INK)
	else:
		_type(f,front-Y*r*.362,"BELFORD",.539*r,.083*r,INK)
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
	_seat(f,foot+Z*.025,.719,.352,.053)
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
			_seat(f,p,.548,.324,.052)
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
		_ticket(f,s*.553,1.44,"STEAM VALVES" if s<0. else "MANOMETERS",.521,Type.TITLE)
	# Pipe gauges on ebonised display stands. Flanged ends and red isolators.
	for i in 4:
		var p := Vector3((i-1.5)*.527,1.44,.373)
		var r := .151+i*.009
		_seat(f,p,.348,.253)
		_disc(f,p+Y*.072,.087)
		f.paint(IRON,.41,.63)
		f.bevel(p+Y*.036,Vector3(.372,.072,.277))
		f.paint(GOLD,.27,.73)
		f.rod(p+Y*.07,p+Y*.26,.037,-1.,14)
		f.rod(p+Y*.075,p+Y*.114,.089,.056,16)
		f.rod(p+Y*.151,p+Y*.209,.064,-1.,6)
		_dial(f,p+Y*.374+Z*.077,r,1.43-i*.71,true)
	for i in 3:
		var p := Vector3((i-1)*.664,.76,.398)
		_seat(f,p,.557,.342)
		f.paint(DARK,.5,0.,0.,F.TIMBER)
		f.bevel(p+Y*.039,Vector3(.589,.078,.374))
		f.paint(IRON,.44,.64)
		for side: float in [-1.,1.]:
			_seat(f,p+Vector3(side*.212,.078,0),.077,.203,.022)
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

# Pull a continuous porcelain section along a planar cubic. The two
# attachment pads on the handle clear the lid, while the spout narrows
# just below its rolled rim. Both are baked into the one shared display.
func _porcelain(f: F, a: Vector3, b: Vector3, c: Vector3, d: Vector3, spout: bool) -> void:
	const STEPS := 24
	const SIDES := 20
	var row := f._pos.size()
	var previous := a
	var path := 0.
	for i in STEPS+1:
		var t := float(i)/STEPS
		var centre := a.bezier_interpolate(b,c,d,t)
		var tangent := a.bezier_derivative(b,c,d,t).normalized()
		var across := Z.cross(tangent)
		var radius := .018+.016*(1.-smoothstep(.0,.2,minf(t,1.-t)))
		if spout:
			radius = .027+.042*(1.-smoothstep(.0,.81,t))+.012*smoothstep(.82,1.,t)
		path += centre.distance_to(previous)
		previous = centre
		for j in SIDES+1:
			var angle := TAU*j/SIDES
			var n := across*cos(angle)+Z*sin(angle)
			var k := f._pos.size()
			f._v(centre+n*radius,n,Vector2(path,angle*radius),Vector2(999,993))
			if i>0 and j>0:
				var prev := k-SIDES-1
				f._idx.append_array(PackedInt32Array([prev-1,k-1,prev,prev,k-1,k]))
	# Derive the normals from the neighbouring rings. This includes the
	# taper and the changing bend radius at both flared attachments.
	for i in range(1,STEPS):
		for j in SIDES+1:
			var k := row+i*(SIDES+1)+j
			var next := row+i*(SIDES+1)+(j+1)%SIDES
			var last := row+i*(SIDES+1)+(j+SIDES-1)%SIDES
			var along := f._pos[k+SIDES+1]-f._pos[k-SIDES-1]
			f._nor[k] = (f._pos[next]-f._pos[last]).cross(along).normalized()
	if not spout: return
	var axis := (d-c).normalized()
	var turn := Basis(Z.cross(axis),axis,-Z)
	# An actual bore, with an inward return and a dark throat 30 mm
	# below the rim. The gilded lip is separate from the opening.
	f.turned(d,[Vector2(.039,0.),Vector2(.039,.002),Vector2(.036,.004),
		Vector2(.032,.004),Vector2(.029,.002)],SIDES,turn)
	f.paint(Color("a49171"),.33)
	f.turned(d,[Vector2(.020,-.03),Vector2(.022,-.015),Vector2(.029,.002)],SIDES,turn,true)
	f.pivot = Vector2.INF
	f.paint(INK,.53)
	f.rod(d-axis*.032,d-axis*.03,.02,-1.,SIDES)
	f.paint(GOLD,.29,.71)
	f.ring(d+axis*.003,axis,.036,.0023,SIDES,6)

func _tea(f: F) -> void:
	_shelf(f,1.38)
	_shelf(f,1.813)
	_ticket(f,-.578,1.38,"Fine Bone China",.647,Type.ITALIC)
	_ticket(f,.597,1.38,"Family Set",.469,Type.ITALIC)
	_ticket(f,0,1.813,"Loose Leaf",.476,Type.ITALIC)
	for i in 6:
		var foot := Vector3((i-2.5)*.346,1.38,.396+.065*sin(2.13*i))
		_disc(f,foot,[.054,.069,.06][i%3])
		Night._vessel(f,foot,i,i%3,.37*i)
	for i in 8:
		var p := Vector3((i-3.5)*.253,1.813,.381+.079*sin(2.21*i+.5))
		_disc(f,p,.097)
		var tint: Color = [Color("782b23"),Color("204744"),Color("292739"),Color("8e5b2b")][i/2]
		var h := .246+(i%2)*.025
		f.paint(tint,.31,.32)
		f.rod(p,p+Y*h,.097,-1.,12)
		f.paint(GOLD,.39,.69)
		for y: float in [.009,h-.019,h]:
			f.rod(p+Y*y,p+Y*(y+.006),.1,-1.,12)
		f.rod(p+Y*h,p+Y*(h+.017),.091,.066,12)
		f.rod(p+Y*(h+.017),p+Y*(h+.037),.014,.022,10)
		_wrap(f,Print.TRADE,i,p+Y*(h*.48),.098,.19)
	# A silver tray, a footed porcelain pot with pierced lid, gold-rimmed cups.
	var p := Vector3(0,.76,.408)
	_seat(f,p,2.036,.435,.04,false,.29)
	f.paint(Color("aaa39a"),.33,.7)
	f.bevel(p+Y*.013,Vector3(2.047,.026,.446))
	f.paint(Color("322622"),.57,0.,0.,F.TIMBER)
	f.bevel(p+Y*.025,Vector3(2.006,.012,.415))
	p += Y*.031
	_disc(f,p,.109)
	f.paint(BONE,.22)
	f.pivot = Vector2(999,993)
	f.turned(p,[Vector2(.109,0),Vector2(.118,.018),Vector2(.088,.048),
		Vector2(.15,.081)],28)
	f.pivot = Vector2.INF
	Night._transfer(f,p,[Vector2(.15,.081),Vector2(.174,.11),Vector2(.188,.14),
		Vector2(.196,.179),Vector2(.194,.218),Vector2(.181,.258),
		Vector2(.162,.287),Vector2(.138,.311),Vector2(.112,.332)],9,-.12)
	f.paint(BONE,.21)
	f.pivot = Vector2(999,993)
	f.turned(p,[Vector2(.112,.332),Vector2(.107,.345),Vector2(.127,.356),
		Vector2(.134,.369),Vector2(.095,.401),Vector2(.043,.42),Vector2(0,.421)],24)
	_porcelain(f,p+Vector3(-.144,.114,0),p+Vector3(-.401,.071,0),
		p+Vector3(-.439,.412,0),p+Vector3(-.112,.297,0),false)
	_porcelain(f,p+Vector3(.139,.165,0),p+Vector3(.306,.156,0),
		p+Vector3(.258,.324,0),p+Vector3(.348,.367,0),true)
	f.ring(p+Y*.366,Y,.134,.006,28,5)
	f.ring(p+Y*.017,Y,.117,.005,24,5)
	f.rod(p+Y*.419,p+Y*.453,.028,.015,14)
	f.ball(p+Y*.464,Vector3(.036,.026,.036),16,8)
	for s: float in [-1.,1.]:
		for i in 2:
			var a := p+X*s*(.527+i*.31)+Z*(.049-.118*i)
			_disc(f,a,.066,.34)
			_disc(f,a+Y*.0235,.053,.24)
			f.paint(BONE,.21)
			f.pivot = Vector2(999,993)
			f.turned(a,[Vector2(.063,0),Vector2(.127,.017),Vector2(.142,.033),
				Vector2(.14,.04),Vector2(.099,.028),Vector2(0,.021)],20)
			f.turned(a,[Vector2(.053,.024),Vector2(.06,.046),Vector2(.085,.073),
				Vector2(.099,.134),Vector2(.092,.134),Vector2(.079,.076),Vector2(.055,.051),
				Vector2(0,.038)],20)
			# Only the ends of the returned handle enter the ceramic.
			# Its opposite arc would cut through the inner glaze.
			f.ring(a+Y*.091+X*s*.104,Z*s,.034,.0069,21,8,.68,4.985)
			f.pivot = Vector2.INF
			f.paint(GOLD,.29,.73)
			f.ring(a+Y*.132,Y,.096,.004,20,4)
			f.ring(a+Y*.037,Y,.14,.004,20,4)
			f.paint(Color("174848"),.22)
			f.rod(a+Y*.105,a+Y*.118,.09265,.09563,20,false)

func _chemist(f: F) -> void:
	_shelf(f,1.417)
	_ticket(f,-.507,1.417,"Tinctures",.478,Type.ITALIC)
	_ticket(f,.517,1.417,"Essences",.427,Type.ITALIC)
	for i in 8:
		var p := Vector3((i-3.5)*.261,1.417,.378+.089*cos(i*2.4))
		f.at = Transform3D(Basis(Y,.16*sin(i*2.83)),p)
		_bottle(f,Vector3.ZERO,i,.474+(i*3%5)*.023)
	f.at = Transform3D.IDENTITY
	for s: float in [-1.,1.]:
		var x := .798*s
		_shelf(f,1.087,x,.576)
		for j in 2:
			for k in 2:
				_bottle(f,Vector3(x+(k-.5)*.242,.76+.327*j,.401),
					(j*2+k)+(4 if s>0. else 0),.214+.017*k)
	var p := Vector3(0,.76,.398)
	_seat(f,p,.85,.321,.055)
	_disc(f,p+Y*.0985,.104)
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
		_disc(f,wt,size,.38)
		f.rod(wt,wt+Y*size*1.9,size,-1.,12)
		f.rod(wt+Y*size*1.9,wt+Y*size*2.47,size*.23,size*.61,12)

func _bottle(f: F, p: Vector3, index: int, height: float) -> void:
	var tint: Color = [Color("9b4821"),Color("173c44"),Color("315337"),Color("2b3c72")][index%4]
	var r := .098 if height>.35 else .073
	_disc(f,p,.88*r,.49)
	var lip := r*(.33 if index%2==0 else .545)
	f.paint(tint.darkened(.17),.235,.19)
	# The blown shoulder rolls into the neck above the paper label.
	var shoulder := [Vector2(.88*r,0),Vector2(r*.967,.005),Vector2(r,.013)]
	for j in 9:
		var t := j/8.
		shoulder.append(Vector2(lerpf(r,lip,smoothstep(0.,1.,t)),height*(.61+.149*t)))
	f.turned(p,shoulder+[Vector2(lip,height*.824),
		Vector2(lip+.007,height*.826),Vector2(lip+.007,height*.884),Vector2(lip*.82,height*.895)],28)
	f.paint(OAK,.63,0.,0.,F.TIMBER)
	f.rod(p+Y*height*.866,p+Y*height,lip*.789,lip*.922,12)
	f.paint(GOLD,.39,.63)
	f.rod(p+Y*height*.783,p+Y*height*.816,lip+.002,-1.,18)
	f.rod(p+Y*.012,p+Y*.022,r+.002,-1.,28)
	var large := height>.35
	_wrap(f,Print.BOTANY,index if large else index+8,p+Y*height*.348,r+.0013,
		minf(.198,height*.496))

func _stationer(f: F) -> void:
	_shelf(f,1.345)
	_shelf(f,1.777)
	_ticket(f,-.52,1.345,"ATLASES",.416)
	_ticket(f,.52,1.345,"JOURNALS",.448)
	_ticket(f,.0,1.777,"CLOTH BOUND",.523)
	for row in 2:
		for i in 24:
			# Two face-out copies interrupt the rows of gilt spines.
			if i/3==(1 if row==0 else 6):
				if i%3==1:
					var front := Vector3((i-11.5)*.087,1.345+row*.432+.166,.423)
					_seat(f,front-Y*.166,.232,.038,.017)
					f.paint(Color("592f26"),.48)
					f.bevel(front,Vector3(.243,.332,.049),Basis.IDENTITY,.008)
					_panel(f,Print.FOLIO,2+row,front+Z*.025,Vector2(.239,.327))
				continue
			var section := (i%6)
			var h := .236+(.016 if not row else .002)*(section%3)+.027*((i/6+row)%4)
			var foot := Vector3((i-11.5)*.087,1.345+row*.432,.382)
			var depth := .218+.017*(i%3)
			_seat(f,foot+Z*.006,.081,depth+.012,.018,false,.35)
			_book(f,foot,h,depth,(i/6+row*2)%5,section,row==1)
	# Three stacked folios with a leather cover, silk marker and gilt fore-edge.
	for i in 3:
		var pose := f.at
		var yaw := Basis(Y,(i-1)*.085)
		var centre := Vector3(-.432,.8015+i*.083,.42)
		_seats.mark(Transform3D(yaw,centre-yaw.x*.2305-Y*.0415),.461,.282,.029,false,.32)
		f.at = Transform3D(yaw*Basis(Z,PI*.5),centre)
		_book(f,Vector3.ZERO,.461,.282,i+1,i,false)
		f.at = pose
	# A blotting pad, wax seal and ink by the open locomotive folio.
	f.paint(Color("612c24"),.5)
	f.pivot = Vector2(999,995)
	f.bevel(Vector3(.355,.779,.418),Vector3(1.159,.038,.418))
	f.pivot = Vector2.INF
	_seat(f,Vector3(.355,.76,.418),1.143,.402,.029,false,.29)
	var desk := Vector3(.423,.798,.419)
	for s: float in [-1.,1.]:
		var page := desk+X*s*.132
		_seat(f,page,.246,.338,.022,false,.31)
		f.paint(BONE,.62)
		f.bevel(page+Y*.027,Vector3(.262,.054,.354),Basis.IDENTITY,.008)
		_panel(f,Print.FOLIO,0 if s<0 else 1,page+Y*.0547,Vector2(.256,.348),Basis(X,-PI*.5))
	f.paint(Color("1a2b36"),.14,.14,0.,F.GLASS)
	var ink := desk+Vector3(.41,0,-.034)
	_disc(f,ink,.061)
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
	_disc(f,seal,.06)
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
	var design := (tint*6+index+(5 if cloth else 0))%16
	_panel(f,Print.BINDING,design,spine+Y*h*.5+Z*.0128,Vector2(.076,h-.009))
	if h>.4 and index==2:
		# Leave the two cover designs to the face-out copies on the shelf.
		# The topmost volume carries the bookseller's latest folded edition.
		f.paint(BONE,.69)
		f.bevel(p+Y*h*.5+X*.044,Vector3(.005,.343,.268),Basis.IDENTITY,.002)
		_panel(f,Print.NEWSPAPER,1,p+Y*h*.5+X*.047,Vector2(.341,.266),Basis(-Y,-Z,X))

func _telegraph(f: F) -> void:
	var parcel_id := 0
	_shelf(f,1.421)
	_ticket(f,-.513,1.421,"EXPRESS MAIL",.541,Type.STAMP)
	_ticket(f,.513,1.421,"PARCEL POST",.536,Type.STAMP)
	for i in 4:
		var p := Vector3((i-1.5)*.508,1.421,.404)
		var short := i%2 == 0
		for j in (3 if short else 2):
			var h := (.171 if short else .258)+i*.006
			var size := Vector3(.468-j*.043,h,.337)
			f.at = Transform3D(Basis(Y,.063*sin(4*i+j)),p+Y*(j+.5)*h)
			_seat(f,-Y*h*.5,size.x-.026,size.z-.026,.048,false,.39)
			f.paint([Color("ad7851"),Color("885734"),Color("c59364")][(i+j)%3],.7)
			f.pivot = Vector2(999,996)
			f.bevel(Vector3.ZERO,size,Basis.IDENTITY,.013)
			f.pivot = Vector2.INF
			var front := Z*size.z*.5
			f.paint(BONE,.65)
			f.box(front+X*.044,Vector3(.219,.113,.007))
			_panel(f,Print.POSTAGE,parcel_id,front+Vector3(.044,0,.0044),Vector2(.218,.112))
			parcel_id += 1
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
		_seat(f,base,.925,.377,.054)
		f.paint(DARK,.43,0.,0.,F.TIMBER)
		f.bevel(base+Y*.055,Vector3(.961,.11,.413))
		f.paint(OAK,.43,0.,0.,F.TIMBER)
		f.bevel(base+Y*.119,Vector3(.902,.048,.388))
		f.paint(GOLD,.34,.72)
		f.bevel(base+Vector3(0,.057,.209),Vector3(.413,.078,.014))
		_type(f,base+Vector3(0,.057,.216),"SOUNDER" if i==0 else "RECORDER",.307,.04,INK)
		var bed := base+Y*.143
		# The armature bridges a pair of wound electromagnets. A contact
		# key to their right sends the pulses to the recording instrument.
		if i==0:
			for s: float in [-1.,1.]:
				var axis := bed+X*(-.213+s*.113)
				_disc(f,axis,.078)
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
			_disc(f,key,.022)
			_disc(f,key+X*.17,.02)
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
				_disc(f,spool-Y*.225-Z*.065,.041)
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
	if cell.y!=0:
		_drainage(b,key,cell)
	# Keep the back of the bench against the kerb and leave a full pavement
	# between the seat and the nearest projecting counter. Avoid telegraph boards.
	var side := 1. if key%2 else -1.
	if key%3==1 or cell==Vector2i(1,1):
		var p := Vector3(33.15*side,.12,-26.04)
		_place(b,Transform3D(Basis(Y,-PI*.5*side),p+b.shift),MAIL,69.,key)
		b.solid(p+Y*.744,Vector3(.661,1.488,.661))
		b.footprint(p,1.31,1.31,.65)
	if key%5<3 or cell==Vector2i(1,1):
		var p := Vector3(-33.16*side,.12,(19.94 if cell.y==0 else 13.46)+float((key>>6)%5))
		_place(b,Transform3D(Basis(Y,PI*.5*side),p+b.shift),BENCH,57.,0 if cell==Vector2i(1,1) else key)
		b.solid(p+Y*.489,Vector3(.653,.98,2.16))
		b.footprint(p,1.2,2.87,.51,.54)
		for x:float in [-.266,.266]:
			for z:float in [-.956,.956]:
				b.footprint(p+Vector3(x,0,z),.424,.437,.93,1.,0.,Vector2(.141,.141))

func _prepare_drains() -> void:
	# Flush ironwork along the outer service trench. Shared meshes keep the
	# rivets, raised letters and tread pattern in a single draw per fitting.
	if not _models.has(ACCESS):
		var cover := F.new()
		cover.paint(Color("292726"),.53,.74)
		cover.rod(-Y*.026,Y*.006,.45,-1.,44)
		cover.paint(Color("504640"),.34,.77)
		for r: float in [.428,.347,.315,.168]:
			cover.ring(Y*.008,Y,r,.008,44,5)
		for i in 32:
			var spin := Basis(Y,TAU*i/32.)
			var v := spin*Z
			cover.paint(Color("5e5247"),.37,.66)
			cover.bevel(v*.24+Y*.008,Vector3(.019,.015,.116),spin*Basis(Y,-.22),.004)
			if i%4==0:
				cover.paint(Color("946b42"),.34,.69)
				cover.rod(v*.386,v*.386+Y*.019,.023,-1.,6)
			else:
				cover.box(v*.385+Y*.01,Vector3(.037,.009,.031),spin)
		cover.at = Transform3D(Basis(X,-PI*.5),Vector3.ZERO)
		_type(cover,Z*.006,"GAS",.201,.065,Color("92826d"))
		_type(cover,Z*.006-Y*.068,"WORKS",.146,.029,Color("80705b"))
		_models[ACCESS] = cover.mesh()
		var bars := F.new()
		bars.paint(Color("100e0c"),.89)
		bars.box(Vector3.ZERO,Vector3(.435,.005,.823))
		bars.paint(Color("514239"),.48,.56)
		for s: float in [-1.,1.]:
			bars.bevel(X*.202*s,Vector3(.046,.036,.838),Basis.IDENTITY,.006)
			bars.bevel(Z*.397*s,Vector3(.378,.036,.043),Basis.IDENTITY,.006)
		for i in 13:
			bars.bevel(Z*(i-6)*.059,Vector3(.372,.029,.026),Basis.IDENTITY,.004)
		_models[GRILLE] = bars.mesh()

func _drainage(b: Batch, key: int, cell: Vector2i) -> void:
	for sign_x: float in [-1.,1.]:
		var base := Vector3(34.31*sign_x,.001,float((key>>7)%14)-14.)
		_place(b,Transform3D(Basis.IDENTITY,base+b.shift),GRILLE,29.)
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash(Vector2i(key,int(sign_x)))
		if rng.randf()<.72 or (absi(cell.x)==1 and cell.y in [1,2]):
			var kit:Batch=b.detail(base,22.)
			preload("terminal.gd")._leaf_drift(kit,base,sign_x,rng)
			# Coal chips lodge at the edge of the grating, below the
			# kerbstone. Sink the angular undersides into the damp bed.
			for i in rng.randi_range(19,38):
				var r:=pow(rng.randf(),2.)*.036+.009
				var chip:=base+Vector3(-sign_x*rng.randf_range(.234,.288),.14*r,rng.randf_range(-1.47,1.48))
				var face:=Basis(Y,rng.randf()*TAU)*Basis(X,rng.randf_range(-.45,.45))
				var tone:=Color("28211d").lerp(Color("6c5846"),rng.randf()*.84)
				kit.part("stud",chip,Vector3(1.54,.87,2.27)*r,tone,"stone",face)
				if r>.02:kit.footprint(chip-Y*chip.y,r*3.61,r*3.81,.71)
	if key%3!=0 or cell==Vector2i(1,1):
		var base := Vector3(-39.48,0.,8.6 if cell==Vector2i(1,1) else 7.+float((key>>3)%17))
		_place(b,Transform3D(Basis(Y,key%10*.16-.68),base+b.shift),ACCESS,38.)

func dray(b: Batch, p: Vector3) -> void:
	b.footprint(p,5.17,2.96,.87,.39)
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
	# Cast returns carry a projecting rain hood. The inner flap sits behind
	# the polished lip so the slot stays dark when seen along the pavement.
	f.soft_box(Vector3(0,1.223,.347),Vector3(.42,.039,.151),.012,Basis(X,.13))
	for side: float in [-1.,1.]:
		f.bevel(Vector3(side*.166,1.162,.353),Vector3(.031,.105,.096),Basis(X,-.184))
	f.soft_box(Vector3(0,1.119,.349),Vector3(.358,.028,.094),.009)
	f.paint(COPPER,.39,.58)
	f.rod(Vector3(-.159,1.13,.387),Vector3(.159,1.13,.387),.007,-1.,8)
	f.paint(INK,.39,.22)
	f.box(Vector3(0,1.165,.322),Vector3(.313,.086,.006))
	f.paint(Color("362521"),.49,.28)
	f.bevel(Vector3(0,1.184,.338),Vector3(.302,.051,.008),Basis(X,-.31))
	f.paint(GOLD,.38,.61)
	f.bevel(Vector3(0,.81,.324),Vector3(.32,.379,.023))
	f.paint(BONE,.48)
	f.box(Vector3(0,.81,.337),Vector3(.296,.353,.008))
	_type(f,Vector3(0,1.058,.3195),"POST",.236,.065,GOLD,Type.TITLE)
	_type(f,Vector3(0,.931,.341),"COLLECTIONS",.254,.033,INK)
	_type(f,Vector3(0,.827,.341),"8 AM     2 PM",.223,.029,INK,Type.STAMP)
	_type(f,Vector3(0,.738,.341),"LAST   POST",.197,.022,INK)
	_type(f,Vector3(0,.689,.341),"6  PM",.11,.031,INK,Type.STAMP)
	f.paint(INK,.48)
	for y: float in [.769,.891]:
		f.box(Vector3(0,y,.343),Vector3(.247,.003,.003))
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]: _head(f,Vector3(.134*s,.81+.163*t,.341),.008)
	f.paint(GOLD,.31,.73)
	f.ring(Vector3(0,.476,.323),Z,.078,.006,22,5)
	f.turned(Vector3(0,.476,.318),[Vector2(.056,0),Vector2(.053,.009),
		Vector2(.033,.014),Vector2(.032,.029),Vector2(0,.029)],16,Basis(X,PI*.5))
	f.paint(INK,.49)
	f.rod(Vector3(0,.482,.347),Vector3(0,.482,.351),.009,-1.,9)
	f.box(Vector3(0,.469,.349),Vector3(.008,.02,.005))
	for y: float in [.506,1.067]:
		var knuckle := Vector3(-.201,y,.302)
		f.paint(IRON,.39,.62)
		f.rod(knuckle-Y*.092,knuckle+Y*.092,.016)
		f.paint(red,.42,.31)
		f.bevel(knuckle+Vector3(.034,0,.014),Vector3(.094,.087,.025))
		for i in 3:
			var barrel := knuckle+Y*(i-1)*.057
			f.rod(barrel-Y*.026,barrel+Y*.026,.023,-1.,10)
		for s: float in [-1.,1.]: _head(f,knuckle+Vector3(.062,.026*s,.029),.01)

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
		var rest := rail+Vector3(0,.644,-.204)
		f.paint(DARK,.41,0.,0.,F.TIMBER)
		f.turned(rest,[Vector2(.029,0),Vector2(.034,.02),Vector2(.046,.175),
			Vector2(.034,.322),Vector2(.029,.338)],12,Basis(X,PI*.5))
		f.paint(GOLD,.35,.68)
		for d: float in [.014,.325]:
			f.rod(rest+Z*(d-.007),rest+Z*(d+.007),.036,-1.,12)
		f.ball(rail+Vector3(0,.644,.164),Vector3.ONE*.039,12,7)
		var finial := rail+Vector3(0,.977,-.319)
		f.turned(finial,[Vector2(.037,-.019),Vector2(.037,-.006),Vector2(.022,.003),
			Vector2(.033,.022),Vector2(.023,.044),Vector2(0,.059)],10)
		for t: float in [-1.,1.]:
			f.paint(Color("5a4940"),.38,.68)
			f.turned(rail+Z*t*.266,[Vector2(.071,.0),Vector2(.071,.019),Vector2(.057,.034),
				Vector2(.046,.055),Vector2(.051,.064),Vector2(.048,.073),Vector2(.03,.085)],12)
		# A diagonal stay and cast socket transfer load from the middle
		# bearer through the stretcher to the end frames.
		f.paint(IRON,.46,.64)
		f.rod(rail*.707+Y*.098,X*s*.13+Y*.428,.015,-1.,8)
		for u: float in [.677,.94]:
			f.turned(X*s*u+Y*.097,[Vector2(.018,-.067),Vector2(.03,-.045),
				Vector2(.025,-.036),Vector2(.028,.036),Vector2(.031,.045),Vector2(.018,.067)],10,Basis(Z,PI*.5))
	f.paint(IRON,.51,.68)
	f.rod(Vector3(-.957,.097,0),Vector3(.957,.097,0),.019)
	f.bevel(Vector3(0,.428,0),Vector3(.331,.041,.081))
	f.bevel(Vector3(0,.425,0),Vector3(.059,.042,.484))
	f.rod(Vector3(0,.097,0),Vector3(0,.425,0),.019,-1.,8)
	f.rod(Vector3(0,.423,-.18),Vector3(0,.931,-.292),.025,-1.,8)
	f.paint(Color("987048"),.36,.63)
	f.rod(Vector3(-.051,.097,0),Vector3(.051,.097,0),.035,-1.,8)
	for i in 8:
		var plank := Vector3(0,.469,(i-1.5)*.124) if i<4 else Vector3(0,.525+(i-4)*.122,-.187-(i-4)*.027)
		var turn := Basis(X,(0. if i<4 else -1.356)+.018*sin(i*2.975))
		var stain: Color = [Color("82492a"),Color("945b34"),Color("764128"),Color("865137")][(i*3+i/4)%4]
		f.paint(stain,.54,0.,0.,F.TIMBER)
		f.soft_box(plank+X*.004*cos(i*5.26),Vector3(2.194,.047,.115),.009,turn)
		var axis := turn.y if i<4 else -turn.y
		for s: float in [-1.,0.,1.]:
			var pin := plank+X*s*.956
			f.paint(IRON,.51,.65)
			f.rod(pin-axis*.028,pin+axis*.025,.016,-1.,9)
			f.paint(Color("ad905d"),.41,.7)
			f.rod(pin+axis*.025,pin+axis*.03,.011,.009,6)
	# A bolted works plate and pierced crest follow the backrest rake.
	# Scrolls grow out of a low saddle above the shoulder line.
	f.at = Transform3D(Basis(X,-.214),Vector3(0,.891,-.268))
	f.paint(IRON,.39,.66)
	f.soft_box(Vector3(0,.043,0),Vector3(.718,.053,.052),.016)
	f.soft_box(Z*.029,Vector3(.41,.092,.018),.008)
	f.rod(Y*.129-Z*.019,Y*.129+Z*.016,.089,.085,22)
	for s: float in [-1.,1.]:
		var centre := X*s*.209+Y*.063
		f.ring(centre,Z,.135,.014,18,6,PI,TAU)
		f.ring(centre+X*s*.036+Y*.053,Z,.047,.009,16,5)
		f.rod(centre-X*s*.126,centre+X*s*.036+Y*.007,.009,-1.,7)
	f.paint(Color("bb945e"),.38,.69)
	f.soft_box(Z*.039,Vector3(.392,.079,.009),.004)
	f.ring(Y*.129+Z*.017,Z,.071,.007,22,5)
	for j in 8:
		var spoke := Basis(Z,j*TAU/8.)
		f.ball(Y*.129+Z*.019+spoke.y*.031,Vector3(.01,.027,.005),7,4,spoke)
	_head(f,Y*.129+Z*.02,.014)
	for s: float in [-1.,1.]: _head(f,X*s*.178+Z*.044,.009)
	_type(f,Z*.0435,"BOROUGH WORKS",.295,.032,INK)
	f.at = Transform3D.IDENTITY
	_bare_bench = f.mesh()
	# Folded evening paper, spine out. The edition follows the curled leaf.
	f.at = Transform3D(Basis(Y,-.124)*Basis(X,-PI*.5),Vector3(.436,.502,.021))
	# Separate, unevenly folded sections. A curl in the free edge lifts
	# the last columns with the page instead of leaving the type floating.
	for j in 3:
		f.paint(Color("c2ae88").lightened(.07*j),.68)
		f.bevel(Vector3(.002*j,0,-.0065+.006*j),Vector3(.378,.301,.006),Basis(Z,.018*sin(j*3.46)),.002)
	f.paint(Color("d2bd96"),.71)
	f.rod(Vector3(-.185,-.147,.002),Vector3(-.185,.147,.002),.011,-1.,10)
	_ink.at = f.at
	var first := _ink._pos.size()
	for j in 13:
		var v := .149-j*.298/12.
		var curl := maxf(0.,-.056-v)
		for s: float in [-1.,1.]:
			_ink._v(Vector3(.187*s,v,.013+curl*curl*1.41),(Z+Y*curl*2.82).normalized(),
				Vector2(.5+.5*s,j/12.),Vector2(Print.NEWSPAPER,0))
		if j==0: continue
		var k := first+2*(j-1)
		_ink._idx.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))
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
	# Cast flutes die into the rolled collar above the bolted skirt.
	# Leave the solid post underneath for the long-distance silhouette.
	f.paint(Color("404445"),.39,.55)
	var start := f._pos.size()
	f.turned(Vector3.ZERO,[Vector2(.210,.307),Vector2(.209,.316),Vector2(.209,.329),
		Vector2(.209,.347),Vector2(.209,1.267),Vector2(.209,1.302)],96)
	for i in range(start,f._pos.size()):
		var pt := f._pos[i]
		var radial := Vector3(pt.x,0,pt.z).normalized()
		var phase := atan2(pt.z,pt.x)*16.
		var groove := .5-.5*cos(phase)
		var depth := smoothstep(.315,.347,pt.y)*(1.-smoothstep(1.267,1.30,pt.y))
		f._pos[i] -= radial*.012*groove*depth
		var slope := sin(phase)*.46*depth
		var rise := .41*groove*(1.-depth)*(1. if pt.y<.35 else -1.)
		f._nor[i] = (radial+radial.cross(Y)*slope+Y*rise).normalized()
	f.paint(IRON,.37,.71)
	f.turned(Y*1.6,[Vector2(.176,0),Vector2(.173,.048),Vector2(.102,.153),
		Vector2(.096,.284),Vector2(.074,.358)],16)
	for s: float in [-1.,1.]:
		f.rod(Y*3.961,Y*3.961+X*.409*s,.024)
		f.ring(Vector3(.208*s,3.821,0),Z,.128,.016,20,6)
		f.paint(GOLD,.31,.74)
		f.ball(Vector3(.411*s,3.961,0),Vector3.ONE*.042,10,6)
		f.paint(IRON,.37,.71)
	f.paint(GOLD,.3,.74)
	for y: float in [1.841,1.924,3.956,4.166]:
		f.rod(Y*y,Y*(y+.034),.096,-1.,12)
