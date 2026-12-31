extends RefCounted
## Shared topology for the compact crest, two lobes and four beads.
## Each piece is a closed surface with a unique number in UV.x. The GPU
## bends the main shell over the crest and releases its beads in sequence.

static func make(mat: ShaderMaterial, count: int, box: AABB) -> MultiMesh:
	mat.shader=preload("crest_parcels.gdshader")
	mat.set_shader_parameter("foam_film",preload("river_foam.res"))
	mat.render_priority=2
	var xyz:=PackedVector3Array()
	var labels:=PackedVector2Array()
	var tri:=PackedInt32Array()
	for part in 7:
		var sides:=11 if part==0 else (7 if part<3 else 5)
		var bands:=7 if part==0 else (4 if part<3 else 3)
		var first:=xyz.size()
		for j in bands+1:
			var latitude:=PI*(float(j)/bands-.5)
			var radius:=cos(latitude)
			for k in (1 if j==0 or j==bands else sides):
				var a:=TAU*k/sides
				xyz.append(Vector3(radius*cos(a),sin(latitude),radius*sin(a)))
				labels.append(Vector2(part,float(j)/bands))
		var last:=xyz.size()-1
		for k in sides:
			var a:=first+1+k
			var b:=first+1+(k+1)%sides
			tri.append_array(PackedInt32Array([first,b,a]))
			for j in bands-2:
				tri.append_array(PackedInt32Array([a,b,a+sides,b,b+sides,a+sides]))
				a+=sides
				b+=sides
			tri.append_array(PackedInt32Array([a,b,last]))
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=xyz
	arrays[Mesh.ARRAY_TEX_UV]=labels
	arrays[Mesh.ARRAY_INDEX]=tri
	var shell:=ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shell.surface_set_material(0,mat)
	var raft:=MultiMesh.new()
	raft.mesh=shell
	raft.transform_format=MultiMesh.TRANSFORM_3D
	raft.instance_count=count
	for i in count: raft.set_instance_transform(i,Transform3D.IDENTITY)
	raft.custom_aabb=box
	return raft

static func attach(parent: Node3D, mesh: MultiMesh, reach: float) -> MultiMeshInstance3D:
	var patch:=MultiMeshInstance3D.new()
	patch.name="FoamParcels"
	patch.multimesh=mesh
	patch.visibility_range_end=reach
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch)
	return patch
