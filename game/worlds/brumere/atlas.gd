extends RefCounted
## Survey coordinates in metres. X east, Y south. Routes are polylines with
## cumulative chainage, shared by track construction, cuttings, trains and map.
const LIMIT := 32000.
const CITIES := [Vector2.ZERO, Vector2(-24640,0), Vector2(24640,0), Vector2(0,-21600), Vector2(0,21600)]
const NAMES := ["Belford","Cinderwick","Verdant","Starminster","Capehaven",
	"Rook Viaduct","North Junction","Copper Pines","Saltwater Bay"]
const TITLES := ["Royal Clock Tower","Iron Foundry","Palm House","Observatory","Airship Docks",
	"Western Main Line","Starminster Branch","Northern Loop","South Coast"]
const RADIUS := [1640.,1380.,1500.,1320.,1420.]
const COLORS := [Color("ce6a3e"), Color("bf5b3a"),Color("59846e"),Color("406789"),Color("96546c")]
const STEP := 16.
const BIN := 96.
const SEGMENTS := 8
const VIADUCT := -11440.
const PIER := Vector2(40,23600)
const SWITCH := Vector2(2256,0)
var routes: Array[PackedVector2Array] = []
var distances: Array[PackedFloat32Array] = []
var index := {}
var blocks := {}
var stops: Array[Vector2] = []
var hills := _noise(880, .00068, 3)
var crags := _noise(567, .00093, 4)
var ripple := _noise(213, .007, 3)
var woods := _noise(169, .004, 2)
var bedding := _noise(18329,.039,3)

static func _noise(key: int, freq: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = key
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	n.fractal_gain = .42
	return n

func _init() -> void:
	# West and east main line and the two trans-city sections.
	_line(Vector2(-32512,0),Vector2(32512,0))
	for side in [-1,1]:
		_line(Vector2(-3200,side*21600),Vector2(3200,side*21600))
	# The outer belt connects both industrial terminals to the highland and coast.
	for ns in [-1,1]:
		for ew in [-1,1]:
			_curve(Vector2(21600*ew,0),Vector2(8400*ew,0),
				Vector2(16400*ew,21600*ns),Vector2(3200*ew,21600*ns))
	# Inner loop chords. At each throat the tangent is parallel to the main line.
	for ns in [-1,1]:
		_curve(Vector2(-2176*ns,0),Vector2(-8550*ns,0),
			Vector2(-8550*ns,21600*ns),Vector2(-2176*ns,21600*ns))
	for centre: Vector2 in CITIES: stops.append(centre + Vector2(0,85))
	stops.append(Vector2(VIADUCT,5.0))
	stops.append(SWITCH+Vector2(-37.,5.))
	stops.append(routes[3][routes[3].size() >> 1])
	stops.append(PIER-Vector2(0,4))

func _line(a: Vector2, b: Vector2) -> void:
	var pts := PackedVector2Array()
	var n := roundi(a.distance_to(b)/STEP)
	for i in n+1: pts.append(a.lerp(b,i/float(n)))
	_register(pts)

func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	var points := PackedVector2Array([a])
	# Even spacing keeps the rectangular sleepers and masonry piers regular.
	var prev := a
	var span := 0.
	for j in range(1,4097):
		var p := a.bezier_interpolate(b,c,d,j/4096.)
		var ds := prev.distance_to(p)
		span += ds
		if span >= STEP:
			span -= STEP
			points.append(p.lerp(prev,span/ds))
		prev = p
	if points[-1].distance_to(d)<8.: points.remove_at(points.size()-1)
	points.append(d)
	_register(points)

func _register(pts: PackedVector2Array) -> void:
	var route := routes.size()
	var lengths := PackedFloat32Array([0])
	for j in range(1,pts.size()): lengths.append(lengths[-1]+pts[j].distance_to(pts[j-1]))
	routes.append(pts)
	distances.append(lengths)
	for j in range(0,pts.size()-1,SEGMENTS):
		var end := mini(j+SEGMENTS,pts.size()-1)
		blocks[Vector2i(route,j)] = (pts[j]+pts[end])*.5
	# A second, coarser spatial index for terrain vertices. Its longest chord is
	# 64m. Near a curve the graded shoulder is wider than its chord error.
	for j in range(0,pts.size()-1,4):
		var a := pts[j]
		var b := pts[mini(j+4,pts.size()-1)]
		var low := Vector2i(((a.min(b)-Vector2.ONE*184)/BIN).floor())
		var high := Vector2i(((a.max(b)+Vector2.ONE*184)/BIN).floor())
		for z in range(low.y,high.y+1):
			for x in range(low.x,high.x+1):
				var k := Vector2i(x,z)
				if not index.has(k): index[k] = PackedVector2Array()
				index[k].append(a)
				index[k].append(b)

func track_distance(p: Vector2) -> float:
	var k := Vector2i((p/BIN).floor())
	if not index.has(k): return 184.
	var pts: PackedVector2Array = index[k]
	var ds := 184.*184.
	for i in range(0,pts.size(),2):
		ds = minf(ds,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,pts[i],pts[i+1])))
	return sqrt(ds)

