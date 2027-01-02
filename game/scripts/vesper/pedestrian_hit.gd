extends Control
## A knockdown owns the explorer's normal swept capsule, never a second
## rigid body. PlayerTP resumes steering only once momentum has dissipated.
const Plan=preload("res://scripts/vesper/plan.gd")
const Atlas=preload("res://scripts/vesper/atlas.gd")
const G:=9.81
const UP:=Vector3.UP
var pilot:PlayerTP
var active:=false
var down:=false
var hp:float:
	get:return pilot.actor.health
var last_damage:=0.
var eye_drop:=0.
var _age:=0.
var _rest:=0.
var _stand:=0.
var _delay:=0.
var _shock:=0.
var _flash:=0.
var _force:=0.
var _yaw:=0.
var _side:=1.
var _supported:=false
var _support:=UP
var _slide_age:=0.
var _amplitude:=0.
var _hud:Control

func attach(p:PlayerTP)->void:
	pilot=p
	p.impact_response=self
	var layer:=CanvasLayer.new()
	layer.name="TrafficVitals"
	layer.layer=2
	p.add_child(layer)
	layer.add_child(self)
	_hud=p.game.get("hud") as Control
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Pose the limbs after Actor's breathing and gait update.
	process_priority=1
	reset()

func reset()->void:
	if active:cancel_motion()
	_delay=0.
	_flash=0.
	last_damage=0.
	_heal()
	hide()
	set_process(false)

func _heal()->void:
	var a:=pilot.actor
	a.health=a.max_health
	a.trailing=a.health
	a.exposed=0.
	a.stagger=0.
	down=false

func can_hit()->bool:
	return not down and _delay<=0. and not pilot.passenger and pilot.collision_mask!=0 and pilot.can_process()

# Game balance in HP. The normal closing speed has already been corrected
# for mass and front profile. A brush has no injury cost.
static func health_cost(severity:float)->float:
	return .315*maxf(0.,severity*severity-6.76)+.78*maxf(0.,severity-2.6)

static func secondary(speed:float)->float:
	return .59*maxf(0.,speed*speed-6.76)

static func sliding(wet:float)->float:
	return lerpf(.69,.51,clampf(wet,0.,1.))

func impact(delta_v:Vector3,severity:float,normal:Vector3)->void:
	if not can_hit() or severity<.75 or delta_v.length_squared()<.04:return
	var p:=pilot
	var a:=p.actor
	active=true
	set_process(true)
	_age=0.
	_rest=0.
	_stand=0.
	_slide_age=0.
	_delay=.21
	_supported=p.is_on_floor() and delta_v.y<.08
	_support=p.get_floor_normal() if _supported else UP
	_force=maxf(_force,smoothstep(1.8,6.6,severity))
	_yaw=atan2(normal.x,normal.z)
	_side=1. if p.cam.global_basis.x.dot(normal)>=0. else -1.
	p.velocity+=delta_v
	p.mantle_t=-1.
	p.coyote=0.
	p.jump_buf=0.
	p._stepping=false
	p._blocked_time=0.
	p._back_out=Vector3.ZERO
	p.rest_target=null
	p._seat_anchor=null
	p.rest_blend=0.
	p.floor_snap_length=0.
	p.air=not _supported
	a.state="idle"
	a.speed=0.
	a.react_to_hit(a.global_position+UP*.76,normal,Vector3.ZERO,minf(1.,severity*.09),false)
	last_damage=0.
	_harm(health_cost(severity))
	_kick(minf(1.,severity*.065))

func _harm(amount:float)->void:
	if down or amount<.1:return
	var a:=pilot.actor
	var loss:=minf(hp,amount)
	a.trailing=maxf(a.trailing,hp)
	a.health-=loss
	a.exposed=8.
	a.stagger=.17
	last_damage+=loss
	down=hp<=0.
	_flash=1.
	var sfx:=pilot.game.get("sfx") as Sfx
	if sfx and loss>=2.:sfx.play("hurt",lerpf(-14.,-6.,minf(1.,loss/40.)),.94)

func _kick(strength:float)->void:
	_shock=0.
	_amplitude=strength

func _friction()->float:
	var weather=pilot.game.get("weather")
	var wet:=0.
	if weather and weather.weather_cycle:wet=weather.weather_cycle.front.y
	return sliding(wet)

