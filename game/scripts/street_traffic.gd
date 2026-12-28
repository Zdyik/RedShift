extends "res://scripts/traffic_flow.gd"
## City flight is deliberately independent of the guided cross-deck lift
## and the long-haul courier. Use the existing passenger camera contract.
const Overlay=preload("res://scripts/traffic_panel.gd")
var camera:=Camera3D.new()
var lens:=preload("res://scripts/clearance_cast.gd").new()
var panel:=Overlay.new()
var prompt:Dictionary
var action:=""
var focus:Car
var candidate:Dictionary={}
var session:Dictionary={}
var yaw:=0.
var heading:=0.
var pitch:=0.
var reach:=1.
var interior:=false
var steering:=0.
var cabin_rig:=preload("res://scripts/traffic_cabin.gd").new()

func _view(inside:bool):
	interior=inside
	var v:=pilot
	if not v:return
	v.chassis.set_instance_shader_parameter("occupied",inside)
	if v.driver:v.driver.visible=not inside
	camera.near=.032 if inside else .064
	if inside:
		cabin_rig.build(v.kind)
		cabin_rig.look=Vector2.ZERO
		cabin_rig.turn=0.
		cabin_rig.show()
		camera.fov=79.
	else:
		cabin_rig.hide()
		camera.fov=67.
		reach=1.

var timer:=0.
var message:=""
var message_time:=0.
var dash:=0.
var release_time:=0.
var liners:Array[StaticBody3D]=[]
var active_liners:=0

# The older canyon lanes are animated as a single MultiMesh. Reuse
# contact bodies only for express vehicles near the cockpit.
func express_contact(at:Transform3D,speed:float):
	if active_liners==liners.size():
		var body:=StaticBody3D.new()
		add_child(body)
		Kit.box_part(body,Vector3(0,.021,0),Vector3(5.98,1.12,2.27))
		liners.append(body)
	var body:=liners[active_liners]
	body.transform=at
	body.collision_layer=1
	body.set_meta("liner_velocity",at.basis.x*speed)
	active_liners+=1

func clear_express():
	for i in active_liners:liners[i].collision_layer=0
	active_liners=0

var marker:=Vector3.ZERO
var notice:={}

func bind(s):
	shore=s
	blocks=s.cy.blocks
	name="LocalTraffic"
	add_child(camera)
	add_child(cabin_rig)
	cabin_rig.hide()
	camera.near=.064
	camera.far=2800.
	camera.fov=67.
	var layer:=CanvasLayer.new()
	layer.layer=9
	add_child(layer)
	layer.add_child(panel)
	panel.bind(self)
	prompt=shore.ch.add_use(Vector3.ZERO,func():return action,_use,3.87)
	prompt.on=false

func tick(dt:float,p:PlayerTP,lp:Vector3):
	var zone:String=shore.cy.zone_of(lp)
	var current:=deck if pilot else -1
	if not pilot and zone in ["terrace","canyon","west"]:current=shore.explore.floor_id(lp)
	var foot:bool=p.control and not p.passenger and not shore.ch.busy and not shore.lift_busy and not shore.carry and not shore.hud.dialogue_active()
	if shore.lift_busy and shore.lift.phase=="run":
		var ride=shore.lift
		if ride.duration-ride.time>1.75:
			current=-1
		else:
			lp=ride.stops[ride.dest]
			current=shore.explore.floor_id(lp) if shore.cy.zone_of(lp) in ["terrace","canyon","west"] else -1
	flow(dt,lp,current,foot)
	release_time=maxf(0.,release_time-dt)
	prompt.on=false
	if not foot or deck<0 or release_time>0.:return
	if not notice.has(deck) and (deck<2 or lp.z>598. and lp.z<674.):
		notice[deck]=true
		shore.hud.show_hint("F   board parked vehicle     /     Hold F   take over a stopped cab     /     N   City flight",5.)
	var nearest:=3.7
	var selected:Car=null
	var inside:=false
	for group in [parked,traffic]:
		for v:Car in group:
			if v.deck!=deck or not v.visible:continue
			if not v.dock.is_empty():
				var r:Dictionary=blocks.live.get(v.dock.id,{})
				if r.is_empty() or not r.state.window:continue
				var d:Vector3=v.dock.frame.affine_inverse()*lp
				if d.z<.06 and d.z> -2.26 and absf(d.x-WINDOW)<1.27 and absf(d.y)<.68 and not Input.is_action_pressed("down"):
					selected=v
					inside=true
					break
				continue
			if v.mode=="route" and (v.speed>1.12 or v.clearance>1.6):continue
			var distance:=v.position.distance_to(lp)
			if distance>=nearest or absf((v.transform.affine_inverse()*lp).y)>1.87:continue
			var ray:=PhysicsRayQueryParameters3D.create(p.global_position+p.up_direction*1.18,v.global_position,1,[p.get_rid(),v.get_rid()])
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
			selected=v
			nearest=distance
		if inside:break
	if focus!=selected and shore.game.cur_interact==prompt:shore.game.hold_t=0.
	focus=selected
	if not focus:return
	if inside:
		blocks.prompt.on=false
		prompt.pos=p.global_position+p.up_direction*.72
		action="Return to "+focus.owner_label+"   /   Ctrl for window"
	else:
		prompt.pos=focus.global_position
		action=("Take over   /   " if focus.mode=="route" else "Pilot   /   ")+focus.owner_label
	prompt.hold=.53 if focus.mode=="route" else 0.
	prompt.on=true

