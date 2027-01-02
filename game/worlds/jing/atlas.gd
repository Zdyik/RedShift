extends RefCounted
## Metric coordinates. All positions, paths, navigation marks and render LODs
## share this immutable atlas. Only the active neighbourhood gets instantiated.
const LIMIT := 32000.0
const GRID := 2048.0
const CITIES := [Vector2i(0, 0), Vector2i(10, 5), Vector2i(-11, -6)]
const TITLES := ["绛京", "澄江府", "雁回关"]
const KINDS := ["驿", "寺", "庄", "里", "院", "集"]
const PREFIX := ["云", "霜", "洗", "浮", "听", "青", "含", "落", "沉", "晚", "春", "栖", "飞", "朝", "镜", "白", "孤", "回", "紫", "碧", "迎", "鸣", "渡", "横", "兰", "照", "寒", "望", "隐", "归", "玉"]
const SUFFIX := ["松", "霞", "月", "水", "川", "鹤", "烟", "竹", "泉", "琼", "露", "雨", "枫", "星", "潮", "风", "雪", "山", "桐", "云", "萤", "花", "沙", "岚", "溪", "钟", "石", "雁", "池", "林", "梅"]
const RIVER_Z := 656.0
const PADDY := Vector2i(1,0)
const TREE_SITE := Vector2i(10,4)
const TREE := Vector2(-134,138)
const BIN := 256.0
var sites := {}
var photo := false
var routes: Array[PackedVector2Array] = []
var bins := {}
var ridges := {}
var broad := _noise(993, 0.00049, 2)
var peaks := _noise(307, 0.00155, 4)
var ripple := _noise(123, 0.009, 3)
var basin := _noise(808, 0.00125, 2)
var woods := _noise(701, 0.0065, 2)
var flank := _noise(1605, .0039, 3)
var strata := _noise(2746, .00112, 4)
var drainage := _noise(5497, .0042, 3)
var uplift := _noise(134, .00081, 2)
var buttress := _noise(3371, .0098, 2)

static func _noise(key: int, freq: float, octaves: int) -> FastNoiseLite:
	var field := FastNoiseLite.new()
	field.seed = key
	field.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	field.frequency = freq
	field.fractal_octaves = octaves
	field.fractal_gain = 0.42
	return field

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 62418
	for j in range(-15, 16):
		for i in range(-15, 16):
			var k := Vector2i(i, j)
			var city := CITIES.find(k)
			var pos := Vector2(k) * GRID
			var style := 2 if i < -4 or j < -8 else (1 if i > 4 or j > 6 else 0)
			var variant := rng.randi_range(0, 5)
			var title: String
			if city >= 0:
				title = TITLES[city]
				style = city
			else:
				pos += Vector2(rng.randf_range(-390, 390), rng.randf_range(-390, 390)).round()
				title = PREFIX[posmod(i * 7 + j * 3, 31)] + SUFFIX[posmod(j * 5 - i, 31)] + KINDS[variant]
			var rice := k == PADDY or (city < 0 and style != 2 and variant in [2,4] and (i+j)%2 == 0)
			var sacred := k == TREE_SITE or (city < 0 and variant == 1 and posmod(i+2*j,4)==0)
			sites[k] = {"pos": pos, "city": city, "style": style, "variant": variant,
				"title": title, "rice": rice and not sacred, "sacred": sacred}
	for centre: Vector2i in CITIES:
		for j in range(-1, 2):
			for i in range(-1, 2): ridges[centre + Vector2i(i, j)] = Vector2(centre) * GRID
	for key: Vector2i in sites:
		for axis: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var to := key + axis
			if sites.has(to):
				_route(sites[key], sites[to], Vector2(axis), rng)
			else:
				_index_path(PackedVector2Array([sites[key].pos, sites[key].pos + Vector2(axis) * GRID]))
			if not sites.has(key - axis):
				_index_path(PackedVector2Array([sites[key].pos, sites[key].pos - Vector2(axis) * GRID]))

