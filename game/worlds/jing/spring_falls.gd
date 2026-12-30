extends RefCounted
## One waterfall is three draws: the whole river mesh, a batch of scan
## instances, and one batch of windborne spray. All motions use the shader
## clock so the world can rebase and unload without particle state.
const DOWN_ROWS := 54
const RUN_ROWS := 18
const WIDTH := 26
const UP := Vector3.UP
const NO_CAST := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var water := ArrayMesh.new()
var spray := ShaderMaterial.new()
var puff := QuadMesh.new()
var wet_stone: StandardMaterial3D

func _init(material: ShaderMaterial) -> void:
	spray.shader = preload("spring_spray.gdshader")
	puff.material = spray
	puff.size = Vector2.ONE
	# The spring and six narrower jets share one surface. Keep only enough
	# vertices to bend the small jets across the current.
	var xyz := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for strand in [0,-1,1,-2,2,-3,3]:
		var first := -RUN_ROWS if strand==0 else 0
		var columns := WIDTH if strand==0 else 6
		for j in range(first,DOWN_ROWS+1):
			for i in columns+1:
				var u := float(i)/columns
				var t := float(j)/DOWN_ROWS
				var k := xyz.size()
				xyz.append(Vector3(u-.5,t,strand))
				uvs.append(Vector2(u,t))
				if j<DOWN_ROWS and i<columns:
					idx.append_array(PackedInt32Array([k,k+columns+1,k+1,k+1,k+columns+1,k+columns+2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = xyz
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	water.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	water.surface_set_material(0,material)

func time_of_day(index: int) -> void:
	spray.set_shader_parameter("tint",[
		Color(.64,.72,.75),Color(.67,.45,.34),Color(.032,.062,.098),Color(.63,.66,.67)
	][index])

func _batch(parent: Node3D,mesh: Mesh,poses: Array[Transform3D],reach: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size(): mm.set_instance_transform(i,poses[i])
	var obj := MultiMeshInstance3D.new()
	obj.multimesh = mm
	obj.visibility_range_end = reach
	obj.visibility_range_end_margin = 16.
	parent.add_child(obj)
	return obj

func place(group: Node3D, pos: Vector3, drop: float, scan: Mesh, fern: Mesh) -> void:
	var out := pos.normalized()
	var root := Node3D.new()
	root.name = "MountainSpring"
	root.transform = Transform3D(Basis(UP.cross(out),UP,out),pos)
	group.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(group.position+pos)
	var scale_x := clampf(pos.length()/23.92,.72,1.12)
	var phase := rng.randf()*TAU
	var length := scale_x*rng.randf_range(6.1,8.2)
	# Water disperses into cloud before reaching roofs or the ground.
	var params := Vector4(drop,scale_x,length,phase)
	var sheet := MeshInstance3D.new()
	sheet.mesh = water
	sheet.custom_aabb = AABB(Vector3(-15.,-drop-2.,-10.),Vector3(30.,drop+5.,44.))
	sheet.cast_shadow = NO_CAST
	sheet.set_instance_shader_parameter("stream",params)
	root.add_child(sheet)

	# Raised spring lips, a split rock over the source, and low banks.
	# Yaw is applied after fitting each scan to its target extent.
	var bounds := scan.get_aabb()
	var rocks: Array[Transform3D] = []
	for side: float in [-1.,1.]:
		for j in 9:
			var t := j/8.
			var z := -length*t
			var bend := sin(t*6.1+phase)*.45*t
			var span := 1.38-.63*t+.38*sin(PI*t)
			var x := (bend+side*(span+rng.randf_range(-.09,.21)))*scale_x
			var height := rng.randf_range(.34,.79)
			if j==8: height = 1.65
			var size := Vector3(rng.randf_range(.9,1.38)*scale_x,height,rng.randf_range(1.14,1.7)*scale_x)
			var turn := Basis(UP,rng.randf_range(-.54,.54)+PI*(j%2))
			var b := turn.scaled_local(size/bounds.size)
			rocks.append(Transform3D(b,Vector3(x,height*.19,z)-b*bounds.get_center()))
	var cover := Basis(UP,.12).scaled_local(Vector3(2.51*scale_x,1.15,1.54)/bounds.size)
	var source := Vector3(.45*sin(6.1+phase)*scale_x,.8,-length-.08)
	rocks.append(Transform3D(cover,source-cover*bounds.get_center()))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.27*scale_x,1.16,1.17)
	cs.shape = shape
	cs.position = source-UP*.22
	body.add_child(cs)
	root.add_child(body)
	var bank := _batch(root,scan,rocks,365.)
	bank.lod_bias = .19
	if not wet_stone:
		wet_stone = scan.surface_get_material(0).duplicate()
		wet_stone.albedo_color = Color("82928c")
		wet_stone.roughness = .62
	bank.material_override = wet_stone

	# Fronds rooted on solid ground soften the transition into the turf.
	# Keep the mouth clear where the island rim is exposed to the air.
	var shoots: Array[Transform3D] = []
	for side: float in [-1.,1.]:
		for j in 18:
			var t := rng.randf_range(.29,1.04)
			var x := (sin(t*6.1+phase)*.45*t + side*(2.14-.62*t+rng.randf_range(-.13,1.02)))*scale_x
			var b := Basis(UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.73,1.73)*scale_x)
			shoots.append(Transform3D(b,Vector3(x,-.025,-length*t)))
	_batch(root,fern,shoots,61.).lod_bias = .31

	# Particle seeds come from INSTANCE_ID, stable across origin changes.
	var motes: Array[Transform3D] = []
	for i in 100:
		motes.append(Transform3D.IDENTITY)
	var cloud := _batch(root,puff,motes,515.)
	cloud.cast_shadow = NO_CAST
	cloud.custom_aabb = AABB(Vector3(-19.,-drop-14.,-6.),Vector3(44.,drop+21.,54.))
	cloud.set_instance_shader_parameter("stream",params)
