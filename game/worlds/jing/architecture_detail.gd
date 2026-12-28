extends RefCounted
## Architectural details are baked into their parent prototype. No child nodes,
## per-house materials or additional collision layers are created here.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

# An adzed rail or stile has two eased arrises on the exposed side. A second
# section is worthwhile on long pieces where the weight has bowed the span.
static func rail(k,mat: int,p: Vector3,size: Vector3,r: float,upright := false,bow := 0.) -> void:
	var long := Y if upright else X
	var across := X if upright else -Y
	var a := (size.y if upright else size.x)*.5
	var b := (size.x if upright else size.y)*.5
	var d := size.z*.5
	var grain := sin(p.dot(Vector3(7.81,8.67,3.14))+k._style)
	var count := 1 if bow == 0. else 2
	var prev := PackedVector3Array()
	for i in count+1:
		var t := 2.*i/count-1.
		var q := p+long*(t*a)+across*((1.-t*t)*bow)
		var left := r*(1.+.22*grain*t+.17*sin(i*4.7+p.x))
		var right := r*(1.-.31*grain*t)
		var pts := PackedVector3Array([
			q-across*(b-left)+Z*d,q+across*(b-right)+Z*d,
			q+across*b+Z*(d-right),q+across*b-Z*d,
			q-across*b-Z*d,q-across*b+Z*(d-left)])
		if i == 0:
			k._quad(pts[3],pts[2],pts[1],pts[0],mat)
			k._quad(pts[0],pts[5],pts[4],pts[3],mat)
		else:
			for j in 6:
				var n := (j+1)%6
				if upright: k._quad(prev[j],prev[n],pts[n],pts[j],mat)
				else: k._quad(prev[n],pts[n],pts[j],prev[j],mat)
		prev = pts
	k._quad(prev[0],prev[1],prev[2],prev[3],mat)
	k._quad(prev[3],prev[4],prev[5],prev[0],mat)

# Head of a forged nail. Two concentric courses and interpolated normals
# keep the highlight continuous around the crown at grazing angles.
static func stud(k,p: Vector3,r: float,mat: int) -> void:
	var phase := p.dot(Vector3(17.6,25.1,6.08))
	var a := Vector3(cos(phase),sin(phase),0.)
	var sides := 10 if r>.028 else 7
	var peak := p+Z*((.62+.079*sin(phase))*r)+X*(.093*r*cos(phase*3.))
	for i in sides:
		var angle := phase+(i+1)*TAU/sides
		var b := Vector3(cos(angle),sin(angle),0.)
		var c := p+(a*.71+Z*.41)*r
		var d := p+(b*.71+Z*.41)*r
		k._quad(p+(a-Z*.14)*r,p+(b-Z*.14)*r,d,c,mat)
		var na: Vector3 = k._rot*(a*.61+Z*.793)
		var nb: Vector3 = k._rot*(b*.61+Z*.793)
		k._normal[-4] = k._rot*(a*.93+Z*.368)
		k._normal[-3] = k._rot*(b*.93+Z*.368)
		k._normal[-2] = nb
		k._normal[-1] = na
		k._quad(c,d,peak,peak,mat)
		k._normal[-4] = na
		k._normal[-3] = nb
		k._normal[-2] = k._rot*Z
		k._normal[-1] = k._rot*Z
		a = b

