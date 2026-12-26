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

func _bough(a: Vector3, b: Vector3, bottom: float, top: float) -> void:
	wood.paint(BARK.lightened(rng.randf_range(-.1,.15)),.79,0.,0.,11)
	wood.rod(a,b,bottom,top,9)
	wood.ball(b,Vector3.ONE*top,9,6)

func _blossoms(p: Vector3, size: float) -> void:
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
	for i in 21:
		var az := Basis(Y,i*2.4)
		var q := az.z*rng.randf_range(4.,6.)-Y*.07
		_bough(az.z*1.9+Y*4.,q,1.51,.78)
		_bough(q,q+az.z*rng.randf_range(2.,6.)+az.x*rng.randf_range(-2.,2.)-Y*.35,.8,.16)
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
	for i in 4: wood.ring(Vector3(-.8,4.76+i*.29,-.42),Y,3.72,.061,42,5)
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

func place(group: Node3D) -> void:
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
		light.light_energy = 3.7
		light.omni_range = 12.
		light.distance_fade_enabled = true
		light.distance_fade_begin = 96.
		group.add_child(light)
