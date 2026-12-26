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
		var sides := 22 if bottom>2. else (13 if bottom>.6 else 7)
		var phase := a.x*1.73+b.z*.62
		var arc := across*cos(phase)+side*.51
		for j in 6:
			var t := j*.2
			var radius := lerpf(bottom,top,t)
			var p := a.lerp(b,t)+arc*(.23*radius*sin(t*PI))
			for k in sides+1:
				var angle := TAU*k/sides
				var n := across*cos(angle)+side*sin(angle)
				var flute := .11*cos(angle*5.+t*2.43+phase)+.055*cos(angle*9.-t+phase)
				var v := p+n*radius*(1.+flute+.13*cos(t*TAU))
				var index := wood._pos.size()
				if k<sides and j<5:
					wood._idx.append_array(PackedInt32Array([index,index+sides+1,index+1,index+1,index+sides+1,index+sides+2]))
				wood._v(v,n,Vector2(float(k)/sides*maxf(1.,roundf(bottom*4.4)),t*a.distance_to(b)*.57),Vector2.ZERO)
		# Cover the open ends at crooked unions, where local section planes diverge.
		if top>.14: wood.ball(b,Vector3.ONE*top*1.10,14 if top>1. else 7,8 if top>1. else 4)
		return
	wood.rod(a,b,bottom,top,9)
	wood.ball(b,Vector3.ONE*top,9,6)

func _flower_spray(p: Vector3, d: Vector3, width: Vector3, c: Color) -> void:
	crown.paint(c,.73,0.,0.,4)
	var k := crown._pos.size()
	for j in 3:
		var f := j*.5
		for s: float in [-1.,1.]:
			var pos := p+d*f+width.rotated(d.normalized(),f*.57)*s+Y*width.length()*.29*sin(PI*f)
			crown._v(pos,Y+d.normalized()*.47+width.normalized()*s*.26,
					Vector2((2.5+s*.493)*.25,(.994-.988*f)*.5),Vector2.ZERO)
		if j<2:
			crown._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
			k+=2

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

func _wish(p: Vector3, az: Basis) -> void:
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

func _build() -> void:
	rng.seed = 84623
	finish.shader = preload("vow_tree.gdshader")
	finish.set_shader_parameter("grain",preload("materials/mossy_rock_diff_1k.jpg"))
	if photo:
		finish.set_shader_parameter("photo",true)
		finish.set_shader_parameter("bark",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
		finish.set_shader_parameter("bark_n",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
		finish.set_shader_parameter("sprays",preload("flora_sprays.gd").new().build(true))
	for i in 21:
		var az := Basis(Y,i*2.4)
		var q := az.z*rng.randf_range(4.,6.)-Y*.07
		_bough(az.z*1.9+Y*4.,q,1.51,.78)
		_bough(q,q+az.z*rng.randf_range(2.,6.)+az.x*rng.randf_range(-2.,2.)-Y*.35,.8,.16)
		if photo:
			var knee := q+Y*.44+az.z*1.43+az.x*.58
			_bough(q,knee,.57,.29)
			for s in [-1.,1.]:
				_bough(knee,knee+az.z*(2.3+.87*cos(i))+az.x*1.3*s-Y*.66,.32,.06)
	var trunk_nodes := [Vector3(0,-1,0),Vector3(-1,5,-.5),Vector3(.2,10,0),
		Vector3(2,14,1),Vector3(.3,19,0),Vector3(-2,23,-.3),Vector3(-3,28,0)]
	for i in 6:
		_bough(trunk_nodes[i],trunk_nodes[i+1],3.9-.52*i,3.3-.51*i)
	for i in 18:
		var az := Basis(Y,i*2.4)
		var h := 2+i%4
		var start: Vector3 = trunk_nodes[h]
		var span := rng.randf_range(12.,20.)-(h-2)*1.81
		var elbow := start+Y*rng.randf_range(2.2,5.)+az.z*span*.45
		var end := elbow+Y*rng.randf_range(-.72,2.5)+az.z*span*.48+az.x*rng.randf_range(-1.9,1.9)
		_bough(start,elbow,1.43,.91)
		_bough(elbow,end,.96,.49)
		for s in [-1,1]:
			var tip: Vector3 = end + az.x*rng.randf_range(1.6,4.2)*s+Y*rng.randf_range(.65,3.)
			_bough(end,tip,.52,.18)
			_blossoms(tip,rng.randf_range(1.7,3.1))
			_wish(end.lerp(tip,.52),az)
		_wish(elbow.lerp(end,.31),az)
	_blossoms(trunk_nodes.back(),3.5)
	wood.paint(Color("ce943f"),.39,.72,.73)
	for i in 4: wood.ring(Vector3(-.8,4.76+i*.29,-.42),Y,3.96 if photo else 3.72,.061,42,5)
	if photo:
		for i in 27:
			var az := Basis(Y,i*TAU/27.)
			var hook := Vector3(-.8,4.76,-.42)+az.z*3.96
			wood.paint(Color("815934"),.52,.62)
			wood.rod(hook-az.z*1.12,hook+az.z*.79,.046,.033,7)
			_wish(hook+az.z*.79,az)
	# The petal shader wraps falling blossoms above the clearing. Ground litter
	# remains stationary to preserve the sense of scale from eye level.
	for i in 1420:
		var turn := Basis(Y,rng.randf()*TAU)
		var root := turn.z*rng.randf_range(4.,31.)
		var falling := i<428
		if not falling: root.y = rng.randf_range(.012,.046)
		var r := rng.randf_range(.064,.168)
		crown.paint(LEAF[1+i%3],.76,rng.randf() if falling else 0.,.25 if falling else .05,20 if falling else 0)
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
