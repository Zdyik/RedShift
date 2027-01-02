extends RefCounted
## One seed per colony. Roots can spill over a tile's edges, so the margins
## of the flower beds never follow streaming boundaries. Coordinates remain
## absolute until the last step to avoid moving patches when the origin shifts.
const Plants = preload("wilds_plants.gd")
const FloorField = preload("forest_floor.gd")
const BED := [Color("ffede0"),Color("ffb53e"),Color("f87c74"),
		Color("bbaaff"),Color("fbdee2"),Color("f78f3b")]
const RHODO := [Color("e84954"),Color("d9618d"),Color("fcb196")]
const LILIES := [Color("ec7899"),Color("f49fae"),Color("ffddd4")]
const CHANNEL := Rect2(-11,578,22,157)
const WHARF := Rect2(34,534,191,116)
const SANCTUARY := Rect2(540,418,204,83)
var _plants := Plants.new()
var woodland: FloorField
var _rng := RandomNumberGenerator.new()
var _patches := FastNoiseLite.new()

func _init() -> void:
	_patches.seed = 38234
	_patches.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_patches.frequency = .042
	_patches.fractal_octaves = 2

func populate(key: Vector2i,start: Vector2,lod: int,parent: Node3D,atlas,ground,
		trees: Dictionary = {}) -> void:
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
		if atlas.photo and lod==0 and h< -1.3:
			# Keep these independent of the colony seed used by lilies.
			_bed_drift(batches,ground,p,start,seed0+j*7039)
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
		var survivors := maxi(3,ceili(count*.28))
		if lod==1: count = survivors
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
				if not atlas.photo or (wood>.28 and q<.22): item = Plants.MOONCAP
			elif q<.12 and steep<.42:
				item = Plants.FERN if wood>.02 else Plants.FLOWERS
			if atlas.photo and wood>.06 and y>2.15 and steep<.63:
				if item in [Plants.FERN,Plants.AZALEA] and noise<.35: item = Plants.ROSETTE
				elif item==Plants.ROSETTE and noise>.73: item = Plants.FERN
			if atlas.photo:
				# Wind-exposed ends of the drift carry shorter plants. Use the
				# same decisions for the surviving roots in both detail levels.
				var fringe := smoothstep(.43,1.26,absf(s)+.38*absf(f))
				var damp := smoothstep(-.27,.48,wood+.24*patch+.18*(1.-fringe))
				if item==Plants.REEDS:
					scale *= .68+.27*noise
					if y>.18 and q>.76: item = Plants.SEDGE
				elif item==Plants.SILVER:
					# The lower bank also needs this transition. Unthinned
					# seed heads there used to make a bright solid shoreline.
					var rank := noise+.31*fringe+.14*damp
					if rank>.83: item = Plants.SEDGE
					elif rank>.69 and damp>.69 and y>1.32: item = Plants.ROSETTE
					else: scale *= (.81+.33*q)*(1.-.21*fringe)
				elif item==Plants.FLOWERS:
					if q<.18+.29*fringe: item = Plants.SEDGE
					elif noise<.13 and damp>.54: item = Plants.ROSETTE
					scale *= .83+.45*noise
				elif item==Plants.AZALEA:
					if q<.09+.18*fringe: item = Plants.FERN if damp>.43 else Plants.SEDGE
					scale *= (.76+.32*noise)*(1.-.31*fringe)
				elif item==Plants.MOONCAP: scale *= .62
				if item==Plants.SEDGE:
					if lod!=0: continue
					scale *= .79+.46*damp
			if item<0 or (lod==1 and item in [Plants.MOONCAP,Plants.PADS]): continue
			if lod==1 and item==Plants.FERN and not atlas.photo: continue
			if lod==1: scale *= 1.18
			var basis := Basis(Vector3.UP,angle)
			if item in [Plants.LOTUS,Plants.PADS]:
				# Each leaf follows the water in the vertex stage.
				y = 0.
			else:
				var gradient := slope
				if atlas.photo and steep>.16 and item not in [Plants.REEDS,Plants.SHINGLE]:
					gradient = Vector2(ground.height(pos+Vector2.RIGHT)-y,ground.height(pos+Vector2.DOWN)-y)
					if gradient.length_squared()>1.21: continue
				if gradient.length_squared()>.0144 and item!=Plants.REEDS:
					var tilt := gradient.limit_length(.83)
					if atlas.photo and item in [Plants.SILVER,Plants.AZALEA]: tilt *= .58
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
					scale *= 1.07+.45*noise
				if atlas.photo and item in [Plants.AZALEA,Plants.SILVER,Plants.REEDS,Plants.FLOWERS,Plants.FERN]:
					basis *= Basis.from_scale(Vector3(.77+.34*q,.83+.29*noise,1.08-.24*q))
				y -= .018*scale
			var transform := Transform3D(basis.scaled(Vector3.ONE*scale),Vector3(pos.x-start.x,y,pos.y-start.y))
			var tint := tone
			tint.a = noise
			if atlas.photo:
				if item==Plants.FLOWERS or item==Plants.AZALEA:
					var petal := Color("caa286") if item==Plants.AZALEA else Color("e2c590")
					tint = tone.lerp(petal,.21+.36*noise).darkened(.16*q)
				tint.a = clampf(.57*noise+.24*q+.16-.23*wood-.08*patch,0.,1.)
				# Negative age marks the smaller companions absent from LOD 1.
				# Fade their geometry and shadow together before the tile swap.
				if n>=survivors and item in [Plants.AZALEA,Plants.SILVER,Plants.REEDS,Plants.FLOWERS,Plants.FERN,Plants.ROSETTE]:
					tint.a = -1.-tint.a
			_add(batches,item,transform,tint)
	if atlas.photo and lod==0:
		_understory(batches,start,site,seed0,atlas,ground)
		_thickets(batches,start,site,atlas,ground,trees)
	if atlas.photo and batches.has(Plants.SHINGLE):
		var rocks := _clear_wet_stone(batches,lod)
		if woodland and lod==0: woodland.record_cobbles(key,start,rocks)
	for item: int in batches:
		var transforms: Array = batches[item][0]
		var colours: PackedColorArray = batches[item][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _plants.mesh(item,lod)
		if item==Plants.SHINGLE and lod==0:
			preload("rock_contacts.gd").shore(parent,mm.mesh,transforms,colours,atlas.photo)
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i,transforms[i])
			mm.set_instance_custom_data(i,colours[i])
		var layer := MultiMeshInstance3D.new()
		layer.name = "Wild_%d" % item
		layer.multimesh = mm
		# Culling uses the centre of this 64 m batch, not the individual
		# roots. Allow its diagonal and the overhang of the longest drift.
		if item==Plants.SEDGE: layer.visibility_range_end = 110.
		if item in [Plants.GRAVEL,Plants.TAPEGRASS]:
			layer.visibility_range_end = 63.
		if Plants.COLONY_REACH.has(item):
			layer.visibility_range_end = 52.+Plants.COLONY_REACH[item]
		# High-frequency flowers, plumes and herbs cast from their normal
		# geometry, including the leaf cutouts. Limit the next 64 m ring to
		# persistent/tall species; omit submerged grass and luminous spores.
		if item in [Plants.TAPEGRASS,Plants.MOONCAP]:
			layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif lod>0 and item not in [Plants.AZALEA,Plants.REEDS,Plants.SILVER,Plants.ROSETTE,Plants.FERN]:
			layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(layer)