func advance_motion(dt:float)->void:
	var p:=pilot
	_age+=dt
	var mu:=_friction()
	# Accelerate freely in flight. On a ramp only the tangent component
	# of gravity accelerates the slide and friction scales with normal load.
	if _supported:
		var tangent:=p.velocity.slide(_support)+Vector3.DOWN.slide(_support)*G*dt
		p.velocity=tangent.move_toward(Vector3.ZERO,mu*G*_support.y*dt)-_support*.25
	else:
		p.velocity.y-=G*dt
	var incoming:=p.velocity
	p.move_and_slide()
	var floor_now:=p.is_on_floor()
	var strongest:=0.
	for j in p.get_slide_collision_count():
		var hit:=p.get_slide_collision(j)
		var n:=hit.get_normal()
		var body:=hit.get_collider() as Node
		if body and body.is_in_group("vesper_vehicles"):continue
		if n.y>.65 and _supported:continue
		var closing:=-incoming.dot(n)
		if closing<1.5:continue
		# Tangential impulse is bounded by the normal impulse. Resolve
		# each independent plane once, including walls struck in flight.
		incoming=incoming.slide(n).move_toward(Vector3.ZERO,mu*closing)
		p.velocity=p.velocity.slide(n).move_toward(Vector3.ZERO,mu*closing)
		strongest=maxf(strongest,closing)
	if strongest>2.6:
		_harm(secondary(strongest))
		_kick(minf(.71,.092*strongest))
	_supported=floor_now
	_slide_age=_slide_age+dt if floor_now else 0.
	if floor_now:_support=p.get_floor_normal()
	p.air=not floor_now
	var stopped:=floor_now and p.velocity.slide(_support).length_squared()<.5
	_rest=_rest+dt if stopped else 0.
	# Hold the zero-health state through the flight and slide.
	if down:p.actor.exposed=8.
	if p.global_position.y<p.minimum_y or _age>12. or (down and _rest>1.75):
		_rescue()
		return
	if down:return
	if _rest>.1+.48*_force or (_force<.36 and floor_now and _age>.1+.42*_force):
		_stand+=dt
	if _stand>=.59*_force and _stand>0.:cancel_motion()

func cancel_motion()->void:
	active=false
	_force=0.
	_amplitude=0.
	eye_drop=0.
	pilot.shake=Vector3.ZERO
	pilot.fov_kick=0.
	pilot.floor_snap_length=PlayerTP.SNAP
	pilot.air=false
	pilot.actor.basis=Basis(UP,pilot._facing)
	pilot.actor.position=Vector3.ZERO
	pilot.actor.state="idle"
	if down:_heal()

# Road centre lines lie on 192 m grid boundaries. Test the adjacent
# pedestrian strips on both sides, including room to walk out of a railing.
func _pavement(x:float,z:float)->Vector3:
	var p:=pilot
	var point:=Vector3(x,0.,z)
	var origin=p.game.get("origin")
	if origin is Vector2i and not Plan.valid(Plan.cell_at(point,origin)):return Vector3.INF
	var world:=p.get_world_3d().direct_space_state
	var floor_hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(
		point+UP*1.1,point-UP*.3,p.collision_mask,[p.get_rid()]))
	if floor_hit.is_empty() or not floor_hit.collider is StaticBody3D:return Vector3.INF
	if floor_hit.position.y>.42 or floor_hit.normal.y<.93 or floor_hit.collider.is_in_group("vesper_vehicles"):return Vector3.INF
	point=floor_hit.position+UP*.022
	var start:=Transform3D(Basis.IDENTITY,point)
	if p.test_move(start,UP*.18,null,.015,true):return Vector3.INF
	for way in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		if not p.test_move(start,way*1.6):return point
	return Vector3.INF

func _find_refuge()->Vector3:
	var here:=pilot.global_position
	var crossroad:=Vector2(here.x,here.z).snapped(Vector2.ONE*Plan.BLOCK)
	var d:=Vector2(here.x,here.z)-crossroad
	var order:=[0,1] if absf(d.x)<absf(d.y) else [1,0]
	for axis:int in order:
		var side:=1. if d[axis]>=0. else -1.
		var away:=1. if d[1-axis]>=0. else -1.
		for bank:float in [side,-side]:
			for step:float in [0.,2.5,-2.5,5.,-5.,9.]:
				for width:float in [11.6,13.3,10.4]:
					var candidate:=crossroad
					candidate[axis]+=bank*width
					candidate[1-axis]+=away*maxf(11.6,absf(d[1-axis])+step)
					var point:=_pavement(candidate.x,candidate.y)
					if point.is_finite():return point
	for i in range(pilot._ground_history.size()-1,-1,-1):
		var last:=pilot._ground_history[i]
		if absf(last.x-snappedf(last.x,Plan.BLOCK))<9.5 or absf(last.z-snappedf(last.z,Plan.BLOCK))<9.5:continue
		var point:=_pavement(last.x,last.z)
		if point.is_finite():return point
	return Vector3.INF

func _rescue()->void:
	var point:=_find_refuge()
	cancel_motion()
	_delay=2.5
	_flash=0.
	pilot.velocity=Vector3.ZERO
	if point.is_finite():pilot.spawn_at(point,pilot.yaw)
	elif not pilot._restore_ground(true):pilot.settle_camera()

