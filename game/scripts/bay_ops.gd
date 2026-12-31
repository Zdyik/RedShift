extends Node3D
## Bay 03 local traffic. Positions and velocities are in the rotating station frame.
## The rider actually travels with Pipit. For the large couriers only the camera
## and controls are linked. The captain stays by the console.
const Equipment=preload("res://scripts/bay_equipment.gd")
const Instruments=preload("res://scripts/bay_instruments.gd")
const PADS:=[Station.PAD3+Vector3(-17,0,52),Vector3(23,-205,249),Vector3(-32,-205,297),
	Vector3(-32,-205,410),Vector3(-32,-205,530),Vector3(76,-205,563)]
const NAMES:=["KESTREL","CUSTOMS","PAD 05","PAD 02","PAD 01","FREIGHT"]
const CHECKS:=[Vector3(13,-147,420),Vector3(-24,-131,337),Vector3(24,-143,497)]
const Y:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
var shore
var st:Station
var p:PlayerTP
var hud
var game
var camera:=Camera3D.new()
var lens:=preload("res://scripts/clearance_cast.gd").new()
var chase_fraction:=1.
var exit_offset:=Vector3.ZERO
var display:=Instruments.new()
var shuttle:Node3D
var blocker:StaticBody3D
var board:Dictionary
var consoles:={}
var calls:Array[Dictionary]=[]
var recall_time:=0.
var recall_length:=0.
var waiting:=false
var lights:=[]
var ship:Node3D
var remote:=0
var berth:=0
var target:=0
var phase:="idle"
var clock:=0.
var duration:=0.
var departure:Transform3D
var arrival:Transform3D
var start:Transform3D
var staging:=Vector3.ZERO
var saved:={}
var engines:=[]
var velocity:=Vector3.ZERO
var heading:=0.
var aim:=0.
var pitch:=0.
var roll:=0.
var nose:=0.
var power:=0.
var fp:=false
var limit:=""
var seen:={}
var scans:=0
var pulse:=0.
var payout:=0
var rotor_speed:=0.
var selected:=-1
var fine:=false
var braking:=false
var glance:=Vector2.ZERO
var view_yaw:=0.
var view_pitch:=0.
var lead:=Vector3.ZERO
var drift:=Vector3.ZERO
var relay_gate:Node3D
var hull:=preload("res://scripts/traffic_hull.gd").new()
var hull_cast:=preload("res://scripts/clearance_cast.gd").new()

func build(s):
	shore=s
	st=s.st
	p=s.ch.pl
	game=s.game
	hud=s.hud
	name="BayOperations"
	camera.near=.069
	camera.far=3600.
	camera.fov=65.
	add_child(camera)
	var layer:=CanvasLayer.new()
	layer.layer=8
	add_child(layer)
	layer.add_child(display)
	display.bind(self)
	Equipment.pads(self,PADS)
	relay_gate=Equipment.guidance(self)
	shuttle=Equipment.skiff(self)
	shuttle.position=PADS[0]+Y*.085
	blocker=Equipment.skiff_contacts(shuttle)
	board=shore.ch.add_use(Vector3.ZERO,func(): return "Pilot Pipit  /  hangar shuttle",func(): launch(0),4.42)
	_park()
	for i in PADS.size():
		var at:Vector3=PADS[i]+Vector3(-5.93,0,1.24)
		var kiosk:=Equipment.kiosk(self,at,PI*.5,"PIPIT   /   %02d"%(i+1),"CALL SHUTTLE   +   "+NAMES[i])
		var button:Dictionary=shore.ch.add_use(kiosk.to_global(Y*1.37),func():return "Call Pipit here",func():recall(i),3.24)
		button.on=i!=berth
		calls.append(button)
	# Each parked ship has its own local link. A common console is opposite
	# the main ramp so pilots need not walk the full length of the hall.
	_console(0,Station.PAD3+Vector3(-3.,0.,42.65),PI)
	for id in st.couriers:
		var craft:Node3D=st.couriers[id]
		# Leave the tea crate hand-off on the south side of pad 01 unobstructed.
		_console(id,Vector3(-65.,-204.8,craft.position.z+(-6. if id==1 else 10.)),PI*.5)
		shore.ch.add_use(to_global(Vector3(-88.,-203.58,craft.position.z)),func():return "Link to courier %02d"%id,func():launch(id),6.6)
	_fixtures()