func closest(p: Vector2) -> Vector3:
	var best := Vector3(-1,0,INF)
	for k: Vector2i in blocks:
		var mid: Vector2 = blocks[k]
		if p.distance_to(mid) > best.z + 76.: continue
		var pts := routes[k.x]
		for j in range(k.y,mini(k.y+SEGMENTS,pts.size()-1)):
			var q := Geometry2D.get_closest_point_to_segment(p,pts[j],pts[j+1])
			var d := q.distance_to(p)
			if d < best.z: best = Vector3(k.x, distances[k.x][j]+q.distance_to(pts[j]), d)
	return best

func point(line: int, s: float) -> Vector2:
	var ds := distances[line]
	var pts := routes[line]
	# Continue local traffic onto the appropriate through line at a turnout.
	if line in [1,2] and (s<0. or s>ds[-1]):
		var outer := (3 if line==1 else 5)+int(s>0.)
		var past := -s if s<0. else s-ds[-1]
		return point(outer,distances[outer][-1]-past)
	if line>2 and (s<0. or s>ds[-1]):
		var dir := signf(pts[1].x-pts[0].x)
		if s<0.: return pts[0]+Vector2(dir*s,0.)
		var north := 1 if pts[-1].y<0 else 2
		var sign_x := signf(pts[-1].x-pts[-2].x)
		return point(north,3200.+pts[-1].x+(s-ds[-1])*sign_x)
	var i := clampi(ds.bsearch(s),1,ds.size()-1)
	return pts[i-1].lerp(pts[i],(s-ds[i-1])/(ds[i]-ds[i-1]))

func nearest(p: Vector2) -> int:
	var best := 0
	for i in range(1,CITIES.size()):
		if p.distance_squared_to(CITIES[i]) < p.distance_squared_to(CITIES[best]): best = i
	return best

func urban_distance(q: Vector2, city: int) -> float:
	# Rounded, gently scalloped city limits.
	var d := q.abs()
	return maxf(d.x,d.y)*.56+q.length()*.44 + sin(q.x*.0051+city)*50.+sin(q.y*.007)*39.

func occupied(cell: Vector2i, city: int) -> bool:
	# The first two blocks at either end of a train shed are open land.
	# The district planner and the terrain contact mask share this test.
	if cell.y==0 and absi(cell.x) in [1,2]: return false
	return urban_distance(Vector2(cell*80),city) < RADIUS[city]

func grade(z: float) -> float:
	return 46. + 138.*smoothstep(2200.,18700.,-z) - 35.*smoothstep(2300.,18500.,z)

func relief(p: Vector2, highlands := 1.) -> float:
	var x := p.x
	var z := p.y
	var broad := hills.get_noise_2d(x,z)
	var vein := crags.get_noise_2d(x,z)
	var grain := ripple.get_noise_2d(x,z)
	var ridge := smoothstep(.05,.68,vein+.39*broad+.08*grain)
	var belt := smoothstep(.12,.53,hills.get_noise_2d(x*.56+1890,z*.61))
	var mass := 52.+318.*belt+243.*smoothstep(3600.,17500.,-z)
	var h := grade(z) + 70.*broad + 24.*vein + 6.5*grain + ridge*ridge*mass
	if highlands>0. and ridge>.04 and mass>85.:
		# Blend out isolated maxima from the short octaves. An asymmetric
		# shoulder breaks the cone silhouette without flattening the pass.
		var shelf := .36*vein+.32*crags.get_noise_2d(x+96.,z-44.)+.32*crags.get_noise_2d(x-96.,z+44.)
		var relief_band := smoothstep(.03,.68,shelf+.39*broad)
		var buttress := smoothstep(.12,.74,.55*shelf+.45*vein+.38*broad+.12*grain)
		# Offset the ridge laterally at two scales. Spreading an isolated
		# summit into an offset spur avoids straight triangular screes.
		var offset := ripple.get_noise_2d(x*.29-539.,z*.36+222.)
		var spur := crags.get_noise_2d(x+67.+offset*94.,z+118.-grain*39.)
		var spur_height := smoothstep(.01,.62,.34*broad+.85*spur+.14*shelf)
		var profile := .41*relief_band*relief_band+.31*buttress+.28*spur_height*spur_height
		h += highlands*(profile-ridge*ridge)*mass*smoothstep(.04,.39,ridge)*smoothstep(85.,186.,mass)
	# A gorge cut below the western viaduct, lowland lakes, southern tidal flats.
	var river := absf(x - VIADUCT - 535.*sin(z*.00094) - 98.*sin(z*.0031))
	var shore := minf(river-106.,(broad+.5)*824.)
	var coast := 23460.+broad*1000.+240.*sin(x*.0019)-z
	if z>25000.:
		# Outlying skerries and ridges break up the shallow southern sea.
		coast = maxf(coast, (broad-.16)*1220.-maxf(0.,26600.-z))
	shore = minf(shore,coast)
	var land := lerpf(-18.+6.*grain,h,smoothstep(-32.,203.,shore+grain*17.))
	var quay := p-PIER
	if quay.length_squared()<800.*800.:
		var edge := maxf(absf(quay.x)-42.,maxf(-quay.y-50.,quay.y-245.))
		var beach := lerpf(4.,-12.,smoothstep(0.,54.,quay.y))
		land = lerpf(beach,land,smoothstep(0.,212.,edge))
	return land

