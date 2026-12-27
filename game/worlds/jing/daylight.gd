extends WorldEnvironment

signal period_changed(index: int)
const TaskLighting = preload("res://scripts/task_lighting.gd")
var photo := false
const NAMES := ["午后晴岚","落霞灯市","星河月夜","晨雾初开"]
var period := 0
var sun := DirectionalLight3D.new()
var fixtures := TaskLighting.new()
var last_eye := Vector3.INF
var street := 0.
var coast := 0.
var altitude_mix := 0.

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

static func sun_vector(index: int) -> Vector3:
	var altitude := deg_to_rad([31.5,10.55,33.,10.55][index])
	var azimuth := deg_to_rad([108.,-53.,19.,49.][index])
	return Vector3(sin(azimuth)*cos(altitude),sin(altitude),-cos(azimuth)*cos(altitude))

func _natural_light(index: int) -> void:
	var e := environment
	var sky_mat: ShaderMaterial = e.sky.sky_material
	var from_sun := sun_vector(index)
	sun.look_at(-from_sun)
	sun.light_color = Color(["fff2df","ffc28b","b7cef0","ffe6c9"][index])
	sun.light_energy = [3.47,2.88,.34,1.64][index]
	sun.light_angular_distance = [.51,.69,.59,1.12][index]
	sun.shadow_normal_bias = .32
	sun.shadow_bias = .017
	sun.directional_shadow_max_distance = 344.
	sun.directional_shadow_split_1 = .034
	sun.directional_shadow_split_2 = .121
	sun.directional_shadow_split_3 = .37
	sky_mat.set_shader_parameter("hour",index)
	sky_mat.set_shader_parameter("sunward",from_sun)
	sky_mat.set_shader_parameter("azimuth",atan2(from_sun.x,-from_sun.z))
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_white = 7.5
	e.ambient_light_sky_contribution = [.75,.63,.72,.76][index]
	e.ambient_light_color = Color(["859fb9","8499bd","50637d","86a5b9"][index])
	e.ambient_light_energy = [.57,.69,.77,.64][index]
	e.fog_light_color = Color(["91adbf","c6977d","3c526d","9eb9c2"][index])
	e.fog_light_energy = [.78,.58,.47,.78][index]
	# Let the lower slopes catch the haze without bleaching ridge tops.
	e.fog_height = [17.,24.,23.,29.][index]
	e.fog_height_density = [.00047,.00097,.0008,.0011][index]
	e.fog_sun_scatter = [.086,.17,.04,.125][index]
	e.fog_sky_affect = .016
	e.volumetric_fog_enabled = index in [1,3] and RenderingServer.get_rendering_device()!=null
	e.volumetric_fog_density = .00068 if index==3 else .00034
	e.volumetric_fog_albedo = Color("ece6db")
	e.volumetric_fog_length = 116.
	e.volumetric_fog_anisotropy = .55 if index==1 else .46
	e.volumetric_fog_ambient_inject = .24
	e.ssao_intensity = 2.68
	e.ssao_light_affect = .36
	e.ssao_sharpness = .87
	e.ssil_enabled = true
	e.ssil_radius = 2.4
	e.ssil_intensity = .79
	e.ssr_max_steps = 86
	e.glow_intensity = [.074,.14,.168,.105][index]
	e.glow_hdr_threshold = [2.18,1.87,1.52,2.03][index]
	last_eye = Vector3.INF
	_grade()

func _grade() -> void:
	var e := environment
	e.tonemap_exposure = [.988,.973,1.40,.996][period]*(1.+.083*street-.032*coast-.018*altitude_mix)
	# A short radius holds the shadow under pebbles and stems while
	# leaving daylight between tree crowns. Widen the footprint in flight.
	e.ssao_radius = .59+.044*street+.12*coast+.73*altitude_mix
	# Output-space contrast around 0.5 used to clip deep eaves and roots.
	e.adjustment_saturation = [.919,.891,.938,.917][period]+.009*street+.016*coast
	e.adjustment_contrast = [1.047,1.042,.973,1.047][period]-.016*street+.006*altitude_mix
	e.fog_density = [.000423,.00068,.00057,.00135][period]*(1.+.13*coast-.14*altitude_mix-.076*street)

func _process(dt: float) -> void:
	if not photo or not RenderingServer.get_rendering_device(): return
	var world = get_parent()
	var cam := get_viewport().get_camera_3d()
	if not cam or world.arriving: return
	# The station's pool budgets near shadowed lights independently from
	# the inexpensive warm light on distant paper and windows.
	fixtures.tick_scene(world,cam,dt,2 if period in [1,2] else 1)
	var eye := cam.global_position + Vector3(world.offset.x,0,world.offset.y)
	var p := Vector2(eye.x,eye.z)
	var site: Dictionary = world.atlas.sites[world.atlas.cell(p)]
	var local: Vector2 = (p-site.pos).abs()
	var pull := 1. if eye.distance_squared_to(last_eye)>400. else 1.-exp(-dt*2.2)
	var zone := maxf(local.x,local.y)
	var town := 1.-smoothstep(412.,526.,zone) if site.city>=0 else 1.-smoothstep(53.,86.,zone)
	var high := smoothstep(12.,97.,eye.y-world.atlas.site_y(site))
	var water := 1.-smoothstep(3.,18.,eye.y)
	var profile := Vector3(town*(1.-high),water*(1.-town),high)
	var old := Vector3(street,coast,altitude_mix)
	last_eye = eye
	if old.distance_squared_to(profile)<.000001: return
	var value := old.lerp(profile,pull)
	street = value.x
	coast = value.y
	altitude_mix = value.z
	_grade()
