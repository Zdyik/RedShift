extends RefCounted
## Replace the last 30 cm of a nearby pavement with cast edging. Set-back,
## corner breakage and bedding height vary without altering the walk plane.
const Plan = preload("res://scripts/vesper/plan.gd")
const F = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const WIDTH := .3
const COUNT := 8
const PROFILE := 11
var rail := _precast()
var concrete := ShaderMaterial.new()

func _init() -> void:
	concrete.shader = preload("res://shaders/vesper/kerb.gdshader")
	concrete.set_shader_parameter("aggregate",preload("res://assets/vesper/wear/concrete_layers_02_diff_2k.jpg"))
	concrete.set_shader_parameter("pore_visibility",preload("res://assets/vesper/wear/concrete_layers_02_ao_2k.jpg"))
	concrete.set_shader_parameter("surface",preload("res://assets/vesper/wear/concrete_layers_02_nor_gl_2k.jpg"))
	concrete.set_shader_parameter("powder",preload("res://assets/vesper/wear/concrete_layers_02_rough_2k.jpg"))
	concrete.set_shader_parameter("old_line",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	concrete.set_shader_parameter("gravel",preload("res://assets/surfaces/worn_asphalt_diff_1k.jpg"))
	concrete.set_shader_parameter("gravel_n",preload("res://assets/surfaces/worn_asphalt_nor_gl_1k.jpg"))

func build(root: Node3D, cell: Vector2i) -> void:
	var spans := []
	var seeds := []
	var edge := Plan.MID-8.
	var plaza := 1. if Plan.square(cell) else 0.
	var pieces := int(2.*edge/COUNT)
	for side in 4:
		# Two runs are shorter so adjacent caps meet without coplanar tops.
		var length_scale := 1.-(WIDTH+.004)/edge if side%2 else 1.
		var basis := Basis(Y,side*PI*.5).scaled_local(Vector3(length_scale,1.,1.))
		for i in pieces:
			var seed := hash(Vector3i(cell.x,cell.y,side*pieces+i))
			var origin := Plan.CENTRE+basis*Vector3((i+.5)*COUNT-edge,0,edge)
			spans.append(Transform3D(basis,origin))
			seeds.append(Color(float(seed&255)/255.,float((seed>>8)&255)/255.,float((seed>>16)&255)/255.,plaza))
	F.many(root,"Precast",rail,concrete,spans,seeds,59.,false,0.,44.)

func _precast() -> ArrayMesh:
	var f := F.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40312
	for i in COUNT:
		var x := float(i)-COUNT*.5
		var crack := rng.randf_range(.18,.82)
		var depth := rng.randf_range(.015,.049) if i%3 else .003
		var offset := rng.randf_range(-.004,.004)
		var height := rng.randf_range(.122,.13)
		var slope := rng.randf_range(-.002,.002)
		var start := f._pos.size()
		# Wider losses at the traffic face, intact bed on the sheltered side.
		var samples := [.004,.013,.035,crack-.12,crack-.072,crack-.037,crack-.008,crack+.012,
				crack+.024,crack+.042,crack+.091,crack+.126,.968,.988,.996]
		for j in samples.size():
			var t:float=samples[j]
			var nick:float=depth*[.21,.16,0.,0.,.4,.27,.64,.78,1.,.42,.18,0.,.03,.12,.14][j]
			var corner := .007 if j==0 or j==samples.size()-1 else .0
			var h := height+slope*t-corner+rng.randf_range(-.0009,.0009)
			var z := offset-rng.randf_range(.0,.002)-.14*nick-.68*corner
			var r := rng.randf_range(.011,.018)+.83*nick
			var vertices := [Vector2(-WIDTH-.002,.063),Vector2(-WIDTH-.002,h),Vector2(-.191,h-.0014),
					Vector2(-.083,h),Vector2(z-r,h+.001),Vector2(z-r*.57,h-r*.071),
					Vector2(z-r*.278,h-r*.276),Vector2(z-r*.074,h-r*.606),
					Vector2(z,h-r),Vector2(z+.001,.031),Vector2(z,-.012)]
			var normals := [-Z,Y,Y,Y,Y,Y+.353*Z,Y+Z,.38*Y+Z,Z,Z,Z]
			for k in PROFILE:
				var p:Vector2=vertices[k]
				var broken := clampf(nick*29.,0.,1.) if k>=4 and k<=8 else .0
				f.paint(Color(t,float(i%2),broken,float(i)/COUNT))
				f._v(Vector3(x+t,p.y,p.x),normals[k],Vector2(x+t,p.x+.125-p.y),Vector2.ZERO)
				if j==0 or k==0: continue
				var a := f._pos.size()-PROFILE-2
				f._idx.append_array([a,a+PROFILE,a+1,a+1,a+PROFILE,a+PROFILE+1])
		# Let a missing chip deflect the highlight lengthwise too.
		for j in range(1,samples.size()-1):
			for k in range(3,9):
				var a := start+PROFILE*j+k
				var run := f._pos[a+PROFILE]-f._pos[a-PROFILE]
				var normal := f._nor[a]
				normal.x=clampf(-normal.dot(run)/run.x,-.91,.91)
				f._nor[a]=normal.normalized()
		# Both end faces need distinct normals and UV charts. Reusing the
		# top normals lit the bedding seam like an upward-facing surface.
		for s:float in [-1.,1.]:
			var base := f._pos.size()
			var src := start if s<0. else start+PROFILE*(samples.size()-1)
			for j in PROFILE:
				var v := f._pos[src+j]
				f.paint(f._col[src+j])
				f._v(v,Vector3.RIGHT*s,Vector2(v.z,.125-v.y),Vector2.ZERO)
			for j in range(1,PROFILE-1):
				f._idx.append_array([base,base+j,base+j+1] if s<0. else [base,base+j+1,base+j])
	return Batch.near_mesh(f)