func _use():
	var p:PlayerTP=shore.ch.pl
	if pilot or not is_instance_valid(focus) or not p.control or p.passenger or shore.ch.busy or shore.carry or not p.is_on_floor():return
	var v:=focus
	if v.deck!=deck or (v.dock.is_empty() and v.global_position.distance_to(p.global_position)>3.86):return
	if not v.dock.is_empty() and not _clear_hatch(v,p):
		shore.hud.show_hint("Hatch blocked  /  clear the window",2.)
		return
	if v.mode=="route":
		if v.speed>1.12:return
		intercept(v)
	parked.erase(v)
	pilot=v
	steering=0.
	session={"layer":p.collision_layer,"mask":p.collision_mask,"hud":shore.hud.mode}
	p.collision_layer=0
	p.collision_mask=0
	p.control=false
	p.passenger=self
	p.velocity=Vector3.ZERO
	p.mantle_t=-1.
	shore.ch.busy=true
	shore.hud.mode="cine"
	shore.hud.hint_t=0.
	shore.hud.prompt_txt=""
	v.velocity=Vector3.ZERO
	dash=0.
	# The player no longer has a body while seated. Keep the hull solid
	# so cross traffic and approaching visitors can still see it.
	v.collision_layer=1
	prompt.on=false
	focus=null
	heading=(base_at(v.position).basis.inverse()*v.basis).get_euler().y
	yaw=heading
	pitch=0.
	reach=1.
	candidate={}
	message_time=0.
	shore.game.take_mouse()
	lens.configure(1,[v.get_rid(),p.get_rid()])
	camera.global_transform=p.cam.global_transform
	camera.make_current()
	panel.show()
	if v.dock.is_empty():
		v.mode="manual"
		timer=0.
		v.seat(true,p.actor)
		p.actor.hide()
		_note("Manual link   /   "+v.owner_label,1.65)
	else:
		v.mode="returning"
		timer=0.
		session.start=v.dock.frame.affine_inverse()*to_local(p.global_position)
	shore.game.sfx.play("servo",-8.,1.21)

func _note(txt:String,length:=2.):
	message=txt
	message_time=length

func _finish(p:PlayerTP,point:Vector3,frame:Basis,turn:float,linked:bool):
	var v:=pilot
	_view(false)
	v.mode="moored" if linked else "park"
	v.velocity=Vector3.ZERO
	v.lid.rotation=Vector3.ZERO
	v.seat(false)
	v.collision_layer=1
	v.light(clock,false,false)
	parked.append(v)
	p.passenger=null
	p.collision_mask=session.mask
	p.collision_layer=session.layer
	p.deck_up(global_basis*frame.y)
	p.global_position=to_global(point)
	p.velocity=Vector3.ZERO
	p.control=true
	p.actor.show()
	p.actor.state="idle"
	p.actor.speed=0.
	p.face(rad_to_deg(global_basis.get_euler().y+turn))
	p.pitch=-7.
	p._reset_after_warp()
	p.cam.make_current()
	shore.ch.busy=false
	shore.hud.mode=session.hud
	shore.hud.show_hint("Window linked    /    F by the sill to return" if linked else "Parked   /   F to drive again",3.)
	panel.hide()
	session={}
	candidate={}
	release_time=.41
	pilot=null
	shore.game.take_mouse()

