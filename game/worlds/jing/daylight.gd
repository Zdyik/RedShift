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
var _last_sky := Vector4.ZERO
var _baked_cover := -1.
var _sky_origin:=Vector3.INF
var _sky_epoch:=-100.

func bind_water_sky(surface:ShaderMaterial)->void:
	super.bind_water_sky(surface)
	if photo:
		_bind_clouds(surface)

func _bind_clouds(material:ShaderMaterial)->void:
	material.set_shader_parameter(&"high_billows",preload("cloud_banks.gd").billows())
	material.set_shader_parameter(&"anvil",preload("materials/sky_anvil.png"))
	material.set_shader_parameter(&"castle",preload("materials/sky_castle.png"))

# Update the visible dome through a global so camera movement does not
# trigger a full irradiance convolution each frame. Refresh the indirect
# lighting at a much lower cadence or on a long-distance move.
func _follow_sky(eye:Vector3)->void:
	RenderingServer.global_shader_parameter_set(&"jing_cloud_eye",Vector4(eye.x,eye.y,eye.z,weather_cycle.elapsed))
	var stamp:=weather_cycle.elapsed
	if absf(stamp-_sky_epoch)>22. or _sky_origin.distance_squared_to(eye)>475.*475.:
		_sky_origin=eye
		_sky_epoch=stamp
		environment.sky.sky_material.set_shader_parameter(&"sky_epoch",stamp)

# The walking collider lies below the paving and ends at the wall,
# inside the projecting eaves. Use the same district placements as the
# visible meshes. X/Z are the plan dimensions, Y is above the foundation.
const CATCHMENTS := {
	"s_road": Vector3(1.,.052,1.), "s_alley": Vector3(1.,.028,1.),
	"s_plaza": Vector3(1.,.041,1.), "s_path": Vector3(1.,.037,1.),
	"gate": Vector3(26.5,12.26,12.5), "arch": Vector3(16.6,8.88,4.96),
	"pavilion": Vector3(9.6,4.42,9.6), "hall": Vector3(27.4,6.8,19.4),
	"shop": Vector3(11.74,7.8,10.91), "house": Vector3(9.16,4.12,9.91),
}
var _rain_bounds := Rect2()
var _catchments: Array[Transform3D] = []

# Four cardinal avenues share the same profile and foundation. Give the
# rain shader their common centre in the same reduced frame as the drops.
func avenue_profile(eye_xz: Vector2, origin: Vector2) -> Vector4:
	if not photo: return Vector4.ZERO
	var world = get_parent()
	var site: Dictionary = world.atlas.sites[world.atlas.cell(eye_xz+origin)]
	if site.city<0: return Vector4.ZERO
	var centre: Vector2 = site.pos-origin+origin.posmod(192.)
	return Vector4(centre.x,centre.y,world.atlas.site_y(site),site.style+1.)

func catchment_height(p: Vector2, h: float) -> float:
	if not _rain_bounds.has_point(p):
		_collect_roofs(p)
	var probe := Vector3(p.x,0.,p.y)
	for area in _catchments:
		if h>=area.origin.y: continue
		var local := area*probe
		if absf(local.x)<=.5 and absf(local.z)<=.5:
			h=area.origin.y
	return h

func _collect_roofs(p: Vector2) -> void:
	_catchments.clear()
	var world = get_parent()
	if not world or not "district" in world or world.arriving: return
	# A 64 m cache around the 24 m rain volume. Retain only intersecting
	# surfaces, including plazas whose centre is two pages away. All
	# coordinates stay in atlas metres over 512 m origin shifts.
	_rain_bounds=Rect2(p-Vector2(32.,32.),Vector2(64.,64.))
	var pages: Dictionary = world.district.pages
	var centre := Vector2i((p/64.).floor())
	for z in range(centre.y-2,centre.y+3):
		for x in range(centre.x-2,centre.x+3):
			var key := Vector2i(x,z)
			if not pages.has(key): continue
			for item: Array in pages[key]:
				if not CATCHMENTS.has(item[0]): continue
				var pose: Transform3D = item[2]
				pose.origin += Vector3(x*64.,0.,z*64.)
				var size: Vector3 = CATCHMENTS[item[0]]
				var bx := pose.basis.x*size.x
				var bz := pose.basis.z*size.z
				var half := (bx.abs()+bz.abs())*.5
				if absf(pose.origin.x-p.x)>32.+half.x or absf(pose.origin.z-p.y)>32.+half.z: continue
				# Pack local X/Z bounds and world height in a single
				# transform to avoid per-drop geometry or atlas lookups.
				var plane := Transform3D(Basis(bx,Vector3.UP,bz),pose.origin).affine_inverse()
				plane.origin.y=pose.origin.y+pose.basis.y.y*size.y
				_catchments.append(plane)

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
	var e := environment
	weather_cycle.baseline([.00057,.00079,.00068,.00147][index],0.)
	e.glow_intensity = [.21,.34,.48,.26][index]
	e.sky.sky_material.set_shader_parameter("sunward",-dir.normalized())
	e.sky.sky_material.set_shader_parameter("hour",index)
	_weather_light(true)

