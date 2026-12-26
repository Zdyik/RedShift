extends WorldEnvironment

signal period_changed(index: int)
var photo := false
const NAMES := ["午后晴岚","落霞灯市","星河月夜","晨雾初开"]
var period := 0
var sun := DirectionalLight3D.new()

func set_period(index: int) -> void:
	period = index
	period_changed.emit(index)
	if photo:
		_natural_light(index)
		return
	var dir: Vector3 = [Vector3(.69,-.48,-.55),Vector3(.68,-.22,.84),
		Vector3(-.655,-.412,1),Vector3(-.81,-.29,.6)][index]
	sun.look_at(dir)
	sun.light_color = Color(["ffdfb1","ff9656","a0c7ff","ffddae"][index])
	sun.light_energy = [2.81,2.17,.58,1.54][index]
	var e := environment
	e.ambient_light_color = Color(["a2b0bd","c9a3ac","658bc7","c4dacf"][index])
	e.ambient_light_energy = [.54,.48,.32,.59][index]
	e.fog_density = [.00057,.00079,.00068,.00147][index]
	e.fog_light_color = Color(["9bc7d4","f09974","435a85","bfd7ce"][index])
	e.fog_light_energy = [.79,.63,.59,.92][index]
	e.glow_intensity = [.21,.34,.48,.26][index]
	e.sky.sky_material.set_shader_parameter("sunward",-dir.normalized())
	e.sky.sky_material.set_shader_parameter("hour",index)

func _ready() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("sky.gdshader")
	if photo:
		sky_mat.shader = preload("photo_sky.gdshader")
		sky_mat.set_shader_parameter("day",load("res://worlds/jing/materials/kloppenheim_03_puresky_2k.hdr"))
		sky_mat.set_shader_parameter("evening",load("res://worlds/jing/materials/qwantani_dusk_2_puresky_2k.hdr"))
	e.sky.sky_material = sky_mat
	e.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.76
	e.ambient_light_color = Color("a2b0bd")
	e.ambient_light_energy = 0.54
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.82
	e.tonemap_white = 5.5
	e.fog_enabled = true
	e.fog_density = 0.00057
	e.fog_light_color = Color("9bc7d4")
	e.fog_light_energy = 0.79
	e.fog_sky_affect = 0.045
	e.fog_sun_scatter = 0.16
	e.ssao_enabled = true
	e.ssao_radius = 1.25
	e.ssao_intensity = 2.8
	e.ssao_light_affect = 0.34
	e.ssr_enabled = true
	e.ssr_max_steps = 56
	e.glow_enabled = true
	e.glow_intensity = 0.21
	e.glow_hdr_threshold = 1.19
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.055
	environment = e
	sun.name = "CelestialLight"
	sun.light_color = Color("ffdfb1")
	sun.light_energy = 2.81
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 355.0
	sun.directional_shadow_fade_start = 0.81
	sun.directional_shadow_split_1 = 0.085
	sun.directional_shadow_split_2 = 0.22
	sun.directional_shadow_split_3 = 0.51
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 0.78
	sun.light_angular_distance = 0.48
	add_child(sun)
	set_period(0)
	if RenderingServer.get_rendering_device():
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().use_taa = true

func _natural_light(index: int) -> void:
	var e := environment
	var sky_mat: ShaderMaterial = e.sky.sky_material
	# Brightest pixels of the two Radiance maps are at UV (.6001,.1738)
	# and (.6084,.4414). Their equivalent elevations are 58.7 and 10.5 degrees.
	var altitude := deg_to_rad([58.7,10.55,33.,10.55][index])
	var azimuth := deg_to_rad([132.,-53.,19.,49.][index])
	var from_sun := Vector3(sin(azimuth)*cos(altitude),sin(altitude),-cos(azimuth)*cos(altitude))
	sun.look_at(-from_sun)
	sun.light_color = Color(["fff4df","ffbc83","b6cbeb","ffdfbc"][index])
	sun.light_energy = [2.72,2.25,.31,1.05][index]
	sun.light_angular_distance = [.66,.9,.61,1.7][index]
	sun.shadow_normal_bias = .49
	sun.shadow_bias = .025
	sun.directional_shadow_max_distance = 298.
	sun.directional_shadow_split_1 = .061
	sun.directional_shadow_split_2 = .18
	sun.directional_shadow_split_3 = .43
	sky_mat.set_shader_parameter("hour",index)
	sky_mat.set_shader_parameter("sunward",from_sun)
	sky_mat.set_shader_parameter("azimuth",azimuth)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = [1.12,1.10,1.68,1.04][index]
	e.tonemap_white = 7.5
	e.ambient_light_sky_contribution = .97
	e.ambient_light_color = Color("aca8a2")
	e.ambient_light_energy = [.73,.62,.52,.82][index]
	e.fog_light_color = Color(["b9c7d2","ddab8c","405878","ccd3d3"][index])
	e.fog_density = [.00049,.00077,.0007,.00147][index]
	e.fog_light_energy = [.99,.7,.45,1.06][index]
	e.fog_sun_scatter = .08
	e.fog_sky_affect = .016
	e.ssao_radius = 1.45
	e.ssao_intensity = 2.1
	e.ssao_light_affect = .13
	e.ssil_enabled = true
	e.ssil_radius = 3.5
	e.ssil_intensity = .68
	e.ssr_max_steps = 86
	e.glow_intensity = [.05,.11,.22,.085][index]
	e.glow_hdr_threshold = 1.65
	e.adjustment_saturation = .97
	e.adjustment_contrast = 1.07