# Continuous, centred UVs keep the wear of a swinging knocker in one place
# even across differently bowed planks. The recessed timber closes the seams.
static func _boards(k,p: Vector3,width: float,h: float,count: int,paired := true) -> void:
	var pitch := width/count
	var pivot := p.y-h*.5+1.372
	var last := -width*.5
	var paint: Color = k._palette[k.DOOR]
	for i in count:
		var seed: float = i*5.673+p.z*5.71+k._form*7.47+k._style*2.08
		var tint := .966+.067*cos(seed*2.33)
		var wood := Color(paint.r*tint,paint.g*tint,paint.b*tint,paint.a)
		var seam := wood.darkened(.47)
		var split := -width*.5+(i+1)*pitch
		if i+1!=count and (i+1)*2!=count: split += .019*sin(seed)
		var left := last+.0026
		var right := split-.0026
		last = split
		var line := PackedVector3Array()
		# The adze encounters a knot along one side of the board. Take a
		# deeper shaving there. Retain a tight weather joint at the back.
		var knot := -.42+.53*sin(seed*2.11)
		var bite := .004+.011*absf(sin(seed*4.71))
		var courses := [-1.,-.57,-.1,.41,1.]
		if paired:
			courses.append_array([knot-.073,knot,knot+.15])
			courses.sort()
		var last_t := -2.
		for t: float in courses:
			if t-last_t<.031 and t!=1.: continue
			last_t = t
			var q := p+Y*(t*h*.5)+Z*(.004*sin(seed*4.2)+.007*(1.-t*t)*cos(seed*2.45))
			var chop := bite if t==knot else 0.
			var edge := .009+.0031*sin(seed+t*9.21)
			var le := edge+.0026*cos(seed*4.+t*5.1)+(chop if i%2==0 else 0.)
			var re := edge-.0031*cos(seed*2.+t*4.6)+(chop if i%2==1 else 0.)
			var twist := .0038*sin(seed+.84*t)
			var row := PackedVector3Array([
				q+X*left-Z*.021,q+X*(left+le)+Z*twist,
				q+X*(right-re)-Z*twist,q+X*right-Z*.021])
			if not line.is_empty():
				for u in 3:
					k._quad(line[u],line[u+1],row[u+1],row[u],k.DOOR)
					for v in 2:
						var idx := u+v
						# Separate grain per board, one shared mark from the swinging bail.
						var tag := (8. if paired else -8.)*(i+1)
						k._uv[-4+v] = Vector2(tag+line[idx].x-p.x,line[idx].y-pivot)
						k._uv[-1-v] = Vector2(tag+row[idx].x-p.x,row[idx].y-pivot)
						var color := seam if idx==0 or idx==3 else wood
						k._color[-4+v] = color
						k._color[-1-v] = color
			line = row

static func gable_ends(k,w: float,d: float,eave: float) -> void:
	var rise := 3.04*(1.12 if k._style==2 else 1.)
	var old: Basis = k._rot
	var n := 5 if k._lod==0 else (2 if k._lod==1 else 1)
	for side in [1,3]:
		k._rot = k.ROT[side]
		var z := w*.5-(.2 if k._kind=="shop" else 0.)
		var run := d*.5+1.58
		for i in range(-n,n):
			var a := Vector3(run*i/n,eave-.026,z)
			var b := Vector3(run*(i+1)/n,eave-.026,z)
			var c := b+Y*(rise*(1.-absf(b.x)/run)*(1.-.76*absf(b.x)/run)+.026)
			var f := a+Y*(rise*(1.-absf(a.x)/run)*(1.-.76*absf(a.x)/run)+.026)
			k._quad(a,b,c,f,k.PLASTER)
			if k._lod==0:
				k._rib(k.TIMBER,f-Y*.37+Z*.12,c-Y*.37+Z*.12,.28,.24,true)
		if k._lod < 2:
			k._box(k.TIMBER,0,eave+.067,z,d+.34,.22,.308)
			k._box(k.POST,0,eave+rise*.45,z,.18,rise*.9,.24,false)
			for s in [-1.,1.]:
				k._panel(k.TIMBER,s*.87,eave+.84,z+.035,1.04,.87)
				if k._lod==0:
					for j in 7:
						k._box(k.FASCIA,s*.87,eave+.45+j*.12,z+.113,1.11,.067,.133)
	k._rot = old

# Fine rushes and their ties are shaded on this panel. The projecting
# valance, weighted bottom rail and roll remain readable as silhouettes.
static func blind(k,x: float,y: float,z: float,w: float,h: float) -> void:
	var length := h*(.59+.24*sin(x*7.+y*2.+k._form))
	var top := y+h+.087
	var depth := z+.283
	k._box(k.TIMBER,x,top,depth,w+.22,.117,.24)
	k._panel(k.REED,x,top-length*.5,depth,w+.055,length)
	k._box(k.FASCIA,x,top-length,depth,w+.16,.081,.089)
	var left := Vector3(x-w*.5-.044,top-length+.077,depth)
	for i in 8:
		var a := Y*cos(TAU*i/8.)+Z*sin(TAU*i/8.)
		var b := Y*cos(TAU*(i+1)/8.)+Z*sin(TAU*(i+1)/8.)
		var right := left+X*(w+.088)
		k._quad(left+a*.07,left+b*.07,right+b*.07,right+a*.07,k.FASCIA)

