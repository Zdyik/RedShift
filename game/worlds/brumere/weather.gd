extends WorldEnvironment
const Atlas = preload("atlas.gd")
# Clock district, furnaces, glasshouses, the high observatory and the docks.
const SMOG := [Color("88959a"),Color("968e88"),Color("839791"),Color("8794a6"),Color("789399")]
const FILL := [Color("9bb0c4"),Color("b8a494"),Color("9bb6aa"),Color("9baecb"),Color("8eafbc")]
const HAZE := [.0057,.0064,.0054,.00485,.0062]
var quality := 2
var mist := ShaderMaterial.new()
var key := DirectionalLight3D.new()
var last := Vector3.INF
var last_view: Camera3D

func track(origin: Vector2, atlas: Atlas, cam: Camera3D) -> void:
	var eye := cam.global_position
	if eye.distance_squared_to(last)<.25 and cam==last_view: return
	last_view = cam
	last = eye
	var p := origin + Vector2(eye.x,eye.z)
	var level := atlas.grade(p.y)
	var city := atlas.nearest(p)
	var q: Vector2 = p - Atlas.CITIES[city]
	var urban := 1.-smoothstep(-210.,860.,atlas.urban_distance(q,city)-Atlas.RADIUS[city])
	var shore := smoothstep(22100.,23600.,p.y)
	var high := smoothstep(60.,290.,maxf(0.,eye.y-level))
	# Continuous fields, including at the boundaries between two cities.
	var sea := Color("80979d")
	var haze := Color("86949d").lerp(sea,shore).lerp(SMOG[city],urban)
	var base := lerpf(.00535+.00085*shore,HAZE[city],urban)
	mist.set_shader_parameter("origin",origin)
	mist.set_shader_parameter("level",level)
	mist.set_shader_parameter("haze",haze)
	environment.fog_light_color = haze
	environment.ambient_light_color = Color("9eafbe").lerp(FILL[city],urban)
	environment.fog_density = lerpf(base,.00146,high)
	environment.ssao_radius = lerpf(1.22,.62,urban)
	# The on-foot far plane is beyond five extinction lengths. Retain long
	# sight lines when the survey camera climbs out of low cloud.
	cam.far = lerpf(5.75/base,4500.,high)
	key.directional_shadow_max_distance = lerpf(155.,465.,high) * (1. if quality>0 else .64)

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("twilight.gdshader")
	env.sky.sky_material = mat
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = .36
	env.ambient_light_color = Color("8ba2aa")
	env.ambient_light_energy = .69
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .87
	env.tonemap_white = 5.2
	env.fog_enabled = true
	env.fog_density = .0054
	env.fog_light_color = Color("86989a")
	env.fog_light_energy = .47
	env.fog_sky_affect = .16
	env.fog_sun_scatter = .02
	env.volumetric_fog_enabled = quality>=1
	env.volumetric_fog_density = .00165
	env.volumetric_fog_length = 182.
	env.volumetric_fog_detail_spread = 2.
	env.volumetric_fog_albedo = Color("b9ced2")
	env.volumetric_fog_ambient_inject = .4
	env.volumetric_fog_sky_affect = .29
	env.volumetric_fog_anisotropy = .43
	var layer := FogVolume.new()
	mist.shader = preload("fog.gdshader")
	layer.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	layer.material = mist
	add_child(layer)
	env.ssao_enabled = true
	env.ssao_radius = .69
	env.ssao_intensity = 2.75
	env.ssao_light_affect = .52
	env.ssao_detail = .78
	env.ssil_enabled = quality>=2
	env.ssil_radius = 1.47
	env.ssil_intensity = 1.26
	env.ssil_sharpness = .9
	env.glow_enabled = true
	env.glow_intensity = .28
	env.glow_hdr_threshold = 1.68
	env.ssr_enabled = quality>=1
	env.ssr_max_steps = 52 if quality>=2 else 24
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.075
	env.adjustment_saturation = .895
	environment = env
	var sun := key
	sun.name = "Vespers"
	sun.light_color = Color("c6d7eb")
	sun.light_energy = .82
	sun.light_volumetric_fog_energy = .32
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 306
	sun.directional_shadow_split_1 = .058
	sun.directional_shadow_split_2 = .19
	sun.directional_shadow_split_3 = .52
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = .023
	sun.shadow_normal_bias = .47
	sun.light_angular_distance = 2.1 if quality==2 else 0.
	add_child(sun)
	sun.look_at(Vector3(.58,-.56,.68))
	if RenderingServer.get_rendering_device():
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().use_taa = true
