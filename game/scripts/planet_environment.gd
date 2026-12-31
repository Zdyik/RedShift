extends WorldEnvironment
## Shared surface lighting and native viewport state. Each destination owns a
## fresh sky, environment and light. Its weather may animate these afterwards.
## The viewport survives change_scene_to_file(), unlike the environment.
enum Profile { VESPER, JINGLAN, JINGLAN_PHOTO, BRUMERE }

var _profile: Profile
var _detail: int
var _bound := false
var _old_taa: bool
var _old_msaa: Viewport.MSAA
var _old_screen: Viewport.ScreenSpaceAA
var _old_lod: float
var _old_mode: Viewport.Scaling3DMode
var _old_scale: float
var _old_sharpness: float
var _response: CompositorEffect
var _key_light: DirectionalLight3D
const FarContacts = preload("res://scripts/contact_horizon.gd")
var _contacts: FarContacts
var _reflectors: Array[ShaderMaterial] = []
const MicroSun = preload("res://scripts/micro_sun.gd")

# Default to full-resolution reconstruction. The optional scale is shared
# with the outdoor station camera and never scales the HUD.
static func reconstruction_scale()->float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("render_scale="):
			var value:=arg.trim_prefix("render_scale=")
			if value.is_valid_float():return clampf(value.to_float(),.5,1.)
	return 1.

# Transparent water sees a different point than the opaque GI buffer at
# the same pixel. Share the actual sky textures and clock with its shader.
func bind_water_sky(surface: ShaderMaterial) -> void:
	var sky_material: ShaderMaterial = environment.sky.sky_material
	var maps := [&"storm",&"overcast"] if _profile==Profile.BRUMERE else [&"day",&"evening"]
	for key in maps:
		surface.set_shader_parameter(key, sky_material.get_shader_parameter(key))
	_reflectors.append(surface)
	_update_water_sky()

func _update_water_sky() -> void:
	if _reflectors.is_empty(): return
	var sky_material: ShaderMaterial = environment.sky.sky_material
	var colour := environment.ambient_light_color.srgb_to_linear()
	var tint := Vector3(colour.r,colour.g,colour.b)*environment.ambient_light_energy
	# Broad diffuse fill for water and foam. Specular misses follow the
	# direction of each reflected ray, independently of this diffuse term.
	var dome := Vector3(.10,.13,.16)
	if _profile==Profile.JINGLAN_PHOTO:
		var hour: int = sky_material.get_shader_parameter(&"hour")
		dome = [Vector3(.48,.56,.68),Vector3(.27,.18,.15),Vector3(.019,.034,.065),Vector3(.43,.49,.55)][hour]
	var fill := tint.lerp(dome,environment.ambient_light_sky_contribution)
	for surface in _reflectors:
		surface.set_shader_parameter(&"water_fill",fill)
		if _profile==Profile.JINGLAN_PHOTO:
			for key in [&"hour",&"sunward",&"azimuth"]:
				surface.set_shader_parameter(key,sky_material.get_shader_parameter(key))

func build_profile(kind: Profile, detail: int, sky_material: ShaderMaterial,
		source: DirectionalLight3D) -> Environment:
	_profile = kind
	_detail = detail
	_key_light = source
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	# The HDR sky is also the fallback for off-screen and missed rays.
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	if kind == Profile.VESPER:
		env.sky.radiance_size = Sky.RADIANCE_SIZE_256 if detail > 0 else Sky.RADIANCE_SIZE_128
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	else:
		env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if kind == Profile.JINGLAN else Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.glow_enabled = true
	env.fog_enabled = true
	env.ssao_enabled = kind != Profile.VESPER or detail > 0
	env.ssil_enabled = detail >= 2 and kind != Profile.JINGLAN
	env.ssr_enabled = detail > 0
	match kind:
		Profile.VESPER:
			env.ssr_max_steps = 90
			env.volumetric_fog_enabled = detail > 0
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		Profile.BRUMERE:
			env.ssr_max_steps = 64 if detail >= 2 else 24
			env.ssr_fade_in = .09
			env.ssr_fade_out = 2.65
			env.volumetric_fog_enabled = detail > 0
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		Profile.JINGLAN, Profile.JINGLAN_PHOTO:
			# Jinglan schedules fog for local banks and its four periods.
			env.ssr_max_steps = 86 if kind == Profile.JINGLAN_PHOTO else 56
	_set_shadows(source, kind)
	if is_inside_tree(): _bind_viewport()
	return env

