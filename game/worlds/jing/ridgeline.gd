extends Node3D
## A second ring of actual three-dimensional stands, seen above the valley
## floor and against the sky. Its inner edge overlaps the district pines.
## The shader fades stems individually between 731/876 and 1220/1870 m.
const Ground = preload("terrain.gd")
const Atlas = preload("atlas.gd")
const SIZE := 256
const INNER := 603.
const OUTER := 2120.
const PAD := Ground.STEP+2
var pending: Array[Vector2i] = []
var active := {}
var atlas: Atlas
var ground: Ground
var garden
var origin := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

func setup(data: Atlas,terrain: Ground,flora) -> void:
	atlas = data
	ground = terrain
	garden = flora
	rebase(terrain.offset)

func rebase(offset: Vector2) -> void:
	origin = offset
	for k: Vector2i in active:
		var local := Vector2(k*SIZE)-origin
		active[k].position = Vector3(local.x,0.,local.y)

func plan(at: Vector2) -> void:
	pending.clear()
	var home := Vector2i((at/SIZE).floor())
	var wanted := {}
	for j in range(home.y-9,home.y+10):
		for i in range(home.x-9,home.x+10):
			var key := Vector2i(i,j)
			var centre := Vector2(key*SIZE)+Vector2.ONE*(SIZE*.5)
			var dist := at.distance_squared_to(centre)
			if dist<INNER*INNER or dist>OUTER*OUTER: continue
			var size := ground.planned_resolution(centre)
			# A 256 m sector never straddles two coarser land tiles.
			# Closer districts own every finer tile.
			if size<SIZE: continue
			wanted[key] = true
			if active.has(key) and active[key].get_meta("size")==size:
				active[key].visible = active[key].multimesh!=null
				continue
			pending.append(key)
			if active.has(key):
				# Hide stale roots while the owner changes surface resolution.
				active[key].visible = false
	for key: Vector2i in active.keys():
		if not wanted.has(key):
			active[key].queue_free()
			active.erase(key)
	pending.sort_custom(func(a: Vector2i,b: Vector2i):
		return a.distance_squared_to(home)>b.distance_squared_to(home))

func advance() -> void:
	var key: Vector2i = pending.pop_back()
	var start := Vector2(key*SIZE)
	var size := ground.planned_resolution(start)
	var base := (start/size).floor()*size
	var patch := Vector3i(int(base.x),int(base.y),size)
	if not ground.tiles.has(patch): return
	var h: PackedFloat32Array = ground.tiles[patch].get_meta("h")
	var poses := _stand(key,base,size,h)
	var draw: MultiMeshInstance3D
	if active.has(key):
		draw = active[key]
	else:
		draw = MultiMeshInstance3D.new()
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var local := start-origin
		draw.position = Vector3(local.x,0.,local.y)
		active[key] = draw
		add_child(draw)
	draw.set_meta("size",size)
	draw.visible = not poses.is_empty()
	if poses.is_empty():
		draw.multimesh = null
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# One mesh per remote stand. Preserve the original instance data and
	# choose a silhouette using actual stand elevation and regional cover.
	var high := 0
	var wet := 0
	for tree in poses:
		if tree.origin.y>134.: high+=1
		if tree.origin.y<13.: wet+=1
	var habit := "pine"
	var roll := posmod(hash(key),11)
	if high*2>poses.size():
		if roll<6: habit="juniper"
	elif wet*3>poses.size():
		if roll<7: habit="dawn_redwood"
	elif roll<4: habit="hackberry"
	mm.mesh = garden.mesh(habit,posmod(hash(key),3),2)
	mm.instance_count = poses.size()
	for i in poses.size():
		var pose := poses[i]
		mm.set_instance_transform(i,pose)
		mm.set_instance_custom_data(i,Color(fposmod(pose.origin.x*.39+pose.origin.z*.4,1.),0.,0.,-1.))
	draw.multimesh = mm

# Sample the two actual coarse mesh triangles, not the continuous atlas
# function. On the escarpments those can disagree by tens of metres.
func _slope(p: Vector2,base: Vector2,size: int,h: PackedFloat32Array) -> Vector3:
	var stride := float(size)/Ground.N
	var sub := (p-base)/stride
	var k := (int(sub.y)+1)*PAD+int(sub.x)+1
	var uv := sub-sub.floor()
	var a := h[k]
	var b := h[k+1]
	var c := h[k+PAD]
	if uv.x+uv.y<1.:
		return Vector3((b-a)/stride,a*(1.-uv.x-uv.y)+b*uv.x+c*uv.y,(c-a)/stride)
	var d := h[k+PAD+1]
	return Vector3((d-c)/stride,d*(uv.x+uv.y-1.)+b*(1.-uv.y)+c*(1.-uv.x),(d-b)/stride)

func _stand(key: Vector2i,base: Vector2,size: int,h: PackedFloat32Array) -> Array[Transform3D]:
	var start := Vector2(key*SIZE)
	var poses: Array[Transform3D] = []
	_rng.seed = hash(key)+837432
	for cluster in 17:
		var centre := Vector2(_rng.randf(),_rng.randf())*SIZE
		var q := start+centre
		var woods := atlas.woods.get_noise_2d(q.x,q.y)
		var brush := atlas.flank.get_noise_2d(q.x*5.1,q.y*5.1)
		var protection := .53+woods*.89+brush*.36
		if _rng.randf()>protection: continue
		var size_m := _rng.randf_range(.88,1.52)
		var turn := _rng.randf()*TAU
		var count := _rng.randi_range(4,10)
		for j in count:
			# Consume the same random numbers even when a coarser slope
			# vetoes a root. The following trees never change position.
			var angle := turn+2.399963*j+_rng.randf_range(-.34,.34)
			var radius := sqrt(j)*_rng.randf_range(7.,12.)
			var relative := centre+Vector2.from_angle(angle)*radius
			var quality := _rng.randf()
			var height := _rng.randf_range(.79,1.27)*size_m
			var width := _rng.randf_range(.78,1.17)*size_m
			var p := start+relative
			if not Rect2(start,Vector2(SIZE,SIZE)).has_point(p): continue
			if maxf(absf(p.x),absf(p.y))>Atlas.LIMIT: continue
			var slope := _slope(p,base,size,h)
			var rise := Vector2(slope.x,slope.z).length()
			if slope.y<4.1 or slope.y>338. or rise>1.61: continue
			var lee := clampf(.57-.28*slope.z+.15*slope.x+brush*.26,0.,1.)
			var line := 276.+lee*62.+woods*38.
			var survival := (1.-smoothstep(line-116.,line,slope.y))*(1.-smoothstep(.58,1.61,rise))
			if quality>=survival: continue
			var site: Dictionary = atlas.sites[atlas.cell(p)]
			var local: Vector2 = p-site.pos
			if maxf(absf(local.x),absf(local.y))<(585. if site.city>=0 else 98.): continue
			if site.sacred and local.distance_to(Atlas.TREE)<69.: continue
			var road := atlas.road_distance(p)
			if road<11. or (site.rice and atlas.field(site,p,road)>.01): continue
			var vigor := (.79+.21*lee)*(.58+.42*survival)
			var scale := Vector3(width,height,width*(.86+.25*quality))*vigor
			var frame := Basis(Vector3.UP,angle+quality*TAU).scaled_local(scale)
			var root := Vector3(relative.x,slope.y-.12,relative.y)
			poses.append(Transform3D(frame,root))
	return poses