func _stand_at(p:PlayerTP,from:Vector3,normal:Vector3,limit:float)->Vector3:
	var space:=get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.create(to_global(from),to_global(from-normal*limit),1,[p.get_rid(),pilot.get_rid()])
	var floor_hit:=space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.dot(global_basis*normal)<.82:return Vector3.INF
	var cap:=CapsuleShape3D.new()
	cap.radius=PlayerTP.RADIUS
	cap.height=PlayerTP.HEIGHT
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=cap
	q.exclude=[p.get_rid(),pilot.get_rid()]
	q.collision_mask=1
	var pt:Vector3=to_local(floor_hit.position)+normal*.025
	q.transform=global_transform*Transform3D(Basis(Quaternion(Y,normal)),pt+normal*cap.height*.5)
	if not space.intersect_shape(q,1).is_empty():return Vector3.INF
	return pt

func _exit(p:PlayerTP):
	var v:=pilot
	var base:=base_at(v.position)
	var clearance:float=(base.affine_inverse()*v.position).y
	if clearance>1.72 or v.velocity.length()>3.3:
		_note("Descend to the street and brake before exiting")
		return
	for side in [1.,-1.]:
		for z in [.0,.87,-.97]:
			var start:Vector3=v.transform*Vector3(2.06*side,.36,z)
			var gap:=PhysicsRayQueryParameters3D.create(v.global_position,to_global(start),1,[p.get_rid(),v.get_rid()])
			if not get_world_3d().direct_space_state.intersect_ray(gap).is_empty():continue
			var pt:=_stand_at(p,start,base.basis.y,2.3)
			if not pt.is_finite():continue
			_finish(p,pt,base.basis,heading+side*PI*.5,false)
			return
	_note("Hatch obstructed  /  move to clear ground")

func _select_window():
	candidate={}
	if not pilot.air:return
	var nearest:=13.6
	for r in blocks.live.values():
		if r.i<1 or r.d.deck!=deck or sockets.has(r.id):continue
		var frame:=level_frame(r)
		var local:Vector3=frame.affine_inverse()*pilot.position
		var diff:=local-BERTH
		if local.z<2.2 or absf(diff.y)>2.86 or absf(diff.x)>5.8:continue
		var score:=Vector3(diff.x*1.3,diff.y*2.,diff.z).length()
		if score<nearest:
			nearest=score
			candidate=r
			marker=frame*Vector3(WINDOW,1.48,0)

func _dock(p:PlayerTP):
	var v:=pilot
	var r:=candidate
	var frame:=level_frame(r)
	var goal:=frame.translated_local(BERTH)
	if v.velocity.length()>8.:
		_note("Brake to dock    /    below 8 m/s")
		return
	if not free_at(v,goal) or v.test_move(v.global_transform,global_basis*(goal.origin-v.position)):
		_note("Approach obstructed   /   face the window directly")
		return
	_reserve(v,r)
	if r.state.locked and not r.state.window:
		r.dock_request=true
		r.approval=1.12
		_note("Intercom    /    requesting visitor pass")
	v.mode="approach"
	v.velocity=Vector3.ZERO
	session.start=v.transform
	session.goal=goal
	session.duration=maxf(1.55,v.position.distance_to(goal.origin)/5.8)
	timer=0.
	v.lid.rotation=Vector3.ZERO
	candidate={}
	shore.game.sfx.play("select",-7.,1.08)

func _clear_hatch(v:Car,p:PlayerTP)->bool:
	var frame:Transform3D=v.dock.frame
	var a:=frame*Vector3(WINDOW,1.33,.45)
	var b:=frame*Vector3(WINDOW,1.33,-1.67)
	var q:=PhysicsShapeQueryParameters3D.new()
	var shape:=CapsuleShape3D.new()
	shape.radius=PlayerTP.RADIUS
	shape.height=PlayerTP.HEIGHT
	q.shape=shape
	q.collision_mask=1
	q.exclude=[v.get_rid(),p.get_rid()]
	q.transform=global_transform*Transform3D(frame.basis,a)
	q.motion=global_basis*(b-a)
	return get_world_3d().direct_space_state.cast_motion(q)[0]>=.999

