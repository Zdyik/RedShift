extends Node3D
## Rail guideways and a separate, streamed network of surface streets.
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
const Bridge=preload("res://scripts/vesper/motor_bridge.gd")
const Stack=preload("res://scripts/vesper/motor_stack.gd")
const Terminal=preload("res://scripts/vesper/motor_terminal.gd")
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Signals=preload("res://scripts/vesper/motor_signals.gd")
var _signals:Signals
const PARK_TYPES:=[0,1,4,5,7,8,9,10,11,12,15,16,17]
const BLOCK := float(Plan.BLOCK)
const TRACK := BLOCK * 4.0
const COACH := 14.4
const CARS := 6
const AT_REST := 0.74
const SUPPORTS := [32.,82.,110.,160.]
const Fleet = preload("res://scripts/vesper/transit_fleet.gd")
const Rail = preload("res://scripts/vesper/transit_rail.gd")
const Meridian = preload("res://scripts/vesper/skyrail.gd")
var high_line:=Meridian.new()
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
var _park_types:=PackedInt32Array()
var _bays:Array[MultiMesh]=[]
var _counts:=PackedInt32Array()
var flow:=Flow.new(Fleet.Models)
var physics_driven:=false
var rapid:=preload("res://scripts/vesper/motor_express.gd").new()
var _frustum:Array[Plane]=[]

func _init() -> void:
	_surface.shader = FINISH
	_surface.set_shader_parameter("patina",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	_surface.set_shader_parameter("brushing",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))

func build(batch, cell: Vector2i, district: int, lod: int) -> void:
	Bridge.build(batch,cell,district,lod)
	Stack.build(batch,cell,lod)
	Meridian.build(batch,cell,lod)
	if Plan.exchange(cell):Terminal.build(batch,cell,district,lod,Stack.Link.variant(cell))
	if lod == 0:
		_parking_bays(cell, batch, Vector2i.ZERO, 0)
		Signals.collision(batch,cell)
	if cell.y % 4 != 0 or cell.y == -Plan.LIMIT:
		return
	if lod == 0:
		_rail.structure(batch.root,SUPPORTS,BLOCK,cell)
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
			batch.box(Vector3(sea, 12.18, 1.67 * side), Vector3(896., 0.093, 0.04), stripe)
		for i in 11:
			var x := bank + dir * (i * 80.0 + 36.0)
			batch.box(Vector3(x, -15.0, 0), Vector3(2.86, 52.67, 2.6), GUN)
			batch.box(Vector3(x, 10.63, 0), Vector3(6.8, 1.42, 3.5), INK)
			batch.box(Vector3(x, 9.35, 0), Vector3(2.92, 0.19, 2.66), STOP, batch.glow)
	batch.box(Vector3(Plan.MID, 11.81, 0), Vector3(BLOCK, 1.04, 2.9), GUN)
	for side: float in [-1.0, 1.0]:
		batch.box(Vector3(Plan.MID, 12.24, 1.46 * side), Vector3(BLOCK, 0.47, 0.41), INK)
		batch.box(Vector3(Plan.MID, 12.18, 1.67 * side), Vector3(BLOCK, 0.093, 0.04), stripe)
		if lod == 0:
			batch.box(Vector3(Plan.MID, 11.21, 0.91 * side), Vector3(BLOCK, 0.22, 0.33), METAL)
			batch.box(Vector3(Plan.MID, 11.57, 1.48 * side), Vector3(BLOCK, 0.13, 0.11), METAL)
			for bay in int(BLOCK/8.):
				var x := 4.0 + bay * 8.0
				batch.box(Vector3(x, 11.67, 1.51 * side), Vector3(0.24, 0.66, 0.16), INK)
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
						Vector3(0.08, 4.65, 0.12), stripe)
				batch.box(foot + Y * 5.08 + X * 0.47 * direction + Z * 0.54 * side,
						Vector3(0.13, 6.87, 0.15), METAL)
				for lift: float in [2.79, 5.91, 8.98]:
					batch.box(foot + Y * lift + X * 0.47 * direction + Z * 0.54 * side,
							Vector3(0.16, 0.12, 0.19), INK)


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
	if _model_index < Fleet.Models.NAMES.size()*2:
		if not _cars: _cars=Fleet.Models.new()
		_cars.build(_model_index/2,0,_model_index%2==1)
		_model_index+=1
	elif not _fleet:
		_fleet=Fleet.new(_group,_cars)
		_cars=null
	elif not _metro: _metro = _group("InductionExpress", _saloon(), Rail.Stock.material(), 21*CARS)
	elif not _cabs: _cabs = _group("CabFairings", _rail.cab(false,true), Rail.Stock.material(), 42)
	elif not _express: _express = _group("Line03", _rail.coach(COACH), null, 18)
	elif not _fairings: _fairings = _group("Streamliners", _rail.cab(), Rail.Stock.material(), 6)
	elif not high_line.cars:
		high_line.prepare(_group,_saloon(true),_rail.cab(true,true),Rail.Stock.material(),
				_rail.coach(COACH,true),_rail.cab(true))
	else:
		_signals=Signals.new(_group)
		for t:int in PARK_TYPES:_bays.append(_group("ChargingBays%d"%t,_berth(t),_surface,100))
		_counts.resize(PARK_TYPES.size())
		_parked=_bays[0]

