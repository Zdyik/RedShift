extends Node3D
## Generation jobs share the same time budget. Jobs are stable relative to
## the survey grid, so rebasing never discards work or changes the city's seed.
const Atlas = preload("atlas.gd")
const Batch = preload("batch.gd")
const STATION := 0
const CITY := 1
const RAIL := 2
const COAST := 3
const SWITCH := 4
const BLOCK := 80
var atlas: Atlas
var traveller_models: Array[PackedScene] = []
var streets := preload("streets.gd").new()
var terminal := preload("terminal.gd").new()
var line := preload("railway.gd").new()
var notices := preload("notices.gd").new()
var cab := preload("cab.gd").new()
var courts := preload("forecourts.gd").new()
var beacon := preload("beacon.gd").new()
var box := preload("signal_box.gd").new()
var palette := Batch.make_palette()
var origin := Vector2.ZERO
var active := {}
var wanted := {}
var pending: Array[Vector4i] = []
var _eye:=Vector3.ZERO
var _axes:=Basis.IDENTITY
var _angle:=Vector2.ZERO
var _focal:=0.

func _ready() -> void:
	line.atlas = atlas
	streets.atlas = atlas

func rebase(to: Vector2) -> void:
	var delta := Vector3(origin.x-to.x,0,origin.y-to.y)
	origin = to
	if palette.has("tide_iron"): palette.tide_iron.set_shader_parameter("origin",origin)
	for node: Node3D in active.values(): node.position += delta

func _schedule(key: Vector4i, lod: int, base: Vector2, d: float) -> void:
	wanted[key] = [lod,base,d,lod]
	_request(key)

# A small reversal should not repeatedly unload and rebuild the same
# district. Retain only an existing visual tier on the outbound crossing.
# The gameplay boundary and newly approached sectors use the exact radii.
func _tier(key:Vector4i,d:float,play:float,first:float,second:float)->int:
	if d<play:return 0
	var prior:int=active[key].get_meta("lod") if active.has(key) else 3
	if d<first+(36. if prior<=1 else 0.):return 1
	if d<second+(56. if prior<=2 else 0.):return 2
	return 3

func _request(key:Vector4i)->void:
	var job:Array=wanted[key]
	var lod:int=job[3]
	# Visual tiers may recover architectural features for the lens.
	# Never move the collision, travellers or shop streaming radius.
	if _focal>0. and lod>1:
		var base:Vector2=job[1]
		var centre:=Vector3(base.x,atlas.grade(base.y)+(2. if key.x==RAIL else 22.),base.y)
		var q:=_axes*(centre-_eye)
		var z:=-q.z
		var previous:int=active[key].get_meta("lod") if active.has(key) else lod
		var radius:=82. if key.x!=CITY else 65.
		# Padding on release leaves geometry resident through small turns.
		if previous<lod: radius+=32.
		if z>-radius and absf(q.x)<_angle.x*maxf(0.,z)+radius and absf(q.y)<_angle.y*maxf(0.,z)+radius:
			var near_z:=maxf(1.,z-radius*.57)
			var ppm:=_focal/near_z
			# Resolve a ~35 cm gutter or a ~75 cm chimney before it
			# spans a whole pixel. Bound the CPU build cost at 4K.
			if ppm>(2.48 if previous==1 else 2.9) and near_z<(1336. if previous==1 else 1280.):
				lod=1
			elif ppm>(1.1 if previous<=2 else 1.33):
				lod=2
	job[0]=lod
	if not active.has(key) or active[key].get_meta("lod") != lod: pending.append(key)

