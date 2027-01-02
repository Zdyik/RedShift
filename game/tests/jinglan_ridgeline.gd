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
	distant._refit(at,1.)
	var count := 0
	var full := 0
	var upland := 0
	var summit := 0
	var tall := 0.
	var far := 0
	var tris := 0
	var submitted := 0
	var baseline := 0
	var maximum := 0.
	var draws := 0
	for k in distant.active:
		var start := Vector2(k*Stand.SIZE)
		var node: Stand.Cover = distant.active[k]
		var size := land.planned_resolution(start)
		var base := (start/size).floor()*size
		var h: PackedFloat32Array = land.tiles[Vector3i(int(base.x),int(base.y),size)].get_meta("h")
		var poses := distant._stand(k,base,size,h)
		var visible_count := node.multimesh.instance_count if node.multimesh else 0
		_check(poses.size()==visible_count,"Population count moved after streaming")
		if poses.is_empty(): continue
		draws += 1
		var mm:=node.multimesh
		submitted+=mm.visible_instance_count
		tris += mm.mesh.surface_get_array_index_len(0)/3*mm.visible_instance_count
		baseline+=node.meshes[0].surface_get_array_index_len(0)/3*poses.size()
		_check(node.visible and node.multimesh.use_custom_data,"Missing fade data")
		var expected:=0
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
			var cell:=int(pose.origin.x/64.)+4*int(pose.origin.z/64.)
			if node.mask & (1<<cell):
				expected+=1
				_check(mm.mesh==node.meshes[0] or dist>1720.+Stand.Cover.STEP,"Side branch popped early")
			else:
				_check(dist<693.-Stand.Cover.STEP or dist>2678.+Stand.Cover.STEP,"Visible tree clipped")
			if dist>=731. and dist<=1870.:
				full += 1
				if pose.origin.y>80.:upland+=1
			if pose.origin.y>338.:summit+=1
			if dist>=1890. and dist<=2450.:far+=1
			tall=maxf(tall,pose.origin.y)
			maximum = maxf(maximum,absf(pose.origin.y+.12-land.height(p)))
		_check(expected==mm.visible_instance_count,"Incorrect draw count")
		if expected>0:
			# The headless renderer only stores the bulk buffer.
			var raw:=mm.buffer
			for j in [0,16*(expected-1)]:
				var pose:=Transform3D(
					Vector3(raw[j],raw[j+4],raw[j+8]),Vector3(raw[j+1],raw[j+5],raw[j+9]),
					Vector3(raw[j+2],raw[j+6],raw[j+10]),Vector3(raw[j+3],raw[j+7],raw[j+11]))
				_check(poses.has(pose) and raw[j+15]<-.5,"Corrupt instance or mask")
	_check(maximum<.0005 and full>1200,"Root height or missing stands")
	_check(far>900,"outer stands missing")
	_check(tall<568.,"over treeline")
	print("Ridge ",at," new sectors ",pending," draws ",draws," stems ",count,
		" historic ring ",full," upland in ring ",upland," above 338m ",summit,
		" highest ",snappedf(tall,.1)," outer ring ",far," submitted ",submitted," triangles ",tris," of ",baseline,
		" total build ms ",snappedf(ms,.1)," max error m ",maximum)
	_check(tris<baseline*.85,"Remote indices failed to shorten")
	distant._refit(at,2.)
	for node:Stand.Cover in distant.active.values():
		if node.multimesh:_check(node.multimesh.mesh==node.meshes[0],"Telephoto lost foliage detail")
	distant.plan(at)
	_check(distant.pending.is_empty(),"Unmoved viewer forced full rebuild")

func _treeline()->void:
	# Isolate elevation from the slope/road mask. Compare the same 256m
	# sectors in the foothills, above the previous cutoff and above the
	# new irregular treeline.
	var heights:=PackedFloat32Array()
	heights.resize(Stand.PAD*Stand.PAD)
	var totals:=PackedInt32Array()
	for altitude:float in [44.,152.,359.,468.,585.]:
		heights.fill(altitude)
		var total:=0
		for col in 5:
			for row in 5:
				var key:=Vector2i(15+col,21+row)
				var start:=Vector2(key*Stand.SIZE)
				total+=distant._stand(key,start,Stand.SIZE,heights).size()
		totals.append(total)
	_check(totals[0]>0 and totals[1]>totals[0]*3,"upland forest thinning")
	_check(totals[2]>totals[0] and totals[3]>0 and totals[3]<totals[2],"treeline taper")
	_check(totals[4]==0,"summits above treeline")
	print("Controlled stands at 44/152/359/468/585m ",totals)

func _lens_test() -> void:
	var eye:=Camera3D.new()
	root.add_child(eye)
	eye.current=true
	eye.fov=76.
	eye.position=Vector3(19.,98.,45.)
	distant._process(0.)
	_check(distant._eye==distant.origin+Vector2(19.,45.),"Rebased camera not tracked")
	_check(is_equal_approx(distant._lens,1.),"Incorrect wide-angle scale")
	var reduced:=0
	for node:Stand.Cover in distant.active.values():
		if node.multimesh and node.multimesh.mesh==node.meshes[1]:reduced+=1
	_check(reduced>12,"No distant branches culled")
	eye.position+=Vector3.RIGHT*12.
	distant._process(0.)
	_check(distant._eye==distant.origin+Vector2(19.,45.),"Short move repacked trees")
	eye.fov=24.
	distant._process(0.)
	_check(distant._lens>2.,"Zoom did not restore detail")
	for node:Stand.Cover in distant.active.values():
		if node.multimesh:_check(node.multimesh.mesh==node.meshes[0],"Zoom left clipped branches")
	print("Wide to telephoto restored ",reduced," sectors")
	eye.free()

func _run() -> void:
	atlas.photo = true
	land.setup(atlas)
	flora.set_photo(true)
	root.add_child(land)
	root.add_child(distant)
	distant.setup(atlas,land,flora)
	_treeline()
	var p: Vector2 = atlas.sites[Vector2i(-11,-5)].pos+Vector2(-310.,334.)
	for at: Vector2 in [p,p+Vector2(17.,23.),atlas.sites[Atlas.PADDY].pos,Vector2(0.,512.)]:
		_trial(at)
		await process_frame
	_lens_test()
	distant.free()
	land.free()
	print("Ridgeline failures ",errors)
	quit(1 if errors else 0)
