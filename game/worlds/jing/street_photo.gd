extends RefCounted
## Street and harbour use the same material scale in metres. Bind the scans
## only when the photo treatment is enabled, before any meshes are cached.
static func configure(material: ShaderMaterial, harbour: bool) -> void:
	material.shader = preload("street_photo.gdshader")
	material.set_shader_parameter("harbour",harbour)
	for entry: Array in [
		["boards","res://worlds/jing/materials/weathered_planks_%s_2k.jpg"],
		["paving","res://assets/surfaces/concrete_floor_%s_1k.jpg"],
		["weave","res://assets/surfaces/rough_linen_%s_1k.jpg"]]:
		for channel in ["diff","nor_gl","rough"]:
			material.set_shader_parameter(entry[0]+"_"+channel,load(entry[1] % channel))
	material.set_shader_parameter("earth",load("res://assets/surfaces/sparse_grass_diff_1k.jpg"))
	material.set_shader_parameter("grit",load("res://worlds/jing/materials/mossy_rock_diff_1k.jpg"))
	if not harbour:
		for channel in ["diff","nor_gl","arm"]:
			material.set_shader_parameter("path_"+channel,load("res://worlds/jing/materials/scans/stone_pathway_%s_2k.jpg" % channel))
