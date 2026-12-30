extends RefCounted
## A district sets the mix of tenants, rooflines and lamps. Each lot keeps
## the same silhouette, floor count and windows as the player moves past it.

const FACADE := preload("res://shaders/vesper/tower.gdshader")
const Plan := preload("res://scripts/vesper/plan.gd")
const Access := preload("res://scripts/vesper/access.gd")
const LAMPS := [
	[Color("46ebff"), Color("ff493d"), Color("ffd59c")],
	[Color("ff7720"), Color("ffc846"), Color("a0e8ed")],
	[Color("c7eaff"), Color("538fff"), Color("7df7f1")],
	[Color("ff397e"), Color("ad71ff"), Color("42e0ff")],
	[Color("56ffa7"), Color("ffe879"), Color("77ffef")],
	[Color("ffae45"), Color("ffe68d"), Color("ff5944")],
]
# 0 = exchange, 1 = refinery, 2 = offices, 3 = paired hotel, 4 = housing, 5 = terraces.
const FLOORS := [Vector2i(18,75), Vector2i(8,24), Vector2i(36,112), Vector2i(18,66), Vector2i(13,48), Vector2i(7,21)]
const IRON := Color("292e39")
const ALLOY := Color("5d626a")
const COPPER := Color("875139")
const CERAMIC := Color("939699")
const BRASS := Color("c99354")
const JADE := Color("346151")
const FERN := Color("479957")
const SHELL := 0
const LIGHT := 7
const GRATE := 8
const BEACON := 9
const BLADE := 10
const SLOPE := 22
const TAPER := 23
const FIN := 24
const VERDURE := 25
const CLERESTORY := 26
const CHILLER := 27
const PODIUM := Plan.LOT - .8
# Base exposure of each district. The rest comes from the repair cycle
# of the individual lot, independent of which side is facing the camera.
const EXPOSURE := [.32,.58,.08,.24,.41,.52]
const ROUND := 1
const ANGLED := 2
const LINKED := 3
const TURNING := 4
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

# A single source of truth for elevator stops and the envelope at all LODs.
# The inclined crown has eight cut floors above its last full-height room.
class Plot:
	var kind: int
	var lamp: Color
	var shape := 0
	var deck: float
	var stories: int
	var width: float
	var depth: float
	var side: Vector3
	var signboard := -1

	func levels() -> int:
		return 1 + roundi((deck - 9.) / 4.) + stories - (8 if shape == ANGLED else 0)

var _surface := ShaderMaterial.new()
var _foliage := ShaderMaterial.new()
const RoofBed = preload("res://scripts/vesper/rain_bed.gd")
const Forge = preload("res://scripts/relay_forge.gd")
var _cutting: ArrayMesh
var _leaves: ShaderMaterial
var _crowns := preload("res://scripts/vesper/tower_crown.gd").new()
var _weathering := 0.