func _park():
	blocker.collision_layer=1
	board.pos=to_global(shuttle.position+Vector3(0,1.33,-.47))
	board.on=true
	for i in calls.size(): calls[i].on=i!=berth
	if hud.marker!=null and hud.marker.has("pipit"):hud.marker.pos=board.pos+Y*2.

func recall(id:int):
	if phase!="idle" or berth==id:return
	for button in calls:button.on=false
	board.on=false
	blocker.collision_layer=0
	ship=shuttle
	departure=ship.transform
	target=id
	remote=0
	st.service.flight_reserved=true
	recall_time=0.
	recall_length=departure.origin.distance_to(PADS[target])/34.
	waiting=false
	phase="recall"
	game.sfx.play("select",-5.,1.24)
	hud.show_hint("Pipit inbound   /   Stand clear of the light ring.",4.)

# Uncrewed transfers leave the walking controls and camera alone. Hold the
# approach if the player crosses the ring while the shuttle is descending.
func _process(dt:float):
	if phase!="recall":return
	var begin:=departure.origin
	var end:Vector3=PADS[target]+Y*.085
	var t:=recall_time-1.8
	var above:=t-2.7-recall_length
	if t>=0. and recall_time-dt<1.8:
		_engine(true)
		for e in shuttle.get_children():
			if e.has_meta("plume"):
				(e.get_meta("plume") as ShaderMaterial).set_shader_parameter("throttle",.35)
	if t>=0.:
		shuttle.get_node("RotorPort").rotate_y(dt*3.8)
		shuttle.get_node("RotorStarboard").rotate_y(-dt*3.8)
	var at:=begin.lerp(end,smoothstep(2.7,2.7+recall_length,t))
	var occupied:=false
	if above>=0. and is_instance_valid(p):
		var d:=to_local(p.global_position)-end
		occupied=absf(d.x)<4. and absf(d.z)<3.7 and absf(d.y)<5.
	if occupied and not waiting:hud.show_hint("Landing paused   /   Step outside the blue ring.",3.)
	waiting=occupied
	if occupied:
		recall_time=maxf(4.5+recall_length,recall_time-dt)
	else:recall_time+=dt
	at.y+=48.*(smoothstep(0.,2.7,t)-smoothstep(0.,2.7,above))
	ship.position=at
	if hud.marker!=null and hud.marker.has("pipit"):hud.marker.pos=ship.global_position+Y*2.
	if above>=2.7 and not occupied:
		_engine(false)
		st.service.flight_reserved=false
		berth=target
		_park()
		phase="idle"
		ship=null
		if is_instance_valid(p) and p.global_position.distance_to(shuttle.global_position)<40.:
			game.sfx.play("clunk",-7.,1.05)
			hud.show_hint("Pipit ready   /   F to board.",3.)

func _console(id:int,at:Vector3,yaw:float):
	var kiosk:=Equipment.kiosk(self,at,yaw,"FLIGHT OPS" if id==0 else "COURIER   /   %02d"%id,
		"REMOTE FLIGHT    +    PIPIT" if id==0 else "REMOTE   PILOT   LINK")
	consoles[id]=kiosk
	var prompt:="Flight ops  /  pilot a courier" if id==0 else "Pilot courier %02d  /  remote link"%id
	shore.ch.add_use(kiosk.to_global(Y*1.37),func():return prompt,func():
		if id==0: _dispatch()
		else: launch(id),3.46)

func _dispatch():
	var choice:=[-1]
	var names:=[]
	var branches:=[]
	for id in [1,2,5]:
		names.append("Remote flight   /   Courier %02d"%id)
		branches.append([{"call":func():choice[0]=id}])
	names.append("Locate Pipit   /   "+NAMES[berth])
	branches.append([{"call":func():choice[0]=0}])
	names.append("Disconnect")
	branches.append([])
	shore._say([{"choice":names,"then":branches}],func():
		if choice[0]>0: launch(choice[0])
		elif choice[0]==0: mark_shuttle())

