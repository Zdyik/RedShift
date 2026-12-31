extends RefCounted
## Old Brass and the dockyards project a firebird, with a separately curved
## vane for each primary, covert, streamer and plume. Local forward is -Z.
static var shared: ArrayMesh
var points := PackedVector3Array()
var uv := PackedVector2Array()
var role := PackedVector2Array()
var index := PackedInt32Array()

func place(parent: Node3D, centre: Vector3, yaw: float, span: float, phase: float) -> void:
	if not shared: shared = _bake()
	var bird := MeshInstance3D.new()
	bird.name = "Firebird"
	bird.mesh = shared
	bird.transform = Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*span),centre)
	bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bird.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	bird.visibility_range_end = 860.
	bird.set_instance_shader_parameter(&"epoch",phase)
	parent.add_child(bird)

func _point(p: Vector3, u: float, v: float, kind: float, order: float, stride: int, stitch: bool):
	var i := points.size()
	points.append(p)
	uv.append(Vector2(u,v))
	role.append(Vector2(kind,order))
	if stitch: index.append_array(PackedInt32Array([i-stride-1,i-stride,i,i,i-1,i-stride-1]))

func _plume(start: Vector3, tip: Vector3, bow: Vector3, width: float, kind: int, k: float) -> void:
	var rows := 24 if kind==3 else 11
	for i in rows+1:
		var u := float(i)/rows
		var spine := start.lerp(tip,u)+bow*(4.*u*(1.-u))
		var tangent := tip-start + bow*(4.-8.*u)
		var side := tangent.cross(Vector3.UP).normalized()
		var s := width*pow(maxf(0.,sin(PI*u)),.65)*(.83+.34*u)
		for j in 5:
			var v := (j-2)*.5
			var p := spine + side*v*s - Vector3.UP*(v*v*s*.24)
			_point(p,u,v,kind,k,5,i>0 and j>0)

func _bake() -> ArrayMesh:
	# z, height, half-breadth, half-height, from hooked beak to rump.
	var body := [Vector4(-.276,.051,.001,.002),Vector4(-.263,.065,.009,.011),
		Vector4(-.239,.068,.017,.017),Vector4(-.227,.071,.026,.024),
		Vector4(-.206,.072,.031,.03),Vector4(-.189,.068,.029,.028),
		Vector4(-.172,.048,.022,.028),Vector4(-.141,.02,.025,.033),
		Vector4(-.108,.001,.038,.045),Vector4(-.067,-.002,.052,.057),
		Vector4(.005,.002,.056,.053),Vector4(.066,.009,.045,.041),
		Vector4(.122,.014,.026,.026),Vector4(.168,.015,.001,.001)]
	for i in body.size():
		var b: Vector4 = body[i]
		for j in 25:
			var a := TAU*j/24.
			_point(Vector3(b.z*sin(a),b.y+b.w*cos(a),b.x),b.x,j/24.,0,0.,25,i>0 and j>0)
	for s: float in [-1.,1.]:
		for i in 24:
			var k := i/23.
			var start := Vector3(.028*s,.017,-.082+.14*k)
			var tip := Vector3(s*(.51-.438*pow(k,1.44)),.044+.068*cos(4.5*k),-.178+.34*sin(k*1.9)+.04*k)
			var bow := Vector3(.034*s,.051,-.082*(1.-k))
			_plume(start,tip,bow,.016+.013*sin(k*PI),1,k)
			_plume(start,tip.lerp(start,.31)+Vector3.UP*.024,bow*.76,.02,2,k)
		for i in 5:
			var k := i*.25
			_plume(Vector3(0,.01,.081),Vector3(s*(.014+k*.161),.011-.127*k,.575-.231*k),
				Vector3(s*.034,.073*k,-.015),.021-.009*k,3,k)
		for i in 4:
			var k := i/3.
			_plume(Vector3(.008*s,.086,-.215),Vector3((.024+.046*k)*s,.151-.062*k,-.067-.048*k),
				Vector3(.002*s,.02,.0),.007,4,k)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = role
	a[Mesh.ARRAY_INDEX] = index
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/vesper/firebird.gdshader")
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,material)
	mesh.custom_aabb = AABB(Vector3(-.72,-.64,-.53),Vector3(1.44,1.28,1.32))
	return mesh