func update_view(local_player: Vector3, origin_cell: Vector2i, delta: float) -> void:
	while not _parked: warm_next()
	var camera:=get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye:=camera.global_position if camera else local_player
	if camera:_frustum=camera.get_frustum()
	else:_frustum.clear()
	var at := Plan.cell_at(local_player, origin_cell)
	if _park_center != at or _park_origin != origin_cell:
		_park_center = at
		_park_origin = origin_cell
		_counts.fill(0)
		_park_types.clear()
		_stands.clear()
		_liveries.clear()
		var count := 0
		for i in range(-2, 3):
			for j in range(-2, 3):
				var cell := at + Vector2i(i, j)
				if Plan.valid(cell):
					count = _parking_bays(cell, null, origin_cell, count)
		for j in _bays.size():_bays[j].visible_instance_count=_counts[j]
	for i in _stands.size():
		var pose:=_stands[i]
		pose.origin.y-=AT_REST
		var d2:=pose.origin.distance_squared_to(local_player)
		if d2<Flow.VIEW*Flow.VIEW and _in_frame(pose.origin):
			var address:=pose.origin+Plan.offset(origin_cell)
			_fleet.submit(_park_types[i],pose,pose.origin.distance_squared_to(eye),_liveries[i],0.,0.,hash(Vector3i(address.round())))
	_elapsed += delta
	var origin := Plan.offset(origin_cell)
	var observer := origin + local_player
	_trains(observer, origin)
	high_line.update(observer,origin,_elapsed,_frustum)
	_streets(observer,origin,delta,eye)
	rapid.render(flow,origin,observer,_fleet,_in_frame,eye)
	_fleet.finish()


func _trains(observer: Vector3, origin: Vector3) -> void:
	var near_count := 0
	var far_count := 0
	var line := roundi(observer.z / TRACK)
	for row in range(line - 1, line + 2):
		var z := row * TRACK
		if absf(z) >= Plan.HALF or absf(z - observer.z) > Meridian.SIGHT:
			continue
		var direction := 1.0 if row % 2 == 0 else -1.0
		# The first train enters the arrival crossing as the city opens.
		var anchor := direction * (_elapsed * 24.0 - 53.0) + row * 123.3
		var nearest := roundi((observer.x - anchor) / 352.0)
		for i in range(nearest - 3, nearest + 4):
			var train_x := anchor + i * 352.0
			var dx := maxf(0., absf(train_x-observer.x)-COACH*CARS*.5)
			if dx*dx + (z-observer.z)*(z-observer.z)>Meridian.SIGHT*Meridian.SIGHT:continue
			if absf(train_x)>Plan.HALF+896.-COACH*CARS*.5:continue
			var center := Vector3(train_x,13.56,z) - origin
			var outside:=false
			for plane in _frustum:
				if plane.distance_to(center)>COACH*CARS*.5+4.:
					outside=true
					break
			if outside:continue
			var close := dx*dx + (z-observer.z)*(z-observer.z) < 128.*128.
			var coach := _express if close else _metro
			var cab := _fairings if close else _cabs
			var count := near_count if close else far_count
			# Axle line and door spacing are invariant across the switch.
			var axes := Basis.from_scale(Vector3(1.,1.,1.09))
			for car in CARS:
				var delta_x := (car - (CARS - 1) * 0.5) * COACH
				var index := count * CARS + car
				coach.set_instance_transform(index,Transform3D(axes,center + X*delta_x))
				coach.set_instance_custom_data(index,Color(1,1,1,fposmod(car*.618+i*.29,1.)))
			for end in 2:
				var sign_x := 1.0 if end else -1.0
				var front := center + X * sign_x * (COACH * CARS * 0.5 - .15)
				var turn := Basis(Y,0.0 if end else PI)*axes
				cab.set_instance_transform(count*2+end,Transform3D(turn,front))
				cab.set_instance_custom_data(count*2+end,ICE if sign_x == direction else STOP)
			if close: near_count += 1
			else: far_count += 1
	_metro.visible_instance_count = far_count*CARS
	_cabs.visible_instance_count = far_count*2
	_express.visible_instance_count = near_count*CARS
	_fairings.visible_instance_count = near_count*2