func mark_shuttle():
	hud.marker={"pos":board.pos+Y*2.,"label":"PIPIT   /   "+NAMES[berth],"dist":true,"pipit":true}
	game.sfx.play("select")

func _fixtures():
	for tug in st.tugs:
		var spot:=SpotLight3D.new()
		spot.position=Vector3(0,1.42,-2.36)
		spot.rotation.x=-.147
		spot.light_color=Color("ffdfa1")
		spot.light_energy=5.5
		spot.spot_range=32.
		spot.spot_angle=34.
		spot.light_cull_mask=0xfffff & ~4
		spot.visible=false
		tug.add_child(spot)
		lights.append(spot)
		var folder:=Node3D.new()
		tug.add_child(folder)
		for side in [-1.,1.]:
			Kit.beacon(folder,Vector3(.85*side,1.12,-2.21),Color("ffedba"),.154,3.)
			Kit.box(folder,Vector3(.009,.018,.091),Mats.fixture(Color("378774"),.24,.06,Color("7bffd0"),1.77),Vector3(1.251*side,1.411,-.83),Vector3.ZERO,.002,false)
		folder.visible=false
		for side in [-1.,1.]:
			shore.ch.add_use(tug.to_global(Vector3(side*1.26,1.33,-.83)),func():
				return "Tug floodlights  /  "+("switch off" if spot.visible else "switch on"),func():
				spot.visible=not spot.visible
				folder.visible=spot.visible
				if tug.has_meta("lamps"): tug.get_meta("lamps").set_shader_parameter("energy",5. if spot.visible else .03)
				game.sfx.play("lock",-10.,1.18),2.42)
	# Four sides of the existing orrery can be reached without climbing onto the base.
	for j in 4:
		var loc:=Vector3(0,-204.2,158)+Basis(Y,j*PI*.5)*Z*4.17
		shore.ch.add_use(to_global(loc),func():return "Planet projection  /  travel & controls",_orrery,2.67)

func _orrery():
	var model:Node3D=shore.ri.holo
	var spin:float=model.get_meta("spin",.15)
	var names:=["Pause rotation" if spin!=0. else "Resume rotation","Enlarge projection" if model.scale.x<1.25 else "Restore projection","Locate the shuttle","Relay directory","Flight plan","Close"]
	var steps:=[]
	steps.append([{"call":func():model.set_meta("spin",0. if spin!=0. else .15)}])
	steps.append([{"call":func():
		var size:=1. if model.scale.x>=1.25 else 1.49
		var tween:=model.create_tween().set_parallel()
		tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(model,"scale",Vector3.ONE*size,.8)
		tween.tween_property(model,"position:y",-205.+7.*size,.8)}])
	steps.append([{"call":mark_shuttle}])
	var route:=[0]
	steps.append([{"call":func():route[0]=1}])
	steps.append([{"call":func():route[0]=2}])
	steps.append([])
	shore._say([{"choice":names,"then":steps}],func():
		if route[0]==1: shore._directory()
		elif route[0]==2: game.open_planets.call_deferred())

func nearby(local:Vector3):
	if not seen.has("bay") and local.distance_to(Vector3(88.,-205.,448.))<9. and local.y< -203.:
		seen.bay=true
		hud.show_hint("F   /   Board Pipit or link to a courier at Flight Ops.",7.)
	if not seen.has("plaza") and local.distance_to(Vector3(0,-205,158))<12.:
		seen.plaza=true
		hud.show_hint("F   /   Flight plan and projection controls at the base.",5.)

func _phase(next:String,seconds:float):
	phase=next
	clock=0.
	duration=seconds
	start=ship.transform

