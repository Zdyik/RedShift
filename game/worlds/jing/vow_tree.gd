extends RefCounted
## A single hand-shaped trunk with seeded limbs, pendant flowers and wish plaques.
const Forge = preload("res://scripts/relay_forge.gd")
const Offerings = preload("vow_offerings.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const BARK := Color("54312d")
const LEAF := [Color("ad4570"),Color("e584a2"),Color("fdafb8"),Color("ffd8ca")]
var rng := RandomNumberGenerator.new()
var wood := Forge.new()
var crown := Forge.new()
var finish := ShaderMaterial.new()
var bark := ShaderMaterial.new()
var trunk: ArrayMesh
var foliage: ArrayMesh
var photo := false
var period := 0
var lamps: Array[WeakRef] = []
var votive := ShaderMaterial.new()
var offerings: ArrayMesh
var sources := PackedVector3Array()
var posts := PackedVector3Array()
var foot_faces := PackedVector3Array()
var footing: ConcavePolygonShape3D
var sacred_air:=preload("sacred_air.gd").new()

# The streamed groves share the same paper stock but not the same lights.
func set_period(value: int) -> void:
	period = clampi(value,0,3)
	sacred_air.set_period(period)
	if votive.shader: votive.set_shader_parameter("wick",[.31,.79,1.04,.48][period])
	for i in range(lamps.size()-1,-1,-1):
		var light: OmniLight3D = lamps[i].get_ref()
		if not light:
			lamps.remove_at(i)
			continue
		light.light_energy = [.09,1.54,2.47,.53][period]
		light.visible = period!=0

func _bough(a: Vector3, b: Vector3, bottom: float, top: float, crook := Vector3.ZERO) -> void:
	wood.paint(BARK.lightened(rng.randf_range(-.1,.15)),.79,0.,0.,11)
	if photo or b.y<.65:
		var axis := (b-a).normalized()
		var across := axis.cross(Vector3.RIGHT if absf(axis.y)>.86 else Y).normalized()
		var side := axis.cross(across)
		var sides := 36 if bottom>.6 else (16 if bottom>.25 else 9)
		var phase := a.x*1.73+b.z*.62
		var arc := across*cos(phase)+side*.51
		var rings := 17 if bottom>.6 else 7
		var is_root := b.y<.65
		var base := wood._pos.size()
		for j in rings+1:
			var t := float(j)/rings
			var radius := lerpf(bottom,top,t)
			var p := a.lerp(b,t)+(arc*.23*radius+crook)*sin(t*PI)
			if is_root:
				# The upper face of a root heaves up and out, while its toe
				# twists down into the soil. Keep the joints in place.
				p += (Y*.18+across*.53*sin(phase+t*4.1))*sin(t*PI)*bottom
				p += across*.09*sin(t*TAU*1.89+phase)*sin(t*PI)
				if a.y>2.:
					# Draw the buttress up into the bole at its shoulder.
					p -= Y*bottom*.47*sin(PI*t)
					radius *= .64+.47*smoothstep(.0,.55,t)
			for k in sides+1:
				var angle := TAU*k/sides
				var n := across*cos(angle)+side*sin(angle)
				var flute := .11*cos(angle*5.+t*2.43+phase)+.055*cos(angle*9.-t+phase)
				if bottom>.6: flute += .033*cos(angle*7.+3.1*t+sin(phase*4.))
				var split := 14.*angle+2.2*sin(phase+t*6.+angle*2.)
				if is_root: flute+=.039*cos(split)+.074*sin(6.*t+phase)
				var v := p+n*radius*(1.+flute+.071*cos(t*TAU))
				var tangent := side*cos(angle)-across*sin(angle)
				var furrow := .55*sin(angle*5.+t*2.43+phase)+.495*sin(angle*9.-t+phase)
				if bottom>.6: furrow += .231*sin(angle*7.+3.1*t+sin(phase*4.))
				if is_root: furrow+=.53*sin(split)
				n += tangent*furrow*.72+axis*((bottom-top-PI*cos(t*PI)*crook.dot(n))/a.distance_to(b))
				var index := wood._pos.size()
				if k<sides and j<rings:
					wood._idx.append_array(PackedInt32Array([index,index+sides+1,index+1,index+1,index+sides+1,index+sides+2]))
				wood._v(v,n,Vector2(float(k)/sides*maxf(1.,roundf(bottom*4.4)),t*a.distance_to(b)*.57),Vector2.ZERO)
		if is_root: _footprint(base,rings,sides)
		# Cover the open ends at crooked unions, where local section planes diverge.
		if top>.14: wood.ball(b,Vector3.ONE*top*1.10,14 if top>1. else 7,8 if top>1. else 4)
		return
	wood.rod(a,b,bottom,top,9)
	wood.ball(b,Vector3.ONE*top,9,6)

# Follow the actual twists at a lower sample rate. Keep the clear gaps
# between the toes instead of blocking the entire clearing with a disc.
func _footprint(base: int, rings: int, sides: int) -> void:
	var stride := 3 if sides>=30 else 2
	for j in range(0,rings,2):
		for k in range(0,sides,stride):
			var a := base+j*(sides+1)+k
			var b := base+mini(rings,j+2)*(sides+1)+k
			var step := mini(sides-k,stride)
			var u := wood._pos[a]
			var v := wood._pos[b]
			var w := wood._pos[a+step]
			var x := wood._pos[b+step]
			if maxf(maxf(u.y,v.y),maxf(w.y,x.y))<-.02: continue
			foot_faces.append_array(PackedVector3Array([u,v,w,w,v,x]))

# Knees and lateral shocks are shared by the wood and its grafts. The
# envelope pins both ends and the centre fork at their surveyed positions.
func _arm_path(a: Vector3, control: Vector3, c: Vector3, t: float) -> Vector3:
	var path := a.lerp(control,t).lerp(control.lerp(c,t),t)
	var side := (c-a).cross(Y).normalized()
	var wave := sin(t*TAU)
	return path+wave*(Y*(.46*sin(t*13.+c.z)+.116*sin(t*31.+c.x))
		+side*(.67*cos(t*12.+c.x)+.14*cos(t*28.+c.z)))

# Parallel-transport a single section along each main arm. This keeps the
# cambium and grain continuous even where the branch bends sharply skyward.
func _arm(a: Vector3, b: Vector3, c: Vector3, scale_m := 1.) -> void:
	const SEGMENTS := 30
	const SIDES := 30
	var tint := BARK.lightened(rng.randf_range(-.1,.15))
	var end_tint := BARK.lightened(rng.randf_range(-.1,.15))
	var axis := (b-a).normalized()
	var wing := axis.cross(Y).normalized()
	var distance := 0.
	var last := a
	var control := b*2.-(a+c)*.5
	for j in SEGMENTS+1:
		var t := float(j)/SEGMENTS
		var path := _arm_path(a,control,c,t)
		var tangent := (_arm_path(a,control,c,t+.017)-_arm_path(a,control,c,t-.017)).normalized()
		wing = Quaternion(axis,tangent)*wing
		axis=tangent
		var side:= axis.cross(wing)
		distance+=path.distance_to(last)
		last=path
		wood.paint(tint.lerp(end_tint,t),.81,0.,0.,11)
		var radius := (lerpf(1.48,.36,t)+.093*cos(t*TAU*2.)+.073*sin(t*24.+b.x))*scale_m
		for k in SIDES+1:
			var theta := TAU*k/SIDES
			var ray := wing*cos(theta)+side*sin(theta)
			var fold := 5.*theta+3.2*t+b.z
			var scar := 9.*theta-4.2*t+b.x
			var normal := ray+axis.cross(ray)*(.41*sin(fold)+.29*sin(scar))+axis*.068
			var p := path+ray*radius*(1.+.091*cos(fold)+.038*cos(scar))
			var n := wood._pos.size()
			if k<SIDES and j<SEGMENTS:
				wood._idx.append_array(PackedInt32Array([n,n+SIDES+1,n+1,n+1,n+SIDES+1,n+SIDES+2]))
			wood._v(p,normal,Vector2(4.*k/SIDES,distance*.59),Vector2.ZERO)
	wood.ball(c,Vector3.ONE*.49*scale_m,12,6)

# The ceremonial bands fit a continuous trunk. Its rings share vertices,
# including the elbow behind the bands, so no sky shows through the joints.
func _bole(nodes: Array) -> void:
	const SIDES := 144
	const STEPS := 18
	var last := nodes.size()-1
	var length_m := 0.
	var previous: Vector3 = nodes.front()
	for j in last*STEPS+1:
		var i := mini(floori(float(j)/STEPS),last-1)
		var f := float(j-i*STEPS)/STEPS
		if j%STEPS==0 and j<last*STEPS:
			wood.paint(BARK.lightened(rng.randf_range(-.1,.15)),.79,0.,0.,11)
		var a: Vector3 = nodes[i]
		var centre := a.cubic_interpolate(nodes[i+1],nodes[maxi(0,i-1)],nodes[mini(last,i+2)],f)
		length_m += centre.distance_to(previous)
		previous = centre
		var flare := 1.-smoothstep(.1,4.58,centre.y)
		var radius := (3.88-.54*(i+f)+.57*flare)*(1.-smoothstep(26.85,28.,centre.y))
		for k in SIDES+1:
			var angle := TAU*k/SIDES
			var radial := Vector3(cos(angle),0.,sin(angle))
			var along := angle*5.+centre.y*.33
			var fold := .039+.062*flare
			var ridge := fold*cos(along)+.028*cos(9.*angle-centre.y*.53)+.019*sin(13.*angle+centre.y*.77)
			var crack := angle*25.+1.4*sin(centre.y*.92+angle*3.)
			var fluting := .022*smoothstep(.35,1.59,absf(centre.y-5.18))
			var spiral := 7.*angle+3.*sin(centre.y*.55)+.7*centre.y
			ridge += fluting*(cos(crack)+2.14*cos(spiral))
			var p := centre+radial*radius*(1.+ridge)
			var n := radial+radial.cross(Y)*(5.*fold*sin(along)+.252*sin(9.*angle-centre.y*.53)-.247*cos(13.*angle+centre.y*.77)+25.*fluting*sin(crack))+Y*(.09+.21*flare)
			n+=radial.cross(Y)*14.*fluting*sin(spiral)
			var index := wood._pos.size()
			if k<SIDES and j<last*STEPS:
				wood._idx.append_array(PackedInt32Array([index,index+1,index+SIDES+1,index+1,index+SIDES+2,index+SIDES+1]))
			wood._v(p,n,Vector2(14.*k/SIDES,length_m*.77),Vector2.ZERO)

# Follow the bole flutes rather than spanning the air with a perfect torus.
func _band_anchor(a: float, h: float) -> Vector3:
	var shift := h-5.
	var centre := Vector3(-1.+.04*shift,h,-.5+.02*shift)
	var ridge := .039*cos(5.*a+.33*h)+.028*cos(9.*a-.53*h)+.019*sin(13.*a+.77*h)
	return centre+Vector3(cos(a),0.,sin(a))*((3.34-.106*shift)*(1.+ridge)+.106)

# Conserve the small sprays for the high canopy. Within reach of the
# camera each flower is a five-petal whorl on a curved, tapering twig.
func _blossom_twigs(pin: Vector3, direction: Vector3, side: Vector3) -> void:
	var previous := pin
	var size := rng.randf_range(.81,1.27)
	for j in 6:
		var t := (j+1)/6.
		var bend := side*(.31*sin(t*4.32+pin.x)+.13*sin(t*9.+pin.z))
		var mid := pin+(direction*t+Y*(.36-1.07*t)*t+bend*t)*size
		wood.paint(BARK,.81,0.,0.,11)
		wood.rod(previous,mid,.085-.012*j,.073-.012*j,6,false)
		var wing := (side*(.69 if j%2==0 else -.69)-Y*(.32+.36*t)).normalized()
		var spur := mid+wing*rng.randf_range(.4,.95)
		wood.rod(mid,spur,.024,.007,5,false)
		for k in 4:
			var delta := .172*(k+1)+.064*sin(k*5.3+pin.x+j*2.31)
			var normal := (Basis(Y,rng.randf()*TAU).z+Y*rng.randf_range(-1.,.54)).normalized()
			var bud := mid.lerp(spur,delta)+normal*.006
			var axis := normal.cross(Y).normalized()
			var radius := rng.randf_range(.063,.124)
			crown.paint(Color("be555f").lerp(Color("ffd1b9"),rng.randf()),.74,0.,0.,6)
			for i in 5:
				_petal(bud,axis.rotated(normal,TAU*i/5.)*radius,normal,.04,.52)
			crown.paint(Color("a45221"),.78,0.,0.,6)
			_petal(bud+normal*.008,axis*(radius*.39),normal,.04,.93)
		previous=mid

func _lower_crown(basket) -> void:
	for j in 6:
		var angle: float = [1.04,-1.16,2.18,-2.59,.24,-.49][j]
		var az := Basis(Y,angle)
		var knee := Vector3(-.45,7.71+.95*sin(4.27*j),-.34)+az.z*5.04
		var end := az.z*(10.8+1.38*cos(j))+Y*(8.14+1.67*sin(j*2.1))+az.x*.89
		if j>=4:
			end.y+=3.1
			knee.y+=2.26
		var base := Vector3(-.77,6.14+j*.41,-.31)
		_arm(base,knee,end,.69)
		var control := knee*2.-(base+end)*.5
		for k in 3:
			var graft := _arm_path(base,control,end,.39+.23*k)
			sacred_air.garlands.pin(graft,az,1.21,4 if photo else 2)
			var elbow := graft+az.z*1.14+az.x*(1.43 if k%2==0 else -1.2)+Y*(.52+.61*sin(k*3.88+j))
			_bough(graft,elbow,.29,.091,az.x*.197+Y*.26*cos(j*1.72+k))
			_blossom_twigs(elbow,az.z*2.31+az.x*sin(k*2.3+j)-Y*.87,az.x)
			sacred_air.garlands.pin(elbow,az,.87,2)
			_blossom_twigs(graft,az.x*1.56+az.z*1.73-Y*1.48,az.z)
		for side: float in [-1.,1.]:
			var fork := end+az.z*2.3+az.x*side*1.88+Y*(.45+.85*sin(j*1.26+side))
			var toe := fork+az.z*2.17+az.x*side*.68+Y*(1.04*cos(j*1.77+side))
			_bough(end,fork,.38,.19,az.z*.271+Y*.337*sin(j+side))
			_bough(fork,toe,.21,.074,az.x*.221*side+Y*.311*cos(j+side))
			_blossom_twigs(toe,az.z*1.87+az.x*side-Y*1.52,az.x)
			_blossom_twigs(fork,az.x*side*2.-Y*.73,az.z)
		var spur := knee+az.x*3.27+Y*(1.26+.91*cos(float(j)))
		_bough(knee,spur,.49,.16,az.z*.41-Y*.25)
		# Thicken the flowering tips below the upper sprays. Preserve the
		# original seed sequence for the hanging lights and ties.
		var saved:=rng.state
		for sign_x:float in [-1.,1.]:
			_blossom_twigs(spur,az.x*sign_x*1.77+az.z*.96-Y*1.32,az.z)
			var twig:=_arm_path(base,control,end,.68+.1*sign_x)
			_blossom_twigs(twig,az.x*sign_x*1.25+az.z*1.15-Y*1.627,az.z)
		rng.state=saved
		_blossom_twigs(spur,az.z*1.96+az.x*.81-Y*.81,az.x)
		sacred_air.garlands.pin(spur,az,1.19,3 if photo else 2)
		sacred_air.garlands.pin(end,az,.97,3 if photo else 2)
		basket.hang(end,knee,spur,az)

# Closed at the base, cupped across the vein, lifted at the outer rim.
func _petal(at: Vector3, ray: Vector3, normal: Vector3, wind: float, span: float) -> void:
	var wing := normal.cross(ray)*span
	var k := crown._pos.size()
	var lift := normal*ray.length()
	for j in 3:
		var t := j*.5
		var wid := .16 if j==0 else (1. if j==1 else .68)
		var spine := at+ray*t+lift*(.27*t*t)
		for side: float in [-1.,0.,1.]:
			var pos := spine+wing*side*wid+lift*(.17*absf(side)*wid)
			if j==2 and side==0.: pos+=ray*.073
			crown._v(pos,normal-ray.normalized()*.48*t-wing.normalized()*side*.49,
				Vector2(side,t),Vector2(wind,0.))
	for i in [0,1,3,4]:
		var v: int = k+i
		crown._idx.append_array(PackedInt32Array([v,v+3,v+1,v+1,v+3,v+4]))

func _flower_spray(p: Vector3, d: Vector3, width: Vector3, c: Color) -> void:
	var seed := p.x*7.+p.z*13.+d.y*3.
	var tile := posmod(roundi(seed),4)
	var axis := d.normalized()
	var bright := .5+.5*cos(seed)
	crown.paint(c,.73,0.,0.,4)
	var k := crown._pos.size()
	var bow := Y*width.length()*(.17+.19*bright)
	for j in 3:
		var f := j*.5
		var edge := width.rotated(axis,(f-.42)*(.84+.38*sin(seed)))*(.78+.22*sin(f*PI))
		var stem := p+d*f+bow*sin(PI*f)
		for s: float in [-1.,1.]:
			crown._v(stem+edge*s,Y+axis*.55+width.normalized()*s*.43,
				Vector2((tile+.5+s*.486)*.25,(2.98-.96*f)*.25),Vector2(f,bright))
		if j<2:
			crown._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
			k+=2
	# Anchor petals to the central rachis. They share the branch's wind weight.
	if tile==0 or (width.length()<.5 and tile==1):
		var at := p+d*.5+bow
		var normal := (axis+Y*(.41+.27*bright)).normalized()
		var initial := width.normalized()*(.066+.047*bright)
		crown.paint(Color("ec8f9c").lerp(Color("fff1df"),bright),.63,0.,0.,6)
		for j in 5:
			_petal(at,initial.rotated(normal,j*TAU/5.+seed)*(1.+.09*sin(seed+4.*j)),normal,.5,.53)
		crown.paint(Color("ebad4b"),.72,0.,0.,6)
		_petal(at+normal*.012,initial*.38,normal,.5,.87)

func _sprays(p: Vector3, size: float) -> void:
	for j in (15 if photo else 7):
		var az := Basis(Y,j*2.4+p.y)
		var span := size*(.64+.5*rng.randf())
		var tip := p+az.z*span+Y*rng.randf_range(-.33,1.05)*size
		wood.paint(Color("594637"),.84,0.,0.,11)
		wood.rod(p,tip,.099,.036,6)
		for k in 8:
			var side := Basis(Y,k*2.39+p.x).z
			var grade := (.52+.44*sin(k*2.8+tip.z))
			var tint := Color("9b5a68").lerp(Color("e4ac9d"),grade)
			var rise := rng.randf_range(-.54,.73)
			_flower_spray(tip,(side+Y*rise)*size*.83,Y.cross(side)*size*.49,tint)
		if j%3==0:
			var tail := tip
			for k in 5:
				var bend := az.z*.18-Y*(.47+.22*sin(k+j))
				wood.rod(tail,tail+bend,.026,.019,4)
				for s in [-1,1]:
					_flower_spray(tail,bend*1.7+az.x*(.37*s),az.z*(.43-.04*k),Color("d18a96"))
				tail += bend

func _blossoms(p: Vector3, size: float) -> void:
	_sprays(p,size)

func _bind_wish(start: int, p: Vector3, end: Vector3) -> void:
	# The whole piece hangs from a single hook. Carry the centre of the
	# plaque as well, so tassels bend only below its last brass bead.
	var hook := Vector2(p.x+128.,p.z+128.)
	var drop := Vector2(p.y,end.y)
	for i in range(start,crown._pos.size()):
		crown._uv2[i]=hook
		crown._uv[i]=drop

func _wish(p: Vector3, az: Basis) -> void:
	var first := crown._pos.size()
	var end := p-Y*rng.randf_range(.85,4.3)
	if photo:
		# Clear the elevated roots below the lowest set of plaques.
		var clearance := 2.68+absf(sin(p.x*3.3+p.z))*.51
		end.y = maxf(clearance,end.y)
		crown.paint(Color("793126"),.86)
		crown.rod(p,end,.012,.012,5)
		crown.paint(Color("995131"),.67)
		crown.bevel(end,Vector3(.244,.41,.034),az,.009)
		crown.paint(Color("a97e46"),.44,.76)
		crown.ring(end+Y*.239,az.z,.048,.008,8,4)
		for s in [-1.,1.]:
			crown.box(end+az.x*.103*s,Vector3(.006,.381,.036),az)
			crown.box(end+Y*.189*s,Vector3(.21,.006,.036),az)
			crown.ring(end+az.z*.019*s,az.z,.066,.009,4,3)
		crown.paint(Color("76151a"),.66)
		crown.ball(end-Y*.25,Vector3(.033,.052,.033),6,4)
		for j in 4:
			var o := az.x*(j-1.5)*.013
			crown.rod(end-Y*.29+o*.52,end-Y*(.49+.044*cos(j))+o*1.56,.006,.003,4)
		_bind_wish(first,p,end)
		return
	crown.paint(Color("b22028"),.58)
	crown.rod(p,end,.022,.022,4)
	crown.paint(Color("e79c4e"),.47,.34,.6)
	crown.box(end,Vector3(.33,.5,.066),az)
	crown.paint(Color("a21922"),.49)
	crown.box(end,Vector3(.265,.43,.083),az)
	crown.paint(Color("ffb93b"),.29,.36,2.4)
	crown.ball(end+Y*.29,Vector3.ONE*.092,7,4)
	for i in 3:
		crown.box(end+Y*(.12-i*.12),Vector3(.094,.051,.093),az)
	for s in [-1,1]:
		var base: Vector3 = end+az.x*.052*s-Y*.25
		for i in 5:
			crown.paint(Color("da1125"),.63,0.,.19,7)
			var t := az*Basis(Z,.09*s+.14*sin(i*.71))
			crown.box(base-t.y*.17,Vector3(.078,.351,.021),t)
			base -= t.y*.34
	_bind_wish(first,p,end)

func _build() -> void:
	rng.seed = 84623
	finish.shader = preload("vow_tree.gdshader")
	finish.set_shader_parameter("grain",preload("materials/mossy_rock_diff_1k.jpg"))
	bark.shader = preload("vow_bark.gdshader")
	bark.set_shader_parameter("grain",finish.get_shader_parameter("grain"))
	finish.set_shader_parameter("photo",true)
	finish.set_shader_parameter("bark",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
	bark.set_shader_parameter("bark",finish.get_shader_parameter("bark"))
	bark.set_shader_parameter("bark_n",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
	finish.set_shader_parameter("sprays",preload("trees/bough_atlas.res"))
	bark.set_shader_parameter("old_bark",preload("res://worlds/brumere/nature/canopy/knotted_pine_bark_diff_2k.jpg"))
	bark.set_shader_parameter("old_bark_n",preload("res://worlds/brumere/nature/canopy/knotted_pine_bark_nor_gl_2k.jpg"))
	for i in 21:
		var az := Basis(Y,i*2.4+.073*cos(i*1.44))
		var q := az.z*rng.randf_range(4.,6.)-Y*.07
		var size := .92+.22*cos(i*4.19)
		q += az.x*.56*cos(i*1.53)+az.z*.49*sin(i*1.71)
		var start := Vector3(-.67,3.88+1.17*sin(i*2.11),-.32)+az.z*1.59
		_bough(start,q,1.56*size,.78*size)
		var toe := q+az.z*rng.randf_range(2.,6.)+az.x*rng.randf_range(-2.,2.)-Y*.35
		_bough(q,toe,.8*size,.16)
		var knee := q+Y*(.32+.18*sin(i*1.83))+az.z*(.96+.48*cos(i))+az.x*.88*sin(i)
		_bough(q,knee,.58*size,.29)
		for s: float in [-1.,1.]:
			var direction := az.z*(1.97+.83*cos(i+1.28*s))+az.x*(.95+.51*sin(1.73*i))*s
			_bough(knee,knee+direction-Y*.69,.32*size,.05)
	var trunk_nodes := [Vector3(0,-1,0),Vector3(-1,5,-.5),Vector3(.2,10,0),
		Vector3(2,14,1),Vector3(.3,19,0),Vector3(-2,23,-.3),Vector3(-3,28,0)]
	_bole(trunk_nodes)
	for i in 18:
		var az := Basis(Y,i*2.4)
		var h := 2+i%4
		var start: Vector3 = trunk_nodes[h]
		var span := rng.randf_range(12.,20.)-(h-2)*1.81
		var elbow := start+Y*rng.randf_range(2.2,5.)+az.z*span*.45
		var end := elbow+Y*rng.randf_range(-.72,2.5)+az.z*span*.48+az.x*rng.randf_range(-1.9,1.9)
		if photo:
			_arm(start,elbow,end)
		else:
			_bough(start,elbow,1.43,.91)
			_bough(elbow,end,.96,.49)
		for s in [-1,1]:
			var tip: Vector3 = end + az.x*rng.randf_range(1.6,4.2)*s+Y*rng.randf_range(.65,3.)
			_bough(end,tip,.52,.18)
			_blossoms(tip,rng.randf_range(1.7,3.1))
			_wish(end.lerp(tip,.52),az)
		_wish(_arm_path(start,elbow*2.-(start+end)*.5,end,.655) if photo else elbow.lerp(end,.31),az)
	_blossoms(trunk_nodes.back(),3.5)
	var basket := Offerings.new()
	_lower_crown(basket)
	offerings = basket.dress(self)
	basket.bind_material(votive)
	offerings.surface_set_material(0,votive)
	sources=basket.sources
	posts=basket.posts
	footing=ConcavePolygonShape3D.new()
	footing.backface_collision=true
	footing.set_faces(foot_faces)
	foot_faces.clear()
	# The petal shader wraps falling blossoms above the clearing. Ground litter
	# remains stationary to preserve the sense of scale from eye level.
	for i in (2590 if photo else 1420):
		var turn := Basis(Y,rng.randf()*TAU)
		var root := turn.z*rng.randf_range(4.,31.)
		if i>=1420: root=turn.z*rng.randf_range(6.,13.)
		var falling := i<428
		if not falling: root.y = rng.randf_range(.012,.046)
		var r := rng.randf_range(.064,.168)
		if photo and not falling: r*=.75
		crown.paint(LEAF[1+i%3],.76,rng.randf() if falling else 0.,.25 if falling else .05,20 if falling else (9 if photo else 0))
		if photo:
			var up := (turn*Basis(Z,i*.7 if falling else 0.)).y
			_petal(root-turn.z*r*.26,turn.z*r*.7,up,0.,.47)
		else:
			crown.ball(root,Vector3(r,.018,r*.61),4,2,turn*Basis(Z,i*.7 if falling else 0.))
	trunk = wood.mesh()
	foliage = crown.mesh()
	trunk.surface_set_material(0,bark)
	foliage.surface_set_material(0,finish)
	wood = null
	crown = null

func place(group: Node3D, realistic := false) -> void:
	photo = realistic
	if not trunk: _build()
	for mesh in [trunk,foliage,offerings]:
		if mesh==null: continue
		var draw := MeshInstance3D.new()
		draw.mesh = mesh
		draw.visibility_range_end = 282. if mesh==offerings else 1060.
		draw.extra_cull_margin = 1. if mesh==offerings else 0.
		group.add_child(draw)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.height = 23.
	shape.shape.radius = 3.65
	shape.position.y = 11.
	body.add_child(shape)
	group.add_child(body)
	var roots := CollisionShape3D.new()
	roots.shape=footing
	body.add_child(roots)
	for head in posts:
		for foot in [true,false]:
			var post := CollisionShape3D.new()
			var solid := BoxShape3D.new()
			solid.size=Vector3(.68,.55,.68) if foot else Vector3(.32,head.y,.32)
			post.position=Vector3(head.x,.275 if foot else head.y*.5,head.z)
			post.shape=solid
			body.add_child(post)
	for i in 6:
		var light := OmniLight3D.new()
		light.position=sources[i]
		light.light_color=Color("ffac65")
		light.omni_range=5.9
		light.distance_fade_enabled = true
		light.distance_fade_begin = 96.
		group.add_child(light)
		lamps.append(weakref(light))
	sacred_air.grove(group,photo)
	set_period(period)
