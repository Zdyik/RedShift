extends RefCounted
## Per-deck environment captures. These textures are independent of the number
## of addresses. Missing atlases only occur during the initial reflection bake.
const PATH:="res://assets/architecture/ambient_%d.jpg"

static func winter(m:ShaderMaterial):
	m.set_shader_parameter("snow_colour",preload("res://assets/surfaces/snow_02_diff_1k.jpg"))
	m.set_shader_parameter("snow_normal",preload("res://assets/surfaces/snow_02_nor_gl_1k.jpg"))
	m.set_shader_parameter("snow_rough",preload("res://assets/surfaces/snow_02_rough_1k.jpg"))

static func material(shader:String,deck:int,parameters:={})->ShaderMaterial:
	var result:=Mats.sm(shader,parameters)
	if shader=="relay_waterway" or shader=="relay_water":
		preload("res://scripts/ripple_spectrum.gd").bind(result)
	if shader=="relay_waterway":
		result.set_shader_parameter("riverbed",preload("res://assets/botanical/sandstone_blocks_05_diff_1k.jpg"))
	elif shader=="relay_water":
		result.set_shader_parameter("riverbed",preload("res://worlds/jing/materials/scans/stone_pathway_diff_2k.jpg"))
	if shader in ["relay_habitat","relay_ice"] and deck==6:winter(result)
	if shader=="relay_ice":
		result.set_shader_parameter("scuffs",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	if shader=="relay_curtain":
		result.set_shader_parameter("residential",maxi(0,deck-2))
	if shader in ["relay_clad","relay_plaza","relay_concourse"]:
		result.set_shader_parameter("quarry_stock",preload("res://assets/patina/relay_3.png"))
	if shader=="relay_concourse":
		result.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_1.png"))
		result.set_shader_parameter("resilient_floor",preload("res://assets/finishes/relay_2.png"))
	if shader=="relay_floor":
		result.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_2.png"))
	if shader=="relay_clad":
		result.set_shader_parameter("provision_art",preload("res://assets/patina/relay_0.png"))
		result.set_shader_parameter("woven_art",preload("res://assets/patina/relay_2.png"))
		result.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_0.png"))
		result.set_shader_parameter("optical_bench",preload("res://assets/ui/prints/workstations.png"))
		result.set_shader_parameter("studio_prints",preload("res://assets/ui/prints/atelier.png"))
		result.set_shader_parameter("shelf_art",preload("res://assets/ui/prints/library.png"))
		result.set_shader_parameter("worn_oak",preload("res://assets/surfaces/wood_cabinet_worn_long_diff_1k.jpg"))
		result.set_shader_parameter("worn_oak_n",preload("res://assets/surfaces/wood_cabinet_worn_long_nor_gl_1k.jpg"))
		result.set_shader_parameter("worn_oak_r",preload("res://assets/surfaces/wood_cabinet_worn_long_rough_1k.jpg"))
		result.set_shader_parameter("hide_colour",preload("res://assets/surfaces/brown_leather_albedo_1k.jpg"))
		result.set_shader_parameter("hide_n",preload("res://assets/surfaces/brown_leather_nor_gl_1k.jpg"))
		result.set_shader_parameter("hide_r",preload("res://assets/surfaces/brown_leather_rough_1k.jpg"))
		result.set_shader_parameter("hairlines",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
		result.set_shader_parameter("patina_maps",true)
		for key in ["red_brick_03","sandstone_blocks_05","wood_floor","wood_table_001","wool_boucle","terrazzo_tiles"]:
			result.set_shader_parameter(key,load("res://assets/botanical/"+key+"_diff_1k.jpg"))
	var path:=PATH%deck
	if not "bake=1" in OS.get_cmdline_user_args() and ResourceLoader.exists(path):
		result.set_shader_parameter("skyline_map",load(path))
		result.set_shader_parameter("has_capture",true)
	return result