func launch(id:int):
	if phase=="recall":
		hud.show_hint("Flight lane reserved   /   Pipit inbound.",3.)
		return
	if phase!="idle" or shore.lift_busy or shore.ch.busy or not p.control or not p.cam.current: return
	if shore.carry or p.mantle_t>=0. or not p.is_on_floor():
		hud.show_hint("Stand on the deck with both hands free to fly.",3.)
		return
	if id!=0 and not st.couriers.has(id): return
	remote=id
	ship=st.couriers[id] if remote else shuttle
	departure=ship.transform
	arrival=departure
	target=berth
	heading=departure.basis.orthonormalized().get_euler().y
	aim=heading
	roll=0.
	nose=0.
	pitch=0.
	power=0.
	fp=false
	payout=0
	selected=-1
	view_yaw=heading
	view_pitch=0.
	lead=Vector3.ZERO
	glance=Vector2.ZERO
	fine=false
	braking=false
	pulse=0.
	limit=""
	velocity=Vector3.ZERO
	engines.clear()
	for node in ship.find_children("*","Node3D",true,false):
		if node.has_meta("plume"): engines.append(node)
	saved={"hud":hud.mode,"pos":p.global_position,"mask":p.collision_mask,"layer":p.collision_layer,
		"camera":p.cam.global_transform}
	var exclude:Array[RID]=[p.get_rid()]
	for body in ship.find_children("*","CollisionObject3D",true,false):
		exclude.append(body.get_rid())
	lens.configure(p.collision_mask,exclude)
	hull_cast.configure(p.collision_mask,exclude)
	hull_cast.sphere.radius=2.42
	hull.integrity=100.
	hull.cooldown=0.
	hull.flash=0.
	chase_fraction=1.
	st.service.flight_reserved=true
	shore.ch.busy=true
	hud.mode="cine"
	hud.prompt_txt=""
	hud.hint_t=0.
	p.velocity=Vector3.ZERO
	p.control=false
	p.set_physics_process(false)
	p.set_process(false)
	if not remote:
		board.on=false
		blocker.collision_layer=0
		p.collision_layer=0
		p.collision_mask=0
		if hud.marker!=null and hud.marker.has("pipit"): hud.marker=null
	camera.global_transform=p.cam.global_transform
	camera.current=true
	display.visible=true
	game.take_mouse()
	game.sfx.play("servo",-6.,.88)
	_phase("link",1.88)

func _engine(on:bool):
	for part in ship.find_children("*","Node3D",true,false):
		if part.is_in_group("engine_glow"): part.visible=on
	if not on: return
	for e in engines:
		var light:OmniLight3D=e.get_meta("light")
		light.light_cull_mask=0xfffff & ~4

func _power(dt:float):
	var thrust:=clampf(velocity.dot(-ship.basis.z.normalized())/42.,0.,1.)
	power=lerpf(power,thrust,1.-exp(-dt*6.))
	for e in engines:
		var vertical:bool=e.basis.z.y< -.5
		var value:=.48+.25*velocity.y/20. if vertical else .29+.71*power
		if remote: value*=.57
		if phase=="down": value*=1.-smoothstep(.62,1.,clock/duration)
		var plume:ShaderMaterial=e.get_meta("plume")
		plume.set_shader_parameter("throttle",maxf(value,.018))
		(e.get_meta("core") as ShaderMaterial).set_shader_parameter("throttle",value)
		var light:OmniLight3D=e.get_meta("light")
		light.light_energy=value*(2.3 if remote else 1.5)

func _nearest() -> int:
	if selected>=0:return selected
	var best:=0
	for i in PADS.size():
		if ship.position.distance_squared_to(PADS[i])<ship.position.distance_squared_to(PADS[best]):best=i
	return best

func land(home:bool):
	if phase!="manual": return
	if not remote:
		target=berth if home else _nearest()
		arrival=Transform3D(Basis.IDENTITY,PADS[target]+Y*.085)
	staging=arrival.origin
	staging.y=-148.
	fp=false
	limit=""
	game.sfx.play("select",-6.,.94)
	# Enter the approach with the pilot's actual velocity. Ease to a hover
	# before rotating onto the landing track instead of stopping in one tick.
	drift=velocity
	_phase("brake",.72 if remote else .49)

