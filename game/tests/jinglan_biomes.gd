extends SceneTree
## Test the same 64 m terrain and districts that the walker uses.
const Atlas = preload("res://worlds/jing/atlas.gd")
const Terrain = preload("res://worlds/jing/terrain.gd")
const Districts = preload("res://worlds/jing/districts.gd")
var atlas := Atlas.new()
var terrain := Terrain.new()
var district := Districts.new()
var failures := 0

func _check(value: bool,label: String) -> void:
	if value: return
	if failures<6: printerr("FAIL ",label)
	failures += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	atlas.photo = true
	terrain.setup(atlas)
	root.add_child(terrain)
	district.atlas = atlas
	district.ground = terrain
	root.add_child(district)
	var keys: Array[Vector2i] = []
	for x in range(-1,3):
		for z in range(12,15):
			var key := Vector2i(x,z)
			keys.append(key)
			terrain._build(Vector3i(x*64,z*64,64))
			district.wanted[key] = 0
			district.resolutions[key] = 64
	var logs := 0
	var fungi := 0
	var anchors := 0
	var a := district.woodland
	district.pending.assign(keys)
	while not district.pending.is_empty(): district.advance()
	for k in keys:
		for c in district.active[k].get_children():
			if not c.name.begins_with("Windfall"): continue
			logs += 1
			var mid: Vector2 = Vector2(k*64)+Vector2(c.position.x,c.position.z)
			_check(atlas.road_distance(mid)>8.3,"Road occupied")
			var box: AABB = c.transform*c.mesh.get_aabb()
			_check(box.position.x>0. and box.position.z>0. and box.end.x<64. and box.end.z<64.,"Deadwood crossed a district")
			_check(absf(terrain.height(mid)-c.position.y)<.137,"Unseated fallen tree")
			if c.get_child_count()>0: fungi += 1
		for pos in a.hot[k]:
			var x := posmod(roundi(pos.x*a.PPM),a.PX)
			var y := posmod(roundi(pos.y*a.PPM),a.PX)
			if a.image.get_pixel(x,y).r>.07: anchors+=1
	_check(logs>2 and anchors>50,"Missing deadwood or canopy marks")
	var shade = district.stand_shade
	var shade_marks := 0
	for k in keys:
		for pos in a.hot[k]:
			if pos.z>=6.: continue
			var at := Vector2i(posmod(roundi(pos.x*.5),1024),posmod(roundi(pos.y*.5),1024))
			_check(shade.field.get_pixelv(at).a>.4,"Remote shadow missing at a tree")
			shade_marks+=1
	_check(shade_marks>70,"Missing remote shadow layer")
	print("Distant shadow anchors ",shade_marks)
	var first: PackedByteArray = a.image.get_data()
	district.rebase(Vector2(512.,-512.))
	terrain.rebase(Vector2(512.,-512.))
	for key in keys:
		a.retire(key)
		shade.retire(key)
	shade.publish()
	_check(shade.tiles.is_empty() and shade.field.is_invisible(),"Stale distant shadows")
	a.publish()
	_check(a.hot.is_empty() and first!=a.image.get_data(),"Stale litter")
	keys.reverse()
	district.pending.assign(keys)
	while not district.pending.is_empty(): district.advance()
	_check(first==a.image.get_data(),"Shade moved after rebase/reload")
	print("Windfalls ",logs," bracket groups ",fungi," shade anchors ",anchors)
	_slopes()
	district.free()
	terrain.free()
	print("Biome checks: ",failures," failures")
	quit(1 if failures else 0)

func _slopes() -> void:
	# A naturally eroded face, far away from the outcrop hero meshes.
	var p := Vector2(-22406.,-10713.)
	var base := (p/64.).floor()*64.
	terrain.rebase(base)
	var k := Vector3i(int(base.x),int(base.y),64)
	terrain._build(k)
	var tile: MeshInstance3D = terrain.tiles[k]
	_check(tile.has_meta("relief"),"No natural cliff tessellation")
	var collider: CollisionShape3D = tile.find_children("*","CollisionShape3D",true,false)[0]
	var triangles: PackedVector3Array = collider.shape.get_faces()
	var surface: Array = tile.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
	var extra := points.size()-Terrain.STEP*Terrain.STEP-terrain.border.size()
	_check(extra>12 and triangles.size()==6*(Terrain.N*Terrain.N+extra),"Unexpected face count")
	var maximum := 0.
	for i in range(0,triangles.size(),3):
		var a := triangles[i]
		var b := triangles[i+1]
		var c := triangles[i+2]
		_check(points[ids[i]]==a and points[ids[i+1]]==b and points[ids[i+2]]==c,"Render/collider mismatch")
		_check((b-a).cross(c-a).y<0.,"Inverted fan")
		# A binary-exact point strictly inside every triangle at 22 km.
		var probe := a*.25+b*.5+c*.25
		maximum = maxf(maximum,absf(terrain.height(base+Vector2(probe.x,probe.z))-probe.y))
	_check(maximum<.00015,"Height query left a fan")
	for i in range(points.size()-extra,points.size()):
		var v := points[i]
		_check(v.x>0. and v.x<64. and v.z>0. and v.z<64.,"Changed tile border")
		_check(atlas.road_distance(base+Vector2(v.x,v.z))>20.,"Changed a road")
	print("Cliff centers ",extra," collision faces ",triangles.size()/3," max error ",maximum," m")
