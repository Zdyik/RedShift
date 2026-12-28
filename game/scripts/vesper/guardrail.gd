extends RefCounted
## Bent hollow sections stay seated at the three post collars. Only the
## unsupported spans can bow. An occasional fishplate covers a lower splice.
const Batch = preload("res://scripts/vesper/batch.gd")
const F = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("434c57")
const SEAL := Color("21252a")
static var cache := {}

static func stock(id: int) -> Mesh:
	if cache.has(id): return cache[id]
	var f := F.new()
	for side: float in [-1.,1.]:
		var repair := id!=0 and (side<0.)==(id%2==1)
		var distance := .72+.094*id
		_tube(f,side,true,distance,repair)
		_tube(f,side,false,distance,repair)
		if not repair: continue
		# Clamp a galvanized splice across the dent. A gasket and two
		# through-bolts on each side hold the shell against the tube.
		var point := X*side*distance+Y*.359-Z*.011
		var tilt := Basis(Z,.012*side)
		f.paint(SEAL,.68,.06)
		f.soft_box(point,Vector3(.485,.119,.151),.024,tilt)
		f.paint(Color("938468") if id==3 else Color("7b898b"),.5,.68)
		f.soft_box(point,Vector3(.449,.129,.162),.027,tilt)
		for s: float in [-1.,1.]:
			f.paint(IRON,.42,.54)
			f.bevel(point+Z*s*.082,Vector3(.388,.061,.009),tilt,.003)
			for q: float in [-1.,1.]:
				var p := point+tilt*X*q*.146+Z*s*.086
				f.paint(SEAL,.64,.37)
				f.rod(p,p+Z*s*.005,.025,-1.,10)
				f.paint(Color("b3956d"),.44,.78)
				f.rod(p+Z*s*.005,p+Z*s*.022,.017,-1.,6)
		# Replacement strip of wound tape, faded independently of the rail.
		for j in 3:
			f.paint(Color("cb9446") if j!=1 else SEAL,.59,.15)
			f.soft_box(X*side*(distance+.36+j*.042)+Y*1.14,Vector3(.041,.081,.104),.017,Basis(Z,side*.014))
	cache[id] = Batch.near_mesh(f)
	return cache[id]

static func _tube(f: F, side: float, upper: bool, distance: float, hit: bool) -> void:
	var h := .039 if upper else .05
	var w := .05 if upper else .06
	var y := 1.14 if upper else .37
	var radius := .026 if upper else .014
	var clamp_end := .095 if upper else .1055
	var steps := [0.,clamp_end,clamp_end+.048,distance-.56,distance-.29,distance-.176,distance-.053,
			distance+.068,distance+.241,distance+.48,1.48,1.77,2.33,2.61,
			3.1-clamp_end-.046,3.1-clamp_end,3.10,3.2]
	if upper: steps.append_array([1.289,1.339,1.761,1.81,2.47,2.515])
	steps.sort()
	# Traverse each run in the same direction so both have outward windings.
	if side<0.: steps.reverse()
	for i in steps.size():
		var t: float = steps[i]
		var weight := 1.-smoothstep(.12,.56,absf(t-distance)) if hit else 0.
		var stress := sin(clampf(t/3.1,0.,1.)*PI)
		var strike := weight*(.17 if upper else 1.)
		var od := Vector3(t*side,y-stress*.004-strike*.009,-.011*strike)
		var squash := strike*smoothstep(.054,.26,absf(t-distance))
		# Darkened oxide and less polished metal immediately under the
		# rubber collars, the reflector holder and the repair sleeve.
		var gap := minf(t,absf(t-3.1))-clamp_end
		if upper: gap = minf(gap,minf(absf(t-1.55)-.211,absf(t-2.755)-.24))
		elif hit: gap = minf(gap,absf(t-distance)-.242)
		var mask := 1.-smoothstep(0.,.043,gap)
		for j in 12:
			var turn := floori(j/3.)*PI*.5
			var corner := turn+PI*.25
			var theta := turn+(j%3)*PI*.25
			var n := Y*cos(theta)+Z*sin(theta)
			var p := od+Vector3(0,signf(cos(corner))*(h-radius),signf(sin(corner))*(w-radius))+n*radius
			p.z -= squash*maxf(n.z,0.)*.028
			p.y -= squash*n.y*.011
			var shine := upper and n.y>.6
			var finish := (Color("abb0ac") if shine else Color("798086")) if upper else IRON
			f.paint(finish.darkened(.34*mask),(.26 if shine else .45)+.15*mask,.71-.21*mask)
			f._v(p,n,Vector2(p.x,theta*.044),Vector2(3.2,1000.))
		if i==0: continue
		var k := f._pos.size()-24
		for j in 12:
			var a := k+j
			var b := k+(j+1)%12
			f._idx.append_array([a,a+12,b,b,a+12,b+12])
	# Seal the outer cut. A separate cap and rubber collars belong to the post.
	var first := f._pos.size()-(12 if side>0. else steps.size()*12)
	for j in range(1,11):
		var a := first+j
		f._idx.append_array([first,a+1,a] if side>0. else [first,a,a+1])
