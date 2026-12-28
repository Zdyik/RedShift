extends Node3D
## One east-west induction rail every four blocks. Cross traffic uses
## separate altitudes, below the guideway and above the pedestrian bridges.
const Forge = preload("res://scripts/relay_forge.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const FINISH = preload("res://shaders/vesper/transit.gdshader")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const INK := Color("162230")
const GUN := Color("415567")
const METAL := Color("899da5")
const IVORY := Color("dbd5c3")
const ICE := Color("89f4ff")
const STOP := Color("ff3220")
const GOLD := Color("ffad46")
const LINES := [ICE, GOLD, Color("c3d5ff"), Color("ff73c1"), Color("83ffac"), Color("ffcb73")]
const PAINT := [Color("d98924"), Color("294459"), Color("c84d28"), Color("d1dada"),
		Color("326671"), Color("785668"), Color("345462"), Color("e7b657")]
const BLOCK := float(Plan.BLOCK)
const TRACK := BLOCK * 4.0
const AIR_RANGE := 310.0
const COACH := 14.4
const CARS := 6
const BAY_SCALE := Vector3(0.79, 1.0, 1.0)
const AT_REST := 0.74
const SUPPORTS := [32.,82.,110.,160.]
const Fleet = preload("res://scripts/vesper/transit_fleet.gd")
const Rail = preload("res://scripts/vesper/transit_rail.gd")
var _rail := Rail.new()
var _surface := ShaderMaterial.new()
var _elapsed := 0.0
var _fleet: Fleet
var _metro: MultiMesh
var _cabs: MultiMesh
var _express: MultiMesh
var _fairings: MultiMesh
var _parked: MultiMesh
var _stands: Array[Transform3D] = []
var _liveries: Array[Color] = []
var _park_center := Vector2i.MAX
var _park_origin := Vector2i.MAX
static var _roof_ink: ImageTexture


func _init() -> void:
	_surface.shader = FINISH
	_surface.set_shader_parameter("patina",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	_surface.set_shader_parameter("brushing",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	if not _roof_ink: _roof_ink = _taxi_mark()
	_surface.set_shader_parameter("roof_ink",_roof_ink)


# One small monochrome print shared by the entire cab fleet. Set the
# letters directly into the lamp diffuser, including its weathering.
static func _taxi_mark() -> ImageTexture:
	var stock: FontFile = preload("res://assets/fonts/world/Rajdhani.ttf")
	var size := Vector2i(134,0)
	var rid: RID = stock.get_rids()[0]
	var server := TextServerManager.get_primary_interface()
	var sheet := Image.create_empty(512,128,false,Image.FORMAT_LA8)
	for i in 4:
		var glyph := server.font_get_glyph_index(rid,size.x,"TAXI".unicode_at(i),0)
		stock.render_glyph(0,size,glyph)
		var page := stock.get_glyph_texture_idx(0,size,glyph)
		var rect := Rect2i(stock.get_glyph_uv_rect(0,size,glyph))
		var image := stock.get_texture_image(0,size,page).get_region(rect)
		image.convert(Image.FORMAT_LA8)
		var mid := Vector2i(127+i*90,64)
		sheet.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),mid-image.get_size()/2)
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)


