extends MeshInstance3D
## One receiver per streamed surface. Only river and estuary maps have
## a wading floor. Its collision plane belongs to the stationary terrain,
## independent of the visual patch that tracks the viewer.
var _origin := Vector2.ZERO

func install(terrain: Node3D, surface: ShaderMaterial, span: float,
		segments := 0, wading_depth := 0., wading_group: StringName = &"") -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * span
	plane.subdivide_width = segments
	plane.subdivide_depth = segments
	surface.set_shader_parameter("origin", _origin)
	plane.material = surface
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.add_child(self)
	if wading_depth <= 0.: return
	var body := StaticBody3D.new()
	# A submerged camera can ignore this invisible floor while focusing.
	if not wading_group.is_empty(): body.add_to_group(wading_group)
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	shape.position.y = position.y - wading_depth
	body.add_child(shape)
	terrain.add_child(body)

func rebase(to: Vector2) -> void:
	if _origin == to: return
	position += Vector3(_origin.x - to.x, 0., _origin.y - to.y)
	_origin = to
	# Keep bridge and pier responses, foam and boat wakes in atlas metres.
	mesh.material.set_shader_parameter("origin", to)

func centre_on(at: Vector2) -> void:
	position = Vector3(at.x - _origin.x, position.y, at.y - _origin.y)