# A chamfered step has a worn nosing, a recessed riser and several separate
# tread stones. Its top matches the collision boxes used by districts.gd.
static func tread(k, width: float, height: float, z: float) -> void:
	var start: int = k._pos.size()
	var n := maxi(2,roundi(width/1.25))
	k._box(k.STONE,0,height*.5-.046,z,width-.027,height-.092,.356)
	var q := Vector3(0,height,z)
	var last := -width*.5
	for i in n:
		var seed: float = i*17.36+z*8.13+k._style*3.27
		var end := -width*.5+(i+1)*width/n
		if i+1<n: end += .084*cos(seed)
		var wear := 1.-smoothstep(.11,width*.34,absf((last+end)*.5))
		var chip := .32+.22*sin(seed*3.28)
		var sink := .004+.003*cos(seed)
		var prev := PackedVector3Array()
		for t: float in [0.,chip-.06,chip,chip+.084,.77,1.]:
			var flake := (.012+.024*absf(sin(seed))) if t==chip else 0.
			var dent := .0028*sin(8.34*t+seed)
			var a := q+X*lerpf(last+.004,end-.004,t)-Y*(sink+.003*t*sin(seed))
			var depth := .197+.007*sin(seed+2.9*t)+dent
			var scuff := (.006+.011*wear)*sin(t*PI)
			var bevel := .021+.005*sin(t*7.3+seed)
			var pts := PackedVector3Array([a-Z*.175,a+Z*(depth-bevel-flake-scuff)-Y*(scuff+.22*flake),
				a+Z*(depth-flake*.48)-Y*(bevel+flake+scuff),a+Z*depth-Y*.108])
			if t==0.:
				k._quad(pts[3],pts[2],pts[1],pts[0],k.ASHLAR)
				k._quad(pts[0],a-Z*.175-Y*.108,pts[3],pts[3],k.ASHLAR)
			else:
				for j in 3: k._quad(prev[j+1],pts[j+1],pts[j],prev[j],k.ASHLAR)
			if t==1.:
				k._quad(pts[0],pts[1],pts[2],pts[3],k.ASHLAR)
				k._quad(pts[3],a-Z*.175-Y*.108,pts[0],pts[0],k.ASHLAR)
			prev = pts
		last = end
	# The rear few centimetres lie in the shadow of the next riser.
	# Measure in metres rather than relying on the face's texture layout.
	for i in range(k._beds.size(),start): k._beds.append(Vector2.ZERO)
	for i in range(start,k._pos.size()):
		var v: Vector3 = k._pos[i]
		k._beds.append(Vector2(maxf(0.,v.z-z+.172),1.))