func _in_frame(at:Vector3)->bool:
	# Godot culls a MultiMesh as a unit. A full vehicle, including its
	# projected wet-road light, fits inside this conservative bound.
	for plane in _frustum:
		if plane.distance_to(at)>6.6:return false
	return true

func _streets(observer:Vector3,origin:Vector3,delta:float,eye:Vector3):
	if not physics_driven:flow.update(observer,delta,rapid)
	_signals.update(flow,origin)
	var reach:=Flow.VIEW*Flow.VIEW
	for lane:Flow.Lane in flow.lanes.values():
		var rel:=observer-lane.base
		var side:=rel.dot(lane.right)
		if absf(side)>Flow.VIEW+Flow.CORNER:continue
		var along:=rel.dot(lane.ahead)
		for driver:Flow.Driver in lane.cars:
			if (driver.s-along)*(driver.s-along)+side*side>reach:continue
			var pose:=flow.pose(lane,driver)
			var d2:=pose.origin.distance_squared_to(observer)
			if d2>reach:continue
			pose.origin-=origin
			if not _in_frame(pose.origin):continue
			var travel:=driver.distance-driver.last_move*(1.-flow.accumulator/Flow.STEP)
			var paint:=_fleet.colours[driver.kind*6+driver.paint]
			paint.b+=2.*driver.dent
			var turn:=driver.turn if driver.s>BLOCK-41. else (driver.prior_turn if driver.s<Flow.CORNER+2. else 0)
			if turn!=0:
				# Preserve RGB, plate and wheel travel while sending the turn
				# signal and front axle lock through this same instanced draw.
				paint.r+=2. if turn<0 else 4.
				var s:=driver.s-driver.last_move*(1.-flow.accumulator/Flow.STEP)
				var arc:=Flow._arc(turn,driver.prior_offset,lane.lateral)
				var start:=s-(BLOCK-Flow.CORNER) if s>BLOCK*.5 else arc+s-Flow.CORNER
				var lock:=smoothstep(-1.75,1.3,minf(start,arc-start))
				paint.g+=2.*roundf(16.*lock)
			# Keep simulation distance relative to the player, but select
			# detail from the eye just as the elevated roads do.
			_fleet.submit(driver.kind,pose,pose.origin.distance_squared_to(eye),paint,-travel if driver.brake else travel,driver.speed,driver.serial)

