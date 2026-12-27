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

func build(builder,kind: String,age: int,level: int) -> void:
	host = builder
	style = age
	lod = level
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
	_leader()
	if lod==0: _base()
	var count := 13 if pine else (9 if willow else 11)
	for j in count:
		_limb(j,count)
	# The projected-size index stream reuses every structural fork and
	# drops fine twiglets, seeds and collar debris before the cell switch.
	if lod==0: host._lod_indices = simplified

func _keep(first: int) -> void:
	if lod==0: simplified.append_array(host._indices.slice(first))

func _leader() -> void:
	var axis := _dir(seed)
	var side := UP.cross(axis)
	var stretch: float = ([.51,1.48,1.25] if pine else [.48,.78,1.09])[style]
	for j in 21:
		var f := j*.05
		var sway := f*(stretch+.21*sin(seed+f*9.2))
		# The lowest, straight part remains inside the original collider.
		var base := smoothstep(.03,.42,f)
		var curl := side*(.29*sin(7.*f+seed)+.09*sin(16.1*f+seed))*f
		var bias := axis*(sway+.35*sin(5.6*f+seed)*f)
		if style==2: curl += side*.43*sin(7.3*f)*f
		trunk.append(UP*(f*(height+.55)-.55)+base*(bias+curl))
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
		host._stem([p,shoulder,end],radius*1.42,radius*.57,8,wood)
		_scar(end,axis,radius*.58)
		if pine and i>1 and (style+i)%2==0:
			var old := Color("716250")
			var elbow := end+d*.52-UP*.28
			var bent := elbow+d*.52+axis*.28+UP*.09
			host._stem([end,elbow,bent],radius*.52,.006,5,old)
			for j in 4:
				var v := d.rotated(UP,(-1. if j%2 else 1.)*.89)
				var q := end.lerp(elbow,.63) if j==0 else elbow.lerp(bent,.25*j)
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
		host._stem([p,rib,tip],.018,.003,3,wood)
		# The long stem and its attached leaves move by matching amounts.
		# A thin irregular ribbon follows each drooping stem between knots.
		var first: int = host._indices.size()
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
			host._point(end,n,hue,uv+Vector2(edge*half_uv,0.),12.+edge if bamboo else 10.,sway+.17*f)

func _curve(path: PackedVector3Array) -> PackedVector3Array:
	# Interpolating rather than cutting away knots keeps every branch
	# attached to its parent even on the strongest crooks.
	var curve := PackedVector3Array()
	for i in path.size()-1:
		curve.append(path[i])
		curve.append(path[i].cubic_interpolate(path[i+1],path[maxi(0,i-1)],path[mini(i+2,path.size()-1)],.5))
	curve.append(path[-1])
	return curve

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
	var elbow := base.lerp(fork,.44)-side*.09+UP*.16
	var joint := fork.lerp(tip,.59)+side*.175+UP*.18*sin(phase)
	var tint := buds.darkened(.18*(1.-t))
	if lod>0:
		_outer(j,count,phase,base,fork,tip,tint)
		return
	if willow and j<count-1: _weeps(tip,phase,tint)
	var first: int = host._indices.size()
	host._stem(_curve([base,elbow,fork,joint,tip]),width*(.45-.31*t),.018,7,wood)
	_keep(first)
	if pine and j<9 and (j+style)%3==1:
		host._cone(joint,(d*.41-UP)*(.134+.023*cos(phase)),phase)
	# Alternate secondary branches above and below the primary limb.
	var laterals := 5 if willow else 7
	for k in laterals:
		var u := k/float(laterals-1)
		var anchor := tip.lerp(joint,u/.29) if u<.29 else joint.lerp(fork,(u-.29)/.71)
		if k==laterals-1: anchor=fork.lerp(elbow,.41)
		var sign_x := 1. if k%2 else -1.
		var heading := d.rotated(UP,sign_x*(.15+u*1.24+.18*sin(phase+k)))
		var length_m := (1.45 if pine else 1.23)*(1.13-.31*t)*(.79+.19*cos(k*1.82+seed+j))
		var up := (.24 if pine else .54)+.32*sin(phase*3.9+k)
		var sprig := (heading+UP*up)*length_m
		var end := anchor+sprig
		var bend := anchor.lerp(end,.47)+side*.086*sin(phase+k)-UP*.095
		first = host._indices.size()
		host._stem([anchor,bend,end],.047-.019*t,.009,4,wood)
		_keep(first)
		var hue := tint.darkened(.11*cos(phase+k))
		if tile==Sprays.MAPLE: hue=hue.lerp(Color("ac7823"),.18+.17*cos(j*2.14+k))
		for l in 5:
			var f := l*.235
			var leaf := end.lerp(bend,f/.53) if f<.53 else bend.lerp(anchor,(f-.53)/.47)
			var ray := heading.rotated(UP,TURN*l+.58*sin(phase+k+l*3.))
			var rise := (.29 if pine else .53)+.49*cos(seed+k+l+phase)
			var shoot := (ray*.74+heading*.54+UP*rise)*(.49+.18*sin(k*3.+seed+j+l))
			var twig := leaf+shoot*.37
			var wing := UP.cross(ray)+UP*.56*sin(phase+seed+k*2.+l)
			var shade := hue.darkened(.13*f-.11*rise+.04*sin(l+phase))
			if l<4: host._stem([leaf,twig],.013,.004,3,wood)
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
				var offshoot := twig+shoot*s+normal*(.122*shoot.length()*minf(s,1.-s))
				var outward := radial.cross(axis).rotated(bend_v.normalized(),sin(angle)*1.1)
				first = host._indices.size()
				var tone := shade.darkened(.14*cos(angle)+.12*(1.-s))
				host._shoot(pine,offshoot,v,outward,tone,cos(angle),pine and m!=2,.07+.84*s,.91)
				if m==0 or (m==2 and l%2==0): _keep(first)
				if not pine and m==1:
					_leaf(offshoot,radial*.163+axis*.082,outward,tone,angle,.07+.84*s)
					_leaf(offshoot,-radial*.116+axis*.13,outward,tone,angle+.78,.07+.84*s)
			if blossom and l%2==0:
				_flower(twig+shoot*.63+normal*.045*shoot.length(),ray,phase+k+l,shade)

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