func _route(a: Dictionary, b: Dictionary, axis: Vector2, rng: RandomNumberGenerator) -> void:
	# A straight run at both ends keeps the through roads aligned with all four gates.
	var start: Vector2 = a.pos + axis * (824.0 if a.city >= 0 else 106.0)
	var end: Vector2 = b.pos - axis * (824.0 if b.city >= 0 else 106.0)
	var bend := axis.orthogonal() * rng.randf_range(-175, 175)
	var reach := axis * (end - start).dot(axis) * 0.29
	var line := PackedVector2Array([a.pos, start])
	for j in range(1, 9):
		line.append(start.bezier_interpolate(start + reach + bend, end - reach + bend, end, j / 8.0))
	line.append(b.pos)
	_index_path(line)

func _index_path(line: PackedVector2Array) -> void:
	routes.append(line)
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var lo := Vector2i(((a.min(b) - Vector2.ONE * 172.0) / BIN).floor())
		var hi := Vector2i(((a.max(b) + Vector2.ONE * 172.0) / BIN).floor())
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var key := Vector2i(x, y)
				if not bins.has(key): bins[key] = []
				bins[key].append(a)
				bins[key].append(b)

func road_distance(p: Vector2) -> float:
	return track_offset(p).length()

# Interpolate the vector first, then take its length in the shader. Opposite
# sides of a diagonal track can have identical distances on a 2 m grid.
func track_offset(p: Vector2) -> Vector2:
	var key := Vector2i((p / BIN).floor())
	var best := Vector2(170.,0.)
	if not bins.has(key): return best
	var pairs: Array = bins[key]
	var d2 := 170.0 * 170.0
	for i in range(0, pairs.size(), 2):
		var delta := p - Geometry2D.get_closest_point_to_segment(p,pairs[i],pairs[i+1])
		var ds := delta.length_squared()
		if ds < d2:
			d2 = ds
			best = delta
	return best

# The eight raised pools beyond the gates lie outside the paving mask.
# Fold axes so every rotation uses the actual 12 x 20 m footprint.
static func gate_basin(city:int,local:Vector2,margin:float)->bool:
	if city<0 or city>1:return false
	var p:=local.abs()
	return absf(maxf(p.x,p.y)-506.)<=10.+margin and absf(minf(p.x,p.y)-20.)<=6.+margin

func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / GRID).round()).clamp(Vector2i(-15, -15), Vector2i(15, 15))

func elevation(p: Vector2) -> float:
	return 4.0 + 55.0 * smoothstep(-0.34, 0.72, broad.get_noise_2d(p.x, p.y)) + 68.0 * smoothstep(3500, 18500, -p.x)

func site_y(s: Dictionary) -> float:
	if s.city >= 0: return 96.0 if s.city == 2 else 4.0
	return elevation(s.pos)

# A buffer around the village, paths and field edges keeps each bank walkable.
func field(site: Dictionary, p: Vector2, road := -1.) -> float:
	var apron := _field_apron(site,p,road)
	if apron<=0. or not photo: return apron
	# Leave wooded fingers along drains. The height field must continue
	# across them, or a notch can cut straight through the retaining bank.
	var q: Vector2 = p-site.pos
	var gully := q.x+.37*q.y+16.*sin(.033*q.y+.74*sin(q.x*.019))+14.*flank.get_noise_2d(p.x,p.y)
	var down := q.y-.43*q.x+12.*cos(q.x*.046)+21.*basin.get_noise_2d(p.x*4.,p.y*4.)
	var margin := minf(absf(fposmod(gully+55.,143.)-71.5),absf(fposmod(down+49.,192.)-96.))
	var grass := smoothstep(3.,16.,margin+3.*sin(.073*p.y+.035*p.x))
	var landing := 1.-smoothstep(7.,24.,q.distance_to(Vector2(155.,184.)))
	return apron*lerpf(.066,1.,maxf(grass,landing))

func _field_apron(site: Dictionary,p: Vector2,road: float) -> float:
	if not site.rice: return 0.
	var q: Vector2 = (p-site.pos)*Vector2(1.,.89)
	var radius := q.length()
	if radius < 94. or radius > 428.: return 0.
	var falloff := smoothstep(94.,128.,radius)*(1.-smoothstep(284.,428.,radius))
	return falloff*smoothstep(8.,77.,road if road >= 0. else road_distance(p))