static func threshold(k,x: float,y: float,z: float,w: float,h: float) -> void:
	# The projecting post shoes overhang the narrow wall coping. Seat both
	# shoes and the timber sill on solid stones reaching the first tread.
	var start: int = k._pos.size()
	var front := z+.367
	var span := w-.174
	var bed := y-.212
	for i in 3:
		var pitch := span/3.
		var c := Vector3(x+(i-1)*pitch,y-.105,z+.289)
		rail(k,k.ASHLAR,c,Vector3(pitch-.004,.211,.156),.009)
	for side in [-1.,1.]:
		var abut := Vector3(x+side*(w*.5+.15),y-.108,z+.365)
		rail(k,k.ASHLAR,abut,Vector3(.47,.222,.306),.014)
		rail(k,k.COPING,abut+Y*.085,Vector3(.488,.045,.328),.008)
	for i in range(k._beds.size(),start): k._beds.append(Vector2.ZERO)
	for i in range(start,k._pos.size()):
		var v: Vector3 = k._pos[i]
		# Signed lateral offset from the iron strap directly above.
		k._beds.append(Vector2(maxf(.0,v.y-bed),3.5+absf(v.x-x)-(w*.5-.151)))
	# Correct the tread's shadow boundary under the new bearings.
	for i in start:
		if k._beds[i].y!=1.: continue
		var v: Vector3 = k._pos[i]
		if absf(y-v.y-.20)>.043: continue
		var toe := front if absf(v.x-x)<w*.5-.087 else z+.518
		var along := maxf(0.,absf(v.x-x)-w*.5-.385)
		var d := Vector2(along,maxf(.0,v.z-toe)).length()
		k._beds[i] = Vector2(minf(k._beds[i].x,d),1.)
	var count := roundi(w/.65)*2
	var center := Vector3(x,y+h*.5,z)
	k._panel(k.TIMBER,x,center.y,z+.028,w,h)
	_boards(k,center+Z*.045,w,h,count)
	rail(k,k.TIMBER,Vector3(x,y+.125,z+.158),Vector3(w+.31,.242,.33),.023,false,.012)
	rail(k,k.IRON,Vector3(x,y+.251,z+.177),Vector3(w+.34,.032,.34),.007,false,.012)
	k._box(k.CARVED,x,y+h+.055,z+.196,w+.59,.216,.33)
	for s: float in [-1.,1.]:
		var post := x+s*(w*.5+.15)
		# A short strap wraps each end of the sill and pins its end grain.
		# Keep the hammered rivet heads outside the footpath.
		var end := x+s*(w*.5-.151)
		rail(k,k.IRON,Vector3(end,y+.137,z+.324),Vector3(.127,.218,.018),.006,true)
		for oy: float in [.077,.195]:
			stud(k,Vector3(end+.006*cos(oy*74.+s),y+oy,z+.334),.016,k.IRON)
		rail(k,k.ASHLAR,Vector3(post,y+.213,z+.24),Vector3(.39,.426,.49),.034,true)
		rail(k,k.COPING,Vector3(post,y+.44,z+.24),Vector3(.43,.071,.53),.012)
		rail(k,k.POST,Vector3(post,y+h*.5+.15,z+.13),Vector3(.182,h-.29,.226),.015,true,.004*s)
		for yy: float in [center.y-.885,center.y+.697]:
			rail(k,k.IRON,Vector3(x+s*(w*.25),yy,z+.057),Vector3(w*.5-.124,.087,.029),.006)
			for i in floori(count*.5):
				var xx := s*(i+.5)*w/count
				var drift := sin(26.*xx+yy)
				stud(k,Vector3(x+xx+.006*cos(7.*xx),yy+.003*drift,z+.071),.034+.0028*drift,k.GILT)
			stud(k,Vector3(post,yy,z+.244),.024,k.TIMBER)
		_knocker(k,Vector3(x+s*.189,y+1.372,z+.067))

static func _knocker(k,p: Vector3) -> void:
	# Bronze strike plate over a blackened iron escutcheon and a pendant ring.
	var previous := X
	var rise := .0011*sin(p.x*8.)
	for i in 28:
		var a := ((i+1)%28)*TAU/28.
		var d := Vector3(cos(a),sin(a),0.)
		var inner := p+Z*.033
		var dent := .0011*sin(7.*a+p.x*8.)+.00063*sin(a*11.)
		var outer := p+previous*.094+Z*(.021+rise)
		var shoulder := p+d*.094+Z*(.021+dent)
		var na: Vector3 = k._rot*(previous*(.444+rise*22.)+Z*.896).normalized()
		var nb: Vector3 = k._rot*(d*(.444+dent*22.)+Z*.896).normalized()
		k._quad(p+previous*.151-Z*.041,p+d*.151-Z*.041,p+d*.144,p+previous*.144,k.IRON)
		k._normal[-4] = k._rot*previous
		k._normal[-3] = k._rot*d
		k._normal[-2] = k._rot*(d+Z*.29).normalized()
		k._normal[-1] = k._rot*(previous+Z*.29).normalized()
		k._quad(p+previous*.144,p+d*.144,p+d*.122,p+previous*.122,k.IRON)
		var plate_start: int = k._pos.size()
		k._quad(p+previous*.122,p+d*.122,shoulder,outer,k.KNOCKER)
		k._normal[-4] = k._rot*(previous*.731+Z*.682)
		k._normal[-3] = k._rot*(d*.731+Z*.682)
		k._normal[-2] = nb
		k._normal[-1] = na
		k._quad(outer,shoulder,inner+d*.053,inner+previous*.053,k.KNOCKER)
		k._normal[-4] = na
		k._normal[-3] = nb
		k._normal[-2] = k._rot*(d*.128+Z*.992)
		k._normal[-1] = k._rot*(previous*.128+Z*.992)
		k._quad(inner+previous*.053,inner+d*.053,inner,inner,k.KNOCKER)
		for v in range(plate_start,k._pos.size()):
			var disc: Vector3 = k._rot.transposed()*(k._pos[v]-k._offset)-p
			k._uv[v] = Vector2(disc.x,disc.y)
		previous = d
		rise = dent
	# The smaller eye passes through the larger ring at right angles.
	# Its back arc is embedded in the boss. Gravity pulls the grip down.
	var skew := sin(9.*p.x)
	var eye := p+Z*.078
	_bail(k,eye,Basis(Y,PI*.5),.036,.014,16,true)
	var tilt := Basis(Y,.047*skew)*Basis(X,.263+.012*skew)
	_bail(k,eye-Y*.005-tilt*Y*.1,tilt,.1,.017,32,false)
	for s in [-1.,1.]:
		stud(k,p+X*(s*.132)+Z*.002,.0085,k.GILT)