# Reed clumps and cobbles can come from different drifts. Keep the
# seeds of both intact, removing only roots buried in an exposed rock.
func _clear_wet_stone(batches: Dictionary,lod: int) -> PackedVector3Array:
	# Include dry and sloping banks. Each satellite has its own footprint
	# so live shoots still occupy the gaps between adjacent cobbles.
	var stones := PackedVector3Array()
	var grid := {}
	for stone: Transform3D in batches[Plants.SHINGLE][0]:
		var scale_m := maxf(stone.basis.x.length(),stone.basis.z.length())
		for j in (5 if lod==0 else 2):
			var p := stone*_plants.cobble_center(j)
			var radius := _plants.cobble_radius(j)*scale_m*1.085
			var mark := Vector3(p.x,p.z,radius)
			stones.append(mark)
			var cell := Vector2i(floori(p.x*.25),floori(p.z*.25))
			if not grid.has(cell): grid[cell]=[]
			grid[cell].append(mark)
	for kind: int in [Plants.REEDS,Plants.SILVER,Plants.SEDGE,Plants.OATS,Plants.HAIRGRASS,Plants.FLOWERS,Plants.FERN,Plants.ROSETTE]:
		if not batches.has(kind): continue
		var poses: Array=batches[kind][0]
		var colours: PackedColorArray=batches[kind][1]
		for i in range(poses.size()-1,-1,-1):
			var pose: Transform3D=poses[i]
			var width := .285 if kind in [Plants.REEDS,Plants.SILVER] else .13
			if _in_stone(grid,pose.origin,width*pose.basis.x.length()):
				poses.remove_at(i)
				colours.remove_at(i)
		if poses.is_empty(): batches.erase(kind)
	return stones

