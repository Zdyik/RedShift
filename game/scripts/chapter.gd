class_name Chapter
extends Node3D
## Base class for a chapter: builds its world in setup(), drives objectives, exposes interactables,
## markers and radar blips to the HUD, and implements skip_step() for the automated flow test.

var game: Node            # Game director
var hud: Node             # Hud
var step := 0             # current objective index
var t := 0.0              # time since start
var env: Environment
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var lamp_shadows: Node            # LocalShadowRig, see RenderFx
var interactables: Array = []    # {pos, r, key, cb, hold, on}
var marker = null                # {pos: Vector3, label: String, dist: bool, fmt: String}
var player: Node3D               # active player node (for distance/radar)
var cam: Camera3D
var mode := "tp"                 # hud mode: tp, fly, fleet, fp, cine, none
var title_key := ""
var obj_keys: Array = []
var finished := false
var busy := false                # dialogue in progress

func setup() -> void: pass
func render_opts() -> Dictionary: return {}
func skip_step() -> void: pass
func chapter_name() -> String: return Loc.t(title_key)
func time_away() -> String: return ""

func _process(delta: float) -> void:
	t += delta
	update(delta)

func update(_d: float) -> void: pass

# ------------------------------------------------------------ objectives
func set_objectives(title: String, keys: Array) -> void:
	title_key = title; obj_keys = keys
	hud.set_objectives(title, keys)

func complete(i: int) -> void:
	hud.check(i)
	step = i + 1
	game.sfx.play("objective")

func finish() -> void:
	if finished: return
	finished = true
	game.next_chapter()

func say(seq: Array, then := Callable()) -> void:
	busy = true
	hud.run(seq, func():
		busy = false
		if then.is_valid(): then.call())

# ------------------------------------------------------------ interactables
func add_interact(pos: Vector3, key: String, cb: Callable, r := 2.2, hold := 0.0) -> Dictionary:
	var d := {"pos": pos, "r": r, "key": key, "cb": cb, "hold": hold, "on": true, "prog": 0.0}
	interactables.append(d)
	return d

## Repeatable interactable whose prompt text comes from label_fn (doors, switches, terminals, NPCs).
## pos_fn, if valid, moves the prompt with a moving thing (an NPC on a walk route).
func add_use(pos: Vector3, label_fn: Callable, cb: Callable, r := 2.0, hold := 0.0) -> Dictionary:
	var d := add_interact(pos, "p_use", cb, r, hold)
	d["repeat"] = true; d["label_fn"] = label_fn
	return d

