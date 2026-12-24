extends Node3D
## Title-screen backdrop: the courier drifting above a planet's terminator, nebula behind.

var game: Node
var ship: Node3D
var cam: Camera3D
var tt := 0.0

func _ready() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new(); sky.sky_material = Mats.sm("sky_space", {"neb_a": Color(0.12, 0.2, 0.45), "neb_b": Color(0.5, 0.18, 0.28), "neb_amt": 0.9, "band_dir": Vector3(0.3, 0.8, 0.5)})
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.05, 0.06, 0.09); e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true; e.glow_intensity = 0.7; e.glow_bloom = 0.08
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-8, 118, 0); sun.light_energy = 2.4; sun.light_color = Color(1.0, 0.9, 0.78); sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 300.0
	add_child(sun)
	var sd := sun.global_transform.basis.z
	var pl := Kit.mi(self, Geo.sphere(4000.0, 128), Mats.sm("planet", {"sun_dir": sd, "seed": 2.0}), Vector3(0, -4600, -2500))
	var at := Kit.mi(self, Geo.sphere(4000.0 * 1.04, 96), Mats.sm("planet_atmo", {"sun_dir": sd}), Vector3(0, -4600, -2500))
	ship = Kit.courier()
	ship.position = Vector3(0, 0, 0); ship.rotation_degrees = Vector3(4, 150, -6)
	add_child(ship)
	cam = Camera3D.new(); cam.fov = 40; cam.far = 20000.0
	cam.position = Vector3(30, 9, 58)
	add_child(cam)
	cam.look_at(Vector3(-14, -6, 0))
	cam.current = true

func _process(delta: float) -> void:
	tt += delta
	ship.position = Vector3(sin(tt * 0.1) * 1.5, sin(tt * 0.23) * 0.8, -tt * 0.4)
	ship.rotation_degrees.z = -6 + sin(tt * 0.3) * 2.0
	cam.position = Vector3(30 + sin(tt * 0.05) * 3.0, 9, 58 - tt * 0.4)
