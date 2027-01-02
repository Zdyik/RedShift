extends Node3D
## A second ring of actual three-dimensional stands, seen above the valley
## floor and against the sky. Its inner edge overlaps the district pines.
## The shader fades stems individually between 723/865 and 2310/2860 m.
const Ground = preload("terrain.gd")
const Atlas = preload("atlas.gd")
const SIZE := 256
const INNER := 603.
# Keep one sector diagonal outside the last visible stem. The outer
# fade is offset by up to 48 m to let adjacent trees retire separately.
const OUTER := 3110.
const SPAN := 12
const PAD := Ground.STEP+2
var pending: Array[Vector2i] = []
var active := {}
var atlas: Atlas
var ground: Ground
var garden
var origin := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _variants := {}
var _eye := Vector2.INF
var _lens := 1.

# Keep a single draw per sector. Repack only if a complete 64 m cell
# has entered/left the zero-coverage region, never during either fade.
class Cover extends MultiMeshInstance3D:
	const STEP := 24.
	const EDGE := 181.1 + STEP # sector half diagonal + eye travel
	const CELL := 45.3 + STEP
	var meshes: Array
	var patches: Array[PackedFloat32Array] = []
	var mask := -1

	func plant(poses: Array[Transform3D],pair: Array) -> void:
		meshes=pair
		mask=-1
		patches.clear()
		for i in 16: patches.append(PackedFloat32Array())
		for tree in poses:
			var p:=tree.origin
			var b:=tree.basis
			var cell:=int(p.x/64.)+4*int(p.z/64.)
			patches[cell].append_array(PackedFloat32Array([
				b.x.x,b.y.x,b.z.x,p.x,b.x.y,b.y.y,b.z.y,p.y,b.x.z,b.y.z,b.z.z,p.z,
				fposmod(p.x*.39+p.z*.4,1.),0.,0.,-1.]))
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=pair[0]
		mm.instance_count=poses.size()
		multimesh=mm

	func crop(eye: Vector2,lens: float) -> void:
		if not multimesh: return
		var d:=eye.distance_to(Vector2(128.,128.))
		# The shorter index list is safe after every secondary spray
		# has converged. A telephoto view keeps both sprays for longer.
		var next: Mesh=meshes[1 if d>1720.*lens+EDGE else 0]
		if multimesh.mesh!=next: multimesh.mesh=next
		var live:=65535
		if d<693.-EDGE or d>2908.+EDGE:
			live=0
		elif d<693.+EDGE or d>2908.-EDGE:
			for i in 16:
				var r:=eye.distance_to(Vector2(i%4,i>>2)*64.+Vector2(32.,32.))
				if r<693.-CELL or r>2908.+CELL: live&=~(1<<i)
		if mask==live:return
		mask=live
		var data:=PackedFloat32Array()
		for i in 16:
			if live & (1<<i):data.append_array(patches[i])
		var count:=data.size()>>4
		if count:
			data.resize(multimesh.instance_count*16)
			multimesh.buffer=data
		multimesh.visible_instance_count=count

# boughs.gd emits a main spray and a smaller flank per branch at LOD 2.
# Fold the latter into a point, widening the former to retain crown area.
# Both index streams use the same vertex data and unmodified woody limbs.
func _pair(source: Mesh) -> Array:
	if _variants.has(source):return _variants[source]
	var arrays:=source.surface_get_arrays(0)
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var meta:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var moves:=PackedFloat32Array()
	moves.resize(pos.size()*3)
	var outer:=PackedInt32Array()
	var flank:=false
	for i in range(0,indices.size(),6):
		var k:=indices[i]
		if meta[k].x<2.5:
			outer.append_array(indices.slice(i,i+6))
			continue
		if not flank:outer.append_array(indices.slice(i,i+6))
		var centre:=(pos[k]+pos[k+1]+pos[k+2]+pos[k+3])*.25
		for v in range(k,k+4):
			var delta:=(pos[v]-centre)*(-1. if flank else .19)
			moves[v*3]=delta.x
			moves[v*3+1]=delta.y
			moves[v*3+2]=delta.z
		flank=not flank
	var pair: Array=[]
	arrays[Mesh.ARRAY_CUSTOM0]=moves
	for stream in [indices,outer]:
		var mesh:=ArrayMesh.new()
		arrays[Mesh.ARRAY_INDEX]=stream
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},
			Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.surface_set_material(0,source.surface_get_material(0))
		pair.append(mesh)
	_variants[source]=pair
	return pair

func _process(_delta:float) -> void:
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var eye:=Vector2(camera.global_position.x,camera.global_position.z)+origin
	var lens:=maxf(1.,absf(camera.get_camera_projection().y.y)*.61)
	if eye.distance_squared_to(_eye)<Cover.STEP*Cover.STEP and is_equal_approx(lens,_lens):return
	_refit(eye,lens)