# Height, distance from rail centre, amount of paving.
# Short grass banks at the outer edge of the open station lots. Resolve
# the crown on the 8 m lattice shared by both terrain tiers. At crossings,
# building foundations, paths and the track itself the height stays zero.
static func _bank_peak(q: Vector2) -> float:
	if absf(q.y)!=24. or absf(q.x)<56. or absf(q.x)>184. or posmod(int(q.x),80)==40: return 0.
	return .69+.36*sin(q.x*.114+q.y*.22)+.18*cos(q.x*.27-q.y)

static func apron_rise(local: Vector2) -> float:
	var d := local.abs()
	if d.x<=48. or d.x>=192. or d.y<=16. or d.y>=32.: return 0.
	# Same diagonal as the collision faces, including the opposite bank.
	var a := (local/8.).floor()*8.
	var uv := (local-a)*.125
	var base := _bank_peak(a)
	var x := _bank_peak(a+Vector2(8.,0.))
	var z := _bank_peak(a+Vector2(0.,8.))
	return base+uv.x*(x-base)+uv.y*(z-base)+maxf(.0,uv.x+uv.y-1.)*(_bank_peak(a+Vector2(8.,8.))+base-x-z)

func sample(p: Vector2) -> Vector3:
	var city := nearest(p)
	var local: Vector2 = p - CITIES[city]
	var r: float = urban_distance(local,city)-RADIUS[city]
	var level := grade(p.y)
	if r < 80.:
		return Vector3(level+apron_rise(local),absf(local.y),1.-smoothstep(38.,80.,r))
	var d := track_distance(p)
	# track_distance saturates at 184 m outside the rail index.
	var weight := smoothstep(96.,184.,d)*smoothstep(260.,546.,r)
	var h := relief(p,weight)
	# Eroded ribs follow the long folds of the highlands. Work at scales
	# resolved by both the walking and survey grids. Never displace the
	# railway cut, quays or the level ground underneath the city.
	if h>level+19. and weight>0.:
		var belt := smoothstep(19.,156.,h-level)*weight
		var fold := Vector2(p.x+.46*p.y,p.y-.46*p.x)
		var warp := ripple.get_noise_2d(fold.x*.41,fold.y*.33)
		var rib := crags.get_noise_2d(fold.x*6.4+warp*247.,fold.y*2.2)
		var notch := ripple.get_noise_2d(fold.x*1.67,fold.y*.85+warp*18.)
		var shoulder := .24-absf(rib+.26*notch)
		var ledge := sin((h+warp*22.)*.117)
		var gullies := smoothstep(.18,.69,absf(notch+.33*rib))
		h += belt*(102.*shoulder+14.*notch+5.1*ledge-23.*gullies)
		# Broken beds at walking scale. Sample before producing the mesh,
		# contacts and colliders so all three have exactly the same support.
		var level_m := h+.13*p.x-.17*p.y
		var sheet := bedding.get_noise_3d(p.x*.57,level_m*1.62,p.y*.57)
		var cut := bedding.get_noise_3d(p.x*1.51,level_m*.23,p.y*1.51)
		var joint := 1.-smoothstep(.01,.17,absf(cut+.31*sheet))
		h += belt*(2.61*sheet+.91*cut-1.54*joint+.68*smoothstep(.11,.39,sheet))
	if d<184.:
		# Cutting on uphill side, masonry viaduct on downhill side.
		var fade := smoothstep(10.,184.,d)
		if h>level:
			var cutting := minf(maxf(0.,d-10.)*.84,(h-level)*fade)
			h = lerpf(level+cutting,h,smoothstep(95.,184.,d))
		if h >= level-3.: h = lerpf(level,h,maxf(smoothstep(1.,3.,level-h),smoothstep(9.,26.,d)))
	if p.distance_squared_to(SWITCH)<180.*180.:
		h = lerpf(level,h,smoothstep(62.,176.,p.distance_to(SWITCH)))
	h = lerpf(level,h,smoothstep(80.,470.,r))
	if p.distance_squared_to(preload("gorge.gd").CENTRE)<36.*36.:
		h = preload("gorge.gd").floor_at(p,h)
	return Vector3(h,d,0.)
