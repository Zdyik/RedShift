extends RefCounted
## Fired clay follows the slope of the actual mesh.
## All coordinates are local metres. Keep the same register as the pan shader.
const ROWS := 4.7
const Y := Vector3.UP
const Z := Vector3.BACK

# Swept ridge end. The cross section turns with the tangent, including
# the lower return visible from the street. The heel sits inside the
# curved hip; the tapered tip finishes in a narrow glazed collar.
const TOE := [Vector2(-.38,-.05),Vector2(.38,-.05),Vector2(.5,.08),
	Vector2(.5,.56),Vector2(.345,.798),Vector2(0,.897),Vector2(-.345,.798),
	Vector2(-.5,.56),Vector2(-.5,.08)]
static func scroll(k,base:Vector3,dir:Vector3,w:float,size:float,grand:bool,compact:=false)->void:
	var side:=Y.cross(dir)
	var a:=base-dir*.064
	var b:=base+dir*.48*size+Y*(.078*size)
	var c:=base+dir*.65*size+Y*(.39*size)
	var d:=base+dir*.56*size+Y*(.673*size)
	var prev:=PackedVector3Array()
	# Preserve the same cubic, swept toe and end caps. Retire intermediate
	# sections once the lip between them falls below a pixel.
	var steps:=(4 if grand else 3) if compact else (9 if grand else 6)
	for i in steps+1:
		var t:=i/float(steps)
		var q:=a.bezier_interpolate(b,c,d,t)
		var up:=a.bezier_derivative(b,c,d,t).normalized().cross(side)
		var spread:=w*(1.10-.86*t*t+.078*sin(PI*t*2.))
		var row:=PackedVector3Array()
		for v:Vector2 in TOE:
			row.append(q+(side*v.x+up*v.y)*spread)
		if i:
			for j in row.size():
				var n:=(j+1)%row.size()
				var band:=i==steps or (grand and i==steps-2)
				k._quad(prev[j],prev[n],row[n],row[j],k.GILT if band else k.RIDGE)
		if i==0 or i==steps:
			var cap:=row.duplicate()
			if not i:cap.reverse()
			k._quad(cap[0],cap[1],cap[2],cap[8],k.RIDGE)
			k._quad(cap[8],cap[2],cap[3],cap[7],k.RIDGE)
			k._quad(cap[7],cap[3],cap[4],cap[6],k.RIDGE)
			k._quad(cap[6],cap[4],cap[5],cap[5],k.RIDGE)
		prev=row

# Graduated kiln-fired ridge ornaments and a hollow bell. A thin brass
# moulding projects beyond the shoulder and folds back inside its lip.
const PEARL := [Vector2(.129,-.084),Vector2(.135,.038),Vector2(.09,.089),
	Vector2(.117,.168),Vector2(.089,.246),Vector2(.042,.278),Vector2(.052,.31),Vector2(0,.36)]
const BELL := [Vector2(.081,.116),Vector2(.124,.002),Vector2(.147,.008),
	Vector2(.152,.031),Vector2(.114,.068),Vector2(.09,.204),Vector2(.056,.247),Vector2(.022,.264)]
static func ornament(k,base:Vector3,scale:float,bell:=false,compact:=false)->void:
	var profile:=BELL if bell else PEARL
	var sides:=4 if compact else (12 if bell else 8)
	var rays:=PackedVector3Array()
	for j in sides:
		var a:=TAU*j/sides
		rays.append(Vector3(cos(a),0,sin(a)))
	var prev:=PackedVector3Array()
	for i in profile.size():
		# Hold the footprint, widest shoulder and crown after the small
		# double turned mouldings have merged in the rendered image.
		if compact and i not in [0,1,3,7]:continue
		var s:Vector2=profile[i]
		var row:=PackedVector3Array()
		for j in sides:
			row.append(base+(rays[j]*s.x+Y*s.y)*scale)
		if i:
			for j in sides:
				var n:=(j+1)%sides
				var gilt:bool=i in [2,3,6] if bell else i in [1,5,6,7]
				k._quad(prev[n],prev[j],row[j],row[n],k.GILT if gilt else (k.IRON if bell else k.RIDGE))
		prev=row

