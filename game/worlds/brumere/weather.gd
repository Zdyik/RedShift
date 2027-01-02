extends "res://scripts/planet_environment.gd"
const Atlas = preload("atlas.gd")
const Shed = preload("shed_works.gd")
# Clock district, furnaces, glasshouses, the high observatory and the docks.
const SMOG := [Color("778887"),Color("8c8275"),Color("71877f"),Color("75869a"),Color("708689")]
const FILL := [Color("8ca6aa"),Color("ab9e8a"),Color("89a596"),Color("8a9eb9"),Color("819da9")]
const HAZE := [.0057,.0064,.0054,.00485,.0062]
var quality := 2
var banks:=preload("res://scripts/scatter_banks.gd").new()
const AirCycle=preload("res://scripts/air_cycle.gd")
var weather_cycle:AirCycle
var mist := ShaderMaterial.new()
var key := DirectionalLight3D.new()
var last := Vector3.INF
var last_view: Camera3D
var last_spread := 1.
var lens := CameraAttributesPractical.new()
var meter_in := 0.
var focus := 6.
var target := 6.
var sampled := Vector3.INF
var last_cloud := -1
var _stations := PackedVector3Array()
var _district: Node
var _sun_colour: Color
var _sun_power: float
var _fill_power: float
var _fog_power: float
var _sun_scatter: float

# Suspended roofs have no collision body. Sample the same ellipse as
# Shed._arch in survey coordinates, even when standing on the tracks.
func canopy_height(p: Vector2) -> float:
	for city in _stations.size():
		var centre := _stations[city]
		var x := absf(p.x-centre.x)
		var z := p.y-centre.z
		if maxf(x,absf(z))>Atlas.RADIUS[city]+180.: continue
		if x<=Shed.HALF and absf(z)<=Shed.WIDTH:
			var u := z/Shed.WIDTH
			return centre.y+Shed.EAVE+Shed.RISE*sqrt(maxf(0.,1.-u*u))
		if x<9.4 and z>=19. and z<=23.6:
			return centre.y+8.+sqrt(9.83*9.83-x*x)
		if _district: return _district.awning_height(city,Vector2(p.x-centre.x,z))
		break
	return 0.

# Keep the gaslights on their existing photometry. The low stratus cuts
# the direct beam more heavily than the diffuse sky, so the warm lamps
# gain contrast in a downpour without lifting the black point indoors.
func _apply_front() -> void:
	var front := weather_cycle.front
	var lead := smoothstep(.50,.98,front.z)
	var flash := front.w
	key.light_energy = _sun_power*(1.-.34*lead-.34*front.x)+1.26*flash
	key.light_color = _sun_colour.lerp(Color("b7c9de"),.44*lead).lerp(Color("dce8ff"),flash)
	key.light_volumetric_fog_energy = _sun_scatter*(1.-.22*lead)
	environment.ambient_light_energy = _fill_power*(1.-.085*lead-.102*front.x)+.51*flash
	environment.fog_light_energy = _fog_power*(1.-.069*lead-.13*front.x+.67*flash)
	_update_water_sky()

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
			# The invisible wading limit sits above the actual seabed.
			# A submerged lens should focus on gravel, not this plane.
			if eye.y<.45 and hit and hit.collider.is_in_group(&"brumere_wading_limit"):
				query.exclude = [traveller.get_rid(),hit.rid]
				hit = physics.intersect_ray(query)
			depths.append(eye.distance_to(hit.position) if hit else 6.)
		depths.sort()
		target = clampf(depths[1],.72,6.)
	focus = target if cut else lerpf(focus,target,1.-exp(-dt*6.4))
	var weight := (1.-smoothstep(1.22,3.68,focus))*smoothstep(28.,51.,cam.fov)
	lens.dof_blur_far_enabled = weight>.008
	lens.dof_blur_far_distance = 1.02+focus*1.47
	lens.dof_blur_far_transition = 3.75+focus*2.7
	lens.dof_blur_amount = weight*.055

