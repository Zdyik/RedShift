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

func _ready() -> void:
	line.atlas = atlas

func rebase(to: Vector2) -> void:
	var delta := Vector3(origin.x-to.x,0,origin.y-to.y)
	origin = to
	for node: Node3D in active.values(): node.position += delta

func _schedule(key: Vector4i, lod: int, base: Vector2, d: float) -> void:
	wanted[key] = [lod,base,d]
	if not active.has(key) or active[key].get_meta("lod") != lod: pending.append(key)

func plan(p: Vector2) -> void:
	pending.clear()
	wanted.clear()
	var city := atlas.nearest(p)
	var centre: Vector2 = Atlas.CITIES[city]
	var r := p.distance_to(centre)
	if r < 3880.:
		if r < 3000.:
			var lod := 0 if r<280. else (1 if r<650. else (2 if r<1400. else 3))
			_schedule(Vector4i(STATION,city,0,0),lod,centre,maxf(0.,r-118.))
		var home := Vector2i(((p-centre)/BLOCK).round())
		for j in range(maxi(-23,home.y-21),mini(24,home.y+22)):
			for i in range(maxi(-23,home.x-21),mini(24,home.x+22)):
				if i==0 and j in [0,1]: continue
				var cell := Vector2i(i,j)
				var pos := centre+Vector2(cell*BLOCK)
				var d := pos.distance_to(p)
				if d>1650. or not atlas.occupied(cell,city): continue
				var lod := 0 if d<145. else (1 if d<330. else (2 if d<700. else 3))
				_schedule(Vector4i(CITY,city,i,j),lod,pos,d)
	for which in [COAST,SWITCH]:
		var base := Atlas.PIER if which==COAST else Atlas.SWITCH
		var distance := p.distance_to(base)
		if distance>1700.: continue
		var level := 0 if distance<275. else (1 if distance<575. else (2 if distance<920. else 3))
		_schedule(Vector4i(which,0,0,0),level,base,distance)
	for k: Vector2i in atlas.blocks:
		var pos: Vector2 = atlas.blocks[k]
		var d := pos.distance_to(p)
		if d>1800.: continue
		var lod := 0 if d<195. else (1 if d<410. else (2 if d<925. else 3))
		_schedule(Vector4i(RAIL,k.x,k.y,0),lod,pos,maxf(0.,d-64.))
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

func advance(sliced := false) -> void:
	var key: Vector4i = pending.pop_back()
	var data: Array = wanted[key]
	var lod: int = data[0]
	var base: Vector2 = data[1]
	var b := Batch.new(palette)
	b.collision = lod==0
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
			if lod==0:
				notices.street(b,key.y,cell)
				if hash(cell)%4==1:
					cab.build(b,Vector3(-35.4,0.,-15.),0.,hash(cell)%3==1)
		RAIL: line.build(b,Vector2i(key.y,key.z),lod)
		COAST: beacon.build(b,lod)
		SWITCH: box.build(b,lod)
	var node := b.finish(lod<2)
	node.position = Vector3(base.x-origin.x,0 if key.x in [RAIL,COAST] else atlas.grade(base.y),base.y-origin.y)
	node.set_meta("lod",lod)
	if active.has(key): active[key].queue_free()
	add_child(node)
	active[key] = node