# Keep the rows parallel, just as the pan shader and the hanging discs are.
# A run ends at the hip, never converging into a fan above the ridge. Sample
# the same piecewise-linear cross slope as the roof bed (especially at the
# flying corners where interpolating u^4 as a smooth curve would bury it).
static func covers(k,eave: float,rise: float,lift: float,half: float,top: float,
		inset: float,reach: float,nx: int,ny: int,close: bool,hidden: float) -> void:
	var outer := floori((half-.13)*ROWS)
	var hip := half-top
	var phase: float = (inset+reach)*16.41+k._style*2.41+k._form*8.12
	var across := PackedFloat32Array([-1.,-.55,0.,.55,1.] if close else [-1.,0.,1.])
	var stops:Array[Vector2]=[]
	for j in range(ny,-1,-1):
		stops.append(Vector2(float(j)/ny,0.))
	if close:
		# The first pair at the drip line is built into the hanging cap.
		# Key the next four overlapping lips to the pan's 3.5 courses/m
		# chart. Preserve the pitch changes of the underlying roof bed.
		var first:=floori((inset+reach-.65)*3.5)
		for j in 4:
			var lap:=((first-j-.05)/3.5-inset)/reach
			if lap<.05 or absf(lap-roundf(lap*ny)/ny)*reach<.038:continue
			stops.append(Vector2(lap+.018/reach,-.008))
			stops.append(Vector2(lap,.018))
		stops.sort_custom(func(a:Vector2,b:Vector2):return a.x>b.x)
	var prev := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in range(-outer,outer+1):
		var x := i/ROWS
		var until := maxf(hidden,(absf(x)+.041-top)/hip) if hip>.001 else hidden
		var seed := phase+i*5.176+eave*8.66
		var radius := .081+.005*cos(seed*.73)
		prev.clear()
		normals.clear()
		for station in stops:
			var t := maxf(until,station.x)
			if t-until<.002: t = until
			var width := top+t*hip
			var u := absf(x)/width
			var lo := floorf(u*nx*.5)*2./nx
			var hi := lo+2./nx
			var a := lo*lo*lo*lo
			var b := hi*hi*hi*hi
			var wing := lerpf(a,b,(u-lo)/(hi-lo))
			var camber := lift*t*t*(b-a)/(hi-lo)*signf(x)/width
			var grade := (rise*(1.76-1.52*t)-2.*lift*t*wing+absf(camber)*u*hip)/reach
			var height := eave+rise*(1.-t)*(1.-.76*t)+lift*t*t*wing
			var drift := .004*cos(seed+t*5.3)
			var p := Vector3(x+drift,height+drift*camber,inset+t*reach)
			var crown := .083+.008*sin(seed+t*7.14)+station.y*(1.+.16*sin(seed))
			if t==1.:
				# Bury the toe inside the disc, or under the cheaper flared
				# lip on secondary elevations. There is no open cut end.
				var lap := minf(.175,.45*reach*(1.-until)) if close else .012
				p += Vector3(0.,lap*grade,-lap)
				crown = .033 if close else -.005
			var up := Vector3(-camber,1.,grade).normalized()
			var lateral := Vector3(1.,camber,0.).normalized()
			var row := PackedVector3Array()
			var faces := PackedVector3Array()
			for r in across:
				var depth := -.022 if absf(r)>.9 else crown*(1.-.52*r*r)
				row.append(p+Vector3(r*radius,depth+r*radius*camber,0.))
				faces.append(k._rot*(up*sqrt(1.-.89*r*r)+lateral*.943*r).normalized())
			if not prev.is_empty():
				for v in across.size()-1:
					k._quad(prev[v],prev[v+1],row[v+1],row[v],k.TILE)
					k._normal[-4] = normals[v]
					k._normal[-3] = normals[v+1]
					k._normal[-2] = faces[v+1]
					k._normal[-1] = faces[v]
			prev = row
			normals = faces
			if t==until: break