# One shared list of placements drives the streamed collision shapes and
# a single MultiMesh for the nearby kerbs. The local +X side is the kerb.
func _parking_bays(cell: Vector2i, batch, origin: Vector2i, count: int) -> int:
	var berths := Vector4.ZERO
	for side in 4:
		if side%2==1 or Plan.arterial(cell+Vector2i.RIGHT*int(side==2),3):continue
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
		# Preserve the taxi stand at arrival. Ordinary kerbs favour short
		# passenger cars, while the enclosed court also takes freight.
		var bay:=posmod(key>>10,PARK_TYPES.size())
		if opposite:bay=0
		elif (key&3)==0:bay=[3,4,5,8,12][posmod(key>>15,5)]
		var kind:int=PARK_TYPES[bay]
		if batch:
			berths[side]=along
			Fleet.Models.parked_body(batch,Transform3D(axes,at),kind)
			batch.solid(at+axes*Vector3(.82,.82,3.12),(axes*Vector3(.47,1.64,.43)).abs())
		else:
			var pose:=Transform3D(axes,at+Y*AT_REST+Plan.offset(cell-origin))
			_bays[bay].set_instance_transform(_counts[bay],pose)
			_counts[bay]+=1
			_stands.append(pose)
			_park_types.append(kind)
			_liveries.append(Fleet.Models.livery(kind,0 if opposite else posmod(key>>13,6)))
		count += 1
	if batch: batch.root.set_meta("berths",berths)
	elif Plan.exchange(cell):
		for item in Terminal.parked(cell):
			var spot:Transform3D=item[0]
			spot.origin+=Plan.offset(cell-origin)+Y*AT_REST
			_stands.append(spot)
			_park_types.append(item[1])
			_liveries.append(item[2])
			count+=1
	return count


func _berth(kind:int) -> ArrayMesh:
	var f:=Forge.new()
	var port:=Vector3(.82,-AT_REST,3.12)
	var socket:=Fleet.Models.socket(kind)-Y*AT_REST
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
	f.pipe([port+Vector3(-.23,1.03,-.12),Vector3(.579,.123,2.93),
		Vector3(.53,-.32,2.863),Vector3(.498,-.415,2.761),
		socket+Z*.277,socket+Z*.122],.031,8)
	f.paint(GOLD,.34,.23)
	f.rod(socket-Z*.037,socket+Z*.156,.064,.051,10)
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


func _saloon(intercity:=false) -> ArrayMesh:
	# Same seven glazing bays and opposing door pairs as the detailed jig.
	var f:=Forge.new()
	f.paint(Color("d3dbe2"),.32,.26)
	f.bevel(Y*1.426,Vector3(14.1,3.004,2.917),Basis.IDENTITY,.196)
	f.paint(INK,.39,.34)
	f.box(Y*.94,Vector3(COACH,2.15,2.45))
	f.box(-Y*.282,Vector3(14.1,.477,2.83))
	f.box(Y*1.51,Vector3(13.86,1.74,2.951))
	for side:float in [-1.,1.]:
		var face:=Basis(Y,0. if side>0. else PI)
		f.paint(Color("155477"),.35,.28)
		f.box(Vector3(0,-.058,1.463*side),Vector3(14.1,.346,.113))
		f.paint(Color("e5aa54"),.31,.64)
		f.box(Vector3(0,.137,1.467*side),Vector3(14.04,.031,.087))
		for sx:float in [-1.,1.]:
			var door:=Vector3(sx*3.66,1.119,side*1.511)
			f.paint(GUN,.3,.43)
			f.box(door,Vector3(2.05,2.475,.075))
			for leaf:float in [-1.,1.]:
				f.paint(IVORY,.34,.29)
				f.panel(Vector3(door.x+.462*leaf,1.14,side*1.554),Vector2(.876,2.116),face)
				f.paint(INK,.16,.13,.0,Forge.WINDOWS)
				f.panel(Vector3(door.x+.459*leaf,1.395,side*1.558),Vector2(.73,1.141),face)
			if not intercity:
				f.paint(GUN,.36,.57)
				f.box(Vector3(sx*4.9,-.766,side*1.098),Vector3(2.17,.619,.365))
		for run in [[-5.808,2.245,2],[0.,5.27,3],[5.808,2.245,2]]:
			var pitch:float=run[1]/run[2]
			f.paint(INK,.16,.13,.0,Forge.WINDOWS)
			for i in run[2]:
				var x:float=run[0]+(i+.5-.5*run[2])*pitch
				f.panel(Vector3(x,1.511,1.497*side),Vector2(pitch-.188,1.503),face)
	if intercity:Meridian.Viaduct.roof_and_trucks(f)
	return f.mesh()