func _refit(eye:Vector2,lens:float)->void:
	_eye=eye
	_lens=lens
	for k:Vector2i in active:
		active[k].crop(_eye-Vector2(k*SIZE),_lens)

func setup(data: Atlas,terrain: Ground,flora) -> void:
	process_priority=15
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
	if not _eye.is_finite():_eye=at
	pending.clear()
	var home := Vector2i((at/SIZE).floor())
	var wanted := {}
	for j in range(home.y-SPAN,home.y+SPAN+1):
		for i in range(home.x-SPAN,home.x+SPAN+1):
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
	var draw: Cover
	if active.has(key):
		draw = active[key]
	else:
		draw = Cover.new()
		draw.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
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
	draw.plant(poses,_pair(garden.mesh(habit,posmod(hash(key),3),2)))
	draw.crop(_eye-start,_lens)

# Sample the two actual coarse mesh triangles, not the continuous atlas
# function. On the escarpments those can disagree by tens of metres.
func _slope(p: Vector2,base: Vector2,size: int,h: PackedFloat32Array) -> Vector3:
	var segments:=Ground.resolution(size)
	var pad:=segments+3
	var stride := float(size)/segments
	var sub := (p-base)/stride
	var k := (int(sub.y)+1)*pad+int(sub.x)+1
	var uv := sub-sub.floor()
	var a := h[k]
	var b := h[k+1]
	var c := h[k+pad]
	if uv.x+uv.y<1.:
		return Vector3((b-a)/stride,a*(1.-uv.x-uv.y)+b*uv.x+c*uv.y,(c-a)/stride)
	var d := h[k+pad+1]
	return Vector3((d-c)/stride,d*(uv.x+uv.y-1.)+b*(1.-uv.y)+c*(1.-uv.x),(d-b)/stride)

static func rooted(yaw:float,grade:Vector2,size:Vector3) -> Basis:
	# The first few metres of cliff pines grow away from the rock.
	# The shared frame also orients the close range colliders.
	var rise:=grade.length()
	var lean:=grade.normalized()*(.41+.12*sin(yaw))*smoothstep(.69,4.95,rise)
	var up:=Vector3(-lean.x,1.,-lean.y).normalized()
	return (Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,yaw)).scaled_local(size)

func _stand(key: Vector2i,base: Vector2,size: int,h: PackedFloat32Array) -> Array[Transform3D]:
	var start := Vector2(key*SIZE)
	var poses: Array[Transform3D] = []
	_rng.seed = hash(key)+837432
	for cluster in 119:
		# Preserve the first seventeen lowland clusters and their RNG
		# sequence. Extra alpine colonies can occupy exposed high shelves.
		var centre := Vector2(_rng.randf(),_rng.randf())*SIZE
		var q := start+centre
		var woods := atlas.woods.get_noise_2d(q.x,q.y)
		var brush := atlas.flank.get_noise_2d(q.x*5.1,q.y*5.1)
		var protection := .53+woods*.89+brush*.36
		var alpine:=cluster>=17
		if alpine:protection=.735+woods*.56+brush*.42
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
			if slope.y<4.1 or slope.y>568.: continue
			var upland:=smoothstep(49.,101.,slope.y)
			if alpine and upland<=0.: continue
			var lee := clampf(.57-.28*slope.z+.15*slope.x+brush*.26,0.,1.)
			var line:=clampf(484.+lee*64.+woods*38.,460.,568.)
			var survival:=1.-smoothstep(line-122.,line,slope.y)
			# Broken ribs of taller trees lie between patches of scrub
			# and open rock. Retain ledges on strongly inclined faces.
			var scarp:=lerpf(1.61,4.24+brush*1.37+lee*.94,upland)
			survival*=1.-smoothstep(.58+.63*upland,scarp,rise)
			if alpine:survival*=upland
			if quality>=survival: continue
			var site: Dictionary = atlas.sites[atlas.cell(p)]
			var local: Vector2 = p-site.pos
			if maxf(absf(local.x),absf(local.y))<(585. if site.city>=0 else 98.): continue
			if site.sacred and local.distance_to(Atlas.TREE)<69.: continue
			var road := atlas.road_distance(p)
			if road<11. or (site.rice and atlas.field(site,p,road)>.01): continue
			var vigor := (.79+.21*lee)*(.58+.42*survival)
			# Exposed crowns flatten and get wind-pruned as the treeline
			# approaches. The broader crown survives against a bright sky.
			var exposed:=smoothstep(1.74,5.66,rise)
			var age:=.5+.5*cos(quality*18.1+angle*3.1)
			height*=(1.-.16*exposed)*(1.+upland*(.62*age-.12))
			width*=1.+upland*(.33+.32*age)
			var scale := Vector3(width,height,width*(.86+.25*quality))*vigor
			var frame := rooted(angle+quality*TAU,Vector2(slope.x,slope.z),scale)
			var root := Vector3(relative.x,slope.y-.12,relative.y)
			poses.append(Transform3D(frame,root))
	return poses