func _cancel():
	_vacate(pilot)
	pilot.mode="manual"
	heading=(base_at(pilot.position).basis.inverse()*pilot.basis).get_euler().y
	yaw=heading
	timer=0.
	pilot.seat(true,shore.ch.pl.actor)
	shore.ch.pl.actor.hide()
	_note("Link disengaged")

func _align(p:PlayerTP):
	var v:=pilot
	var r:Dictionary=blocks.live.get(v.dock.id,{})
	if r.is_empty():
		_cancel()
		return
	var goal:Transform3D=session.goal
	var progress:=smoothstep(0.,session.duration,timer)
	var next:Transform3D=session.start.interpolate_with(goal,progress)
	var motion:=global_basis*(next.origin-v.position)
	if (timer>.32 and Input.is_action_just_pressed("interact")) or not free_at(v,next) or (motion.length_squared()>.00000001 and v.test_move(v.global_transform,motion)):
		_cancel()
		return
	v.transform=next
	if r.state.locked and not r.state.window:return
	r.state.window=true
	v.extend(smoothstep(.62,1.,progress))
	if progress>=1. and r.window>.99:
		if not _clear_hatch(v,p):
			_note("Cabin blocked   /   F to cancel")
			return
		v.mode="crossing"
		v.seat(false)
		timer=0.

func _cross(p:PlayerTP):
	var v:=pilot
	var frame:Transform3D=v.dock.frame
	var back:=v.mode=="returning"
	var u:=smoothstep(0.,1.65,timer)
	var to:Vector3=session.start if back else Vector3(WINDOW,.026,-1.64)
	var step:=Vector3(WINDOW,.348,2.58).lerp(to,1.-u if back else u)
	step.y=lerpf(to.y,.36,smoothstep(-1.28,-.3,step.z))
	p.global_position=to_global(frame*step)
	p.actor.visible=true
	p.actor.state="walk"
	p.actor.speed=2.03
	var turn:=frame.basis.get_euler().y+(PI if back else 0.)
	p.face(rad_to_deg(global_basis.get_euler().y+turn))
	if timer<1.65:return
	if back:
		v.mode="undock"
		p.actor.hide()
		v.seat(true,p.actor)
		timer=0.
	else:
		var pt:=_stand_at(p,frame*Vector3(WINDOW,.91,-1.64),frame.basis.y,1.17)
		if not pt.is_finite():
			v.mode="returning"
			session.start=to
			timer=0.
			return
		_finish(p,pt,frame.basis,turn,true)

func contact(body:Object,world_normal:Vector3,at:Vector3):
	var v:=pilot
	var other:=body as Car
	var normal:=global_basis.inverse()*world_normal
	var drift:Vector3=other.velocity if other else Vector3.ZERO
	if body and body.has_meta("liner_velocity"):
		drift=body.get_meta("liner_velocity")
	var closing:float=maxf(0.,-(v.velocity-drift).dot(normal))
	if other:
		other.hull.strike(closing)
		if other.mode=="route":other.stop_time=maxf(other.stop_time,1.3)
	if v.hull.strike(closing)>0:
		_note("IMPACT    /    -%d    HULL"%v.hull.last_loss,1.24)
		shore.game.sfx.play("clunk",-4.,clampf(1.24-closing*.018,.63,1.1))
		_sparks(at,world_normal)
	v.velocity=v.velocity.slide(normal)+normal*minf(3.,closing*.135)

func _sparks(at:Vector3,normal:Vector3):
	var burst:=CPUParticles3D.new()
	add_child(burst)
	burst.emitting=false
	burst.one_shot=true
	burst.amount=26
	burst.lifetime=.47
	burst.explosiveness=.96
	burst.direction=normal
	burst.spread=67.
	burst.gravity=-global_basis.y*9.
	burst.initial_velocity_min=2.
	burst.initial_velocity_max=7.1
	var grain:=BoxMesh.new()
	grain.size=Vector3(.026,.023,.092)
	var mat:=StandardMaterial3D.new()
	mat.emission_enabled=true
	mat.emission=Color("ffad4e")
	mat.emission_energy_multiplier=3.5
	grain.material=mat
	burst.mesh=grain
	burst.global_position=at+normal*.04
	burst.finished.connect(burst.queue_free)
	burst.emitting=true