func _pose()->void:
	var p:=pilot
	var a:=p.actor
	var anchor:=a.global_position
	var rise:=smoothstep(0.,maxf(.001,.59*_force),_stand)
	var fold:=_force*(1.-rise)
	var fall:=smoothstep(.035,.4,_age)*fold
	var brace:=sin(rise*PI)*_force
	var recoil:=exp(-7.*_slide_age)*sin(_slide_age*19.)
	var angle:=fall*(1.34+.14*recoil)
	var yaw:=lerp_angle(p._facing,_yaw,fold*smoothstep(.0,.34,_age))
	var spin:=(sin(_age*7.)*.44*exp(-1.9*_age)+.42*recoil)*_side*fall
	# Hips turn around the body's centre, while the capsule continues
	# along the world trajectory. As the legs fold, lower the pelvis.
	var lower:=smoothstep(.08,.44,_age)*(1. if _supported else 1.-smoothstep(-1.8,.65,p.velocity.y))
	var rot:=Basis(UP,yaw)*Basis(Vector3.RIGHT,angle)*Basis(Vector3.FORWARD,spin)
	a.basis=rot
	a.position+=UP*.94-rot.y*.94
	eye_drop=.7*lower*fold+.29*brace
	if a.model or fold==0.:return
	# Knees and arms flex asymmetrically, then brace for standing.
	var tuck:=fold*(.25+.75*sin(PI*smoothstep(.04,.9,_age)))
	var push:=tuck+brace
	a.J.hip_l.rotation_degrees=Vector3(54.*push,0.,-7.*fold)
	a.J.kn_l.rotation_degrees.x=-78.*push
	a.J.hip_r.rotation_degrees=Vector3(29.*push,0.,10.*fold)
	a.J.kn_r.rotation_degrees.x=-49.*push
	a.J.sh_l.rotation_degrees=Vector3(61.*push,0.,-48.*fold)
	a.J.sh_r.rotation_degrees=Vector3(37.*push,0.,29.*fold)
	a.J.el_l.rotation_degrees.x=51.*push
	a.J.el_r.rotation_degrees.x=73.*push
	a.J.spine.rotation_degrees.x=-16.*tuck-29.*brace
	# The rotating rig changes which point touches first. Keep the boots
	# planted during recovery and let the backpack take the landing.
	var support:=_support if _supported else UP
	var lift:=_contact_gap(a,anchor,support)
	a.position-=UP*lift*lower/maxf(.6,support.y)

func _contact_gap(a:Actor,origin:Vector3,n:Vector3)->float:
	var gap:=INF
	for leg:Node3D in [a.J.an_r,a.J.an_l]:
		for z:float in [-.17,.08]:
			gap=minf(gap,(leg.to_global(Vector3(0.,-.063,z))-origin).dot(n))
	for x:float in [-.1,.1]:
		gap=minf(gap,(a.J.chest.to_global(Vector3(x,-.10,.31))-origin).dot(n))
	for wrist:Node3D in [a.J.wr_l,a.J.wr_r]:
		gap=minf(gap,(wrist.global_position-origin).dot(n)-.04)
	return minf(gap,(a.J.head.global_position-origin).dot(n)-.11)

func _process(dt:float)->void:
	_delay=maxf(0.,_delay-dt)
	_flash=maxf(0.,_flash-dt*1.7)
	if active:
		_shock+=dt
		var kick:=_amplitude*exp(-8.3*_shock)
		pilot.shake=Vector3(.077*cos(_shock*25.),.021*_side*sin(_shock*18.),.064*_side*cos(_shock*14.))*kick
		pilot.fov_kick=5.*kick
		_pose()
	visible=(hp<pilot.actor.max_health or _flash>0.) and pilot.cam.current
	if visible and _hud:visible=not (_hud.hide_hud or _hud.open or _hud.aerial)
	if visible:queue_redraw()
	if not active and hp>=pilot.actor.max_health and _delay<=0. and _flash<=0.:set_process(false)

func _draw()->void:
	var tint:=Color("ff8467") if hp>30. else Color("ff4653")
	var at:=Vector2(size.x-264.,28.)
	var status:="RECOVERY" if down else ("IMPACT   -%d"%ceili(last_damage) if active else "VITALS")
	draw_rect(Rect2(at,Vector2(236,59)),Color(.01,.04,.07,.86))
	draw_rect(Rect2(at,Vector2(3,59)),tint)
	draw_string(Atlas.MONO,at+Vector2(15,25),status,HORIZONTAL_ALIGNMENT_LEFT,-1,14,tint)
	draw_string(Atlas.TEXT,at+Vector2(130,27),"%03d  HP"%ceili(hp),HORIZONTAL_ALIGNMENT_RIGHT,90,20,Color.WHITE)
	at+=Vector2(15,39)
	draw_rect(Rect2(at,Vector2(205,5)),Color("324453"))
	draw_rect(Rect2(at,Vector2(205*pilot.actor.trailing/pilot.actor.max_health,5)),Color.WHITE)
	draw_rect(Rect2(at,Vector2(205*hp/pilot.actor.max_health,5)),tint)
	if _flash>0.:
		var edge:=Color(tint,.25*_flash*smoothstep(.0,40.,last_damage))
		for side:float in [-1.,1.]:
			var x:=0. if side>0. else size.x
			var inner:=x+side*size.x*.11
			draw_polygon([Vector2(x,0),Vector2(inner,0),Vector2(inner,size.y),Vector2(x,size.y)],
				[edge,Color(edge,0.),Color(edge,0.),edge])