func project(cam:Camera3D)->void:
	var m:=cam.get_camera_projection()
	var f:=cam.get_viewport().get_visible_rect().size.y*m.y.y*.5
	# Ordinary walk views are already covered by the metric rings.
	if f<(840. if _focal>0. else 900.) or cam.projection!=Camera3D.PROJECTION_PERSPECTIVE:
		if _focal==0.:return
		_focal=0.
	else:
		var pose:=cam.get_camera_transform()
		var eye:=pose.origin+Vector3(origin.x,0,origin.y)
		var axes:=pose.basis.transposed()
		var slope:=Vector2(1./m.x.x,1./m.y.y)
		var turn:=clampf(slope.y*.14,.005,.08)
		if absf(_focal-f)<f*.055 and _angle.distance_to(slope)<slope.length()*.055 and _eye.distance_squared_to(eye)<18.*18. and _axes.get_rotation_quaternion().angle_to(axes.get_rotation_quaternion())<turn:
			return
		_focal=f
		_eye=eye
		_axes=axes
		_angle=slope
	# Discard stale requests after a pan. Existing geometry stays until
	# its replacement is complete, using the normal per-frame time budget.
	pending.clear()
	for key:Vector4i in wanted:_request(key)
	pending.sort_custom(func(a:Vector4i,b:Vector4i):return wanted[a][2]>wanted[b][2])

func plan(p: Vector2) -> void:
	pending.clear()
	wanted.clear()
	var city := atlas.nearest(p)
	var centre: Vector2 = Atlas.CITIES[city]
	var r := p.distance_to(centre)
	if r < 4550.:
		if r < 4200.:
			var key:=Vector4i(STATION,city,0,0)
			_schedule(key,_tier(key,r,280.,650.,1400.),centre,maxf(0.,r-118.))
		var home := Vector2i(((p-centre)/BLOCK).round())
		for j in range(maxi(-23,home.y-34),mini(24,home.y+35)):
			for i in range(maxi(-23,home.x-34),mini(24,home.x+35)):
				if i==0 and j in [0,1]: continue
				var cell := Vector2i(i,j)
				var pos := centre+Vector2(cell*BLOCK)
				var d := pos.distance_to(p)
				if d>2700. or not atlas.occupied(cell,city): continue
				var key:=Vector4i(CITY,city,i,j)
				_schedule(key,_tier(key,d,145.,330.,700.),pos,d)
	for which in [COAST,SWITCH]:
		var base := Atlas.PIER if which==COAST else Atlas.SWITCH
		var distance := p.distance_to(base)
		if distance>2950.: continue
		var key:=Vector4i(which,0,0,0)
		_schedule(key,_tier(key,distance,275.,575.,920.),base,distance)
	for k: Vector2i in atlas.blocks:
		var pos: Vector2 = atlas.blocks[k]
		var d := pos.distance_to(p)
		if d>3050.: continue
		var key:=Vector4i(RAIL,k.x,k.y,0)
		_schedule(key,_tier(key,d,195.,410.,925.),pos,maxf(0.,d-64.))
	for key in active.keys():
		if not wanted.has(key):
			active[key].queue_free()
			active.erase(key)
	pending.sort_custom(func(a: Vector4i,b: Vector4i): return wanted[a][2]>wanted[b][2])

# Capture the actual square only after the surrounding buildings exist.
# Sector ownership also moves / frees the probe with the station.
var reflected: Node3D

func settle_plaza(city: int) -> void:
	if is_instance_valid(reflected) or not RenderingServer.get_rendering_device(): return
	var square: Node3D = active.get(Vector4i(STATION,city,0,0))
	if not square or square.get_meta("lod")!=0: return
	reflected = square
	var probe := ReflectionProbe.new()
	probe.name = "StationApproach"
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.size = Vector3(88.,24.,94.)
	probe.position = Vector3(0.,7.,75.)
	probe.origin_offset = Vector3(0.,-4.,0.)
	probe.max_distance = 102.
	probe.box_projection = true
	probe.enable_shadows = false
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.intensity = .88
	square.add_child(probe)

# Keep unfinished work outside the world. Only the arrival overlay advances
# this signal. Free exploration still builds each requested cell atomically.
signal next_slice
var _building: Batch
var _warming := false

func _exit_tree() -> void:
	if _building: _building.root.free()
	streets.shops.finish_pending()

func in_progress() -> bool:
	return _building!=null or _warming

func warm_shop() -> void:
	_warming = true
	await streets.shops.warm_next(next_slice)
	_warming = false