func _resume_manual():
	heading=ship.basis.orthonormalized().get_euler().y
	aim=heading
	# Keep the residual speed if the pilot aborts during braking.
	_phase("manual",1.)
	game.sfx.play("select",-9.,1.25)

func _pose(u:float,place:Vector3):
	var b:=start.basis.orthonormalized().slerp(arrival.basis.orthonormalized(),u)
	ship.transform=Transform3D(b.scaled(departure.basis.get_scale()),place)

func _manual(dt:float,mouse:Vector2):
	if not remote and Input.is_action_just_pressed("item3"):
		selected=(selected+2)%(PADS.size()+1)-1
		game.sfx.play("select",-11.,1.08)
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("reload"):
		land(Input.is_action_just_pressed("reload"))
		return
	if Input.is_action_just_pressed("view"):
		fp=not fp
		pitch=0.
		game.sfx.play("select",-9.,1.24)
	fine=Input.is_action_pressed("fine_thrust")
	var rate:=.53 if fine else 1.
	if Input.is_action_pressed("fire") and not fp:
		glance=(glance-mouse*.003).clamp(Vector2(-2.62,-.5),Vector2(2.62,.34))
		mouse=Vector2.ZERO
	else:
		glance=glance.lerp(Vector2.ZERO,1.-exp(-dt*6.5))
	aim=wrapf(aim-(mouse.x*.00235+Input.get_axis("item1","item2")*1.54*dt)*rate,-PI,PI)
	pitch=clampf(pitch-mouse.y*.002*rate,-.54,.34)
	var last:=heading
	var max_turn:float=(1.57 if remote else 2.85)*dt
	heading+=clampf(angle_difference(heading,aim)*(1.-exp(-dt*(6.8 if remote else 11.))),-max_turn,max_turn)
	var basis_:=Basis(Y,heading)
	var stick:=Input.get_vector("l","r","f","b")
	var desired:=basis_*Vector3(stick.x,0,stick.y)
	var speed:=29. if remote else 38.
	if Input.is_action_pressed("sprint"): speed*=1.74
	desired*=speed*hull.thrust()
	desired.y=Input.get_axis("down","jump")*(13. if remote else 22.)*hull.thrust()
	if fine: desired=desired.limit_length(8. if remote else 10.)
	braking=Input.is_action_pressed("aim")
	if braking: desired=Vector3.ZERO
	var response:=3. if remote else 4.3
	if desired.dot(velocity)<=0.:response*=1.42
	if fine:response=6.8
	if braking:response=10.2
	var change:=desired-velocity
	velocity+=change*(1.-exp(-response*dt))
	if desired.is_zero_approx() and velocity.length_squared()<.01:velocity=Vector3.ZERO
	_move_bounded(dt,desired)
	var local_speed:=basis_.inverse()*velocity
	var tilt:=1.-exp(-dt*5.2)
	roll=lerpf(roll,clampf(angle_difference(last,heading)/maxf(.001,dt)*.114-local_speed.x*.005,-.39,.39),tilt)
	nose=lerpf(nose,clampf(local_speed.z*.0019+velocity.y*.004+change.dot(basis_.z)*.00065,-.16,.16),tilt)
	_orient()
	if scans<CHECKS.size() and ship.position.distance_to(CHECKS[scans])<19.:
		scans+=1
		pulse=1.65
		game.sfx.play("objective",-6.,1.2)
		if scans==CHECKS.size(): payout=180

func _orient():
	var weight:=.43 if remote else 1.
	ship.basis=(Basis(Y,heading)*Basis(Z,roll*weight)*Basis(X,nose*weight)).scaled(departure.basis.get_scale())

