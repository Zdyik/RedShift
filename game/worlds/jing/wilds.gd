extends RefCounted
## One seed per colony. Roots can spill over a tile's edges, so the margins
## of the flower beds never follow streaming boundaries. Coordinates remain
## absolute until the last step to avoid moving patches when the origin shifts.
const Plants = preload("wilds_plants.gd")
const BED := [Color("ffede0"),Color("ffb53e"),Color("f87c74"),
		Color("bbaaff"),Color("fbdee2"),Color("f78f3b")]
const RHODO := [Color("e84954"),Color("d9618d"),Color("fcb196")]
const LILIES := [Color("ec7899"),Color("f49fae"),Color("ffddd4")]
const CHANNEL := Rect2(-11,578,22,157)
const WHARF := Rect2(34,534,191,116)
const SANCTUARY := Rect2(540,418,204,83)
var _plants := Plants.new()
var _rng := RandomNumberGenerator.new()
var _patches := FastNoiseLite.new()

func _init() -> void:
	_patches.seed = 38234
	_patches.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_patches.frequency = .042
	_patches.fractal_octaves = 2

func populate(key: Vector2i,start: Vector2,lod: int,parent: Node3D,atlas,ground) -> void:
	if lod>1: return
	_plants.set_photo(atlas.photo)
	var centre := start+Vector2.ONE*32.
	var site: Dictionary = atlas.sites[atlas.cell(centre)]
	var delta: Vector2 = (centre-site.pos).abs()
	if site.city>=0 and maxf(delta.x,delta.y)<490.: return
	var batches := {}
	var seed0 := hash(key)+323897
	for j in 56:
		_rng.seed = seed0+j*12285823
		var p := start+Vector2(_rng.randf(),_rng.randf())*64.
		var h: float = ground.height(p)
		if h < -5. or h > 453.: continue
		var road: float = atlas.road_distance(p)
		if not _clear(site,p,road,atlas): continue
		var slope := Vector2(ground.height(p+Vector2.RIGHT*1.72)-h,ground.height(p+Vector2.DOWN*1.72)-h)/1.72
		var steep := slope.length()
		if steep>1.55 and h>2.1: continue
		var wood: float = atlas.woods.get_noise_2d(p.x,p.y)
		var patch := _patches.get_noise_2d(p.x,p.y)
		var kind := _species(h,steep,wood,patch,road)
		if kind<0: continue
		# Wetter, sheltered sites carry a second stratum of ferns and broad leaves.
		if atlas.photo and h>2.15 and h<252. and steep<.51 and wood>.09 and j%3==0:
			kind = Plants.ROSETTE if patch<.16 else Plants.FERN
		var shore := h<2.15
		var tone: Color = BED[posmod(floori(wood*6.+patch*4.)+site.style,BED.size())]
		if kind==Plants.AZALEA: tone = RHODO[_rng.randi()%RHODO.size()]
		if shore: tone = LILIES[_rng.randi()%LILIES.size()]
		# Long, shallow drifts along a contour. A secondary sinusoidal
		# bend breaks the silhouette where they run over nearly level ground.
		var bearing := slope.angle()+PI*.5 if steep>.068 else _rng.randf()*TAU
		var along := Vector2.from_angle(bearing)
		var across := along.orthogonal()
		var extent := _rng.randf_range(2.9,7.84)
		var width := _rng.randf_range(.71,2.39)
		var count := _rng.randi_range(13,24)
		if shore:
			count = 31
			extent *= 1.39
			width += 1.1
		elif kind in [Plants.AZALEA,Plants.FERN,Plants.SHINGLE,Plants.ROSETTE]:
			count = _rng.randi_range(5,10)
		elif kind==Plants.FLOWERS:
			count += 10
		if lod==1: count = maxi(3,ceili(count*.28))
		var spin := _rng.randf()*TAU
		for n in count:
			var s := _rng.randf_range(-1.,1.)
			var f := _rng.randf_range(-1.,1.)
			var pos := p+along*s*extent+across*width*(f*(1.-.49*s*s)+.71*sin(spin+s*3.42))
			var q := _rng.randf()
			var scale := _rng.randf_range(.67,1.41)*(1.09-.21*absf(s))
			var angle := _rng.randf()*TAU
			var noise := _rng.randf()
			var d: float = atlas.road_distance(pos) if road<17. or site.rice else road
			if not _clear(site,pos,d,atlas): continue
			var y: float = ground.height(pos)
			var item := kind
			if y<2.15:
				item = _waterside(y,q)
			elif shore:
				item = Plants.SILVER if q<.61 else Plants.SHINGLE
			elif wood>.122 and steep<.53 and n<2 and q<.55:
				item = Plants.MOONCAP
			elif q<.12 and steep<.42:
				item = Plants.FERN if wood>.02 else Plants.FLOWERS
			if atlas.photo and wood>.06 and y>2.15 and steep<.63:
				if item in [Plants.FERN,Plants.AZALEA] and noise<.35: item = Plants.ROSETTE
				elif item==Plants.ROSETTE and noise>.73: item = Plants.FERN
			if item<0 or (lod==1 and item in [Plants.MOONCAP,Plants.PADS]): continue
			if lod==1 and item==Plants.FERN and not atlas.photo: continue
			if lod==1: scale *= 1.18
			var basis := Basis(Vector3.UP,angle)
			if item in [Plants.LOTUS,Plants.PADS]:
				# Water is flat, in contrast to the sloping river bed below it.
				y = .007+.027*noise
			else:
				if steep>.12 and item!=Plants.REEDS:
					var tilt := slope.limit_length(.83)
					var normal := Vector3(-tilt.x,1.,-tilt.y).normalized()
					basis = Basis(Quaternion(Vector3.UP,normal))*basis
				if item==Plants.SHINGLE:
					scale *= .61+noise*1.71
					basis *= Basis.from_scale(Vector3(.91+q*.52,.84+.73*s*s,1.))
				elif item==Plants.MOONCAP:
					scale *= 1.24
				elif item==Plants.FLOWERS and d<8.:
					scale *= .82
				elif item==Plants.ROSETTE:
					scale *= 1.44
				y -= .018*scale
			var transform := Transform3D(basis.scaled(Vector3.ONE*scale),Vector3(pos.x-start.x,y,pos.y-start.y))
			var tint := tone
			tint.a = noise
			if not batches.has(item): batches[item] = [[],PackedColorArray()]
			batches[item][0].append(transform)
			batches[item][1].append(tint)
	for item: int in batches:
		var transforms: Array = batches[item][0]
		var colours: PackedColorArray = batches[item][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _plants.mesh(item,lod)
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i,transforms[i])
			mm.set_instance_custom_data(i,colours[i])
		var layer := MultiMeshInstance3D.new()
		layer.name = "Wild_%d" % item
		layer.multimesh = mm
		if lod==1 or item not in [Plants.AZALEA,Plants.SHINGLE,Plants.ROSETTE,Plants.FERN]:
			layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif item==Plants.FERN and not atlas.photo:
			layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(layer)