# Fabric awnings are decorative, so the physics roof query cannot see
# them. Stamp the actual sewn strips into a sparse, metre-spaced chart
# once, before the batch is uploaded. The chart lives with its block.
func _awning_cover(node: Node3D, strips: PackedFloat32Array) -> void:
	var cover := {}
	var cloth: AABB = palette.meshes.canvas.get_aabb()
	for at in range(0,strips.size(),20):
		# MultiMesh transform rows, in block coordinates. Facades align
		# with the street grid, with the roller along the local X axis.
		var half := .5*Vector2(strips[at],strips[at+8]).abs()
		var outwards := Vector2(strips[at+2],strips[at+10])
		var anchor := Vector2(strips[at+3],strips[at+11])
		var outer := anchor+outwards*cloth.end.z
		var lo := Vector2i((anchor.min(outer)-half+Vector2(.5,.5)).floor())
		var hi := Vector2i((anchor.max(outer)+half+Vector2(.5,.5)).floor())
		for z in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var run := outwards.dot(Vector2(x+.5,z+.5)-anchor)
				var arc := clampf(1.-run/cloth.end.z,0.,1.)
				cover[Vector2i(x,z)] = node.position.y+strips[at+7]+2.55+.61*arc*arc
	node.set_meta(&"awning_cover",cover)

func awning_height(city: int, local: Vector2) -> float:
	var cell := Vector2i((local/BLOCK).round())
	var block: Node3D = active.get(Vector4i(CITY,city,cell.x,cell.y))
	if not block:return 0.
	var plan:=local-Vector2(cell*BLOCK)
	if block.has_meta(&"room_cover"):
		# The same roof test drives the rain particles and the dry mask.
		# Use block-local coordinates so travelling between cities and
		# shifting the floating origin cannot displace an occupied room.
		for box:AABB in block.get_meta(&"room_cover"):
			if box.has_point(Vector3(plan.x,box.get_center().y,plan.y)):
				return block.position.y+box.end.y
	if not block.has_meta(&"awning_cover"): return 0.
	var cover: Dictionary = block.get_meta(&"awning_cover")
	return cover.get(Vector2i(plan.floor()),0.)

func advance(sliced := false) -> void:
	var key: Vector4i = pending.pop_back()
	var data: Array = wanted[key]
	var lod: int = data[0]
	var base: Vector2 = data[1]
	var b := Batch.new(palette)
	b.district_key=hash(key)
	b.collision = lod==0
	b.light_shell=palette.get("surface_bounce",false) and lod<2 and key.x in [STATION,CITY,SWITCH,COAST]
	match key.x:
		STATION:
			if sliced and lod==0:
				_building = b
				await terminal.build(b,key.y,lod,next_slice)
				_building = null
			else:
				terminal.build(b,key.y,lod)
			courts.build(b,key.y,lod)
			if lod==0:
				preload("goods.gd").trolley(b,Vector3(-18.2,.12,67.3),key.y)
				var people := preload("travellers.gd").new()
				b.root.add_child(people)
				people.populate(key.y,traveller_models)
				notices.forecourt(b,key.y)
				cab.build(b,Vector3(-30,.12,66),0.,false)
				cab.build(b,Vector3(30,.12,87),PI,true)
		CITY:
			var cell := Vector2i(key.z,key.w)
			streets.build(b,key.y,cell,lod)
			if lod==0 and cell!=Vector2i(0,2):
				notices.street(b,key.y,cell)
				if hash(cell)%4==1:
					cab.build(b,Vector3(-35.4,0.,-23. if cell.y==0 else -15.),0.,hash(cell)%3==1)
		RAIL: line.build(b,Vector2i(key.y,key.z),lod)
		COAST:
			beacon.build(b,lod)
			if palette.has("tide_iron"):
				palette.tide_iron.set_shader_parameter("origin",origin)
				palette.tide_iron.set_shader_parameter("jetty",Atlas.PIER)
				palette.tide_iron.set_shader_parameter("tide",preload("terrain.gd").TIDE)
		SWITCH: box.build(b,lod)
	var node := b.finish(lod<2)
	node.position = Vector3(base.x-origin.x,0 if key.x in [RAIL,COAST] else atlas.grade(base.y),base.y-origin.y)
	if key.x==CITY and b.buffers.has("canvas/oilcloth"):
		_awning_cover(node,b.buffers["canvas/oilcloth"])
	node.set_meta("lod",lod)
	if active.has(key): active[key].queue_free()
	add_child(node)
	active[key] = node
