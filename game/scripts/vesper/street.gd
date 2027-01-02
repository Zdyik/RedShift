extends RefCounted
## Street furniture and shops around the four podiums. Each local +Z points
## out of a window, so the same fittings can turn all four corners.

const Plan = preload("res://scripts/vesper/plan.gd")
const Access = preload("res://scripts/vesper/access.gd")
const Stock = preload("res://scripts/vesper/street_stock.gd")
const ServiceBay = preload("res://scripts/vesper/service_bay.gd")
const Manifold = preload("res://scripts/vesper/alley_manifold.gd")
const Guardrail = preload("res://scripts/vesper/guardrail.gd")
const StreetPower = preload("res://scripts/vesper/street_power.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
# Each row lists the two lots from left to right when looking at the frontage.
const CORNERS := [[2, 3], [3, 1], [1, 0], [0, 2]]
const WALL := Plan.MID - 14.
const CURB := Plan.MID - 9.
const PORTAL := 8.
const WING := (Plan.LOT - PORTAL) * .5
const Type = preload("res://scripts/vesper/typecase.gd")
const EntryLights=preload("res://scripts/vesper/entry_lights.gd")
const SignHardware=preload("res://scripts/vesper/sign_hardware.gd")
const INK := Color("16202a")
const STEEL := Color("465465")
const ALLOY := Color("798086")
const PALE := Color("d2f4ff")
const RED := Color("ff381a")
const GOLD := Color("ffa440")
const FOOD := [8, 9, 15, 20, 23, 28, 30]
# Back-wall sets correspond to the identity on the fascia. The second and
# third image for each bay are chosen from related stock inside the shader.
const DISPLAY := [9,1,10,2,2,11,10,1,4,7,8,0,2,11,9,6,3,9,10,8,5,9,1,6,0,2,9,2,6,10,5,1]
# Companion transparencies for triptych displays. Pair rockets with
# luggage and meteors, optical tools with components, ice with drinks.
const PAIRS:=[
	[21,29],[7,31],[10,6],[12,24],[25,27],[26,14],[18,13],[11,31],
	[9,30],[8,20],[26,2],[25,7],[24,3],[6,14],[21,5],[16,17],
	[15,6],[15,28],[6,13],[30,26],[30,8],[0,14],[23,28],[28,22],
	[3,12],[4,27],[5,19],[4,25],[22,23],[0,5],[19,20],[7,1]
]
# The first sixteen slots describe the east side of the landing street.
# Leave room for eight units per lot even when a through-door splits it.
const TENANTS := [
	6,13,1,23,30,5,18,3, 20,27,2,9,16,22,29,11,
	4,12,8,31,26,17,0,24, 15,25,19,28,7,10,21,14,
]
const POSTERS := [11, 8, 2, 1, 1, 6, 2, 6, 0, 0, 4, 4, 1, 9, 7, 3, 3, 2, 2, 4, 8, 6, 1, 3, 1, 11, 7, 2, 5, 11, 4, 4]
const TINTS := [
	[Color("2bf4ff"), Color("ff3e29"), Color("ffaf5c"), Color("40a7ff")],
	[Color("ffad31"), Color("ff5318"), Color("ffeead"), Color("63d0e5")],
	[Color("d2fbff"), Color("65bfff"), Color("527bff"), Color("ff6d39")],
	[Color("fd398d"), Color("ae66ff"), Color("ff704b"), Color("26dbfc")],
	[Color("47fbb9"), Color("a3cb51"), Color("32cee2"), Color("ffc064")],
	[Color("ffc559"), Color("fc6931"), Color("e84432"), Color("fff2d3")],
]
# A few chains keep their own brand light across district boundaries.
# Other independent shops use the local glass stock.
const HOUSE_LIGHTS := {
	1:Color("ff3659"), 2:Color("13dcff"), 3:Color("558bff"),
	4:Color("ffb530"), 6:Color("ff3086"), 10:Color("16e4cb"),
	11:Color("04ccff"), 12:Color("ff2850"), 15:Color("dc54ff"),
	16:Color("49cfff"), 18:Color("ff2481"), 22:Color("289cff"),
	24:Color("37f3dc"), 27:Color("c660ff"), 31:Color("0ce7ff"),
}

var _sign := ShaderMaterial.new()
var _window := ShaderMaterial.new()
var _cache := {}
var _stock: Stock
var _axes := Basis.IDENTITY
var _yaw := 0.0

func _init() -> void:
	setup_materials(_sign,_window)

# Keep the square kiosks and street bays on exactly the same surface set.
static func setup_materials(board: ShaderMaterial, glass: ShaderMaterial) -> void:
	board.shader = preload("res://shaders/vesper/shop_sign.gdshader")
	board.set_shader_parameter("fascia", preload("res://assets/vesper/adverts/shops.png"))
	board.set_shader_parameter("fins", preload("res://assets/vesper/adverts/fins.png"))
	board.set_shader_parameter("wall", preload("res://assets/vesper/adverts/wall.png"))
	board.set_shader_parameter("tidal", preload("res://assets/vesper/adverts/tide_undertow.png"))
	board.set_shader_parameter("culture", preload("res://assets/vesper/adverts/tide_nocturne.png"))
	board.set_shader_parameter("paper_prints", preload("res://assets/vesper/adverts/paper.png"))
	board.set_shader_parameter("posters", preload("res://assets/ui/prints/campaign.png"))
	board.set_shader_parameter("weathering", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	board.set_shader_parameter("scuffs", preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	board.set_shader_parameter("grain", preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	board.set_shader_parameter("pulp", preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
	board.set_shader_parameter("sorts",Type.sorts())
	glass.shader = preload("res://shaders/vesper/shop_window.gdshader")
	glass.set_shader_parameter("shop_plates",preload("res://assets/vesper/adverts/shops.png"))
	glass.set_shader_parameter("motor_market",preload("res://assets/vesper/motor_market.webp"))
	glass.set_shader_parameter("patina", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	glass.set_shader_parameter("promos", preload("res://assets/ui/prints/campaign.png"))
	glass.set_shader_parameter("cabinets", preload("res://assets/finishes/cabinets.png"))
	glass.set_shader_parameter("service", preload("res://assets/finishes/windows.png"))
	glass.set_shader_parameter("roller_stock",preload("res://assets/patina/vesper_2.png"))
	glass.set_shader_parameter("timber", preload("res://assets/surfaces/wood_table_001_nor_gl_1k.jpg"))
	glass.set_shader_parameter("scoring", preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	glass.set_shader_parameter("cabinet", preload("res://assets/surfaces/wood_cabinet_worn_long_diff_1k.jpg"))
	glass.set_shader_parameter("grain_normal", preload("res://assets/surfaces/wood_cabinet_worn_long_nor_gl_1k.jpg"))
	glass.set_shader_parameter("oxide", preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))

func build(batch, cell: Vector2i, district: int, lod: int, first_side := 0, count := 4) -> void:
	if lod > 1: return
	var alley_lines:Dictionary={}
	var lamp_tint:=GOLD if district==1 or district==5 else PALE
	if lod == 0:
		if first_side == 0:
			StreetPower.build(batch,cell,district)
			batch.root.set_meta("alley_lines",alley_lines)
			var lamps:=Image.create(17,3,false,Image.FORMAT_RGBAH)
			lamps.set_pixel(16,2,lamp_tint.srgb_to_linear())
			batch.root.set_meta("yard_lights",lamps)
			_stock = Stock.new()
			_stock.setup(_cache)
			batch.root.add_child(_stock)
		else:
			_stock = batch.root.get_node("StreetDisplays")
			alley_lines=batch.root.get_meta("alley_lines")
	var inks: Array = TINTS[district]
	for side in range(first_side,first_side+count):
		_yaw = side * PI * .5
		_axes = Basis(Vector3.UP, _yaw)
		for half in 2:
			var key := hash(Vector3i(cell.x, cell.y, side * 2 + half))
			var x := -WALL if half == 0 else WALL - Plan.LOT
			var corner: int = CORNERS[side][half]
			var public_lot := Access.is_open(cell, corner)
			if public_lot and Access.side(cell, corner) == side:
				# No shop glass, pipes, collision or shade crosses the public bay.
				_arcade(batch, x, WING, key, inks, district, lod, true, cell, side, half*8)
				_arcade(batch, x + WING + PORTAL, WING, key + 17, inks, district, lod, true, cell, side, half*8+3)
				if lod == 0: _entry(batch, x + Plan.LOT * .5, district, Access.address(cell, corner), Access.title(cell))
			else:
				_arcade(batch, x, Plan.LOT, key, inks, district, lod, public_lot, cell, side, half*8)
			if lod == 0:
				# Four paste-up boards along this side, three sheets each.
				var issue := hash(Vector3i(cell.x,47+side,cell.y))%12
				_service(batch, x, key, inks, issue+half*6,alley_lines)
				_service(batch, x + Plan.LOT * .5, hash(Vector2i(key, 73)), inks, issue+half*6+3,alley_lines)
		if lod == 0:
			for x: float in Plan.LAMPS:
				_lamp(batch, x, lamp_tint)
				var collection := hash(Vector3i(cell.x,cell.y,side*239+int(x)))
				if collection%5==2 or (side==3 and x==-76. and Plan.STOPS.has(cell)):
					var bin_pos := _place(x-.54,.122,CURB+.24)
					_stock.mount(Stock.BAG,Transform3D(_axes*Basis(Vector3.UP,collection%7),bin_pos))
					if collection%3:
						var roll := (_axes*Basis(Vector3.UP,-.78)).scaled_local(Vector3(.76,.8,.76))
						_stock.mount(Stock.BAG,Transform3D(roll,bin_pos-_axes.x*.409+_axes.z*.18))
			for x: float in [-1., 1.]:
				var repair := hash(Vector3i(cell.x,cell.y,side*2+int(x>0.)))%4
				_rail(batch, x * (WALL - 10.), inks[(side + 1) % 4], repair)
	if lod==0 and first_side+count==4:
		SignHardware.finish(batch)
		StreetPower.alley(batch,alley_lines,district)
		batch.root.remove_meta("alley_lines")

func _place(x: float, y: float, z: float) -> Vector3:
	return Plan.CENTRE + _axes * Vector3(x, y, z)

func _box(b, x: float, y: float, z: float, w: float, h: float, d: float, ink: Color, mat: Material = null) -> void:
	b.box(_place(x, y, z), Vector3(w, h, d), ink, mat, _yaw)

func _solid(b, x: float, y: float, z: float, w: float, h: float, d: float) -> void:
	b.solid(_place(x, y, z), Vector3(d, h, w) if absf(_axes.x.z) > .5 else Vector3(w, h, d))

# The street face is exactly flush with the room module. Keep the full
# 3.2 x 3.25 m opening available even when the doors slide into their pockets.
func _entry(b, x: float, district: int, number: String, title: String) -> void:
	_stock.mount(Stock.ENTRY, Transform3D(_axes, _place(x,0.,WALL)))
	var tint: Color = Plan.INK[district]
	var mint := Color("50ffd2")
	var cap := Access.BASE + Access.HEIGHT
	var lip := Access.DOOR + .02
	var wing := PORTAL * .5 - lip
	var surface := Color(tint, .78)
	for side: float in [-1., 1.]:
		var post := x + side * (lip + wing * .5)
		var jamb := x + side * (lip + .105)
		# The number and reader only contact the right-hand wing.
		_box(b, post, 1.77, WALL + .12, wing, 3.30, .23, Color(tint,.79 if side>0. else .78), _window)
		_solid(b, post, 1.77, WALL + .21, wing, 3.30, .42)
		_box(b, jamb, 1.77, WALL + .24, .21, 3.30, .46, STEEL)
		_box(b, jamb, 1.84, WALL + .48, .057, 2.88, .025, mint, b.glow)
		_box(b, post, .33, WALL + .23, wing - .34, .42, .3, INK)
		_box(b, post, .53, WALL + .39, wing - .47, .038, .038, ALLOY)
		_box(b, x + side * 3.79, 4.52, WALL + .23, .33, 8.8, .42, STEEL)
		_box(b, x + side * 3.79, 4.68, WALL + .45, .11, 8.28, .036, INK)
		_box(b, x + side * 3.79, 6.67, WALL + .48, .044, 4.28, .026, tint, b.glow)
		# Polished blades and outriggers taking the canopy load to the piers.
		for j in 3:
			_box(b, x + side * (2.76 + j * .31), 6.56, WALL + .46, .14, 4.34, .89, ALLOY)
		var u := x + side * 3.12
		b.beam(_place(u, 5.62, WALL + .53), _place(u, cap + .4, WALL + 1.8), .135, .135, STEEL)
		_box(b, x + side * 1.63, cap + .10, WALL + 1.12, .096, .052, 1.56, PALE, b.glow)
	# Ribbed crown and folded edge around the weather hood.
	_box(b, x, 6.86, WALL + .12, 7.23, 3.98, .22, surface, _window)
	_box(b, x, 8.63, WALL + .27, 7.23, .16, .33, ALLOY)
	_box(b, x, cap + .27, WALL + 1.11, 7.36, .30, 2.18, STEEL)
	_solid(b, x, cap + .26, WALL + 1.11, 7.36, .31, 2.18)
	_box(b, x, cap + .22, WALL + 2.21, 7.34, .084, .044, tint, b.glow)
	# Match the baked enamel and diffuser to the trade. Reserve mint for
	# the shared access symbols so the public door is always identifiable.
	var face:=Type.Fonts.building(title,district)
	var plate:=INK
	var acrylic:=PALE.lerp(Color("ffd597"),.17)
	var gas:=mint.lerp(tint,.42)
	if face==Type.Fonts.STENCIL:
		plate=Color("392a22")
		acrylic=Color("ffdcad")
		gas=Color("ffac65")
	elif face==Type.Fonts.SPEED:
		plate=Color("192b45")
		acrylic=Color("c9e6ff")
		gas=Color("81caff")
	elif face in [Type.Fonts.BRUSH,Type.Fonts.SCRIPT]:
		plate=Color("421f32")
		acrylic=Color("ffdfcf")
		gas=Color("ff80a5")
	elif face==Type.Fonts.ITALIC:
		plate=Color("143834")
		acrylic=Color("e9ffdd")
		gas=Color("7aefc9")
	elif face in [Type.Fonts.POSTER,Type.Fonts.BOOK,Type.ROMAN]:
		plate=Color("38241f")
		acrylic=Color("ffce89")
		gas=Color("ffb36b")
	_box(b, x, 4.37, WALL + 1.91, 7.28, 1.13, .58, Color(plate, 91.5 / 128.), _sign)
	# The folded strips also catch the coloured light beyond the title.
	for row:float in [-1.,1.]:
		_box(b,x-1.03,4.37+row*.161,WALL+2.206,4.65,.031,.016,Color("383e43"))
		for sx:float in [-1.,1.]:
			var end:=x-1.03+sx*2.265
			_box(b,end,4.37+row*.161,WALL+2.22,.083,.068,.022,STEEL)
			_box(b,end,4.37+row*.161,WALL+2.236,.032,.032,.015,ALLOY)
	var code:=hash(number)
	var process: int = [EntryLights.NEON,EntryLights.DOTS,EntryLights.PROJECTION,EntryLights.NEON,EntryLights.DOTS,EntryLights.NEON][district]
	if title!=Access.TITLES[district]:process=posmod(code,3)
	SignHardware.mount(b,Transform3D(_axes,_place(x,4.37,WALL+2.2)),7.28,code,tint,-3.43,1.13)
	var page:=93.5 if process==EntryLights.DOTS else (95.25 if process==EntryLights.NEON else 95.75)
	_box(b, x + 2.43, 4.37, WALL + 2.219, 1.95, .79, .035, Color(plate.lerp(gas,.10),page / 128.), _sign)
	EntryLights.fit(b.root,Transform3D(_axes,_place(x+2.43,4.37,WALL+2.2365)),process,code,gas)
	# Entry 32 has no photographic transparency. Its real width and centre
	# still belong in the return map for wet asphalt, vehicles and lights.
	b.register_sign(roundi(_yaw*2./PI),x,PORTAL,7.28,3.33,32,gas,-3.43)
	_box(b, x + 1.58, 4.37, WALL + 2.25, .044, .60, .028, gas, b.glow)
	var height:=.71 if face in [Type.Fonts.ITALIC,Type.Fonts.SCRIPT,Type.Fonts.BRUSH] else .57
	Type.raised(b.root,Type.Fonts.wordmark(title,face),face,_place(x-1.03,4.37,WALL+2.20),
		_yaw,Vector2(4.31,height),.097,acrylic,.63,true,110.)
	# Individual cast characters project 22 mm from the enamel. Keep the
	# entire civic number, including both leading zeros and the lot suffix.
	_box(b,x+2.73,2.16,WALL+.291,1.59,.54,.1,Color(INK,94.5/128.),_sign)
	Type.raised(b.root,number,Type.ADDRESS,_place(x+2.73,2.16,WALL+.341),_yaw,
		Vector2(1.31,.215),.022,Type.NICKEL,0.,true,54.)
	for sx:float in [-1.,1.]:
		_box(b,x+2.73+sx*.724,2.16,WALL+.348,.027,.39,.017,ALLOY)
		for row:float in [-1.,1.]:
			_box(b,x+2.73+sx*.724,2.16+row*.154,WALL+.359,.044,.041,.014,STEEL)
	# The blade reads from either end of the pavement, above head height.
	for y: float in [5.25, 7.89]:
		_box(b, x - 3.43, y, WALL + .71, .16, .18, 1.16, STEEL)
	b.box(_place(x - 3.43, 6.57, WALL + 1.79), Vector3(1.28, 3.02, .26),
		Color(mint, 90.5 / 128.), _sign, _yaw + PI * .5)

static func tenant(cell: Vector2i, side: int, slot: int) -> int:
	# Both sidewalks refer to the same persistent road address. An odd
	# stride permutes the 32 signs, including corners and split frontages.
	var road := cell + Vector2i(int(side==1),int(side==0))
	var along_z := side%2
	var seed_id := hash(Vector3i(road.x,along_z,road.y))
	var place := slot + (16 if side < 2 else 0)
	if road == Vector2i.ZERO and along_z == 1: return TENANTS[place]
	return TENANTS[(seed_id + place*((seed_id >> 8) | 1)) & 31]

# Street directories sit on the outer podium piers, clear of the first
# two storeys, the central billboard and the removable public entrances.
# Use the actual tenants and backlights below, including closed bays.
func _directory(b, cell:Vector2i, district:int, side_index:int, key:int, start:float,
		listings:Array[Color], lod:int) -> void:
	var approach:=cell-Vector2i(Plan.STOPS[district])
	if approach==Vector2i(-1,-1) and side_index in [0,1]: return
	if approach==Vector2i.LEFT and side_index==1: return
	if listings.size()<2: return
	var density:int=[78,24,53,84,47,29][district]
	if (key>>9)%100>=density: return
	var count:=mini(listings.size(),3+(key>>7)%3)
	var width:=5.36+.49*((key>>13)%4)
	var height:=width*.25
	var pitch:=height+.17
	var x:=76.9*signf(start)
	var bottom:=13.83 if key%4==0 else 10.59
	var total:=count*pitch
	var z:=WALL+2.7
	_box(b,x,bottom+total*.5,z,width+.32,total+.19,.46,INK)
	for i in count:
		_box(b,x,bottom+(i+.5)*pitch,z+.305,width,height,.19,listings[i],_sign)
	# Both rails reach the wall behind the service tray. Trim and drip
	# hood use the existing steel batch and cast no extra light sources.
	for y:float in [bottom+.36,bottom+total-.36]:
		_box(b,x,y,WALL+1.,.52,.31,3.06,STEEL)
	if lod==0:
		_box(b,x,bottom+total+.11,z+.12,width+.56,.12,.98,ALLOY)
		for dx:float in [-1.,1.]:
			_box(b,x+dx*(width*.5+.075),bottom+total*.5,z+.26,.082,total,.17,STEEL)
		# A short downlight behind the directory's lower edge. Its colour
		# follows the first open shop, with an opal lens under a steel lip.
		var light:=Color(listings[0],1.).lerp(PALE,.26)
		_box(b,x,bottom-.167,z+.065,width*.74,.16,.43,STEEL)
		_box(b,x,bottom-.236,z+.237,width*.68,.09,.126,light,b.glow)

func _arcade(b, start: float, length: float, key: int, inks: Array, district: int, lod: int, public_lot: bool, cell: Vector2i, side_index: int, first_slot: int) -> void:
	var count := 3 if length == WING else 6 + key % 3
	var width := (length - 1.) / count
	var corner := 0 if start < 0 else count - 1
	var centre_blade := -100.
	var listings:Array[Color]=[]
	for i in count:
		var code := hash(Vector2i(key, i))
		var page := tenant(cell,side_index,first_slot+i)
		var tint: Color = inks[(code >> 5) % 4]
		var eatery := page in FOOD
		if eatery: tint = GOLD if page % 2 else Color("ff5523")
		if HOUSE_LIGHTS.has(page):tint=HOUSE_LIGHTS[page]
		var shuttered := code % 9 == 0 or (district == 1 and code % 4 == 1)
		if not public_lot and not shuttered:
			listings.append(Color(tint,(page+.5)/128.))
		var x := start + .5 + width * (i + .5)
		var h := 3.18 + .16 * ((code >> 13) % 5)
		var blade := i == corner or (length > WING and i == count / 2 and district != 2)
		if blade:
			var tall := i == corner and key % 4 == 0 and absf(x) > 65.
			var rise := 9.2 if tall else 3.15 + (code % 6) * .42
			# The removable tower shell starts at 9 m. Both street elevations
			# of a public lot keep all brackets below it.
			if public_lot: rise = minf(rise, 8.85 - h - .36)
			var end := x + (width * .5 - 1.35) * (-1. if i == 0 else 1.)
			if i != corner: centre_blade = end
			var offset := WALL + .86 + rise * .125
			b.box(_place(end, h + .36 + rise * .5, offset), Vector3(rise * .25, rise, .28),
				Color(tint, (page + 32.5) / 128.), _sign, _yaw + PI * .5)
			if lod == 0:
				for y: float in [h + .76, h + rise - .2]:
					_box(b, end, y, WALL + .45, .16, .15, .92, STEEL)
				_box(b, end, h + .36 + rise * .5, offset + rise * .125, .11, rise * .97, .034, tint, b.glow)
		if lod != 0: continue
		var reach := 1.15 + ((code >> 9) % 4) * .38
		# The folded curtain hangs in front of the extractor's return.
		if eatery:reach=maxf(reach,1.58)
		var glass := tint.lerp(Color("ffdbb0"), .18)
		var finish := 3 if eatery else (page + (code >> 8)) % 3
		var layout := (float(DISPLAY[page])+.5)/12.
		if eatery:
			layout = .45 if page in [20,30] else (.69 if page in [15,23,28] else (.23 if page==9 else .17))
		# Single parallax room per bay. The door hardware, pilaster and
		# weather canopy project past the glass into the actual street.
		_box(b, x, h * .5 + .04, WALL + .08, width - .26, h - .19, .14,
			Color(glass, 1. if shuttered else (finish + layout) / 5.), _window)
		_box(b, x - width * .5, h * .5, WALL + .14, .29, h, .34, STEEL)
		_box(b, x, h, WALL + reach * .5, width - .08, .21, reach, STEEL)
		_box(b, x, h - .19, WALL - .06 + reach, width - .09, .22, .1, INK)
		var sign_width := minf(width - 3.6, 4.25 + (code % 6) * .66)
		var blade_at := (width*.5-1.35)*(-1. if i==0 else 1.) if blade else 0.
		b.register_sign(roundi(_yaw*2./PI),x,width,sign_width,h,page if not shuttered else -1,tint,blade_at)
		if shuttered:
			_stock.mount(Stock.SHUTTER,Transform3D(_axes,_place(x,.12,WALL+.15)).scaled_local(Vector3((width-.26)/5.8,(h-.175)/4.08,1.)))
			continue
		_box(b, x, h + .13 + sign_width * .125, WALL - .29 + reach, sign_width, sign_width * .25,
			.56, Color(tint, (page + .5) / 128.), _sign)
		var face:=Transform3D(_axes,_place(x,h+.13+sign_width*.125,WALL+reach-.01))
		_stock.mount(Stock.CASE_FRAME,face.scaled_local(Vector3(sign_width/5.6,sign_width/5.6,1.)))
		# The broad steel canopy masks the upper and rear sides of each
		# LED diffuser. Break at the brackets instead of tracing a roofline.
		if not eatery and (blade or (code&3)==0):
			var bar:=minf(width*.34,sign_width*.42)
			for direction:float in [-1.,1.]:
				var spot:=x+direction*(bar*.5+.13)
				_box(b,spot,h-.306,WALL+reach-.026,bar+.17,.086,.146,INK)
				_box(b,spot,h-.32,WALL+reach+.05,bar,.063,.062,tint,b.glow)
		# Keep both stamped fittings anchored to the same bay as their lights.
		# Only the last glass return needs a freestanding end channel.
		var hood := Transform3D(_axes,_place(x,h,WALL))
		_stock.mount(Stock.SOFFIT,hood.scaled_local(Vector3(width/10.,1.,reach*.5)),tint)
		if i == count-1:
			var jamb := Transform3D(_axes,_place(x+width*.5-.115,.12,WALL+.151))
			_stock.mount(Stock.END_CHANNEL,jamb.scaled_local(Vector3(1.,(h-.225)/3.,1.)))
		# Recessed pairs of work lights in separate folded-metal pans.
		for side: float in [-1.,1.]:
			var spot := x + side*width*.24
			_box(b, spot, h-.147, WALL+reach*.58, width*.35, .081, .29, INK)
			_box(b, spot, h-.196, WALL+reach*.58, width*.32, .027, .127, glass.darkened(.16), b.glow)
			var support := x + side*(width*.5-.29)
			b.beam(_place(support,h+.13,WALL+reach*.86),_place(support,h+1.32,WALL+.14),.058,.058,STEEL)
			_box(b, support,h+1.32,WALL+.11,.15,.23,.23,ALLOY)
		var door := x - width * .5 + 1.42
		_box(b, door, 2.66, WALL + .20, 2.18, .16, .24, STEEL)
		_box(b, door, 2.61, WALL + .34, .42, .04, .03, tint, b.glow)
		_box(b, door + 1.04, 1.39, WALL + .20, .13, 2.53, .21, STEEL)
		_box(b, door, 1.39, WALL + .18, .055, 2.53, .08, INK)
		# Each pair of fixed shop doors shares a tubular pull, pivot shoes
		# and a kick plate. These stay on the false doors, away from the
		# separate, operable public entrance.
		_stock.mount(Stock.SASH, Transform3D(_axes, _place(door,.12,WALL+.15)))
		_box(b, x + 1.18, .37, WALL + .18, width - 2.67, .52, .22, STEEL)
		_box(b, x + 1.18, .66, WALL + .26, width - 2.68, .07, .35, ALLOY)
		if eatery:
			_counter(b, x, width, h, reach, page)
		else:
			var item := _case_for(page)
			var left := x - width * .5 + 4.39
			var shelf := Transform3D(_axes, _place(left,.115,WALL + .162))
			shelf.basis.y *= minf(1., (h - .26) / 3.21)
			_stock.mount(item, shelf)
			_solid(b, left, 1.51, WALL + .43, 3.44, 2.78, .53)
			# Folded sill return from the edge of the cabinet to the jamb.
			var run := width - 6.31
			var bench := _place(x + 2.995,.12,WALL + .29)
			_stock.mount(Stock.SILL,Transform3D(_axes,bench).scaled_local(Vector3(run/4.,1.,1.)))
			if i == 1 or finish == 2:
				_machine(b, x + 3., tint, page)
			elif finish == 1:
				# Three recessed, portrait-format films, with their own
				# actual trade and the related stock on either side.
				_box(b,x+2.99,1.88,WALL+.253,2.96,1.48,.126,INK)
				for j in 3:
					var subject:int=page if j==1 else PAIRS[page][j/2]
					_box(b,x+2.99+(j-1)*.959,1.88,WALL+.334,.914,1.394,.047,
						Color(tint,(32.5+subject)/128.),_sign)
				_stock.mount(Stock.LIGHTBOX,Transform3D(_axes,_place(x+2.99,1.88,WALL+.27)))
	if not public_lot:
		_directory(b,cell,district,side_index,key,start,listings,lod)
	if lod != 0: return
	var mid := start + length * .5
	_solid(b, mid, 1.95, WALL + .15, length - .3, 3.9, .30)
	# A pipe gallery with an upper maintenance platform.
	var span := 7. + (key % 7)
	var centre := start + length * .30 if centre_blade > mid else start + length * .70
	_box(b, mid, 7.82, WALL + .18, length - .4, .18, .29, ALLOY)
	_box(b, mid, 7.43, WALL + .16, length - .4, .12, .19, STEEL)
	_box(b, centre, 6.03, WALL + .71, span, .18, 1.46, STEEL)
	_box(b, centre, 7.07, WALL + 1.38, span, .075, .075, ALLOY)
	for i in 6:
		var cx := centre + span * (i * .19 - .475)
		_box(b, cx, 6.54, WALL + 1.38, .065, 1., .065, ALLOY)
		if i < 3:
			var carrier:=Transform3D(_axes,_place(cx,6.075,WALL))
			preload("res://scripts/vesper/cold_equipment.gd").install(b,carrier.scaled_local(Vector3(.8,.855,.913)),false)

func _case_for(page: int) -> int:
	if page in [0,3,4,5,12,16,17,21,24,27,29]: return Stock.OPTICS
	if page in [6,10,13,19,26,31]: return Stock.FLORIST
	if page in [2,7,11,22]: return Stock.DRINKS
	return Stock.CHINA if page % 2 == 0 else Stock.GIFT

func _poster(b, x: float, y: float, z: float, width: float, id: int, paper := false, light:=Color.WHITE) -> void:
	_box(b, x, y, z, width, width * .5, .014 if paper else .16,
		Color(light, ((76.5 if paper else 64.5) + id) / 128.), _sign)

func _machine(b, x: float, tint: Color, page: int, z := WALL) -> void:
	_stock.mount(Stock.VEND,Transform3D(_axes,_place(x,0.,z)))
	_box(b,x,1.21,z+.466,1.46,2.18,.612,INK)
	_poster(b,x,1.758,z+.945,1.17,[4,5,8][page%3])
	_box(b,x,.449,z+.868,1.34,.48,.192,INK)
	_box(b,x,.667,z+.991,.849,.018,.053,tint,b.glow)
	_box(b,x,2.218,z+.635,1.493,.16,.948,STEEL)
	_solid(b, x, 1.23, z + .57, 1.46, 2.23, 1.02)

func _counter(b, x: float, width: float, h: float, reach: float, page: int) -> void:
	# A waist-high counter, suspended lanterns and split fabric valance.
	var wood := Color("923e21") if page % 2 == 0 else Color("164a57")
	var w := width - 3.4
	var centre := x + 1.18
	var canopy:=Transform3D(_axes,_place(centre,h,WALL+reach))
	var cloth:=Stock.CANVAS_BLUE if page%2 else Stock.CANVAS
	_stock.mount(cloth,canopy.scaled_local(Vector3(w/7.,1.,1.+.1*(page%4))))
	_box(b, centre, .72, WALL + .57, w, 1.2, .83, Color(wood, .92), _window)
	# The steel shader takes the equipment layout in R, in the same order
	# as the back-wall menu. Seat all three assemblies on its upper face.
	var station := .5 if page in [20,30] else (1. if page in [15,23,28] else 0.)
	var top := 1.34 + .097 * .5
	_box(b, centre, 1.34, WALL + .65, w + .16, .097, 1.02, Color(station,0.,0.,.807),_window)
	_box(b, centre, .21, WALL + .99, w, .18, .1, STEEL)
	_box(b, centre, 1.26, WALL + 1., w - .16, .032, .035, GOLD, b.glow)
	_solid(b, centre, .76, WALL + .63, w + .16, 1.28, 1.04)
	_solid(b, centre, h - .41, WALL + reach * .5, w, 1.01, reach)
	# Avoid duplicating the menu already mounted on the back wall.
	for s: float in [-1.,1.]:
		_box(b, centre+s*w*.26, .64, WALL+1., .036, .89, .041, STEEL)
		_box(b, centre+s*w*.26, .65, WALL+1.022, .018, .74, .011, ALLOY)
	_stock.mount(Stock.TILL, Transform3D(_axes, _place(centre,top,WALL+.63)).scaled_local(Vector3(minf(1.,w*.124),1.,1.)))
	var left := Stock.BROILER
	var right := Stock.NOODLES
	if station == .5:
		left = Stock.COFFEE
		right = Stock.BREAD
	elif station == 1.:
		left = Stock.TAPS
		right = Stock.SPIRITS
	var gap := w * .25 + .51
	_stock.mount(left, Transform3D(_axes, _place(centre-gap,top,WALL+.622)).scaled_local(Vector3.ONE*.92))
	_stock.mount(right, Transform3D(_axes, _place(centre+gap,top,WALL+.622)))
	_stock.mount(Stock.HOOD if left==Stock.BROILER else Stock.RACK,
		Transform3D(_axes, _place(centre-gap,2.415,WALL+.156)))
	# A rounded nosing carries the working surface past the kick panels.
	_stock.mount(Stock.FASCIA, Transform3D(_axes, _place(centre,1.34,WALL+1.16)).scaled_local(Vector3(w/7.,1.,1.)))
	if b.ground:
		# A negative profile stores the full width of the kick rail.
		b.ground.runoff(Transform3D(_axes,_place(centre,.12,WALL+1.04)),Vector2(.5*w,.01),-w)
	# The hatch extends 523 mm left of its mount. Keep the hinge
	# 20 mm off the 130 mm upright even in the narrow eight-bay row.
	var hatch_x:=maxf(centre-gap,centre-.4*w+.065+.523+.02)
	_stock.mount(Stock.SERVICE, Transform3D(_axes, _place(hatch_x,.69,WALL+.996)))
	# Keep terraced deliveries tight to the kick panel, clear of the public bay.
	if page not in [15,20]:
		var dx := centre+w*.17
		var stack := 1+page%3
		for j in stack:
			var pose := Transform3D(_axes*Basis(Vector3.UP,1.46+.052*j),_place(dx,.121+j*.303,WALL+1.31))
			_stock.mount(Stock.CRATE,pose.scaled_local(Vector3.ONE*1.16))
		_solid(b,dx,.12+.15*stack,WALL+1.31,.46,.30*stack,.33)
	for t: float in [-.4, .4]:
		var u := centre + t * w
		_box(b, u, .76, WALL + 1.02, .13, 1.02, .09, STEEL)
		_stock.mount(Stock.LANTERN, Transform3D(_axes, _place(u,h-.67,WALL+.029+reach)))
	_box(b, centre, 1.665, WALL + .63, 1.16, .325, .19, INK)
	_box(b, centre, 1.665, WALL + .74, 1.12, .288, .056, Color(GOLD, (page + .5) / 128.), _sign)

func _rail(b, x: float, tint: Color, repair: int) -> void:
	# The rail terminates before the crossing, on the lamp side of the path.
	_stock.mount(Stock.GUARD, Transform3D(_axes,_place(x,.12,CURB)),tint)
	var rail := MeshInstance3D.new()
	rail.mesh = Guardrail.stock(repair)
	rail.material_override = Guardrail.finish
	rail.transform = Transform3D(_axes,_place(x,0.,CURB))
	rail.visibility_range_end = 139.
	b.root.add_child(rail)
	for dx: float in [-3.1, 0., 3.1]:
		_box(b, x + dx, .625, CURB, .13, 1.01, .13, STEEL)
		_box(b, x + dx, .94, CURB, .145, .05, .145, tint, b.glow)
	_solid(b, x, .65, CURB, 6.4, 1.1, .15)

func _service(b, start: float, key: int, inks: Array, first_print: int,alley_lines:Dictionary) -> void:
	var tint: Color = inks[(key >> 11) % 4]
	var x := start + 7.5 + key % 23
	_box(b, x, 2.15, -4.93, 5.8, 4.1, .15, Color(STEEL, 1.), _window)
	_stock.mount(Stock.SHUTTER,Transform3D(_axes,_place(x,.12,-4.855)))
	_box(b, x, 4.26, -4.45, 6.1, .17, 1.2, STEEL)
	_box(b, x, 4.12, -4.43, 3.8, .09, .19, tint, b.glow)
	_box(b, x + 3.4, 4.4, -4.8, .28, 8.78, .35, ALLOY)
	_box(b, start + Plan.LOT * .25, 5.84, -4.78, Plan.LOT * .5, .45, .45, STEEL)
	_box(b, start + Plan.LOT * .25, 6.34, -4.77, Plan.LOT * .5, .18, .3, ALLOY)
	_solid(b, x + 3.4, 4.4, -4.8, .28, 8.78, .35)
	var rack := start + Plan.LOT * .5 - 6. if x < start + Plan.LOT * .25 else start + 6.
	# Batched cores cast shadows beyond the close-up fittings. Keep the
	# light inside the sleeve so the block's diffuser catalogue sees it.
	_box(b, rack, 1.33, -4.824, 4.971, 2.401, .351, STEEL)
	_solid(b, rack, 1.32, -4.83, 5., 2.62, .38)
	var lead := first_print*5 % 12
	preload("res://scripts/vesper/alley_notices.gd").install(b,Transform3D(_axes,_place(rack,0.,-5.)),lead,tint)
	_box(b, rack, 2.637, -4.737, 4.927, .077, .309, INK)
	_box(b, rack, 2.58, -4.472, 3.552, .051, .078, tint, b.glow)
	for dx: float in [-3.6, 3.6]:
		_box(b, rack + dx, 2.92, -4.71, .143, 5.83, .143, ALLOY)
		_solid(b, rack + dx, 2.92, -4.71, .24, 5.83, .28)
		_box(b, rack + dx, .596, -4.22, .187, 1.065, .187, INK)
		_solid(b, rack + dx, .61, -4.22, .29, 1.22, .29)
	# A short service bay fits in the gap between the posters and the
	# loading shutter. Keep both sides of the through lane unobstructed.
	var service := (rack + x) * .5
	if key % 3 == 0:
		_machine(b, service, tint, (key >> 9) % 32, -5.)
	else:
		ServiceBay.install(b,Transform3D(_axes,_place(service,.12,-4.53)),key)
	for hand:float in [-1.,1.]:
		var carrier:=Transform3D(_axes,_place(service+.73*hand,3.235,-5.))
		preload("res://scripts/vesper/cold_equipment.gd").install(b,carrier.scaled_local(Vector3(hand,1.,1.)),true)
	_box(b,service,3.245,-4.02,2.97,.086,.102,STEEL)
	_box(b, service, 3.17, -4.02, 2.06, .067, .078, tint, b.glow)
	# Retain the actual fixtures in local metres, including the opposite
	# row. Looking down the alley can put a source off screen.
	var lamps:Image=b.root.get_meta("yard_lights")
	var slot:=4*roundi(_yaw*2./PI)+floori((start+WALL)/(Plan.LOT*.5))
	lamps.set_pixel(slot,0,Color(x,rack,service,1.))
	lamps.set_pixel(slot,1,tint.srgb_to_linear())
	var service_x:=x+(5.45 if x>rack else -5.45)
	var service_hue:=Color("ffae58") if (key>>3)%3 else Color("65efff")
	lamps.set_pixel(slot,2,Color(service_hue.srgb_to_linear(),service_x))
	var hand:=1. if x>rack else -1.
	var run:=start+Plan.LOT*.5-service_x if hand>0. else service_x-start
	Manifold.install(b,Transform3D(_axes,_place(service_x,0.,-5.)),service_hue,key,hand,run)
	var variant:=key%4
	if not alley_lines.has(variant):alley_lines[variant]=[]
	alley_lines[variant].append(Transform3D(_axes,_place(x,0.,0.)))

func _lamp(b, x: float, lamp: Color) -> void:
	_stock.mount(Stock.STANDARD, Transform3D(_axes,_place(x,.12,CURB)),lamp)
	# The distant core remains inside the tapered casting and lens.
	_box(b, x, .35, CURB, .271, .46, .271, STEEL)
	_box(b, x, .74, CURB, .189, .36, .189, STEEL)
	_box(b, x, 3.56, CURB, .113, 6.67, .113, ALLOY)
	_box(b, x, .94, CURB, .257, .052, .257, lamp, b.glow)
	b.beam(_place(x, 5.89, CURB), _place(x, 7.08, CURB + 1.2), .155, .155, STEEL)
	_box(b, x, 7.08, CURB + 1.98, .44, .18, 1.79, INK)
	_box(b, x, 6.97, CURB + 2.03, .38, .056, 1.64, lamp, b.glow)
	_solid(b, x, 3.5, CURB, .38, 7., .38)
