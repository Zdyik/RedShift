extends RefCounted
## Shared scan prototypes. The scene only stores geometry and is never added
## to the world. Each terrain patch supplies its own MultiMesh transforms.
const SOURCE = preload("nature/outcrop/brumere_outcrops.glb")
const VARIANTS := {"stone":6,"chips":3,"snag":3,"log":1,"roots":2}
const STONE := [
	preload("nature/outcrop/rock_moss_set_01_diff_2k.jpg"),
	preload("nature/outcrop/rock_moss_set_01_nor_gl_2k.jpg"),
	preload("nature/outcrop/rock_moss_set_01_rough_2k.jpg")]
const STUMP_A := [
	preload("../jing/materials/scans/textures/tree_stump_01_diff_1k.jpg"),
	preload("../jing/materials/scans/textures/tree_stump_01_nor_gl_1k.jpg"),
	preload("../jing/materials/scans/textures/tree_stump_01_arm_1k.jpg")]
const STUMP_B := [
	preload("nature/outcrop/tree_stump_02_diff_1k.jpg"),
	preload("nature/outcrop/tree_stump_02_nor_gl_1k.jpg"),
	preload("nature/outcrop/tree_stump_02_arm_1k.jpg")]
const TIMBER := [
	preload("nature/outcrop/dead_tree_trunk_diff_1k.jpg"),
	preload("nature/outcrop/dead_tree_trunk_nor_gl_1k.jpg"),
	preload("nature/outcrop/dead_tree_trunk_arm_1k.jpg")]
const ROOT_A := [
	preload("../jing/materials/scans/textures/pine_roots_a_diff_1k.jpg"),
	preload("../jing/materials/scans/textures/pine_roots_a_nor_gl_1k.jpg"),
	preload("../jing/materials/scans/textures/pine_roots_a_arm_1k.jpg")]
const ROOT_B := [
	preload("../jing/materials/scans/textures/pine_roots_b_diff_1k.jpg"),
	preload("../jing/materials/scans/textures/pine_roots_b_nor_gl_1k.jpg"),
	preload("../jing/materials/scans/textures/pine_roots_b_arm_1k.jpg")]

var _cache := {}
var _support := {}
var pages: Texture2DArray

func _surface(maps: Array, wick: float, rock := false, base := .009) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("outcrop_scan.gdshader")
	if rock: preload("res://scripts/finish_detail.gd").bind(mat)
	mat.set_shader_parameter("colour_scan",maps[0])
	mat.set_shader_parameter("relief",maps[1])
	mat.set_shader_parameter("finish",maps[2])
	mat.set_shader_parameter("lichen",preload("../jing/materials/mossy_rock_diff_1k.jpg"))
	mat.set_shader_parameter("pores",preload("../jing/materials/mossy_rock_nor_gl_1k.jpg"))
	mat.set_shader_parameter("needles",preload("nature/ground/forrest_ground_03_diff_2k.jpg"))
	mat.set_shader_parameter("grains",preload("../jing/materials/rock_face_diff_2k.jpg"))
	mat.set_shader_parameter("grains_n",preload("../jing/materials/rock_face_nor_gl_2k.jpg"))
	mat.set_shader_parameter("wicking",wick)
	mat.set_shader_parameter("mineral",rock)
	if rock:
		mat.set_shader_parameter("seam_rgb",preload("../jing/materials/forest/marble_cliff_03_diff_2k.jpg"))
		mat.set_shader_parameter("seam_n",preload("../jing/materials/forest/marble_cliff_03_nor_gl_2k.jpg"))
		mat.set_shader_parameter("seam_h",preload("../jing/materials/forest/marble_cliff_03_disp_2k.jpg"))
		mat.set_shader_parameter("seam_arm",preload("../jing/materials/forest/marble_cliff_03_arm_2k.jpg"))
	mat.set_shader_parameter("foot",base)
	if pages: mat.set_shader_parameter("ground_index",pages)
	return mat

func _collect() -> void:
	var timber := _surface(TIMBER,.074)
	var treatments := {"stone":_surface(STONE,.35,true,.24),"chips":_surface(STONE,.024,true),
		"snag_0":_surface(STUMP_A,.136),"snag_1":_surface(STUMP_B,.123),
		"snag_2":timber,"log_0":timber,"roots_0":_surface(ROOT_A,.041,false,.025),"roots_1":_surface(ROOT_B,.041,false,.025)}
	var scene := SOURCE.instantiate()
	for child: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		var key := String(child.name)
		var kind := key.get_slice("_",0)
		var treatment: String = kind if kind in ["stone","chips"] else key
		# Keep imported shadow meshes and screen-size LODs on the small
		# objects. Only stones are present outside the finest terrain ring.
		var item := child.mesh.duplicate() as ArrayMesh
		if kind=="stone" and key.ends_with("_0"):
			_support[key]=item
			var path:="res://worlds/brumere/nature/outcrop/"+key+".res"
			if pages and ResourceLoader.exists(path):
				item=load(path).duplicate() as ArrayMesh
		item.surface_set_material(0,treatments[treatment])
		_cache[key] = item
	scene.free()

## The current field and rigid collision were fitted to the survey mesh.
## Higher resolution only changes the visible and shadow-casting surface.
func support_mesh(style:int)->Mesh:
	if _cache.is_empty(): _collect()
	return _support["stone_%d_0"%posmod(style,VARIANTS.stone)]

func mesh(kind: String, style: int, lod: int) -> Mesh:
	if not VARIANTS.has(kind): return null
	if _cache.is_empty(): _collect()
	var id := "%s_%d" % [kind,posmod(style,VARIANTS[kind])]
	if kind=="stone": id += "_%d" % clampi(lod,0,2)
	return _cache[id]
