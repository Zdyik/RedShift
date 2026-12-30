extends SceneTree
## Run with --path game -s res://tests/jinglan_nature.gd, or append
## -- preview to validate the saved captures without loading a world.
const Photos = preload("jinglan_photo.gd")
const Atlas = preload("res://worlds/jing/atlas.gd")
const Land = preload("res://worlds/jing/terrain.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	if ok: return
	if failures<10: printerr("FAIL ",what)
	failures += 1

func _run() -> void:
	if "preview" in OS.get_cmdline_user_args():
		_images()
	else:
		_tiles()
	print("Jinglan nature checks: ",failures," failures")
	quit(1 if failures else 0)

func _tiles() -> void:
	var atlas := Atlas.new()
	atlas.photo = true
	# Check the signed vectors at both wheel lines of an oblique segment.
	var road: PackedVector2Array
	for track in atlas.routes:
		if track[0]==Vector2.ZERO and track[-1]==atlas.sites[Vector2i.DOWN].pos:
			road = track
			break
	if road.size()<6:
		_check(false,"South road missing")
		return
	var side := road[2].direction_to(road[3]).orthogonal()
	var middle := road[2].lerp(road[3],.45)
	for d in [-.83,0.,.83]:
		var value := atlas.track_offset(middle+side*d)
		_check(value.distance_to(side*d)<.001,"Track vector at %f"%d)
	var land := Land.new()
	root.add_child(land)
	land.setup(atlas)
	for id in ["earth","earth_n","earth_arm","earth_depth"]:
		var scan := land.surface.get_shader_parameter(id) as Texture2D
		_check(scan!=null and scan.get_size()==Vector2(2048,2048),"Missing 2K "+id)
	var count := 0
	var peak := 0.
	for key in [Vector3i(-64,832,64),Vector3i(0,832,64),Vector3i(64,832,64)]:
		var origin := Vector2(key.x,key.y)
		land._build(key)
		var tile: MeshInstance3D = land.tiles[key]
		var first := {}
		var batches := [0,0,0]
		for node in tile.get_children():
			if not node is MultiMeshInstance3D: continue
			var mm: MultiMesh = node.multimesh
			var cover := [land.groundcover.tuft,land.groundcover.silhouette,land.groundcover.midslope].find(mm.mesh)
			if cover>=0:
				batches[cover] += mm.instance_count
				_check((node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)==(cover==1),"Caster isolation")
				continue
			first[node.name] = mm.buffer
			for i in mm.instance_count:
				var p := mm.get_instance_transform(i).origin
				var xz := origin+Vector2(p.x,p.z)
				var error := absf(p.y-land.height(xz))
				peak = maxf(peak,error)
				_check(error<.002 and p.y>.0,"Floating debris at "+str(xz))
				count += 1
		_check(batches[0]>0 and batches[0]==batches[1] and batches[1]==batches[2],"Missing companion grass batch")
		land.rebase(land.offset+Vector2(512.,-1024.))
		_check(tile.position==Vector3(origin.x-land.offset.x,0.,origin.y-land.offset.y),"Origin translation")
		tile.free()
		land.tiles.erase(key)
		land._build(key)
		for name in first:
			var draw := land.tiles[key].get_node(NodePath(name)) as MultiMeshInstance3D
			_check(draw!=null and first[name]==draw.multimesh.buffer,"Scatter changed after streaming "+str(name))
	_check(count>0,"No trail detail")
	for key in [Vector3i(0,0,64),Vector3i(0,768,128)]:
		land._build(key)
		for node in land.tiles[key].get_children():
			_check(not node is MultiMeshInstance3D,"Scatter leaked into paving or distant terrain")
	print("Litter anchors ",count,", maximum height error ",peak," m")
	land.free()

func _images() -> void:
	var dir := ProjectSettings.globalize_path(Photos.NATURE_DIR)
	var names := Photos.OUTDOORS.duplicate()
	for shot in Photos.WALKS: names.append(shot[0])
	var select := ["road","wild","dew"]
	var special := []
	if "forest" in OS.get_cmdline_user_args():
		dir = ProjectSettings.globalize_path(Photos.FOREST_DIR)
		names = Photos.FOREST.duplicate()
		for shot in Photos.WOODLAND+Photos.ESCARPMENT: names.append(shot[0])
		for shot in Photos.DISTANCE:
			names.append(shot[0])
			special.append(shot[0])
		select = ["pine150","pine380","split"]
	var sheet := Image.create(1286,1092,false,Image.FORMAT_RGB8)
	sheet.fill(Color("162427"))
	var report := FileAccess.open(dir+"exposure.csv",FileAccess.WRITE)
	report.store_line("shot,version,p05,p50,p95,below_9_pct,channel_255_pct")
	for id in names:
		for version in [("early" if id in special else "before"),"after"]:
			var path: String = dir+version+"/"+id+".png"
			var img := Image.load_from_file(path)
			_check(img!=null and img.get_size()==Vector2i(1600,900),path)
			if not img or img.get_size()!=Vector2i(1600,900): continue
			img.convert(Image.FORMAT_RGB8)
			var data := img.get_data()
			var hist := PackedInt32Array()
			hist.resize(256)
			var clipped := 0
			for y in range(0,900,2):
				for x in range((y>>1)%2,1600,2):
					var p := 3*(1600*y+x)
					var r := data[p]
					var g := data[p+1]
					var b := data[p+2]
					hist[(54*r+183*g+19*b+128)>>8]+=1
					if maxi(maxi(r,g),b)==255: clipped+=1
			for i in range(1,256): hist[i]+=hist[i-1]
			var scale := 100./hist[255]
			report.store_line("%s,%s,%d,%d,%d,%.3f,%.3f"%[id,version,hist.bsearch(ceili(5./scale)),
				hist.bsearch(ceili(50./scale)),hist.bsearch(ceili(95./scale)),hist[8]*scale,clipped*scale])
			if id in select:
				img.resize(640,360,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(img,Rect2i(0,0,640,360),Vector2i(646 if version=="after" else 0,366*select.find(id)))
	report.close()
	_check(sheet.save_png(dir+"preview.png")==OK,"Comparison sheet")
	print("Nature image pairs ",names.size())
