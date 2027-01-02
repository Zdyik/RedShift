extends RefCounted
## Full trees. A common skeleton is used for each species/age at every
## distance. The foreground meshes are also baked as standalone resources.
const Sprays = preload("../flora_sprays.gd")
const TURN := 2.39996323
const UP := Vector3.UP
const RIGHT := Vector3.RIGHT
const SPECIES := ["pine","maple","blossom","willow"]
const FOLDER := "res://worlds/jing/trees/"
var host
var pine: bool
var blossom: bool
var willow: bool
var style: int
var lod: int
var seed: float
var width: float
var height: float
var trunk := PackedVector3Array()
var wood: Color
var buds: Color
var tile: int
var simplified := PackedInt32Array()

static func path(kind: String,age: int) -> String:
	return FOLDER+"%s_%02d.res"%[kind,age+1]

static func _dir(angle: float) -> Vector3:
	return Vector3(cos(angle),0.,sin(angle))

func profile(kind: String,age: int) -> int:
	style = age
	pine = kind=="pine"
	blossom = kind=="blossom"
	willow = kind=="willow"
	tile = Sprays.PINE if pine else (Sprays.BLOSSOM if blossom else Sprays.MAPLE)
	seed = style*2.13+.36+tile*1.58
	# Height, root flare and crown architecture change together with age.
	if pine:
		height = [11.96,10.21,8.33][style]
		width = [.244,.301,.345][style]
		buds = [Color("53643e"),Color("404f37"),Color("565f39")][style]
		wood = Color("6b503e")
	elif willow:
		height = [8.1,7.49,6.77][style]
		width = [.256,.305,.326][style]
		buds = [Color("606c37"),Color("516333"),Color("6a723d")][style]
		wood = Color("564435")
		tile = Sprays.LEAF
	else:
		height = ([5.68,5.17,4.89] if blossom else [7.02,6.45,6.13])[style]
		width = [.182,.229,.262][style]
		buds = ([Color("b08c80"),Color("beac9d"),Color("a47c78")] if blossom
				else [Color("915134"),Color("a16c2c"),Color("85402b")])[style]
		wood = Color("574239") if blossom else Color("665141")
	return 13 if pine else (9 if willow else 11)

func build(builder,kind: String,age: int,level: int) -> void:
	host = builder
	lod = level
	var count := profile(kind,age)
	_leader()
	if lod==0: _base()
	for j in count:
		_limb(j,count)
	# The projected-size index stream reuses every structural fork and
	# drops fine twiglets, seeds and collar debris before the cell switch.
	if lod==0: host._lod_indices = simplified

func _keep(first: int) -> void:
	if lod==0: simplified.append_array(host._indices.slice(first))

func spine() -> void:
	trunk.clear()
	var axis := _dir(seed)
	var side := UP.cross(axis)
	var stretch: float = ([.51,1.48,1.25] if pine else [.48,.78,1.09])[style]
	for j in 21:
		var f := j*.05
		var sway := f*(stretch+.21*sin(seed+f*9.2))
		# The first few rings rise vertically out of the root plate.
		var base := smoothstep(.03,.42,f)
		var curl := side*(.29*sin(7.*f+seed)+.09*sin(16.1*f+seed))*f
		var bias := axis*(sway+.35*sin(5.6*f+seed)*f)
		if style==2: curl += side*.43*sin(7.3*f)*f
		trunk.append(UP*(f*(height+.55)-.55)+base*(bias+curl))

