extends Node3D
## The opening's inbound orbit, framed from behind Kestrel's starboard quarter.
## Nothing on the title needs a station, a playable cabin or a running chapter.

const FRAME_ASPECT := 16.0 / 9.0
const ORBIT_RADIUS := 20000.0
const EYE := Vector3(63, 26, 121)

var game: Node
var ship: Vessel
var cam := Camera3D.new()
var parallax := Vector2.ZERO
var tt := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_orbit()
	# The orbit shot never boards the ship. Skip its walkable collision mesh.
	ship = Vessel.new()
	ship.build(game, false, null, false)
	ship.rotation_degrees = Vector3(-9.5, -10, 0)
	ship.set_interior_lights(false)
	ship.set_physics_process(false)
	ship.base_throttle = 0.3
	ship.drive_power = ship.base_throttle
	add_child(ship)
	ship.set_mode("flight", true)
	cam.cull_mask = Vessel.OUTSIDE_MASK
	cam.near = 1.0
	cam.far = 60000.0
	add_child(cam)
	_frame()
	cam.make_current()

func _orbit() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = Mats.sm("sky_space", {
		"neb_a": Color(0.08, 0.14, 0.32), "neb_b": Color(0.3, 0.12, 0.25),
		"neb_amt": 0.72, "star_amt": 1.55, "band_dir": Vector3(-0.3, 0.9, 0.3),
		"sun_size": 0.006, "sun_glow": 2.0,
	})
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.4
	env.ambient_light_energy = 0.25
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_color_correction = RenderFx.lut(RenderFx.GRADES.camera)
	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_hdr_threshold = 1.7
	env.glow_bloom = 0.006
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	Mats.lens_response(env)
	# Camera-local environment also works on the frame we return from a chapter.
	cam.environment = env

	var sun := DirectionalLight3D.new()
	var heading := Basis(Vector3.UP, atan2(-1900.0, 7200.0))
	var sunlight := heading * Vector3(-0.42, 0.36, 0.83).normalized()
	sun.basis = Basis.looking_at(-sunlight, Vector3.UP)
	sun.light_color = Color(1.0, 0.86, 0.7)
	sun.light_energy = 3.2
	sun.light_specular = 0.34
	sun.light_angular_distance = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 235.0
	sun.shadow_caster_mask = Vessel.OUTSIDE_MASK
	sun.shadow_bias = 0.03
	add_child(sun)
	var bounce := DirectionalLight3D.new()
	bounce.rotation_degrees = Vector3(70, 20, 0)
	bounce.light_color = Color(0.45, 0.62, 0.9)
	bounce.light_specular = 0.0
	bounce.light_energy = 0.35
	add_child(bounce)

	# Rebase the planet to the ship at the opening fly-by. The cloud layer
	# moves in the orbit shader, so neither object needs unbounded travel.
	var center := Vector3(215, -22560, -6100)
	var light := (sunlight + Vector3.UP * 0.42).normalized()
	var ground := Mats.sm("ch01_orbit", {"sun_dir": light})
	var haze := Mats.sm("planet_atmo", {"sun_dir": light, "inner": 1.0 / 1.017, "strength": 1.12})
	Kit.mi(self, Geo.sphere(ORBIT_RADIUS, 192), ground, center).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit.mi(self, Geo.sphere(ORBIT_RADIUS * 1.017, 160), haze, center).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _frame() -> void:
	# Fit the same horizontal composition on narrower screens. Let extra
	# sky enter on wide screens, keeping the nose away from the edge.
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var width := maxf(1.0, aspect / FRAME_ASPECT)
	var zoom := tan(deg_to_rad(22.0)) * maxf(1.0, FRAME_ASPECT / aspect)
	var yaw := atan(tan(deg_to_rad(22.44)) * width)
	var drift := Vector3(sin(tt * 0.13) * 2.6, sin(tt * 0.21) * 1.1, sin(tt * 0.09) * 1.8)
	var eye := EYE + drift + Vector3(parallax.x * 2.4, -parallax.y * 1.4, 0)
	cam.fov = rad_to_deg(2.0 * atan(zoom))
	cam.position = ship.transform * eye
	cam.look_at(ship.global_position)
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(-17 + 0.48 * sin(tt * 0.16)))
	cam.rotate_object_local(Vector3.UP, yaw - 0.008 * parallax.x)
	cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(-2.64) + 0.005 * parallax.y)

func _process(delta: float) -> void:
	tt += delta
	var rect := get_viewport().get_visible_rect()
	var pointer := get_viewport().get_mouse_position()
	var offset := Vector2.ZERO
	if rect.has_point(pointer) and game.menu_root and game.menu_root.screen == "title":
		offset = pointer * 2.0 / rect.size - Vector2.ONE
	parallax = parallax.lerp(offset, 1.0 - exp(-5.0 * delta))
	ship.base_throttle = 0.3 + sin(tt * 0.83) * 0.035
	_frame()
