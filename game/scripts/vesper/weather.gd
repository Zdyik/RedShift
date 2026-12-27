extends Node3D
## Blue hour on Vesper. Only the nearby street lights need real light sources.
const Plan = preload("res://scripts/vesper/plan.gd")
const HAZE := [Color("445066"),Color("765342"),Color("4f5b75"),Color("594459"),Color("395355"),Color("69554b")]
var target := HAZE[0] as Color
var env := Environment.new()
var lamps: Array[Light3D] = []
var quality := 2
var shelter := 0.
var was_indoors := false
var plaza := 0.
var high := 0.
var rain := MultiMeshInstance3D.new()
var water := MeshInstance3D.new()
var last := Vector2i.MAX
var key := OmniLight3D.new()

func _ready() -> void:
	var world := WorldEnvironment.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://shaders/vesper/sky.gdshader")
	sky_material.set_shader_parameter("night",preload("res://assets/vesper/modern_buildings_night_2k.hdr"))
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256 if quality > 0 else Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9bbcc")
	env.ambient_light_energy = .29
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 7.5
	env.adjustment_enabled = true
	env.adjustment_saturation = .96
	env.adjustment_contrast = 1.065
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = .24
	env.glow_hdr_threshold = 1.18
	env.glow_bloom = .006
	env.fog_enabled = true
	env.fog_density = .00425
	env.fog_light_color = target
	env.fog_light_energy = 1.04
	env.fog_sky_affect = .15
	env.volumetric_fog_enabled = quality > 0
	env.volumetric_fog_length = 64.
	env.volumetric_fog_albedo = Color("a8bcca")
	env.volumetric_fog_ambient_inject = .11
	env.ssao_enabled = quality > 0
	# Contacts which can disappear behind the camera are handled on the
	# receiver. Keep the screen-space term short; preserve direct highlights.
	env.ssao_intensity = 2.17
	env.ssao_light_affect = .29
	env.ssao_detail = .94
	env.ssao_sharpness = .85
	env.ssil_enabled = quality >= 2
	env.ssil_radius = 1.21
	env.ssil_intensity = 1.04
	env.ssr_enabled = quality > 0
	env.ssr_max_steps = 90
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48.,-32.,0.)
	moon.light_color = Color("b7d6ed")
	moon.light_energy = .46
	moon.light_angular_distance = 1.3
	moon.shadow_enabled = true
	moon.shadow_bias = .027
	moon.shadow_normal_bias = .76
	moon.directional_shadow_max_distance = 105.
	add_child(moon)
	# Downward road luminaires alternate with warm or coloured shop spill.
	for i in 36:
		var lamp: Light3D
		if i%2 == 0:
			var cone := SpotLight3D.new()
			cone.spot_angle = 61.
			cone.spot_angle_attenuation = .88
			cone.spot_range = 17.
			cone.spot_attenuation = 1.51
			cone.shadow_bias = .018
			cone.shadow_normal_bias = .32
			cone.shadow_blur = 1.25
			lamp = cone
		else:
			var spill := OmniLight3D.new()
			spill.omni_range = 11.
			spill.shadow_bias = .021
			spill.shadow_normal_bias = .39
			spill.shadow_blur = 1.18
			lamp = spill
		lamp.visible = false
		lamp.light_specular = .48 if i%2 == 0 else .37
		lamp.light_size = .21 if i%2 == 0 else .48
		lamp.light_volumetric_fog_energy = .98 if i%2 == 0 else .28
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 33.
		lamp.distance_fade_length = 14.
		lamp.distance_fade_shadow = 12.
		add_child(lamp)
		lamps.append(lamp)
	key.light_color = Color("95e9ff")
	key.light_energy = .74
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

func follow(where: Vector3, camera: Camera3D, origin: Vector2i, dt: float, indoor: bool) -> void:
	rain.position = camera.global_position
	key.position = camera.global_position + Vector3.UP * 1.8 + camera.global_basis.x * .9
	var center := Plan.cell_at(where, origin)
	# Short adaptation when stepping through a doorway, longer across a square.
	# Keep a veil beyond the windows even when the nearby air is clear.
	var instant := last == Vector2i.MAX and not indoor
	shelter = lerpf(shelter,float(indoor),1.-exp(-dt*5.))
	plaza = lerpf(plaza,float(Plan.square(center)),1. if instant else 1.-exp(-dt*1.8))
	high = smoothstep(28.,155.,camera.global_position.y)
	env.tonemap_exposure = 1.17 + .19*plaza + .15*shelter - .11*high
	env.ambient_light_color = Color("a9bbcc").lerp(Color("cfcbc3"),shelter)
	env.ambient_light_energy = .265 + .045*plaza - .072*shelter
	env.glow_intensity = .465-.285*shelter
	env.ssao_radius = .58-.21*shelter+.135*plaza
	env.fog_density = .00355-.00117*high-.00136*shelter
	env.volumetric_fog_density = .00445*(1.-.96*shelter)*(1.-.65*high)
	if not env.fog_light_color.is_equal_approx(target):
		env.fog_light_color = env.fog_light_color.lerp(target,1.-exp(-dt*.45))
	var point := Vector2i(floori(where.x / 3.),floori(where.z / 3.))
	if point == last and indoor == was_indoors: return
	was_indoors = indoor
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
	var nearest: Array[Light3D] = []
	var shop_key: Light3D
	var best := 10.5*10.5
	for x in range(-1,2):
		for z in range(-1,2):
			var c := center + Vector2i(x,z)
			if not Plan.valid(c) or Plan.square(c): continue
			var base := Plan.offset(c - origin) + Plan.CENTRE
			var district := Plan.district(c)
			for side in 4:
				var axes := Basis(Vector3.UP,side*PI*.5)
				for along: float in Plan.LAMPS:
					var top := base + axes * Vector3(along,6.88,Plan.MID-6.97)
					if top.distance_squared_to(where) > 3200.: continue
					if slot + 1 >= lamps.size(): break
					var street := lamps[slot]
					street.position = top
					street.basis = Basis.looking_at((Vector3.DOWN+axes.z*.19).normalized(),axes.z)
					street.light_color = Color("ffd399") if district in [1,5] else Color("d9f2ff")
					street.light_energy = 10.
					if quality==2 and not indoor and top.distance_squared_to(where)<484.: nearest.append(street)
					street.visible = true
					var shop := lamps[slot + 1]
					shop.position = base + axes * Vector3(along + 4.,3.35,Plan.MID-11.48)
					var hue: Color = Plan.INK[district] if (along < 0.) == (side % 2 == 1) else Color("ff624d")
					shop.light_color = hue.lerp(Color("ffdfb6"),.18)
					shop.light_energy = 6.4
					shop.visible = true
					var distance := shop.position.distance_squared_to(where)
					if quality==2 and not indoor and distance<best:
						best = distance
						shop_key = shop
					slot += 2
	for i in range(slot, lamps.size()): lamps[i].visible = false
	nearest.sort_custom(func(a,b): return a.position.distance_squared_to(where)<b.position.distance_squared_to(where))
	for i in range(0,lamps.size(),2):
		var index := nearest.find(lamps[i])
		lamps[i].shadow_enabled = index>=0 and index<2
		# Only the nearest coloured spill is allowed a cubemap.
		lamps[i+1].shadow_enabled = lamps[i+1]==shop_key
