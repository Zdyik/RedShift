extends RefCounted
## A riverbank association. Coordinates stay in atlas metres across rebases.
const Blades = preload("trees/rain_blades.gd")
const Banyan = preload("trees/banyan.gd")
const Litter = preload("trees/rain_litter.gd")
const MARK := Vector2(31.,901.)
# A continuous opening from the bridge, through the waypoint and around
# the north side of the buttress roots. Units are atlas metres.
const TRAIL := [Vector2(16.,897.6), Vector2(25.,900.75), MARK,
	Vector2(37.,902.1), Vector2(44.,902.75), Vector2(51.,909.)]
const FIG := 4
const FERN := 5
const DUFF := 6
const FLOWER := 7
# A single sheltered hollow behind the ridge east of the trail. Outside
# this catchment Districts keeps the ordinary riparian and hill flora.
const CROWNS := [Vector3(43.,907.,1.02),Vector3(52.8,892.6,.85),
	Vector3(61.8,915.2,1.04),Vector3(55.6,934.1,.82)]
# Candidate roots, not guaranteed spawns. X, Z, mature scale, azimuth.
const POCKETS := {
	Blades.SHIELD:[Vector4(37.42,904.9,.94,.30),Vector4(41.7,912.4,.66,2.6),
		Vector4(60.2,917.1,.57,1.56),Vector4(62.,919.,.78,3.13),Vector4(72.,910.,.65,1.90),
		Vector4(66.,927.,.88,4.17),Vector4(99.,892.,.72,5.14),Vector4(80.1,928.,.56,1.2)],
	Blades.PLANTAIN:[Vector4(58.,935.,.86,2.14),Vector4(68.1,926.3,.72,3.63),
		Vector4(93.,918.,.95,1.17),Vector4(105.,924.,.69,.82)],
	Blades.STRIPE:[Vector4(46.2,909.2,.60,1.7),Vector4(45.9,910.,.49,2.9),
		Vector4(62.,915.8,.53,.86),Vector4(66.9,925.6,.66,5.3),Vector4(68.2,925.,.48,4.24)],
	FLOWER:[Vector4(48.7,916.6,.83,4.15),Vector4(68.9,927.1,.76,2.65),Vector4(69.3,927.3,.52,5.96)]
}
var blades := Blades.new()
var banyan := Banyan.new()
var litter := Litter.new()
var trunk := CylinderShape3D.new()
var roots := {}
var local := Vector2.ZERO

func _init() -> void:
	trunk.radius=.571
	trunk.height=4.2

func _add(kind: int,style: int,t: Transform3D) -> void:
	var id := Vector2i(kind,style)
	if not roots.has(id): roots[id]=[]
	roots[id].append(t)