func _leader() -> void:
	spine()
	if lod>0:
		if lod==2: host._stem([trunk[0],trunk[7],trunk[14],trunk[20]],width,.03,3,wood)
		else: host._stem([trunk[0],trunk[5],trunk[10],trunk[15],trunk[20]],width,.028,4,wood)
		return
	# Continuous root flare and leader. Lobes align with the primary roots.
	# Orient a single seam by parallel transport, allowing the bark to grow
	# around bends without sliding or stretching sideways at a joint.
	var side0 := RIGHT
	var span := 0.
	var segments := 24
	var start: int = host._v.size()
	var pitch := maxf(1.,roundf(width*TAU*.9))
	for j in trunk.size():
		var f := float(j)/20.
		var p := trunk[j]
		var axis0 := trunk[maxi(0,j-1)].direction_to(trunk[mini(20,j+1)])
		side0 = side0.slide(axis0).normalized()
		var across := axis0.cross(side0)
		if j>0: span += p.distance_to(trunk[j-1])
		var main := lerpf(width,.029,pow(f,1.28))
		var foot := exp(-maxf(p.y,0.)*2.45)
		for i in segments+1:
			var a := TAU*i/segments
			var ray := side0*cos(a)+across*sin(a)
			var lobe := pow(.5+.5*cos(7.*(a+seed)),2.)
			var age := .076*sin(3.*a+seed+span*.67)+.054*sin(5.*a+span*.83)
			var flute := .027*sin(9.*a+sin(span*.51)+seed)
			var radius := main*(1.+age+flute+foot*(.35+.54*lobe))
			var grain := wood.darkened(.13*(1.-f)+foot*.16-.12*age)
			var normal := ray+UP*(.042+foot*(.28+.36*lobe))
			if j<20 and i<segments: host._join(host._v.size(),segments+1)
			var uv := Vector2(pitch*i/segments,span*.64+seed*.26)
			host._point(p+radius*ray,normal,grain,uv,-1. if pine else 0.)
	# Share a narrower ring grid at middle distances.
	for j in range(0,20,2):
		for i in range(0,segments,3):
			var k := start+j*(segments+1)+i
			var b := k+2*(segments+1)
			simplified.append_array(PackedInt32Array([k,b,k+3,k+3,b,b+3]))

func _base() -> void:
	for i in 7:
		var a := seed+i*TAU/7.
		var d := _dir(a)
		var side := UP.cross(d)
		var spread := width*(3.81+.93*sin(i*2.48+seed))
		var upper := d*width*.46+UP*width*(1.89+.69*sin(a*3.))
		var knee := d*width*1.22+UP*width*.76
		var ankle := d*spread*.64+side*.12*sin(4.*a)+UP*.105
		var toe := d*spread+side*.31*cos(a*5.)+UP*(.04+.076*cos(5.*a))
		var tip := toe+d*.32-UP*.29
		host._stem([upper,knee,ankle,toe,tip],width*.68,.022,7,wood)
		for j in 2:
			var axis := d.rotated(UP,(-1. if j==0 else 1.)*(.79+.29*sin(i+j)))
			var begin := ankle.lerp(toe,j*.82)
			var end := begin+axis*(.22+.13*sin(a+i*j))-UP*.069
			host._stem([begin,end,end+d*.21-UP*.22],width*.24,.009,4,wood)
	# A lost limb leaves a thickened collar and irregular exposed end grain.
	for i in (6 if pine else 3):
		var a := seed+i*TURN+.32*cos(i*3.1+seed)
		var p := _pick(2.26+i*(.71 if pine else .56))
		var d := _dir(a)
		var axis := (d+UP*(.37+.21*sin(a))).normalized()
		var trunk_r := width*(1.-.035*i)
		var shoulder := p+axis*trunk_r
		var end := shoulder+axis*(.086+.119*(.5+.5*cos(i+seed)))
		var radius := width*(.32+.091*sin(i*3.84+seed))
		var raised := shoulder.lerp(end,.43)+UP*radius*.27
		_arm(_curve([p,shoulder,raised,end]),radius*1.19,radius*.57,a)
		_scar(end,axis,radius*.58)
		if pine and i>1 and (style+i)%2==0:
			var old := Color("716250")
			var elbow := end+d*.52-UP*.28
			var bent := elbow+d*.52+axis*.28+UP*.09
			var dead := _curve([end,elbow,bent])
			host._stem(dead,radius*.52,.006,5,old,-1.)
			for j in 4:
				var v := d.rotated(UP,(-1. if j%2 else 1.)*.89)
				var q := _on_arm(dead,.315 if j==0 else .5+.125*j)
				var tip := q+v*(.31+.16*cos(j*1.45+a))+UP*.15*sin(j+seed)
				host._stem([q,tip],.021,.004,3,old)
				host._stem([q.lerp(tip,.66),tip+d*.15+UP*.09],.009,.002,3,old)

