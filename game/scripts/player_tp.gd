class_name PlayerTP
extends CharacterBody3D
## On-foot explorer. Physics owns the capsule, rendering owns the actor and camera.

const HEIGHT := 1.75
const RADIUS := 0.32
const SNAP := 0.4
const CAMERA_RADIUS := 0.15
const CAMERA_GAP := 0.035

var game: Node
var actor: Actor
var cam: Camera3D
var yaw := 0.0
var pitch := -6.0
var walk := 1.9             # Ctrl: careful walk
var cargo_pace:=1.
var armed:=false
var optic:=0.
var first_person:=0.
var zoom_fov:=42.
var recoil_view:=Vector2.ZERO
var shake:=Vector3.ZERO        # pitch, yaw, roll in radians
var fov_kick:=0.
var shove:=Vector3.ZERO        # a lunge asked for by a weapon, added to the walking speed
var step_back:=0.              # how much further the shoulder camera stands behind a blade
var jog := 4.6              # default pace
var run := 7.8              # Shift: sprint
var control := true
var passenger: Node
# Optional on-foot impulse controller. Only the city installs one.
var impact_response: Node
# Render-only support. A chair must never trap the physical capsule.
var rest_target:Node3D
var _seat_anchor:Node3D
var rest_blend:=0.
var soft_depth:=0.
var step_t := 0.0
var surface := "stone"
var cam_dist := 2.7
var shoulder := 0.55
var jump_v := 6.0             # ~1.0 m jump
var mantle_h := 1.95          # ledges up to this height (above the feet) can be climbed with jump
var mantle_t := -1.0          # >= 0 while climbing
var mantle_from := Vector3.ZERO
var mantle_to := Vector3.ZERO
var fov0 := 58.0
var step_h := 0.55            # ledges up to this height are stepped over automatically
var coyote := 0.0             # grace time after walking off an edge
var jump_buf := 0.0           # jump pressed slightly before landing still counts
var air := false
var _lens := preload("res://scripts/clearance_cast.gd").new()
# Set by the chapter to the bottom of its playable volume.
var minimum_y := -INF
var _ground_history: Array[Vector3] = []
var _core := PhysicsShapeQueryParameters3D.new()
var _pin_time := 0.
var _meshes: Array[GeometryInstance3D] = []
var _fade := 0.0
var _boom := 1.0
var _side := shoulder
var _view_yaw := 0.0
var _view_pitch := deg_to_rad(pitch)
var _facing := 0.0
var _previous_feet := Vector3.ZERO
var _grass_wake:=preload("res://scripts/grass_wake.gd").new()
var _last_feet := Vector3.ZERO
var _eye_y := 0.0
var _water_level := -INF
var _dip := 0.
var _stepping := false
var _blocked_time := 0.0
var _blocked_at := Vector3.ZERO
var _back_out := Vector3.ZERO
var _back_time := 0.0

static func make(g: Node, spec := {}, rig: Actor = null) -> PlayerTP:
	var p := PlayerTP.new()
	p.game = g
	p.actor = rig
	p._build(spec)
	return p

static func pilot_rig(spec := {}) -> Actor:
	var s := {"female": true, "height": 1.7, "top": Color("405463"), "pants": Color("222d39"), "hair": "ponytail", "hair_col": Color(0.06, 0.045, 0.035), "backpack": true, "skin": Color(0.74, 0.55, 0.45)}
	s.merge(spec, true)
	return Actor.make("C01", s)

func _build(spec: Dictionary) -> void:
	var c := CollisionShape3D.new(); var cs := CapsuleShape3D.new(); cs.radius = RADIUS; cs.height = HEIGHT
	c.shape = cs; c.position.y = HEIGHT * 0.5; add_child(c)
	safe_margin = 0.003
	max_slides = 8
	wall_min_slide_angle = 0.0
	floor_constant_speed = true
	floor_snap_length = SNAP
	floor_max_angle = deg_to_rad(50)
	if not actor: actor = pilot_rig(spec)
	add_child(actor)
	_meshes.assign(actor.find_children("*", "GeometryInstance3D", true, false))
	_lens.configure(collision_mask, [get_rid()])
	var probe := CapsuleShape3D.new()
	probe.radius = RADIUS - .03
	probe.height = HEIGHT - .06
	_core.shape = probe
	_core.exclude = [get_rid()]
	cam = Camera3D.new(); cam.fov = 58.0; cam.near = 0.05; cam.far = 30000.0
	cam.top_level = true
	add_child(cam)

