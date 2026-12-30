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
const PROFILE := 6
var rail := _precast()
var concrete := ShaderMaterial.new()

func _init() -> void:
	concrete.shader = preload("res://shaders/vesper/kerb.gdshader")
	concrete.set_shader_parameter("aggregate",preload("res://assets/vesper/wear/concrete_layers_02_diff_2k.jpg"))
	concrete.set_shader_parameter("pore_visibility",preload("res://assets/vesper/wear/concrete_layers_02_ao_2k.jpg"))
	concrete.set_shader_parameter("surface",preload("res://assets/vesper/wear/concrete_layers_02_nor_gl_2k.jpg"))
	concrete.set_shader_parameter("powder",preload("res://assets/vesper/wear/concrete_layers_02_rough_2k.jpg"))
	concrete.set_shader_parameter("old_line",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))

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
		var samples := [.004,.013,crack-.12,crack-.072,crack-.037,crack+.024,crack+.091,crack+.126,.988,.996]
		for j in samples.size():
			var t: float = samples[j]
			var nick: float = depth*[0.,0.,0.,.57,.43,1.,.18,0.,0.,0.][j]
			var corner := .009 if j==0 or j==samples.size()-1 else .0
			var h := height+slope*t-corner
			var z := offset-rng.randf_range(.0,.002)
			var r := rng.randf_range(.01,.019)
			var vertices := [Vector2(-WIDTH-.002,.063),Vector2(-WIDTH-.002,h),
					Vector2(z-r-nick,h+.001),Vector2(z-.005-nick*.53,h-.006-nick*.43),
					Vector2(z,h-r-nick),Vector2(z,-.012)]
			var normals := [-Z,Y,Y,(Y+Z).normalized(),Z,Z]
			for k in PROFILE:
				var p: Vector2 = vertices[k]
				var broken := clampf(nick*29.,0.,1.) if k in [2,3,4] else .0
				f.paint(Color(t,float(i%2),broken,float(i)/COUNT))
				f._v(Vector3(x+t,p.y,p.x),normals[k],Vector2(x+t,p.x+.125-p.y),Vector2.ZERO)
				if j==0 or k==0: continue
				var a := f._pos.size()-PROFILE-2
				f._idx.append_array([a,a+PROFILE,a+1,a+1,a+PROFILE,a+PROFILE+1])
		for sign_x in [-1,1]:
			var base := start if sign_x<0 else f._pos.size()-PROFILE
			for j in range(1,PROFILE-1):
				f._idx.append_array([base,base+j,base+j+1] if sign_x<0 else [base,base+j+1,base+j])
	return Batch.near_mesh(f)