func build(batch, cell: Vector2i, district: int, lod: int) -> void:
	if lod == 0:
		_parking_bays(cell, batch, Vector2i.ZERO, 0)
	if cell.y % 4 != 0 or cell.y == -Plan.LIMIT:
		return
	if lod == 0:
		_rail.structure(batch.root,_surface,SUPPORTS,BLOCK)
	var stripe: Color = LINES[district]
	# Beyond the breakwater the same line continues over water. Keep the
	# last approach longer than the maximum distance of a visible train.
	if cell.x == -Plan.LIMIT or cell.x == Plan.LIMIT - 1:
		var dir := -1.0 if cell.x < 0 else 1.0
		var bank := 0.0 if dir < 0 else BLOCK
		var sea := bank + dir * 448.0
		batch.box(Vector3(sea, 11.81, 0), Vector3(896., 1.04, 2.9), GUN)
		for side: float in [-1.0, 1.0]:
			batch.box(Vector3(sea, 12.24, 1.46 * side), Vector3(896., 0.47, 0.41), INK)
			batch.box(Vector3(sea, 12.18, 1.67 * side), Vector3(896., 0.093, 0.04), stripe, batch.glow)
		for i in 11:
			var x := bank + dir * (i * 80.0 + 36.0)
			batch.box(Vector3(x, -15.0, 0), Vector3(2.86, 52.67, 2.6), GUN)
			batch.box(Vector3(x, 10.63, 0), Vector3(6.8, 1.42, 3.5), INK)
			batch.box(Vector3(x, 9.35, 0), Vector3(2.92, 0.19, 2.66), STOP, batch.glow)
	batch.box(Vector3(Plan.MID, 11.81, 0), Vector3(BLOCK, 1.04, 2.9), GUN)
	for side: float in [-1.0, 1.0]:
		batch.box(Vector3(Plan.MID, 12.24, 1.46 * side), Vector3(BLOCK, 0.47, 0.41), INK)
		batch.box(Vector3(Plan.MID, 12.18, 1.67 * side), Vector3(BLOCK, 0.093, 0.04), stripe, batch.glow)
		if lod == 0:
			batch.box(Vector3(Plan.MID, 11.21, 0.91 * side), Vector3(BLOCK, 0.22, 0.33), METAL)
			batch.box(Vector3(Plan.MID, 11.57, 1.48 * side), Vector3(BLOCK, 0.13, 0.11), METAL)
			for bay in int(BLOCK/8.):
				var x := 4.0 + bay * 8.0
				batch.box(Vector3(x, 11.67, 1.51 * side), Vector3(0.24, 0.66, 0.16), INK)
				batch.box(Vector3(x, 11.24, 1.25 * side), Vector3(1.26, 0.16, 0.27), GOLD, batch.glow)
	for x: float in SUPPORTS:
		# Keep the full 16 m road clear, including the two axial walking routes.
		batch.box(Vector3(x, 10.98, 0), Vector3(1.42, 0.71, 18.96), GUN)
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(x, 0, 8.95 * side)
			batch.box(foot + Y * 5.42, Vector3(1.14, 10.84, 1.04), GUN)
			batch.beam(foot + Y * 6.53, Vector3(x, 10.78, side * 4.0), 0.94, 0.86, METAL)
			if lod != 0:
				continue
			batch.box(foot + Y * 0.77, Vector3(1.64, 1.54, 1.5), INK)
			batch.solid(foot + Y * 5.4, Vector3(1.64, 10.8, 1.5))
			for h: float in [0.24, 1.29, 1.49]:
				batch.box(foot + Y * h, Vector3(1.68, 0.064, 1.53), GOLD if h < 1.4 else METAL)
			batch.box(foot + Y * 7.0, Vector3(1.44, 0.55, 1.33), INK)
			batch.box(foot + Y * 5.42 + Z * side * 0.56, Vector3(0.64, 7.64, 0.17), INK)
			for direction: float in [-1.0, 1.0]:
				batch.box(foot + Y * 4.29 + X * 0.58 * direction,
						Vector3(0.08, 4.65, 0.12), stripe, batch.glow)
				batch.box(foot + Y * 5.08 + X * 0.47 * direction + Z * 0.54 * side,
						Vector3(0.13, 6.87, 0.15), METAL)
				for lift: float in [2.79, 5.91, 8.98]:
					batch.box(foot + Y * lift + X * 0.47 * direction + Z * 0.54 * side,
							Vector3(0.16, 0.12, 0.19), INK)
		if lod == 0:
			for offset: float in [-5.72, -2.43, 2.43, 5.72]:
				batch.box(Vector3(x, 10.61, offset), Vector3(1.11, 0.15, 0.32), ICE, batch.glow)