func _drive(dt:float,p:PlayerTP):
	var v:=pilot
	_select_window()
	if timer>.38 and Input.is_action_just_pressed("interact"):
		if not candidate.is_empty():_dock(p)
		else:_exit(p)
		return
	if Input.is_action_just_pressed("view"):_view(not interior)
	var md:Vector2=shore.game.take_mouse()
	if interior:
		if Input.is_key_pressed(KEY_ALT):
			cabin_rig.look.x=clampf(cabin_rig.look.x-md.x*.0025,-1.77,1.77)
			cabin_rig.look.y=clampf(cabin_rig.look.y-md.y*.0025,-.93,.38)
			md=Vector2.ZERO
		else:cabin_rig.look=cabin_rig.look.lerp(Vector2.ZERO,1.-exp(-dt*8.))
	var base:=base_at(v.position)
	var stick:=Input.get_vector("l","r","f","b")
	var fine:=Input.is_action_pressed("fine_thrust")
	var brake:=Input.is_action_pressed("aim")
	var repair:=Input.is_action_pressed("reload")
	var turn:=Input.get_axis("item1","item2")
	if not v.air:turn+=stick.x
	yaw=wrapf(yaw-md.x*.0021-turn*dt*(1.04 if fine else 1.94),-PI,PI)
	pitch=clampf(pitch-md.y*.0021,-.665,.46)
	var change:=clampf(angle_difference(heading,yaw)*(1.-exp(-dt*10.)), -dt*2.67,dt*2.67)
	steering=change/maxf(dt,.001)*.39-stick.x*.46
	var rotation_next:=base.basis*Basis(Y,heading+change)
	var yaw_rate:=0.
	if free_at(v,Transform3D(rotation_next,v.position)):
		v.basis=rotation_next
		heading+=change
		yaw_rate=change/maxf(dt,.001)
	else:yaw=heading
	var speed:float=[39.,32.,26.,43.,23.,16.,45.,34.,21.,32.][v.kind]
	speed*=v.hull.thrust()*(1.55 if Input.is_action_pressed("sprint") else 1.)
	if fine:speed=minf(5.5,speed)
	var demand:=v.basis*Vector3(stick.x if v.air else 0.,0,stick.y)*speed
	if v.air:demand+=base.basis.y*Input.get_axis("down","jump")*minf(speed*.67,18.)
	if brake or repair:demand=Vector3.ZERO
	var rate:=10. if brake or repair else (4.4 if v.air else 3.3)
	v.velocity=v.velocity.lerp(demand,1.-exp(-dt*rate))
	if v.hull.repair(dt,repair and v.velocity.length()<.7):
		shore.game.sfx.play("repair",-6.)
		_note("Hull restored    /    100%")
	var motion:=v.velocity*dt
	var next:=v.position+motion
	var floor_frame:=base_at(next)
	var height:float=(floor_frame.affine_inverse()*next).y
	var low:=1.04 if v.air else .957
	var high:=40. if deck<2 else (191. if deck==2 else 153.)
	if not v.air or height<low or height>high:
		var up:=floor_frame.basis.y
		var impact:=v.velocity.dot(up)
		if v.air and v.hull.strike(absf(impact))>0:
			_note("Hard contact    /    -%d"%v.hull.last_loss,1.4)
			_sparks(v.global_position-global_basis*up*.72,global_basis*up)
		v.velocity=v.velocity.slide(up)
		next+=up*((clampf(height,low,high) if v.air else low)-height)
	# The monitored flight area ends at the pressure shell, before the
	# duplicate gallery geometry of the separate inter-deck transfer shaft.
	var limits:=Vector2(106.,207.) if deck<2 else Vector2(334. if deck==2 else 304.,RingCity.LZ1-4.)
	var bounded:=next
	bounded.z=clampf(next.z,limits.x,limits.y)
	if deck<2:bounded.x=clampf(next.x,-502.,-128.)
	elif absf(arc(next))>(2584. if deck==2 else 2168.):bounded=v.position
	if bounded!=next:
		_note("Pressure shell   /   turn back",.8)
		v.velocity=v.velocity.slide((next-bounded).normalized())
	var hit:=v.move_and_collide(global_basis*(bounded-v.position),false,.012)
	if hit:
		contact(hit.get_collider(),hit.get_normal(),hit.get_position())
		var slide:=hit.get_remainder().slide(hit.get_normal())
		if slide.length_squared()>.000001:v.move_and_collide(slide,false,.012)
	if v.air:
		v.lid.rotation.z=lerpf(v.lid.rotation.z,clampf(change/maxf(.001,dt)*.068-stick.x*.082,-.22,.22),1.-exp(-6.7*dt))
		v.lid.rotation.x=lerpf(v.lid.rotation.x,clampf(v.velocity.dot(v.basis.z)*.0023,-.111,.084),1.-exp(-6.7*dt))
	if not v.air:v.run-=v.facing*v.velocity.dot(v.basis.z)*dt
	# Use the final ride height if a collision lifted the chassis off the lane.
	v.ground(maxf(height,low) if v.air else maxf(low,floor_frame.basis.y.dot(v.position-floor_frame.origin)))
	v.light(clock,brake or repair,false,dt,yaw_rate)
	dash=lerpf(dash,v.velocity.length(),1.-exp(-dt*7.))