static func _bail(k,center: Vector3,angle: Basis,radius: float,gauge: float,count: int,eye: bool) -> void:
	var prev := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in count+1:
		var t := TAU*(i%count)/count
		var ray := angle*Vector3(cos(t),sin(t),0.)
		var axis := center+ray*(radius+.00097*sin(3.*t+center.x))
		var width := gauge*(1.+.046*sin(7.*t)+.051*cos(3.*t+center.x))
		if not eye: width *= 1.13-.19*sin(t)+.17*pow(absf(cos(t)),12.)
		var ring := PackedVector3Array()
		var ns := PackedVector3Array()
		for j in 8:
			var phi := j*TAU/8.
			var n := ray*cos(phi)+angle.z*sin(phi)
			ns.append(k._rot*n)
			ring.append(axis+n*width)
		if i>0:
			for j in 8:
				var b := (j+1)%8
				k._quad(prev[j],ring[j],ring[b],prev[b],k.BAIL)
				k._normal[-4] = normals[j]
				k._normal[-3] = ns[j]
				k._normal[-2] = ns[b]
				k._normal[-1] = normals[b]
				# UV.y describes distance below the pivot, including on a turned door.
				for v in range(-4,0):
					var q: Vector3 = k._rot.transposed()*(k._pos[v]-k._offset)-center
					k._uv[v] = Vector2(q.x+q.z*.43,q.y+(.12 if eye else 0.))
		prev = ring
		normals = ns

static func shutters(k,x: float,y: float,z: float,w: float,h: float) -> void:
	# Solid kick panels under the windows and sliding screens above the rails.
	k._box(k.TIMBER,x,y-.21,z+.048,w*.99,.346,.092)
	for s: float in [-1.,1.]:
		k._box(k.CARVED,x+s*w*.24,y-.21,z+.098,w*.437,.199,.036,false)
		if k._style == 1:
			k._box(k.TIMBER,x+s*(w*.5+.164),y+h*.48,z+.141,.235,h*.95,.114)
			for j in 4:
				k._box(k.POST,x+s*(w*.5+.164),y+h*(.16+j*.208),z+.212,.224,.049,.051,false)
		elif k._style == 2:
			var xx: float = x+s*(w*.5+.115)
			k._box(k.TIMBER,xx,y+h*.48,z+.16,.204,h,.158)
			k._box(k.IRON,xx,y+h*.49,z+.242,.223,.132,.056,false)
		else:
			k._box(k.POST,x+s*w*.376,y+h*.49,z+.066,.055,h,.061,false)

