extends SceneTree
## Run with --headless -s res://tests/jinglan_ridgeline.gd
const Atlas = preload("res://worlds/jing/atlas.gd")
const Ground = preload("res://worlds/jing/terrain.gd")
const Stand = preload("res://worlds/jing/ridgeline.gd")
const Flora = preload("res://worlds/jing/flora.gd")
var errors := 0
var atlas := Atlas.new()
var land := Ground.new()
var distant := Stand.new()
var flora := Flora.new()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool,why: String) -> void:
	if ok: return
	if errors<4: printerr("FAIL ",why)
	errors += 1

func _trial(at: Vector2) -> void:
	var offset := (at/512.).round()*512.
	land.rebase(offset)
	distant.rebase(offset)
	land.plan(at)
	distant.plan(at)
	# The ring only depends on the distant patches. Skip the foreground,
	# then retire any obsolete terrain from the previous visit.
	for key in land.wanted:
		if key.z>=Stand.SIZE and not land.tiles.has(key): land._build(key)
	land.pending.clear()
	land.advance()
	var t := Time.get_ticks_usec()
	var pending := distant.pending.size()
	while not distant.pending.is_empty(): distant.advance()
	var ms := (Time.get_ticks_usec()-t)*.001
	var count := 0
	var full := 0
	var maximum := 0.
	var draws := 0
	for k in distant.active:
		var start := Vector2(k*Stand.SIZE)
		var node: MultiMeshInstance3D = distant.active[k]
		var size := land.planned_resolution(start)
		var base := (start/size).floor()*size
		var h: PackedFloat32Array = land.tiles[Vector3i(int(base.x),int(base.y),size)].get_meta("h")
		var poses := distant._stand(k,base,size,h)
		var visible_count := node.multimesh.instance_count if node.multimesh else 0
		_check(poses.size()==visible_count,"Population count moved after streaming")
		if poses.is_empty(): continue
		draws += 1
		_check(node.visible and node.multimesh.use_custom_data,"Missing fade data")
		for pose in poses:
			count += 1
			var p := start+Vector2(pose.origin.x,pose.origin.z)
			_check((node.position+pose.origin+Vector3(offset.x,0.,offset.y)).distance_to(
					Vector3(p.x,pose.origin.y,p.y))<.004,"Sector moved after origin change")
			var road := atlas.road_distance(p)
			var site: Dictionary = atlas.sites[atlas.cell(p)]
			_check(road>=11. and atlas.field(site,p,road)<=.01,"Tree in road or rice field")
			_check(pose.origin.y>3.9,"Tree in river")
			var dist := at.distance_to(p)
			if dist>=731. and dist<=1870.: full += 1
			maximum = maxf(maximum,absf(pose.origin.y+.12-land.height(p)))
	_check(maximum<.0005 and full>1200,"Root height or missing stands")
	print("Ridge ",at," new sectors ",pending," draws ",draws," stems ",count,
		" inside fade ",full," total build ms ",snappedf(ms,.1)," max error m ",maximum)
	distant.plan(at)
	_check(distant.pending.is_empty(),"Unmoved viewer forced full rebuild")

func _run() -> void:
	atlas.photo = true
	land.setup(atlas)
	flora.set_photo(true)
	root.add_child(land)
	root.add_child(distant)
	distant.setup(atlas,land,flora)
	var p: Vector2 = atlas.sites[Vector2i(-11,-5)].pos+Vector2(-310.,334.)
	for at: Vector2 in [p,p+Vector2(17.,23.),atlas.sites[Atlas.PADDY].pos,Vector2(0.,512.)]:
		_trial(at)
		await process_frame
	distant.free()
	land.free()
	print("Ridgeline failures ",errors)
	quit(1 if errors else 0)