func _in_stone(grid: Dictionary,root: Vector3,width: float) -> bool:
	var cell := Vector2i(floori(root.x*.25),floori(root.z*.25))
	for i in range(-1,2):
		for j in range(-1,2):
			var bin := cell+Vector2i(i,j)
			if not grid.has(bin): continue
			for rock: Vector3 in grid[bin]:
				var distance2 := Vector2(root.x-rock.x,root.z-rock.y).length_squared()
				if distance2<(rock.z+width)*(rock.z+width): return true
	return false

func _bed_drift(batches: Dictionary, ground, p: Vector2, start: Vector2, seed_id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	# Gravel travels in loose bars. Each cluster is seated on the
	# rendered triangles, not at the interpolated central elevation.
	for j in 11:
		var pos := p+Vector2(rng.randf_range(-6.,6.),rng.randf_range(-4.,4.))
		var h: float = ground.height(pos)
		if h> -1.13: continue
		var n := Vector3(h-ground.height(pos+Vector2(.34,0.)),.34,h-ground.height(pos+Vector2(0.,.34))).normalized()
		if n.y<.49: continue
		var size := .46+1.26*pow(rng.randf(),2.71)
		var slope := Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,rng.randf()*TAU)
		var root := Vector3(pos.x-start.x,h-.035*size,pos.y-start.y)
		var basis := slope*Basis.from_scale(Vector3(size,size*.77,size*.87))
		if j%3==0 and h> -7.:
			var flow: Vector2 = ground.current.velocity(pos)
			var dye := Color(flow.x,flow.y,rng.randf(),rng.randf())
			var tuft := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.83,1.61))
			_add(batches,Plants.TAPEGRASS,Transform3D(tuft,root),dye)
		else:
			_add(batches,Plants.GRAVEL,Transform3D(basis,root),Color(1.,1.,1.,rng.randf()))

func _add(batches: Dictionary,item: int,t: Transform3D,tint: Color) -> void:
	if not batches.has(item): batches[item] = [[],PackedColorArray()]
	batches[item][0].append(t)
	batches[item][1].append(tint)

# Scatter rooted, ground-hugging colonies, independent of the flower seed
# sequence. Sample the visible terrain instead of projecting a flat carpet.
static func ground_flora(h:float,steep:float,wood:float,patch:float,sample:float) -> int:
	# Damp silt, sheltered gullies, clearings and windward scree have
	# different plants. Patches come from a continuous atlas-space field.
	if h<1.24 or h>290. or steep>1.05: return -1
	if h>135. or steep>.58:
		return Plants.OATS if sample<.68 else Plants.SEDGE
	if h<4.65 or wood>.22:
		if sample<.37+.17*patch: return Plants.NETTLE
		return Plants.HAIRGRASS if sample<.83 else Plants.BRAKE
	if patch<-.19 or wood<-.11:
		return Plants.DANDELION if sample<.24 else Plants.OATS
	if sample<.23: return Plants.NETTLE if wood>.07 else Plants.DANDELION
	return Plants.HAIRGRASS if sample<.81 else Plants.HERBS