# ------------------------------------------------------------ environment helpers
func make_env(sky_mat: Material, opts := {}) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new(); sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME if opts.get("realtime_sky", false) else Sky.PROCESS_MODE_AUTOMATIC
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = opts.get("sky_amb", 1.0)
	e.ambient_light_energy = opts.get("amb", 1.0)
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = opts.get("exposure", 1.0)
	e.tonemap_white = opts.get("white", 6.0)
	var q: int = game.quality
	e.ssao_enabled = q >= 1 and opts.get("ssao", true)
	e.ssao_radius = .87
	e.ssao_intensity = 2.12
	e.ssao_power = 1.48
	e.ssao_detail = .78
	e.ssao_sharpness = .91
	e.ssao_light_affect = .28
	e.ssao_ao_channel_affect = .16
	e.ssil_radius = 2.15
	e.ssil_intensity = 1.26
	e.ssil_sharpness = .87
	e.ssil_normal_rejection = 1.32
	e.ssr_enabled = q >= 1 and opts.get("ssr", false)
	e.ssr_max_steps = 40; e.ssr_fade_in = 0.15; e.ssr_fade_out = 2.0
	e.ssil_enabled = q >= 2 and opts.get("ssil", true)
	e.sdfgi_enabled = q >= 2 and opts.get("sdfgi", false)
	if e.sdfgi_enabled:
		e.sdfgi_use_occlusion = true; e.sdfgi_cascades = 4; e.sdfgi_min_cell_size = opts.get("sdfgi_cell", 0.2)
		e.sdfgi_energy = opts.get("sdfgi_energy", 1.0); e.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	e.glow_enabled = true
	e.glow_intensity = opts.get("glow", 0.6); e.glow_strength = 1.0; e.glow_bloom = opts.get("bloom", 0.05)
	e.glow_hdr_threshold = opts.get("glow_thr", 1.0)
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if opts.get("softlight", false) else Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7: e.set_glow_level(i, 0.0)
	e.set_glow_level(1, 0.6); e.set_glow_level(2, 0.8); e.set_glow_level(3, 1.0); e.set_glow_level(4, 0.8); e.set_glow_level(5, 0.5)
	if opts.has("fog"):
		e.volumetric_fog_enabled = q >= 1
		e.volumetric_fog_density = opts["fog"]
		e.volumetric_fog_albedo = opts.get("fog_col", Color(0.6, 0.6, 0.65))
		e.volumetric_fog_emission = opts.get("fog_emit", Color.BLACK)
		e.volumetric_fog_anisotropy = opts.get("fog_aniso", 0.6)
		e.volumetric_fog_length = opts.get("fog_len", 64.0)
		e.volumetric_fog_detail_spread = 2.0
		e.volumetric_fog_sky_affect = opts.get("fog_sky", 0.0)
		e.volumetric_fog_ambient_inject = opts.get("fog_amb", 0.2)
	if opts.has("depth_fog"):
		e.fog_enabled = true
		e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		e.fog_light_color = opts.get("depth_fog_col", Color(0.6, 0.5, 0.45))
		e.fog_density = opts["depth_fog"]
		e.fog_sky_affect = opts.get("depth_fog_sky", 0.0)
		e.fog_aerial_perspective = opts.get("aerial", 0.5)
		e.fog_sun_scatter = opts.get("sun_scatter", 0.3)
		e.fog_height = opts.get("fog_height", 0.0)
		e.fog_height_density = opts.get("fog_height_density", 0.0)
	e.adjustment_enabled = true
	e.adjustment_contrast = opts.get("contrast", 1.06)
	e.adjustment_saturation = opts.get("saturation", 1.0)
	e.adjustment_brightness = opts.get("brightness", 1.0)
	env = e
	world_env = WorldEnvironment.new(); world_env.environment = e
	var ca := CameraAttributesPractical.new()
	ca.auto_exposure_enabled = false
	if opts.has("dof_far"):
		ca.dof_blur_far_enabled = true; ca.dof_blur_far_distance = opts["dof_far"]; ca.dof_blur_far_transition = opts.get("dof_far_tr", 10.0)
		ca.dof_blur_amount = opts.get("dof_amt", 0.08)
	if opts.has("dof_near"):
		ca.dof_blur_near_enabled = true; ca.dof_blur_near_distance = opts["dof_near"]; ca.dof_blur_near_transition = opts.get("dof_near_tr", 0.3)
		ca.dof_blur_amount = opts.get("dof_amt", 0.08)
	world_env.camera_attributes = ca
	add_child(world_env)
	return e

## Auto exposure: the eye adapts between a dark bar and a floodlit hangar. Sensitivity 100 is neutral;
## the range caps how far it may darken (mn) or brighten (mx) the frame.
func set_auto_exposure(on: bool, mn := 75.0, mx := 230.0, scale := 0.4, speed := 1.4) -> void:
	if world_env == null: return
	var ca := world_env.camera_attributes as CameraAttributesPractical
	if ca == null: return
	ca.auto_exposure_enabled = on
	ca.auto_exposure_min_sensitivity = mn; ca.auto_exposure_max_sensitivity = mx
	ca.auto_exposure_scale = scale; ca.auto_exposure_speed = speed

## A soft light carried by the camera that touches only characters (render layer 5), so faces always read.
func add_char_fill(cam: Camera3D, energy := 0.55) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_cull_mask = Actor.CHAR_LAYER
	l.light_energy = energy; l.omni_range = 16.0; l.omni_attenuation = 0.6
	l.light_specular = 0.15; l.shadow_enabled = false
	l.light_color = Color(0.92, 0.95, 1.0)
	l.position = Vector3(0.4, 0.6, 0.0)
	cam.add_child(l)
	return l

func make_sun(dir_deg: Vector3, col: Color, energy := 1.0, shadow := true, max_dist := 120.0) -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = dir_deg
	s.light_color = col; s.light_energy = energy
	s.shadow_enabled = shadow and game.quality >= 0
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	s.directional_shadow_max_distance = max_dist
	s.shadow_blur = 1.0
	s.light_angular_distance = 0.6
	add_child(s)
	sun_light = s
	return s

func m(key: String) -> Material: return Mats.get_m(key)

func dist_to(p: Vector3) -> float:
	if player == null: return 0.0
	return player.global_position.distance_to(p)