func _scar(center: Vector3,axis: Vector3,r: float) -> void:
	var side := axis.cross(UP).normalized()
	var along := axis.cross(side)
	var pivot: int = host._v.size()
	host._point(center+axis*.002,axis,wood,Vector2.ZERO,7.)
	for i in 9:
		var a := TAU*i/8.
		var ring := Vector2(cos(a),sin(a))
		var point := center+(side*ring.x+along*ring.y)*r*1.1
		host._point(point,axis,wood,ring,7.)
		if i<8: host._indices.append_array(PackedInt32Array([pivot,pivot+i+2,pivot+i+1]))

func _pick(s: float) -> Vector3:
	var k := mini(int(s),19)
	return trunk[k].lerp(trunk[k+1],s-k)

func _weeps(p: Vector3,phase: float,tint: Color) -> void:
	# Broken curtains follow the same lower boughs in every mesh. Leave
	# gaps between strands and vary both their lengths and twists.
	for k in (8 if lod==0 else (3 if lod==1 else 1)):
		var a := phase+k*TURN+.24*sin(phase*3.2+k)
		var d := _dir(a)
		var side := UP.cross(d)
		var shift := .81+.31*sin(k+phase*2.)
		var tip := p+d*shift+UP*(.16+.31*sin(a+seed))
		var fall := minf(tip.y-.53,3.51+1.26*cos(phase*1.78+k))
		var v := d*.34+side*.29*sin(2.51*a)-UP*fall
		var shade := tint.darkened(.13*cos(a+phase))
		var rib := p.lerp(tip,.62)+UP*.14
		if lod>0:
			host._card(Sprays.WILLOW,tip,v,side*.73,shade,2.51,.13)
			continue
		var first: int = host._indices.size()
		host._stem([p,rib,tip],.018,.003,3,wood)
		# The long stem and its attached leaves move by matching amounts.
		# A thin irregular ribbon follows each drooping stem between knots.
		var rings := PackedVector3Array()
		for n in 10:
			var t := n/9.
			var axis := side.rotated(UP,t*2.6+a)
			var q := tip+v*t+sin(t*PI)*(d*.17+side*.11*sin(t*6.9+a))
			rings.append(q)
			if n<9: host._join(host._v.size(),2)
			for edge: float in [-1.,1.]:
				host._point(q+edge*axis*(.008-.005*t),d,wood,Vector2(edge*.21,t*fall),0.,t*1.58)
		_keep(first)
		for n in 9:
			var t := n/9.
			var ray := _dir(a+TURN*n)
			var shoot := ray*.19-UP*(.34+.14*cos(phase+n))
			first = host._indices.size()
			host._shoot(false,rings[n],shoot,UP.cross(ray),shade,sin(n+a),false,t*1.58,t*1.58+.31)
			_keep(first)
			for m in 3:
				var dir := ray.rotated(UP,(m-1.)*1.93)
				var pos := rings[n].lerp(rings[n+1],m*.33)
				var arc := dir*.127-UP*(.22+.09*sin(a+n+m))
				_leaf(pos,arc,UP.cross(dir),shade,phase+n+m,t*1.58+m*.058)

# Each leaf follows a distinct photographed contour, with a raised midrib
# and a tip curling away from the petiole. These three leaves have the
# cleanest borders in the top row of the island tree scan.
func _leaf(p: Vector3,v: Vector3,wing: Vector3,tint: Color,phase: float,sway: float,bamboo := false) -> void:
	var id := posmod(roundi(phase*7.31),3)
	var base: Vector2 = [Vector2(.091,.396),Vector2(.415,.358),Vector2(.593,.36)][id]
	var tip: Vector2 = [Vector2(.089,.017),Vector2(.401,.021),Vector2(.575,.043)][id]
	var middle: Vector2 = [Vector2(.084,.073),Vector2(.420,.073),Vector2(.584,.084)][id]
	var axis := v.normalized()
	var across := wing.slide(axis).normalized()
	var normal := across.cross(axis)
	if normal.y<0.: normal=-normal
	var width_m := v.length()*(.088 if willow else .204)
	var hue := tint.lightened(.04+.05*cos(phase*1.58))
	for j in 3:
		var f := j*.5
		var uv := base.lerp(tip,f)
		if j==1: uv.x = middle.x
		var rib := p+v*f+normal*(.076*v.length()*sin(f*PI))
		if bamboo: rib -= UP*(v.length()*f*f*(.11+.079*cos(phase)))
		var span := across.rotated(axis,f*.94*sin(phase))
		if j<2: host._join(host._v.size(),2)
		for edge: float in [-1.,1.]:
			var n := normal+span*edge*.54+UP*.49
			var factor := 1.
			var half_uv := middle.y if j==1 else .051
			if bamboo:
				factor = .83 if j==1 else (.47 if j==0 else .11)
				half_uv *= .88 if j==1 else (.51 if j==0 else .18)
			var end := rib+span*width_m*edge*factor
			# Chart U is asymmetric. Mark the signed roll independently of
			# the scan, tapering to zero at the petiole and bamboo tip.
			var roll := .5+.5*edge*f*factor
			host._point(end,n,Color(hue,roll),uv+Vector2(edge*half_uv,0.),12.+edge if bamboo else 10.,sway+.17*f)

