extends RefCounted
## A single hand-shaped trunk with seeded limbs, pendant flowers and wish plaques.
const Forge = preload("res://scripts/relay_forge.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const BARK := Color("54312d")
const LEAF := [Color("ad4570"),Color("e584a2"),Color("fdafb8"),Color("ffd8ca")]
var rng := RandomNumberGenerator.new()
var wood := Forge.new()
var crown := Forge.new()
var finish := ShaderMaterial.new()
var trunk: ArrayMesh
var foliage: ArrayMesh
var photo := false

func _bough(a: Vector3, b: Vector3, bottom: float, top: float) -> void:
	wood.paint(BARK.lightened(rng.randf_range(-.1,.15)),.79,0.,0.,11)
	if photo:
		var axis := (b-a).normalized()
		var across := axis.cross(Vector3.RIGHT if absf(axis.y)>.86 else Y).normalized()
		var side := axis.cross(across)
		var sides := 32 if bottom>.6 else (16 if bottom>.25 else 9)
		var phase := a.x*1.73+b.z*.62
		var arc := across*cos(phase)+side*.51
		var rings := 17 if bottom>.6 else 7
		var is_root := b.y<.6
		for j in rings+1:
			var t := float(j)/rings
			var radius := lerpf(bottom,top,t)
			var p := a.lerp(b,t)+arc*(.23*radius*sin(t*PI))
			if is_root:
				# The upper face of a root heaves up and out, while its toe
				# twists down into the soil. Keep the joints in place.
				p += (Y*.18+across*.31*sin(phase+t*3.))*sin(t*PI)*bottom
			for k in sides+1:
				var angle := TAU*k/sides
				var n := across*cos(angle)+side*sin(angle)
				var flute := .11*cos(angle*5.+t*2.43+phase)+.055*cos(angle*9.-t+phase)
				if bottom>.6: flute += .033*cos(angle*7.+3.1*t+sin(phase*4.))
				var v := p+n*radius*(1.+flute+.13*cos(t*TAU))
				var tangent := side*cos(angle)-across*sin(angle)
				var furrow := .55*sin(angle*5.+t*2.43+phase)+.495*sin(angle*9.-t+phase)
				if bottom>.6: furrow += .231*sin(angle*7.+3.1*t+sin(phase*4.))
				n += tangent*furrow*.72+axis*((bottom-top)/a.distance_to(b))
				var index := wood._pos.size()
				if k<sides and j<rings:
					wood._idx.append_array(PackedInt32Array([index,index+sides+1,index+1,index+1,index+sides+1,index+sides+2]))
				wood._v(v,n,Vector2(float(k)/sides*maxf(1.,roundf(bottom*4.4)),t*a.distance_to(b)*.57),Vector2.ZERO)
		# Cover the open ends at crooked unions, where local section planes diverge.
		if top>.14: wood.ball(b,Vector3.ONE*top*1.10,14 if top>1. else 7,8 if top>1. else 4)
		return
	wood.rod(a,b,bottom,top,9)
	wood.ball(b,Vector3.ONE*top,9,6)

# Parallel-transport a single section along each main arm. This keeps the
# cambium and grain continuous even where the branch bends sharply skyward.
func _arm(a: Vector3, b: Vector3, c: Vector3) -> void:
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
		var path := a.lerp(control,t).lerp(control.lerp(c,t),t)
		var tangent := (control-a).lerp(c-control,t).normalized()
		wing = Quaternion(axis,tangent)*wing
		axis=tangent
		var side:= axis.cross(wing)
		distance+=path.distance_to(last)
		last=path
		wood.paint(tint.lerp(end_tint,t),.81,0.,0.,11)
		var radius := lerpf(1.48,.48,t)+.081*cos(t*TAU*2.)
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
	wood.ball(c,Vector3.ONE*.57,13,8)

# The ceremonial bands fit a continuous trunk. Its rings share vertices,
# including the elbow behind the bands, so no sky shows through the joints.
func _bole(nodes: Array) -> void:
	const SIDES := 88
	const STEPS := 13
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
		var radius := (3.88-.54*(i+f)+.44*flare)*(1.-smoothstep(26.85,28.,centre.y))
		for k in SIDES+1:
			var angle := TAU*k/SIDES
			var radial := Vector3(cos(angle),0.,sin(angle))
			var along := angle*5.+centre.y*.33
			var fold := .039+.062*flare
			var ridge := fold*cos(along)+.028*cos(9.*angle-centre.y*.53)+.019*sin(13.*angle+centre.y*.77)
			var crack := angle*25.+1.4*sin(centre.y*.92+angle*3.)
			var fluting := .012*smoothstep(.28,1.75,absf(centre.y-5.1))
			ridge += fluting*cos(crack)
			var p := centre+radial*radius*(1.+ridge)
			var n := radial+radial.cross(Y)*(5.*fold*sin(along)+.252*sin(9.*angle-centre.y*.53)-.247*cos(13.*angle+centre.y*.77)+25.*fluting*sin(crack))+Y*(.09+.21*flare)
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

func _bands() -> void:
	var profile := [Vector2(-.123,-.14),Vector2(-.123,.032),Vector2(-.096,.054),
		Vector2(-.073,.021),Vector2(.073,.021),Vector2(.096,.054),Vector2(.123,.032),Vector2(.123,-.14)]
	for j in 3:
		wood.paint(Color("a87746"),.46,.72,0.,14)
		for k in 109:
			var a := TAU*k/108.
			var ray := Vector3(cos(a),0.,sin(a))
			var height := 4.79+.31*j+.021*sin(a*4.+j)
			for r in profile.size():
				var section: Vector2 = profile[r]
				var p := _band_anchor(a,height+section.x)+ray*section.y
				var v := wood._pos.size()
				if r<7 and k<108:
					wood._idx.append_array(PackedInt32Array([v,v+8,v+1,v+1,v+8,v+9]))
				wood._v(p,ray+Y*(section.x*4.),Vector2(a*3.4,section.x),Vector2.ZERO)
		wood.paint(Color("af8553"),.39,.71,0.,14)
		for k in 27:
			var a := k*TAU/27.
			var height := 4.79+.31*j+.021*sin(a*4.+j)
			wood.ball(_band_anchor(a,height),Vector3.ONE*.068,8,5)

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
	for j in 15:
		var az := Basis(Y,j*2.4+p.y)
		var span := size*(.64+.5*rng.randf())
		var tip := p+az.z*span+Y*rng.randf_range(-.33,1.05)*size
		wood.paint(Color("594637"),.84,0.,0.,11)
		wood.rod(p,tip,.099,.036,6)
		for k in 10:
			var side := Basis(Y,k*2.39+p.x).z
			var grade := (.52+.44*sin(k*2.8+tip.z))
			var tint := Color("9d6a72").lerp(Color("eed2c6"),grade)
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
	if photo:
		_sprays(p,size)
		return
	for j in 11:
		var az := Basis(Y,rng.randf()*TAU)
		var q := p+(az.z*rng.randf_range(.12,1.3)+Y*rng.randf_range(.0,.62))*size
		var tier := clampi(int((q.y-p.y)/size*5.8),0,3)
		crown.paint(LEAF[tier],.82,0.,.08,4)
		crown.ball(q,Vector3(.95,.39,.84)*rng.randf_range(.67,1.37)*size,6,4,az*Basis(Z,.16))
		for k in 6:
			var offset := Basis(Y,k*TAU/6.)
			var edge := q+(offset.z*.76+Y*rng.randf_range(-.22,.35))*size
			crown.paint(LEAF[mini(3,tier+1)],.7,0.,.12,4)
			crown.ball(edge,Vector3(.34,.16,.21)*size,5,3,offset*Basis(Vector3.RIGHT,-.64))
	for i in 4:
		var root := p + Basis(Y,rng.randf()*TAU).z*size*1.33
		var length := rng.randf_range(1.45,5.2)
		for k in 7:
			var h := float(k)/7.
			var q := root-Y*length*h + Vector3(.27*sin(h*4.),0,.12*cos(i))
			crown.paint(LEAF[mini(3,(k+1)/2)],.76,0.,.15+h*.32,5)
			crown.ball(q,Vector3(.35,length*.14,.34)*(1.-h*.65),5,3)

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
		crown.ring(end+Y*.239,az.z,.048,.008,12,5)
		for s in [-1.,1.]:
			crown.box(end+az.x*.103*s,Vector3(.006,.381,.036),az)
			crown.box(end+Y*.189*s,Vector3(.21,.006,.036),az)
			for k in 3:
				var q: Vector3 = end+Y*(.107-.116*k)+az.z*.019*s
				crown.ring(q,az.z,.043,.005,4,3)
				crown.box(q,Vector3(.013,.078,.007),az*Basis(Z,.63))
		crown.paint(Color("76151a"),.66)
		for i in 3:
			crown.ball(end-Y*(.218+.033*i),Vector3(.023,.023,.023),7,4)
		for j in 7:
			var o := az.x*(j-3)*.008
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
	if photo:
		finish.set_shader_parameter("photo",true)
		finish.set_shader_parameter("bark",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
		finish.set_shader_parameter("bark_n",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
		finish.set_shader_parameter("sprays",preload("trees/bough_atlas.res"))
		finish.set_shader_parameter("old_bark",preload("res://worlds/brumere/nature/canopy/knotted_pine_bark_diff_2k.jpg"))
		finish.set_shader_parameter("old_bark_n",preload("res://worlds/brumere/nature/canopy/knotted_pine_bark_nor_gl_2k.jpg"))
	for i in 21:
		var az := Basis(Y,i*2.4+(.073*cos(i*1.44) if photo else 0.))
		var q := az.z*rng.randf_range(4.,6.)-Y*.07
		if photo:
			var size := .92+.22*cos(i*4.19)
			q += az.x*.56*cos(i*1.53)+az.z*.49*sin(i*1.71)
			var start := Vector3(-.67,3.72+.97*sin(i*2.11),-.32)+az.z*1.29
			_bough(start,q,1.56*size,.78*size)
			var toe := q+az.z*rng.randf_range(2.,6.)+az.x*rng.randf_range(-2.,2.)-Y*.35
			_bough(q,toe,.8*size,.16)
			var knee := q+Y*(.32+.18*sin(i*1.83))+az.z*(.96+.48*cos(i))+az.x*.88*sin(i)
			_bough(q,knee,.58*size,.29)
			for s: float in [-1.,1.]:
				var direction := az.z*(1.97+.83*cos(i+1.28*s))+az.x*(.95+.51*sin(1.73*i))*s
				_bough(knee,knee+direction-Y*.69,.32*size,.05)
		else:
			_bough(az.z*1.9+Y*4.,q,1.51,.78)
			_bough(q,q+az.z*rng.randf_range(2.,6.)+az.x*rng.randf_range(-2.,2.)-Y*.35,.8,.16)
	var trunk_nodes := [Vector3(0,-1,0),Vector3(-1,5,-.5),Vector3(.2,10,0),
		Vector3(2,14,1),Vector3(.3,19,0),Vector3(-2,23,-.3),Vector3(-3,28,0)]
	if photo:
		_bole(trunk_nodes)
	else:
		for i in 6:
			_bough(trunk_nodes[i],trunk_nodes[i+1],3.9-.52*i,3.3-.51*i)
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
		_wish(elbow.lerp(end,.31),az)
	_blossoms(trunk_nodes.back(),3.5)
	if photo:
		_bands()
		for i in 27:
			var az := Basis(Y,i*TAU/27.)
			var hook := _band_anchor(PI*.5-i*TAU/27.,4.78)
			wood.paint(Color("815934"),.52,.62,0.,14)
			wood.rod(hook-az.z*.23,hook+az.z*.89,.046,.033,7)
			_wish(hook+az.z*.89,az)
	else:
		wood.paint(Color("ce943f"),.39,.72,.73)
		for i in 4: wood.ring(Vector3(-.8,4.76+i*.29,-.42),Y,3.72,.061,42,5)
	# The petal shader wraps falling blossoms above the clearing. Ground litter
	# remains stationary to preserve the sense of scale from eye level.
	for i in 1420:
		var turn := Basis(Y,rng.randf()*TAU)
		var root := turn.z*rng.randf_range(4.,31.)
		var falling := i<428
		if not falling: root.y = rng.randf_range(.012,.046)
		var r := rng.randf_range(.064,.168)
		crown.paint(LEAF[1+i%3],.76,rng.randf() if falling else 0.,.25 if falling else .05,20 if falling else (9 if photo else 0))
		if photo:
			var up := (turn*Basis(Z,i*.7 if falling else 0.)).y
			_petal(root-turn.z*r*.26,turn.z*r*.7,up,0.,.47)
		else:
			crown.ball(root,Vector3(r,.018,r*.61),4,2,turn*Basis(Z,i*.7 if falling else 0.))
	trunk = wood.mesh()
	foliage = crown.mesh()
	for mesh in [trunk,foliage]: mesh.surface_set_material(0,finish)
	wood = null
	crown = null

func place(group: Node3D, realistic := false) -> void:
	photo = realistic
	if not trunk: _build()
	for mesh in [trunk,foliage]:
		var draw := MeshInstance3D.new()
		draw.mesh = mesh
		draw.visibility_range_end = 1060.
		group.add_child(draw)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.height = 23.
	shape.shape.radius = 3.65
	shape.position.y = 11.
	body.add_child(shape)
	group.add_child(body)
	for i in 6:
		var light := OmniLight3D.new()
		light.position = Basis(Y,TAU*i/6.).z*6.+Y*6.
		light.light_color = Color("ff885e")
		light.light_energy = .52 if photo else 3.7
		light.omni_range = 12.
		light.distance_fade_enabled = true
		light.distance_fade_begin = 96.
		group.add_child(light)