static func bracket(k,p: Vector3,s: float) -> void:
	# Squared bearing block, crossed arms, two stepped projections, and the
	# cantilever that transfers the load of the eave back to the column.
	var x := p.x
	var y := p.y
	var z := p.z
	k._box(k.POST,x,y-.69*s,z+.104*s,.44*s,.24*s,.42*s,false)
	k._box(k.CARVED,x,y-.58*s,z+.153*s,.59*s,.099*s,.51*s)
	k._box(k.PAINT,x,y-.431*s,z+.221*s,1.065*s,.176*s,.281*s)
	k._box(k.POST,x,y-.337*s,z+.378*s,.203*s,.203*s,1.194*s)
	var fitted: bool = k._rot==Basis.IDENTITY and (y<7. or k._kind=="gate")
	if fitted:
		rail(k,k.TIMBER,p+Vector3(0,-.234,.778)*s,Vector3(.72,.16,.295)*s,.018*s)
	else:
		k._box(k.TIMBER,x,y-.234*s,z+.778*s,.72*s,.16*s,.295*s)
	for side: float in [-1.,1.]:
		k._box(k.POST,x+side*.415*s,y-.335*s,z+.248*s,.211*s,.191*s,.426*s,false)
		k._box(k.CARVED,x+side*.415*s,y-.204*s,z+.27*s,.29*s,.083*s,.49*s,false)
		k._box(k.PAINT,x+side*.267*s,y-.098*s,z+.742*s,.16*s,.147*s,.358*s,false)
		var a := p+Vector3(side*.36,-.441,.097)*s
		var b := p+Vector3(side*.77,-.194,.272)*s
		k._rib(k.POST,a,b,s*.142,s*.135,true)
	if fitted:
		# End grain stands proud of the arm. A dark dowel secures the joint.
		var end := p+Vector3(.004*cos(x),-.355,.993+.008*sin(9.71*x))*s
		rail(k,k.GILT,end,Vector3(.143,.104,.072)*s,.012*s)
		stud(k,end+Z*(.036*s),.024*s,k.TIMBER)
	else:
		k._box(k.GILT,x,y-.355*s,z+.993*s,.129*s,.091*s,.052*s)
	k._box(k.PAINT,x,y-.036*s,z+.556*s,1.672*s,.117*s,.232*s)

static func rafters(k,half: float,y: float,lift: float,z: float) -> void:
	# The cut ends are staggered, with the curved outer course following
	# the eave and the tail disappearing into the soffit.
	var pitch := .451
	for j in range(-floori(half/pitch),floori(half/pitch)+1):
		var x := pitch*j
		if absf(x)>half-.21: continue
		var grain := x*15.27+y*3.48
		var tip := Vector3(x+.009*sin(grain),y+lift*pow(x/half,4.)-.115+.008*sin(grain*4.),z-.066+.026*cos(grain*.81))
		var foot := Vector3(x*.92,y-.084,z-1.3)
		var width := .142+.006*cos(grain*4.71)
		k._rib(k.TIMBER,foot,tip,width,.153,true)
		# Orient the abacus to the rafter itself, including the splayed ends.
		var axis := Y.cross(tip-foot).normalized()
		var face := tip+axis.cross(Y)*.006
		var left := face-axis*(width*.39)
		var right := face+axis*(width*.39)
		k._quad(left+Y*.016,right+Y*(.019+.006*sin(grain)),right+Y*.125,left+Y*.125,k.CARVED)

static func ridge_terminals(k,half: float,y: float,thick: float) -> void:
	# Stacked glazed ceramic and an upswept split tail at the ridge ends.
	for side: float in [-1.,1.]:
		var p := Vector3((half-.264)*side,y+.155,0)
		var q := p+Vector3(.362*side,.533,0)
		var r := q+Vector3(-.15*side,.51,0)
		k._rib(k.RIDGE,p,q,.47,.475,true)
		k._rib(k.RIDGE,q,r,.371,.253,true)
		k._rib(k.RIDGE,r,r+Vector3(-.42*side,.355,0),.22,.145,true)
		if k._lod != 0: continue
		for i in 5:
			var a := q+Vector3(-.092*side*i,i*.086,0)
			var b := a+Vector3(-.372*side,.305,0)
			k._rib(k.CARVED,a,b,thick*1.32,.051,true)
		for i in 3:
			var foot := p-X*(.62+i*.26)*side
			k._ring(k.RIDGE,foot,.427-i*.052,.117,.063,7)
	k._box(k.RIDGE,0,y+thick*1.28,0,2.*half-.72,.112,thick*.68)