func _curve(path: PackedVector3Array) -> PackedVector3Array:
	# Interpolating rather than cutting away knots keeps every branch
	# attached to its parent even on the strongest crooks.
	var curve := PackedVector3Array()
	for i in path.size()-1:
		curve.append(path[i])
		curve.append(path[i].cubic_interpolate(path[i+1],path[maxi(0,i-1)],path[mini(i+2,path.size()-1)],.5))
	curve.append(path[-1])
	return curve

# Measure lateral attachment on the exact polyline submitted to the
# renderer. A chord can miss a swept, loaded bough by several centimetres.
static func _on_arm(line: PackedVector3Array,t: float) -> Vector3:
	var place := clampf(t,0.,1.)*(line.size()-1)
	var k := mini(floori(place),line.size()-2)
	return line[k].lerp(line[k+1],place-k)

# Root flare, an oval pressure collar and an upturned tip share a single
# surface. Follow bark fibres along the bent axis, with an asymmetric lip
# stretching down the trunk on the lower, compression side of the joint.
func _arm(line: PackedVector3Array,r: float,tip: float,phase: float) -> void:
	const SIDES := 10
	var side := line[0].direction_to(line[1]).cross(UP)
	if side.length_squared()<.01: side=RIGHT
	side=side.normalized()
	var along := 0.
	var base := line[0]
	var root := width*(1.-.79*pow(clampf((base.y+.55)/(height+.55),0.,1.),1.32))
	var length_m := 0.
	for j in range(1,line.size()): length_m+=line[j-1].distance_to(line[j])
	for j in line.size():
		var p := line[j]
		if j>0: along+=p.distance_to(line[j-1])
		var tangent := line[maxi(0,j-1)].direction_to(line[mini(j+1,line.size()-1)])
		side=side.slide(tangent).normalized()
		if side.length_squared()<.5: side=tangent.cross(UP if absf(tangent.y)<.9 else RIGHT).normalized()
		var across := tangent.cross(side)
		var f := along/maxf(length_m,.01)
		var collar := (1.-smoothstep(root*.92,root*2.38,along))*(1.-smoothstep(.49,.83,f))
		var radius := lerpf(tip,r,pow(maxf(0.,1.-f),.78))
		var tint := wood.darkened(.17*collar)
		for i in SIDES+1:
			var a := TAU*i/SIDES
			var ray := side*cos(a)+across*sin(a)
			var compression := maxf(0.,-ray.y)
			var fold := .081*sin(3.*a+.72*along+phase)+.042*cos(5.*a-along)
			var bulge := (1.+fold+collar*(.32+.68*compression))*radius
			var n := ray+tangent*(.043+.35*collar*f+.09*compression*collar)
			var uv := Vector2(float(i)/SIDES,along*(1.12 if pine else 1.41)+phase*.31)
			if j+1<line.size() and i<SIDES: host._join(host._v.size(),SIDES+1)
			host._point(p+ray*bulge,n,tint,uv,-1. if pine else 0.)

# A shoulder emerges obliquely from the parent, settles under its own
# weight and then rises to the first fork. Sideward crooks vary with age.
func _scaffold(start: Vector3,fork: Vector3,joint: Vector3,tip: Vector3,phase: float,r: float) -> PackedVector3Array:
	var outward := start.direction_to(fork)
	var side := UP.cross(outward).normalized()
	var scale := minf(1.,start.distance_to(fork)*.86)
	var lift := UP.slide(outward)
	var pad := minf(.38,width*.93/maxf(.3,start.distance_to(fork)))
	var heel := start.lerp(fork,pad)+lift*scale*(.091+.052*sin(phase*1.47))
	var elbow := start.lerp(fork,.62)+side*scale*(.123*sin(phase*1.61))
	elbow+=lift*scale*(.108*cos(phase*2.07)+.071)
	var line := _curve([start,heel,elbow,fork,joint,tip])
	_arm(line,r,.014,phase)
	return line