func _understory(batches: Dictionary,start: Vector2,site: Dictionary,seed0: int,atlas,ground) -> void:
	for j in 168:
		# A steep edge can gain or lose a root when neighbouring terrain
		# refines. Keep the other colonies anchored to the same samples.
		_rng.seed = seed0+190949+j*473921
		var p := start+Vector2(_rng.randf(),_rng.randf())*64.
		var road: float = atlas.road_distance(p)
		if road<5.2: continue
		var local: Vector2 = p-site.pos
		var r := maxf(absf(local.x),absf(local.y))
		var garden: bool = site.city>=0 and r<563.
		if garden:
			if r<501. or road<10. or absf(local.x)<8.: continue
			if site.city==1 and WHARF.grow(2.).has_point(local): continue
			if site.city==2 and SANCTUARY.grow(2.).has_point(local): continue
		elif not _clear(site,p,road,atlas): continue
		var h: float = ground.height(p)
		if h<1.32 or h>284.: continue
		var patch := _patches.get_noise_2d(p.x+73.,p.y-129.)
		if not garden and patch<-.13 and road>12. and j%3==0: continue
		var slope := Vector2(ground.height(p+Vector2.RIGHT)-h,ground.height(p+Vector2.DOWN)-h)
		# Let occasional leaf mats cling to cut banks above the grass line.
		var bank := slope.length_squared()>.44
		if bank and (slope.length_squared()>1.42 or patch<.03): continue
		var tilt := Basis(Quaternion(Vector3.UP,Vector3(-slope.x,1.,-slope.y).normalized()))
		var thicket := smoothstep(-.31,.54,patch)
		var n := 2+roundi(3.*thicket)
		var wooded: float = atlas.woods.get_noise_2d(p.x,p.y)
		var border := thicket>.45 and j%4==1 and not garden
		# Reassign the existing sedge samples instead of overlaying yet
		# another uniform layer. On exposed ground only a few plants take.
		var shade := smoothstep(-.31,.44,wooded+.27*patch+.16*slope.y)
		if bank: n = 2
		var turn := _rng.randf()*TAU
		for i in n:
			var offset := Vector2.from_angle(turn+i*2.39996)*_rng.randf_range(.09,1.75)
			var at := p+offset
			if not garden and (road<6.4 or r<565. or site.rice):
				var edge: float = atlas.road_distance(at) if road<6.4 or site.rice else road
				if not _clear(site,at,edge,atlas): continue
			if garden:
				var point: Vector2 = at-site.pos
				if atlas.road_distance(at)<8. or minf(absf(point.x),absf(point.y))<7.: continue
				if atlas.gate_basin(site.city,point,.65):continue
				if site.city==1 and WHARF.has_point(point): continue
				if site.city==2 and SANCTUARY.has_point(point): continue
			var y: float = ground.height(at)
			if absf(y-h-slope.dot(offset))>.21: continue
			if y<1.12: continue
			var pos := p-start+offset
			var s := _rng.randf_range(.59,1.18)*(.75+.5*thicket)
			var scale := Vector3(s,s*_rng.randf_range(.66,1.32),s)
			if garden: scale.y *= .78
			var basis := (tilt*Basis(Vector3.UP,_rng.randf()*TAU)).scaled_local(scale)
			var t := Transform3D(basis,Vector3(pos.x,y-.019,pos.y))
			var age := _rng.randf()
			var species := Plants.SEDGE
			if bank:
				species = Plants.ROSETTE if i==0 else Plants.HERBS
			elif border:
				if i==0 and age<.12+.49*shade: species = Plants.BRUSH
				elif i==1 and shade>.24: species = Plants.BRAKE
				else: species = Plants.HERBS if age<.72 else Plants.SEDGE
			elif not garden and i==0 and thicket>.44 and age<.39:
				# Small colonies outside the dominant beds break up the
				# abrupt boundary between grassy gaps and woody understory.
				var wood: float = atlas.woods.get_noise_2d(at.x,at.y)
				if wood>.18: species = Plants.FERN if age<.14 else Plants.ROSETTE
				elif age<.19: species = Plants.SILVER
			var cover := ground_flora(y,slope.length(),wooded,patch,age)
			if cover>=0 and species==Plants.SEDGE and i%2==0:
				species = cover
				if species==Plants.DANDELION and i>0: species=Plants.OATS
				if species in [Plants.OATS,Plants.HAIRGRASS]: t=t.scaled_local(Vector3(1.,.84,1.))
			if bank or border or Plants.COLONY_REACH.has(species):
				var dye := Color(1.14,1.,.72).lerp(Color(.64,.86,.81),shade)
				dye.a = -3.-age
				_add(batches,species,t,dye)
			else:
				_add(batches,species,t,Color(1.,1.,1.,-1.-age))