func _chase(dt:float):
	var v:=pilot
	if interior and v.mode!="manual":_view(false)
	if interior:
		cabin_rig.global_transform=v.lid.global_transform
		cabin_rig.update(dt,v,dash,steering)
		var pan:=Basis(Y,cabin_rig.look.x)*Basis(Vector3.RIGHT,-.145+pitch*.71+cabin_rig.look.y)
		var eye:=Vector3(-.336,.391,.112)
		eye.y+=sin(clock*56.)*.012*v.hull.flash
		camera.global_transform=cabin_rig.global_transform*Transform3D(pan,eye)
		camera.fov=lerpf(camera.fov,79.+minf(dash*.112,5.),1.-exp(-dt*5.))
		return
	var b:=v.basis
	var shift:=b.y*(1.17 if v.mode=="manual" else 1.59)
	var pivot:=v.position+shift
	var back:=b.z*(9.74+dash*.029)+b.y*(3.24-pitch*7.6)
	var target:=v.position-b.z*3.64+b.y*(.84+pitch*5.)
	if not v.dock.is_empty():
		var frame:Transform3D=v.dock.frame
		var cabin:=frame*Vector3(WINDOW,1.42,1.15)
		target=target.lerp(cabin,.77)
		var offset:=frame*Vector3(-3.29,3.86,8.33)
		back=offset-pivot
	var space:=get_world_3d().direct_space_state
	lens.fit(camera,.19)
	var cutoff:=lens.fraction(space,to_global(pivot),global_basis*back,.1)
	reach=minf(cutoff,lerpf(reach,1.,1.-exp(-dt*8.7)))
	var spot:=pivot+back*reach
	camera.position=spot
	if v.hull.flash>.01:
		camera.position+=b.x*sin(clock*64.)*.108*v.hull.flash+b.y*cos(clock*51.)*.074*v.hull.flash
	camera.look_at(to_global(target),global_basis*b.y)
	camera.fov=lerpf(camera.fov,66.+minf(dash*.22,11.),1.-exp(-dt*5.))

func advance(delta:float,p:PlayerTP):
	if not pilot:return
	var dt:=minf(delta,.09)
	timer+=dt
	message_time=maxf(0.,message_time-dt)
	var v:=pilot
	v.hull.tick(dt)
	match v.mode:
		"manual":_drive(dt,p)
		"approach":_align(p)
		"crossing","returning":_cross(p)
		"undock":
			v.extend(1.-smoothstep(0.,.81,timer))
			if timer>.85:
				_cancel()
				_note("Undocked   /   reverse clear")
	if not pilot:return
	if v.mode!="manual":v.ground(v.clearance)
	if v.mode not in ["crossing","returning"]:
		p.global_position=v.global_position
		p.actor.hide()
	_chase(dt)
	panel.queue_redraw()
