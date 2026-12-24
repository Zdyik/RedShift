extends RefCounted
## Per-deck environment captures. These textures are independent of the number
## of addresses. Missing atlases only occur during the initial reflection bake.
const PATH:="res://assets/architecture/ambient_%d.jpg"

static func material(shader:String,deck:int,parameters:={})->ShaderMaterial:
	var result:=Mats.sm(shader,parameters)
	if shader=="relay_curtain":
		result.set_shader_parameter("residential",maxi(0,deck-2))
	if shader=="relay_clad":
		result.set_shader_parameter("landscape",preload("res://assets/furniture/autumn_hill_view_2k.hdr"))
		for key in ["red_brick_03","sandstone_blocks_05","wood_floor","wood_table_001","wool_boucle","terrazzo_tiles"]:
			result.set_shader_parameter(key,load("res://assets/botanical/"+key+"_diff_1k.jpg"))
	var path:=PATH%deck
	if not "bake=1" in OS.get_cmdline_user_args() and ResourceLoader.exists(path):
		result.set_shader_parameter("skyline_map",load(path))
		result.set_shader_parameter("has_capture",true)
	return result