func _ready() -> void:
	add_to_group("on_foot_player")
	face(rotation_degrees.y)
	rotation = Vector3.ZERO
	_reset_after_warp()
	game.take_mouse()
	cam.current = true

func settle_camera() -> void:
	_reset_after_warp()
	_place_camera(global_position, global_basis * Basis.from_euler(Vector3(_view_pitch, _view_yaw, 0.0)), 0.0)

func face(deg: float) -> void:
	yaw = deg
	_view_yaw = deg_to_rad(deg)
	_facing = _view_yaw
	actor.rotation.y = _facing

## A top-level camera does not inherit a spawn transform. Position its
## collision-tested boom before the parent samples the first frame.
func spawn_at(feet: Vector3, heading: float) -> void:
	global_position = feet
	face(heading)
	_reset_after_warp()
	var view := global_basis * Basis.from_euler(Vector3(_view_pitch, _view_yaw, 0.))
	_place_camera(feet, view, 0.)

## A floating-origin shift moves the entire world together. Keep the camera,
## cached footholds and any jump or climb in the same reference frame.
func shift_origin(delta: Vector3) -> void:
	_grass_wake.shift(delta)
	global_position += delta
	cam.global_position += delta
	_previous_feet += delta
	_last_feet += delta
	_eye_y += delta.y
	_blocked_at += delta
	mantle_from += delta
	mantle_to += delta
	for i in _ground_history.size(): _ground_history[i] += delta

## Opt in only on worlds with a wadeable, horizontal water table.
func enable_water_view(level: float) -> void:
	_water_level = level
	if not InputMap.has_action(&"look_underwater"):
		InputMap.add_action(&"look_underwater")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_C
		InputMap.action_add_event(&"look_underwater", key)

func _reset_after_warp() -> void:
	if impact_response and impact_response.active: impact_response.cancel_motion()
	_dip=0.
	rest_target=null
	_seat_anchor=null
	rest_blend=0.
	soft_depth=0.
	_ground_history.clear()
	_pin_time = 0.
	_previous_feet = global_position
	_last_feet = global_position
	_eye_y = global_position.y + 1.60
	_view_pitch = deg_to_rad(pitch)
	_view_yaw = deg_to_rad(yaw)
	_boom = 1.0
	_side = shoulder
	actor.position = Vector3.ZERO
	_stepping = false
	_blocked_time = 0.0
	_back_out = Vector3.ZERO
	mantle_t = -1.0
	coyote = 0.0
	jump_buf = 0.0
	air = false
	floor_snap_length = SNAP

# take_mouse drains the accumulator. A render frame between ticks can still turn
# the view immediately, and a physics tick gets the latest heading for steering.
func _look() -> void:
	var md: Vector2 = game.take_mouse()
	if (not control and not passenger) or md == Vector2.ZERO: return
	var weight:=lerpf(1.,zoom_fov/65.,optic)
	yaw = wrapf(yaw - md.x * 0.12*weight, -180.0, 180.0)
	pitch = clampf(pitch - md.y * 0.1*weight, -55.0, 40.0)

## The floor normal rotates from facet to facet on the inhabited ring.
## Keep yaw in the untilted world frame. Capsule, gravity, lens and ledge
## probes all use the same local vertical, including at the outer blocks.
func deck_up(normal:Vector3) -> void:
	if up_direction.is_equal_approx(normal):return
	up_direction=normal
	global_basis=Basis(Quaternion(Vector3.UP,normal))

