extends "res://scripts/planet_environment.gd"

signal period_changed(index: int)
const TaskLighting = preload("res://scripts/task_lighting.gd")
var photo := false
const NAMES := ["午后晴岚","落霞灯市","星河月夜","晨雾初开"]
var period := 0
var sun := DirectionalLight3D.new()
var fixtures := TaskLighting.new()
var paper_lights := preload("paper_lights.gd").new()
var last_eye := Vector3.INF
var street := 0.
var coast := 0.
var altitude_mix := 0.
var clear_city := 0.
var grove := 0.
var shadow_lift := 0.
var shadow_fov := 70.
var banks:=preload("res://scripts/scatter_banks.gd").new()
const AirCycle=preload("res://scripts/air_cycle.gd")
var weather_cycle:AirCycle
const Forest = preload("rainforest.gd")

func set_period(index: int) -> void:
	period = index
	MicroSun.direct(sun,344. if photo else 355.,shadow_lift)
	MicroSun.focus_canopy(sun,shadow_lift,shadow_fov)
	if photo and index in [0,1] and is_inside_tree():
		var lens:=get_viewport().get_camera_3d()
		if lens:MicroSun.horizon(sun,344.,lens.fov,shadow_lift,lens.far)
	if index in [2,3]:
		# Diffuse moonlight / fog have a physical penumbra.
		sun.light_angular_distance = .59 if index==2 else 1.12
		sun.shadow_blur = .84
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
	weather_cycle.baseline([.00057,.00079,.00068,.00147][index],0.)
	e.fog_light_color = Color(["9bc7d4","f09974","435a85","bfd7ce"][index])
	e.fog_light_energy = [.79,.63,.59,.92][index]
	e.glow_intensity = [.21,.34,.48,.26][index]
	e.sky.sky_material.set_shader_parameter("sunward",-dir.normalized())
	e.sky.sky_material.set_shader_parameter("hour",index)

func _ready() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("sky.gdshader")
	if photo:
		sky_mat.shader = preload("photo_sky.gdshader")
		sky_mat.set_shader_parameter("day",preload("res://worlds/jing/materials/kloppenheim_03_puresky_2k.hdr"))
		sky_mat.set_shader_parameter("evening",preload("res://worlds/jing/materials/qwantani_dusk_2_puresky_2k.hdr"))
	var style := Profile.JINGLAN_PHOTO if photo else Profile.JINGLAN
	var e := build_profile(style, 2, sky_mat, sun)
	e.ambient_light_sky_contribution = 0.76
	e.ambient_light_color = Color("a2b0bd")
	e.ambient_light_energy = 0.54
	e.tonemap_exposure = 0.82
	e.tonemap_white = 5.5
	e.fog_density = 0.00057
	e.fog_light_color = Color("9bc7d4")
	e.fog_light_energy = 0.79
	e.fog_sky_affect = 0.045
	e.fog_sun_scatter = 0.16
	e.volumetric_fog_temporal_reprojection_amount=.81
	e.volumetric_fog_sky_affect=.52
	e.volumetric_fog_detail_spread=2.25
	e.volumetric_fog_density=.0
	e.volumetric_fog_length=89.
	e.volumetric_fog_anisotropy=.51
	e.volumetric_fog_ambient_inject=.16
	e.ssao_radius = 1.25
	e.ssao_intensity = 2.8
	e.ssao_light_affect = 0.34
	e.glow_intensity = 0.21
	e.glow_hdr_threshold = 1.19
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.055
	environment = e
	weather_cycle=AirCycle.install(self,e,AirCycle.Climate.JING)
	sun.name = "CelestialLight"
	sun.light_color = Color("ffdfb1")
	sun.light_energy = 2.81
	add_child(sun)
	sun.add_to_group(&"dive_light")
	set_period(0)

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
	sky_mat.set_shader_parameter("hour",index)
	sky_mat.set_shader_parameter("sunward",from_sun)
	sky_mat.set_shader_parameter("azimuth",atan2(from_sun.x,-from_sun.z))
	e.tonemap_white = 7.5
	e.ambient_light_sky_contribution = [.75,.63,.72,.76][index]
	e.ambient_light_color = Color(["859fb9","8499bd","50637d","86a5b9"][index])
	e.ambient_light_energy = [.57,.69,.77,.64][index]
	e.fog_light_color = Color(["91adbf","c6977d","3c526d","9eb9c2"][index])
	e.fog_light_energy = [.78,.58,.47,.78][index]
	# Let the lower slopes catch the haze without bleaching ridge tops.
	e.fog_height = [17.,24.,23.,29.][index]
	e.fog_sun_scatter = [.086,.17,.04,.125][index]
	e.fog_sky_affect = .016
	e.volumetric_fog_enabled = index in [1,3] and RenderingServer.get_rendering_device()!=null
	e.volumetric_fog_albedo = Color("ece6db")
	e.volumetric_fog_length = 116.
	e.volumetric_fog_anisotropy = .55 if index==1 else .46
	e.volumetric_fog_ambient_inject = .24
	e.ssao_intensity = 2.68
	e.ssao_light_affect = .36
	e.ssao_sharpness = .87
	e.ssil_radius = 2.4
	e.ssil_intensity = .79
	# Preserve a tight halo around the wick and a quieter broad skirt.
	# The sky and reflections stay below the day threshold. Cap the
	# contribution to bloom independently of tone mapping the source.
	e.glow_intensity = [.074,.237,.334,.113][index]
	e.glow_hdr_threshold = [2.18,1.38,.94,2.03][index]
	e.glow_hdr_luminance_cap = [8.4,5.6,4.7,7.2][index]
	e.glow_hdr_scale = [2.,1.55,1.43,1.77][index]
	e.glow_normalized = false
	var levels := [.0,.0,1.,.0,1.,.0,.0] if index==0 else [.26,.47,.55,.38,.21,.094,.0]
	for i in 7: e.set_glow_level(i,levels[i])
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
	var column:float = [.000423,.00068,.00057,.00135][period]*(1.+.13*coast-.14*altitude_mix-.076*street)
	# Midday airlight over the clear city was lifting the shaded sides of
	# the distant towers almost to the luminance of the sky. Retain depth
	# attenuation and the mist layer below the walls, including at noon.
	if period==0:
		column *= 1.-.18*clear_city
		e.fog_light_energy = .78-.13*clear_city

	# Keep blue skylight in the clearings. In the sheltered hollow, the
	# lower hemisphere is earth and bounced leaf light, not open sky.
	var g: float = grove*[1.,.62,.21,.71][period]
	e.ambient_light_sky_contribution = lerpf([.75,.63,.72,.76][period],.46,g)
	var canopy_tint: Color=Color(["c2c3a3","d6ad8a","657790","aec1ae"][period])
	e.ambient_light_color=Color(["859fb9","8499bd","50637d","86a5b9"][period]).lerp(canopy_tint,g)
	e.ambient_light_energy = [.57,.69,.77,.64][period]*(1.+.46*g)
	_update_water_sky()
	e.tonemap_exposure*=1.+.24*g
	e.ssao_intensity=2.68-.84*g
	e.ssao_light_affect=.36-.16*g
	e.ssil_intensity=.79+.38*g
	e.adjustment_saturation-=.024*g
	e.adjustment_contrast-=.014*g
	# Camera-dependent baselines stay separate from the weather clock.
	e.volumetric_fog_enabled = (banks.active or period in [1,3]) and RenderingServer.get_rendering_device()!=null
	e.volumetric_fog_length = 106.-27.*g
	e.volumetric_fog_anisotropy = (.58 if period==1 else .51)-.05*g
	e.volumetric_fog_ambient_inject = .24-.085*g
	weather_cycle.baseline(column,.00039 if period==3 else (.00014 if period==1 else 0.),
		[.00047,.00097,.0008,.0011][period])
	e.volumetric_fog_albedo=Color("ece6db").lerp(Color("cdd7c3"),g)
	sun.light_volumetric_fog_energy=1.23+.54*g