static func _arc(x: float, outer: bool) -> Vector3:
	var a := (x-.5)*PI
	return Vector3((5.5 if outer else 5.)*sin(a),3.36+(3.075 if outer else 2.588)*cos(a),0)

static func _portal_vault(k,front: bool) -> void:
	# The inner bed runs from the tunnel center to the outer face. The outer
	# archivolt is a ring of individually keyed blocks, with a proud keystone.
	var count := 19 if k._lod==0 else 11
	for i in count:
		var a := float(i)/count
		var b := float(i+1)/count
		var pa := _arc(a,false)
		var pb := _arc(b,false)
		var ha := _arc(a,true)
		var hb := _arc(b,true)
		var mid := (i*2+1)==count
		var lip := 5.39 if mid else 5.27+.024*cos(i*4.3)
		var side := Z*lip
		# In both orientations local Z points out of the gate.
		k._quad(pa,pb,pb+side,pa+side,k.STONE)
		k._quad(pa+Z*5.009,pb+Z*5.009,Vector3(pb.x,6.03,5.009),Vector3(pa.x,6.03,5.009),k.STONE)
		var inset := .012 if k._lod==0 else 0.
		var face := PackedVector3Array([pa.lerp(pb,inset)+side,pb.lerp(pa,inset)+side,hb.lerp(ha,inset)+side,ha.lerp(hb,inset)+side])
		if k._lod==0:
			var center := (pa+pb+ha+hb)*.25+side
			var trim := PackedVector3Array()
			for j in 4:
				var wear := .08+.048*cos(j*8.18+i*2.41)
				trim.append(face[j].lerp(center,wear)+Z*(.026+.006*sin(i*7.21)))
			for j in 4:
				var next := (j+1)%4
				k._quad(face[j],face[next],trim[next],trim[j],k.ASHLAR)
			face = trim
		k._quad(face[0],face[1],face[2],face[3],k.ASHLAR)
		if k._lod==0:
			k._quad(ha+side,hb+side,hb+Z*5.0,ha+Z*5.0,k.COPING)
			k._quad(pa+Z*5.,pa+side,ha+side,ha+Z*5.,k.COPING)
			k._quad(pb+side,pb+Z*5.,hb+Z*5.,hb+side,k.COPING)
	if not front or k._lod>0: return
	# The two folded gate leaves rest along the inner walls.
	var saved: Basis = k._rot
	for s: float in [-1.,1.]:
		k._rot = saved*k.ROT[3 if s>0. else 1]
		var x := 1.438*s
		k._box(k.TIMBER,x,1.76,-4.929,4.78,3.49,.123)
		_boards(k,Vector3(x,1.76,-4.851),4.773,3.482,12,false)
		for y: float in [.31,1.73,3.27]:
			rail(k,k.IRON,Vector3(x,y,-4.834),Vector3(4.78,.144,.064),.015)
			for i in 8:
				stud(k,Vector3(x+(i-3.5)*.62,y,-4.802),.052,k.GILT)
	k._rot = saved

static func portal(k, front: bool) -> void:
	if k._style!=2: _portal_vault(k,front)
	if k._lod == 2: return
	for s: float in [-1.,1.]:
		var x := s*5.272
		k._box(k.ASHLAR,x,1.68,5.141,.546,3.36,.347)
		k._box(k.COPING,x,3.34,5.191,.682,.203,.416)
		var post := s*10.88
		k._box(k.STONE,post,3.9,5.16,1.543,7.62,.604)
		k._box(k.COPING,post,7.515,5.265,1.754,.406,.677)
		k._box(k.ASHLAR,post,.54,5.364,1.88,1.08,.62)
		if k._style == 2:
			k._box(k.POST,s*5.23,3.11,5.3,.44,6.22,.63)
			k._rib(k.TIMBER,Vector3(s*5.12,4.04,5.33),Vector3(s*3.05,5.969,5.33),.404,.43,true)
			k._box(k.IRON,s*5.26,4.22,5.3,.54,.186,.721)
			for j in 3:
				k._box(k.IRON,s*(6.9+j*1.128),5.135,5.017,.22,1.49,.096)
		elif k._lod == 0:
			for j in 6:
				rail(k,k.COPING,Vector3(x,.373+j*.487,5.32+.007*sin(j*2.35+s)),Vector3(.5,.45,.052),.017)
			for j in 9:
				rail(k,k.ASHLAR,Vector3(post,1.45+j*.68,5.447+.013*cos(j*3.53+s)),Vector3(1.49,.645,.092),.025)
			k._box(k.ASHLAR,s*8.295,1.793,5.119,4.51,.226,.327)
		if k._lod==0:
			# Recessed decorative stone panel in each pier.
			k._box(k.COPING,s*8.405,4.36,5.115,2.263,3.32,.22)
			k._box(k.STONE,s*8.405,4.36,5.227,2.051,3.131,.054)
			k._box(k.ASHLAR,s*8.405,6.069,5.18,2.598,.235,.47)
			k._box(k.ASHLAR,s*8.405,2.673,5.17,2.35,.195,.355)
			k._panel(k.CARVED,s*8.405,4.46,5.27,1.848,2.835)

