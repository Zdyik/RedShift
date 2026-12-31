class_name Fx
extends RefCounted
## One-shot effects: tracers, sparks, explosions, debris.

static var _spark_mesh: QuadMesh
static var _tracer_mesh: QuadMesh
static var _tracer_material: ShaderMaterial

static func tracer(parent: Node, a: Vector3, b: Vector3, c: Color, w := 0.025, life := 0.06) -> void:
	var path := b-a
	if parent == null or path.length_squared()<.000001 or w<=0. or life<=0.: return
	if _tracer_mesh == null:
		_tracer_mesh = QuadMesh.new()
		_tracer_mesh.size = Vector2.ONE
		_tracer_material = Mats.sm("tracer")
	var m := Kit.mi(parent,_tracer_mesh,_tracer_material)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	var up := Vector3.RIGHT if absf(path.normalized().y)>.96 else Vector3.UP
	var axes := Basis.looking_at(-path,up).scaled_local(Vector3(w*2.,w*2.,path.length()))
	m.global_transform = Transform3D(axes,(a+b)*.5)
	m.custom_aabb = AABB(Vector3(-1.,-1.,-.5),Vector3(2.,2.,1.))
	m.extra_cull_margin = .2
	var hue := c.srgb_to_linear()
	m.set_instance_shader_parameter("tint",Vector3(hue.r,hue.g,hue.b))
	var tween := m.create_tween()
	tween.tween_method(func(v:float): m.set_instance_shader_parameter("gain",v),1.,0.,life*.77).set_delay(life*.23)
	tween.tween_callback(m.queue_free)

static func spark_material() -> Material:
	if _spark_mesh == null:
		_spark_mesh = QuadMesh.new(); _spark_mesh.size = Vector2(0.015, 0.07)
		var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.albedo_color = Color(2.45, 1.44, .63, 1.); sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.vertex_color_use_as_albedo = true
		var glow := GradientTexture2D.new()
		glow.width=32
		glow.height=64
		glow.fill=GradientTexture2D.FILL_RADIAL
		glow.fill_from=Vector2(.5,.5)
		glow.fill_to=Vector2(.5,1.)
		glow.gradient=Gradient.new()
		glow.gradient.offsets=PackedFloat32Array([0.,.27,.66,1.])
		glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1.,.82,.61,.78),Color(1.,.49,.21,.19),Color(1.,.32,.11,0.)])
		sm.albedo_texture=glow
		sm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		_spark_mesh.material = sm
	return _spark_mesh.material

static func sparks(parent: Node, p: Vector3, n: Vector3, c: Color, amount := 18) -> void:
	if parent == null: return
	var ps := CPUParticles3D.new()
	ps.one_shot = true; ps.emitting = true; ps.amount = amount; ps.lifetime = 0.6; ps.explosiveness = 0.95
	ps.direction = n; ps.spread = 50; ps.initial_velocity_min = 3; ps.initial_velocity_max = 9; ps.gravity = Vector3.ZERO
	ps.damping_min = 2; ps.damping_max = 4
	if _spark_mesh==null: spark_material()
	ps.mesh = _spark_mesh
	ps.color = Color(c.r*1.6,c.g*1.6,c.b*1.6,1.)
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
