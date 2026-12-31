extends SceneTree
## Headless checks for the expanded western viaduct. Construct the actual
## surveyed panels from fresh stock in each streaming tier.
const Atlas = preload("res://worlds/brumere/atlas.gd")
const Batch = preload("res://worlds/brumere/batch.gd")
const Railway = preload("res://worlds/brumere/railway.gd")
var errors := 0

func _check(ok: bool, label: String) -> void:
	if ok: return
	printerr("FAIL ",label)
	errors += 1

func _winding(mesh: ArrayMesh, label: String) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var defects := 0
	for k in range(0,ix.size(),3):
		var a := ix[k]
		var b := ix[k+1]
		var c := ix[k+2]
		var normal := (v[c]-v[a]).cross(v[b]-v[a])
		if not normal.is_finite() or normal.length_squared()<1.e-13 or normal.dot(n[a]+n[b]+n[c])<=0.:
			defects+=1
	print(label," triangles ",ix.size()/3," invalid ",defects)
	_check(defects==0,label+" winding")

func _decks(line: Railway, first: int, stock: Dictionary) -> void:
	# Exercise the real 128 m batches including the railing, signal
	# equipment and wire runs. A failed span build must not leave holes.
	var centres := PackedFloat32Array()
	for j in range(first,first+26,Atlas.SEGMENTS):
		var b := Batch.new(stock)
		var key := Vector2i(0,j)
		line.build(b,key,0)
		var district: Vector2 = line.atlas.blocks[key]
		for owner in b.body.get_shape_owners():
			var shape := b.body.shape_owner_get_shape(owner,0) as BoxShape3D
			if not shape or not is_equal_approx(shape.size.z,11.62): continue
			var extent := b.body.shape_owner_get_transform(owner)
			var x := district.x+extent.origin.x-Atlas.VIADUCT
			if absf(x)>=208.: continue
			centres.append(x)
			_check(shape.size.x>=Atlas.STEP,"deck overlap")
			_check(absf(extent.origin.y+shape.size.y*.5-46.075)<.001,"walk elevation")
		b.finish().free()
	centres.sort()
	_check(centres.size()==26,"all 26 walkable panels")
	for i in centres.size():
		_check(absf(centres[i]-(-200.+i*Atlas.STEP))<.01,"continuous decks across sectors")

func _initialize() -> void:
	var line := Railway.new()
	line.atlas = Atlas.new()
	var route := line.atlas.routes[0]
	var first := roundi((Atlas.VIADUCT-208.-route[0].x)/Atlas.STEP)
	for level in [3,2,1,0]:
		var stock := Batch.make_palette()
		var b := Batch.new(stock)
		b.collision = level==0
		var clearance := INF
		var base := Vector2(Atlas.VIADUCT,0.)
		for j in range(first,first+26):
			var at := (route[j]+route[j+1])*.5
			var y := line.atlas.grade(at.y)
			var h := y-line.atlas.sample(at).x
			clearance = minf(clearance,h)
			_check(h>.52,"supporting ground "+str(at.x))
			line._bridge(b,Vector3(at.x-base.x,y,at.y),Basis.IDENTITY,
					route[j].distance_to(route[j+1]),h,level,j,base)
		var profile := "rook_bow" if level==0 else "distance_rib"
		var ribs: PackedFloat32Array = b.buffers.get(profile,PackedFloat32Array())
		_check(ribs.size()==26*20,"13 pairs of arched chords")
		for arch in 13:
			var i := 40*arch
			if i+39>=ribs.size(): break
			_check(absf(ribs[i+3]-(-192.+arch*2.*Atlas.STEP))<.02,"successive arch centres")
			_check(absf(ribs[i]-2.)<.001 and absf(ribs[i+11]+ribs[i+31])<.01,"mirror and span")
		_check((level==0)==(b.body!=null),"collision tier")
		if b.body:
			# Replace one straight run with two shorter lengths and four
			# returns, plus a floor extending over the projecting brackets.
			_check(b.body.get_shape_owners().size()==58,"guard runs and service landing")
			for owner in b.body.get_shape_owners():
				var guard := b.body.shape_owner_get_transform(owner)
				if guard.origin.z>6.:
					_check(guard.origin.x>=4. and guard.origin.x<=8.,"landing setback")
					continue
				_check(absf(absf(guard.origin.z)-5.67)<.001,"guard setback")
		print("Rook level ",level," minimum ground clearance ",clearance," m")
		if level==0:
			for name in ["trestle_joint","trestle_bent","trestle_haunch","trestle_span","trestle_sill"]:
				_winding(stock.meshes[name],name)
			_decks(line,first,stock)
		b.finish(false).free()
	if "board" in OS.get_cmdline_user_args():
		_board.call_deferred()
		return
	_finish()

func _finish() -> void:
	print("TRESTLE ",errors," failures")
	quit(1 if errors else 0)

func _key(key: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode=key
		event.physical_keycode=key
		event.pressed=down
		root.push_input(event,true)

# Optional -- board runs the real Rook arrival, player and departures menu.
func _board() -> void:
	var world = load("res://worlds/brumere/brumere.tscn").instantiate()
	world.stop=5
	world.headless=true
	root.add_child(world)
	current_scene=world
	for tick in 1200:
		await process_frame
		if not world.arriving: break
	for tick in 28: await physics_frame
	var player: PlayerTP = world.walker
	var port = world.get_node("SurfacePort")
	print("Rook boarding range ",port._range()," m, trolley at ",port.anchor)
	_check(port.beacon.visible and port._can_board(),"can board at arrival")
	var start := Transform3D(Basis.IDENTITY,Vector3(Atlas.VIADUCT-world.offset.x,46.09,4.73-world.offset.y))
	_check(not player.test_move(start,Vector3(16,0,0)),"through walkway clear")
	var access := start.translated(Vector3(5.11,0,0))
	_check(not player.test_move(access,Vector3(0,0,1.31)),"clear landing entrance")
	var outer := access.translated(Vector3(0,0,1.31))
	_check(player.test_move(outer,Vector3(0,-.15,0)),"landing supports player")
	_check(player.test_move(outer,Vector3(-2,0,0)),"landing side rail")
	_check(player.test_move(outer,Vector3(1.8,0,0)),"trolley collision")
	_key(KEY_F)
	await process_frame
	var panel = world.overlay.get_node_or_null("PlanetRoutes")
	_check(panel!=null and panel.boarding and panel.current==2,"F opens departures from Brumere")
	_key(KEY_ESCAPE)
	await process_frame
	_check(player.control and not port._open(),"cancel returns to walking")
	_finish()
