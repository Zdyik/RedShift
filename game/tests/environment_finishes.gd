extends SceneTree
## godot --headless --path game --script res://tests/environment_finishes.gd
const F = preload("res://scripts/relay_forge.gd")
const Stock = preload("res://scripts/vesper/street_stock.gd")
const Street = preload("res://scripts/vesper/street.gd")
const Squares = preload("res://scripts/vesper/squares.gd")
var failures := 0

func check(ok: bool, context: String) -> void:
	if not ok:
		printerr(context)
		failures += 1

func geometry(verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, label: String) -> void:
	var bad := 0
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		var face := (verts[b]-verts[a]).cross(verts[c]-verts[a])
		var mean := normals[a]+normals[b]+normals[c]
		if not face.is_finite() or face.dot(mean)>=0.: bad+=1
	check(bad==0,"%s has %d degenerate or reversed triangles" % [label,bad])
	print(label," triangles ",indices.size()/3," incorrect ",bad)

func _initialize() -> void:
	var names := ["canopy","luminaire","ceramic","carving","cabinets","windows"]
	for district in ["brume","jing","relay","vesper"]:
		for i in 4: names.append(district+"_"+str(i))
	for name in names:
		var sheet := load("res://assets/finishes/"+name+".png") as Texture2D
		var size := Vector2(2048,1536) if name in ["windows","cabinets"] else Vector2(1024,1024)
		check(sheet!=null and sheet.get_size()==size,"Missing or incorrect sheet "+name)
	# The dedicated 3 x 3 sheets share basenames with the earlier finishes.
	# Checking both sizes catches incorrect bindings to a 1024 px source.
	var tiles := 0
	for world in ["brume","jing","relay","vesper"]:
		for page in 4:
			var path := "res://assets/patina/%s_%d.png" % [world,page]
			var atlas := load(path) as Texture2D
			check(atlas!=null and atlas.get_size()==Vector2(1152,1152),path)
			if atlas and atlas.get_size()==Vector2(1152,1152): tiles+=9
	check(tiles==144,"Patina tile count")
	print("PATINA ",tiles," tiles")
	check(Street.DISPLAY.size()==32,"Shopfront lookup must cover all tenants")
	for tile in 12:
		check(tile in Street.DISPLAY,"Unassigned cabinet "+str(tile))
	var f := F.new()
	f.paint(Color.WHITE)
	for s: float in [-1.,1.]:
		Stock._bend(f,Vector3(s*.215,.273,0),Vector3(s*.298,.238,0),
			Vector3(s*.298,.361,0),Vector3(s*.215,.326,0),.012,16)
		Stock._bend(f,Vector3(s*.226,.064,.028),Vector3(s*.226,-.066,.028),
			Vector3(s*.217,-.067,.113),Vector3(s*.208,-.141,.113),.008)
	Stock._bend(f,Vector3(0,0,.138),Vector3(0,0,.212),Vector3(0,-.036,.222),Vector3(0,-.109,.222),.022,12,12)
	geometry(f._pos,f._nor,f._idx,"Swept handles and nozzles")
	var plaza := Squares.new()
	for lod in 3:
		var hull := plaza._boilers(lod)
		check(hull==plaza._boilers(lod),"Uncached boiler mesh")
		var arrays := hull.surface_get_arrays(0)
		geometry(arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_NORMAL],arrays[Mesh.ARRAY_INDEX],"Induction LOD "+str(lod))
	print("ENVIRONMENT FINISHES ",names.size()," sheets, ",failures," failures")
	quit(1 if failures else 0)