func _clear(site: Dictionary,p: Vector2,road: float,atlas) -> bool:
	if road<4.55: return false
	var local: Vector2 = p-site.pos
	var r := maxf(absf(local.x),absf(local.y))
	if site.city>=0:
		if r<535. or (r<563. and road<33.): return false
		if site.city<2 and CHANNEL.has_point(local): return false
		if site.city==1 and WHARF.has_point(local): return false
		if site.city==2 and SANCTUARY.has_point(local): return false
	elif r<71. or (site.rice and atlas.field(site,p,road)>.20):
		return false
	return true

func _species(h: float,steep: float,wood: float,patch: float,road: float) -> int:
	var r := _rng.randf()
	if h<2.15: return Plants.REEDS
	if steep>.66 or h>287.: return Plants.SHINGLE if r<.59 else -1
	if road>16. and patch<-.18 and r<.81: return -1
	if wood>.15:
		if r<.47: return Plants.FERN
		if r<.76: return Plants.AZALEA
	if r<.41: return Plants.FLOWERS
	if r<.76: return Plants.SILVER
	if r<.9: return Plants.AZALEA
	return Plants.SHINGLE

func _waterside(y: float,r: float) -> int:
	if y< -4.6: return -1
	if y<-.28: return Plants.LOTUS if r<.31 else Plants.PADS
	if y<.23: return Plants.REEDS if r<.83 else Plants.SHINGLE
	if y<1.02: return Plants.SHINGLE if r<.63 else Plants.REEDS
	return Plants.SILVER if r<.66 else Plants.SHINGLE