# Smaller shoots recover upwards after the loaded elbow. Retain the
# actual intermediate point so that twigs can attach to either segment.
func _lateral(base: Vector3,bend: Vector3,tip: Vector3,phase: float,r: float) -> PackedVector3Array:
	var axis := base.direction_to(tip)
	var side := UP.cross(axis).normalized()
	var lift := UP.slide(axis)
	var scale := minf(1.,tip.distance_to(base))
	var heel := base.lerp(bend,.43)+(lift*.066+side*.047*cos(phase))*scale
	var head := bend.lerp(tip,.57)+(side*.08*sin(phase*1.74)-lift*.055)*scale
	var line := PackedVector3Array([base,heel,bend,head,tip])
	host._stem(line,r,.006,5,wood,-1. if pine else 0.)
	return line

func _outer(j: int,count: int,phase: float,base: Vector3,fork: Vector3,tip: Vector3,tint: Color) -> void:
	preload("boughs.gd").limb(self,j,count,phase,base,fork,tip,tint)

func _limb(j: int,count: int) -> void:
	var t := j/float(count-1)
	var phase := seed+j*TURN+.49*sin(5.83*j+seed)
	var d := _dir(phase)
	var side := UP.cross(d)
	var start: float = ([7.91,6.62,5.7] if pine else [6.33,5.97,5.22])[style]
	var base := _pick(lerpf(start,19.36,t)+.53*sin(phase*1.91)*(1.-t))
	var reach := (3.19 if pine else 2.57)*(1.-.64*t)*(.96+.17*cos(phase-seed)+.115*sin(j*3.7+seed))
	reach *= .82+style*.122
	var lift := (.27+.58*t if pine else 1.26+.66*(1.-t))+.47*sin(j*2.4+seed)
	var weight := (1.-t)*(.27+.22*sin(phase*2.31))
	var tip := base+d*reach+UP*lift
	if j==count-1: tip=trunk[20]+UP*.21
	var fork := base.lerp(tip,.48)+side*.32*sin(j+seed)-UP*weight
	if pine: fork+=side*.21*cos(j*1.31+seed)-UP*.16*(1.-t)
	if j==count-1: fork=base.lerp(tip,.48)+d*.065
	var joint := fork.lerp(tip,.59)+(side*.175+UP*.18*sin(phase))*(1.-t*.8)
	var tint := buds.darkened(.18*(1.-t))
	if lod>0:
		_outer(j,count,phase,base,fork,tip,tint)
		return
	if willow and j<count-1: _weeps(tip,phase,tint)
	var first: int = host._indices.size()
	var arm := _scaffold(base,fork,joint,tip,phase,width*(.45-.31*t))
	_keep(first)
	if pine and j<9 and (j+style)%3==1:
		host._cone(joint,(d*.41-UP)*(.134+.023*cos(phase)),phase)
	# Alternate secondary branches above and below the primary limb.
	var laterals := 5 if willow else 7
	for k in laterals:
		var u := k/float(laterals-1)
		var anchor := _on_arm(arm,lerpf(1.,.485,u)+.021*sin(u*PI)*cos(k*4.61+phase))
		var sign_x := 1. if k%2 else -1.
		var heading := d.rotated(UP,sign_x*(.15+u*1.24+.18*sin(phase+k)))
		var length_m := (1.45 if pine else 1.23)*(1.13-.31*t)*(.79+.19*cos(k*1.82+seed+j))
		var up := (.24 if pine else .54)+.32*sin(phase*3.9+k)
		var sprig := (heading+UP*up)*length_m
		var end := anchor+sprig
		var bend := anchor.lerp(end,.47)+side*.086*sin(phase+k)-UP*.095
		first = host._indices.size()
		var limb := _lateral(anchor,bend,end,phase+k,.044-.024*t)
		_keep(first)
		var hue := tint.darkened(.11*cos(phase+k))
		if tile==Sprays.MAPLE: hue=hue.lerp(Color("ac7823"),.18+.17*cos(j*2.14+k))
		for l in 5:
			var f := l*.235
			var leaf := _on_arm(limb,1.-f)
			var ray := heading.rotated(UP,TURN*l+.58*sin(phase+k+l*3.))
			var rise := (.29 if pine else .53)+.49*cos(seed+k+l+phase)
			var shoot := (ray*.74+heading*.54+UP*rise)*(.49+.18*sin(k*3.+seed+j+l))
			var twig := leaf+shoot*.37
			var wing := UP.cross(ray)+UP*.56*sin(phase+seed+k*2.+l)
			var shade := hue.darkened(.13*f-.11*rise+.04*sin(l+phase))
			first=host._indices.size()
			if l<4:
				host._stem([leaf,twig],.013,.004,3,wood)
				_keep(first)
			else: twig=leaf
			var angle0 := phase*1.46+k*2.21+l*TURN
			if pine:
				# Keep the thick part woody. Distal needles are smaller
				# and more numerous than a single enlarged terminal scan.
				shoot = shoot.limit_length(.57)
				host._needles(twig,shoot,wing,shade,angle0,15 if l%2==0 else 11)
			var axis := shoot.normalized()
			var normal := wing.slide(axis).normalized().cross(axis)
			if normal.y<0.: normal=-normal
			first = host._indices.size()
			host._shoot(pine,twig,shoot,wing,shade,sin(angle0))
			_keep(first)
			var count_m := (5 if pine else 3) if l%2==0 else (4 if pine else 2)
			for m in count_m:
				var angle := angle0+TURN*m
				var radial := normal.rotated(axis,angle)
				var s := .11+.56*m/count_m
				var bend_v := radial*(.53+.14*cos(angle))+axis*(.73+.25*s)
				var v := bend_v*(.36+.14*sin(angle+j)+.15*shoot.length())
				if pine: v = v.limit_length(.405+.07*cos(phase+angle))
				var offshoot := _on_shoot(twig,shoot,normal,s)
				var outward := radial.cross(axis).rotated(bend_v.normalized(),sin(angle)*1.1)
				first = host._indices.size()
				var tone := shade.darkened(.14*cos(angle)+.12*(1.-s))
				host._shoot(pine,offshoot,v,outward,tone,cos(angle),pine and m!=2,.07+.84*s,.91)
				if m==0 or (m==2 and l%2==0): _keep(first)
				if not pine and m==1 and not willow:
					host._blade(offshoot,radial*.173+axis*.114,outward,tone,angle,.07+.84*s,true,true)
				elif willow and m==1:
					_leaf(offshoot,radial*.163+axis*.082,outward,tone,angle,.07+.84*s)
					_leaf(offshoot,-radial*.116+axis*.13,outward,tone,angle+.78,.07+.84*s)
			if blossom and l%2==0:
				_flower(_on_shoot(twig,shoot,normal,.63),ray,phase+k+l,shade)

