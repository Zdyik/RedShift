extends SceneTree
## Build real fronts and inspect their footings and collision slabs.
## Walkable cinder paths are measured on both sides in all five towns.
const Atlas = preload("res://worlds/brumere/atlas.gd")
const Batch = preload("res://worlds/brumere/batch.gd")
const Streets = preload("res://worlds/brumere/streets.gd")
const Verge = preload("res://worlds/brumere/rail_verge.gd")
const Line = preload("res://worlds/brumere/line_instruments.gd")
var atlas := Atlas.new()
var palette := Batch.make_palette()
var streets := Streets.new()
var verge := Verge.new()
var errors := 0
var count := 0
var nearest := INF
var nearest_kerb := INF
var stocks := 0

func check(ok: bool, what: String) -> void:
	if ok: return
	if errors<12: printerr("FAIL ",what)
	errors+=1

func fronts(city: int, cell: Vector2i) -> void:
	var reference := PackedFloat32Array()
	for lod in 4:
		var b := Batch.new(palette)
		b.collision=lod==0
		streets.build(b,city,cell,lod)
		var stream: PackedFloat32Array = b.buffers["box/facade"]
		var addresses := PackedFloat32Array()
		for i in range(0,stream.size(),20):
			var code := roundi(stream[i+15]*256.)
			if code>=128 or (code&8)!=0: continue
			var z := absf(stream[i+11])-.5*absf(stream[i+10])
			nearest=minf(z,nearest)
			addresses.append(z)
			check(z>=19.999,"Front inside reserve")
			count+=1
		check(not addresses.is_empty(),"Missing streets")
		if lod==0:
			reference=addresses
			var slabs := 0
			for id in b.body.get_shape_owners():
				var box := b.body.shape_owner_get_shape(id,0) as BoxShape3D
				if not box or box.size.x!=68.: continue
				slabs+=1
				var edge := absf(b.body.shape_owner_get_transform(id).origin.z)-box.size.z*.5
				nearest_kerb=minf(nearest_kerb,edge)
				check(edge>=17.999,"Pavement invaded the reserve")
			check(slabs==2,"Split platform slabs")
		else: check(addresses==reference,"Setback changed at distance")
		b.root.free()

func path(city: int, x: int) -> void:
	var b := Batch.new(palette)
	verge.build(b,Vector3.ZERO,x,city,0)
	if b.body:
		for id in b.body.get_shape_owners():
			var item := b.body.shape_owner_get_shape(id,0) as BoxShape3D
			var at := b.body.shape_owner_get_transform(id).origin
			var gap := absf(at.z)-item.size.z*.5
			check(gap>11.5,"Blocked maintenance path at "+str([city,x,at]))
			check(absf(absf(x+at.x)-120.)-item.size.x*.5>=3.,"Blocked crossing")
			if gap<15.: stocks+=1
	b.root.free()

func _initialize() -> void:
	for city in Atlas.CITIES.size():
		for s: int in [-1,1]:
			for x in [1,2]: check(not atlas.occupied(Vector2i(x*s,0),city),"Approach lot")
			for x in [3,9]:
				var cell := Vector2i(x*s,0)
				check(atlas.occupied(cell,city),"Missing neighbouring district")
				fronts(city,cell)
			for x in range(56,200,16): path(city,x*s)
			for x in range(0,208,4):
				var town: Vector2 = Atlas.CITIES[city]
				var p := town+Vector2(x*s,5.39)
				check(not Line.outside_roof(Vector3(p.x,0.,p.y),atlas),"Urban telegraph pole")
				for z in [-13,0,13]:
					check(absf(atlas.sample(town+Vector2(x*s,z)).x-atlas.grade(town.y))<.001,"Unexpected track grade")
			for z in range(-32,33,2):
				check(Atlas.apron_rise(Vector2(120*s,z))==0.,"Raised crossing")
	check(stocks>=30,"Missing stores")
	check(Atlas.apron_rise(Vector2(80,24))>.1,"Missing bank")
	print("Five cities, ",count," facades across four tiers, closest wall ",nearest," m, pavement ",nearest_kerb," m, stores colliders ",stocks)
	print("BRUMERE RESERVE ",errors," failures")
	quit(1 if errors else 0)