func _physics_process(delta: float) -> void:
	if passenger: return
	if global_position.distance_squared_to(_last_feet) > 1.0:
		_reset_after_warp()
	_look()
	_previous_feet = global_position
	if impact_response and impact_response.active:
		impact_response.advance_motion(delta)
	elif mantle_t >= 0.0:
		_mantle_step(delta)
	else:
		_move(delta)
		if control and collision_mask and mantle_t < 0.: _guard_position(delta)
	_last_feet = global_position

# Keep a short trail on fixed, load-bearing ground. An ordinary slide
# contact cannot reach the smaller core, even on a slope or stair lip.
func _guard_position(delta: float) -> void:
	if global_position.y < minimum_y and _restore_ground(true): return
	var space := get_world_3d().direct_space_state
	_core.collision_mask = collision_mask
	_core.motion = Vector3.ZERO
	_core.transform = Transform3D(global_basis, global_position + up_direction * (HEIGHT * .5))
	if not space.intersect_shape(_core, 1).is_empty():
		# At a sharp lip a diagonal jump can end the slide inside the edge.
		# Resolve it this tick. Keep the vertical motion if it is clear.
		var previous := Transform3D(global_basis, _previous_feet + up_direction * (HEIGHT * .5))
		_core.transform = previous
		if space.intersect_shape(_core, 1).is_empty():
			var dy := up_direction * (global_position - _previous_feet).dot(up_direction)
			global_position = _previous_feet
			if not dy.is_zero_approx(): move_and_collide(dy)
			_core.transform = previous.translated(global_position - _previous_feet)
			if not space.intersect_shape(_core, 1).is_empty(): global_position = _previous_feet
			_pin_time = 0.
			return
		_core.transform = Transform3D(global_basis, global_position + up_direction * (HEIGHT * .5))
		_pin_time += delta
		if _pin_time >= .25:
			_pin_time = 0.
			_restore_ground(false)
		return
	_pin_time = 0.
	if not is_on_floor() or air or _stepping: return
	if not _ground_history.is_empty() and _ground_history.back().distance_squared_to(global_position) < .04: return
	if not _supported(global_position): return
	if _ground_history.size() == 18: _ground_history.pop_front()
	_ground_history.append(global_position)