func _move_bounded(dt:float,desired:Vector3):
	# Hull envelopes include nose, tail, bank, gantry arms and the crane return.
	# Reduce only outward velocity, retaining full tangential control near a limit.
	var low:=Vector3(-46.,-154.,305.) if remote else Vector3(-105.,-165.,243.)
	var high:=Vector3(38.,-125.,566.) if remote else Vector3(105.,-114.,615.)
	limit=""
	for i in 3:
		var room:float=high[i]-ship.position[i] if velocity[i]>=0. else ship.position[i]-low[i]
		var max_speed:=maxf(room,0.)*2.2
		if absf(velocity[i])>max_speed and Input.is_action_pressed("sprint") and not braking:
			max_speed=maxf(room,0.)/maxf(dt,.001)
		if room<=absf(velocity[i])*dt+.08 and hull.strike(absf(velocity[i]))>0:
			game.sfx.play("clunk",-6.,.91)
		if absf(velocity[i])>max_speed:
			if absf(desired[i])>1.: limit=("ALTITUDE LIMIT" if desired.y>0. else "DECK CLEARANCE") if i==1 else "BAY LIMIT"
			velocity[i]=clampf(velocity[i],-max_speed,max_speed)
	var motion:=velocity*dt
	if not remote and not motion.is_zero_approx():
		var center:=ship.global_position+global_basis.y*1.49
		var ratio:=hull_cast.fraction(get_world_3d().direct_space_state,center,global_basis*motion,.035)
		if ratio<1.:
			if hull.strike(velocity.length())>0:game.sfx.play("clunk",-5.,.88)
			limit="HULL CONTACT"
			motion*=ratio
			velocity*=.11
	ship.position=(ship.position+motion).clamp(low,high)

func tick(dt:float):
	hull.tick(dt)
	clock+=dt
	if not remote:
		var demand:=0. if phase=="release" else 3.8
		rotor_speed=move_toward(rotor_speed,demand,dt*5.)
		shuttle.get_node("RotorPort").rotate_y(dt*rotor_speed)
		shuttle.get_node("RotorStarboard").rotate_y(-dt*rotor_speed)
	pulse=maxf(0.,pulse-dt)
	var mouse:Vector2=game.take_mouse()
	var previous:=ship.position
	var u:=smoothstep(0.,duration,clock)
	match phase:
		"link":
			if not remote:
				var side:=1. if to_local(saved.pos).x>=departure.origin.x else -1.
				var entry:=departure.origin+Vector3(1.22*side,0,-1.38)
				var at:=to_global(entry)
				var previous_feet:=p.global_position
				p.global_position=(saved.pos as Vector3).lerp(at,smoothstep(0.,1.19,clock))
				var travel:=p.global_position-previous_feet
				p.actor.global_position=p.global_position
				var turn_to:=atan2(-travel.x,-travel.z) if travel.length()>.002 else global_basis.get_euler().y+PI*.5*side
				p.actor.rotation.y=lerp_angle(p.actor.rotation.y,turn_to,1.-exp(-9.*dt))
				p.actor.state="walk"
				p.actor.speed=travel.length()/maxf(.001,dt)
				if clock>1.12:p.actor.visible=false
			if clock>=duration and st.service.clearance>=.999:
				_engine(true)
				_phase("up",3.6 if remote else 2.55)
				game.sfx.play("servo",-6.,.65)
		"up":
			ship.position.y=lerpf(departure.origin.y,-148.,u)
			if clock>=duration:
				staging=ship.position
				if remote:
					staging.x=-34.
					staging.z=clampf(staging.z,329.,541.)
				_phase("clear",2.8 if remote else .01)
		"clear":
			ship.position=start.origin.lerp(staging,u)
			if clock>=duration:
				_phase("manual",1.)
				game.sfx.play("select",-5.,1.3)
		"manual":
			_manual(dt,mouse)
		"brake":
			if Input.is_action_just_pressed("interact"):
				_resume_manual()
			else:
				velocity=drift*(1.-u)
				_move_bounded(dt,Vector3.ZERO)
				roll*=exp(-dt*8.)
				nose*=exp(-dt*8.)
				_orient()
				if clock>=duration:
					_phase("align",maxf(2.16,ship.position.distance_to(staging)/34.))
		"align":
			_pose(u,start.origin.lerp(staging,u))
			if clock>=duration:
				if not remote and not _disembark().is_finite():
					velocity=Vector3.ZERO
					_resume_manual()
					hud.show_hint("Hatch blocked   /   Choose another landing pad.",4.)
					return
				game.sfx.play("servo",-7.,.86)
				_phase("down",3.55 if remote else 2.84)
		"down":
			_pose(u,staging.lerp(arrival.origin,u))
			if clock>=duration:
				ship.transform=arrival
				var exit_point:=Vector3.ZERO
				if not remote:
					blocker.collision_layer=1
					exit_point=_disembark()
					if not exit_point.is_finite():
						# A late obstruction arrived after the approach check.
						blocker.collision_layer=0
						departure=arrival
						_phase("up",2.55)
						hud.show_hint("Hatch blocked   /   Lifting clear.",4.)
						return
				game.sfx.play("clunk",-6.,1.05)
				_engine(false)
				st.service.flight_reserved=false
				if not remote:
					berth=target
					_park()
					p.collision_mask=saved.mask
					p.global_position=exit_point
					var side:=signf(to_local(p.global_position).x-arrival.origin.x)
					exit_offset=global_basis*(-X*side*1.13)
					p.actor.visible=true
					p.face(rad_to_deg(global_basis.get_euler().y)+90.*side)
					p.pitch=-8.
					p._reset_after_warp()
					p._place_camera(p.global_position,Basis.from_euler(Vector3(deg_to_rad(p.pitch),deg_to_rad(p.yaw),0)),dt)
					saved.camera=p.cam.global_transform
					p.actor.position=exit_offset
					p.actor.rotation.y=global_basis.get_euler().y-PI*.5*side
				_phase("release",.84)
		"release":
			if not remote:
				p.actor.position=exit_offset*(1.-smoothstep(0.,.72,clock))
				p.actor.state="walk"
				p.actor.speed=1.8
			if clock>=duration:
				_finish()
				return
	if phase!="manual": velocity=(ship.position-previous)/maxf(.001,dt)
	relay_gate.visible=phase=="manual" and scans<CHECKS.size()
	if relay_gate.visible:
		relay_gate.position=CHECKS[scans]
		relay_gate.rotate_y(dt*.27)
	if phase not in ["link","release"]:
		if not remote:p.global_position=ship.to_global(Vector3(0,1.54,-.8))
		_power(dt)
	_camera(dt)
	display.queue_redraw()

