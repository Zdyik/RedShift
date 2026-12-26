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
	var key := Vector2i((p / BIN).floor())
	if not bins.has(key): return 170.0
	var pairs: Array = bins[key]
	var d2 := 170.0 * 170.0
	for i in range(0, pairs.size(), 2):
		d2 = minf(d2, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, pairs[i], pairs[i + 1])))
	return sqrt(d2)

func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / GRID).round()).clamp(Vector2i(-15, -15), Vector2i(15, 15))

func elevation(p: Vector2) -> float:
	return 4.0 + 55.0 * smoothstep(-0.34, 0.72, broad.get_noise_2d(p.x, p.y)) + 68.0 * smoothstep(3500, 18500, -p.x)

func site_y(s: Dictionary) -> float:
	if s.city >= 0: return 96.0 if s.city == 2 else 4.0
	return elevation(s.pos)

# A buffer around the village, paths and field edges keeps each bank walkable.
func field(site: Dictionary, p: Vector2, road := -1.) -> float:
	if not site.rice: return 0.
	var q: Vector2 = (p-site.pos)*Vector2(1.,.89)
	var radius := q.length()
	if radius < 94. or radius > 428.: return 0.
	var falloff := smoothstep(94.,128.,radius)*(1.-smoothstep(284.,428.,radius))
	return falloff*smoothstep(8.,77.,road if road >= 0. else road_distance(p))

func terrace(q: Vector2) -> float:
	var radius := (q*Vector2(1.,.89)).length()
	return maxf(0.,(radius - 98. + 17.*sin(q.x*.036+.46*sin(q.y*.043)) + 13.*cos(q.y*.047+q.x*.012))/15.5)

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
		# Wide foothills, offsets along the rock bedding and occasional short
		# scarps. Keep this in the atlas so render mesh and collision agree.
		spur = flank.get_noise_2d(x*.69+massif*63.,z*1.21+grain*9.)
		var main := smoothstep(-.20,.66,massif-.09*teeth)
		var ledge := smoothstep(-.26,.38,massif+spur*.24)
		var escarpment := smoothstep(.08,.47,massif+spur*.105-.05*teeth)
		h += (78.+248.*strength) * (.64*main+.23*ledge+.13*escarpment)
		h += main*(46.*spur+14.*grain-11.*teeth)
	else:
		h += (88.0 + 367.0 * strength) * (shoulder*shoulder*.81+shoulder*.19)
	h *= smoothstep(9.0, 166.0, road)
	var waterway := absf(wrapf(x + 490.0 * sin(z * 0.0015) + 165.0 * sin(z * 0.0041) + 1660.0, -2490, 2490))
	var bank := minf(waterway - 49.0, (basin.get_noise_2d(x, z) + 0.48) * 515.0)
	var shore := smoothstep(-28.0, 148.0, bank + grain * 16.0)
	var y := lerpf(-11.0 + grain * 6.0, base + h, shore)
	if ridges.has(key):
		# The crags above the old capital, with gaps cut for the four passes.
		var q: Vector2 = p - ridges[key]
		var rim := 1.0 - smoothstep(140.0, 620.0, absf(q.length() - 1270.0))
		var mask := smoothstep(-490, 550, -q.y) * smoothstep(34, 246, road * 1.5)
		if photo:
			var spine := smoothstep(-.19,.51,massif+.09*spur-.072*teeth)
			y += rim*mask*(53.+spine*216.+spur*34.+grain*13.)*fade
		else:
			y += rim * mask * (45.0 + 344.0 * smoothstep(-.05,.51,massif + .069 * grain - .052 * teeth)) * fade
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
		var weight := field(site,p,road)
		if weight > 0.:
			var step := terrace(local)
			var shelf := floorf(step)+smoothstep(.77,1.,fposmod(step,1.))
			y = lerpf(y,site_y(site)+shelf*2.45,weight)
	return Vector3(y, road, 0.0)