static func _set_shadows(source: DirectionalLight3D, kind: Profile) -> void:
	source.shadow_enabled = true
	match kind:
		Profile.VESPER:
			source.shadow_bias = .027
			source.shadow_normal_bias = .76
			source.directional_shadow_max_distance = 105.
		Profile.BRUMERE:
			source.shadow_bias = .023
			source.shadow_normal_bias = .47
			source.directional_shadow_max_distance = 306.
			source.directional_shadow_split_1 = .058
			source.directional_shadow_split_2 = .19
			source.directional_shadow_split_3 = .52
			source.directional_shadow_blend_splits = true
		Profile.JINGLAN, Profile.JINGLAN_PHOTO:
			var natural := kind == Profile.JINGLAN_PHOTO
			source.shadow_bias = .017 if natural else .035
			source.shadow_normal_bias = .32 if natural else .78
			source.directional_shadow_max_distance = 344. if natural else 355.
			source.directional_shadow_fade_start = .81
			source.directional_shadow_split_1 = .034 if natural else .085
			source.directional_shadow_split_2 = .121 if natural else .22
			source.directional_shadow_split_3 = .37 if natural else .51
			source.directional_shadow_blend_splits = true

func _enter_tree() -> void:
	# A preconfigured environment (Vesper), or an instance being reattached.
	if environment: _bind_viewport()

func _bind_viewport() -> void:
	if _bound: return
	if _profile != Profile.VESPER and not RenderingServer.get_rendering_device(): return
	preload("res://scripts/local_air.gd").resolution(_detail)
	var vp := get_viewport()
	_old_taa = vp.use_taa
	_old_msaa = vp.msaa_3d
	_old_screen = vp.screen_space_aa
	_old_lod = vp.mesh_lod_threshold
	_old_mode = vp.scaling_3d_mode
	_old_scale = vp.scaling_3d_scale
	_old_sharpness = vp.fsr_sharpness
	_bound = true
	# Use the same settings as a standalone launch, regardless of which
	# station or planet used the root viewport on the preceding frame.
	vp.mesh_lod_threshold = ProjectSettings.get_setting("rendering/mesh_lod/lod_change/threshold_pixels", 1.)
	var medium := _profile == Profile.VESPER and _detail == 1
	vp.msaa_3d = Viewport.MSAA_2X if medium else Viewport.MSAA_DISABLED
	var temporal := _detail >= 2 and not vp.transparent_bg and RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == "forward_plus"
	vp.use_taa = not temporal and (_profile != Profile.VESPER or _detail >= 2)
	if temporal:
		vp.mesh_lod_threshold = .72
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.scaling_3d_scale = reconstruction_scale()
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		vp.fsr_sharpness = .68
		if not compositor: compositor = Compositor.new()
		if not _response:
			_response = preload("res://scripts/micro_response.gd").new()
			_contacts = FarContacts.new()
			RenderingServer.frame_pre_draw.connect(_sync_contacts)
			var passes := compositor.compositor_effects
			passes.append(_contacts)
			passes.append(_response)
			compositor.compositor_effects = passes
	elif _profile in [Profile.JINGLAN, Profile.JINGLAN_PHOTO]:
		vp.screen_space_aa = ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa", Viewport.SCREEN_SPACE_AA_DISABLED)
	else:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if medium else Viewport.SCREEN_SPACE_AA_DISABLED

func _sync_contacts() -> void:
	if _contacts:
		_contacts.sync(_key_light,.21 if _profile==Profile.BRUMERE else .26)

func _exit_tree() -> void:
	if not _bound: return
	preload("res://scripts/local_air.gd").restore_resolution()
	var vp := get_viewport()
	vp.scaling_3d_mode = _old_mode
	vp.scaling_3d_scale = _old_scale
	vp.fsr_sharpness = _old_sharpness
	if _response:
		RenderingServer.frame_pre_draw.disconnect(_sync_contacts)
		var passes := compositor.compositor_effects
		passes.erase(_contacts)
		_contacts = null
		passes.erase(_response)
		compositor.compositor_effects = passes
		_response = null
	vp.msaa_3d = _old_msaa
	vp.use_taa = _old_taa
	vp.screen_space_aa = _old_screen
	vp.mesh_lod_threshold = _old_lod
	_bound = false