# Front, exposed eaves. The surface retreats slightly at a broken edge, so
# the darker rim, its bevel and the stamp must share the same outline.
static func _cap(k,p: Vector3,grade: float,i: int,phase: float) -> void:
	var roll := Basis(Z,.092*sin(phase*3.05))
	var slip := sin(phase*.437)*.018+cos(phase*3.44)*.007
	var ctr := p+Vector3(.005*cos(phase),-.019+.007*sin(phase*2.19),.113+slip)
	var r := .081+.005*cos(phase*.73)
	var sides := 16 if p.y<5.3 else (12 if p.y<8.1 else 8)
	var half := sides>>1
	var ring := PackedVector3Array()
	var face := PackedVector3Array()
	var stamp := PackedVector2Array()
	var heel := PackedVector3Array()
	var normals := PackedVector3Array()
	var nick := posmod(roundi(phase*8.77),sides) if cos(phase*4.18)>.83 else -1
	var lap := .227+.013*sin(phase*4.16)
	var seat := p+Vector3(0,grade*lap-.019,-lap)
	for j in sides:
		var angle := TAU*j/sides
		var cut := .13+.07*sin(phase) if j==nick else 0.
		var q := Vector2(cos(angle),sin(angle))
		var radius := 1.+.031*sin(3.*angle+phase)+.023*cos(2.*angle-phase)
		var ray := roll*Vector3(q.x,q.y,0.)
		var lip := ctr+Z*(.005*q.x*sin(phase*.87)+.003*q.y)
		ring.append(lip+ray*r*(radius-cut))
		face.append(lip+ray*r*(radius-.087-cut)+Z*(.007-.025*cut))
		stamp.append(q*(radius-cut))
		normals.append(k._rot*Vector3(ray.x,ray.y,ray.y*grade).normalized())
		# The cover tapers into its successor. Only the hanging disc has
		# a lower half, which returns into the mortar bed behind it.
		heel.append(seat+ray*r*.79 if j<=half else p+ray*r*.92-Vector3(0,.017,.018))
	for j in sides:
		var n := (j+1)%sides
		k._quad(face[n],face[j],ring[j],ring[n],k.RIDGE)
		k._quad(ring[n],ring[j],heel[j],heel[n],k.RIDGE)
		k._normal[-4] = normals[n]
		k._normal[-3] = normals[j]
		k._normal[-2] = normals[j]
		k._normal[-1] = normals[n]
	# A second overlapping course fades physically into the roof bed.
	# Tuck both sides under the mortar instead of leaving a slit at the lap.
	if sides>=12:
		var back := Vector3(0,grade*.39-.032,-.39)
		var step_up := Y*(.02+.004*cos(phase*2.5))
		for j in half:
			var a := heel[j]
			var b := heel[j+1]
			k._quad(b,a,a+step_up,b+step_up,k.RIDGE)
			k._quad(b+step_up,a+step_up,a+back,b+back,k.RIDGE)
			k._normal[-4] = normals[j+1]
			k._normal[-3] = normals[j]
			k._normal[-2] = normals[j]
			k._normal[-1] = normals[j+1]
	# Parallel strips avoid a fan of thin triangles across the stamp.
	var mould := Vector2(4.*posmod(floori((i+3.)/7.)+k._style,3),0.)
	for j in half:
		var lo := (j+half+(half>>1))%sides
		var hi := (lo+1)%sides
		var left := posmod(half-lo,sides)
		var top := posmod(half-hi,sides)
		k._quad(face[left],face[lo],face[hi],face[top],k.EAVES)
		k._uv[-4] = stamp[left]+mould
		k._uv[-3] = stamp[lo]+mould
		k._uv[-2] = stamp[hi]+mould
		k._uv[-1] = stamp[top]+mould

# A separate water-shedding tongue below each concave pan. The middle tip
# is the most vulnerable part. Each side turns under behind the clay face.
static func _tongue(k,p: Vector3,camber: float,phase: float) -> void:
	var nose := p+Z*(.083+.012*cos(phase*3.76))
	var loss := .032 if sin(phase*2.69)>.81 else .0
	var depth := .143+.015*cos(phase)-loss
	var prev_top := Vector3.ZERO
	var prev_low := Vector3.ZERO
	var prev_uv := Vector2.ZERO
	var tail := Vector3(0,.019,-.134)
	var turn := Vector3(0,.033,p.z-nose.z-.021)
	for j in 7:
		var t := (j-3)/3.
		var x := .094*t+.008*sin(phase*4.26)*(1.-absf(t))
		var clay := nose+Vector3(x,x*camber+.003*sin(phase+j*1.6),.004*cos(phase+j))
		var high := clay+Y*(.038*t*t-.022)
		# The rounded lobes of the drip flare out to either side of
		# the hanging centre. Keep the lower edge blunt on chipped tips.
		var drop := depth
		if abs(j-3)==1: drop = minf(depth-.003,.083+.004*sin(phase+j))
		elif abs(j-3)==2: drop = .071+.007*cos(phase*3.8+j)
		elif j!=3: drop = .031
		var low := clay+Vector3(0,-drop,.011*(1.-absf(t)))
		var uv := Vector2(t-4.,drop/.124)
		if j>0:
			k._quad(prev_top,high,high+tail,prev_top+tail,k.RIDGE)
			k._quad(prev_low,low,high,prev_top,k.EAVES)
			k._uv[-4] = prev_uv
			k._uv[-3] = uv
			k._uv[-2] = Vector2(uv.x,.0)
			k._uv[-1] = Vector2(prev_uv.x,.0)
			k._quad(prev_low+turn,low+turn,low,prev_low,k.RIDGE)
		prev_uv = uv
		prev_low = low
		prev_top = high

