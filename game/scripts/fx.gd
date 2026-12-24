class_name Fx
extends RefCounted
## One-shot effects: tracers, sparks, explosions, debris.

static var _spark_mesh: QuadMesh
static var _tracer_mesh: BoxMesh

static func tracer(parent: Node, a: Vector3, b: Vector3, c: Color, w := 0.025, life := 0.06) -> void:
	if parent == null: return
	if _tracer_mesh == null: _tracer_mesh = BoxMesh.new(); _tracer_mesh.size = Vector3(1, 1, 1)
	var m := Kit.beam(parent, a, b, w, w, Mats.glow(c, 6.0, 2))
	m.mesh = _tracer_mesh
	var l := a.distance_to(b)
	m.scale = Vector3(w, w, l)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.get_tree().create_timer(life).timeout.connect(m.queue_free)

static func sparks(parent: Node, p: Vector3, n: Vector3, c: Color, amount := 18) -> void:
	if parent == null: return
	var ps := CPUParticles3D.new()
	ps.one_shot = true; ps.emitting = true; ps.amount = amount; ps.lifetime = 0.6; ps.explosiveness = 0.95
	ps.direction = n; ps.spread = 50; ps.initial_velocity_min = 3; ps.initial_velocity_max = 9; ps.gravity = Vector3.ZERO
	ps.damping_min = 2; ps.damping_max = 4
	if _spark_mesh == null:
		_spark_mesh = QuadMesh.new(); _spark_mesh.size = Vector2(0.015, 0.07)
		var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.albedo_color = Color(1.0, 0.7, 0.35) * 4.0; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.vertex_color_use_as_albedo = true
		_spark_mesh.material = sm
	ps.mesh = _spark_mesh
	ps.color = c * 3.0
	ps.scale_amount_min = 0.6; ps.scale_amount_max = 1.4
	parent.add_child(ps)
	ps.global_position = p + n * 0.02
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = 1.5; l.omni_range = 2.5
	parent.add_child(l); l.global_position = p + n * 0.15
	var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, 0.15); tw.tween_callback(l.queue_free)
	parent.get_tree().create_timer(1.0).timeout.connect(ps.queue_free)

static func explosion(parent: Node, p: Vector3, size := 1.0) -> void:
	if parent == null: return
	var s := Kit.mi(parent, Geo.sphere(1.0, 16), Mats.sm("glow", {"col": Color(1.0, 0.6, 0.25), "energy": 5.0, "kind": 2}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.2 * size, false)
	s.global_position = p
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.6, 0.3); l.light_energy = 12.0; l.omni_range = 12.0 * size
	parent.add_child(l); l.global_position = p
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector3.ONE * 2.5 * size, 0.5)
	tw.tween_method(func(v: float): s.material_override.set_shader_parameter("fade", v), 1.0, 0.0, 0.6)
	tw.tween_property(l, "light_energy", 0.0, 0.6)
	tw.chain().tween_callback(func(): s.queue_free(); l.queue_free())
	sparks(parent, p, Vector3.UP, Color(1.0, 0.6, 0.3), 40)