func _ready() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("sky.gdshader")
	if photo:
		sky_mat.shader = preload("photo_sky.gdshader")
		sky_mat.set_shader_parameter("day",preload("res://worlds/jing/materials/kloppenheim_03_puresky_2k.hdr"))
		sky_mat.set_shader_parameter("evening",preload("res://worlds/jing/materials/qwantani_dusk_2_puresky_2k.hdr"))
	_bind_clouds(sky_mat)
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
	sky_mat.set_shader_parameter("hour",index)
	sky_mat.set_shader_parameter("sunward",from_sun)
	sky_mat.set_shader_parameter("azimuth",atan2(from_sun.x,-from_sun.z))
	e.tonemap_white = 7.5
	# Let the lower slopes catch the haze without bleaching ridge tops.
	e.fog_height = [17.,24.,23.,29.][index]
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

	# Keep blue skylight in the clearings. In the sheltered hollow, the
	# lower hemisphere is earth and bounced leaf light, not open sky.
	var g: float = grove*[1.,.62,.21,.71][period]
	_weather_light(true)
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
	weather_cycle.high_ground=altitude_mix
	weather_cycle.baseline(column,.00039 if period==3 else (.00014 if period==1 else 0.),
		[.00047,.00097,.0008,.0011][period])
	e.volumetric_fog_albedo=Color("ece6db").lerp(Color("cdd7c3"),g)
	sun.light_volumetric_fog_energy=1.23+.54*g

# Recompute from the period and local canopy, never from last frame's
# weathered values. A stationary observer still sees the sun go behind
# cloud and a lightning pulse reaches shaded areas via diffuse skylight.
func _weather_light(force := false) -> void:
	var front := weather_cycle.front
	var state := Vector4(front.x,weather_cycle.wind.z,front.z,front.w)
	if not force and _last_sky.distance_squared_to(state)<.000004: return
	_last_sky=state
	var rain := state.x
	var flakes := state.y
	var flash := state.w
	var cloud := smoothstep(.22,.99,state.z)
	var e := environment
	# The visible sky and river read continuous globals. Refilter the
	# expensive environment map only for sustained changes in cloud cover.
	if absf(_baked_cover-cloud)>.055:
		_baked_cover=cloud
		e.sky.sky_material.set_shader_parameter(&"baked_cover",cloud)
	var g: float = grove*[1.,.62,.21,.71][period] if photo else 0.
	var solar: float = [3.47,2.88,.34,1.64][period] if photo else [2.81,2.17,.58,1.54][period]
	var direct := Color(["fff2df","ffc28b","b7cef0","ffe6c9"][period] if photo else ["ffdfb1","ff9656","a0c7ff","ffddae"][period])
	var tint := Color(["859fb9","8499bd","50637d","86a5b9"][period] if photo else ["a2b0bd","c9a3ac","658bc7","c4dacf"][period])
	var fill: float = [.57,.69,.77,.64][period] if photo else [.54,.48,.32,.59][period]
	var sky: float = [.75,.63,.72,.76][period] if photo else .76
	var mist := Color(["91adbf","c6977d","3c526d","9eb9c2"][period] if photo else ["9bc7d4","f09974","435a85","bfd7ce"][period])
	var haze: float = [.78-.13*clear_city,.58,.47,.78][period] if photo else [.79,.63,.59,.92][period]
	var scatter: float = [.086,.17,.04,.125][period] if photo else .16
	var overcast := Color(["a9bbca","9c959b","516683","b6c4cc"][period])
	var strike := Color("dfecff")
	sun.light_color=direct.lerp(overcast,.51*cloud).lerp(strike,flash)
	sun.light_energy=solar*(1.-.91*cloud)*(1.-.49*rain)+.79*flash
	sun.shadow_opacity=1.-.45*cloud
	tint=tint.lerp(Color(["c2c3a3","d6ad8a","657790","aec1ae"][period]),g)
	e.ambient_light_color=tint.lerp(overcast,cloud*(.87-.39*g)).lerp(strike,flash)
	e.ambient_light_energy=fill*(1.+.46*g)*(1.+.17*cloud-.32*rain+.15*flakes)+.63*flash
	e.ambient_light_sky_contribution=lerpf(sky,.46,g)*(1.-.21*cloud)*(1.-.72*flash)
	e.fog_light_color=mist.lerp(overcast,.79*cloud).lerp(strike,.67*flash)
	e.fog_light_energy=haze*(1.-.22*cloud-.21*rain+.23*flakes)+.43*flash
	e.fog_sun_scatter=scatter*(1.-.94*cloud)
	_update_water_sky()

func _process(dt: float) -> void:
	_weather_light()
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
	_follow_sky(cam.global_position+Vector3(world.offset.x,0.,world.offset.y))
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
