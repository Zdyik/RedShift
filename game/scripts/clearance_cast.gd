extends RefCounted
## Shared lens sweep. An initial overlap is ignored by cast_motion, and a
## compound body's seam can yield a slightly unsafe hit fraction.
var sphere := SphereShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()
var ray := PhysicsRayQueryParameters3D.new()

func _init():
	query.shape = sphere
	ray.hit_from_inside = true

func configure(mask: int, excluded: Array[RID]):
	query.exclude = excluded
	ray.exclude = excluded
	query.collision_mask = mask
	ray.collision_mask = mask

func fit(cam: Camera3D, minimum: float):
	var size := cam.get_viewport().get_visible_rect().size
	var ratio := size.x / maxf(size.y, 1.)
	var near_extent := cam.near * tan(deg_to_rad(cam.fov * .5))
	var r := maxf(minimum, sqrt(cam.near * cam.near + near_extent * near_extent * (1. + ratio * ratio)) + .012)
	if not is_equal_approx(sphere.radius, r): sphere.radius = r

func clear(space: PhysicsDirectSpaceState3D, point: Vector3) -> bool:
	query.transform = Transform3D(Basis.IDENTITY, point)
	query.motion = Vector3.ZERO
	return space.intersect_shape(query, 1).is_empty()

func fraction(space: PhysicsDirectSpaceState3D, origin: Vector3, motion: Vector3, gap: float) -> float:
	var length := motion.length()
	if length < .0001 or query.collision_mask == 0: return 1.
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.motion = motion
	var stop := space.cast_motion(query)[0]
	ray.from = origin
	ray.to = origin + motion
	var hit := space.intersect_ray(ray)
	if hit:
		stop = minf(stop, (origin.distance_to(hit.position) - sphere.radius) / length)
	var safe := maxf(0., stop - gap / length) if stop < 1. else 1.
	if clear(space, origin + motion * safe): return safe
	var low := 0.
	for i in 8:
		var mid := (low + safe) * .5
		if clear(space, origin + motion * mid): low = mid
		else: safe = mid
	return maxf(0., low - gap / length)