func _init() -> void:
	_surface.shader = FACADE
	_foliage.shader = preload("res://shaders/vesper/sky_garden.gdshader")
	_foliage.set_shader_parameter("tufts",preload("res://worlds/jing/trees/bough_atlas.res"))
	_foliage.set_shader_parameter("mulch",preload("res://worlds/jing/materials/forest/forrest_ground_01_diff_2k.jpg"))
	_foliage.set_shader_parameter("herbarium",preload("res://assets/patina/vesper_3.png"))
	preload("res://scripts/vesper/avenue.gd").bind_plinth(_surface)
	_surface.set_shader_parameter("signs", preload("res://assets/vesper/adverts/blades.png"))
	_surface.set_shader_parameter("elevations",preload("res://assets/finishes/windows.png"))
	_surface.set_shader_parameter("compressors",preload("res://assets/patina/vesper_0.png"))
	_surface.set_shader_parameter("workshops",preload("res://assets/patina/vesper_1.png"))
	_surface.set_shader_parameter("wash",preload("res://assets/finishes/vesper_1.png"))
	_surface.set_shader_parameter("scuffs", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	_surface.set_shader_parameter("rusty_metal_sheet_d", preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	_surface.set_shader_parameter("rusty_metal_sheet_n", preload("res://assets/surfaces/rusty_metal_sheet_nor_gl_1k.jpg"))
	_surface.set_shader_parameter("rusty_metal_sheet_r", preload("res://assets/surfaces/rusty_metal_sheet_rough_1k.jpg"))
	_surface.set_shader_parameter("cast_d", preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	_surface.set_shader_parameter("cast_n", preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	_surface.set_shader_parameter("cast_r", preload("res://assets/surfaces/concrete_rough_1k.jpg"))

# The box mesh is shared by everything from a whole tower to a conduit.
# The integer part selects the finish. Leave the fraction below 3/8 so
# rounding to the nearest finish survives even an 8-bit colour stream.
func _ink(color: Color, finish: int) -> Color:
	return Color(color, (finish + _weathering * .375) / 32.0)

func _part(batch, at: Vector3, width: float, lo: float, hi: float, depth: float,
		color: Color, finish := SHELL) -> void:
	batch.box(at + Vector3.UP * ((lo + hi) * .5), Vector3(width, hi - lo, depth),
			_ink(color, finish), _foliage if finish==VERDURE else _surface)

# A single 4.16 m nursery module shared across the elevated planters.
# Tag the twigs separately so the folded leaves only flex at their tips.
static func _cuttings() -> ArrayMesh:
	var f := Forge.new()
	var bed := RoofBed.new()
	var rng := bed.rng
	rng.seed = 73021
	for i in 10:
		var stem := Vector3((i-4.5)*.407,-.028,rng.randf_range(-.146,.146))
		var height := rng.randf_range(.42,.97)
		var fork := stem+Vector3(rng.randf_range(-.105,.105),height*.42,.04*sin(i))
		f.paint(Color("836945"))
		f.pivot = Vector2(RoofBed.WOOD,0.)
		f.rod(stem,fork,.022,.012,5,false)
		for k in 4:
			var ray := X.rotated(Y,(i+k)*RoofBed.STEP)
			var joint := stem.lerp(fork,.57+.14*k)
			var tip := fork+ray*(.238-.031*k)+Y*height*(.17+.11*k)
			f.paint(Color("927843"))
			f.pivot = Vector2(RoofBed.WOOD,0.)
			f.rod(joint,tip,.011,.0037,4,false)
			f.pivot = Vector2.INF
			for j in 8:
				var axis := ray.rotated(Y,j*RoofBed.STEP+k*.39)
				var length_m := rng.randf_range(.122,.252)
				var reach := (axis+Y*rng.randf_range(-.39,.67))*length_m
				var start := joint.lerp(tip,.19+.115*j)
				var tint := Color("a5d9bd").lerp(Color("fff190"),rng.randf()).darkened(.24-.034*j)
				RoofBed._lamina(f,start,reach,.052,length_m*.36,tint,RoofBed.LEAF,i+j+k,2,sin(j*1.3))
		for k in 3:
			var p := stem+Vector3(.131*(k-1),.019,rng.randf_range(-.11,.11))
			bed._sedge(f,p,rng.randf_range(.14,.33),true)
			bed._rock(f,p,rng.randf_range(.028,.057))
		for j in 4:
			var axis := X.rotated(Y,j*RoofBed.STEP+i)
			RoofBed._lamina(f,stem+Y*.02,axis*.32+Y*.14,.16,.114,Color("e0f7cd"),RoofBed.FERN,i+j,3,.4)
	return f.mesh()

func _plant_rails(batch) -> void:
	if not batch.buffers.has(_foliage): return
	# Read the same transforms as the facade batch. The much wider, solid
	# terraces retain their own facade planting rather than filling roofs.
	var rows: PackedFloat32Array = batch.buffers[_foliage]
	var poses := []
	var light := []
	for i in range(0,rows.size(),16):
		var span := maxf(rows[i],rows[i+10])
		var depth := minf(rows[i],rows[i+10])
		if depth<=0. or depth>2.: continue
		var base := Vector3(rows[i+3],rows[i+7]+.131-rows[i+5]*.5,rows[i+11])
		var axis := X if rows[i]>rows[i+10] else Z
		var count := maxi(1,roundi(span/RoofBed.WIDTH))
		var step := span/count
		for j in count:
			var at := base+axis*((j+.5)*step-span*.5)
			var factor := fposmod(at.x*.544+at.z*.33+at.y*.458,1.)
			var along := axis if factor>.5 else -axis
			var axes := Basis(along,Y,along.cross(Y))
			var size := Vector3(step/RoofBed.WIDTH,(rows[i+5]-.08)*(.91+.13*factor),depth*1.13)
			poses.append(Transform3D(axes.scaled_local(size),at))
			light.append(Color(factor,.68,1.-factor,0. if j%2 else 1.))
	if poses.is_empty(): return
	if not _cutting:
		_cutting = _cuttings()
		_leaves = RoofBed.finish()
	Forge.many(batch.root,"Roof shrubs",_cutting,_leaves,poses,light,65.,false,.18,40.)

func _design(cell: Vector2i, district: int, corner: int) -> Plot:
	var random := RandomNumberGenerator.new()
	random.seed = hash(Vector3i(cell.x,117+corner,cell.y))
	var p := Plot.new()
	p.kind = district if random.randf() < .68 else random.randi_range(0,5)
	p.lamp = LAMPS[district][random.randi_range(0,2)]
	p.deck = 29. + 4. * random.randi_range(0,4)
	p.stories = random.randi_range(FLOORS[p.kind].x,FLOORS[p.kind].y)
	if random.randf() < .06 and p.kind in [0,2,3]: p.stories += 55
	p.width = random.randf_range(61.,69.)
	p.depth = random.randf_range(55.,68.)
	p.side = (Vector3.RIGHT if corner & 1 else Vector3.LEFT) if random.randf() < .5 else (
			Vector3.BACK if corner & 2 else Vector3.FORWARD)
	if random.randf() < (.72 if district in [0,3] else .31):
		# Keep the original draw so the lamp, rooms and maintenance decks
		# remain identical. Across a street the opposing bank always changes.
		random.randi_range(0,11)
		var bank := posmod(cell.x+2*cell.y,3)
		p.signboard = 4*bank + posmod(corner+hash(cell),4)
	# Small bin-to-bin variation in the phosphor also seeds different
	# tenants on otherwise identical storeys of two adjacent buildings.
	p.lamp = p.lamp.darkened(random.randf_range(.0,.079))
	var profile := posmod(hash(Vector3i(cell.y,cell.x,corner)),10)
	# Special silhouettes framing the arrival square.
	if cell == Vector2i.ZERO and corner == 0: profile = 0
	if cell == Vector2i(-1,-1) and corner == 3: profile = 2
	if cell == Vector2i(1,-1) and corner == 0:
		profile = 1
		p.stories = 58
	if profile < 2 and (p.kind in [0,2,3] or district == 0):
		p.shape = ROUND
		p.stories = maxi(10,p.stories)
	elif profile < 4 and (p.kind in [0,2] or district == 0):
		p.shape = ANGLED
		p.stories = maxi(23,p.stories)
	return p

func levels(cell: Vector2i, corner: int) -> int:
	if corner < 0 or corner > 3 or not Plan.valid(cell) or Plan.square(cell): return 0
	return _design(cell,Plan.district(cell),corner).levels()

func build(batch, cell: Vector2i, district: int, lod: int, public_batch = null) -> void:
	# The north elevation of each station square has a purpose-built
	# landmark. Repeat it sparingly, away from the arrival sightline.
	var delta := cell - Vector2i(Plan.STOPS[district]) + Vector2i.DOWN * 2
	var signature := 3 if district == 5 else 2
	if delta != Vector2i.ZERO:
		signature = posmod(hash(Vector3i(cell.x, 93, cell.y)), 12) if delta.length_squared() > 4 else -1
	for corner in 4:
		var origin := Access.centre(corner)
		var p := _design(cell,district,corner)
		_weathering = EXPOSURE[district] + .42 * float(hash(Vector3i(cell.x,cell.y,231+corner)) & 255)/255.
		var entered := lod == 0 and Access.is_open(cell,corner)
		var shell = public_batch if entered and public_batch != null else batch
		if not entered:
			_part(batch,origin,Plan.LOT,-.1,9.,Plan.LOT,IRON)
			if lod == 0:
				# The ground-floor collision belongs to the street. Only the
				# upper bulk and recessed tower are permanent private solids.
				batch.solid(origin + Vector3.UP*((p.deck+9.)*.5), Vector3(PODIUM,p.deck-9.,PODIUM))
				var depth := p.width*.92 if p.shape == ROUND else p.depth
				batch.solid(origin + Vector3.UP*(p.deck+2.*p.stories),Vector3(p.width,4.*p.stories,depth))
		_podium(shell,origin,p.side,p.deck,p.kind,p.lamp,p.signboard,lod)
		if lod == 0:
			_clerestories(batch,origin,p,district)
		var landmark := signature == corner and p.shape != ANGLED
		var outline := p.shape
		# A lift landing requires the full central span. Give the open
		# courts only to private roofs, at every viewing distance.
		if not landmark and p.shape != ANGLED and p.stories >= 10 and not Access.is_open(cell,corner):
			var address := posmod(hash(Vector3i(cell.y,436+corner,cell.x)),17)
			if address < 5: outline = LINKED
			elif address < 8 and district in [0,2,3,4]: outline = TURNING
			# Anchor the three sides of the market with distinct outlines.
			if cell == Vector2i.ZERO and corner == 1: outline = TURNING
			if cell == Vector2i(1,-1) and corner == 0: outline = LINKED
			if cell == Vector2i(-1,-1) and corner == 1: outline = TURNING
		match outline:
			LINKED: _linked(shell,origin,p,district,lod)
			TURNING: _turning(shell,origin,p,district,lod)
			ROUND: _rotunda(shell,origin,p.width*.46,p.deck,p.stories,p.lamp,lod,landmark)
			ANGLED: _wedge(shell,origin,p.width,p.depth,p.deck,p.stories,p.lamp,lod)
			_: _skyline(shell,origin,p,lod,landmark)
		if landmark and lod < 2:
			var lift := 7. if p.shape == ROUND else 0.
			var roof := p.deck + p.stories * 4. + lift
			_crowns.place(shell.root,origin+Vector3.UP*roof,district,0. if delta == Vector2i.ZERO else p.width)

	if lod == 0:
		_plant_rails(batch)
		if public_batch: _plant_rails(public_batch)

	# The owner is always the plot on the positive side of the road.
	# The first and last 20 cm are seated in the two facing podiums.
	var key := hash(Vector3i(cell.y,382,cell.x))
	if lod < 2 and (absi(cell.x) > 1 or absi(cell.y) > 1) and key % 100 < 31:
		var across_x := (key & 128) != 0
		var neighbour := cell + (Vector2i.LEFT if across_x else Vector2i.UP)
		if not Plan.valid(neighbour) or Plan.square(neighbour):
			return
		# Land beside the service alley, clear of the billboards centred
		# on each facade and the tall neon blades flanking them.
		var along := Plan.MID + (-10.5 if key & 256 else 10.5)
		var origin := Vector3(0., 0., along) if across_x else Vector3(along, 0., 0.)
		_weathering = EXPOSURE[district] + .42 * float(key & 255)/255.
		_bridge(batch, origin, across_x, LAMPS[district][0], lod)

func _podium(batch, at: Vector3, side: Vector3, deck: float, kind: int, lamp: Color,
		signboard: int, lod: int) -> void:
	_part(batch, at, PODIUM, 9., deck, PODIUM, lamp, 1 + kind)
	if lod == 2:
		return
	_part(batch, at, PODIUM+.9, 9., 9.64, PODIUM+.9, ALLOY, GRATE)
	_part(batch, at, PODIUM+.7, deck - .95, deck + .12, PODIUM+.7, IRON, GRATE)
	if signboard >= 0:
		var panel := at + side * 38.82 + Vector3(-side.z, 0., side.x) * 24.8
		# Local +Z is always the street face. The original 4.2 x 13 m
		# cabinet has a 4.06 x 12.18 m glazed opening and two service rails.
		var yaw := atan2(side.x,side.z)
		batch.box(panel + Y * 17.2,Vector3(4.2,13.,.68),_ink(lamp,BLADE+signboard),_surface,yaw)
		for y in [11.6, 21.8]:
			batch.box(panel-side*.58+Y*y,Vector3(1.1,.45,.76),_ink(IRON,SHELL),_surface,yaw)
		if lod == 0:
			# Projecting rain hood with a turned lip and a draining sill.
			batch.box(panel+side*.085+Y*23.72,Vector3(4.37,.116,.89),_ink(ALLOY,SHELL),_surface,yaw)
			batch.box(panel+side*.494+Y*23.635,Vector3(4.33,.102,.064),_ink(IRON,SHELL),_surface,yaw)
			batch.box(panel+side*.054+Y*10.703,Vector3(4.29,.132,.82),_ink(ALLOY,SHELL),_surface,yaw)
	if lod != 0:
		return
	# Inset louvres, cable trays and the corner spines enclosing the sky lobby.
	var metal := COPPER if kind in [1, 5] else ALLOY
	_jambs(batch,at,PODIUM,PODIUM,9.76,deck-.9,kind,3)
	_part(batch, at, PODIUM+.22, 9.64, 9.76, PODIUM+.22, lamp, LIGHT)
	_part(batch, at, PODIUM+1.43, 9.81, 10.03, PODIUM+1.43, metal)
	_part(batch, at, PODIUM+1.18, 10.03, 10.24, PODIUM+1.18, IRON)
	_part(batch, at, PODIUM+.42, 16.15, 16.94, PODIUM+.42, IRON, GRATE)
	_part(batch, at, PODIUM+.5, 16.87, 17.08, PODIUM+.5, metal)
	for storey in range(25,int(deck),8):
		_part(batch,at,PODIUM+.63,storey-.36,storey+.1,PODIUM+.63,metal)
		_part(batch,at,PODIUM+.49,storey-.67,storey-.36,PODIUM+.49,IRON,GRATE)
	# Street-facing structure on the second elevation, clear of each
	# protruding sign. The service alleys keep their open sky.
	var front := Vector3(0., 0., signf(at.z - Plan.MID)) if side.x else Vector3(signf(at.x - Plan.MID), 0., 0.)
	_front(batch, at + front * 38.65, front, deck, kind, lamp)
	_service_rack(batch,at,side,deck,kind,lamp)
	if floori(lamp.v*1000.)%4==0 or kind==1:
		_cradle(batch,at,side,deck,kind,lamp)
	# The avenue-facing line of steel fins stands clear of the illuminated
	# sign and frames a recessed maintenance gallery on the opposite flank.
	var tangent := Vector3(-side.z,0.,side.x)
	for i in 9:
		var fin := at + side * 38.36 + tangent * (i-4) * 8.4
		if i == 7 and signboard >= 0: continue
		_part(batch,fin,.78,9.64,deck,.78,IRON)
		_part(batch,fin + side*.36,.26,10.,deck-.32,.26,metal)
		_part(batch,fin,.85,16.65,17.24,.85,metal,GRATE)
	var gantry := at + side * 39.08 - tangent * 23.4
	var across := tangent.abs()
	var out := side.abs()
	batch.box(gantry + Vector3.UP*13.,across*15. + out*2.2 + Vector3.UP*.26,_ink(IRON,GRATE),_surface)
	batch.box(gantry + side + Vector3.UP*14.25,across*15. + out*.09 + Vector3.UP*.09,_ink(metal,SHELL),_surface)
	for j in 7:
		var pier := gantry + tangent*(j-3)*2.46
		_part(batch,pier+side,.085,13.,14.27,.085,ALLOY)
		if j%2 == 0:
			batch.beam(pier-side+Vector3.UP*11.45,pier+side+Vector3.UP*12.95,.2,.18,_ink(metal,SHELL),_surface)
			batch.box(pier + side*.83 + Vector3.UP*12.82,across*1.1+out*.24+Vector3.UP*.12,_ink(lamp,LIGHT),_surface)
		if j < 3:
			batch.box(pier-side*.39+Vector3.UP*13.92,across*2.26+out*1.22+Vector3.UP*1.6,_ink(ALLOY,GRATE),_surface)
	for x in [-37.63, 37.63]:
		for z in [-37.63, 37.63]:
			var edge := at + Vector3(x, 0., z)
			_part(batch, edge, 1.75, 9.64, deck + .55, 1.75, metal)
			_part(batch, edge, 1.87, 12., 13.95, 1.87, IRON, GRATE)
			_part(batch, edge, 1.89, deck - 1.43, deck - 1.21, 1.89, lamp, LIGHT)
			var outer := (edge-at).normalized()
			_part(batch,edge+outer*1.03,.56,9.78,deck+.77,.56,metal)
			_part(batch,edge+outer*1.31,.19,14.19,deck-1.68,.19,lamp,LIGHT)
			batch.beam(edge+Vector3.UP*(deck-1.), edge-outer*5.+Vector3.UP*(deck+2.2),
					.72,.72,_ink(metal,SHELL),_surface)

# A suspended service cradle fits between the poster and projecting blade.
# The davits sit on the parapet, not on the variable-width tower above.
func _cradle(b, at: Vector3, normal: Vector3, deck: float, kind: int, lamp: Color) -> void:
	var axle := Vector3(-normal.z,0.,normal.x)
	var x := axle.abs()
	var z := normal.abs()
	var alloy := _ink(ALLOY,SHELL)
	var cable := _ink(IRON,SHELL)
	var paint := _ink(BRASS if kind==1 else Color("bf592b"),SHELL)
	var length := 7.2
	var y := 16.4+4.*(floori(lamp.v*416.)%3)
	var platform := at+normal*41.2+axle*16.65+Y*y
	b.box(platform,x*length+Y*.31+z*1.74,cable,_surface)
	b.box(platform-Y*.22,x*(length-.3)+Y*.14+z*1.41,alloy,_surface)
	b.box(platform+Y*.57+normal*.84,x*length+Y*.94+z*.15,paint,_surface)
	b.box(platform+Y*.56+normal*.95,x*4.83+Y*.51+z*.09,_ink(IRON,GRATE),_surface)
	for s: float in [-1.,1.]:
		var edge := platform+axle*(length*.5-.47)*s
		var pivot := edge+Y*(deck+2.12-y)
		b.box(pivot-normal*2.63,x*.64+z*6.62+Y*.36,alloy,_surface)
		b.box(pivot-normal*4.21-Y*.88,x*.92+z*1.32+Y*2.71,cable,_surface)
		b.beam(pivot-normal*.36,pivot-normal*3.89-Y*1.41,.41,.44,alloy,_surface)
		b.box(edge+Y*.68,x*.73+z*1.68+Y*1.19,alloy,_surface)
		b.box(edge+normal*.96+Y*.56,x*.39+z*.14+Y*.18,_ink(Color("ffe2a6"),LIGHT),_surface)
		for k: float in [-1.,1.]:
			var winch := pivot+normal*k*.47
			b.box(winch,x*.82+z*.44+Y*.62,paint,_surface)
			b.beam(edge+normal*k*.47+Y*1.04,winch,.047,.047,cable,_surface)
		var bar := platform+normal*.8*s
		b.box(bar+Y*1.37,x*length+z*.093+Y*.094,alloy,_surface)
		for k in 4:
			b.box(bar+axle*(k-1.5)*2.32+Y*.76,x*.106+z*.105+Y*1.31,alloy,_surface)

# Insert shallow backlit clerestories between the shop awnings and the two
# existing service pipes. The central 9.6 m is clear for the portal assembly.
func _clerestories(batch, at: Vector3, p: Plot, district: int) -> void:
	var material := _ink(COPPER if district in [1,5] else ALLOY,SHELL)
	for normal: Vector3 in [Vector3.RIGHT*signf(at.x-Plan.MID),Vector3.BACK*signf(at.z-Plan.MID)]:
		var along := Vector3(-normal.z,0.,normal.x)
		var x := along.abs()
		var z := normal.abs()
		var wall := at+normal*Access.DEPTH
		for s: float in [-1.,1.]:
			var mid := wall + along*s*21.
			var key := floori(p.depth*33.+p.width*9.+s*7.+normal.x*3.)
			var height := 1.22 if district in [1,5] else 1.65
			var tint := p.lamp.lerp(Color("ffd69c"),.22+.14*(key%4))
			batch.box(mid+normal*.047+Vector3.UP*(7.26-height*.5),
				x*32.4+z*.12+Vector3.UP*height,_ink(tint,CLERESTORY),_surface)
			batch.box(mid+normal*.16+Vector3.UP*(7.23-height),
				x*32.67+z*.38+Vector3.UP*.132,material,_surface)
			# Paired concrete uprights divide the stained glass by lease.
			for i in 5:
				var rib := mid+along*(i-2)*8.1+normal*.113
				batch.box(rib+Vector3.UP*6.49,x*.26+z*.28+Vector3.UP*1.86,material,_surface)
			var tray := mid+normal*.21+Vector3.UP*8.43
			var brise := district in [1,5] or key%3==0
			if brise:
				batch.box(tray,x*32.26+z*.52+Vector3.UP*.82,_ink(IRON,GRATE),_surface)
				batch.box(tray+Vector3.UP*.42,x*32.41+z*.72+Vector3.UP*.065,material,_surface)
			var count := 2+key%3
			# Support the machines on the outside of the louvres. The drain
			# falls to a common trap, with a real elbow back through the wall.
			var wall_mount := tray+along*((key%5)-2.)*5.41-normal*.21
			var rack := wall_mount+normal*(.47 if brise else .03)
			var drain := wall_mount+normal*.48-Y*.72
			var length := count*1.33
			var fall := along*length*.5-Y*.051
			var iron := _ink(IRON,SHELL)
			batch.beam(drain-fall,drain+fall,.069,.069,material,_surface)
			batch.beam(drain+fall,drain+fall-normal*.51-Y*.08,.085,.085,material,_surface)
			batch.box(drain+fall-normal*.45-Y*.07,x*.27+z*.11+Y*.23,iron,_surface)
			for i in count:
				var t := (i+.5)/count-.5
				var mount := rack+along*length*t-Y*.49
				var replaced := (key+7*i)%9==0
				var h := .87 if replaced else .99
				var paint := CERAMIC if district==2 or replaced else ALLOY
				batch.box(mount+normal*.42+Y*(h*.5),x*(1.17 if replaced else 1.27)+z*.71+Y*h,
					_ink(paint,CHILLER),_surface)
				batch.box(mount+normal*.403-Y*.035,x*1.26+z*.91+Y*.07,material,_surface)
				batch.beam(wall_mount+along*length*t-Y*.8,mount+normal*.76-Y*.05,.074,.079,iron,_surface)
				var outlet := drain+fall*(2.*t)+along*.41
				batch.beam(mount+normal*.43+along*.41,outlet,.058,.058,material,_surface)

# Mechanical balconies at intervals up the tower. Dense plant on the
# refinery, a planted edge on apartments and deep sunbreaks on offices.
func _catwalks(batch, at: Vector3, w: float, d: float, lo: float, hi: float, p: Plot) -> void:
	var key := floori(p.width*18.+p.depth*13.)
	var cadence := 4.*(4+key%4)
	var levels := maxi(1,floori((hi-lo)/cadence))
	var home := p.kind in [4,5]
	var mill := p.kind==1
	var material := _ink(COPPER if mill else CERAMIC,SHELL)
	var dark := _ink(IRON,GRATE)
	for i in mini(5,levels):
		var h := lo+8.+i*cadence
		if h>hi-4.: break
		var along_x := p.kind==2 or (i+key)%2==0
		var x := Vector3.RIGHT if along_x else Vector3.BACK
		var z := Vector3.BACK if along_x else Vector3.RIGHT
		var width := w if along_x else d
		var depth := d if along_x else w
		var length := width*(.31+.12*((key+i)%3))
		var offset := width*(.13 if (i+key)%3 else -.17)
		for s: float in [-1.,1.]:
			var ledge := at+x*offset*s+z*(depth*.5+.84)*s+Vector3.UP*h
			batch.box(ledge,x*length+z*2.38+Vector3.UP*.42,dark,_surface)
			var edge := ledge+z*s*1.08
			batch.box(edge+Vector3.UP*.83,x*length+z*.25+Vector3.UP*1.27,material,_surface)
			batch.box(edge+Vector3.UP*1.52,x*length+z*.39+Vector3.UP*.16,dark,_surface)
			if home:
				batch.box(edge+Vector3.UP*1.93,x*length*.85+z*.78+Vector3.UP*.88,_ink(FERN,VERDURE),_foliage)
			else:
				for j in (5 if mill else 2):
					var unit := ledge+x*(3.*j-length*.36)
					batch.box(unit+Vector3.UP*1.53,x*2.92+z*1.42+Vector3.UP*2.38,
							_ink(ALLOY,CHILLER),_surface)
			for j: float in [-1.,1.]:
				var end := edge+x*j*(length*.5-.15)
				batch.beam(end-z*s*2.29-Vector3.UP*1.77,end,.38,.31,material,_surface)
				batch.box(end+Vector3.UP*.75,x*.38+z*.47+Vector3.UP*1.68,dark,_surface)
			var guide := edge-Vector3.UP*.22+x*(length*.23)
			batch.box(guide,x*length*.34+z*.28+Vector3.UP*.103,_ink(p.lamp,LIGHT),_surface)

# A pair of external rain leaders feeds the podium gutter. Their inspection
# platform and brackets are on the opposite side from the vertical sign.
# Keep the gap between the discharge stacks and the narrower upper tower.
func _service_rack(batch, at: Vector3, side: Vector3, deck: float, kind: int, lamp: Color) -> void:
	var axis := Vector3(-side.z,0.,side.x)
	var x := axis.abs()
	var z := side.abs()
	var alloy := _ink(COPPER if kind in [1,5] else ALLOY,SHELL)
	var iron := _ink(IRON,GRATE)
	var riser := at+side*38.87-axis*14.62
	var height := deck + (4.7 if kind == 1 else 1.4)
	for s: float in [-1.,1.]:
		var duct := riser+axis*s*.44
		batch.box(duct+Vector3.UP*(height+10.)*.5,x*.53+z*.74+Vector3.UP*(height-10.),alloy,_surface)
		batch.box(duct+Vector3.UP*(height-.5),x*.64+z*.84+Vector3.UP*.91,iron,_surface)
	for y in range(11,int(deck),4):
		batch.box(riser-side*.21+Vector3.UP*y,x*2.05+z*1.46+Vector3.UP*.18,iron,_surface)
	# Lower service galleries connect to a common cable tray. The suspended
	# ladders finish above the public awning, outside the shop door path.
	var level := 17. if kind in [0,1,2] else 21.
	var end := riser + axis*4.9
	for s: float in [-1.,1.]:
		batch.box(end+axis*.42*s+side*.39+Vector3.UP*(level-2.),x*.076+z*.12+Vector3.UP*5.86,alloy,_surface)
	for i in 12:
		batch.box(end+side*.39+Vector3.UP*(level-4.+i*.35),x*.84+z*.083+Vector3.UP*.073,alloy,_surface)
	for y: float in [level-4.,level]:
		var shelf := riser+axis*3.13+Vector3.UP*y
		batch.box(shelf,x*6.3+z*2.06+Vector3.UP*.19,iron,_surface)
		batch.box(shelf+side*.91+Vector3.UP*1.13,x*6.3+z*.1+Vector3.UP*.1,alloy,_surface)
		for j in 4:
			var rail := shelf+axis*(j-1.5)*2.05+side*.91
			batch.box(rail+Vector3.UP*.6,x*.096+z*.11+Vector3.UP*1.19,alloy,_surface)
			batch.beam(rail-side*1.76-Vector3.UP*1.12,rail,.13,.12,iron,_surface)
		batch.box(shelf-axis*1.24+side*.84-Vector3.UP*.18,x*1.7+z*.21+Vector3.UP*.098,
				_ink(lamp,LIGHT),_surface)
	if kind in [0,1,2]:
		var manifold := at+side*36.31-axis*11.71
		batch.box(manifold+Vector3.UP*(deck+1.5),x*14.4+z*2.66+Vector3.UP*3.,iron,_surface)
		for i in 4:
			var unit := manifold+axis*(i-1.5)*3.49
			batch.box(unit+Vector3.UP*(deck+3.08),x*2.98+z*2.42+Vector3.UP*.34,alloy,_surface)
			batch.box(unit+Vector3.UP*(deck+3.46),x*1.93+z*1.84+Vector3.UP*.47,iron,_surface)
		batch.box(manifold+axis*1.56+side*1.58+Vector3.UP*(deck+.84),
				x*9.75+z*.61+Vector3.UP*1.06,alloy,_surface)

# Extrude every Nth stone jamb or mullion from the same span as the shader.
# One pier crosses both facades. Only the pedestrian LOD needs this relief.
func _jambs(batch, at: Vector3, w: float, d: float, lo: float, hi: float,
		kind: int, interval: int) -> void:
	var pitch: float = [3.76,5.3,2.97,3.76,3.76,3.26][kind]
	var stone: Color = [ALLOY,COPPER,CERAMIC,IRON,CERAMIC,BRASS][kind]
	var rib: float = [.31,.73,.21,.54,.39,.42][kind]
	for along_x in [true,false]:
		var size := w if along_x else d
		var bays := maxi(1,roundi(size/pitch))
		for i in range(interval,bays,interval):
			var offset := size*(float(i)/bays-.5)
			var point := at + (Vector3.RIGHT if along_x else Vector3.BACK)*offset
			_part(batch,point,rib if along_x else w+1.04,lo,hi,d+1.04 if along_x else rib,stone)
		# A tenant can retrofit a sloped rain hood across one structural
		# bay. Both ends sit between real jambs, away from the corner fins.
		var spans := floori(float(bays-1)/interval)-1
		if spans < 1 or hi-lo < 12.: continue
		var axis := X if along_x else Z
		var out := Z if along_x else X
		var length := size*interval/bays-rib-.09
		var key := floori(_weathering*1817.+size*31.+lo*.5)+(9 if along_x else 0)
		# Podium jambs start above the cornice. Always reference the
		# neighbouring 4 m storey, independent of the exposed jamb length.
		var base := 9.+4.*floorf((lo-9.)/4.)
		var levels := floori((hi-base)/4.)
		for i in (2 if levels>9 else 1):
			if (key+3*i)%5==0: continue
			var col := 1+(key+7*i)%spans
			var offset := size*((col+.5)*interval/bays-.5)
			var level := levels-(key%3) if i==0 else 2+key%4
			var normal := out*(-1. if (key+i)%2 else 1.)
			var anchor := at+normal*((d if along_x else w)*.5)+axis*offset+Y*(base+4.*level-.24)
			var tip := anchor+normal*(.82+.11*((key+i)%4))-Y*.27
			var paint := _ink(CERAMIC if (key+i)%6==1 else stone,SHELL)
			var iron := _ink(IRON,SHELL)
			batch.beam(anchor,tip,length,.082,paint,_surface)
			batch.box(tip-Y*.049,axis*length+out*.087+Y*.13,iron,_surface)
			for s: float in [-1.,1.]:
				var end := axis*(length*.5-.22)*s
				var bracket := anchor+end-Y*.66
				batch.box(bracket,axis*.21+Y*.57+out*.15,paint,_surface)
				batch.beam(bracket-Y*.16,tip+end,.081,.083,iron,_surface)

func _front(batch, at: Vector3, normal: Vector3, deck: float, kind: int, lamp: Color) -> void:
	var axis := Vector3(-normal.z, 0., normal.x)
	var x := axis.abs()
	var z := normal.abs()
	var metal := _ink(ALLOY, SHELL)
	var glow := _ink(lamp, LIGHT)
	match kind:
		0, 2:
			# Tied arches. Steel knee braces cast shadows into the offices.
			for i in 6:
				var foot := at + axis * (i * 13. - 32.5)
				batch.box(foot + Vector3.UP * (deck + 10.) * .5,
						x * .77 + z * 1.3 + Vector3.UP * (deck - 9.4), metal, _surface)
				for direction: float in [-1., 1.]:
					if not (i == 0 and direction < 0. or i == 5 and direction > 0.):
						batch.beam(foot + Vector3.UP * (deck - 9.),
								foot + axis * direction * 6.5 + Vector3.UP * (deck - .6), .64, .53, metal, _surface)
				if kind == 2:
					batch.box(foot + normal * .68 + Vector3.UP * (deck + 10.) * .5,
							x * .15 + z * .08 + Vector3.UP * (deck - 10.4), glow, _surface)
		1:
			# Exhaust plenums with inspection bands and cap flanges.
			for i in 6:
				var center := at + axis * ((i % 3) * 2.6 + (16. if i >= 3 else -23.))
				var height := deck + 1.4 - i * 2.
				batch.box(center + Vector3.UP * (height + 9.) * .5, x * 2. + z * 2.35 +
						Vector3.UP * (height - 9.), _ink(COPPER, SHELL), _surface)
				for y: float in [13., height - .5]:
					batch.box(center + Vector3.UP * y, x * 2.16 + z * 2.54 + Vector3.UP * .84,
							_ink(IRON, GRATE), _surface)
					batch.box(center + Vector3.UP * (y - .48), x * 2.14 + z * 2.51 + Vector3.UP * .14, glow, _surface)
		3, 4, 5:
			# Staggered balconies, with longer, upturned eaves in Old Brass.
			var bronze := _ink(COPPER if kind == 5 else IRON, SHELL)
			for i in range(1, roundi((deck-9.)/4.)):
				var length := 58. if kind == 5 else 27. + (i % 3)*2.
				var center := at + Vector3.UP * (9. + i * 4.) + axis * (0. if kind == 5 else (-16. if i % 2 else 16.))
				batch.box(center, x * length + z * 2.76 + Vector3.UP * .37, bronze, _surface)
				batch.box(center + normal * 1.28 + Vector3.UP * .56,
						x * length + z * .18 + Vector3.UP * .96, _ink(ALLOY, GRATE), _surface)
				batch.box(center + normal * 1.28 + Vector3.UP * 1.09,
						x * length + z * .2 + Vector3.UP * .11, glow if kind != 4 else metal, _surface)
				if kind == 4:
					batch.box(center+normal*1.31+Vector3.UP*1.35,x*(length-1.2)+z*.76+
							Vector3.UP*.81,_ink(FERN,VERDURE),_foliage)
				for k in 4:
					var joint := center + axis*((k-1.5)*length*.257)
					batch.beam(joint-normal*.57-Vector3.UP*1.28,joint+normal*1.14,
							.26,.22,bronze,_surface)
					batch.box(joint+normal*1.29+Vector3.UP*.61,x*.13+z*.24+Vector3.UP*1.21,metal,_surface)
				for direction: float in [-1., 1.]:
					var lip := center + axis * direction * (length * .5 - .13)
					if kind == 5:
						batch.beam(lip, lip + axis * direction * 3.2 + Vector3.UP * 1.32, 2.76, .4, bronze, _surface)
					else:
						batch.box(lip + Vector3.UP * .54, x * .25 + z * 2.76 + Vector3.UP * 1.12, metal, _surface)

# Each of the six overlapping panels meets the next storey at the
# same angle. Step the entire panel, keeping the joint closed while
# separating the soffits seen from the street as well as the roofs.
func _drum(batch, at: Vector3, r: float, base: float, end: float, tint: Color) -> void:
	for i in 6:
		var midpoint := (base + end) * .5 - .012 * i
		batch.box(at + Vector3.UP * midpoint, Vector3(r * .536, end - base, r * 2.),
				tint, _surface, PI * i / 6.)

func _rotunda(batch, at: Vector3, r: float, base: float, stories: int, lamp: Color, lod: int, landmark: bool) -> void:
	var end := base + 4. * stories
	var crown := end - 12.
	var glow := _ink(lamp, LIGHT)
	_drum(batch, at, r, base, crown, _ink(lamp, 4))
	_drum(batch, at, r + 2.3, crown, end, _ink(lamp, 3))
	_drum(batch, at, r * .66, end, end + 7., _ink(ALLOY, GRATE))
	if lod == 2: return
	# Wrap the luminous skirt under the wider storey, clear of the
	# lowest panel of its underside and over the top of the lower drum.
	_drum(batch, at, r + 2.55, crown - .084, crown + .46, glow)
	_drum(batch, at, r + 2.77, end - .88, end + .15, _ink(IRON, GRATE))
	_drum(batch, at, r + 2.85, end - .42, end + .076, glow)
	if lod == 0:
		for floor_index in range(8,stories-3,12):
			var lo := base + floor_index*4.
			_drum(batch,at,r+.69,lo-.96,lo+.19,_ink(ALLOY,GRATE))
			_drum(batch,at,r+.72,lo-.72,lo-.46,_ink(IRON,SHELL))
		# Alternating solid and open radial supports below the wider sky bar.
		for j in 12:
			var axis := Vector3.BACK.rotated(Vector3.UP, j * PI / 6.)
			var foot := at + axis*r + Vector3.UP*(crown-4.)
			var cornice := at + axis*(r+2.5) + Vector3.UP*crown
			batch.beam(foot,cornice,1.28,.85,_ink(IRON,GRATE),_surface)
			batch.beam(foot+axis*.38,cornice+axis*.38,.54,.21,_ink(ALLOY,SHELL),_surface)
			batch.beam(cornice+Vector3.UP*11.,at+axis*r*.61+Vector3.UP*(end+6.3),
					.68,.51,_ink(ALLOY,SHELL),_surface)
			if j%3 == 1:
				_part(batch,at+axis*(r+2.14),.53,crown+.5,end-1.,.53,lamp,LIGHT)
	for i in 6:
		var radial := Vector3.BACK.rotated(Vector3.UP, (i * 2. + .5) * PI / 6.)
		var foot := at + radial * (r / cos(PI / 12.))
		_part(batch, foot, .86, base, crown - 1., .86, ALLOY)
		_part(batch, foot + radial * .46, .26, base + 1., crown - 3., .26, lamp, LIGHT)
		batch.beam(foot + Vector3.UP * (crown - 5.), foot + radial * 2.2 + Vector3.UP * crown,
				.9, .9, _ink(ALLOY, SHELL), _surface)
		if lod == 0:
			_part(batch, foot + radial * 1.75, .34, end, end + 1.3, .34, Color("ff372e"), BEACON)
	if not landmark: _rooftop(batch, at, end + 7., r, lamp, lod)

func _wedge(batch, at: Vector3, w: float, d: float, base: float, stories: int, lamp: Color, lod: int) -> void:
	var end := base + 4. * stories
	var fall := 32.
	var blade := at + Vector3(-w * .48, 0., 0.)
	_part(batch, at, w, base, end, d * .76, lamp, SLOPE)
	_part(batch, blade, 3.4, base, end + 9., d * .91, lamp, 2)
	_risers(batch,blade-X*1.7,-X,base,end+9.,d*.91,ALLOY,lamp,lod)
	var step := at + Vector3(.21*w,0.,0.)
	_part(batch,step,w*.54,base,end-fall-12.,d,lamp,3)
	if lod == 2: return
	_part(batch,step,w*.54+1.,end-fall-13.,end-fall-11.8,d+.84,IRON,GRATE)
	_part(batch,step,w*.54+1.2,end-fall-12.52,end-fall-12.21,d+1.,lamp,LIGHT)
	if lod == 0:
		# Ribs and one recessed skylight on the sloping service deck.
		for i in 7:
			var high := at + Vector3(-w*.5,end+.31,d*(i-3.)*.098)
			var low := high + Vector3(w,-fall,0.)
			batch.beam(high,low,1.64 if i == 3 else .64,.65,_ink(IRON,GRATE),_surface)
			if i in [1,5]:
				batch.beam(high+Vector3.UP*.35,low+Vector3.UP*.35,.24,.13,_ink(lamp,LIGHT),_surface)
		for i in range(1,6):
			_part(batch,at+Vector3.RIGHT*(i/6.-.5)*w,.74,end-fall*i/6.,end-fall*i/6.+.62,d*.76,ALLOY)
		for i in 4:
			var fin := step + Vector3.RIGHT*((i-1.5)*w*.165)
			_part(batch,fin,.75,base,end-fall-12.,d+1.16,CERAMIC)
	_part(batch, blade, .66, base + 2., end + 8.7, d * .92, lamp, LIGHT)
	for side: float in [-1., 1.]:
		var high := at + Vector3(-w * .5, end, side * d * .38)
		var low := high + Vector3(w, -fall, 0.)
		batch.beam(high, low, 1.12, 1.36, _ink(ALLOY, SHELL), _surface)
		var out := Vector3.BACK * .61 * side
		batch.beam(high + out, low + out, .23, .42, _ink(lamp, LIGHT), _surface)
		var bay := at + Vector3(-.225 * w, base, side * d * .387)
		var count := maxi(2, ceili((end - fall - base) / 21.))
		for i in count:
			var u := Vector3.RIGHT * (w * .155 if i % 2 else -w * .155)
			var v := Vector3.UP * ((end - fall - base) / count)
			batch.beam(bay + u + v * i, bay - u + v * (i + 1), .86, 1.12, _ink(CERAMIC, SHELL), _surface)
	_part(batch, blade, .6, end + 9., end + 21., .6, ALLOY)
	_part(batch, blade, .75, end + 21., end + 22., .75, Color("ff3520"), BEACON)

func _rooftop(batch, at: Vector3, roof: float, w: float, lamp: Color, lod: int) -> void:
	# Staggered banks of compressors and a tapering radio mast with guy wires.
	var start := at - Vector3.RIGHT * w * .17
	_part(batch, start, w * .4, roof, roof + 4., 6.1, IRON, GRATE)
	if lod == 2: return
	_part(batch, start, w * .41, roof + 3., roof + 3.27, 6.25, lamp, LIGHT)
	_part(batch, start, 2.7, roof + 4., roof + 13., 2.7, ALLOY, FIN)
	_part(batch, start, .29, roof + 13., roof + 23., .29, IRON)
	_part(batch, start, .74, roof + 22.6, roof + 23.4, .74, Color("ff3224"), BEACON)
	for i in 3:
		var unit := at + Vector3(w * .21, 0., (i - 1.) * 3.5)
		_part(batch, unit, 3.75, roof, roof + 2.1, 2.65, ALLOY, GRATE)
		if lod == 0:
			_part(batch, unit, 2.78, roof + 2.1, roof + 2.22, 1.93, IRON)
			for rib in 4:
				_part(batch, unit + Vector3.RIGHT * (rib - 1.5) * .62, .13, roof + 2.22, roof + 2.34, 1.89, ALLOY)
			var duct := unit - Vector3.RIGHT*2.2
			_part(batch,duct,1.27,roof,roof+1.23,2.1,IRON,GRATE)
			_part(batch,duct,1.36,roof+1.23,roof+1.34,2.19,ALLOY)
	for i in 4:
		var foot := start + Vector3.BACK.rotated(Vector3.UP, i * PI * .5) * minf(4.,w * .3)
		batch.beam(foot + Vector3.UP * roof, start + Vector3.UP * (roof + 13.), .17, .16, _ink(ALLOY, SHELL), _surface)

# Keep the glazed mechanical landings visible around a narrower pipe chase.
# All the rails and the access decks land on the outer face of the core.
func _risers(b, wall: Vector3, normal: Vector3, lo: float, hi: float, width: float,
		tone: Color, lamp: Color, lod: int) -> void:
	if lod==2: return
	var x := Vector3(-normal.z,0.,normal.x)
	var along := x.abs()
	var out := normal.abs()
	var dark := _ink(IRON,GRATE)
	var steel := _ink(tone,SHELL)
	var copper := _ink(COPPER,SHELL)
	var trim := _ink(lamp,LIGHT)
	var h := hi-lo
	var middle := wall+Y*(lo+.5*h)
	var shaft := middle+x*width*.16
	b.box(shaft+normal*.43,along*6.8+out*1.42+Y*h,dark,_surface)
	for s: float in [-1.,1.]:
		b.box(middle+x*(width*.5-.76)*s,along*1.62+out*1.57+Y*h,steel,_surface)
		b.box(shaft+x*3.29*s+normal*.92,along*.47+out*1.27+Y*h,steel,_surface)
	b.box(middle+normal*.18+Y*(.5*h-1.33),along*width+out*2.76+Y*2.66,dark,_surface)
	if lod==1: return
	for j in 4:
		var pipe := shaft+x*(j-1.5)*1.28+normal*1.41
		b.box(pipe,along*.77+out*.81+Y*h,steel if j%2 else copper,_surface)
	# V-braces on the first two bays. Avoid a continuous ladder pattern
	# by carrying a wider inspection deck at every other transfer floor.
	var span := width*.27
	var start := wall-x*width*.33+normal*.53
	var count := clampi(roundi(h/22.),2,14)
	for i in count:
		var y := lo+float(i)*h/count
		var lift := Y*(h/count)
		var half := x*span*.5
		var a := start+Y*y
		var end := a+lift
		b.beam(a+half,end,.72,.82,steel,_surface)
		b.beam(a-half,end,.72,.82,steel,_surface)
		var ledge := wall+Y*y+normal*.57
		b.box(ledge,along*(width+1.)+Y*.63+out*2.34,dark,_surface)
		var landing := ledge+x*width*.16+normal*1.12
		var length := 11.3 if i%2 else 17.7
		b.box(landing,along*length+Y*.74+out*2.51,steel,_surface)
		b.box(landing+normal*1.22+Y*.88,along*length+Y*1.14+out*.21,dark,_surface)
		b.box(landing+normal*1.28+Y*1.52,along*(length+.12)+Y*.15+out*.27,steel,_surface)
		b.box(landing+normal*1.27-Y*.21,along*(length*.42)+Y*.19+out*.23,trim,_surface)

# Two narrow wings share the podium and a small number of transfer floors.
# Leave actual air between them so the distant street remains visible.
func _linked(b, at: Vector3, p: Plot, district: int, lod: int) -> void:
	var side := X if p.side.z else Z
	var face := Z if p.side.z else X
	var key := floori(p.width*37.+p.depth*11.)
	var gap := 13.+key%6
	var wing := (p.width-gap)*.5
	var depth := p.depth*(.66+.045*(key%5))
	var offset := (wing+gap)*.5
	var short := maxi(7,roundi(p.stories*(.63+.067*(key%4))))
	var roof := p.deck+4.*short
	var tone: Color = [ALLOY,COPPER,CERAMIC,IRON,JADE,BRASS][district]
	var steel := _ink(tone,SHELL)
	var dark := _ink(IRON,GRATE)
	var light := _ink(p.lamp,LIGHT)
	var tint := p.lamp.lerp(LAMPS[district][(key+1)%3],.36)
	if key & 32: side = -side
	for s: float in [-1.,1.]:
		var tip := p.deck+4.*p.stories if s<0. else roof
		var hub := at+side*offset*s+face*3.*s
		var core := hub+side*(wing*.5-1.4)*s
		b.box(hub+Y*((p.deck+tip)*.5),side.abs()*wing+face*depth+Y*(tip-p.deck),
				_ink(p.lamp if s<0. else tint,district+1),_surface)
		b.box(core+Y*((p.deck+tip)*.5+2.),side.abs()*4.9+face*(depth+3.)+Y*(tip-p.deck+4.),_ink(tint,2),_surface)
		_risers(b,core+side*s*2.45,side*s,p.deck,tip+4.,depth+3.,tone,p.lamp,lod)
		if district==1:
			# Displaced exhaust shafts provide an asymmetric foundry roof.
			for k in 3:
				var stack := hub+face*(k-1)*depth*.26
				var end := tip+15.+5.*((k+key)%3)
				_part(b,stack,6.,tip,end,6.,COPPER,TAPER)
				if lod<2:
					_part(b,stack,4.6,end-3.,end,4.6,IRON,GRATE)
					_part(b,stack,4.7,end-2.4,end-1.9,4.7,p.lamp,LIGHT)
		elif district==5:
			_part(b,hub,wing+7.,tip,tip+5.,wing+7.,JADE,TAPER)
			if lod<2: _eaves(b,hub,wing,wing,tip,p.lamp)
		else:
			var cap := 7.+(key%4)*3.2 if s<0. else 5.
			b.box(hub+Y*(tip+cap*.5),side.abs()*(wing*.77)+face*(depth*.71)+Y*cap,_ink(tone,TAPER),_surface)
		if lod==2: continue
		b.box(core+Y*((tip+p.deck)*.5+2.),side.abs()*.56+face*(depth+3.6)+Y*(tip-p.deck+1.),light,_surface)
		b.box(hub+Y*(tip-.48),side.abs()*(wing+.83)+face*(depth+1.7)+Y*1.37,dark,_surface)
		_part(b,core,.76,tip+4.,tip+5.,.76,Color("ff3419"),BEACON)
		if lod==0:
			for i in range(4,short if s>0. else p.stories,7+key%4):
				var lip := hub+Y*(p.deck+i*4.)
				b.box(lip,face*(depth+3.)+side.abs()*(wing+1.4)+Y*.62,steel,_surface)
				if district==4:
					b.box(lip+Y*.79,face*(depth+2.67)+side.abs()*(wing+.96)+Y*.95,_ink(FERN,VERDURE),_foliage)
				elif district==3:
					b.box(lip-Y*.41,face*(depth+2.8)+side.abs()*(wing+1.28)+Y*.22,light,_surface)
	var count := clampi(ceili(short/14.),1,4)
	for k in count:
		var floor_no := short-4-floori(k*float(short-5)/count)
		var h := p.deck+floor_no*4.
		var bridge := at+face*(.13*depth if k%2 else -.12*depth)+Y*h
		var size := side.abs()*(gap+1.)+face*depth*.45
		b.box(bridge+Y*4.,size+Y*8.,_ink(tint,3),_surface)
		if lod==2: continue
		b.box(bridge,size+face*1.04+Y*1.29,dark,_surface)
		b.box(bridge+Y*7.9,size+face*1.1+Y*.47,steel,_surface)
		b.box(bridge-Y*.72,size+face*.77+Y*.17,light,_surface)
		for s: float in [-1.,1.]:
			var ledge := bridge+face*(depth*.225+.29)*s
			for i in 4:
				b.beam(ledge+side*(i-2)*gap*.25+Y*(i%2)*7.83,
						ledge+side*(i-1)*gap*.25+Y*((i+1)%2)*7.83,.46,.52,steel,_surface)
			if lod==0:
				b.beam(ledge+side*gap*.51-Y*5.1,ledge+side*gap*.18,.84,.95,dark,_surface)
				b.beam(ledge-side*gap*.51-Y*5.1,ledge-side*gap*.18,.84,.95,dark,_surface)

# Short runs of level floors turn around a common core. Keep every balcony
# within the plot circle and line the supports up with the actual yaw.
func _turning(b, at: Vector3, p: Plot, district: int, lod: int) -> void:
	var groups := clampi(ceili(p.stories/4.),3,14)
	var key := floori(p.width*57.)
	var twist := (.56+.11*(key%7))*(-1. if key&32 else 1.)
	var gardens := district==4
	var stone := _ink(JADE if gardens else (CERAMIC if district==2 else ALLOY),SHELL)
	var trim := _ink(IRON,GRATE)
	var glow := _ink(p.lamp,LIGHT)
	var width := p.width*.78
	var depth := p.depth*.64
	var previous := PackedVector3Array()
	for i in groups:
		var a := i/float(groups-1)
		var lo := p.deck+4.*floorf(p.stories*i/float(groups))
		var hi := p.deck+4.*floorf(p.stories*(i+1)/float(groups))
		var yaw := twist*(a-.34)
		var w := width*(1.-.17*a)
		var d := depth*(1.-.11*a)
		var foot := at+Vector3.RIGHT.rotated(Y,yaw)*sin(a*PI)*2.
		b.box(foot+Y*((lo+hi)*.5),Vector3(w,hi-lo,d),_ink(p.lamp,district+1),_surface,yaw)
		b.box(foot+Y*(hi-.43),Vector3(w+3.,1.42,d+3.),stone,_surface,yaw)
		if lod==2: continue
		b.box(foot+Y*(hi-1.35),Vector3(w+2.61,.62,d+2.61),trim,_surface,yaw)
		if gardens:
			b.box(foot+Y*(hi+.86),Vector3(w+2.74,1.34,d+2.74),_ink(FERN,VERDURE),_foliage,yaw)
		elif district==3 or (i+key)%3==0:
			b.box(foot+Y*(hi-.73),Vector3(w+3.12,.33,d+3.12),glow,_surface,yaw)
		# Four helical edge columns carry the cantilever corners.
		for j in 4:
			var corner := Vector3((w*.5+1.13)*(-1. if j&1 else 1.),0.,(d*.5+1.13)*(-1. if j&2 else 1.))
			var tip := foot+corner.rotated(Y,yaw)+Y*hi
			if i==0: previous.append(tip-Y*(hi-lo))
			b.beam(previous[j],tip,1.53,1.26,stone,_surface)
			previous[j] = tip
		if lod==0:
			for j in 3:
				var fin := foot+Vector3.RIGHT.rotated(Y,yaw)*(j-1)*w*.29
				b.box(fin+Y*((hi+lo)*.5),Vector3(.46,hi-lo,d+1.29),trim,_surface,yaw)
	var top := p.deck+4.*p.stories
	_part(b,at,26.,top,top+7.,23.,ALLOY,GRATE)
	if lod<2: _rooftop(b,at,top+7.,24.,p.lamp,lod)

func _skyline(batch, at: Vector3, p: Plot, lod: int, landmark: bool) -> void:
	var w := p.width
	var d := p.depth
	var base := p.deck
	var stories := p.stories
	var kind := p.kind
	var lamp := p.lamp
	var top := base + 4. * stories
	var style := floori(w*23.) % 3
	var sign_x := -1. if p.side.x+p.side.z < 0. else 1.
	var glow := _ink(lamp,LIGHT)
	match kind:
		0, 5:
			var levels := 3 if kind == 0 else 2
			for i in levels:
				var lo := base + 4. * floorf(stories * i / float(levels))
				var hi := base + 4. * floorf(stories * (i+1) / float(levels))
				_part(batch, at, w, lo, hi, d, lamp, 1 + kind)
				if lod == 0:
					_catwalks(batch,at,w,d,lo,hi,p)
					_jambs(batch,at,w,d,lo,hi-.7,kind,4 if kind == 0 else 3)
					if kind == 0:
						# Cantilevered equipment storey carried on steel knees.
						for sx: float in [-1.,1.]:
							for sz: float in [-1.,1.]:
								var corner := Vector3(w*.5*sx,0.,d*.5*sz)
								var foot := at+corner+Vector3.UP*(hi-8.)
								var tip := at+corner*1.047+Vector3.UP*(hi-.83)
								batch.beam(foot,tip,1.38,1.43,_ink(ALLOY,SHELL),_surface)
								_part(batch,tip-Vector3.UP*(hi-.83),1.66,hi-1.17,hi-.3,1.66,lamp,LIGHT)
					else:
						_eaves(batch,at,w,d,hi,lamp)
				if lod < 2:
					_part(batch, at, w + 1.6, hi - 1.7, hi, d + 1.6, COPPER if kind == 5 else ALLOY, GRATE)
					_part(batch, at, w + 1.8, hi - 1.1, hi - .8, d + 1.8, lamp, LIGHT)
					for side: float in [-1., 1.]:
						var shaft := at + Vector3(side * w * .36, 0., 0.)
						_part(batch, shaft, 1.5, lo, hi + .8, d + .87, IRON, GRATE)
						if lod == 0:
							_part(batch, shaft, .27, lo, hi + .98, d + 1.02, ALLOY)
							_part(batch, shaft, 1.61, hi - 3.9, hi - 3.59, d + 1.1, lamp, LIGHT)
				w -= 4.6+style
				d -= 4.4+style
			if kind == 0 and not landmark:
				if style == 1:
					_part(batch,at,w*.82,top,top+16.,d*.83,ALLOY,TAPER)
					_part(batch,at,w*.49,top+15.,top+15.44,d*.51,lamp,LIGHT)
					top += 16.
				elif style == 2:
					for sx: float in [-1.,1.]:
						var edge := at+Vector3.RIGHT*w*.405*sx
						var h := 29.+sign_x*sx*9.
						_part(batch,edge,7.,top,top+h,d*.73,ALLOY,FIN)
						if lod < 2:
							_part(batch,edge,1.71,top+h-1.,top+h,d*.18,lamp,LIGHT)
				_rooftop(batch, at, top, w + 4.6, lamp, lod)
			elif kind == 5 and not landmark:
				_part(batch,at,w+6.,top,top+6.3,d+6.,JADE,TAPER)
				_part(batch,at,w*.68,top+6.3,top+7.1,d*.68,BRASS)
				if lod < 2:
					_part(batch,at,w*.61,top+7.1,top+11.1,d*.56,lamp,6)
					_part(batch,at,w*.73,top+11.1,top+15.6,d*.69,JADE,TAPER)
					_part(batch,at,w*.79,top+11.1,top+11.46,d*.77,lamp,LIGHT)
					for sx: float in [-1.,1.]:
						_part(batch,at+Vector3.RIGHT*sx*w*.17,2.1,top+15.6,top+23.,2.1,BRASS,FIN)
		1:
			_part(batch, at, w, base, top, d, lamp, 2)
			if lod == 0:
				_catwalks(batch,at,w,d,base,top,p)
				_jambs(batch,at,w,d,base,top,kind,3)
				for sx: float in [-1.,1.]:
					var column := at+Vector3.RIGHT*sx*w*.36
					_part(batch,column,2.,base,top+3.,d+3.,COPPER,GRATE)
					_part(batch,column,2.4,top-1.41,top+.53,d+3.45,IRON)
					_part(batch,column,2.55,top-.75,top-.34,d+3.6,lamp,LIGHT)
					for j in 3:
						var pipe := column+Vector3.RIGHT*(j-1)*.61
						_part(batch,pipe,.43,base,top+1.7,d+3.78,ALLOY)
				for i in range(5,stories,6):
					var y := base+4.*i
					_part(batch,at,w+2.1,y-.73,y+.14,d+2.1,IRON,GRATE)
					_part(batch,at,w+2.34,y-.26,y+.05,d+2.31,BRASS)
			if landmark: return
			_part(batch,at,w*.87,top,top+7.,d*.82,IRON,TAPER)
			# Exhaust towers have a service stair core and shared crossfeed.
			# Offsetting the kiln house leaves the opposite flank exposed.
			var penthouse := at+Vector3(w*.14*sign_x,0.,-d*.27)
			var lintel := top+12.+style*3.
			_part(batch,penthouse,w*.47,top,lintel,d*.19,ALLOY,GRATE)
			if lod < 2:
				_part(batch,penthouse,w*.48,lintel-.95,lintel+.2,d*.2,IRON)
				_part(batch,penthouse,w*.41,lintel-1.4,lintel-.99,d*.201,lamp,LIGHT)
				for j in 3:
					var baffle := penthouse+Vector3.RIGHT*(j-1)*w*.128
					_part(batch,baffle,w*.109,lintel,lintel+2.7,d*.17,COPPER,TAPER)
			for i in 2+style:
				var sx := (i/float(style+1)-.5)*sign_x
				var stack := at + Vector3(w*.51*sx,0.,d*sx*.33)
				var end := top + 24. + (style+2.)*i*2.8
				_part(batch,stack,7.1,top,end,7.1,COPPER,TAPER)
				if lod < 2:
					_part(batch,stack,7.46,top+5.,top+9.,7.46,IRON,GRATE)
					_part(batch,stack,5.73,end-11.,end-8.,5.73,IRON,GRATE)
					_part(batch, stack, 5., end - 3., end, 5., IRON)
					_part(batch, stack, 5.1, end - 2., end - 1.3, 5.1, lamp, LIGHT)
					_part(batch, stack, .64, end, end + .8, .64, Color("ff311c"), BEACON)
					if lod == 0:
						var tip := stack+Vector3.UP*(end-5.)
						var link := penthouse+Vector3.UP*(lintel-1.8)+Vector3.RIGHT*sx*w*.41
						batch.beam(link,tip,1.14,1.37,_ink(IRON,GRATE),_surface)
						_part(batch,stack,6.23,end-5.54,end-4.72,6.23,ALLOY)
		2:
			_part(batch, at, w * .67, base, top, d, lamp, 3)
			if lod == 0:
				_jambs(batch,at,w*.67,d,base,top,kind,3)
				_catwalks(batch,at,w*.67,d,base,top-48.,p)
			for i: float in [-1.,1.]:
				var flank := at + Vector3(i * w * .42, 0, 0)
				var end := top - 28. + 20. * i*sign_x
				_part(batch, flank, w * .18, base, end, d - 3., lamp, 3)
				_part(batch, flank, w * .18, end, end+16., d - 3., ALLOY, TAPER)
				if lod < 2:
					_part(batch, flank, 1.7, base, end + 7., d + .9, CERAMIC)
					_part(batch, flank, .56, base + 3., end + 6., d + 1.2, lamp, LIGHT)
					# Porcelain fins step down toward the mechanical shoulder.
					for j in 3:
						var blade := at+Vector3.RIGHT*i*w*(.165+.063*j)
						var tip := top+9.-j*5.
						_part(batch,blade,1.23,base,tip,d+2.6-j*.62,CERAMIC)
						if lod == 0:
							_part(batch,blade,.29,tip-18.,tip+.05,d+2.83-j*.62,lamp,LIGHT)
				if lod == 0:
					for j in range(11,stories-11,16):
						var panel := flank+Vector3.RIGHT*5.21*i
						_part(batch,panel,1.43,base+j*4.-2.,base+j*4.+2.,d-1.8,IRON,GRATE)
			if landmark: return
			var height := 22.+style*13.
			_part(batch, at, w * .49, top, top+height, d * .89, ALLOY, TAPER)
			if lod < 2:
				_part(batch, at, w*.33, top+height-2., top+height-1.46, d*.58, lamp, LIGHT)
				_part(batch, at, w*.315, top+height-1.4, top+height+.31, d*.59, IRON)
				for s: float in [-1.,1.]:
					var foot := at+Vector3.BACK*s*d*.45+Vector3.UP*top
					batch.beam(foot,foot-Vector3.BACK*s*d*.19+Vector3.UP*height,1.7,.85,glow,_surface)
			top += height
		3:
			# Recessed hotel corridor joins the wings on every landing.
			_part(batch, at, 40., base, top, 40., lamp, 4)
			for i in [-1, 1]:
				var wing := at + Vector3(w * .33 * i, 0, 0)
				_part(batch, wing, w * .34, base, top, d, lamp, 4)
				if lod < 2:
					if not landmark: _part(batch, wing, w*.31,top,top+12.,d*.91,IRON,TAPER)
					_part(batch, wing, .55, base + 1., top, d + .32, lamp, LIGHT)
					if lod == 0:
						for floor_index in range(2,stories-4,4+style):
							var edge := base+4.*floor_index
							_part(batch,wing,w*.37,edge-.74,edge+.15,d+1.68,IRON,GRATE)
							_part(batch,wing,w*.37+.1,edge-.25,edge-.04,d+1.89,lamp,LIGHT)
			_part(batch, at, w + 2., top - 16., top - 4., d + 1.5, lamp, 3)
			_part(batch, at, w * .42, top - 28., top - 16., d * .63, IRON, GRATE)
			if lod < 2:
				_part(batch,at,w+2.3,top-16.,top-15.56,d+1.8,lamp,LIGHT)
				_part(batch,at,w+2.45,top-4.5,top-4.,d+1.98,ALLOY)
				if not landmark and style == 1:
					# Steel half-hoops connect the two upper bars.
					for s: float in [-1.,1.]:
						var pivot := at+Vector3(0.,top+4.,s*d*.27)
						var last := pivot+Vector3.RIGHT*.31*w
						for j in 8:
							var angle := PI*(j+1.)/8.
							var next := pivot+Vector3(cos(angle)*.31*w,sin(angle)*(12.+style*5.),0.)
							batch.beam(last,next,2.47,2.32,_ink(ALLOY,SHELL),_surface)
							var bias := Vector3.BACK*s*1.26
							batch.beam(last+bias,next+bias,.32,.67,glow,_surface)
							last = next
				elif not landmark:
					var deck := top+9.+style*2.
					_part(batch,at,w*.69,top+4.,deck,d*.43,lamp,3)
					_part(batch,at,w*.72,deck,deck+1.,d*.48,IRON)
					_part(batch,at,w*.74,deck-.32,deck,d*.51,lamp,LIGHT)
					if style == 2:
						for j in 3:
							var vane := at+Vector3.RIGHT*(j-1)*w*.134
							_part(batch,vane,4.7,deck,deck+14.+j*5.,d*.29,ALLOY,FIN)
		4:
			_terraces(batch,at,p,lod,style,sign_x,landmark)
	if kind == 2:
		_rooftop(batch, at, top, w * .37, lamp, lod)

func _terraces(batch, at: Vector3, p: Plot, lod: int, style: int, facing: float, landmark: bool) -> void:
	# Offset slabs, stepped winter gardens and projecting sunrooms all
	# enclose the 38 x 38 m playable floor through to the top landing.
	var steps := mini(6,2+floori(p.stories*.11))
	var top := p.deck+4.*p.stories
	var tint := p.lamp
	for i in steps:
		var lo := p.deck+4.*floorf(p.stories*i/float(steps))
		var hi := p.deck+4.*floorf(p.stories*(i+1)/float(steps))
		var t := i/float(steps-1)
		var shift := facing*(-1. if i%2 else 1.)
		var w := p.width-2.-(14.*t if style == 0 else 5.)
		var d := p.depth-2.-(11.*t if style == 0 else 5.)
		var offset := Vector3(shift*3.7,0.,0.) if style == 1 else (
				Vector3(facing*2.9,0.,shift*4.1) if style == 2 else Vector3.ZERO)
		var block := at+offset
		_part(batch,block,w,lo,hi,d,tint,5)
		if lod == 2: continue
		var stone := CERAMIC if style != 1 else JADE
		_part(batch,block,w+3.6,hi-1.01,hi+.08,d+5.61,stone)
		if i%2 == 1 or i == steps-1:
			_part(batch,block,w+3.1,hi-1.27,hi-.93,d+5.32,tint,LIGHT)
		if style == 2:
			var porch := block-Vector3.RIGHT*shift*w*.5
			_part(batch,porch,8.,lo,hi,d*.72,tint,3)
			_part(batch,porch,8.31,hi-.85,hi+.21,d*.74,IRON,GRATE)
		if lod == 0:
			_catwalks(batch,block,w,d,lo,hi,p)
			_jambs(batch,block,w,d,lo,hi-.15,4,5)
			# Plant the exposed edge. The neighbouring floor can project
			# over the opposite one, so its own recess stays clear.
			var edge := block+Vector3.BACK*shift*(d*.5+1.39)
			for j in 3:
				var pot := edge+Vector3.RIGHT*(j-1.)*w*.32
				var length := w*(.285 if j != 1 else .216)
				_part(batch,pot,length,hi,hi+.74,2.16,IRON)
				_part(batch,pot,length-.41,hi+.67,hi+1.2+.53*((j+i)%3),1.83,FERN,VERDURE)
				if j == 1:
					_part(batch,pot+Vector3.BACK*shift*.98,length,hi+.65,hi+.78,.37,tint,LIGHT)
	var core := at+Vector3.RIGHT*p.width*(.21*facing if style == 1 else -.14*facing)
	var width := 5. if style != 0 else 3.
	var end := top+(2. if landmark else 7.+style*4.)
	_part(batch,core,width,p.deck,end,p.depth+1.,JADE,GRATE)
	if lod == 2: return
	_part(batch,core,.39,p.deck+3.,end-1.,p.depth+1.32,tint,LIGHT)
	if landmark: return
	var shed := at+Vector3.RIGHT*facing*(8. if style != 1 else -8.)
	_part(batch,shed,23.,top,top+8.,27.,tint,3)
	_part(batch,shed,26.,top+8.,top+14.,31.,JADE,TAPER)
	_part(batch,shed,26.2,top+7.71,top+8.,31.4,tint,LIGHT)
	if lod == 0:
		for j in 5:
			var rib := shed+Vector3.RIGHT*(j-2.)*5.
			_part(batch,rib,.63,top,top+8.,28.,CERAMIC)

func _eaves(batch, at: Vector3, w: float, d: float, h: float, lamp: Color) -> void:
	_part(batch,at,w+5.14,h-1.9,h+.74,d+5.14,JADE,TAPER)
	_part(batch,at,w+5.32,h-2.2,h-1.9,d+5.32,BRASS)
	_part(batch,at,w+4.83,h-2.47,h-2.2,d+4.83,lamp,LIGHT)
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			var pier := at+Vector3(sx*w*.5,h-1.94,sz*d*.5)
			var tip := pier+Vector3(sx*4.4,2.3,sz*4.4)
			batch.beam(pier,tip,1.74,1.32,_ink(COPPER,SHELL),_surface)
			batch.beam(pier-Vector3.UP*.72,tip-Vector3.UP*.72,.74,.32,_ink(BRASS,SHELL),_surface)
			batch.beam(tip-Vector3.UP*.6,tip-Vector3.UP*2.4,.33,.33,_ink(lamp,LIGHT),_surface)

func _bridge(batch, at: Vector3, across_x: bool, lamp: Color, lod: int) -> void:
	var along := Vector3.RIGHT if across_x else Vector3.BACK
	var across := Vector3.BACK if across_x else Vector3.RIGHT
	batch.box(at + Vector3.UP * 22.62, along * 29.2 + across * 6.2 + Vector3.UP * 4.2, _ink(lamp, 3), _surface)
	for y in [20.51, 24.58]:
		batch.box(at + Vector3.UP * y, along * 29.2 + across * 7.25 + Vector3.UP * .57, _ink(IRON, GRATE), _surface)
	for side in [-1., 1.]:
		var edge: Vector3 = at + across * side * 3.35
		batch.box(edge + Vector3.UP * 20.18, along * 29.2 + across * .18 + Vector3.UP * .13, _ink(lamp, LIGHT), _surface)
		if lod == 0:
			for i in 8:
				var a := edge + along * (-14.4 + 3.6 * i) + Vector3.UP * (20.71 if i % 2 else 24.5)
				var b := a + along * 3.6 + Vector3.UP * (3.79 if i % 2 else -3.79)
				batch.beam(a, b, .33, .36, _ink(ALLOY, SHELL), _surface)
