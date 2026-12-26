extends Node3D
## Blue hour on Vesper. Only the nearby street lights need real light sources.
const Plan = preload("res://scripts/vesper/plan.gd")
const HAZE := [Color("254163"),Color("995430"),Color("485888"),Color("602867"),Color("235755"),Color("804842")]
var target := HAZE[0] as Color
var env := Environment.new()
var lamps: Array[OmniLight3D] = []
var rain := MultiMeshInstance3D.new()
var water := MeshInstance3D.new()
var last := Vector2i.MAX
var key := OmniLight3D.new()

func _ready() -> void:
	var world := WorldEnvironment.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://shaders/vesper/sky.gdshader")
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("91adcd")
	env.ambient_light_energy = .34
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .94
	env.tonemap_white = 4.5
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = .72
	env.glow_hdr_threshold = 1.08
	env.glow_bloom = .023
	env.fog_enabled = true
	env.fog_density = .00382
	env.fog_light_color = Color("254163")
	env.fog_light_energy = 1.04
	env.fog_sky_affect = .15
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = .00325
	env.volumetric_fog_length = 80.
	env.volumetric_fog_albedo = Color("7baec2")
	env.volumetric_fog_ambient_inject = .18
	env.ssao_enabled = true
	env.ssao_intensity = 2.1
	env.ssao_radius = 1.6
	env.ssao_detail = .76
	env.ssao_sharpness = .79
	env.ssr_enabled = true
	env.ssr_max_steps = 90
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48.,-32.,0.)
	moon.light_color = Color("99cced")
	moon.light_energy = .32
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 105.
	add_child(moon)
	for i in 36:
		var lamp := OmniLight3D.new()
		lamp.visible = false
		lamp.light_volumetric_fog_energy = .6
		add_child(lamp)
		lamps.append(lamp)
	key.light_color = Color("95e9ff")
	key.light_energy = 1.48
	key.omni_range = 6.
	key.light_cull_mask = Actor.CHAR_LAYER
	key.light_volumetric_fog_energy = 0.
	add_child(key)
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.mesh = QuadMesh.new()
	drops.instance_count = 8600
	drops.custom_aabb = AABB(Vector3(-17.,-12.,-17.),Vector3(34.,24.,34.))
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/vesper/drizzle.gdshader")
	rain.material_override = material
	rain.multimesh = drops
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	var sea := PlaneMesh.new()
	sea.size = Vector2(3300.,3300.)
	sea.subdivide_width = 240
	sea.subdivide_depth = 240
	var ocean := ShaderMaterial.new()
	ocean.shader = preload("res://shaders/vesper/sea.gdshader")
	water.mesh = sea
	water.material_override = ocean
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.visible = false
	add_child(water)

func follow(where: Vector3, camera: Camera3D, origin: Vector2i, dt: float) -> void:
	rain.position = camera.global_position
	key.position = camera.global_position + Vector3.UP * 1.8 + camera.global_basis.x * .9
	if not env.fog_light_color.is_equal_approx(target):
		env.fog_light_color = env.fog_light_color.lerp(target,1.-exp(-dt*.45))
	var point := Vector2i(floori(where.x / 5.),floori(where.z / 5.))
	if point == last: return
	var center := Plan.cell_at(where, origin)
	rain.material_override.set_shader_parameter("courtyard",Plan.square(center))
	water.visible = maxi(absi(center.x),absi(center.y)) >= Plan.LIMIT-9
	var world := where + Plan.offset(origin)
	var inland := Plan.HALF - maxf(absf(world.x),absf(world.z))
	env.fog_sky_affect = lerpf(.98,.15,smoothstep(120.,950.,inland))
	if water.visible: water.position = Plan.offset(center-origin) + Plan.CENTRE-Vector3.UP*3.
	target = HAZE[Plan.district(center)]
	if last == Vector2i.MAX: env.fog_light_color = target
	last = point
	var slot := 0
	for x in range(-1,2):
		for z in range(-1,2):
			var c := center + Vector2i(x,z)
			if not Plan.valid(c) or Plan.square(c): continue
			var base := Plan.offset(c - origin) + Plan.CENTRE
			var district := Plan.district(c)
			for side in 4:
				var axes := Basis(Vector3.UP,side*PI*.5)
				for along: float in Plan.LAMPS:
					var top := base + axes * Vector3(along,6.9,Plan.MID-7.)
					if top.distance_squared_to(where) > 3200.: continue
					if slot + 1 >= lamps.size(): return
					var street := lamps[slot]
					street.position = top
					street.light_color = Color("ffbe70") if district in [1,5] else Color("c4eeff")
					street.light_energy = 14.
					street.omni_range = 14.
					street.visible = true
					var shop := lamps[slot + 1]
					shop.position = base + axes * Vector3(along + 4.,3.4,Plan.MID-10.9)
					shop.light_color = Plan.INK[district] if (along < 0.) == (side % 2 == 1) else Color("ff3854")
					shop.omni_range = 12.
					shop.light_energy = 11.5
					shop.visible = true
					slot += 2
	for i in range(slot, lamps.size()): lamps[i].visible = false