func _process(dt: float) -> void:
	if not RenderingServer.get_rendering_device(): return
	var cam := get_viewport().get_camera_3d()
	if cam and not is_equal_approx(shadow_fov,cam.fov):
		shadow_fov=cam.fov
		if photo and period in [0,1]:
			MicroSun.horizon(sun,344.,shadow_fov,shadow_lift,cam.far)
		else:
			MicroSun.focus_canopy(sun,shadow_lift,shadow_fov)
	var world = get_parent()
	if not cam or not world or not "atlas" in world or world.arriving:return
	var nearby:=banks.update(self,world.atlas,world.offset,cam.global_position,0.,period)
	environment.volumetric_fog_enabled=nearby or (photo and period in [1,3])
	if not photo:return
	# The station's pool budgets near shadowed lights independently from
	# the inexpensive warm light on distant paper and windows.
	fixtures.tick_scene(world,cam,dt,2 if period in [1,2] else 1)
	paper_lights.tick(world,cam,dt,period)
	var eye := cam.global_position + Vector3(world.offset.x,0,world.offset.y)
	var p := Vector2(eye.x,eye.z)
	var site: Dictionary = world.atlas.sites[world.atlas.cell(p)]
	var local: Vector2 = (p-site.pos).abs()
	var pull := 1. if eye.distance_squared_to(last_eye)>400. else 1.-exp(-dt*2.2)
	var zone := maxf(local.x,local.y)
	var town := 1.-smoothstep(412.,526.,zone) if site.city>=0 else 1.-smoothstep(53.,86.,zone)
	var high := smoothstep(12.,97.,eye.y-world.atlas.site_y(site))
	# A two-metre near cascade would be entirely above ground in a survey.
	var clearance: float = eye.y-world.ground.height(p)
	var lift := smoothstep(5.,61.,clearance)
	if not is_equal_approx(lift,shadow_lift):
		shadow_lift=lift
		if period in [0,1]:
			MicroSun.horizon(sun,344.,shadow_fov,lift,cam.far)
	var water := 1.-smoothstep(3.,18.,eye.y)
	# Use a continuous transition across the approaches, completed before
	# crossing the atlas border. Morning haze and sunsets are unaffected.
	var approach := 1.-smoothstep(650.,985.,zone) if site.city>=0 else 0.
	var profile := Vector4(town*(1.-high),water*(1.-town),high,approach)
	var old := Vector4(street,coast,altitude_mix,clear_city)
	last_eye = eye
	var wet:=Forest.humidity(p,site)*(1.-smoothstep(9.,26.,eye.y))*smoothstep(.15,2.6,eye.y)
	if old.distance_squared_to(profile)<.000001 and absf(wet-grove)<.001: return
	grove=lerpf(grove,wet,pull)
	var value := old.lerp(profile,pull)
	street = value.x
	coast = value.y
	altitude_mix = value.z
	clear_city = value.w
	_grade()