# Check both sides of the hatch, including the short walk out. Only use
# a spot that takes the actual player capsule and has a level floor.
func _disembark()->Vector3:
	var space:=get_world_3d().direct_space_state
	var q:=PhysicsShapeQueryParameters3D.new()
	var shape:=CapsuleShape3D.new()
	shape.radius=PlayerTP.RADIUS
	shape.height=PlayerTP.HEIGHT
	q.shape=shape
	q.exclude=[p.get_rid()]
	q.collision_mask=saved.mask
	for z in [-1.16,-1.95,-2.63,-3.45]:
		for side in [1.,-1.]:
			var at:=to_global(arrival.origin+Vector3(2.37*side,.22,z))
			var ray:=PhysicsRayQueryParameters3D.create(at,at-Y*.65,saved.mask,[p.get_rid()])
			ray.hit_from_inside=true
			var floor_hit:=space.intersect_ray(ray)
			if floor_hit.is_empty() or floor_hit.normal.y<.85:continue
			at=floor_hit.position+Y*.015
			q.transform=Transform3D(Basis.IDENTITY,at+Y*(shape.height*.5))
			q.motion=Vector3.ZERO
			if not space.intersect_shape(q,1).is_empty():continue
			q.motion=global_basis*(-X*side*1.13)
			if space.cast_motion(q)[0]>=1.:return at
	return Vector3.INF