static func trail_distance(p: Vector2) -> float:
	var distance := INF
	for i in range(1,TRAIL.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(p,TRAIL[i-1],TRAIL[i])
		distance=minf(distance,p.distance_to(nearest))
	return distance

static func humidity(p: Vector2,site: Dictionary) -> float:
	if site.city!=0: return 0.
	var q: Vector2 = p-site.pos
	var edge := ((q-Vector2(68.,913.))/Vector2(65.,62.)).length()
	return 1.-smoothstep(.60,1.,edge+.035*sin(q.x*.19-q.y*.08))

# Survey the actual relief and water line. The placement decision uses
# the same high resolution atlas at every LOD, only the final height snaps
# to the rendered terrain. This keeps a wet niche from moving on a rebase.
static func suitable(kind: int,p: Vector2,atlas) -> bool:
	var zone := humidity(p,atlas.sites[atlas.cell(p)])
	if zone<.19: return false
	if trail_distance(p)<(2.7 if kind==Blades.PLANTAIN else 1.65): return false
	var mask: Vector3=atlas.sample(p)
	if mask.x<.56 or mask.x>8. or mask.y<12. or absf(mask.z)>.05: return false
	var slope := Vector2(atlas.sample(p+Vector2(2.,0.)).x-mask.x,atlas.sample(p+Vector2(0.,2.)).x-mask.x)*.5
	if slope.length()>(.18 if kind==Blades.PLANTAIN else .32): return false
	var rim := 0.
	var bank := INF
	for i in 12:
		var d := Vector2.from_angle(i*PI/6.)
		rim=maxf(rim,atlas.sample(p+d*26.).x-mask.x)
		for dist in [26.,43.,58.,72.,86.]:
			if dist>=bank: break
			if atlas.sample(p+d*dist).x<=.10: bank=dist
	if kind==FIG: return rim>1. and bank<=86.
	var canopy := 99.
	for b: Vector3 in CROWNS:
		canopy=minf(canopy,p.distance_to(Vector2(b.x,b.y))/b.z)
	if kind==Blades.PLANTAIN:
		return bank<=58. and rim>1. and canopy>2.8 and mask.x<4.2
	if kind==Blades.STRIPE: return canopy<7. and bank<=86. and rim>1.6
	if kind==FLOWER: return bank<=72. and rim>1. and canopy>4.
	return bank<=86. and mask.x<5.1 and rim>1.8 and (canopy<8. or atlas.woods.get_noise_2d(p.x,p.y)>.22)

func _plant(kind: int,p: Vector2,scale: float,rot: float,variant: int,atlas,land,body: StaticBody3D) -> bool:
	var mask: Vector3=atlas.sample(p)
	if mask.z>.05 or mask.y<6. or mask.x<.36 or mask.x>13.: return false
	if kind not in [FERN,DUFF] and not suitable(kind,p,atlas): return false
	var h: float=land.height(p)
	if h<.26: return false
	var slope := Vector2(land.height(p+Vector2(.5,0.))-h,land.height(p+Vector2(0.,.5))-h)*2.
	if kind in [FERN,DUFF] and slope.length_squared()>.48: return false
	var up := Vector3(-slope.x,1.,-slope.y).normalized()
	var frame := Basis(Vector3.UP,rot)
	if kind!=FIG:
		var adapt := 1. if kind==DUFF else (.08 if kind==Blades.PLANTAIN else .34)
		frame=Basis(Quaternion(Vector3.UP,Vector3.UP.lerp(up,adapt).normalized()))*frame
	var sink := .144 if kind==FIG else (.018 if kind==DUFF else .025)
	var t := Transform3D(frame.scaled(Vector3.ONE*scale),Vector3(p.x-local.x,h-sink,p.y-local.y))
	_add(kind,variant,t)
	if kind==FIG:
		if body:
			var collision := CollisionShape3D.new()
			collision.shape=trunk
			collision.transform=t.translated_local(Vector3.UP*2.02)
			body.add_child(collision)
			var i := 0
			for rosette in banyan.sockets(variant):
				var size := (.58 if i%2==0 else .36)
				_add(Blades.CLIMBER,i%2,(t*rosette).scaled_local(Vector3.ONE*size))
				i+=1
	return true

func _understory(key: Vector2i,start: Vector2,atlas,land,body: StaticBody3D,batches: Dictionary) -> void:
	# Pockets of ferns seek the shade. The gaps between them belong to
	# the ordinary low grass, native herbs, fallen wood and dry leaf litter.
	var rng := RandomNumberGenerator.new()
	rng.seed=hash(key)+91147
	for i in 81:
		var p := start+Vector2(i%9+rand_offset(rng),floori(i/9.)+rand_offset(rng))*(64./9.)
		var cover := humidity(p,atlas.sites[atlas.cell(p)])
		if cover<.10: continue
		var site: Vector3=atlas.sample(p)
		var gradient: float = atlas.woods.get_noise_2d(p.x,p.y)
		var shade := .28+.63*gradient
		for stem: Vector3 in CROWNS:
			shade=maxf(shade,1.-smoothstep(2.,10.,p.distance_to(Vector2(stem.x,stem.y))))
		if site.x>9. or rng.randf()>cover*(.53+.7*shade): continue
		var spin := rng.randf()*TAU
		for j in range(3+int(6.*shade)):
			var q := p+Vector2.from_angle(spin+2.41*j)*(.55+.29*j)
			var fern := (j%3!=1 and shade>.29 and trail_distance(q)>1.1)
			_plant(FERN if fern else DUFF,q,rng.randf_range(.48,1.16),spin+1.71*j,0,atlas,land,body)

	# Temperate fringes. Use the local small-leaved wood and ferns where
	# the valley opens onto grassland. Leave the lee side of the path clear.
	for i in 104:
		var p := start+Vector2(rng.randf(),rng.randf())*64.
		var cover := humidity(p,atlas.sites[atlas.cell(p)])
		if cover<.12: continue
		var site: Vector3=atlas.sample(p)
		if site.y<7. or site.x<.81 or site.x>11.2: continue
		var away := trail_distance(p)
		if away<2.2: continue
		var wood: float=atlas.woods.get_noise_2d(p.x,p.y)
		var shade := 0.
		for c: Vector3 in CROWNS:
			shade=maxf(shade,1.-smoothstep(5.,12.,p.distance_to(Vector2(c.x,c.y))))
		var edge := 1.-smoothstep(.06,.37,absf(wood-.19))
		var density := .47*shade+.43*edge+.14*cover
		if rng.randf()>density: continue
		var style := i%3
		var id := "shrub"+str(style)
		if not batches.has(id): batches[id]=["shrub",style,[]]
		var size := rng.randf_range(.68,1.49)
		for j in (3 if edge>.67 or shade>.32 else 1):
			var q := p+Vector2.from_angle(i*1.3+j*2.31)*j*.67
			if trail_distance(q)<1.9: continue
			var h: float=land.height(q)
			if h<.51 or h>11.5 or atlas.road_distance(q)<6.: continue
			var frame := Basis(Vector3.UP,float(i)*3.56+j*2.71)
			var local_scale := size*(1.-.23*j)
			var pose := Transform3D(frame.scaled_local(Vector3(.96,1.38+.18*sin(i),1.14)*local_scale),Vector3(q.x-start.x,h-.058,q.y-start.y))
			batches[id][2].append(pose)
			if shade>.32:
				_plant(FERN,q+Vector2(.4,.32),.64+.27*size,j+i,0,atlas,land,body)

func populate(key: Vector2i,start: Vector2,lod: int,node: Node3D,atlas,land,batches: Dictionary,body: StaticBody3D) -> void:
	var bounds := Rect2(start,Vector2(64.,64.))
	if not bounds.intersects(Rect2(-3.,845.,142.,136.)): return
	roots.clear()
	local=start
	for i in CROWNS.size():
		var stem: Vector3=CROWNS[i]
		var p := Vector2(stem.x,stem.y)
		if bounds.has_point(p): _plant(FIG,p,stem.z,2.3*i+.61,i%3,atlas,land,body)
	if lod<2:
		for kind: int in POCKETS:
			if lod==1 and kind not in [Blades.SHIELD,Blades.PLANTAIN]: continue
			for i in POCKETS[kind].size():
				var candidate: Vector4=POCKETS[kind][i]
				var q := Vector2(candidate.x,candidate.y)
				if not bounds.has_point(q): continue
				_plant(kind,q,candidate.z,candidate.w,i%2 if kind<=1 else 0,atlas,land,body)
	if lod==0: _understory(key,start,atlas,land,body,batches)
	for id: Vector2i in roots:
		if id.x==FIG:
			batches["banyan"+str(id.y)]=["banyan",id.y,roots[id]]
		if lod>0:
			_draw(node,id,roots[id],lod,0.,0.)
		else:
			# The district is 64 m wide. Quadrants share range bounds for
			# both resolutions so crossing a seam cannot drop a whole clump.
			var sectors := {}
			for t: Transform3D in roots[id]:
				var slice := Vector2i(floori(t.origin.x/32.),floori(t.origin.z/32.))
				if not sectors.has(slice): sectors[slice]=[]
				sectors[slice].append(t)
			for group in sectors.values():
				var radius := 82. if id.x==FIG else (43. if id.x<=Blades.PLANTAIN else 29.)
				var far := 0. if id.x<=Blades.PLANTAIN or id.x==FIG else 74.
				var box := _draw(node,id,group,0,0.,radius)
				if body and id.x==Blades.PLANTAIN:
					for pose:Transform3D in group:
						var collision:=CollisionShape3D.new()
						collision.shape=blades.plantain_stems[id.y]
						collision.transform=pose
						body.add_child(collision)
				var low := _draw(node,id,group,1,radius,far)
				var lod_box := box.get_aabb().merge(low.get_aabb()).grow(.29)
				box.custom_aabb=lod_box
				low.custom_aabb=lod_box
	roots.clear()

static func rand_offset(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(.16,.84)

func _draw(node: Node3D,id: Vector2i,poses: Array,lod: int,near: float,far: float) -> MultiMeshInstance3D:
	var copies := MultiMesh.new()
	copies.transform_format=MultiMesh.TRANSFORM_3D
	var mesh: ArrayMesh
	if id.x==FIG: mesh=banyan.mesh(id.y,lod)
	elif id.x>=FERN: mesh=litter.mesh(id.x-FERN,lod)
	else: mesh=blades.mesh(id.x,id.y,lod)
	var row:=0
	if id.x==FIG and lod<2:
		row=preload("trees/crown_light.res").bind(mesh,"banyan",id.y,lod,Banyan.CROWN)
	copies.use_custom_data=row>0
	copies.mesh=mesh
	copies.instance_count=poses.size()
	for i in poses.size():
		copies.set_instance_transform(i,poses[i])
		if row>0:copies.set_instance_custom_data(i,Color(0.,0.,row,0.))
	var draw := MultiMeshInstance3D.new()
	draw.name="Grove_%d_%d_%d_%d"%[id.x,id.y,lod,node.get_child_count()]
	draw.multimesh=copies
	# A shared cull box already matches the two tiers. Both sides of
	# the swap must cast or the whole canopy suddenly loses its shadow.
	if lod>=2 and id.x!=FIG: draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.visibility_range_begin=near
	draw.visibility_range_end=far
	node.add_child(draw)
	return draw