func _group(label: String, geometry: Mesh, material: Material, count: int) -> MultiMesh:
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_custom_data = true
	pool.mesh = geometry
	pool.instance_count = count
	pool.visible_instance_count = 0
	var fleet := MultiMeshInstance3D.new()
	fleet.name = label
	fleet.multimesh = pool
	fleet.material_override = material
	fleet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fleet)
	return pool


# Build one group under the transfer panel. Pools have zero visible
# instances until update_view supplies real poses, and the clock stays put.
var _cars: Fleet.Models
var _model_index := 0

func warm_next() -> void:
	if _parked: return
	if _model_index < Fleet.TYPES.size()*2:
		if not _cars: _cars=Fleet.Models.new()
		_cars.build(Fleet.TYPES[_model_index/2],0,_model_index%2==1)
		_model_index+=1
	elif not _fleet:
		_fleet = Fleet.new(_group,_surface,_cars)
		_cars=null
	elif not _metro: _metro = _group("InductionExpress", _saloon(), _surface, 72)
	elif not _cabs: _cabs = _group("CabFairings", _nose(), _surface, 24)
	elif not _express: _express = _group("Line03", _rail.coach(COACH), _surface, 18)
	elif not _fairings: _fairings = _group("Streamliners", _rail.cab(), _surface, 6)
	else: _parked = _group("ChargingBays", _berth(), _surface, 100)

func update_view(local_player: Vector3, origin_cell: Vector2i, delta: float) -> void:
	while not _parked: warm_next()
	var at := Plan.cell_at(local_player, origin_cell)
	if _park_center != at or _park_origin != origin_cell:
		_park_center = at
		_park_origin = origin_cell
		_stands.clear()
		_liveries.clear()
		var count := 0
		for i in range(-2, 3):
			for j in range(-2, 3):
				var cell := at + Vector2i(i, j)
				if Plan.valid(cell):
					count = _parking_bays(cell, null, origin_cell, count)
		_parked.visible_instance_count = count
	for i in _stands.size():
		var d2 := _stands[i].origin.distance_squared_to(local_player)
		_fleet.submit(0,_stands[i],d2,_liveries[i],false)
	_elapsed += delta
	var origin := Plan.offset(origin_cell)
	var observer := origin + local_player
	_trains(observer, origin)
	_airways(observer, origin)
	_fleet.finish()


func _trains(observer: Vector3, origin: Vector3) -> void:
	var near_count := 0
	var far_count := 0
	var line := roundi(observer.z / TRACK)
	for row in range(line - 1, line + 2):
		var z := row * TRACK
		if absf(z) >= Plan.HALF or absf(z - observer.z) > 470.0:
			continue
		var direction := 1.0 if row % 2 == 0 else -1.0
		# The first train enters the arrival crossing as the city opens.
		var anchor := direction * (_elapsed * 24.0 - 53.0) + row * 123.3
		var nearest := roundi((observer.x - anchor) / 352.0)
		for i in range(nearest - 1, nearest + 2):
			var train_x := anchor + i * 352.0
			var dx := maxf(0., absf(train_x-observer.x)-COACH*CARS*.5)
			var close := dx*dx + (z-observer.z)*(z-observer.z) < 128.*128.
			var coach := _express if close else _metro
			var cab := _fairings if close else _cabs
			var count := near_count if close else far_count
			var center := Vector3(train_x,13.56 if close else 12.55,z) - origin
			var axes := Basis.from_scale(Vector3(1.,1.,1.09) if close else Vector3(1.,1.07,1.))
			for car in CARS:
				var delta_x := (car - (CARS - 1) * 0.5) * COACH
				var index := count * CARS + car
				coach.set_instance_transform(index,Transform3D(axes,center + X*delta_x))
				coach.set_instance_custom_data(index,Color(1,1,1,fposmod(car*.618+i*.29,1.)))
			for end in 2:
				var sign_x := 1.0 if end else -1.0
				var front := center + X * sign_x * (COACH * CARS * 0.5 - (.15 if close else 0.))
				var turn := Basis(Y,0.0 if end else PI)*axes
				cab.set_instance_transform(count*2+end,Transform3D(turn,front))
				cab.set_instance_custom_data(count*2+end,ICE if sign_x == direction else STOP)
			if close: near_count += 1
			else: far_count += 1
	_metro.visible_instance_count = far_count*CARS
	_cabs.visible_instance_count = far_count*2
	_express.visible_instance_count = near_count*CARS
	_fairings.visible_instance_count = near_count*2


