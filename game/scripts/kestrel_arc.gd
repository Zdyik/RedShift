extends RefCounted
## A flexible spar carries articulated nacre scales. The same lengths form
## one quarter of the canted induction collar or one half of a flight foil.
const N := 40
const JET := 30
const ROOT := Vector3(16.45,5.45,13.5)
const RISE := 10.35
const CANT := 6.5
const SECTION := 24
var skeleton: Skeleton3D
var skin: MeshInstance3D
var sign_y: float
var frames: Array[Transform3D] = []
var lengths := PackedFloat32Array()
var last_fold := -1.0
var jet: Node3D
var socket: Node3D

static func point(i: int) -> Vector3:
	var theta := PI * .5 * i / N
	return Vector3((ROOT.x-.045)*(cos(theta)-1), RISE*sin(theta), CANT*sin(theta))

static func thickness(t: float) -> float:
	return .238 - .079*t

static func surface() -> ArrayMesh:
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	for i in N+1:
		var t := float(i)/N
		var width := 2.48*pow(1.0-t,1.45)+.84
		var h := thickness(t)
		for j in SECTION+1:
			var a := TAU*j/SECTION
			positions.append(Vector3(0,h*sin(a),-width*cos(a)))
			normals.append(Vector3(0,sin(a)/h,-cos(a)/width).normalized())
			uv.append(Vector2(t,float(j)/SECTION))
			bones.append_array(PackedInt32Array([i,0,0,0]))
			weights.append_array(PackedFloat32Array([1,0,0,0]))
			if i < N and j < SECTION:
				var k := i*(SECTION+1)+j
				var n := k + SECTION + 1
				indices.append_array(PackedInt32Array([k,n,k+1,n,n+1,k+1]))
	for j in range(1,SECTION-1):
		var e := N*(SECTION+1)
		indices.append_array(PackedInt32Array([0,j,j+1,e,e+j+1,e+j]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _init(parent: Node3D, upper: float, mesh: Mesh, material: ShaderMaterial):
	sign_y = upper
	skeleton = Skeleton3D.new()
	skeleton.name = "Dorsal" if upper > 0 else "Ventral"
	parent.add_child(skeleton)
	var bind := Skin.new()
	for i in N+1:
		skeleton.add_bone("Arc%d" % i)
		bind.add_bind(i,Transform3D.IDENTITY)
		frames.append(Transform3D.IDENTITY)
		if i < N: lengths.append(point(i).distance_to(point(i+1)))
	skin = Kit.mi(skeleton,mesh,material)
	skin.skin = bind
	skin.skeleton = NodePath("..")
	skin.custom_aabb = AABB(Vector3(-19,-26,-12),Vector3(44,52,39))
	socket = Node3D.new()
	skeleton.add_child(socket)
	var d := Vector3.UP * upper
	Kit.mi(socket,Geo.cyl(.387,.19,32),Mats.get_m("gunmetal"),d*.145)
	Kit.mi(socket,Geo.cyl(.31,.08,32),Mats.get_m("black_metal"),d*.206)
	jet = Kit.engine(socket,d*.26,.215,Color(.55,.83,1.0),4.2,d,2.0,true)
	jet.add_to_group("roll_jet")
	(jet.get_meta("light") as OmniLight3D).light_cull_mask = 0xFFFFF & ~4
	jet.visible = false

func pose(fold: float):
	if last_fold == fold: return
	last_fold = fold
	var p := Vector3.ZERO
	for i in N+1:
		var t := float(i)/N
		var delta := point(mini(N,i+1)) - point(mini(N-1,i))
		delta.y *= sign_y
		delta.z *= sign_y
		# Leading joints lift first. Integrate the tangent, never lerp the
		# vertices through the hull or shorten a spar to hit the end stop.
		var travel := lerpf(fold, smoothstep(.06*t, .93+.07*t, fold), .34)
		var pitch := lerpf(0.0, atan2(delta.y,delta.x),travel)
		var yaw := lerpf(deg_to_rad(14.0 + 54.0*pow(t,1.42)),asin(delta.normalized().z),travel)
		var tangent := Vector3(cos(pitch)*cos(yaw),sin(pitch)*cos(yaw),sin(yaw))
		var normal := Vector3(-sin(pitch),cos(pitch),0)
		var frame := Basis(tangent,normal,tangent.cross(normal))
		var pos := p + Vector3.UP * sign_y * (.254-.043*t) * (1.0-fold)
		frames[i] = Transform3D(frame,pos)
		skeleton.set_bone_pose(i,frames[i])
		if i < N: p += tangent * lengths[i]
	socket.transform = frames[JET]
	skin.set_instance_shader_parameter("fold",fold)