# Follow the two real segments emitted by Flora._shoot and Flora._sprig.
func _on_shoot(root: Vector3,v: Vector3,n: Vector3,t: float) -> Vector3:
	if pine:
		return root+v*t+n*(.122*v.length()*minf(t,1.-t))
	var fork := root+v*.37+n*(v.length()*.048)
	return root.lerp(fork,t/.37) if t<.37 else fork.lerp(root+v*.745,(t-.37)/.375)

func _flower(p: Vector3,dir: Vector3,phase: float,tint: Color) -> void:
	var n := (dir+UP*.6).normalized()
	var axis := UP.cross(n).normalized()
	var hue := tint.lerp(Color("ffdecb"),.77)
	for i in 5:
		var theta := phase+i*TAU/5.
		var ray := axis.rotated(n,theta)
		var side := ray.cross(n)*.012
		var tip := p+ray*(.031+.005*cos(i*4.+phase))+n*.012
		var k: int = host._v.size()
		host._point(p,n,hue,Vector2.ZERO,8.,.63)
		host._point(tip-side-ray*.009,n+ray*.37,hue,Vector2(0.,.67),8.,.63)
		host._point(tip+side-ray*.009,n+ray*.37,hue,Vector2(1.,.67),8.,.63)
		host._point(tip,n+ray*.72,hue,Vector2(.5,1.),8.,.63)
		host._indices.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))