func track(origin: Vector2, atlas: Atlas, cam: Camera3D) -> void:
	var eye := cam.global_position
	if quality>0 and RenderingServer.get_rendering_device():
		banks.update(self,atlas,origin,eye,1.)
	# Narrow lenses over water can fit an entire shadow cascade inside
	# one tree crown. Bound that oversampling while keeping all casters,
	# the normal player view and the outer shadow distance unchanged.
	var spread := 1.
	if cam.projection==Camera3D.PROJECTION_PERSPECTIVE and cam.fov<45.:
		spread=minf(3.,tan(PI/8.)/tan(deg_to_rad(cam.fov)*.5))
	if eye.distance_squared_to(last)<.25 and cam==last_view and is_equal_approx(spread,last_spread):
		_apply_front()
		return
	last_spread=spread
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
	# Only rebuild sky irradiance on the long transition through the
	# chimney belt. Street-level weather moves in the local fog volume.
	var cloud_step := roundi(urban*48.)
	if cloud_step!=last_cloud:
		last_cloud=cloud_step
		var sky: ShaderMaterial=environment.sky.sky_material
		sky.set_shader_parameter("coal_cloud",cloud_step/48.)
		for mat in _reflectors: mat.set_shader_parameter("coal_cloud",cloud_step/48.)
	mist.set_shader_parameter("city_air",urban)
	# Continuous fields, including at the boundaries between two cities.
	var sea := Color("80979d")
	var haze := Color("86949d").lerp(sea,shore).lerp(SMOG[city],urban)
	# Past the chimney belt the ambient sky opens up. Keep mist in the
	# hollows, with more direct low sunlight through gaps in the cloud.
	# A separate bank of river mist sits in the gorge. Keep the cold
	# industrial overcast through the north throat before opening the sky
	# over the pine belt. Evaluate in survey space, including on rebase.
	var gorge := 1.-smoothstep(225.,1040.,p.distance_to(Vector2(Atlas.VIADUCT,0.)))
	var throat := 1.-smoothstep(168.,625.,p.distance_to(Atlas.SWITCH))
	var railway_air := maxf(gorge,throat*.94)
	var clearing := (1.-urban)*(1.-.57*shore)*(1.-railway_air)
	haze = haze.lerp(Color("788582"),railway_air*.87)
	mist.set_shader_parameter("ravine",gorge)
	var base := lerpf(.00535+.00085*shore,HAZE[city],urban)
	base = lerpf(base,.00216,clearing)
	base += railway_air*.0011
	# Keep a broad, cool fill on the shadow side of the brickwork. The
	# clearer air above the roofline no longer provides that grey fill.
	_fill_power = lerpf(.98-.041*urban,1.81,clearing)
	environment.ambient_light_sky_contribution = lerpf(.58+.092*urban,.41,clearing)
	environment.tonemap_exposure = lerpf(.91-.060*urban,1.09,clearing)
	environment.adjustment_saturation=.91-.079*urban
	environment.adjustment_contrast=1.061+.024*urban
	environment.glow_intensity=.163+.071*urban
	var low_air:=lerpf(.00082+.00026*urban,.00042,clearing)*(1.-.64*high)
	# Only the city deck opens. Hold the volume's integrated energy close
	# to the old value so the extra raking light doesn't bleach the mist.
	_sun_scatter = lerpf(.47+.031*urban,1.32,clearing)
	_sun_colour = Color("c6d7eb").lerp(Color("e3e5d7"),urban).lerp(Color("ffebce"),clearing)
	_sun_power = lerpf(.73+.47*urban,2.26,clearing)
	key.light_specular = lerpf(.21+.43*urban,.48,clearing)
	key.light_angular_distance = lerpf(3.9,1.05,clearing) if quality==2 else 0.
	mist.set_shader_parameter("origin",origin)
	# Tidal fog sits just above water, while the higher mist band rests
	# in hollows rather than slicing through every hill at track height.
	var ground := maxf(.0,atlas.sample(p).x)
	var floor_level := lerpf(level,minf(ground,level+24.),1.-urban)
	mist.set_shader_parameter("level",floor_level)
	mist.set_shader_parameter("haze",haze)
	environment.fog_light_color = haze
	environment.ambient_light_color = Color("9eafbe").lerp(FILL[city],urban).lerp(Color("98a5a3"),railway_air)
	# The ground fog volume already supplies the dense part at lamp height.
	# Reduce only the long uniform column through town. Preserve the actual
	# city-to-city smog ratios, the horizon and all rural / harbour weather.
	var rooftop := smoothstep(6.,84.,eye.y-level)
	var thinning := urban*lerpf(lerpf(.41,.57,rooftop),.38,high)
	weather_cycle.baseline(lerpf(base,lerpf(.00106,.00049,clearing),high)*(1.-thinning),low_air)
	# Keep steam and estuary banks in the volumetric layer. The long
	# column above houses carries less soot than the wet street canyons.
	_fog_power = .55-(.083+.076*rooftop)*urban
	_apply_front()
	environment.volumetric_fog_ambient_inject=.28+.052*urban
	environment.volumetric_fog_albedo=Color("b9ced2").lerp(Color("aebdb8"),urban)
	# Preserve the broad sky term. Actual contact silhouettes and material
	# cavities now supply the last few centimetres instead of a heavy halo.
	environment.ssao_radius = lerpf(.81,.88,urban)
	environment.ssao_intensity = lerpf(1.82,2.52,urban)
	environment.ssao_light_affect = lerpf(.22,.39,urban)
	# The original ~1 km clip plane cut through the newly retained rail spans.
	if high>.0 or cam.name==&"Survey": lens.dof_blur_far_enabled = false
	cam.far = lerpf(5.75/base,4500.,high)
	if quality>=2:
		cam.far=maxf(cam.far,lerpf(3180.,4500.,maxf(rooftop,1.-smoothstep(16.,45.,cam.fov))))
	key.directional_shadow_split_1 = lerpf(.058,.085,clearing)*spread
	key.directional_shadow_split_2 = lerpf(.19,.24,clearing)*sqrt(spread)
	key.directional_shadow_split_3 = .52*sqrt(sqrt(spread))
	key.directional_shadow_max_distance = lerpf(155.,465.,high) * (1. if quality>0 else .64)
	if quality == 2:
		# Preserve broad penumbrae in the industrial cloud bank. Switch
		# continuously to the hard key as the sky opens above the forest.
		# Reach *exactly* zero angular diameter in a clearing. Even the
		# last .018 degrees of the cloud transition cause stepped bands on
		# neighbouring blades at grazing incidence. Keep water independent.
		var sunlit := smoothstep(.22,.74,clearing)
		var distance_limit := key.directional_shadow_max_distance
		MicroSun.horizon(key,distance_limit,cam.fov,high,cam.far)
		# At water level integrate foliage over a wider PCF footprint.
		# Keep the full shadow range without a blocker search for every
		# overlapping transparent layer of spray at a natural bank.
		var water := (1.-smoothstep(.06,1.9,ground))*(1.-smoothstep(2.5,8.,absf(eye.y)))
		sunlit = maxf(sunlit,water*(1.-urban))
		key.light_angular_distance = lerpf(3.9-1.42*urban,0.,sunlit)
		key.shadow_blur = lerpf(.9,.38+4.22*water,sunlit)
		key.directional_shadow_split_1 = lerpf(key.directional_shadow_split_1*spread,.079,water*sunlit)
		key.directional_shadow_split_2 = lerpf(key.directional_shadow_split_2*sqrt(spread),.22,water*sunlit)

