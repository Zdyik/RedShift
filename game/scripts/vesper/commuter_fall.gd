extends CharacterBody3D
## Only create a physics body while a commuter is off their normal route.
## The traffic solver owns vehicle impulses. Godot sweeps the falling
## capsule against the road, kerb, walls and street furniture.
const G := 9.81
const Injury = preload("res://scripts/vesper/pedestrian_hit.gd")
var actor: Actor
var target: Vector3
var returning := false
var _shape := CollisionShape3D.new()
var _radius := .29
var _arm := .5
var _age := 0.
var _rest := 0.
var _hold := 0.
var _down := 0.
var _start_down := 0.
var _force := 0.
var _yaw := 0.
var _floor := false

func begin(person: Actor, v: Vector3) -> void:
	actor = person
	position = actor.position
	target = position
	velocity = v
	collision_layer = 0
	collision_mask = 1
	platform_floor_layers = 0
	floor_snap_length = .17
	floor_max_angle = deg_to_rad(65.)
	var shape := CapsuleShape3D.new()
	shape.radius = _radius
	shape.height = actor.spec.height * .95
	_arm = shape.height*.5-_radius
	_shape.shape = shape
	_shape.position.y = _radius + _arm
	add_child(_shape)

func hit(delta_v: Vector3, speed: float, normal: Vector3) -> void:
	# A bumper can push a prone person without replaying the whole fall.
	velocity += delta_v
	if not returning and _age < .32 and _force > speed: return
	_start_down = _down
	_force = maxf(speed, _down*4.)
	_hold = clampf((_force-2.)*.21,.16,4.5)
	_yaw = atan2(normal.x,normal.z)
	_rest = 0.
	_age = 0.
	returning = false
	actor.state = "idle"
	actor.speed = 0.
	actor.prop_r.rotation = Vector3.ZERO
	_harm(Injury.health_cost(speed))

func _harm(amount: float) -> void:
	if amount<=0.: return
	actor.health = maxf(0.,actor.health-amount)
	actor.exposed = 8.
	if actor.health<=0.:
		_hold = maxf(4.5,_hold)
		actor.down_time = _hold+1.

func height() -> float:
	return 2.*(_radius+_arm*cos(_down*PI*.5))

# Return true only when the route is physically reachable again.
func step(dt: float, wet: float) -> bool:
	_age += dt
	if returning:
		var gap := target-position
		gap.y = 0.
		if gap.length_squared()<.005 and absf(target.y-position.y)<.18: return true
		if not gap.is_zero_approx():
			var dir := gap.normalized()
			var speed := minf(2.7,gap.length()/dt)
			velocity.x = dir.x*speed
			velocity.z = dir.z*speed
			actor.speed = speed
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(-dir.x,-dir.z),minf(1.,dt*8.))
	else:
		var extent := 1. if _force>=3.4 else 0.
		var fall := smoothstep(.03,clampf(.52-.012*_force,.23,.52),_age)
		var rise := smoothstep(_hold,_hold+.96,_rest)
		_down = lerpf(_start_down,extent,fall)*(1.-rise)
		actor.rotation.y = lerp_angle(actor.rotation.y,_yaw,minf(1.,dt*8.))
		_shape.basis = actor.basis*Basis(Vector3.RIGHT,_down*PI*.5)
		_shape.position.y = height()*.5
	velocity.y -= G*dt
	var incoming := velocity
	move_and_slide()
	if not returning:
		var strongest := 0.
		for i in get_slide_collision_count():
			var hit := get_slide_collision(i)
			var obstacle := hit.get_collider() as Node
			# A car blocks travel, but the contact solver already applied
			# its impulse and damage. Only count secondary scene impacts.
			if obstacle and obstacle.is_in_group("vesper_vehicles"): continue
			var n := hit.get_normal()
			if n.y>.65 and _floor: continue
			strongest = maxf(strongest,-incoming.dot(n))
			incoming = incoming.slide(n)
		if strongest>2.6:
			_harm(Injury.secondary(strongest))
			velocity = velocity.move_toward(Vector3.ZERO,Injury.sliding(wet)*strongest)
	# Recovery from a bumper overlap can report a road contact on the
	# launch step. Friction only applies once the feet stop rising.
	if is_on_floor() and not returning and velocity.y<=.001:
		# The first downward impulse removes tangential momentum as well.
		# Wet-road sliding coefficient is a gameplay approximation.
		var friction := Injury.sliding(wet)
		var slip := Vector3(velocity.x,0.,velocity.z)
		velocity = slip.move_toward(Vector3.ZERO,G*dt*friction)
		if velocity.length_squared()<.05:
			_rest += dt
			if _rest>=_hold+(.96 if _force>=3.4 else 0.):
				returning = true
				actor.down_time = 0.
				if actor.health<=0.: actor.health = actor.max_health
				actor.state = "walk"
		else:
			_rest = 0.
	_floor = is_on_floor()
	actor.position = position
	return false

func pose() -> void:
	if returning: return
	var j := actor.J
	var k := float(actor.spec.height)/1.75
	var brace := smoothstep(0.,.10,_age)*(1.-smoothstep(.12,.55,_age))
	var rise := smoothstep(_hold,_hold+.5,_rest)*(1.-smoothstep(_hold+.5,_hold+.96,_rest)) if _force>=3.4 else 0.
	var tuck := 1.-smoothstep(.08,.54,_rest)
	var fold := _down*(.28+.72*tuck)+.69*rise
	var roll := _down*(.15+.05*sin(_age*3.))
	var lift := .94-.72*_down-.14*rise
	j.hips.position = Vector3(0.,lift,0.)*k
	j.hips.rotation = Vector3(1.53*_down,roll,0.)
	j.spine.rotation = Vector3(-.21*brace-.11*fold-.24*rise,0.,0.)
	j.chest.rotation = Vector3(-.15*brace-.13*fold-.26*rise,.21*fold,0.)
	j.head.rotation = Vector3(-.21*brace-.18*fold,.27*_down,0.)
	# Solve each heel against the ground while getting back on the feet.
	# The folded pose blends out over the first half-second after landing.
	var pitch := 1.53*_down
	var y := lift-.04*cos(pitch)-.09
	for i in 2:
		var z := (.73-.16*i)*_down
		var knee := acos(clampf((y*y+z*z-.44*.44-.43*.43)/(.88*.43),-1.,1.))
		var hip := atan2(z,y)+atan2(.43*sin(knee),.44+.43*cos(knee))-pitch
		var leg := lerpf(hip,(.71+.33*i)*fold,tuck)
		var bend := lerpf(knee,(1.08+.25*i)*fold,tuck)
		var side := "l" if i==0 else "r"
		j["hip_"+side].rotation = Vector3(leg,0.,(-.17+.4*i)*_down)
		j["kn_"+side].rotation.x = -bend
		j["an_"+side].rotation.x = maxf(0.,bend-leg-pitch)
	j.sh_l.rotation = Vector3(.75*brace-.4*rise,0.,-.15-.62*_down)
	j.sh_r.rotation = Vector3(.55*brace+.47*fold,0.,.17+.71*_down)
	j.el_l.rotation.x = .25+.59*fold
	j.el_r.rotation.x = .2+.95*fold
