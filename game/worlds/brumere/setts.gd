extends RefCounted
## Keep the four maps registered and the same physical scale across sectors.
static func bind(mat: ShaderMaterial, high: bool) -> void:
	mat.set_shader_parameter("parallax",high)
	mat.set_shader_parameter("setts",preload("goods/cobblestone_floor_09_diff_2k.jpg"))
	mat.set_shader_parameter("setts_n",preload("goods/cobblestone_floor_09_nor_gl_2k.jpg"))
	mat.set_shader_parameter("setts_arm",preload("goods/cobblestone_floor_09_arm_2k.jpg"))
	mat.set_shader_parameter("setts_h",preload("goods/cobblestone_floor_09_disp_2k.jpg"))
	mat.set_shader_parameter("litter",preload("goods/ScatteredLeaves001_1K-PNG_Color.png"))
	mat.set_shader_parameter("litter_cut",preload("goods/ScatteredLeaves001_1K-PNG_Opacity.png"))
	mat.set_shader_parameter("litter_n",preload("goods/ScatteredLeaves001_1K-PNG_NormalGL.png"))
