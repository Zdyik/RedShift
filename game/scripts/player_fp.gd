class_name PlayerFP
extends CharacterBody3D
## Zero-g first-person shooter: 6-DOF thrust with drag, armoured arms holding the rifle, ADS through
## the red-dot sight, recoil, tracers, sparks, grenades, medkit / stim, oxygen drain.

signal shot_hit(collider: Object, point: Vector3, dmg: float)

var game: Node
var head: Node3D
var cam: Camera3D
var vm: Node3D            # viewmodel root
var rifle: Node3D
var muzzle: Node3D
var flash_light: OmniLight3D
var flash_mesh: MeshInstance3D
var yaw := 0.0
var pitch := 0.0
var control := true
var hp := 100.0
var o2 := 96.0
var ammo := 30
var reserve := 240
var fire_t := 0.0
var reload_t := 0.0
var ads := 0.0
var recoil := Vector2.ZERO
var kick := 0.0
var sway := Vector2.ZERO
var bob := 0.0
var stim_t := 0.0
var items := [3, 2, 1]
var grenades := 3
var hurt_cd := 0.0
var spawn := Vector3.ZERO
var world: Node3D

static func make(g: Node) -> PlayerFP:
	var p := PlayerFP.new(); p.game = g; p._build()
	return p

func _build() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.35; s.height = 1.5; c.shape = s; add_child(c)
	head = Node3D.new(); head.position.y = 0.45; add_child(head)
	cam = Camera3D.new(); cam.fov = 74; cam.near = 0.02; cam.far = 600.0
	head.add_child(cam)
	vm = Node3D.new(); cam.add_child(vm)
	rifle = Kit.rifle()
	vm.add_child(rifle)
	muzzle = rifle.get_node("Muzzle")
	_arms()
	for n in rifle.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash_light = OmniLight3D.new(); flash_light.light_color = Color(1.0, 0.7, 0.35); flash_light.omni_range = 6.0; flash_light.light_energy = 0.0
	muzzle.add_child(flash_light)
	var q := QuadMesh.new(); q.size = Vector2(0.22, 0.22)
	flash_mesh = Kit.mi(muzzle, q, Mats.glow(Color(1.0, 0.65, 0.3), 6.0, 2), Vector3(0, 0, -0.06), Vector3.ZERO, Vector3.ONE, false)
	var q2 := QuadMesh.new(); q2.size = Vector2(0.12, 0.4)
	Kit.mi(flash_mesh, q2, Mats.glow(Color(1.0, 0.7, 0.35), 5.0, 2), Vector3(0, 0, -0.1), Vector3(90, 0, 0), Vector3.ONE, false)
	flash_mesh.visible = false

func _arms() -> void:
	var white := Mats.sm("hull", {"base_col": Color(0.6, 0.6, 0.58), "alt_col": Color(0.52, 0.52, 0.5), "accent_col": Color(0.12, 0.12, 0.12), "accent": 0.25, "scale": 7.0, "grime": 0.8, "wear": 0.9, "metal": 0.2, "rough": 0.55, "groove": 0.5})
	var dark := Mats.solid(Color(0.06, 0.06, 0.065), 0.7)
	var glove := Mats.solid(Color(0.08, 0.075, 0.07), 0.65)
	for side in [[Vector3(0.0, -0.13, 0.1), Vector3(0.12, -0.32, 0.42)], [Vector3(-0.02, -0.12, -0.36), Vector3(-0.2, -0.36, 0.05)]]:
		var hand: Vector3 = side[0]; var elbow: Vector3 = side[1]
		Kit.box(rifle, Vector3(0.08, 0.1, 0.09), glove, hand, Vector3(-15, 0, 0), 0.02)
		Kit.beam(rifle, hand + Vector3(0, -0.02, 0.06), elbow, 0.085, 0.09, dark, Vector3.UP, 0.03)
		Kit.beam(rifle, hand.lerp(elbow, 0.35) + Vector3(0, -0.01, 0), hand.lerp(elbow, 0.85), 0.11, 0.1, white, Vector3.UP, 0.025)
		Kit.beam(rifle, elbow, elbow + Vector3(0.05 if elbow.x > 0 else -0.05, -0.15, 0.3), 0.13, 0.13, white, Vector3.UP, 0.03)

func _ready() -> void:
	spawn = global_position
	cam.current = true

func _physics_process(delta: float) -> void:
	if not control:
		velocity = velocity.lerp(Vector3.ZERO, delta * 2.0); move_and_slide(); return
	var md: Vector2 = game.take_mouse()
	var sens := 0.1 * (0.6 if ads > 0.5 else 1.0)
	yaw -= md.x * sens; pitch = clampf(pitch - md.y * sens, -85, 85)
	sway = sway.lerp(Vector2(-md.x, md.y) * 0.0015, delta * 8.0)
	rotation_degrees.y = yaw
	head.rotation_degrees.x = pitch + recoil.y
	var inp := Input.get_vector("l", "r", "f", "b")
	var up := (1.0 if Input.is_action_pressed("jump") else 0.0) - (1.0 if Input.is_action_pressed("down") else 0.0)
	var dir := (cam.global_transform.basis * Vector3(inp.x, 0, inp.y)) + Vector3.UP * up
	var acc := 7.0 * (1.4 if stim_t > 0.0 else 1.0)
	velocity += dir.limit_length(1.0) * acc * delta
	velocity = velocity.lerp(Vector3.ZERO, clampf(delta * 1.6, 0, 1))
	velocity = velocity.limit_length(4.5)
	move_and_slide()
	recoil = recoil.lerp(Vector2.ZERO, delta * 9.0)

