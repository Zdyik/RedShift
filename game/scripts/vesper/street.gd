extends RefCounted
## Street furniture and shops around the four podiums. Each local +Z points
## out of a window, so the same fittings can turn all four corners.

const Plan = preload("res://scripts/vesper/plan.gd")
const Access = preload("res://scripts/vesper/access.gd")
const Stock = preload("res://scripts/vesper/street_stock.gd")
const ServiceBay = preload("res://scripts/vesper/service_bay.gd")
const Guardrail = preload("res://scripts/vesper/guardrail.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
# Each row lists the two lots from left to right when looking at the frontage.
const CORNERS := [[2, 3], [3, 1], [1, 0], [0, 2]]
const WALL := Plan.MID - 14.
const CURB := Plan.MID - 9.
const PORTAL := 8.
const WING := (Plan.LOT - PORTAL) * .5
const Type = preload("res://scripts/vesper/typecase.gd")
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
	board.set_shader_parameter("paper_prints", preload("res://assets/vesper/adverts/paper.png"))
	board.set_shader_parameter("posters", preload("res://assets/ui/prints/campaign.png"))
	board.set_shader_parameter("weathering", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	board.set_shader_parameter("scuffs", preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	board.set_shader_parameter("grain", preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	board.set_shader_parameter("pulp", preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
	board.set_shader_parameter("sorts",Type.sorts())
	glass.shader = preload("res://shaders/vesper/shop_window.gdshader")
	glass.set_shader_parameter("patina", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	glass.set_shader_parameter("promos", preload("res://assets/ui/prints/campaign.png"))
	glass.set_shader_parameter("cabinets", preload("res://assets/finishes/cabinets.png"))
	glass.set_shader_parameter("service", preload("res://assets/finishes/windows.png"))
	glass.set_shader_parameter("roller_stock",preload("res://assets/patina/vesper_2.png"))
	glass.set_shader_parameter("timber", preload("res://assets/surfaces/wood_table_001_nor_gl_1k.jpg"))
	glass.set_shader_parameter("linen", preload("res://assets/surfaces/rough_linen_diff_1k.jpg"))
	glass.set_shader_parameter("scoring", preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	glass.set_shader_parameter("cabinet", preload("res://assets/surfaces/wood_cabinet_worn_long_diff_1k.jpg"))
	glass.set_shader_parameter("grain_normal", preload("res://assets/surfaces/wood_cabinet_worn_long_nor_gl_1k.jpg"))
	glass.set_shader_parameter("oxide", preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))

func build(batch, cell: Vector2i, district: int, lod: int, first_side := 0, count := 4) -> void:
	if lod > 1: return
	if lod == 0:
		if first_side == 0:
			_stock = Stock.new()
			_stock.setup(_cache)
			batch.root.add_child(_stock)
		else:
			_stock = batch.root.get_node("StreetDisplays")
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
				_service(batch, x, key, inks, issue+half*6)
				_service(batch, x + Plan.LOT * .5, hash(Vector2i(key, 73)), inks, issue+half*6+3)
		if lod == 0:
			for x: float in Plan.LAMPS:
				_lamp(batch, x, GOLD if district == 1 or district == 5 else PALE)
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
			_signal(batch, side % 2 == 0)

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
	# Ribbed crown, district emblem and folded edge around the weather hood.
	_box(b, x, 6.86, WALL + .12, 7.23, 3.98, .22, surface, _window)
	_box(b, x, 8.63, WALL + .27, 7.23, .16, .33, ALLOY)
	for j in 3:
		for side: float in [-1., 1.]:
			var y := 5.91 + j * .47
			b.beam(_place(x + side * 1.22, y + .57, WALL + .28), _place(x, y, WALL + .28),
				.089, .13, tint if j != 2 else PALE, b.glow)
	_box(b, x, cap + .27, WALL + 1.11, 7.36, .30, 2.18, STEEL)
	_solid(b, x, cap + .26, WALL + 1.11, 7.36, .31, 2.18)
	_box(b, x, cap + .22, WALL + 2.21, 7.34, .084, .044, tint, b.glow)
	_box(b, x, 4.37, WALL + 1.91, 7.28, 1.13, .58, Color(INK, 91.5 / 128.), _sign)
	_box(b, x + 2.43, 4.37, WALL + 2.219, 1.95, .79, .035, Color(Color("143d3b"), 93.5 / 128.), _sign)
	_box(b, x + 1.58, 4.37, WALL + 2.25, .044, .60, .028, mint, b.glow)
	Type.raised(b.root,title.to_upper(),Type.house(district),_place(x-1.03,4.37,WALL+2.20),
		_yaw,Vector2(4.31,.562),.036,PALE,.53,true,110.)
	# Retain the exact two three-digit coordinates even on renderers with
	# quantised instance colours. The address belongs to the enamel itself.
	var sign := Kit.mi(b.root,b.cube,_sign,_place(x+2.73,2.16,WALL+.291),
			Vector3(0,rad_to_deg(_yaw),0),Vector3(1.59,.54,.1))
	sign.set_instance_shader_parameter("address",Vector3(int(number.left(3)),int(number.substr(4,3)),"ABCD".find(number.right(1))))
	_box(b, x + 2.37, 1.38, WALL + .323, .42, .71, .18, STEEL)
	_box(b, x + 2.37, 1.38, WALL + .425, .359, .65, .034, INK)
	_box(b, x + 2.37, 1.53, WALL + .45, .298, .243, .026, Color(tint, 92.5 / 128.), _sign)
	_box(b, x + 2.37, 1.279, WALL + .456, .218, .073, .037, STEEL)
	_box(b, x + 2.37, 1.279, WALL + .479, .178, .027, .016, INK)
	_box(b, x + 2.37, 1.17, WALL + .45, .275, .035, .019, mint, b.glow)
	_box(b, x - 2.73, 1.86, WALL + .283, 1.13, 1.48, .081, Color(mint, 90.5 / 128.), _sign)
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

func _arcade(b, start: float, length: float, key: int, inks: Array, district: int, lod: int, public_lot: bool, cell: Vector2i, side_index: int, first_slot: int) -> void:
	var count := 3 if length == WING else 6 + key % 3
	var width := (length - 1.) / count
	var corner := 0 if start < 0 else count - 1
	var centre_blade := -100.
	for i in count:
		var code := hash(Vector2i(key, i))
		var page := tenant(cell,side_index,first_slot+i)
		var tint: Color = inks[(code >> 5) % 4]
		var eatery := page in FOOD
		if eatery: tint = GOLD if page % 2 else Color("ff5523")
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
		var shuttered := code % 9 == 0 or (district == 1 and code % 4 == 1)
		var reach := 1.15 + ((code >> 9) % 4) * .38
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
		if shuttered: continue
		_box(b, x, h + .13 + sign_width * .125, WALL - .29 + reach, sign_width, sign_width * .25,
			.56, Color(tint, (page + .5) / 128.), _sign)
		_box(b, x, h - .246, WALL + reach, width - .36, .034, .035, tint.darkened(.17), b.glow)
		# Keep both stamped fittings anchored to the same bay as their lights.
		# Only the last glass return needs a freestanding end channel.
		var hood := Transform3D(_axes,_place(x,h,WALL))
		_stock.mount(Stock.SOFFIT,hood.scaled_local(Vector3(width/10.,1.,reach*.5)))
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
				_poster(b, x + 2.99, 1.88, WALL + .27, 2.96, POSTERS[page])
				_stock.mount(Stock.LIGHTBOX,Transform3D(_axes,_place(x+2.99,1.88,WALL+.27)))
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
			_box(b, cx, 6.62, WALL + .46, 1.22, 1., .84, Color(ALLOY, .97), _window)

func _case_for(page: int) -> int:
	if page in [0,3,4,5,12,16,17,21,24,27,29]: return Stock.OPTICS
	if page in [6,10,13,19,26,31]: return Stock.FLORIST
	if page in [2,7,11,22]: return Stock.DRINKS
	return Stock.CHINA if page % 2 == 0 else Stock.GIFT

func _poster(b, x: float, y: float, z: float, width: float, id: int, paper := false, light:=Color.WHITE) -> void:
	_box(b, x, y, z, width, width * .5, .014 if paper else .16,
		Color(light, ((76.5 if paper else 64.5) + id) / 128.), _sign)

func _machine(b, x: float, tint: Color, page: int, z := WALL) -> void:
	_stock.mount(Stock.VEND, Transform3D(_axes,_place(x,.786,z+1.009)))
	_box(b, x, 1.21, z + .56, 1.46, 2.18, .8, INK)
	_box(b, x, 1.4, z + .97, 1.33, 1.38, .035, Color(tint, .86), _window)
	_poster(b, x, 1.74, z + 1.02, 1.15, [4,5,8][page % 3])
	_box(b, x, .62, z + 1., .93, .17, .12, STEEL)
	_box(b, x, .66, z + 1.07, .79, .046, .03, tint, b.glow)
	_box(b, x, 2.24, z + .7, 1.5, .12, .92, STEEL)
	_solid(b, x, 1.23, z + .57, 1.46, 2.23, 1.02)

func _counter(b, x: float, width: float, h: float, reach: float, page: int) -> void:
	# A waist-high counter, suspended lanterns and split fabric valance.
	var wood := Color("923e21") if page % 2 == 0 else Color("164a57")
	var w := width - 3.4
	var centre := x + 1.18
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
	_stock.mount(Stock.SERVICE, Transform3D(_axes, _place(centre-gap,.69,WALL+.996)))
	# Keep terraced deliveries tight to the kick panel, clear of the public bay.
	if page not in [15,20]:
		var dx := centre+w*.17
		var stack := 1+page%3
		for j in stack:
			var pose := Transform3D(_axes*Basis(Vector3.UP,1.46+.052*j),_place(dx,.121+j*.303,WALL+1.31))
			_stock.mount(Stock.CRATE,pose.scaled_local(Vector3.ONE*1.16))
		_solid(b,dx,.12+.15*stack,WALL+1.31,.46,.30*stack,.33)
	for j in 6:
		var u := centre + (j - 2.5) * w / 6.
		# Individually cut strips of cloth. Hems do not end on a ruler.
		var drop := .726 + .03*sin(7.*page+1.79*j)
		_box(b, u, h - .145 - drop*.5, WALL - .30 + reach, w * .156, drop, .024, Color(wood,.84), _window)
	for t: float in [-.4, .4]:
		var u := centre + t * w
		_box(b, u, .76, WALL + 1.02, .13, 1.02, .09, STEEL)
		_box(b, u, h - .445, WALL + .029 + reach, .037, .69, .037, INK)
		_box(b, u, h - .67, WALL + .029 + reach, .192, .39, .192, Color(RED, 89. / 128.), _sign)
		_stock.mount(Stock.LANTERN, Transform3D(_axes, _place(u,h-.67,WALL+.029+reach)))
	_box(b, centre, 1.665, WALL + .63, 1.16, .325, .19, INK)
	_box(b, centre, 1.665, WALL + .74, 1.12, .288, .056, Color(GOLD, (page + .5) / 128.), _sign)

func _rail(b, x: float, tint: Color, repair: int) -> void:
	# The rail terminates before the crossing, on the lamp side of the path.
	_stock.mount(Stock.GUARD, Transform3D(_axes,_place(x,.12,CURB)))
	var rail := MeshInstance3D.new()
	rail.mesh = Guardrail.stock(repair)
	rail.material_override = Avenue.finish
	rail.transform = Transform3D(_axes,_place(x,0.,CURB))
	rail.visibility_range_end = 139.
	b.root.add_child(rail)
	for dx: float in [-3.1, 0., 3.1]:
		_box(b, x + dx, .625, CURB, .13, 1.01, .13, STEEL)
		_box(b, x + dx, .94, CURB, .145, .062, .145, tint, b.glow)
	_solid(b, x, .65, CURB, 6.4, 1.1, .15)

func _service(b, start: float, key: int, inks: Array, first_print: int) -> void:
	var tint: Color = inks[(key >> 11) % 4]
	var x := start + 7.5 + key % 23
	_box(b, x, 2.15, -4.93, 5.8, 4.1, .15, Color(STEEL, 1.), _window)
	_box(b, x, 4.26, -4.45, 6.1, .17, 1.2, STEEL)
	_box(b, x, 4.12, -4.43, 3.8, .09, .19, tint, b.glow)
	_box(b, x + 3.4, 4.4, -4.8, .28, 8.78, .35, ALLOY)
	_box(b, start + Plan.LOT * .25, 5.84, -4.78, Plan.LOT * .5, .45, .45, STEEL)
	_box(b, start + Plan.LOT * .25, 6.34, -4.77, Plan.LOT * .5, .18, .3, ALLOY)
	_solid(b, x + 3.4, 4.4, -4.8, .28, 8.78, .35)
	var rack := start + Plan.LOT * .5 - 6. if x < start + Plan.LOT * .25 else start + 6.
	_box(b, rack, 1.32, -4.83, 5., 2.62, .38, STEEL)
	_solid(b, rack, 1.32, -4.83, 5., 2.62, .38)
	var lead := first_print*5 % 12
	var stride := 5
	_poster(b, rack, 1.68, -4.63, 2.8, lead, true, tint)
	_poster(b, rack - 1.78, 1.24, -4.61, 1.16, (lead+stride)%12, true, tint)
	_poster(b, rack + 1.43, .88, -4.59, 1.32, (lead+2*stride)%12, true, tint)
	_box(b, rack, 2.67, -4.54, 4.92, .11, .52, INK)
	_box(b, rack, 2.58, -4.48, 3.6, .061, .13, tint, b.glow)
	for dx: float in [-3.6, 3.6]:
		_box(b, rack + dx, 2.92, -4.71, .24, 5.83, .28, ALLOY)
		_solid(b, rack + dx, 2.92, -4.71, .24, 5.83, .28)
		for height: float in [.27,1.38,2.51]:
			_box(b,rack+dx,height,-4.71,.288,.104,.327,INK)
			_box(b,rack+dx,height+.012,-4.71,.302,.049,.341,STEEL)
		_box(b, rack + dx, .61, -4.22, .29, 1.22, .29, INK)
		_box(b, rack + dx, 1.01, -4.22, .31, .09, .31, GOLD, b.glow)
		_solid(b, rack + dx, .61, -4.22, .29, 1.22, .29)
	# A short service bay fits in the gap between the posters and the
	# loading shutter. Keep both sides of the through lane unobstructed.
	var service := (rack + x) * .5
	if key % 3 == 0:
		_machine(b, service, tint, (key >> 9) % 32, -5.)
	else:
		ServiceBay.install(b,Transform3D(_axes,_place(service,.12,-4.53)),key)
	for dx: float in [-.73, .73]:
		_box(b, service + dx, 3.93, -4.52, 1.38, 1.16, .91, Color(ALLOY, .97), _window)
	_box(b, service, 3.28, -4.47, 3.05, .11, 1.1, STEEL)
	_box(b, service, 3.17, -4.02, 2.06, .067, .078, tint, b.glow)
	# One sagging service cable from each loading bay to the opposite wall.
	var last := _place(x, 7.88, -5.)
	for j in 6:
		var t := (j + 1) / 6.
		var tip := _place(x + 2.4 * t, 7.88 - 9. * t * (1. - t), t * 10. - 5.)
		b.beam(last, tip, .052, .052, INK)
		if key % 4 == 0 and j < 5:
			b.box(tip - Vector3.UP * .18, Vector3(.18, .35, .18), tint, b.glow)
		last = tip

func _lamp(b, x: float, lamp: Color) -> void:
	_stock.mount(Stock.STANDARD, Transform3D(_axes,_place(x,.12,CURB)))
	_box(b, x, .57, CURB, .38, .92, .36, STEEL)
	_box(b, x, 3.56, CURB, .145, 6.67, .145, ALLOY)
	_box(b, x, .94, CURB, .39, .07, .37, lamp, b.glow)
	b.beam(_place(x, 5.89, CURB), _place(x, 7.08, CURB + 1.2), .155, .155, STEEL)
	_box(b, x, 7.08, CURB + 1.98, .44, .18, 1.79, INK)
	_box(b, x, 6.97, CURB + 2.03, .38, .056, 1.64, lamp, b.glow)
	_solid(b, x, 3.5, CURB, .38, 7., .38)

func _signal(b, stop: bool) -> void:
	_box(b, CURB, 2.79, CURB, .22, 5.42, .22, STEEL)
	_box(b, CURB + 3.22, 5.39, CURB, 6.58, .17, .18, STEEL)
	_box(b, CURB + 6., 5.36, CURB + .17, 1.37, .54, .29, INK)
	_box(b, CURB + 6., 5.69, CURB + .35, 1.53, .13, .55, STEEL)
	for i in 3:
		var active := i == (0 if stop else 2)
		var ink := RED if stop else Color("59ff9c")
		_box(b, CURB + 5.54 + .46 * i, 5.36, CURB + .34, .32, .29, .05, ink if active else STEEL, b.glow if active else null)
	_solid(b, CURB, 2.79, CURB, .22, 5.42, .22)