func _supported(at: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(at + up_direction * .11, at - up_direction * .12, collision_mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider is StaticBody3D and hit.normal.dot(up_direction) >= cos(floor_max_angle)

func _restore_ground(below_level: bool) -> bool:
	var space := get_world_3d().direct_space_state
	for i in range(_ground_history.size() - 1, -1, -1):
		var at := _ground_history[i]
		var shift := at - global_position
		if not below_level and (shift.length_squared() > 10. or absf(shift.dot(up_direction)) > step_h): continue
		if not _supported(at): continue
		# Validate the entire destination including headroom. Ignore only the
		# original squeeze during the sweep, never a door across the retreat.
		if test_move(Transform3D(global_basis, at), up_direction * .015, null, .001, true): continue
		if not below_level:
			_core.motion = shift
			if space.cast_motion(_core)[0] < 1.: continue
			var center := _core.transform.origin
			var ray := PhysicsRayQueryParameters3D.create(center, center + shift, collision_mask, [get_rid()])
			if not space.intersect_ray(ray).is_empty(): continue
		global_position = at
		velocity = Vector3.ZERO
		_reset_after_warp()
		return true
	return false

func _move(delta: float) -> void:
	var input := Input.get_vector("l", "r", "f", "b") if control else Vector2.ZERO
	var b := global_basis * Basis(Vector3.UP, deg_to_rad(yaw))
	var dir := b * Vector3(input.x, 0, input.y)
	var spd := jog
	if control and Input.is_action_pressed("sprint"): spd = run*cargo_pace
	elif control and Input.is_action_pressed("down"): spd = walk
	if optic>.01:spd=lerpf(minf(spd,jog),walk,optic)
	if not _back_out.is_zero_approx():
		# Steering away, releasing the key or jumping immediately returns control.
		if dir.dot(_back_out) > -0.98 or Input.is_action_just_pressed("jump"):
			_back_out = Vector3.ZERO
		else:
			_back_time -= delta
			dir = _back_out if _back_time > 0.0 else dir.slide(_back_out)
			spd = walk
	var target := dir * spd + shove
	var grounded := is_on_floor() or _stepping
	_stepping = false
	var hv := velocity.slide(up_direction)
	var vertical := velocity.dot(up_direction)
	var accel := 18.0 if hv.dot(target) >= 0.0 else 26.0
	if dir.is_zero_approx(): accel = 30.0
	if not grounded: accel *= 0.4
	hv = hv.lerp(target, 1.0 - exp(-accel * delta))
	if hv.length_squared() < 0.0025: hv = Vector3.ZERO
	coyote = 0.12 if grounded else maxf(coyote - delta, 0.0)
	jump_buf = 0.15 if (control and Input.is_action_just_pressed("jump")) else maxf(jump_buf - delta, 0.0)
	# jump at a ledge (or while in the air against one): climb it if it is within reach
	if jump_buf > 0.0 and _try_mantle(b * Vector3(0, 0, -1) if dir.length() < 0.1 else dir.normalized()):
		jump_buf = 0.0; return
	if jump_buf > 0.0 and coyote > 0.0:
		vertical = jump_v; coyote = 0.0; jump_buf = 0.0; air = true
		floor_snap_length = 0.0
		if actor.has_method("jump"): actor.jump()
		game.sfx.play("step_" + surface, -6.0, 0.8)
	elif not grounded:
		vertical -= 18.0 * delta
		if vertical < 0.0 and not Input.is_action_pressed("jump"): vertical -= 10.0 * delta   # short hop on release
	else:
		vertical = minf(vertical, -0.5) if vertical <= 0.0 else vertical
	velocity = hv + up_direction * vertical
	var pre := global_position
	move_and_slide()
	if grounded and not air and velocity.dot(up_direction) <= 0.5 and dir.length() > 0.1:
		_try_step(pre, hv, delta)
	if is_on_floor() or _stepping:
		floor_snap_length = SNAP
		if air:
			air = false
			game.sfx.play("step_" + surface, -4.0, 0.7)
	var travel := global_position - pre
	_watch_progress(delta, dir)
	_animate_walk(delta, travel)

func _animate_walk(delta: float, travel: Vector3) -> void:
	travel = global_basis.inverse() * travel
	var hs := Vector2(travel.x, travel.z).length() / delta
	actor.speed = hs
	actor.state = "walk" if hs > 0.15 else "idle"
	if hs <= 0.15: return
	_facing = atan2(-travel.x, -travel.z)
	if is_on_floor() or _stepping:
		step_t += delta * hs * 0.62
		if step_t > 1.0:
			step_t -= 1.0
			game.sfx.play("step_" + surface, -10.0 + (3.0 if hs > 3.0 else 0.0), randf_range(0.9, 1.1))

func _watch_progress(delta: float, dir: Vector3) -> void:
	# A squeezed capsule can vibrate by a few millimetres without making progress.
	if dir.length() > 0.5 and _back_out.is_zero_approx() and not air:
		if _blocked_time == 0.0 or global_position.distance_to(_blocked_at) > 0.05:
			_blocked_at = global_position
			_blocked_time = 0.0
		_blocked_time += delta
		if _blocked_time >= 0.35:
			_blocked_time = 0.0
			_check_pinch(dir.normalized())
	else:
		_blocked_time = 0.0

## Back out of a narrowing gap or low stair underside, never a single wall.
## Use normal swept movement and brake until the player changes direction.
func _check_pinch(dir: Vector3) -> void:
	var hit := KinematicCollision3D.new()
	var overhead := test_move(global_transform, up_direction * 0.055, hit)
	if not overhead or hit.get_normal().dot(dir) > -0.05:
		var side := dir.cross(up_direction) * 0.08
		if not test_move(global_transform, side, hit): return
		var left := hit.get_normal()
		if not test_move(global_transform, -side, hit): return
		var right := hit.get_normal()
		if left.dot(right) > -0.35 or (left + right).dot(dir) > -0.08: return
	# Don't retreat over a drop or through an obstacle behind us.
	var retreat := -dir * 0.35
	if test_move(global_transform, retreat): return
	if not test_move(global_transform.translated(retreat), (-up_direction) * SNAP, hit): return
	if hit.get_normal().dot(up_direction) < cos(floor_max_angle): return
	_back_out = -dir
	_back_time = 0.20

## Retry a blocked stride from the original feet, using only this tick's motion.
## All three legs are swept with the full capsule, including under low ceilings.
func _try_step(pre: Vector3, speed: Vector3, delta: float) -> void:
	var want := speed * delta
	var progress := (global_position - pre).dot(want)
	if want.length() < 0.002 or progress > want.length_squared() * 0.62: return
	var hit := KinematicCollision3D.new()
	var start := Transform3D(global_basis, pre)
	var lift := step_h + 0.02
	if test_move(start, up_direction * lift, hit):
		lift = hit.get_travel().dot(up_direction) - safe_margin
		if lift < 0.02: return
	var up := start.translated(up_direction * lift)
	var stride := want
	if test_move(up, stride, hit):
		# Preserve the part along a railing when steering diagonally into it.
		var wall := hit.get_normal().slide(up_direction).normalized()
		stride = want.slide(wall)
		if stride.dot(want) <= maxf(progress, 0.0) or test_move(up, stride): return
	var over := up.translated(stride)
	if not test_move(over, (-up_direction) * lift, hit): return
	var landing := over.origin + hit.get_travel()
	var height := (landing - pre).dot(up_direction)
	if height <= maxf(0., (global_position - pre).dot(up_direction)) + .003 or height > step_h: return
	if (hit.get_position() - pre).dot(up_direction) > step_h: return
	if hit.get_normal().dot(up_direction) < cos(floor_max_angle):
		# At walking speed the rounded foot first touches the lip. Verify
		# flat tread just beyond it without advancing the player to that point.
		var lip := hit.get_position() - hit.get_normal().slide(up_direction).normalized() * 0.025
		var from := lip + up_direction * (lift - (lip - pre).dot(up_direction))
		var ray := PhysicsRayQueryParameters3D.create(from, from + (-up_direction) * lift, collision_mask, [get_rid()])
		var tread := get_world_3d().direct_space_state.intersect_ray(ray)
		if tread.is_empty() or tread.normal.dot(up_direction) < cos(floor_max_angle): return
		var top:float = (tread.position - pre).dot(up_direction)
		if top < height or top > step_h: return
	global_position = landing
	velocity = stride / delta
	_stepping = true

## Mantle: find a ledge in front, no higher than mantle_h above the feet, with room to stand on top.
func _try_mantle(fdir: Vector3) -> bool:
	var wd := fdir.slide(up_direction).normalized()
	if wd.length() < 0.5: return false
	if not test_move(global_transform, wd * 0.45): return false          # nothing in front to climb
	var lift := mantle_h + 0.1
	if test_move(global_transform, up_direction * lift): return false   # no headroom
	var up := global_transform.translated(up_direction * lift)
	var fwd := wd * 0.75
	if test_move(up, fwd): return false                                 # wall goes higher than we can reach
	var over := up.translated(fwd)
	var kc := KinematicCollision3D.new()
	if not test_move(over, -up_direction * (lift + .05), kc): return false
	if kc.get_collider() is Node and kc.get_collider().is_in_group("resident_body"): return false
	var rise := lift + kc.get_travel().dot(up_direction)
	if rise < step_h or rise > mantle_h + 0.01 or kc.get_normal().dot(up_direction) < 0.7: return false
	mantle_from = global_position; mantle_to = global_position + fwd + up_direction * (rise + .02)
	mantle_t = 0.0; velocity = Vector3.ZERO
	if actor.has_method("jump"): actor.jump()
	game.sfx.play("step_" + surface, -5.0, 0.75)
	return true

func _mantle_step(delta: float) -> void:
	# up first, then over the lip: 0.4 s
	mantle_t += delta / 0.4
	var k := clampf(mantle_t, 0.0, 1.0)
	var ky := clampf(k / 0.6, 0.0, 1.0); var kz := clampf((k - 0.55) / 0.45, 0.0, 1.0)
	ky = 1.0 - (1.0 - ky) * (1.0 - ky); kz = kz * kz * (3.0 - 2.0 * kz)
	var next := mantle_from.lerp(mantle_to, kz)
	next += up_direction * (mantle_to - mantle_from).dot(up_direction) * (ky - kz)
	# A door or overhang can obstruct the actual arc after the ledge probe.
	if move_and_collide(next - global_position):
		mantle_t = -1.0
		floor_snap_length = SNAP
		return
	actor.state = "walk"; actor.speed = 1.0
	if k >= 1.0:
		mantle_t = -1.0; velocity = Vector3.ZERO; floor_snap_length = SNAP; air = false
		game.sfx.play("step_" + surface, -6.0, 0.9)

func _exit_tree()->void:
	_grass_wake.clear()

func _notification(what:int)->void:
	if what==NOTIFICATION_DISABLED and _grass_wake:
		_grass_wake.clear()

func _process(delta: float) -> void:
	if passenger:
		# Camera and passenger sample the same carriage pose, even between physics ticks.
		passenger.advance(delta,self)
		_previous_feet = global_position
		_last_feet = global_position
		_eye_y = global_position.y+1.60
	elif global_position.distance_squared_to(_last_feet) > 1.0:
		_reset_after_warp()
	_look()
	var feet := _previous_feet.lerp(global_position, Engine.get_physics_interpolation_fraction())
	if is_instance_valid(rest_target):
		if passenger or armed or not control or mantle_t>=0. or not is_on_floor() or velocity.length_squared()>.25 or feet.distance_to(rest_target.global_position)>1.39:
			rest_target=null
	if is_instance_valid(rest_target):_seat_anchor=rest_target
	if not is_instance_valid(_seat_anchor) or passenger or not is_on_floor() or feet.distance_to(_seat_anchor.global_position)>1.42:
		rest_blend=0.
		_seat_anchor=null
	else:
		rest_blend=move_toward(rest_blend,1. if is_instance_valid(rest_target) else 0.,delta*4.1)
		if rest_blend==0.:_seat_anchor=null
	var seated:=smoothstep(0.,1.,rest_blend)
	if seated>0.:feet=feet.lerp(_seat_anchor.global_position,seated)
	if is_instance_valid(rest_target):
		actor.state="sit"
		actor.speed=0.
	elif soft_depth>0. and is_on_floor():
		feet-=up_direction*soft_depth
	actor.global_position = feet
	_grass_wake.follow(feet,delta,not passenger and not air and mantle_t<0. and (is_on_floor() or _stepping) and is_visible_in_tree())
	actor.rotation.y = lerp_angle(actor.rotation.y, deg_to_rad(yaw) if armed else _facing, 1.0 - exp(-15.0 * delta))
	if seated>0.:
		var axis:=global_basis.inverse()*_seat_anchor.global_basis.z
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(axis.x,axis.z),seated)
	var look_weight := 1.0 - exp(-95.0 * delta)
	_view_yaw = lerp_angle(_view_yaw, deg_to_rad(yaw), look_weight)
	_view_pitch = lerpf(_view_pitch, deg_to_rad(pitch), look_weight)
	var sp := velocity.slide(up_direction).length()
	var sprint := clampf((sp - jog) / (run - jog), 0.0, 1.0) if run > jog else 0.0
	cam.fov = lerpf(cam.fov, lerpf(fov0+sprint*9.,zoom_fov,optic)+fov_kick, 1.0 - exp(-(16. if armed else 5.) * delta))
	var eye_drop:float=impact_response.eye_drop if impact_response else 0.
	_eye_y = lerpf(_eye_y, feet.y + 1.60-.47*seated-eye_drop, 1.0 - exp(-18.0 * delta))
	if is_finite(_water_level):
		# Move the lens, never the capsule. The ordinary swept camera still
		# prevents looking through rocks, bridge supports or a steep bank.
		var target := 0.
		if first_person>.99 and cam.current and control and not passenger and not armed and seated==0. and mantle_t<0. and is_on_floor() and Input.is_action_pressed(&"look_underwater"):
			target = smoothstep(.35,.64,_water_level-feet.y)
		_dip = move_toward(_dip, target, delta*1.4) if first_person>.99 else 0.
	_place_camera(feet, global_basis * Basis.from_euler(Vector3(_view_pitch+recoil_view.y+shake.x, _view_yaw+recoil_view.x+shake.y, shake.z)), delta)

# Cast from inside the actual capsule every frame. Even at a corner the shoulder
# offset and the interpolated follow offset must stay on our side of the wall.
func _place_camera(feet: Vector3, view: Basis, delta: float) -> void:
	var anchor := global_position + up_direction * 1.5
	var space := get_world_3d().direct_space_state
	if _lens.query.collision_mask != collision_mask: _lens.configure(collision_mask, [get_rid()])
	_lens.fit(cam, CAMERA_RADIUS)
	var trapped := false
	if collision_mask and not _lens.clear(space, anchor):
		# A moving leaf may already touch the lens. Stay on the character's
		# side and find a clear pivot before attempting any outward sweep.
		trapped = true
		for offset in [(-up_direction)*.25, (-up_direction)*.55, (-up_direction)*.85, -view.z*.15, -view.z*.29]:
			if _lens.clear(space, anchor + offset):
				anchor += offset
				trapped = false
				break
	var recover := 1.0 - exp(-9.0 * delta)
	# Recenter in narrow passages before the shoulder puts a wall across
	# the middle of the screen. In open space keep the original framing.
	var reach := shoulder + .62
	var side_limit := maxf(0., reach * _lens.fraction(space, anchor, view.x * reach, CAMERA_GAP) - .62)
	_side = minf(side_limit, lerpf(_side, shoulder, recover))
	var eye := feet + up_direction * (_eye_y - feet.y)
	if _dip>0.:
		# Ease through the meniscus, keeping a small nonzero crossing speed
		# so both sides of the waterline can be seen together at 30 Hz.
		var low := feet+up_direction*.285-view.z.slide(up_direction)*.16
		var cut := clampf((eye.y-_water_level)/maxf(.1,eye.y-low.y),.27,.77)
		var span := cut*smoothstep(0.,.5,_dip)+(1.-cut)*smoothstep(.5,1.,_dip)
		eye = eye.lerp(low,lerpf(span,smoothstep(0.,1.,_dip),.085))
	var offset := eye - anchor + (view.x * _side + view.z * (cam_dist+step_back))*(1.-first_person)
	# Pull in immediately. Only the return to full distance may be smoothed.
	_boom = minf(0. if trapped else _lens.fraction(space, anchor, offset, CAMERA_GAP), lerpf(_boom, 1.0, recover))
	cam.global_transform = Transform3D(view, anchor + offset * _boom)
	# Fade out the head and backpack before the lens reaches them. Only
	# touch render instances during the short transition into/out of close-up.
	var distance := cam.global_position.distance_to(feet + up_direction * 1.5)
	# Gone altogether at arm's length: the last few hundredths would hang in the picture as a tinted film.
	var fade := 1.0 - smoothstep(0.62 if armed else 0.48, 0.95, distance)
	if first_person>.99 and (_dip>0. or (impact_response and impact_response.active)): fade=1.
	if not is_equal_approx(_fade, fade):
		_fade = fade
		actor.visible = fade < 1.0
		for mesh in _meshes: mesh.transparency = fade