func _airways(observer: Vector3, origin: Vector3) -> void:
	for axis in 2:
		var along := X if axis == 0 else Z
		var across := Z if axis == 0 else X
		var road := roundi(observer.dot(across) / BLOCK)
		for line in range(road - 2, road + 3):
			for layer in 2:
				var height := (7.2 + axis * 2.18) if not layer else (51.8 + axis * 4.4)
				var gap := 56.0 if not layer else 92.0
				for direction: float in [-1.0, 1.0]:
					var turn := Basis(Y, (-PI * 0.5 if not axis else PI) + (PI if direction < 0.0 else 0.0))
					var lateral := line * BLOCK + direction * (2.57 if not axis else -2.57)
					var offset := lateral - observer.dot(across)
					if absf(offset) > AIR_RANGE:
						continue
					# The integer index follows each vehicle across block loads and
					# origin shifts. Within a lane, every car has the same speed.
					var key := line * 5.731 + axis * 19.76 + layer * 26.28 + direction * 5.163
					var base := direction * _elapsed * (17.0 + layer * 16.0 + sin(key) * 2.5) + cos(key) * gap
					var reach := sqrt(AIR_RANGE * AIR_RANGE - offset * offset)
					var at := observer.dot(along) - base
					var start := floori((at - reach) / gap)
					var stop := ceili((at + reach) / gap)
					for id in range(start, stop + 1):
						var seed := id * 7.37 + key
						var route := (id + 0.23 * sin(seed * 2.87)) * gap
						if absf(route - at) > reach:
							continue
						var pos := along * (base + route) + across * lateral - origin
						pos.y = height + 0.092 * sin(seed + _elapsed * 2.25)
						var stretch := 1.0 + 0.18 * cos(seed * 1.74)
						var pose := Transform3D(turn.scaled_local(Vector3(1, 1, stretch)), pos)
						var color: Color = PAINT[posmod(id + line * 3 + axis + layer, PAINT.size())]
						var slot := posmod(id+line*3+axis+layer,Fleet.TYPES.size())
						var separation := pos+origin-observer
						_fleet.submit(slot,pose,separation.length_squared(),color,true)


# One shared list of placements drives the streamed collision shapes and
# a single MultiMesh for the nearby kerbs. The local +X side is the kerb.
func _parking_bays(cell: Vector2i, batch, origin: Vector2i, count: int) -> int:
	for side in 4:
		var key := hash(Vector3i(cell.x, cell.y, side + 512))
		var opposite := side == 2 and Plan.STOPS.has(cell + Vector2i.RIGHT)
		if not opposite and posmod(key, 5) >= 2:
			continue
		var along := 30.0 + posmod(key >> 4, 14)
		if key & 256 or (side == 0 and Plan.STOPS.has(cell)):
			along = BLOCK - along
		if opposite:
			along = BLOCK-37.
		var axes := Basis(Y, side * PI * 0.5)
		var at := Plan.CENTRE + axes * Vector3(6.7-Plan.MID, 0, along - Plan.MID)
		if batch:
			# Flat bonnet, higher cabin, and the payment terminal at the tail.
			batch.solid(at + Y * 0.49, (axes * Vector3(2.18, 0.98, 4.73)).abs())
			batch.solid(at + Y * 1.25 + axes.z * 0.18, (axes * Vector3(1.38, 0.56, 2.43)).abs())
			batch.solid(at + axes * Vector3(0.82, 0.82, 3.12), (axes * Vector3(0.47, 1.64, 0.43)).abs())
		else:
			var pose := Transform3D(axes.scaled_local(BAY_SCALE), at + Y * AT_REST + Plan.offset(cell - origin))
			_parked.set_instance_transform(count, pose)
			var tint: Color = PAINT[0 if opposite else posmod(key >> 13, PAINT.size())]
			_parked.set_instance_custom_data(count,tint)
			_stands.append(Transform3D(axes.scaled_local(Vector3(.811,1.,1.066)),pose.origin))
			_liveries.append(tint)
		count += 1
	return count