static func hem(k,a: Vector3,b: Vector3,inner_a: Vector3,inner_b: Vector3,half: float,close: bool) -> void:
	var camber := (b.y-a.y)/(b.x-a.x)
	var run := a.z-inner_a.z
	var phase: float = a.z*16.41+k._style*2.41+k._form*8.12
	for i in range(ceili(a.x*ROWS),ceili(b.x*ROWS)):
		var t := (i/ROWS-a.x)/(b.x-a.x)
		var p := a.lerp(b,t)
		var seed := phase+i*5.176+p.y*8.66
		if close:
			var back := inner_a.lerp(inner_b,t)
			var grade := (back.y-p.y+(p.x-back.x)*camber)/run
			_cap(k,p,grade,i,seed)
			continue
		# High eaves and secondary faces only need the flared silhouette.
		var lip := p+Vector3(.004*cos(seed),-.071+.007*sin(seed),.059+.011*cos(seed*4.13))
		var low := Vector3(.069,.006*sin(seed*.83)+camber*.069,0)
		var high := Vector3(.085,camber*.085,0)
		var edge := p+Vector3(0,.023,-.016)
		k._quad(lip-low,lip+low,edge+high,edge-high,k.RIDGE)
		if p.y<9.:
			var heel := p-Vector3(.0,.045,.012)
			k._quad(heel-low,heel+low,lip+low,lip-low,k.RIDGE)
	if not close: return
	# Separate half-pitch register: a pan can straddle a coarse roof quad.
	for i in range(ceili(a.x*ROWS-.5),ceili(b.x*ROWS-.5)):
		var x := (i+.5)/ROWS
		if absf(x)>half-.103: continue
		var p := a.lerp(b,(x-a.x)/(b.x-a.x))
		_tongue(k,p,camber,phase+i*7.681+p.y*3.42)

# Interlocking ridge pieces. The foot stays straight against the roof, the
# fired shoulders draw in at one end and lap beneath the next raised lip.
# Keep the same profile at hip junctions, including across changes of slope.
static func ridge(k,a: Vector3,b: Vector3,w: float,h: float,main := false) -> void:
	var d := b-a
	var side := Y.cross(d).normalized()*(w*.5)
	var count := clampi(roundi(d.length()/.59),1,26 if main else 4)
	var phase := a.dot(Vector3(6.71,9.21,5.23))
	var prior := PackedVector3Array()
	for i in count*2+1:
		var joint := (i+1)>>1
		var t := float(joint)/count
		var heel := i%2==1
		var q := a+d*t
		var draw := .0
		if heel:
			var kiln := sin(phase+joint*4.176)
			q -= d.normalized()*(.024+.006*kiln)
			draw = minf(h*.12,.023+.006*kiln)
		var kiln_settle:=.004*sin(phase+t*13.95)
		var up := Y*(h-draw+kiln_settle)
		var wing := side*(1.-draw/w)
		var row := PackedVector3Array([q-side,q-wing+up*.68,
				q-wing*.67+up*.946,q+up*1.043+side*(.014*sin(phase+t*9.53)),q+wing*.67+up*.946,
				q+wing+up*.68,q+side])
		if i>0:
			# The ridge shader receives metric distance from the lap,
			# and height within the curved cross section above v = 8.
			var left := d.length()/count-.024 if heel else .0
			var right := .0 if heel else .024
			for j in 6:
				k._quad(prior[j],row[j],row[j+1],prior[j+1],k.RIDGE)
				var lo := 8.+(prior[j].y-prior[0].y)
				var hi := 8.+(prior[j+1].y-prior[0].y)
				k._uv[-4] = Vector2(left,lo)
				k._uv[-3] = Vector2(right,8.+row[j].y-row[0].y)
				k._uv[-2] = Vector2(right,8.+row[j+1].y-row[0].y)
				k._uv[-1] = Vector2(left,hi)
			if main: k._quad(prior[6],row[6],row[0],prior[0],k.RIDGE)
		if main and (i==0 or i==2*count):
			if i: row.reverse()
			k._quad(row[0],row[1],row[5],row[6],k.RIDGE)
			k._quad(row[1],row[2],row[4],row[5],k.RIDGE)
			k._quad(row[2],row[3],row[4],row[4],k.RIDGE)
		prior = row

# Lower moulding on the timber fascia. Both adjoining sections use the
# same end profile; only the exposed nose of the cut varies with the grain.
static func fascia(k,a: Vector3,b: Vector3,drop: Vector3,lip: Vector3) -> void:
	var prior := PackedVector3Array()
	for p: Vector3 in [a,b]:
		var foot := p+drop
		var grain := sin(p.x*6.75+p.y*4.61)
		var bead := foot+Z*(.017+.004*grain)
		var row := PackedVector3Array([foot,bead+Y*(.012-.004*grain),
				bead+Y*(.039+.004*grain),foot+Y*.049,p+lip])
		if not prior.is_empty():
			for j in 4:
				k._quad(prior[j],row[j],row[j+1],prior[j+1],k.FASCIA)
		prior = row
