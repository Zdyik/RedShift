extends RefCounted
## Metre-calibrated scan sets shared by all terrain tiles.
## Colour, OpenGL tangent normals and linear data maps stay registered.
static func bind(surface: ShaderMaterial) -> void:
	# Angular ballast on the railway, rounded fluvial gravel on the bed.
	const Stones = preload("permanent_way.gd").BED_MAPS
	for key: String in Stones: surface.set_shader_parameter(key,Stones[key])
	surface.set_shader_parameter("shingle",preload("res://assets/water/bed/ganges_river_pebbles_diff_2k.jpg"))
	surface.set_shader_parameter("shingle_n",preload("res://assets/water/bed/ganges_river_pebbles_nor_gl_2k.jpg"))
	surface.set_shader_parameter("shingle_h",preload("res://assets/water/bed/ganges_river_pebbles_disp_2k.jpg"))
	surface.set_shader_parameter("shingle_arm",preload("res://assets/water/bed/ganges_river_pebbles_arm_2k.jpg"))
	surface.set_shader_parameter("duff",preload("nature/ground/forrest_ground_03_diff_2k.jpg"))
	surface.set_shader_parameter("duff_n",preload("nature/ground/forrest_ground_03_nor_gl_2k.jpg"))
	surface.set_shader_parameter("duff_arm",preload("nature/ground/forrest_ground_03_arm_2k.jpg"))
	surface.set_shader_parameter("duff_h",preload("nature/ground/forrest_ground_03_disp_2k.jpg"))
	surface.set_shader_parameter("moss",preload("nature/ground/forest_leaves_02_diffuse_2k.jpg"))
	surface.set_shader_parameter("moss_n",preload("nature/ground/forest_leaves_02_nor_gl_2k.jpg"))
	surface.set_shader_parameter("moss_arm",preload("nature/ground/forest_leaves_02_arm_2k.jpg"))
	surface.set_shader_parameter("moss_h",preload("nature/ground/forest_leaves_02_disp_2k.jpg"))
	surface.set_shader_parameter("bank",preload("res://worlds/jing/materials/scans/mud_forest_diff_2k.jpg"))
	surface.set_shader_parameter("bank_n",preload("res://worlds/jing/materials/scans/mud_forest_nor_gl_2k.jpg"))
	surface.set_shader_parameter("bank_arm",preload("res://worlds/jing/materials/scans/mud_forest_arm_2k.jpg"))
	surface.set_shader_parameter("bank_h",preload("nature/ground/mud_forest_disp_2k.jpg"))
	surface.set_shader_parameter("meadow",preload("res://assets/surfaces/sparse_grass_diff_1k.jpg"))
	surface.set_shader_parameter("sward",preload("res://assets/surfaces/sparse_grass_nor_gl_1k.jpg"))
	surface.set_shader_parameter("sward_r",preload("res://assets/surfaces/sparse_grass_rough_1k.jpg"))
	surface.set_shader_parameter("outcrop",preload("res://worlds/jing/materials/rock_face_diff_2k.jpg"))
	surface.set_shader_parameter("seam",preload("../jing/materials/forest/marble_cliff_03_diff_2k.jpg"))
	surface.set_shader_parameter("seam_n",preload("../jing/materials/forest/marble_cliff_03_nor_gl_2k.jpg"))
	surface.set_shader_parameter("seam_h",preload("../jing/materials/forest/marble_cliff_03_disp_2k.jpg"))
	surface.set_shader_parameter("outcrop_n",preload("res://worlds/jing/materials/rock_face_nor_gl_2k.jpg"))
	surface.set_shader_parameter("outcrop_r",preload("res://worlds/jing/materials/rock_face_rough_2k.jpg"))
	surface.set_shader_parameter("lichen",preload("res://worlds/jing/materials/mossy_rock_diff_1k.jpg"))
	surface.set_shader_parameter("lichen_n",preload("res://worlds/jing/materials/mossy_rock_nor_gl_1k.jpg"))
