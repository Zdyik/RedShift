extends RefCounted
## Bent hollow sections stay seated at the three post collars. Only the
## unsupported spans can bow. An occasional fishplate covers a lower splice.
const Batch = preload("res://scripts/vesper/batch.gd")
const F = preload("res://scripts/relay_forge.gd")
const Cast = preload("res://scripts/vesper/street_cast.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("434c57")
const SEAL := Color("21252a")
static var cache := {}
static var finish: ShaderMaterial

static func stock(id: int) -> Mesh:
	if cache.has(id): return cache[id]
	if not finish:
		finish=Cast.finish()
		finish.set_shader_parameter("rail",true)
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
			var tape := X*side*(distance+.36+j*.042)+Y*1.136
			f.rod(tape-X*.0205,tape+X*.0205,.051,-1.,20,false)
	cache[id] = Batch.near_mesh(f)
	return cache[id]

static func _tube(f: F, side: float, upper: bool, distance: float, hit: bool) -> void:
	var y := 1.14 if upper else .37
	var clamp_end := .224 if upper else .108
	var steps := [0.,clamp_end,clamp_end+.048,distance-.56,distance-.29,distance-.176,
			distance-.053,distance+.068,distance+.241,distance+.48,1.48,1.77,2.33,2.61,
			3.1-clamp_end-.046,3.1-clamp_end,3.12]
	var dent := .385 if side>0. else 2.106
	if upper:
		steps.append_array([1.289,1.339,1.761,1.81,dent-.109,dent-.071,dent-.023,
				dent+.007,dent+.052,dent+.084,dent+.119])
	steps.sort()
	# Cross the hoop from +Y towards +Z. Keep the lower box section,
	# but give the handrail a drawn round section with a swept dent.
	if side<0.: steps.reverse()
	var first := f._pos.size()
	var segments := 20 if upper else 12
	for i in steps.size():
		var t: float = steps[i]
		var weight := 1.-smoothstep(.12,.56,absf(t-distance)) if hit else 0.
		var stress := sin(clampf(t/3.1,0.,1.)*PI)
		var strike := weight*(.17 if upper else 1.)
		var od := Vector3(t*side,y-stress*.004-strike*.009,-.011*strike)
		var squash := strike*smoothstep(.054,.26,absf(t-distance))
		var gap := minf(t,absf(t-3.1))-clamp_end
		if upper: gap = minf(gap,minf(absf(t-1.55)-.211,absf(t-2.607)-.24))
		elif hit: gap = minf(gap,absf(t-distance)-.242)
		var mask := 1.-smoothstep(0.,.043,gap)
		f.paint((Color("a79f94") if upper else IRON).darkened(.34*mask),
				(.285 if upper else .45)+.15*mask,.71-.21*mask,0.,Cast.GRIP if upper else 0)
		for j in segments:
			var turn := floori(j/3.)*PI*.5
			var theta := j*TAU/segments if upper else turn+(j%3)*PI*.25
			var n := Y*cos(theta)+Z*sin(theta)
			var p := od
			if upper:
				var crease := (t-dent)*11.
				var local := Vector2(crease,(n.y-.37-.26*crease)*2.2)
				var cut := (1.-smoothstep(.19,1.,local.length()))*maxf(n.z*side,0.)
				p+=n*(.05-cut*.021+.0004*sin(theta*3.+t*12.))
			else:
				var corner := turn+PI*.25
				p+=Vector3(0,signf(cos(corner))*.036,signf(sin(corner))*.046)+n*.014
				# Crush the entire side wall, preserving a positive corner
				# radius at the two shoulders of the repair sleeve.
				p.z -= squash*smoothstep(-.046,.046,p.z-od.z)*.028
				p.y -= squash*signf(cos(corner))*.011
			f._v(p,n,Vector2(p.x,theta*.05),Vector2(3.2,1e3))
	# Slope both along and across the dent.
	for i in steps.size():
		var k := first+segments*i
		for j in segments:
			var a := k+j
			var b := k+(j+1)%segments
			if upper:
				var tangent := f._pos[b]-f._pos[k+(j+segments-1)%segments]
				var run := f._pos[a+segments if i+1<steps.size() else a]-f._pos[a-segments if i else a]
				f._nor[a]=tangent.cross(run).normalized()
			if i: f._idx.append_array([a-segments,a,b-segments,b-segments,a,b])
	# The rounded crest unloads at 35 m. Close the exposed upper end
	# with axial normals, independent of the rounded side wall.
	if upper:
		var start := first+(steps.size()-1)*segments if side>0. else first
		var centre := Vector3(3.12*side,y,0.)
		var cap := f._pos.size()
		f._v(centre,X*side,Vector2.ZERO,Vector2.ONE)
		for j in segments:
			var p := f._pos[start+j]
			f._v(p,X*side,Vector2(p.z,p.y-y),Vector2.ONE)
			var a := cap+1+j
			var b := cap+1+(j+1)%segments
			f._idx.append_array([cap,b,a] if side>0. else [cap,a,b])
