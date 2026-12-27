extends RefCounted
## Material sources shared by street furniture, masonry and architecture.
static func bind(material: ShaderMaterial) -> void:
	material.set_shader_parameter("scoring",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	material.set_shader_parameter("flake",preload("materials/wear/wood_peeling_paint_weathered_mask_1k.jpg"))
	material.set_shader_parameter("flaked_wood",preload("materials/wear/wood_peeling_paint_weathered_diff_1k.jpg"))
	material.set_shader_parameter("flake_n",preload("materials/wear/wood_peeling_paint_weathered_nor_gl_1k.jpg"))
	material.set_shader_parameter("spall",preload("materials/wear/damaged_plaster_disp_1k.jpg"))
	material.set_shader_parameter("spall_arm",preload("materials/wear/damaged_plaster_arm_1k.jpg"))
	material.set_shader_parameter("spall_n",preload("materials/wear/damaged_plaster_nor_gl_1k.jpg"))
	material.set_shader_parameter("spall_color",preload("materials/wear/damaged_plaster_diff_1k.jpg"))
	material.set_shader_parameter("pits",preload("res://assets/surfaces/rusty_metal_sheet_rough_1k.jpg"))
	material.set_shader_parameter("pits_n",preload("res://assets/surfaces/rusty_metal_sheet_nor_gl_1k.jpg"))

# The building generator emits four independent vertices per face, even
# on a bowed plank. Bake four distances in metres into each corner. A
# shared, coplanar seam is invisible, a convex edge takes wear, and a
# recessed joint gathers dirt. Never treat a triangulation diagonal as a cut.
static func cuts(pos: PackedVector3Array, normals: PackedVector3Array, paint: PackedColorArray) -> PackedFloat32Array:
	var field := PackedFloat32Array()
	field.resize(pos.size()*4)
	field.fill(1.)
	var edges := {}
	for q in range(0,pos.size(),4):
		var kind := roundi(paint[q].a*255.)%32
		if kind not in [2,3,4,6,7,9,11,13,16,18]: continue
		for j in 4:
			var a := pos[q+j]
			var b := pos[q+(j+1)%4]
			var len := a.distance_to(b)
			if len<.002: continue
			var center := (a+b)*.5
			var id := q+j
			var prev: int = edges.get(center,-1)
			edges[center] = id
			if prev<0 or not a.is_equal_approx(pos[prev-prev%4+(prev+1)%4]) or not b.is_equal_approx(pos[prev]):
				continue
			if normals[id].dot(normals[prev])>.937: continue
			var across := pos[q+(j+2)%4]-b
			var sign_edge := -1. if normals[prev].dot(across)>0. else 1.
			_set_side(field,pos,prev,sign_edge)
			_set_side(field,pos,id,sign_edge)
	return field

static func _set_side(data: PackedFloat32Array,pos: PackedVector3Array,id: int,side: float) -> void:
	var j := id%4
	var q := id-j
	var tangent := (pos[q+(j+1)%4]-pos[id]).normalized()
	for n in 4:
		var i := q+(j+n)%4
		# Negative values encode inside corners, offset to preserve the sign at zero.
		# The shader interpolates distances, not a narrow vertex-colour halo.
		var d := (pos[i]-pos[id]).cross(tangent).length()
		data[i*4+j] = d if side>0. else -d-.25