func flooded(p: Vector2) -> bool:
	# Same parcel seed and water table as rice_land.gdshaderinc. The final
	# wet mask in the land shader trims banks against the triangulated slope.
	var site: Dictionary = sites[cell(p)]
	if not site.rice or field(site,p)<.71: return false
	var level := terrace(p-site.pos)
	var strip := floorf(level)
	var lip := level-strip
	var plot := (p.x*.81+p.y*.58+4.7*sin(p.x*.076-p.y*.033))/34.+.47*sin(strip*1.79)
	var bank := absf(fposmod(plot+.5,1.)-.5)
	if bank<.026 or lip>.69: return false
	var wet := .46+.31*cos(floorf(plot)*2.34+strip*4.)
	var age := .5+.26*sin(strip*2.7+.4)+.25*sin(3.81*floorf(plot)+strip*1.21)
	return (wet>.68 and age<.41 and lip<.58) or (wet>.37 and lip>.60)

func terrace(q: Vector2) -> float:
	var radius := (q*Vector2(1.,.89)).length()
	if photo:
		# Cut branching, asymmetric shelves along the hillside. Adjacent
		# basins have different slopes and bend independently of the road.
		var x := q.x+17.*sin(.032*q.y+.008*q.x)
		var z := q.y+11.*sin(.019*q.x-.026*q.y)
		var grade := .56*radius+.26*absf(x-.44*z)+.32*absf(z+.48*x)
		var meander := 13.*sin(.039*x+.012*z)+8.*cos(.051*z-.022*x)
		var drift := 17.*ripple.get_noise_2d(x*.84,z*.72)
		return maxf(.0,(grade+meander+drift-91.)/13.6)
	return maxf(0.,(radius - 98. + 17.*sin(q.x*.036+.46*sin(q.y*.043)) + 13.*cos(q.y*.047+q.x*.012))/15.5)

# The two headwaters above Yanhuiguan have different structural dips.
# A long east-west divide falls away to the pass. The western catchment
# wraps around a lower, blunter wall, with a detached shoulder at its foot.
# Coordinates are metres measured from the city, independent of the viewer.
func _western_divide(q:Vector2,grain:float,massif:float,spur:float)->float:
	var east:=q.x>0.
	var axis:=Vector2(.948,-.318) if east else Vector2(.221,.975)
	var delta:=q-(Vector2(1217.,-786.) if east else Vector2(-1245.,896.))
	var along:=delta.dot(axis)
	var across:=delta.dot(axis.orthogonal())
	var top:=1.-smoothstep(166.,1170. if east else 953.,absf(along))
	if top==0. or absf(across)>1130.:return 0.
	var meander:=79.*sin(along*.0057)+127.*massif+29.*spur
	var d:=across+meander
	var shoulder:=1.-smoothstep(24.,543.,absf(d-284.+66.*sin(.008*along)))
	var face:=1.-smoothstep(31.,449. if d<0. else 770.,absf(d))
	var spine:=1.-smoothstep(9.,201.,absf(d-38.*spur))
	var notch:=1.-smoothstep(12.,103.,absf(along-433.+58.*spur+.28*d))
	var bench:=maxf(.65*shoulder,.81*face+.19*spine)
	var rise:=(436.-131.*smoothstep(-38.,318.,along) if east else 347.)+53.*sin(along*.0086+spur)+49.*massif+26.*grain
	return top*bench*(rise-104.*notch)