# Colonies read the real adult trees rather than resampling the district
# noise. A tree owns all its offshoots, including any overhanging the next
# 64 m square. Their seed is independent of draw order, LOD and origin.
func _thickets(batches: Dictionary,start: Vector2,site: Dictionary,atlas,ground,trees: Dictionary) -> void:
	for family: Array in trees.values():
		if family[0] not in ["dawn_redwood","hackberry","juniper","pine","maple","willow","blossom","jl_tree"]: continue
		for t: Transform3D in family[2]:
			var root := start+Vector2(t.origin.x,t.origin.z)
			var loc: Vector2 = (root-site.pos).abs()
			var reach := maxf(loc.x,loc.y)
			var garden: bool = site.city>=0 and reach<568.
			if t.origin.y<1.1 or t.origin.y>287.: continue
			if reach<(506. if site.city>=0 else 78.): continue
			var key := Vector2i((root*32.).round())
			_rng.seed = hash(key)+829493
			var patch := _patches.get_noise_2d(root.x+73.,root.y-129.)
			var rain: float = atlas.woods.get_noise_2d(root.x,root.y)
			var damp := smoothstep(-.45,.58,.55*patch+.63*rain+.26*(1.-smoothstep(1.,9.,t.origin.y)))
			var vigor := clampf(.57*damp+.43*_rng.randf()+.22*patch,.04,1.)
			var size := clampf(t.basis.y.length(),.58,1.35)
			# Arc into the lee of the crown, leaving one side of each
			# trunk open and alternating clumps with clearings.
			var wind := 3.46+_rng.randf_range(-1.64,1.64)
			var count := 3+roundi(8.*vigor)
			if patch<-.31: count = 2
			for i in count:
				var q := _rng.randf()
				var tall := i==0 or (i==4 and q<.51)
				var angle := wind+_rng.randfn(.0,.91)+(.94 if tall else 0.)
				var spread := _rng.randf_range(1.67,3.67) if tall else _rng.randf_range(.65,2.54)
				var at := root+Vector2.from_angle(angle)*spread*size
				var road: float = atlas.road_distance(at)
				var local: Vector2 = at-site.pos
				if garden:
					var street := local.abs()
					if road<10. or minf(street.x,street.y)<8.5 or maxf(street.x,street.y)<503.: continue
					if atlas.gate_basin(site.city,local,.93):continue
					if site.city==1 and WHARF.grow(3.).has_point(local): continue
					if site.city==2 and SANCTUARY.grow(3.).has_point(local): continue
				elif road<5.64 or not _clear(site,at,road,atlas): continue
				var y: float = ground.height(at)
				if y<.91 or y>292.: continue
				var grade := Vector2(ground.height(at+Vector2.RIGHT*.59)-y,
						ground.height(at+Vector2.DOWN*.59)-y)/.59
				if grade.length_squared()>.63: continue
				var item := Plants.HERBS
				if tall and q<.42+vigor*.41:
					item = Plants.BRUSH
				elif q<.21+.51*damp:
					item = Plants.BRAKE
				elif q<.74:
					item = Plants.ROSETTE
				var s := _rng.randf_range(.72,1.33)*(.87+.34*vigor)
				var ratio := _rng.randf_range(.74,1.24)
				if item==Plants.BRUSH:
					grade *= .29
					ratio *= .83+.21*size
				elif item==Plants.BRAKE: grade *= .71
				elif item==Plants.HERBS: s *= 1.19
				if garden: s *= .79
				var up := Vector3(-grade.x,1.,-grade.y).normalized()
				var pose := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,_rng.randf()*TAU)
				pose = pose.scaled_local(Vector3(s,ratio*s,s*_rng.randf_range(.69,1.18)))
				var center := Vector3(at.x-start.x,y-.014,at.y-start.y)
				var shade := clampf(.61*damp+.32*(1.-q)+.22*(1.-spread*.25),0.,1.)
				var dye := Color(1.18,1.03,.68).lerp(Color(.56,.88,.83),shade)
				dye.a = -3.-clampf(.4*q+.21*_rng.randf()+.46*(1.-damp),0.,1.)
				_add(batches,item,Transform3D(pose,center),dye)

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
	elif atlas.photo and site.sacred and local.distance_to(atlas.TREE)<29.:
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
