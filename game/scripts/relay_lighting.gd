extends RefCounted
# Local accent lighting for the sealed passenger decks. Coordinates are local
## to a fixture's parent so a hidden room also loses its lights.
const MASK := 0xfffff & ~4
const GROUP := &"passenger_key"

static func _mount(parent: Node3D, light: Light3D, origin: Vector3, target: Vector3,
		tint: Color, energy: float, reach: float, fade: float) -> void:
	var axis := (target - origin).normalized()
	var up := Vector3.BACK if absf(axis.y) > .998 else Vector3.UP
	light.transform = Transform3D(Basis.looking_at(axis, up), origin)
	light.light_color = tint
	light.light_energy = energy
	light.light_cull_mask = MASK
	light.shadow_caster_mask = MASK
	light.light_indirect_energy = 0.
	light.light_volumetric_fog_energy = 0.
	light.distance_fade_enabled = true
	light.distance_fade_begin = maxf(42., reach * 2.2)
	light.distance_fade_length = clampf(reach * .63, 6., 17.)
	if fade > 0.:
		light.add_to_group(GROUP)
		light.distance_fade_shadow = fade
		light.shadow_bias = .064 if reach > 25. else .024
		light.shadow_normal_bias = 1.05 if reach > 25. else .48
		light.shadow_blur = 1.16
		light.shadow_opacity = .93
	parent.add_child(light)

## 'fade' is eye-to-fixture distance in metres. Fade the shadow before
## fading the illumination itself to avoid a hard switch along a corridor.
static func beam(parent: Node3D, origin: Vector3, target: Vector3, tint: Color,
		energy: float, reach: float, angle: float, radius := 0., fade := 0.) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.spot_angle = angle
	light.spot_range = reach
	light.spot_attenuation = .55 if reach > 18. else .82
	light.spot_angle_attenuation = .72
	light.light_specular = .26
	light.light_size = radius
	_mount(parent, light, origin, target, tint, energy, reach, fade)
	return light

## A continuous emitter for the scanner tubes and strip lights, avoiding
## a sharp point highlight on brushed metal below a long diffuser.
static func strip(parent: Node3D, origin: Vector3, target: Vector3, size: Vector2,
		tint: Color, energy: float, reach: float) -> AreaLight3D:
	var light := AreaLight3D.new()
	light.area_size = size
	light.area_range = reach
	light.area_attenuation = .82
	light.area_normalize_energy = true
	light.light_specular = .18
	_mount(parent, light, origin, target, tint, energy, reach, 0.)
	return light