# x: ground height, y: distance to track, z: town paving (+) or village green (-).
func sample(p: Vector2) -> Vector3:
	var key := cell(p)
	var site: Dictionary = sites[key]
	var local: Vector2 = p - site.pos
	var r := maxf(absf(local.x), absf(local.y))
	var city: int = site.city
	var foot := 566.0 if city >= 0 else 71.0
	var edge := 274.0 if city >= 0 else 104.0
	if r <= foot:
		var paving := 1.0 - smoothstep(469,484,r) if city >= 0 else -1.0
		return Vector3(site_y(site), minf(absf(local.x), absf(local.y)), paving)
	var road := road_distance(p)
	var x := p.x
	var z := p.y
	var fade := smoothstep(foot, foot + edge, r)
	var base := elevation(p)
	if fade < 1.0: base = lerpf(site_y(site), base, fade)
	var grain := ripple.get_noise_2d(x, z)
	var massif := peaks.get_noise_2d(x, z)
	var strength := smoothstep(-0.3, 0.6, basin.get_noise_2d(x + 4907.0, z - 1158.0))
	# Blunt karst shoulders, exposed rock faces, smaller foothills.
	var h := 25.0 * massif + 7.0 * grain
	var teeth := absf(ripple.get_noise_2d(x * .54, z * .76))
	var shoulder := smoothstep(.015,.59,massif + grain*.053 - teeth*.038)
	var spur := 0.
	if photo:
		# Folded ridges run along a regional strike. Warp the smaller faults
		# into this same frame so the gullies cut through successive ledges.
		var u := .86*x + .51*z
		var v := .86*z - .51*x
		var fold := uplift.get_noise_2d(u*.49,v*1.37)
		u += 114.*fold+47.*massif
		v += 142.*fold+38.*massif
		spur = flank.get_noise_2d(.48*u,1.37*v+12.*grain)
		var bedding := strata.get_noise_2d(.38*u,1.47*v+32.*spur)
		# Tilted beds create a long dip slope and a broken scarp on opposite
		# sides of the divide. Round the crest instead of folding at zero.
		var flank_d := bedding+.12*spur
		var crest := 1.-smoothstep(.028,.72,absf(flank_d)*(1.34 if flank_d<0. else .89))
		var range_mask := smoothstep(-.32,.59,.66*massif+.36*fold+.25*strength+.11*spur)
		var face := smoothstep(.27,.79,range_mask+.16*spur+.23*crest)
		var flank_cut := absf(drainage.get_noise_2d(1.74*u+47.*spur,.69*v+23.*grain))
		var incision := 1.-smoothstep(.024,.27,flank_cut)
		var escarpment := smoothstep(.28,.51,massif*.75+.19*spur+.24*fold+.23*crest)
		h += (93.+195.*strength)*range_mask*(.37+.29*crest+.29*escarpment+.21*fold)
		h += (36.*spur+18.*grain-11.*teeth)*range_mask
		h += range_mask*((1.-face)*9.*smoothstep(.04,.14,flank_cut)
				*(1.-smoothstep(.14,.33,flank_cut))-(6.+24.*face+14.*crest)*incision)
		# Resistant layers stand proud along dipping beds. Cut scarps line up
		# with the outcrops in land.gdshader, with soft intervening shelves.
		var layer := fposmod((base+h+.081*x-.057*z+3.*grain)/23.,1.)
		h += (smoothstep(.32,.55,layer)-layer)*12.5*face
	else:
		h += (88.0 + 367.0 * strength) * (shoulder*shoulder*.81+shoulder*.19)
	if ridges.has(key) and x< -18000. and road>41.:
		var crag:=_western_divide(p-ridges[key],grain,massif,spur)
		var spine_weight:=smoothstep(41.,150.,road)*smoothstep(14.,128.,crag)
		# Keep the river cuts, passes and the original high points visible
		# through the saddle. The sharp limestone ribs come from the same
		# height field as the collision and the three ground-cover bands.
		h+=spine_weight*(maxf(h,crag+.24*h)-h)
	h *= smoothstep(9.0, 166.0, road)
	var waterway := absf(wrapf(x + 490.0 * sin(z * 0.0015) + 165.0 * sin(z * 0.0041) + 1660.0, -2490, 2490))
	var bank := minf(waterway - 49.0, (basin.get_noise_2d(x, z) + 0.48) * 515.0)
	var shore := smoothstep(-28.0, 148.0, bank + grain * 16.0)
	if photo:
		# Broad silt flats at the water line, flanked by steep cut banks.
		var edge_m := bank + 17.*grain + 19.*spur
		var sand := smoothstep(-43.,3.,edge_m)
		var rise := smoothstep(-6.,211.+62.*spur,edge_m)
		var shelf := clampf((11.4+grain*1.2)/maxf(13.,base+h+11.),.025,.65)
		shore = lerpf(sand*shelf,1.,rise)
	var y := lerpf(-11.0 + grain * 6.0, base + h, shore)
	if ridges.has(key):
		# The crags above the old capital, with gaps cut for the four passes.
		var q: Vector2 = p - ridges[key]
		var rim := 1.0 - smoothstep(140.0, 620.0, absf(q.length() - 1270.0))
		var mask := smoothstep(-490, 550, -q.y) * smoothstep(34, 246, road * 1.5)
		if photo:
			var spine := maxf(.0,massif+.38+.19*spur-.09*teeth)
			y += rim*mask*(24.+spine*172.+spur*39.+grain*19.)*fade
		else:
			y += rim * mask * (45.0 + 344.0 * smoothstep(-.05,.51,massif + .069 * grain - .052 * teeth)) * fade
	# Jointed caps and narrow, offset ribs. Fractures follow the regional
	# strike rather than a square grid. The stepped profile is continuous,
	# with a shallow lip and a much steeper break on one side of each bed.
	# Keep this above the village buffers and out of terraces and passes.
	if y>base+51. and road>61. and fade>.55 and not (site.rice and r<493.):
		var rib_x:=.86*x+.51*z
		var rib_z:=.86*z-.51*x
		var cap:=smoothstep(51.,177.,y-base)*smoothstep(61.,159.,road)*smoothstep(.55,1.,fade)
		var raise:=buttress.get_noise_2d(.74*rib_x+17.*grain,1.18*rib_z+16.*massif)
		var root:=buttress.get_noise_2d(1.41*rib_x+15.*spur,.51*rib_z-12.*teeth)
		var skirt:=smoothstep(-.26,.31,raise+.21*root)
		var cleft:=1.-smoothstep(.028,.217,absf(root+.23*raise))
		var rib:=32.*skirt-11.-21.*cleft+11.*root
		var layer:=fposmod((y+.127*rib_x-.088*rib_z+16.*massif+rib)/47.,1.)
		var terrace_shift:=(smoothstep(.34,.62,layer)-layer)*23.
		y+=cap*(.58*rib+.73*terrace_shift)
	y = lerpf(base, y, fade * smoothstep(6.0, 26.0 + base * 1.65, road))
	# On the two river plains the southern road is interrupted by a real stone bridge.
	if city >= 0 and city != 2 and local.y > 566.0:
		var u := absf(local.x)
		var width := 47.0 + smoothstep(32, 448, u) * (41.0 + grain * 19.0)
		var bend := smoothstep(40, 800, u) * (sin(local.x * 0.008) * 96.0 + 65.0)
		var d := absf(local.y - RIVER_Z - bend)
		var water := lerpf(-8.0, 4.0, smoothstep(width - 16, width + 11, d))
		var mix_amount := (1.0 - smoothstep(805, 995, u)) * (1.0 - smoothstep(93, 208, d))
		y = lerpf(y, water, mix_amount)
	if site.sacred:
		var trail := Geometry2D.get_closest_point_to_segment(local,TREE,Vector2(-51,53))
		var basin_edge := smoothstep(51.,131.,local.distance_to(TREE))
		var path_edge := smoothstep(7.,46.,local.distance_to(trail))
		y = lerpf(site_y(site),y,minf(basin_edge,path_edge))
	if site.rice:
		var weight := _field_apron(site,p,road)
		if weight > 0.:
			var step := terrace(local)
			var shelf := floorf(step)+smoothstep(.77,1.,fposmod(step,1.))
			if photo:
				# Variable step heights retain a horizontal water table in
				# each parcel. Smooth shoulders meet the walkable mesh.
				var rim := fposmod(step,1.)
				shelf = floorf(step)+smoothstep(.692,.972,rim)
				var bed := shelf*2.18+.48*sin(shelf*1.38)
				bed += .115*smoothstep(.50,.63,rim)*(1.-smoothstep(.63,.76,rim))
				y = lerpf(y,site_y(site)+bed,weight)
			else:
				y = lerpf(y,site_y(site)+shelf*2.45,weight)
	return Vector3(y, road, 0.0)