static func gatehouse(k) -> void:
	if k._lod == 2: return
	var old: Basis = k._rot
	for side in [0,2]:
		k._rot = k.ROT[side]
		k._box(k.POST,0,7.95,5.06,23.34,.276,.601)
		k._box(k.PAINT,0,11.512,5.15,23.38,.389,.54)
		k._box(k.CARVED,0,11.273,5.167,23.24,.143,.592)
		for i in 8:
			var x := (i-3.5)*22./7.
			k._column(x,5.133,7.85,3.88,.217)
			if k._lod==0: bracket(k,Vector3(x,11.865,5.133),1.134)
		var fence = k.POST if k._style!=1 else k.TIMBER
		k._box(fence,0,8.996,5.372,23.39,.116,.144)
		k._box(fence,0,8.32,5.35,23.39,.125,.123)
		for j in 22:
			var x := (j-10.5)*1.06
			k._box(fence,x,8.51,5.37,.115,1.213,.125,false)
			if k._lod == 0:
				k._box(k.CARVED,x,9.17,5.37,.16,.128,.174)
				if j>0: k._panel(k.CARVED,x-.53,8.64,5.39,.899,.355)
		if k._style==0:
			for s: float in [-1.,1.]:
				for i in 3: k._lantern(s*(1.571+3.14*i),11.22,5.759,1.116)
		elif k._style==1:
			k._box(k.PLASTER,0,8.49,5.218,23.265,.91,.131)
	k._rot = old

static func fire_gable(k) -> void:
	for s: float in [-1.,1.]:
		var x := s*9.404
		for j in 4:
			var z := 10.2-j*2.39
			# The first course grows out of the roof. Stack all others
			# above the last course instead of doubling 471 mm of face.
			var height := 1.654 if j==0 else 1.183
			k._box(k.PLASTER,x,17.438+j*1.183-height*.5,0,.377,height,z)
			k._box(k.RIDGE,x,17.492+j*1.183,0,.652,.219,z+.337)
			if k._lod==0:
				for sign_z: float in [-1.,1.]:
					k._box(k.ASHLAR,x,17.09+j*1.183,(z*.5+.047)*sign_z,.404,.472,.128)

static func signal_turret(k) -> void:
	# A lower, wider military crest above the northern gate.
	for s: float in [-1.,1.]:
		k._box(k.STONE,s*9.36,14.04,0,1.95,3.89,7.56)
		k._box(k.ASHLAR,s*9.36,16.017,0,2.27,.375,7.86)
		for i in 4:
			k._box(k.STONE,s*9.36,16.471,i*2.-3.,1.52,.629,1.12)
		k._box(k.TIMBER,s*9.366,17.31,3.06,1.69,1.14,1.64)
		k._box(k.PAINT,s*9.366,17.866,3.06,1.94,.214,1.85)
		k._box(k.RIDGE,s*9.366,18.118,3.06,2.26,.366,2.02)
		k._ring(k.TIMBER,Vector3(s*9.366,18.253,3.06),1.5,.138,.104)
		k._ring(k.IRON,Vector3(s*9.366,19.705,3.06),.648,.184,.002)