func _camera(dt:float):
	var b:=ship.basis.orthonormalized()
	if phase!="manual":
		glance=glance.lerp(Vector2.ZERO,1.-exp(-dt*6.))
		pitch=lerpf(pitch,0.,1.-exp(-dt*5.))
	var yaw:=b.get_euler().y
	view_yaw=lerp_angle(view_yaw,yaw+glance.x,1.-exp(-dt*(13. if fp else 8.8)))
	view_pitch=lerpf(view_pitch,clampf(pitch+glance.y,-.54,.34),1.-exp(-dt*13.))
	var flat:=Basis(Y,view_yaw)
	lead=lead.lerp(velocity*(.095 if remote else .039) if phase=="manual" else Vector3.ZERO,1.-exp(-dt*4.3))
	var location:Vector3
	var look:Vector3
	if fp:
		# Wide-angle bow camera clear of the hull and exhaust.
		location=ship.position+b*(Vector3(0,1.1,-74.6) if remote else Vector3(0,2.49,-2.75))
		look=location-flat.z*22.+Y*(view_pitch*21.-1.77)
	elif remote:
		var behind:=flat.z
		var length:=112.
		# The large craft stays framed even on the two end berths.
		for i in [0,2]:
			if absf(behind[i])<.001: continue
			var wall:=Vector3(121,0,635)[i] if behind[i]>0. else Vector3(-121,0,237)[i]
			length=minf(length,(wall-ship.position[i])/behind[i])
		location=ship.position+behind*length+Y*(39.-view_pitch*38.)
		location.y=minf(-104.,location.y)
		if length<77.: location+=flat.x*(77.-length)*clampf(flat.x.x*4.,-1.,1.)
		look=ship.position-flat.z*18.+Y*(view_pitch*37.)+lead
	else:
		location=ship.position+flat.z*(14.7+power*1.13)+Y*(6.64-view_pitch*9.)
		look=ship.position-flat.z*4.+Y*(1.37+view_pitch*6.)+lead
	var view:=Transform3D(Basis.looking_at(look-location,Y),location)
	view.basis*=Basis(Z,roll*(.15 if fp else .071))
	var target_view:=global_transform*view
	var pivot:=ship.global_position+Y*(0. if remote else 1.5)
	if not remote:
		if phase=="link":
			var t:=smoothstep(0.,1.59,clock)
			target_view=(saved.camera as Transform3D).interpolate_with(target_view,t)
			pivot=(saved.pos+Y*1.5).lerp(pivot,t)
		elif phase=="release":
			var t:=smoothstep(0.,duration,clock)
			target_view=target_view.interpolate_with(saved.camera,t)
			pivot=pivot.lerp(p.global_position+Y*1.5,t)
	var space:=get_world_3d().direct_space_state
	lens.fit(camera,.23)
	var boom:=target_view.origin-pivot
	var limit_fraction:=lens.fraction(space,pivot,boom,.07) if lens.clear(space,pivot) else 0.
	# Bow and chase views have different lengths. Switching to the bow
	# must never inherit a shortened chase boom inside the hull.
	chase_fraction=minf(limit_fraction,1. if fp else lerpf(chase_fraction,1.,1.-exp(-dt*9.)))
	target_view.origin=pivot+boom*chase_fraction
	camera.global_transform=target_view
	camera.fov=lerpf(camera.fov,65.+minf(9.,velocity.length()*.156),1.-exp(-dt*4.))

func _finish():
	phase="idle"
	display.visible=false
	p.collision_layer=saved.layer
	p.collision_mask=saved.mask
	p.velocity=Vector3.ZERO
	p.actor.state="idle"
	p.actor.speed=0.
	p._facing=p.actor.rotation.y
	p._reset_after_warp()
	p.set_process(true)
	p.set_physics_process(true)
	p.control=true
	p.cam.current=true
	hud.mode=saved.hud
	shore.ch.busy=false
	game.take_mouse()
	if payout:
		shore._earn(payout)
		if not shore.jobs.has("calibration"): shore._job("calibration","Bay 03")
		shore._job_done("calibration","Bay 03   /   Guidance relays calibrated")
	elif scans>0 and scans<CHECKS.size():
		shore._job("calibration","Fly past the blue beacons   /   %d of 3 calibrated"%scans)
	else:
		hud.show_hint("Courier secured. Remote link closed." if remote else "Pipit secured   /   "+NAMES[berth],3.)
	saved.clear()
	engines.clear()
	ship=null