func _berth() -> ArrayMesh:
	var f := Forge.new()
	# The parked Wren uses the same body as the aerial taxi. The induction
	# pad, permanent cable and removable roof light belong to its stand.
	f.paint(INK, 0.36, 0.27, 0.0, Forge.GOODS)
	f.panel(Vector3(0, 0.014 - AT_REST, 0.32), Vector2(3.0, 6.72), Basis(X, -PI * 0.5))
	f.paint(INK, 0.29, 0.21)
	f.bevel(Vector3(0, 0.863, 0.04), Vector3(.815, .183, .409), Basis.IDENTITY, 0.036)
	f.paint(GOLD, 0.25, 0.11, 1.54, Forge.SCREEN)
	for side: float in [-1., 1.]:
		f.panel(Vector3(0, .866, .206 * side + .04), Vector2(.729, .141),
				Basis(Y, 0.0 if side > 0.0 else PI))
	# The charging terminal faces up the street. The cable ends at the tail.
	var port := Vector3(1.04, -AT_REST, 3.12)
	f.paint(GUN, 0.34, 0.32)
	f.bevel(port + Y * 0.814, Vector3(0.51, 1.61, 0.36), Basis.IDENTITY, 0.071)
	f.paint(INK, 0.38, 0.46)
	f.bevel(port + Y * 0.141, Vector3(0.59, 0.28, 0.429))
	f.bevel(port + Y * 1.24, Vector3(0.569, 0.612, 0.437))
	f.paint(ICE, 0.29, 0.17, 2.46)
	f.box(port + Y * 1.572, Vector3(0.484, 0.033, 0.366))
	for i in 5:
		f.paint(Color("69ffc7"), 0.32, 0.2, 1.61 if i < 4 else 0.14)
		f.box(port + Vector3(0, 1.106 + i * 0.072, 0.221), Vector3(0.322, 0.042, 0.023))
	f.paint(GOLD, 0.32, 0.34)
	f.box(port + Y * 0.381, Vector3(0.528, 0.11, 0.37))
	f.paint(INK, 0.41, 0.12)
	f.pipe([port + Vector3(-0.23, 1.03, -0.12), Vector3(0.595, 0.129, 2.87),
			Vector3(0.537, -0.286, 2.733), Vector3(0.49, -0.372, 2.633),
			Vector3(0.48, -0.34, 2.537), Vector3(0.487, -0.194, 2.36)], 0.044)
	f.paint(GOLD, 0.34, 0.17)
	f.rod(Vector3(0.49, -0.184, 2.252), Vector3(0.49, -0.21, 2.476), 0.076)
	# Meter shroud, cooling vents, cable gland and retaining screws.
	f.paint(METAL,.29,.73)
	f.bevel(port+Vector3(0,1.514,.228),Vector3(.533,.029,.093))
	for s: float in [-1.,1.]:
		for k in 8:
			f.box(port+Vector3(.254*s,.534+k*.041,0),Vector3(.028,.018,.244),Basis(Z,.34*s))
		for y: float in [.997,1.483]:
			var bolt := port + Vector3(.218*s,y,.217)
			f.rod(bolt,bolt+Z*.019,.018,-1.,6)
	f.paint(GOLD,.37,.32)
	f.rod(port+Vector3(-.248,1.033,-.121),port+Vector3(-.349,.962,-.139),.068,.045,12)
	return f.mesh()


