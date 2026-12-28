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

func build_profile(kind: Profile, detail: int, sky_material: ShaderMaterial,
		source: DirectionalLight3D) -> Environment:
	_profile = kind
	_detail = detail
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
			# Jinglan schedules volume fog with its four periods of day.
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
	var vp := get_viewport()
	_old_taa = vp.use_taa
	_old_msaa = vp.msaa_3d
	_old_screen = vp.screen_space_aa
	_old_lod = vp.mesh_lod_threshold
	_bound = true
	# Use the same settings as a standalone launch, regardless of which
	# station or planet used the root viewport on the preceding frame.
	vp.mesh_lod_threshold = ProjectSettings.get_setting("rendering/mesh_lod/lod_change/threshold_pixels", 1.)
	var medium := _profile == Profile.VESPER and _detail == 1
	vp.msaa_3d = Viewport.MSAA_2X if medium else Viewport.MSAA_DISABLED
	vp.use_taa = _profile != Profile.VESPER or _detail >= 2
	if _profile in [Profile.JINGLAN, Profile.JINGLAN_PHOTO]:
		vp.screen_space_aa = ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa", Viewport.SCREEN_SPACE_AA_DISABLED)
	else:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if medium else Viewport.SCREEN_SPACE_AA_DISABLED

func _exit_tree() -> void:
	if not _bound: return
	var vp := get_viewport()
	vp.msaa_3d = _old_msaa
	vp.use_taa = _old_taa
	vp.screen_space_aa = _old_screen
	vp.mesh_lod_threshold = _old_lod
	_bound = false