func _process(delta: float) -> void:
	if not control: return
	var hud: Hud = game.hud
	fire_t -= delta; hurt_cd -= delta; stim_t -= delta
	o2 = maxf(0.0, o2 - delta * 0.06)
	# ADS
	var want_ads := 1.0 if Input.is_action_pressed("aim") and reload_t <= 0.0 else 0.0
	ads = move_toward(ads, want_ads, delta * 6.0)
	cam.fov = lerpf(74.0, 52.0, ads)
	# viewmodel placement: hip vs sight aligned to centre
	bob += delta * (1.0 + velocity.length())
	var hip := Vector3(0.2, -0.2, -0.38)
	var sight := Vector3(0.0, -0.102, -0.26)
	var p := hip.lerp(sight, ads)
	p += Vector3(sway.x, sway.y, 0) * (1.0 - ads * 0.7)
	p += Vector3(sin(bob * 0.7) * 0.006, sin(bob * 1.1) * 0.006, 0) * (1.0 - ads * 0.8)
	p.z += kick
	if reload_t > 0.0: p += Vector3(0, -0.12, 0.05) * sin(clampf(reload_t / 1.8, 0, 1) * PI)
	vm.position = p
	vm.rotation_degrees = Vector3(kick * 60.0 + (sin(clampf(reload_t / 1.8, 0, 1) * PI) * 25.0 if reload_t > 0 else 0.0), 0, 0)
	kick = lerpf(kick, 0.0, delta * 14.0)
	# fire
	if reload_t > 0.0:
		reload_t -= delta
		if reload_t <= 0.0:
			var n := mini(30 - ammo, reserve); ammo += n; reserve -= n
	elif Input.is_action_pressed("fire") and fire_t <= 0.0 and not hud.dialogue_active():
		if ammo > 0: _shoot()
		else: _reload()
	if Input.is_action_just_pressed("reload") and ammo < 30 and reserve > 0 and reload_t <= 0.0: _reload()
	if Input.is_action_just_pressed("item1") and items[0] > 0 and hp < 100.0:
		items[0] -= 1; hp = minf(100.0, hp + 45.0); game.sfx.play("heal")
	if Input.is_action_just_pressed("item2") and items[1] > 0:
		items[1] -= 1; stim_t = 10.0; o2 = minf(100.0, o2 + 10.0); game.sfx.play("heal", -4.0, 1.3)
	if Input.is_action_just_pressed("grenade") and grenades > 0: _grenade()
	flash_mesh.visible = fire_t > 0.05
	flash_light.light_energy = 3.0 if fire_t > 0.05 else 0.0
	if flash_mesh.visible: flash_mesh.rotation_degrees.z = randf() * 360.0
	hud.fp.hp = hp; hud.fp.o2 = o2; hud.fp.ammo = ammo; hud.fp.reserve = reserve; hud.fp.items = items; hud.fp.gren = grenades
	hud.fp.reload = (1.0 - reload_t / 1.8) if reload_t > 0.0 else 0.0
	hud.fp.ads = ads

func _reload() -> void:
	if reserve <= 0: return
	reload_t = 1.8; game.sfx.play("reload")

func _shoot() -> void:
	fire_t = 0.095; ammo -= 1
	kick = 0.035
	recoil += Vector2(randf_range(-0.3, 0.3), 0.9 * (0.5 if ads > 0.5 else 1.0))
	game.sfx.play("rifle", -3.0, randf_range(0.95, 1.05))
	var spread := 0.004 if ads > 0.5 else 0.018
	var from := cam.global_position
	var dir := (-cam.global_transform.basis.z + cam.global_transform.basis.x * randf_range(-spread, spread) + cam.global_transform.basis.y * randf_range(-spread, spread)).normalized()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 200.0)
	q.exclude = [get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var end := from + dir * 200.0
	if r:
		end = r.position
		shot_hit.emit(r.collider, r.position, 22.0)
		Fx.sparks(world, r.position, r.normal, Color(1.0, 0.7, 0.35))
	Fx.tracer(world, muzzle.global_position, end, Color(1.0, 0.75, 0.4))

func _grenade() -> void:
	grenades -= 1
	var g := Node3D.new(); world.add_child(g)
	g.global_position = cam.global_position + -cam.global_transform.basis.z * 0.6
	Kit.cyl(g, 0.05, 0.11, Mats.get_m("gunmetal"))
	Kit.beacon(g, Vector3(0, 0.07, 0), Color(1, 0.2, 0.1), 0.015, 8.0)
	var v := -cam.global_transform.basis.z * 11.0 + velocity
	var life := [1.6]
	g.set_meta("v", v)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(g):
			g.global_position += g.get_meta("v") * get_process_delta_time()
			g.rotate_x(get_process_delta_time() * 6.0), 0.0, 1.0, 1.6)
	tw.tween_callback(func():
		var p := g.global_position
		g.queue_free()
		Fx.explosion(world, p, 1.0)
		game.sfx.play_at("explosion", p, world, 4.0)
		for b in world.get_tree().get_nodes_in_group("enemy_body"):
			if b.global_position.distance_to(p) < 6.5: shot_hit.emit(b, b.global_position, 120.0))

func damage(d: float) -> void:
	if hurt_cd > 0.0 and d < 20.0: return
	hurt_cd = 0.12
	hp -= d * (0.6 if stim_t > 0.0 else 1.0)
	game.hud.vignette = minf(1.0, game.hud.vignette + 0.35)
	game.sfx.play("hurt", -6.0)
	if hp <= 0.0:
		hp = 100.0
		global_position = spawn
		velocity = Vector3.ZERO
		game.hud.show_card("", Loc.t("c6_dead"))
