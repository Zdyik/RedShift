extends Node3D
## The meshes for the five districts are instanced in large blocks. Keep the
## lights in station coordinates so a kerb 2 km away costs no light nodes.
const MASK := 0xfffff & ~4
const MIRROR := 1 << 18
const CELL := 44.
const REACH := 38.
const LIMIT := 24

class Fitting:
	var pose: Transform3D
	var tint: Color
	var watts: float
	var reach: float
	var spread: float
	var radius: float
	var mist: float
	var distance_sq: float

var grid := {}
var active := {}
var spare: Array[SpotLight3D] = []
var last_eye := Vector3.INF
var deck := -1
var quality := -1

static func _cell(level: int, p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), level, floori(p.z / CELL))

func mount(level: int, frame: Transform3D, source: Vector3, aim: Vector3, tint: Color,
		power: float, reach: float, angle: float, radius: float, mist := 0.) -> void:
	var site := Fitting.new()
	var axis := (aim - source).normalized()
	var up := Vector3.BACK if absf(axis.y) > .99 else Vector3.UP
	site.pose = frame * Transform3D(Basis.looking_at(axis, up), source)
	site.tint = tint
	site.watts = power
	site.reach = reach
	site.spread = angle
	site.radius = radius
	site.mist = mist
	var cell := _cell(level, site.pose.origin)
	if not grid.has(cell): grid[cell] = []
	grid[cell].append(site)

func _configure(lamp: SpotLight3D, site: Fitting) -> void:
	lamp.transform = site.pose
	lamp.light_color = site.tint
	lamp.light_energy = site.watts
	lamp.light_indirect_energy = 0.
	lamp.light_volumetric_fog_energy = site.mist
	lamp.light_specular = .24
	lamp.spot_range = site.reach
	lamp.spot_attenuation = .86
	lamp.spot_angle = site.spread
	lamp.spot_angle_attenuation = .87
	lamp.light_size = site.radius if quality == 2 else 0.
	lamp.shadow_enabled = quality == 2 and site.radius > 0.
	lamp.shadow_bias = .019 if site.reach < 10. else .036
	lamp.shadow_normal_bias = .45 if site.reach < 10. else .62
	lamp.shadow_blur = 1.12
	lamp.distance_fade_shadow = clampf(site.reach * .82, 4.3, 11.5)
	lamp.distance_fade_begin = 26.
	lamp.distance_fade_length = 6.
	lamp.visible = true

func view(eye: Vector3, level: int, preset: int) -> void:
	var changed := deck != level or quality != preset
	if not changed and (level < 2 or eye.distance_squared_to(last_eye) < 4.): return
	deck = level
	quality = preset
	last_eye = eye
	var near: Array[Fitting] = []
	if level >= 2:
		var cell := _cell(level, eye)
		for x in range(-1, 2):
			for z in range(-1, 2):
				var sector := cell + Vector3i(x, 0, z)
				if not grid.has(sector): continue
				for site: Fitting in grid[sector]:
					site.distance_sq = eye.distance_squared_to(site.pose.origin)
					if site.distance_sq < REACH * REACH: near.append(site)
	# The 6 m margin beyond the native light fade covers the lookup step.
	# Retain a slot while in range to avoid constantly moving shadow maps.
	if near.size() > LIMIT:
		near.sort_custom(func(a, b): return a.distance_sq < b.distance_sq)
		near.resize(LIMIT)
	for site in active.keys():
		if near.has(site): continue
		var lamp: SpotLight3D = active[site]
		lamp.hide()
		spare.append(lamp)
		active.erase(site)
	for site in near:
		if not active.has(site):
			if spare.is_empty():
				var lamp := SpotLight3D.new()
				lamp.light_cull_mask = MASK
				lamp.shadow_caster_mask = MASK
				lamp.distance_fade_enabled = true
				add_child(lamp)
				spare.append(lamp)
			active[site] = spare.pop_back()
		elif not changed:
			continue
		_configure(active[site], site)
