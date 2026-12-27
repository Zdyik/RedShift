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
var lens := CameraAttributesPractical.new()
var meter_in := 0.
var focus := 6.
var target := 6.
var sampled := Vector3.INF

# A broad depth of field for navigation. Only pull focus for a subject
# occupying the middle of the frame, never a thin post crossing one ray.
func meter(cam: Camera3D, traveller: CharacterBody3D, dt: float) -> void:
	if not cam or not RenderingServer.get_rendering_device(): return
	var eye := cam.global_position
	var cut := eye.distance_squared_to(sampled)>16.
	meter_in -= dt
	if meter_in<=0. or cut:
		sampled = eye
		meter_in = .104
		var depths := PackedFloat32Array()
		var physics := traveller.get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(eye,eye-cam.global_basis.z*6.,1,[traveller.get_rid()])
		for x: float in [-.109,0.,.109]:
			query.to = eye+(x*cam.global_basis.x-cam.global_basis.z)*6.
			var hit := physics.intersect_ray(query)
			depths.append(eye.distance_to(hit.position) if hit else 6.)
		depths.sort()
		target = clampf(depths[1],.72,6.)
	focus = target if cut else lerpf(focus,target,1.-exp(-dt*6.4))
	var weight := 1.-smoothstep(1.22,3.68,focus)
	lens.dof_blur_far_enabled = weight>.008
	lens.dof_blur_far_distance = 1.02+focus*1.47
	lens.dof_blur_far_transition = 3.75+focus*2.7
	lens.dof_blur_amount = weight*.055

func track(origin: Vector2, atlas: Atlas, cam: Camera3D) -> void:
	var eye := cam.global_position
	if eye.distance_squared_to(last)<.25 and cam==last_view: return
	if cam!=last_view: sampled = Vector3.INF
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
	# Past the chimney belt the ambient sky opens up. Keep mist in the
	# hollows, with more direct low sunlight through gaps in the cloud.
	var clearing := (1.-urban)*(1.-.57*shore)
	var base := lerpf(.00535+.00085*shore,HAZE[city],urban)
	base = lerpf(base,.00216,clearing)
	environment.ambient_light_energy = lerpf(.98,1.81,clearing)
	environment.ambient_light_sky_contribution = lerpf(.58,.41,clearing)
	environment.tonemap_exposure = lerpf(.91,1.09,clearing)
	environment.volumetric_fog_density = lerpf(.00128,.00082,clearing)
	key.light_color = Color("c6d7eb").lerp(Color("ffebce"),clearing)
	key.light_energy = lerpf(.73,2.26,clearing)
	key.light_specular = lerpf(.135,.48,clearing)
	key.light_angular_distance = lerpf(3.9,1.05,clearing) if quality==2 else 0.
	mist.set_shader_parameter("origin",origin)
	# Tidal fog sits just above water, while the higher mist band rests
	# in hollows rather than slicing through every hill at track height.
	var ground := maxf(.0,atlas.sample(p).x)
	var floor_level := lerpf(level,minf(ground,level+24.),1.-urban)
	mist.set_shader_parameter("level",floor_level)
	mist.set_shader_parameter("haze",haze)
	environment.fog_light_color = haze
	environment.ambient_light_color = Color("9eafbe").lerp(FILL[city],urban)
	environment.fog_density = lerpf(base,lerpf(.00106,.00049,clearing),high)
	# Preserve the broad sky term. Actual contact silhouettes and material
	# cavities now supply the last few centimetres instead of a heavy halo.
	environment.ssao_radius = lerpf(.81,.51,urban)
	environment.ssao_intensity = lerpf(1.82,2.06,urban)
	# The on-foot far plane is beyond five extinction lengths. Retain long
	# sight lines when the survey camera climbs out of low cloud.
	if high>.0 or cam.name==&"Survey": lens.dof_blur_far_enabled = false
	cam.far = lerpf(5.75/base,4500.,high)
	key.directional_shadow_split_1 = lerpf(.058,.085,clearing)
	key.directional_shadow_split_2 = lerpf(.19,.24,clearing)
	key.directional_shadow_max_distance = lerpf(155.,465.,high) * (1. if quality>0 else .64)

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("twilight.gdshader")
	mat.set_shader_parameter("storm",preload("res://worlds/jing/materials/qwantani_dusk_2_puresky_2k.hdr"))
	mat.set_shader_parameter("overcast",preload("res://worlds/jing/materials/kloppenheim_03_puresky_2k.hdr"))
	env.sky.sky_material = mat
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = .58
	env.ambient_light_color = Color("8ba2aa")
	env.ambient_light_energy = .98
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = .91
	env.tonemap_white = 5.2
	env.fog_enabled = true
	env.fog_density = .0054
	env.fog_light_color = Color("86989a")
	env.fog_light_energy = .55
	env.fog_sky_affect = .09
	env.fog_sun_scatter = .02
	env.volumetric_fog_enabled = quality>=1
	env.volumetric_fog_density = .00128
	env.volumetric_fog_length = 182.
	env.volumetric_fog_detail_spread = 2.
	env.volumetric_fog_albedo = Color("b9ced2")
	env.volumetric_fog_ambient_inject = .28
	env.volumetric_fog_sky_affect = .29
	env.volumetric_fog_anisotropy = .45
	var layer := FogVolume.new()
	mist.shader = preload("fog.gdshader")
	layer.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	layer.material = mist
	add_child(layer)
	env.ssao_enabled = true
	env.ssao_radius = .69
	env.ssao_intensity = 2.34
	env.ssao_power = 1.31
	env.ssao_sharpness = .88
	env.ssao_light_affect = .22
	env.ssao_detail = .87
	env.ssil_enabled = quality>=2
	env.ssil_radius = 1.21
	env.ssil_intensity = 1.18
	env.ssil_sharpness = .9
	env.glow_enabled = true
	env.glow_intensity = .18
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7: env.set_glow_level(i,[.26,.52,.73,.42,.19,.0,.0][i])
	env.glow_hdr_threshold = 1.68
	env.ssr_enabled = quality>=1
	env.ssr_fade_in = .09
	env.ssr_fade_out = 2.65
	env.ssr_max_steps = 64 if quality>=2 else 24
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.061
	env.adjustment_saturation = .91
	environment = env
	var sun := key
	sun.name = "Vespers"
	sun.light_color = Color("c6d7eb")
	sun.light_energy = .73
	# Cloud cover spreads the bright solar reflection over a broad area.
	sun.light_specular = .135
	sun.light_volumetric_fog_energy = .32
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 306
	sun.directional_shadow_split_1 = .058
	sun.directional_shadow_split_2 = .19
	sun.directional_shadow_split_3 = .52
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = .023
	sun.shadow_normal_bias = .47
	sun.light_angular_distance = 3.9 if quality==2 else 0.
	add_child(sun)
	sun.look_at(Vector3(.58,-.56,.68))
	if RenderingServer.get_rendering_device():
		if quality==2: camera_attributes = lens
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().use_taa = true
