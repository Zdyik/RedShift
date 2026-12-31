class_name Kit
extends RefCounted
## Kitbash generators: placement helpers, ships, stations, towers, props, the first-person rifle.

static var _unit: ArrayMesh
const Type = preload("res://scripts/surface_type.gd")

# ------------------------------------------------------------------ placement helpers
static func mi(parent: Node, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	if mat: m.material_override = mat
	m.position = pos; m.rotation_degrees = rot; m.scale = scl
	if not shadow: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

static func box(parent: Node, size: Vector3, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, bevel := 0.02, shadow := true) -> MeshInstance3D:
	var part := mi(parent, Geo.rbox(size, bevel), mat, pos, rot, Vector3.ONE, shadow)
	if mat is ShaderMaterial and mat.shader == preload("res://shaders/fixture.gdshader"):
		part.set_instance_shader_parameter("fixture_span",size)
	return part

static func cyl(parent: Node, r: float, h: float, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, segs := 20, r_top := -1.0) -> MeshInstance3D:
	return mi(parent, Geo.cyl(r, h, segs, r_top), mat, pos, rot)

## Keep the shapes of a prop in its own frame. Moving the parent or rotating
## a copy then moves every piece, including the ends of angled rails.
static func collision_body(parent: Node, pos := Vector3.ZERO, turn := Basis.IDENTITY) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = Transform3D(turn, pos)
	parent.add_child(body)
	return body

static func add_shape(body: CollisionObject3D, shape: Shape3D, at: Vector3, turn := Basis.IDENTITY) -> CollisionShape3D:
	var part := CollisionShape3D.new()
	part.shape = shape
	part.transform = Transform3D(turn, at)
	body.add_child(part)
	return part

static func box_part(body: CollisionObject3D, at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return add_shape(body, shape, at, turn)

static func cylinder_part(body: CollisionObject3D, at: Vector3, radius: float, height: float, turn := Basis.IDENTITY) -> CollisionShape3D:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	return add_shape(body, shape, at, turn)

static func rail_part(body: CollisionObject3D, a: Vector3, b: Vector3, radius: float):
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = a.distance_to(b) + radius * 2.
	add_shape(body, shape, (a+b)*.5, Basis(Quaternion(Vector3.UP, (b-a).normalized())))

static func col_box(parent: Node, size: Vector3, pos := Vector3.ZERO, rot := Vector3.ZERO) -> StaticBody3D:
	var body := collision_body(parent, pos)
	body.rotation_degrees = rot
	box_part(body, Vector3.ZERO, size)
	return body

static func col_cylinder(parent: Node, radius: float, height: float, pos: Vector3) -> StaticBody3D:
	var body := collision_body(parent, pos)
	cylinder_part(body, Vector3.ZERO, radius, height)
	return body

## Two polygon rings preserve a sloping lip and remove square corners.
static func tapered_part(body: CollisionObject3D, base: Vector3, lower: float, upper: float, height: float):
	var points := PackedVector3Array()
	for i in 32:
		var spoke := Vector3.RIGHT.rotated(Vector3.UP, i*TAU/32.)
		points.append(spoke*lower)
		points.append(spoke*upper + Vector3.UP*height)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	hull.margin = .01
	add_shape(body, hull, base)

static func solid(parent: Node, size: Vector3, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, bevel := 0.02) -> MeshInstance3D:
	col_box(parent, size, pos, rot)
	return box(parent, size, mat, pos, rot, bevel)

static func unit_box() -> ArrayMesh:
	if _unit == null: _unit = Geo.rbox(Vector3.ONE, 0.045)
	return _unit

static func multi(parent: Node, mesh: Mesh, mat: Material, xforms: Array, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size(): mm.set_instance_transform(i, xforms[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm
	if mat: n.material_override = mat
	if mesh == _unit and mat is ShaderMaterial and mat.shader == preload("res://shaders/fixture.gdshader"):
		n.set_instance_shader_parameter("fixture_span",Vector3.ONE)
	if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func omni(parent: Node, pos: Vector3, col: Color, energy := 1.0, rng := 5.0, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = pos; l.light_color = col; l.light_energy = energy; l.omni_range = rng
	l.shadow_enabled = shadow; l.omni_attenuation = 1.2
	parent.add_child(l)
	return l

static func spot(parent: Node, pos: Vector3, look: Vector3, col: Color, energy := 2.0, rng := 10.0, angle := 40.0, shadow := true) -> SpotLight3D:
	var l := SpotLight3D.new(); l.position = pos; l.light_color = col; l.light_energy = energy
	l.spot_range = rng; l.spot_angle = angle; l.shadow_enabled = shadow; l.spot_attenuation = 1.0
	parent.add_child(l)
	if (look - pos).length() > 0.01: l.look_at_from_position(pos, look, Vector3.UP if absf((look - pos).normalized().y) < 0.98 else Vector3.FORWARD)
	return l

static func label(parent: Node, text: String, pos: Vector3, size := 64, col := Color.WHITE, emit := 1.0, rot := Vector3.ZERO, font: Font = null, finish := "paint") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation_degrees = rot
	# A hangar identifier used to allocate a 9000 px font atlas for one
	# word. Keep its physical size without rasterising at building scale.
	l.font_size = mini(size,224)
	l.pixel_size = .004 * float(size) / float(l.font_size)
	l.double_sided = false
	l.outline_size = 0
	l.font = font if font else Type.DIN
	if finish == "marker":
		l.modulate = col * emit
	else:
		l.modulate = Color(col * clampf(emit,1.,1.08),col.a)
		Type.apply(l,finish)
	parent.add_child(l)
	return l

## Scatter greeble blocks over a rectangle (local plane spanned by u,v with normal n, centred at c).
static func greeble(parent: Node, c: Vector3, u: Vector3, v: Vector3, n: Vector3, su: float, sv: float, count: int, mat: Material, rng: RandomNumberGenerator, hmin := 0.02, hmax := 0.15, smax := 0.25) -> MultiMeshInstance3D:
	var xs := []
	var basis_n := n.normalized()
	for i in count:
		var p := c + u * rng.randf_range(-0.5, 0.5) * su + v * rng.randf_range(-0.5, 0.5) * sv
		var w := rng.randf_range(0.2, 1.0) * smax * maxf(su, sv) * 0.1
		var d := rng.randf_range(0.2, 1.0) * smax * maxf(su, sv) * 0.1
		var h := rng.randf_range(hmin, hmax) * maxf(su, sv) * 0.1
		if rng.randf() < 0.3: w *= 3.0
		var b := Basis(u.normalized() * w, basis_n * h, v.normalized() * d)
		xs.append(Transform3D(b, p + basis_n * h * 0.5))
	return multi(parent, unit_box(), mat, xs)

# ------------------------------------------------------------------ engines and lights
static var _eddy_field: NoiseTexture3D

static func _gas_noise() -> NoiseTexture3D:
	if _eddy_field: return _eddy_field
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = .079
	noise.fractal_octaves = 4
	noise.seed = 2971
	_eddy_field = NoiseTexture3D.new()
	_eddy_field.width = 64
	_eddy_field.height = 64
	_eddy_field.depth = 64
	_eddy_field.seamless = true
	_eddy_field.noise = noise
	return _eddy_field

static func _exhaust_particles(e:Node3D,r:float,length:float,phase:float,quality:int) -> void:
	var particles := GPUParticles3D.new()
	particles.name = "IonWake"
	particles.add_to_group("engine_glow")
	particles.local_coords = true
	particles.amount = _wake_count(r,quality)
	particles.lifetime = .51 if r>1. else .32
	particles.preprocess = particles.lifetime
	particles.fixed_fps = 60
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-4.*r,-4.*r,-r),Vector3(8.*r,8.*r,length*1.2+r))
	var process := Mats.sm("exhaust_particles",{"r0":r,"plume_len":length,"seed":phase})
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.material = Mats.sm("exhaust_sprite",{"r0":r})
	quad.material.render_priority = 3
	particles.draw_pass_1 = quad
	e.add_child(particles)
	e.set_meta("wake",particles)

const PLUME_STEPS := [20,30,42]

static func _wake_count(radius: float, quality: int) -> int:
	return [56,104,168][quality] if radius>1. else [24,44,72][quality]

static func engine_quality(engine_node: Node3D, quality: int) -> void:
	if not engine_node.has_meta("wake"): return
	var plume: ShaderMaterial = engine_node.get_meta("plume")
	var wake: GPUParticles3D = engine_node.get_meta("wake")
	plume.set_shader_parameter("steps", PLUME_STEPS[quality])
	wake.amount = _wake_count(plume.get_shader_parameter("r0"),quality)

static func engine(parent: Node, pos: Vector3, r: float, col: Color, length := 4.0, dir := Vector3.BACK, energy := 4.0, fx_only := false, quality := -1, insert: Mesh = null) -> Node3D:
	var e := Node3D.new(); e.position = pos; parent.add_child(e)
	if dir != Vector3.BACK: e.basis = Basis.looking_at(-dir, Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
	var dark := Mats.get_m("black_metal")
	# nozzle bell: outer shroud, inner bell, cooling rings, glowing throat (the bell is skipped when the model has its own)
	if not fx_only:
		mi(e, Geo.lathe(PackedVector2Array([Vector2(r * 0.7, -r * 0.6), Vector2(r * 1.05, -r * 0.1), Vector2(r * 1.15, r * 0.35), Vector2(r * 1.08, r * 0.4)]), 28), dark, Vector3.ZERO, Vector3(90, 0, 0))
		for k in 3: mi(e, Geo.torus(r * (0.82 + k * 0.1), r * 0.03, 28, 6), Mats.get_m("gunmetal"), Vector3(0, 0, -r * 0.3 + k * r * 0.22), Vector3(90, 0, 0))
	if insert:
		var burner:=Mats.sm("kestrel_burner",{"phase":pos.x+pos.y*2.5,"trim":.84+.27*(r-1.56)})
		mi(e,insert,burner,Vector3.ZERO,Vector3.ZERO,Vector3.ONE*r,false)
		e.set_meta("burner",burner)
	else:
		var throat := mi(e, Geo.cyl(r * 0.82, 0.02, 28), Mats.glow(col.lerp(Color.WHITE, 0.35), energy * 1.6, 8), Vector3(0, 0, -r * 0.2), Vector3(90, 0, 0), Vector3.ONE, false)
		throat.set_instance_shader_parameter("nozzle_radius",r*.82)
		throat.add_to_group("engine_glow")
		var inner := mi(e, Geo.lathe(PackedVector2Array([Vector2(r * 0.2, -r * 0.25), Vector2(r * 0.55, 0.0), Vector2(r * 0.8, r * 0.3)]), 20), Mats.fixture(col * 0.2, 0.3, 0.6, col, energy * 0.4), Vector3.ZERO, Vector3(90, 0, 0))
		inner.add_to_group("engine_glow")
	# plume: raymarched volume (core, Mach diamonds, turbulent sheath) + heat shimmer + the light it throws
	var th := r * 3.42
	var box := BoxMesh.new(); box.size = Vector3(th * 2.0, th * 2.0, length)
	var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/plume_vol.gdshader")
	pm.set_shader_parameter("plume_len", length); pm.set_shader_parameter("r0", r)
	pm.set_shader_parameter("energy", energy * 0.45)
	var phase := randf()*10.
	pm.set_shader_parameter("col_mid", col)
	pm.set_shader_parameter("seed",phase)
	pm.set_shader_parameter("eddies",_gas_noise())
	pm.set_shader_parameter("steps",PLUME_STEPS[quality] if quality>=0 else 22)
	if quality>=0: _exhaust_particles(e,r,length,phase,quality)
	if insert:
		pm.set_shader_parameter("recessed",true)
		if quality>=0:
			var dust:=e.get_meta("wake") as GPUParticles3D
			dust.process_material.set_shader_parameter("spark_gain",.31)
	pm.render_priority = 2
	var ps := mi(e, box, pm, Vector3(0, 0, r * 0.08 + length * 0.5), Vector3.ZERO, Vector3.ONE, false)
	ps.add_to_group("engine_glow"); ps.extra_cull_margin = length
	var hz := CylinderMesh.new(); var hl := length * 0.35
	hz.top_radius = r * 1.1; hz.bottom_radius = r * 2.0; hz.height = hl * 2.0; hz.radial_segments = 24; hz.rings = 4
	hz.cap_top = false; hz.cap_bottom = false
	var cm := ShaderMaterial.new(); cm.shader = load("res://shaders/heat_haze.gdshader")
	cm.set_shader_parameter("hlen", hl); cm.set_shader_parameter("strength", 0.003 + r * 0.0008)
	cm.render_priority = -2
	var hm := mi(e, hz, cm, Vector3(0, 0, r * 0.1 + hl), Vector3(-90, 0, 0), Vector3.ONE, false)
	hm.add_to_group("engine_glow")
	var lt := OmniLight3D.new(); lt.position = Vector3(0, 0, r * 1.5)
	lt.light_color = col.lerp(Color.WHITE, 0.25); lt.light_energy = energy * 0.5; lt.omni_range = r * 10.0 + 6.0
	lt.omni_attenuation = 1.4; lt.shadow_enabled = false; lt.light_specular = 0.6
	lt.add_to_group("engine_glow"); lt.add_to_group("engine_light"); lt.add_to_group("gi_source")
	e.add_child(lt)
	e.set_meta("light", lt)
	e.set_meta("plume", pm)
	e.set_meta("core", cm)
	return e

static func beacon(parent: Node, pos: Vector3, col: Color, r := 0.3, e := 6.0) -> MeshInstance3D:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = 8; s.rings = 4
	return mi(parent, s, Mats.glow(col, e, 2), pos, Vector3.ZERO, Vector3.ONE, false)

# ------------------------------------------------------------------ ships
## Player courier (RSC-7 "Lantern"), ~56 m: a long dagger hull in bone-white and charcoal with
## orange livery stripes, dorsal cargo spine, and three stacked engine pods. Nose toward -Z.
## Flight-deck mount point inside the courier (the pilot's eye). The interactive Cockpit is placed here.
const COURIER_PIT := Vector3(0, 1.25, -10.4)

## interior: "simple" adds a low-detail cabin (seats, dash, screens) so the glass never shows an empty shell;
## "none" leaves the cabin empty for the full interactive Cockpit to be mounted at COURIER_PIT.
static func courier(seed := 3, interior := "simple") -> Node3D:
	if ShipModel.available("courier"): return ShipModel.courier(interior)
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var s := Node3D.new(); s.name = "Courier"
	var W := Mats.sm("hull", {"base_col": Color(0.74, 0.71, 0.64), "alt_col": Color(0.7, 0.67, 0.6), "accent": 0.0, "scale": 0.9, "grime": 0.45, "wear": 0.45, "metal": 0.25, "rough": 0.5, "macro_var": 0.05, "groove": 1.3})
	var G := Mats.sm("hull", {"base_col": Color(0.2, 0.21, 0.22), "alt_col": Color(0.16, 0.17, 0.18), "scale": 1.1, "grime": 0.5, "wear": 0.6, "metal": 0.55, "rough": 0.45, "macro_var": 0.08, "lights": 0.02, "light_col": Color(0.35, 0.9, 1.0)})
	var O := Mats.sm("hull", {"base_col": Color(0.9, 0.5, 0.1), "alt_col": Color(0.84, 0.46, 0.09), "scale": 0.9, "grime": 0.5, "wear": 0.6, "metal": 0.2, "rough": 0.5, "macro_var": 0.05})
	var D := Mats.get_m("black_metal")
	var cyan := Mats.fixture(Color(0.05, 0.2, 0.25), 0.3, 0.0, Color(0.35, 0.9, 1.0), 3.0)
	# --- dagger nose: its top runs below the windscreen sill so the pilot looks out over it
	var ny := -0.35
	mi(s, Geo.tbox(20.6, 4.6, 2.5, 0.7, 0.4, -0.2), W, Vector3(0, ny, -21.7), Vector3(0, 180, 0))
	mi(s, Geo.tbox(19.6, 4.7, 1.0, 0.75, 0.15, 0.35), G, Vector3(0, ny - 1.0, -21.5), Vector3(0, 180, 0))      # dark chine / keel
	mi(s, Geo.tbox(11.0, 0.9, 0.22, 0.2, 0.06, -0.08), G, Vector3(0, ny + 1.22, -20.5), Vector3(0, 180, 0))      # low dorsal ridge
	for side in [-1.0, 1.0]:
		mi(s, Geo.tbox(14.0, 0.12, 0.5, 0.1, 0.12), O, Vector3(side * 1.82, ny + 0.45, -18.0), Vector3(0, 180 - side * 7.0, 0))  # nose livery
	# --- flight deck section: a hollow tub around the cabin, canopy frame, glass, roof skin
	_cockpit_shell(s, W, G, O, interior)
	# --- forward hull behind the flight deck
	mi(s, Geo.tbox(8.9, 4.8, 2.5, 5.4, 3.6, 0.45), W, Vector3(0, -0.35, -4.45))                              # rises from the sill line to full hull height
	mi(s, Geo.tbox(7.4, 2.6, 0.55, 3.4, 0.14, -0.3), W, Vector3(0, 2.0, -5.15))                              # dorsal fairing carrying the canopy roof aft
	for side2 in [-1.0, 1.0]:
		mi(s, Geo.tbox(8.0, 0.14, 0.06, 0.14, 0.06, 0.95), O, Vector3(side2 * 2.5, 0.55, -4.6))             # livery line along the shoulder
	# --- mid hull: white plating over a charcoal recess band with a lit window strip
	box(s, Vector3(5.6, 3.6, 16), W, Vector3(0, 0.1, 8.0), Vector3.ZERO, 0.15)
	for side in [-1.0, 1.0]:
		box(s, Vector3(0.6, 1.1, 14), G, Vector3(side * 2.65, -0.2, 8.0), Vector3.ZERO, 0.08)
		box(s, Vector3(0.1, 0.12, 9), cyan, Vector3(side * 2.97, 0.05, 7.0), Vector3.ZERO, 0.02)
		box(s, Vector3(0.12, 0.7, 11), O, Vector3(side * 2.82, 0.95, 5.5), Vector3.ZERO, 0.05)       # orange livery band
		mi(s, Geo.tbox(9.0, 0.12, 0.7, 0.12, 0.1, 0.0), O, Vector3(side * 2.75, 0.95, -4.0), Vector3(0, 180, 0))
		box(s, Vector3(0.2, 1.6, 2.4), G, Vector3(side * 2.85, 0.0, -1.0), Vector3.ZERO, 0.06)        # side hatch
		box(s, Vector3(0.15, 0.25, 0.6), cyan, Vector3(side * 2.97, 0.4, -1.4), Vector3.ZERO, 0.02)
		label_hull(s, "A", Vector3(side * 2.97, 0.1, 13.0), side)
		# canted side fin with orange edge
		mi(s, Geo.prism(PackedVector2Array([Vector2(0, 0), Vector2(6.0, 0), Vector2(7.5, 2.0), Vector2(2.5, 2.2)]), 0.3), W, Vector3(side * 3.0, -1.0, 12.5), Vector3(side * 160.0, -90, 0))
	# --- dorsal cargo spine with segment ribs
	box(s, Vector3(3.6, 1.8, 13), Mats.sm("hull", {"base_col": Color(0.55, 0.5, 0.42), "alt_col": Color(0.48, 0.44, 0.37), "scale": 1.4, "grime": 0.7, "wear": 0.6, "metal": 0.3, "rough": 0.55}), Vector3(0, 2.75, 9.0), Vector3.ZERO, 0.12)
	for k in 6: box(s, Vector3(3.8, 2.0, 0.3), G, Vector3(0, 2.75, 3.4 + k * 2.2), Vector3.ZERO, 0.04)
	box(s, Vector3(1.6, 0.6, 2.0), G, Vector3(0.5, 3.9, -0.5), Vector3.ZERO, 0.06)
	cyl(s, 0.05, 4.0, Mats.get_m("gunmetal"), Vector3(-0.6, 5.0, -1.5))
	beacon(s, Vector3(-0.6, 7.0, -1.5), Color(1, 0.3, 0.2), 0.08, 10.0)
	cyl(s, 0.35, 0.4, G, Vector3(1.2, 3.75, 13.5))
	# --- aft block
	box(s, Vector3(6.2, 4.6, 6), G, Vector3(0, 0.0, 18.5), Vector3.ZERO, 0.2)
	greeble(s, Vector3(0, 2.3, 18.5), Vector3.BACK, Vector3.RIGHT, Vector3.UP, 5.5, 5.8, 26, D, rng, 0.03, 0.1, 0.3)
	# --- three stacked engine pods
	var blue := Color(0.38, 0.7, 1.0)
	# main (centre)
	cyl(s, 1.9, 5.0, G, Vector3(0, 0.2, 22.0), Vector3(90, 0, 0), 28)
	for k in 4: mi(s, Geo.torus(1.95, 0.06, 28, 6), Mats.get_m("gunmetal"), Vector3(0, 0.2, 20.0 + k * 1.2), Vector3(90, 0, 0))
	engine(s, Vector3(0, 0.2, 24.6), 1.6, blue, 26.0, Vector3.BACK, 5.0)
	# upper pod on a swept pylon
	var up := Node3D.new(); up.position = Vector3(-0.4, 4.6, 16.0); s.add_child(up)
	cyl(up, 1.1, 9.0, W, Vector3.ZERO, Vector3(90, 0, 0), 24)
	box(up, Vector3(0.12, 0.5, 6.0), O, Vector3(1.1, 0.3, -0.5), Vector3.ZERO, 0.03)
	cyl(up, 1.15, 2.4, G, Vector3(0, 0, 4.2), Vector3(90, 0, 0), 24)
	engine(up, Vector3(0, 0, 5.8), 0.95, blue, 18.0, Vector3.BACK, 4.0)
	mi(s, Geo.prism(PackedVector2Array([Vector2(0, 0), Vector2(5.0, 0), Vector2(7.0, 3.6), Vector2(4.6, 3.6)]), 0.6), W, Vector3(-0.4, 1.4, 9.5), Vector3(0, -90, 0))
	box(s, Vector3(0.62, 0.35, 5.5), O, Vector3(-0.4, 4.8, 11.5), Vector3(-30, 0, 0), 0.03)
	# lower long nacelle
	var lo := Node3D.new(); lo.position = Vector3(0.3, -3.6, 13.0); s.add_child(lo)
	cyl(lo, 1.35, 18.0, G, Vector3.ZERO, Vector3(90, 0, 0), 24)
	box(lo, Vector3(0.12, 0.6, 12.0), O, Vector3(1.35, 0.3, -1.0), Vector3.ZERO, 0.03)
	box(lo, Vector3(2.4, 0.4, 16.0), W, Vector3(0, -1.2, -0.5), Vector3.ZERO, 0.08)
	cyl(lo, 1.0, 1.2, W, Vector3(0, 0, -9.4), Vector3(90, 0, 0), 24, 0.6)
	engine(lo, Vector3(0, 0, 9.6), 1.15, blue, 20.0, Vector3.BACK, 4.5)
	box(s, Vector3(1.2, 2.2, 8.0), G, Vector3(0.3, -2.3, 14.0), Vector3.ZERO, 0.1)
	# --- hull detail: greebles, RCS, panel lights, nav lights
	greeble(s, Vector3(0, 1.9, 8.0), Vector3.BACK, Vector3.RIGHT, Vector3.UP, 14.0, 5.0, 60, G, rng, 0.02, 0.08, 0.2)
	greeble(s, Vector3(0, -1.75, 6.0), Vector3.BACK, Vector3.LEFT, Vector3.DOWN, 16.0, 5.0, 50, D, rng, 0.02, 0.1, 0.2)
	for p in [Vector3(-2.9, 1.5, -3.0), Vector3(2.9, 1.5, -3.0), Vector3(-3.1, -1.3, 20.0), Vector3(3.1, -1.3, 20.0)]:
		box(s, Vector3(0.5, 0.5, 0.8), D, p, Vector3.ZERO, 0.06)
	beacon(s, Vector3(-3.0, 0.0, 15.5), Color(1, 0.2, 0.15), 0.12, 8.0)
	beacon(s, Vector3(3.0, 0.0, 15.5), Color(0.2, 1, 0.4), 0.12, 8.0)
	beacon(s, Vector3(0, -0.1, -32.0), Color(1, 1, 1), 0.08, 6.0)
	return s

static func label_hull(parent: Node, t: String, pos: Vector3, side: float) -> void:
	label(parent,t,pos,260,Color(0.12,0.12,0.13),1.,Vector3(0,90*side,0),Type.DIN)

## Small interceptor/fighter, ~14 m.
static func fighter(friendly := true, seed := 1) -> Node3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var s := Node3D.new()
	var W := Mats.get_m("hull_white") if friendly else Mats.get_m("hull_dark")
	var col := Color(0.4, 0.7, 1.0) if friendly else Color(1.0, 0.35, 0.15)
	mi(s, Geo.tbox(9.0, 2.0, 1.4, 0.5, 0.4, -0.1), W, Vector3(0, 0, -3.0), Vector3(0, 180, 0))
	mi(s, Geo.tbox(5.0, 2.4, 1.6, 2.0, 1.4), W, Vector3(0, 0, 3.5), Vector3(0, 180, 0))
	mi(s, Geo.tbox(2.6, 1.1, 0.5, 0.5, 0.2, -0.1), Mats.solid(Color(0.02, 0.03, 0.04), 0.06, 0.6), Vector3(0, 0.75, -2.5), Vector3(0, 180, 0))
	for side in [-1.0, 1.0]:
		mi(s, Geo.tbox(3.5, 5.5, 0.25, 0.5, 0.15, 0.0, side * 2.4), W, Vector3(side * 3.2, 0, 2.5), Vector3(0, 90 * side, 0))
		box(s, Vector3(0.3, 0.3, 4.0), Mats.get_m("gunmetal"), Vector3(side * 5.6, 0, 0.0))
		engine(s, Vector3(side * 0.7, 0, 6.0), 0.5, col, 5.0)
	greeble(s, Vector3(0, 0.75, 3.5), Vector3.BACK, Vector3.RIGHT, Vector3.UP, 4.0, 2.0, 18, Mats.get_m("hull_grey"), rng)
	return s

## Enemy cruiser: long dark wedge with stepped superstructure, ~L metres.
static func cruiser(L := 900.0, seed := 7) -> Node3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var s := Node3D.new(); s.name = "Cruiser"
	var H := Mats.get_m("hull_cruiser"); var D := Mats.get_m("hull_dark")
	# main wedge, nose toward -Z
	mi(s, Geo.tbox(L, 0.26 * L, 0.075 * L, 0.025 * L, 0.02 * L, -0.01 * L), H, Vector3.ZERO, Vector3(0, 180, 0))
	mi(s, Geo.tbox(L * 0.9, 0.22 * L, 0.04 * L, 0.02 * L, 0.012 * L, -0.0 * L), D, Vector3(0, -0.04 * L, 0.03 * L), Vector3(0, 180, 0))
	# stepped dorsal layers
	var y := 0.037 * L
	for i in 5:
		var l := L * (0.72 - i * 0.12)
		var w := 0.2 * L * (1.0 - i * 0.16)
		var h := 0.022 * L
		var z := L * 0.5 - l * 0.5 - L * 0.02
		mi(s, Geo.tbox(l, w, h, w * 0.15, h * 0.6), H if i % 2 == 0 else D, Vector3(0, y + h * 0.5, z), Vector3(0, 180, 0))
		greeble(s, Vector3(0, y + h, z), Vector3.BACK, Vector3.RIGHT, Vector3.UP, l * 0.8, w * 0.7, 120, D, rng, 0.002, 0.02, 0.03)
		y += h * 0.9
	# bridge tower
	var tz := L * 0.38
	mi(s, Geo.tbox(0.06 * L, 0.05 * L, 0.06 * L, 0.035 * L, 0.06 * L), H, Vector3(0, y + 0.03 * L, tz), Vector3(0, 180, 0))
	box(s, Vector3(0.14 * L, 0.018 * L, 0.04 * L), D, Vector3(0, y + 0.065 * L, tz), Vector3.ZERO, 0.5)
	for side in [-1.0, 1.0]:
		var sp := SphereMesh.new(); sp.radius = 0.012 * L; sp.height = 0.024 * L
		mi(s, sp, H, Vector3(side * 0.07 * L, y + 0.08 * L, tz))
		cyl(s, 0.0015 * L, 0.05 * L, Mats.get_m("gunmetal"), Vector3(side * 0.03 * L, y + 0.1 * L, tz + 0.01 * L))
	# side armour plates with trenches
	for side in [-1.0, 1.0]:
		for k in 14:
			var z := lerpf(-L * 0.3, L * 0.45, k / 13.0)
			var half_w := lerpf(0.025 * L, 0.26 * L, (z + L * 0.5) / L) * 0.5
			box(s, Vector3(0.01 * L, 0.03 * L, 0.04 * L), D, Vector3(side * (half_w + 0.004 * L), 0.0, z), Vector3(0, side * 9.0, 0), 0.5)
	# turret batteries
	var tx := []
	for k in 40:
		var z := rng.randf_range(-L * 0.3, L * 0.42)
		var half_w := lerpf(0.025 * L, 0.26 * L, (z + L * 0.5) / L) * 0.5
		var x := rng.randf_range(-half_w * 0.8, half_w * 0.8)
		var yy := 0.037 * L * lerpf(0.4, 1.0, (z + L * 0.5) / L)
		tx.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(0.012, 0.005, 0.016) * L), Vector3(x, yy, z)))
	multi(s, unit_box(), D, tx)
	# engines
	for e in [Vector3(0, 0, 0), Vector3(-0.07, 0, 0), Vector3(0.07, 0, 0), Vector3(-0.035, -0.022, 0), Vector3(0.035, -0.022, 0)]:
		engine(s, Vector3(e.x * L, e.y * L, L * 0.5), 0.016 * L, Color(1.0, 0.45, 0.2), 0.08 * L, Vector3.BACK, 3.0)
	# underside greebles and running lights
	greeble(s, Vector3(0, -0.06 * L, L * 0.15), Vector3.BACK, Vector3.LEFT, Vector3.DOWN, L * 0.6, 0.15 * L, 150, D, rng, 0.002, 0.015, 0.03)
	for k in 24:
		var z := lerpf(-L * 0.45, L * 0.45, k / 23.0)
		var half_w := lerpf(0.025 * L, 0.26 * L, (z + L * 0.5) / L) * 0.5
		beacon(s, Vector3(half_w * (1 if k % 2 == 0 else -1), 0.02 * L, z), Color(1.0, 0.3, 0.2), 0.0015 * L, 10.0)
	return s

## Boxy cargo transport / shuttle, ~22 m.
static func shuttle(seed := 5, lit := true) -> Node3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var s := Node3D.new()
	var W := Mats.get_m("hull_grey")
	mi(s, Geo.tbox(16.0, 6.0, 4.0, 3.5, 2.6, -0.4), W, Vector3(0, 0, -1.0), Vector3(0, 180, 0))
	box(s, Vector3(5.0, 3.0, 6.0), Mats.get_m("hull_white"), Vector3(0, 0.5, 6.5), Vector3.ZERO, 0.3)
	for side in [-1.0, 1.0]:
		box(s, Vector3(1.6, 1.6, 7.0), W, Vector3(side * 3.6, -0.6, 4.0), Vector3.ZERO, 0.3)
		engine(s, Vector3(side * 3.6, -0.6, 7.6), 0.65, Color(0.5, 0.75, 1.0), 4.0)
		if lit: beacon(s, Vector3(side * 3.0, -1.6, -7.0), Color(1.0, 0.9, 0.7), 0.18, 12.0)
	greeble(s, Vector3(0, 1.9, 0), Vector3.BACK, Vector3.RIGHT, Vector3.UP, 12, 4, 40, Mats.get_m("hull_dark"), rng)
	return s

# ------------------------------------------------------------------ megastructures
## Tall relay station: vertical spine with habitat discs, rings and antenna arrays. Height ~h.
static func relay_station(h := 1600.0, seed := 11) -> Node3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var s := Node3D.new()
	var H := Mats.get_m("hull_station"); var D := Mats.get_m("hull_dark")
	cyl(s, h * 0.012, h, H, Vector3(0, 0, 0), Vector3.ZERO, 16)
	cyl(s, h * 0.02, h * 0.3, D, Vector3(0, -h * 0.1, 0), Vector3.ZERO, 16)
	for i in 6:
		var y := lerpf(-h * 0.38, h * 0.36, i / 5.0)
		var r := h * (0.05 + 0.04 * rng.randf())
		mi(s, Geo.lathe(PackedVector2Array([Vector2(h * 0.012, -h * 0.012), Vector2(r, -h * 0.006), Vector2(r * 1.05, 0), Vector2(r, h * 0.006), Vector2(h * 0.012, h * 0.014)]), 32), H, Vector3(0, y, 0))
		if i % 2 == 1:
			mi(s, Geo.ring_arc(r * 1.6, r * 0.08, r * 0.05, 0, TAU, 64), D, Vector3(0, y, 0))
			for k in 6:
				var a := TAU * k / 6.0
				box(s, Vector3(r * 1.6, r * 0.02, r * 0.02), D, Vector3(cos(a), 0, sin(a)) * r * 0.8 + Vector3(0, y, 0), Vector3(0, -rad_to_deg(a), 0), 0.0)
	for k in 8:
		var y := rng.randf_range(-h * 0.45, h * 0.45)
		var a := rng.randf() * TAU
		box(s, Vector3(h * 0.08, h * 0.004, h * 0.03), Mats.get_m("hull_white"), Vector3(cos(a), 0, sin(a)) * h * 0.05 + Vector3(0, y, 0), Vector3(0, -rad_to_deg(a), 0), 0.0)
	for k in 30:
		beacon(s, Vector3(rng.randf_range(-1, 1) * h * 0.06, rng.randf_range(-0.5, 0.5) * h, rng.randf_range(-1, 1) * h * 0.06), Color(1.0, 0.75, 0.4) if k % 3 else Color(0.4, 0.8, 1.0), h * 0.002, 12.0)
	cyl(s, h * 0.002, h * 0.25, D, Vector3(0, h * 0.62, 0))
	beacon(s, Vector3(0, h * 0.75, 0), Color(1, 0.25, 0.2), h * 0.004, 20.0)
	return s

## City spire for the station skyline: tiered tower with fins and a needle. Height h.
static func spire(h: float, seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed
	var s := Node3D.new()
	var H := Mats.get_m("hull_tower"); var D := Mats.get_m("hull_dark")
	var r := h * rng.randf_range(0.06, 0.1)
	var prof := PackedVector2Array()
	var y := 0.0
	var tiers := rng.randi_range(4, 7)
	for i in tiers:
		var rr := r * (1.0 - float(i) / tiers * 0.75)
		var th := h * 0.7 / tiers
		prof.append(Vector2(rr, y)); prof.append(Vector2(rr * 0.92, y + th * 0.9)); prof.append(Vector2(rr * 1.06, y + th * 0.92)); prof.append(Vector2(rr * 0.9, y + th))
		y += th
	prof.append(Vector2(r * 0.12, h * 0.8)); prof.append(Vector2(r * 0.03, h))
	mi(s, Geo.lathe(prof, rng.randi_range(6, 10), false), H)
	for k in rng.randi_range(2, 4):
		var a := rng.randf() * TAU
		var fh := h * rng.randf_range(0.3, 0.6)
		mi(s, Geo.tbox(fh, r * 0.12, r * 0.9, r * 0.05, r * 0.2), D, Vector3(cos(a) * r * 0.9, fh * 0.5, sin(a) * r * 0.9), Vector3(-90, -rad_to_deg(a) + 90, 0))
	beacon(s, Vector3(0, h, 0), Color(1, 0.3, 0.2), h * 0.004, 14.0)
	return s

# ------------------------------------------------------------------ props
static func crate(parent: Node, pos: Vector3, size := Vector3(1.2, 0.9, 0.9), rot := 0.0, olive := false, collide := true) -> Node3D:
	var n := Node3D.new(); n.position = pos; n.rotation_degrees.y = rot; parent.add_child(n)
	var m := Mats.get_m("crate_olive" if olive else "crate_grey")
	box(n, size, m, Vector3(0, size.y * 0.5, 0), Vector3.ZERO, 0.04)
	for x in [-1.0, 1.0]:
		box(n, Vector3(0.08, size.y * 1.02, size.z * 1.02), Mats.get_m("gunmetal"), Vector3(x * size.x * 0.42, size.y * 0.5, 0), Vector3.ZERO, 0.02)
	box(n, Vector3(size.x * 0.3, 0.06, 0.04), Mats.get_m("black_metal"), Vector3(0, size.y * 0.75, size.z * 0.51), Vector3.ZERO, 0.01)
	if collide: col_box(n, size, Vector3(0, size.y * 0.5, 0))
	return n

static func barrel(parent: Node, pos: Vector3, col := Color(0.5, 0.2, 0.08)) -> Node3D:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	var m := Mats.sm("hull", {"base_col": col, "alt_col": col * 0.85, "scale": 3.0, "grime": 0.8, "wear": 0.8, "metal": 0.5, "rough": 0.55, "world_space": true})
	cyl(n, 0.32, 0.9, m, Vector3(0, 0.45, 0), Vector3.ZERO, 20)
	for y in [0.15, 0.75]: cyl(n, 0.335, 0.05, Mats.get_m("gunmetal"), Vector3(0, y, 0))
	return n

## Pipe bundle along a polyline.
static func pipes(parent: Node, pts: PackedVector3Array, count: int, r: float, spacing: Vector3, mats: Array) -> void:
	for i in count:
		var off := spacing * (i - (count - 1) * 0.5)
		var p2 := PackedVector3Array()
		for p in pts: p2.append(p + off)
		mi(parent, Geo.tube(p2, r * (0.8 + 0.4 * ((i * 37) % 5) / 5.0), 10), mats[i % mats.size()])

# ------------------------------------------------------------------ first-person rifle (detailed)
static func rifle() -> Node3D:
	var g := Node3D.new(); g.name = "Rifle"
	var body := Mats.sm("hull", {"base_col": Color(0.13, 0.135, 0.14), "alt_col": Color(0.1, 0.1, 0.105), "accent_col": Color(0.55, 0.55, 0.52), "accent": 0.25, "scale": 9.0, "grime": 0.5, "wear": 0.8, "metal": 0.6, "rough": 0.42, "groove": 0.6})
	var white := Mats.sm("hull", {"base_col": Color(0.62, 0.61, 0.58), "alt_col": Color(0.55, 0.54, 0.51), "accent_col": Color(0.15, 0.15, 0.15), "accent": 0.2, "scale": 9.0, "grime": 0.7, "wear": 0.8, "metal": 0.2, "rough": 0.55, "groove": 0.6})
	var gm := Mats.get_m("gunmetal"); var blk := Mats.get_m("black_metal")
	# receiver (barrel points -Z)
	box(g, Vector3(0.07, 0.085, 0.36), body, Vector3(0, 0, 0), Vector3.ZERO, 0.008)
	box(g, Vector3(0.074, 0.04, 0.26), white, Vector3(0, 0.028, -0.04), Vector3.ZERO, 0.008)
	box(g, Vector3(0.076, 0.03, 0.08), white, Vector3(0, -0.02, 0.06), Vector3.ZERO, 0.006)
	# handguard with vents
	box(g, Vector3(0.062, 0.07, 0.3), body, Vector3(0, -0.005, -0.33), Vector3.ZERO, 0.01)
	for k in 6:
		box(g, Vector3(0.066, 0.012, 0.028), blk, Vector3(0, 0.0, -0.22 - k * 0.042), Vector3.ZERO, 0.003)
	# top rail
	box(g, Vector3(0.026, 0.012, 0.6), gm, Vector3(0, 0.055, -0.15), Vector3.ZERO, 0.002)
	var teeth := []
	for k in 28: teeth.append(Transform3D(Basis().scaled(Vector3(0.03, 0.006, 0.008)), Vector3(0, 0.064, 0.13 - k * 0.021)))
	multi(g, unit_box(), gm, teeth)
	# barrel + muzzle brake
	cyl(g, 0.011, 0.22, gm, Vector3(0, 0.005, -0.58), Vector3(90, 0, 0), 14)
	cyl(g, 0.02, 0.07, blk, Vector3(0, 0.005, -0.7), Vector3(90, 0, 0), 12)
	for k in 3: box(g, Vector3(0.044, 0.008, 0.012), gm, Vector3(0, 0.005, -0.68 - k * 0.02), Vector3.ZERO, 0.002)
	# magazine
	mi(g, Geo.tbox(0.14, 0.03, 0.06, 0.03, 0.07, 0.0, 0.0), body, Vector3(0, -0.1, -0.05), Vector3(-80, 0, 0))
	box(g, Vector3(0.034, 0.03, 0.075), white, Vector3(0, -0.17, -0.035), Vector3(10, 0, 0), 0.006)
	# grip, trigger guard
	box(g, Vector3(0.036, 0.12, 0.045), Mats.get_m("rubber"), Vector3(0, -0.095, 0.11), Vector3(-18, 0, 0), 0.01)
	mi(g, Geo.tube(PackedVector3Array([Vector3(0, -0.04, 0.03), Vector3(0, -0.075, 0.04), Vector3(0, -0.075, 0.09), Vector3(0, -0.05, 0.1)]), 0.004, 6), gm)
	# stock
	box(g, Vector3(0.05, 0.08, 0.22), body, Vector3(0, -0.015, 0.29), Vector3.ZERO, 0.01)
	box(g, Vector3(0.055, 0.12, 0.03), Mats.get_m("rubber"), Vector3(0, -0.03, 0.405), Vector3.ZERO, 0.008)
	# foregrip
	box(g, Vector3(0.032, 0.1, 0.038), Mats.get_m("rubber"), Vector3(0, -0.09, -0.36), Vector3(8, 0, 0), 0.01)
	# side details: bolt, status light, accent stripe
	box(g, Vector3(0.012, 0.02, 0.05), Mats.get_m("chrome"), Vector3(0.04, 0.01, -0.02), Vector3.ZERO, 0.003)
	mi(g, Geo.rbox(Vector3(0.004, 0.012, 0.02), 0.002), Mats.fixture(Color(0.1, 0.5, 0.6), 0.3, 0.0, Color(0.3, 0.9, 1.0), 6.0), Vector3(0.037, 0.03, -0.12))
	box(g, Vector3(0.002, 0.012, 0.12), Mats.solid(Color(0.8, 0.45, 0.1), 0.5), Vector3(0.0372, -0.025, -0.33), Vector3.ZERO, 0.0)
	# red-dot sight: housing with glass and reticle
	var sight := Node3D.new(); sight.name = "Sight"; sight.position = Vector3(0, 0.1, -0.06); g.add_child(sight)
	box(sight, Vector3(0.06, 0.012, 0.09), blk, Vector3(0, -0.03, 0), Vector3.ZERO, 0.004)
	for x in [-1.0, 1.0]:
		box(sight, Vector3(0.008, 0.06, 0.09), blk, Vector3(x * 0.027, 0.0, 0), Vector3.ZERO, 0.003)
	box(sight, Vector3(0.06, 0.008, 0.09), blk, Vector3(0, 0.032, 0), Vector3.ZERO, 0.003)
	box(sight, Vector3(0.014, 0.016, 0.03), Mats.get_m("gunmetal"), Vector3(0.036, 0.01, 0.01), Vector3.ZERO, 0.003)
	var glass := QuadMesh.new(); glass.size = Vector2(0.046, 0.052)
	var gmat := Mats.sm("glow", {"col": Color(0.55, 0.08, 0.05), "energy": 0.6, "kind": 4})
	mi(sight, glass, gmat, Vector3(0, 0.002, -0.01), Vector3.ZERO, Vector3.ONE, false)
	var ret := QuadMesh.new(); ret.size = Vector2(0.02, 0.02)
	var rm := Mats.sm("reticle", {})
	var r := mi(sight, ret, rm, Vector3(0, 0.002, -0.012), Vector3.ZERO, Vector3.ONE, false)
	r.name = "Reticle"
	# muzzle flash anchor
	var mz := Node3D.new(); mz.name = "Muzzle"; mz.position = Vector3(0, 0.005, -0.75); g.add_child(mz)
	return g

## Box beam from a to b (cross-section w x h), "up" hint for roll.
static func beam(parent: Node, a: Vector3, b: Vector3, w: float, h: float, mat: Material, up := Vector3.UP, bevel := 0.01) -> MeshInstance3D:
	var d := b - a
	var l := d.length()
	var m := mi(parent, Geo.rbox(Vector3(w, h, l), bevel), mat)
	var z := d / l
	var x := up.cross(z).normalized()
	if x.length() < 0.1: x = Vector3.RIGHT
	var y := z.cross(x).normalized()
	m.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)
	return m

## Flat quad with a material, facing +Z of the given rotation.
static func quad(parent: Node, size: Vector2, mat: Material, pos: Vector3, rot := Vector3.ZERO, shadow := false) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size
	return mi(parent, q, mat, pos, rot, Vector3.ONE, shadow)

## Panel of small buttons/switches with lit indicators.
static func button_panel(parent: Node, c: Vector3, rot: Vector3, size: Vector2, rows: int, cols: int, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new(); n.position = c; n.rotation_degrees = rot; parent.add_child(n)
	box(n, Vector3(size.x, size.y, 0.02), Mats.get_m("console"), Vector3.ZERO, Vector3.ZERO, 0.004)
	var xs := []; var ls := []
	var lc := [Color(0.3, 0.8, 1.0), Color(1.0, 0.55, 0.15), Color(0.3, 1.0, 0.5), Color(1.0, 0.2, 0.15)]
	var lit := {}
	for c2 in lc: lit[c2] = []
	for r in rows:
		for k in cols:
			var p := Vector3((k + 0.5) / cols * size.x - size.x * 0.5, (r + 0.5) / rows * size.y - size.y * 0.5, 0.012)
			var bs := Vector3(size.x / cols * 0.6, size.y / rows * 0.5, 0.012)
			xs.append(Transform3D(Basis().scaled(bs), p))
			if rng.randf() < 0.45:
				var col: Color = lc[rng.randi() % lc.size()]
				lit[col].append(Transform3D(Basis().scaled(Vector3(bs.x * 0.35, bs.y * 0.25, 0.004)), p + Vector3(0, bs.y * 0.25, 0.008)))
	multi(n, unit_box(), Mats.get_m("plastic_dark"), xs, false)
	for col in lit:
		if lit[col].size() > 0: multi(n, unit_box(), Mats.fixture(col * 0.3, 0.4, 0.0, col, 4.0), lit[col], false)
	return n

static func engines_off(n: Node) -> void:
	for c in n.find_children("*", "Node3D", true, false):
		if c.is_in_group("engine_glow"): c.visible = false


static func _glass_mat() -> StandardMaterial3D:
	var key := "_canopy_glass"
	if Mats.cache.has(key): return Mats.cache[key]
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.5, 0.62, 0.72, 0.16)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.03; g.metallic = 0.3; g.metallic_specular = 0.9
	g.cull_mode = BaseMaterial3D.CULL_BACK     # outward-facing only: invisible from the pilot seat, reflective from outside
	g.rim_enabled = true; g.rim = 0.4; g.rim_tint = 0.6
	Mats.cache[key] = g
	return g

static func _pane(parent: Node3D, pts: Array, outward: Vector3, mat: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a: Vector3 = pts[0]; var b: Vector3 = pts[1]; var cc: Vector3 = pts[2]
	var n := (b - a).cross(cc - a).normalized()
	var p := pts.duplicate()
	if n.dot(outward) < 0.0: p.reverse(); n = -n
	# Godot front faces are clockwise when viewed from the front
	for i in range(1, p.size() - 1):
		st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(p[0])
		st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(p[i + 1])
		st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(p[i])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)

static func _cockpit_shell(s: Node3D, W: Material, G: Material, O: Material, interior: String, ext := true) -> void:
	var pit := Node3D.new(); pit.name = "FlightDeckShell"; pit.position = COURIER_PIT; s.add_child(pit)
	var P := Mats.solid(Color(0.36, 0.34, 0.31), 0.55, 0.3)             # interior wall panel
	var F := Mats.solid(Color(0.07, 0.075, 0.08), 0.6, 0.6)             # floor grating
	if not ext:
		_cockpit_inner(pit, P, F, interior)
		return
	# hull tub below the cabin floor and the side cheeks up to the window sill
	box(pit, Vector3(4.8, 1.75, 3.3), W, Vector3(0, -2.0, 0.05), Vector3.ZERO, 0.15)
	for side in [-1.0, 1.0]:
		mi(pit, Geo.tbox(3.2, 1.0, 0.75, 1.1, 0.75), W, Vector3(side * 1.9, -0.78, 0.0), Vector3(0, 180, 0))
		box(pit, Vector3(1.04, 0.06, 3.0), G, Vector3(side * 1.9, -0.38, 0.05), Vector3(0, 0, side * -8.0), 0.02)     # dark sill trim
		box(pit, Vector3(0.05, 0.1, 2.6), O, Vector3(side * 2.43, -0.62, 0.0), Vector3.ZERO, 0.01)                    # orange stripe
		# canopy side wall behind the B-pillar (outer skin + inner panel)
		var prof := PackedVector2Array([Vector2(0.62, -0.36), Vector2(1.62, -0.36), Vector2(1.62, 1.0), Vector2(0.36, 0.86)])
		mi(pit, Geo.prism(prof, 0.3), W, Vector3(side * 1.2, 0, 0), Vector3(0, -90, 0))
		mi(pit, Geo.prism(prof, 0.02), P, Vector3(side * 1.04, 0, 0), Vector3(0, -90, 0))
		# outer frame rails over the glass edges
		Kit.beam(pit, Vector3(side * 1.24, -0.29, -1.33), Vector3(side * 0.95, 0.82, -0.64), 0.12, 0.08, G, Vector3(0, 0.5, -1).normalized(), 0.02)
		Kit.beam(pit, Vector3(side * 1.36, -0.33, 0.62), Vector3(side * 1.03, 0.86, 0.37), 0.12, 0.08, G, Vector3(1, 0, 0), 0.02)
	# roof skin over the cabin and a lip above the windscreen
	mi(pit, Geo.tbox(2.4, 2.05, 0.14, 2.5, 0.2), W, Vector3(0, 0.95, 0.42))
	box(pit, Vector3(2.0, 0.1, 0.16), G, Vector3(0, 0.88, -0.68), Vector3(-30, 0, 0), 0.02)
	box(pit, Vector3(0.6, 0.06, 1.6), G, Vector3(0, 1.04, 0.6), Vector3.ZERO, 0.02)
	# cabin floor, rear bulkhead with hatch
	box(pit, Vector3(2.64, 0.04, 3.0), F, Vector3(0, -1.12, 0.1), Vector3.ZERO, 0.0)
	box(pit, Vector3(2.64, 2.1, 0.08), P, Vector3(0, -0.08, 1.58), Vector3.ZERO, 0.02)
	box(pit, Vector3(0.8, 1.7, 0.03), Mats.solid(Color(0.18, 0.18, 0.19), 0.5, 0.5), Vector3(0, -0.26, 1.53), Vector3.ZERO, 0.04)
	box(pit, Vector3(0.6, 0.03, 0.02), Mats.fixture(Color(0.1, 0.05, 0.0), 0.4, 0.0, Color(1.0, 0.55, 0.2), 2.0), Vector3(0, 0.7, 1.52), Vector3.ZERO, 0.0)
	# glass: windscreen and the two side lights
	var gm := _glass_mat()
	_pane(pit, [Vector3(-1.27, -0.28, -1.36), Vector3(1.27, -0.28, -1.36), Vector3(0.97, 0.84, -0.66), Vector3(-0.97, 0.84, -0.66)], Vector3(0, 0.55, -0.83), gm)
	for side in [-1.0, 1.0]:
		_pane(pit, [Vector3(side * 1.27, -0.28, -1.36), Vector3(side * 1.38, -0.33, 0.6), Vector3(side * 1.05, 0.85, 0.36), Vector3(side * 0.97, 0.84, -0.66)], Vector3(side, 0.25, 0), gm)
	if interior == "simple":
		var D := Mats.solid(Color(0.3, 0.29, 0.27), 0.6, 0.2)
		var prof2 := PackedVector2Array([Vector2(-0.72, -1.1), Vector2(-0.72, -0.64), Vector2(-0.86, -0.56), Vector2(-0.98, -0.32), Vector2(-1.3, -0.3), Vector2(-1.3, -1.1)])
		mi(pit, Geo.bprism(prof2, 2.3, 0.02), D, Vector3.ZERO, Vector3(0, -90, 0))
		box(pit, Vector3(1.0, 0.3, 0.03), Mats.fixture(Color(0.02, 0.05, 0.07), 0.2, 0.0, Color(0.3, 0.8, 1.0), 1.6), Vector3(0, -0.44, -0.9), Vector3(-24, 0, 0), 0.0)
		for side in [-1.0, 1.0]:
			box(pit, Vector3(0.62, 0.14, 0.6), Mats.solid(Color(0.16, 0.15, 0.14), 0.7, 0.1), Vector3(side * 0.6, -0.72, 0.2), Vector3.ZERO, 0.05)
			box(pit, Vector3(0.6, 0.9, 0.14), Mats.solid(Color(0.16, 0.15, 0.14), 0.7, 0.1), Vector3(side * 0.6, -0.25, 0.5), Vector3(-12, 0, 0), 0.05)
			box(pit, Vector3(0.4, 0.5, 0.03), Mats.fixture(Color(0.02, 0.05, 0.07), 0.2, 0.0, Color(1.0, 0.6, 0.25), 1.2), Vector3(side * 1.0, -0.45, -0.6), Vector3(-30, side * 30, 0), 0.0)
		omni(pit, Vector3(0, 0.4, 0.2), Color(1.0, 0.8, 0.6), 0.5, 2.5)


## Interior-only parts of the flight deck (used when the hull and canopy frame come from the Blender model).
static func _cockpit_inner(pit: Node3D, P: Material, F: Material, interior: String) -> void:
	for side in [-1.0, 1.0]:
		var prof := PackedVector2Array([Vector2(0.62, -0.36), Vector2(1.62, -0.36), Vector2(1.62, 1.0), Vector2(0.36, 0.86)])
		mi(pit, Geo.prism(prof, 0.02), P, Vector3(side * 1.04, 0, 0), Vector3(0, -90, 0))
	# cabin floor, rear bulkhead with hatch
	box(pit, Vector3(2.64, 0.04, 3.0), F, Vector3(0, -1.12, 0.1), Vector3.ZERO, 0.0)
	box(pit, Vector3(2.64, 2.1, 0.08), P, Vector3(0, -0.08, 1.58), Vector3.ZERO, 0.02)
	box(pit, Vector3(0.8, 1.7, 0.03), Mats.solid(Color(0.18, 0.18, 0.19), 0.5, 0.5), Vector3(0, -0.26, 1.53), Vector3.ZERO, 0.04)
	box(pit, Vector3(0.6, 0.03, 0.02), Mats.fixture(Color(0.1, 0.05, 0.0), 0.4, 0.0, Color(1.0, 0.55, 0.2), 2.0), Vector3(0, 0.7, 1.52), Vector3.ZERO, 0.0)
	# glass: windscreen and the two side lights
	var gm := _glass_mat()
	_pane(pit, [Vector3(-1.27, -0.28, -1.36), Vector3(1.27, -0.28, -1.36), Vector3(0.97, 0.84, -0.66), Vector3(-0.97, 0.84, -0.66)], Vector3(0, 0.55, -0.83), gm)
	for side in [-1.0, 1.0]:
		_pane(pit, [Vector3(side * 1.27, -0.28, -1.36), Vector3(side * 1.38, -0.33, 0.6), Vector3(side * 1.05, 0.85, 0.36), Vector3(side * 0.97, 0.84, -0.66)], Vector3(side, 0.25, 0), gm)
	if interior == "simple":
		var D := Mats.solid(Color(0.3, 0.29, 0.27), 0.6, 0.2)
		var prof2 := PackedVector2Array([Vector2(-0.72, -1.1), Vector2(-0.72, -0.64), Vector2(-0.86, -0.56), Vector2(-0.98, -0.32), Vector2(-1.3, -0.3), Vector2(-1.3, -1.1)])
		mi(pit, Geo.bprism(prof2, 2.3, 0.02), D, Vector3.ZERO, Vector3(0, -90, 0))
		box(pit, Vector3(1.0, 0.3, 0.03), Mats.fixture(Color(0.02, 0.05, 0.07), 0.2, 0.0, Color(0.3, 0.8, 1.0), 1.6), Vector3(0, -0.44, -0.9), Vector3(-24, 0, 0), 0.0)
		for side in [-1.0, 1.0]:
			box(pit, Vector3(0.62, 0.14, 0.6), Mats.solid(Color(0.16, 0.15, 0.14), 0.7, 0.1), Vector3(side * 0.6, -0.72, 0.2), Vector3.ZERO, 0.05)
			box(pit, Vector3(0.6, 0.9, 0.14), Mats.solid(Color(0.16, 0.15, 0.14), 0.7, 0.1), Vector3(side * 0.6, -0.25, 0.5), Vector3(-12, 0, 0), 0.05)
			box(pit, Vector3(0.4, 0.5, 0.03), Mats.fixture(Color(0.02, 0.05, 0.07), 0.2, 0.0, Color(1.0, 0.6, 0.25), 1.2), Vector3(side * 1.0, -0.45, -0.6), Vector3(-30, side * 30, 0), 0.0)
		omni(pit, Vector3(0, 0.4, 0.2), Color(1.0, 0.8, 0.6), 0.5, 2.5)