func _saloon() -> ArrayMesh:
	var f := Forge.new()
	f.paint(IVORY, 0.27, 0.41)
	f.bevel(Vector3(0, 1.83, 0), Vector3(14.08, 3.47, 3.36), Basis.IDENTITY, 0.32)
	f.paint(INK, 0.38, 0.49)
	f.box(Vector3(0, 0.29, 0), Vector3(13.84, 0.53, 3.51))
	f.box(Vector3(0, 1.73, 0), Vector3(COACH, 2.8, 2.82))
	f.box(Vector3(0, 2.11, 0), Vector3(14.05, 1.69, 3.41))
	f.paint(GUN, 0.34, 0.63)
	f.box(Vector3(0, 3.61, 0), Vector3(9.6, 0.23, 2.28))
	for side: float in [-1.0, 1.0]:
		var face := Basis(Y, 0.0 if side > 0 else PI)
		f.paint(Color("b22e1d"), 0.31, 0.27)
		f.box(Vector3(0, 0.88, 1.692 * side), Vector3(14.03, 0.69, 0.086))
		f.paint(GOLD, 0.19, 0.31, 2.4)
		f.box(Vector3(0, 1.21, 1.735 * side), Vector3(14.0, 0.098, 0.021))
		f.paint(ICE, 0.23, 0.27, 2.1)
		f.box(Vector3(0, 0.18, 1.76 * side), Vector3(13.79, 0.12, 0.031))
		f.paint(METAL, 0.23, 0.59)
		f.box(Vector3(0, 3.06, 1.688 * side), Vector3(13.86, 0.071, 0.09))
		for end: float in [-1.0, 1.0]:
			f.paint(INK, 0.27, 0.58)
			f.box(Vector3(6.16 * end, 0.76, 1.752 * side), Vector3(1.15, 0.29, 0.046))
			f.paint(METAL, 0.34, 0.49)
			for vent in 4:
				f.box(Vector3((5.785 + vent * 0.24) * end, 0.76, 1.78 * side),
						Vector3(0.096, 0.29, 0.037), Basis(Z, -0.48))
		for i in 7:
			var x := float(i - 3) * 1.96
			if i == 1 or i == 5:
				f.paint(GUN, 0.25, 0.41)
				f.box(Vector3(x, 1.85, 1.74 * side), Vector3(1.74, 2.63, 0.081))
				for d: float in [-1.0, 1.0]:
					f.paint(INK, 0.28, 0.32)
					f.panel(Vector3(x + d * 0.423, 1.84, 1.784 * side), Vector2(0.79, 2.42), face)
					f.paint(Color("ffcc83"), 0.19, 0.08, 1.98, Forge.WINDOWS)
					f.panel(Vector3(x + d * 0.424, 2.098, 1.789 * side), Vector2(0.56, 1.17), face)
			else:
				f.paint(Color("ffd49a"), 0.24, 0.12, 2.22, Forge.WINDOWS)
				f.panel(Vector3(x, 2.13, 1.71 * side), Vector2(1.69, 1.21), face)
	return f.mesh()


func _nose() -> ArrayMesh:
	var f := Forge.new()
	f.paint(IVORY, 0.24, 0.36)
	f.bevel(Vector3(1.14, 0.87, 0), Vector3(2.93, 1.51, 3.29), Basis.IDENTITY, 0.49)
	f.paint(INK, 0.12, 0.37, 0.0, Forge.GLASS)
	f.bevel(Vector3(0.85, 2.12, 0), Vector3(1.04, 3.11, 3.01), Basis(Z, 0.719), 0.32)
	f.paint(INK, 0.22, 0.48)
	f.box(Vector3(2.57, 0.878, 0), Vector3(0.146, 0.54, 2.57))
	f.paint(IVORY, 0.19, 0.08, 5.8, Forge.TINT)
	for side: float in [-1.0, 1.0]:
		f.box(Vector3(2.659, 0.87, side * 0.845), Vector3(0.049, 0.17, 0.67))
		f.box(Vector3(1.15, 0.84, side * 1.652), Vector3(1.89, 0.12, 0.039))
	return f.mesh()
