extends MultiMeshInstance3D
## A single batched draw of small, separated groups of entrained bubbles.
## The vertices ride the same wave as the water along integrated paths.
const Gorge = preload("gorge.gd")
const PATHS: Image = preload("nature/outcrop/rapid_traces.res")

func build(current: Texture2D, fine: bool) -> ShaderMaterial:
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var ids := PackedInt32Array()
	for i in (7 if fine else 4):
		var start := points.size()
		for j in 6:
			var circle := Vector2.from_angle(TAU*j/6.)
			points.append(Vector3(circle.x,i,circle.y))
			uv.append(circle)
			if j>=2: ids.append_array(PackedInt32Array([start,start+j-1,start+j]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=ids
	var patch := ArrayMesh.new()
	patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := ShaderMaterial.new()
	mat.shader=preload("river_bubbles.gdshader")
	mat.set_shader_parameter("rapid_field",current)
	mat.set_shader_parameter("trajectories",ImageTexture.create_from_image(PATHS))
	mat.render_priority = -17
	material_override = mat
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=patch
	multimesh.instance_count=PATHS.get_height() if fine else 256
	for i in multimesh.instance_count: multimesh.set_instance_transform(i,Transform3D.IDENTITY)
	custom_aabb=AABB(Vector3(-15.,-.82,-24.),Vector3(30.,1.64,48.))
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spray := preload("river_bursts.gd").new()
	spray.build(current,fine)
	add_child(spray)
	return mat

func rebase(at: Vector2) -> void:
	var local := Gorge.CENTRE-at
	position=Vector3(local.x,0.,local.y)
