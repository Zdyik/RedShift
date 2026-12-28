extends RefCounted
## Jing only. Keep these bindings off the distant landscape and legacy shaders.
const FACES := {
	"fir_face": "res://assets/finishes/jing_0.png",
	"lime_face": "res://assets/finishes/jing_1.png",
	"clay_face": "res://assets/finishes/jing_2.png",
	"bronze_face": "res://assets/finishes/jing_3.png",
}
const PRINTS := {
	"cut_sheet": "res://assets/patina/jing_0.png",
	"wrapper_sheet": "res://assets/patina/jing_1.png",
	"loom_sheet": "res://assets/patina/jing_2.png",
	"quarry_sheet": "res://assets/patina/jing_3.png",
}

static func bind_prints(material: ShaderMaterial, sheets: Array[String]) -> void:
	for key in sheets:
		var path: String = PRINTS[key]
		if ResourceLoader.exists(path):
			material.set_shader_parameter(key,load(path))

static func bind(material: ShaderMaterial, masonry := false) -> void:
	for key: String in FACES:
		if not masonry and key in ["lime_face","clay_face"]: continue
		var path: String = FACES[key]
		if ResourceLoader.exists(path):
			material.set_shader_parameter(key,load(path))