func _ready() -> void:
	_district = get_parent().get("district") as Node
	var atlas := get_parent().get("atlas") as Atlas
	if atlas:
		for centre: Vector2 in Atlas.CITIES:
			_stations.append(Vector3(centre.x,atlas.grade(centre.y),centre.y))
	var mat := ShaderMaterial.new()
	mat.shader = preload("twilight.gdshader")
	mat.set_shader_parameter("storm",preload("res://worlds/jing/materials/qwantani_dusk_2_puresky_2k.hdr"))
	mat.set_shader_parameter("overcast",preload("res://worlds/jing/materials/kloppenheim_03_puresky_2k.hdr"))
	var env := build_profile(Profile.BRUMERE, quality, mat, key)
	env.ambient_light_sky_contribution = .58
	env.ambient_light_color = Color("8ba2aa")
	env.ambient_light_energy = .98
	env.tonemap_exposure = .91
	env.tonemap_white = 5.2
	env.fog_density = .0054
	env.fog_light_color = Color("86989a")
	env.fog_light_energy = .55
	env.fog_sky_affect = .09
	env.fog_sun_scatter = .02
	env.volumetric_fog_density = .00128
	env.volumetric_fog_length = 182.
	env.volumetric_fog_detail_spread = 2.
	env.volumetric_fog_temporal_reprojection_amount=.82
	env.volumetric_fog_albedo = Color("b9ced2")
	env.volumetric_fog_ambient_inject = .28
	env.volumetric_fog_sky_affect = .29
	env.volumetric_fog_anisotropy = .45
	var layer := FogVolume.new()
	mist.shader = preload("fog.gdshader")
	layer.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	layer.material = mist
	add_child(layer)
	env.ssao_radius = .69
	env.ssao_intensity = 2.34
	env.ssao_power = 1.31
	env.ssao_sharpness = .88
	env.ssao_light_affect = .22
	env.ssao_detail = .87
	env.ssil_radius = 1.21
	env.ssil_intensity = 1.18
	env.ssil_sharpness = .9
	# Resolve the hot core on the two finest levels. A lower, wider
	# shoulder leaves the soot and supporting ironwork legible in fog.
	env.glow_intensity = .163
	for i in 7: env.set_glow_level(i,[.45,.67,.54,.26,.083,.0,.0][i])
	env.glow_hdr_threshold = 1.46
	env.glow_hdr_scale = 1.37
	env.glow_hdr_luminance_cap = 9.2
	env.adjustment_contrast = 1.061
	env.adjustment_saturation = .91
	environment = env
	weather_cycle=AirCycle.install(self,env,AirCycle.Climate.BRUMERE)
	var sun := key
	sun.name = "Vespers"
	sun.add_to_group(&"dive_light")
	sun.light_color = Color("c6d7eb")
	sun.light_energy = .73
	# Cloud cover spreads the bright solar reflection over a broad area.
	sun.light_specular = .135
	sun.light_volumetric_fog_energy = .32
	sun.light_angular_distance = 3.9 if quality==2 else 0.
	add_child(sun)
	sun.look_at(Vector3(.58,-.56,.68))
	if RenderingServer.get_rendering_device():
		if quality==2: camera_attributes = lens
