extends CharacterBody3D
const Hull=preload("res://scripts/traffic_hull.gd")
const Models=preload("res://scripts/traffic_models.gd")
var hull:=Hull.new()
var kind:=0
var air:=true
var deck:int
var chassis:MeshInstance3D
var lid:=Node3D.new()
var shape:=BoxShape3D.new()
var driver:Actor
var dock:={}
var bridge:MeshInstance3D
var clearance:=0.
var batch:Dictionary
var distant_pose:Transform3D
var lane:={}
var speed:=0.
var timer:=0.
var mode:="park"
var blinker:MeshInstance3D
var lamps:MeshInstance3D
var beam:MeshInstance3D
var contact:Decal
var last_height:=-1.
var last_ground_mode:=""
var last_surface:=-1.
var axle_sag:=Vector2.ZERO
var support:=0.
# Visual suspension only. Four tyre deflections in FL/FR/RL/RR order.
var tyre_load:=Vector4.ZERO
var wheel_pose:=Vector4.ZERO
var suspension:=Vector3.ZERO # pitch, roll and heave compression (metres)
var suspension_rate:=Vector3.ZERO
var previous_velocity:=Vector3.ZERO
var previous_lift:=0.
var lift:=0.
var ride_height:=0.
var wheel_angle:=0.
var motion_known:=false
var running:=false
var next_stop:=0.
var stop_time:=0.
var run:=0.
var driver_id:=0
var paint_id:=0
var facing:=1.
var owner_label:=""

func init(models:Models,profile:int,level:int,index:int):
	kind=profile
	deck=level
	driver_id=index
	# Adjacent cars repeat every four or six places on a route. Fold in
	# the cycle index to avoid locking each lane/model pair to one tint.
	paint_id=posmod(index+floori(index/(6. if Models.flies(profile) else 4.)),4)
	add_to_group("city_vehicle")
	air=Models.flies(kind)
	name="Traffic_%d_%d"%[deck,index]
	add_child(lid)
	var mesh:=models.build(kind,paint_id)
	var paints:=models.finish(deck)
	chassis=Kit.mi(lid,mesh[0],paints[0])
	chassis.set_instance_shader_parameter("fleet_paint",Models.livery(kind,paint_id))
	chassis.lod_bias=.63
	chassis.set_instance_shader_parameter("design",kind)
	Kit.mi(lid,mesh[1],paints[1]).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hit:=CollisionShape3D.new()
	shape.size=Vector3(2.774 if air else 2.165,1.36 if air else 1.559,4.422)
	hit.shape=shape
	hit.position=Vector3.UP*(.054 if air else -.085)
	add_child(hit)
	collision_mask=1
	collision_layer=1
	motion_mode=MOTION_MODE_FLOATING
	bridge=Kit.mi(self,models.bridge,models.material)
	bridge.hide()
	var f:=Models.F.new()
	for x in [-.471,.471]:
		f.paint(Models.RED,.24,.1,2.43)
		f.box(Vector3(x,-.076,2.188),Vector3(.524,.022,.012))
	lamps=f.place(lid,"Brake",models.material,95.,false)
	lamps.hide()
	f=Models.F.new()
	f.paint(Models.HONEY,.3,.18,2.6)
	for side:float in [-1.,1.]:
		f.rod(Vector3(side*1.121,.214,-.859),Vector3(side*1.193,.214,-.819),.012,-1.,6)
	blinker=f.place(lid,"Signal",models.material,100.,false)
	blinker.hide()
	if air:
		f=Models.F.new()
		for x in [-1.025,1.025]:
			for z in [-1.362,1.382]:
				f.paint(Color("65c9ff"),.17,.32,.93)
				f.rod(Vector3(x,-.594,z),Vector3(x,-.751,z),.169,.053,8)
		beam=f.place(lid,"Jets",models.material,120.,false)
	owner_label=Models.NAMES[kind]
	contact=Decal.new()
	contact.texture_albedo=models.footprint(air,kind)
	contact.size=Vector3(4.8,.367,6.4)
	contact.normal_fade=.68
	contact.distance_fade_enabled=true
	contact.distance_fade_begin=22.
	contact.distance_fade_length=8.
	add_child(contact)
	if not air:axle_sag=Models.tyre_sag(kind)
	ground(1.04 if air else .926)

func _wheel_pose():
	# Limit combined pitch and roll together, preserving total support.
	var budget:=minf(.74*minf(axle_sag.x,axle_sag.y),.044-maxf(axle_sag.x,axle_sag.y))
	var scale_load:=minf(1.,budget/maxf(.00001,absf(suspension.x)+absf(suspension.y)))
	var pitch:=suspension.x*scale_load*support
	var roll:=suspension.y*scale_load*support
	var heave:=minf(suspension.z,.006)*support
	var front:=axle_sag.x*support+heave+pitch
	var rear:=axle_sag.y*support+heave-pitch
	var loads:=Vector4(front-roll,front+roll,rear-roll,rear+roll)
	if not loads.is_equal_approx(tyre_load):
		tyre_load=loads
		chassis.set_instance_shader_parameter("tyre_load",loads)
	# Pitch and lean the visual body. The wheel shader cancels this rotation
	# for the hubs so every contact patch stays on the lane plane.
	var pose:=Vector4(fposmod(run*facing/.421,TAU),wheel_angle,-pitch*1.32,-roll*1.58)
	if not pose.is_equal_approx(wheel_pose):
		if pose.z!=wheel_pose.z or pose.w!=wheel_pose.w:
			lid.rotation=Vector3(pose.z,0.,pose.w)
		wheel_pose=pose
		chassis.set_instance_shader_parameter("wheel_pose",pose)
	if not is_equal_approx(lid.position.y,ride_height-heave):lid.position.y=ride_height-heave

func _tyre_step(dt:float,brake:bool,yaw_rate:float):
	if dt<=0. or not motion_known:
		suspension=Vector3.ZERO
		suspension_rate=Vector3.ZERO
		wheel_angle=0.
		previous_velocity=velocity
		previous_lift=lift
		motion_known=true
		_wheel_pose()
		return
	# Steady cruise and parked cars skip the spring and steering work.
	if (yaw_rate==0. and wheel_angle==0. and velocity==previous_velocity
		and lift==previous_lift and (not brake or velocity==Vector3.ZERO)
		and suspension==Vector3.ZERO and suspension_rate==Vector3.ZERO):
		var spin:=fposmod(run*facing/.421,TAU)
		if wheel_pose.x!=spin:
			wheel_pose.x=spin
			chassis.set_instance_shader_parameter("wheel_pose",wheel_pose)
		return
	var travel:=-velocity.dot(basis.z)
	var accel:=(velocity-previous_velocity)/maxf(.001,dt)
	previous_velocity=velocity
	# Use measured acceleration with a small feed-forward term from actual
	# yaw and the brake. A stationary car cannot load up by steering alone.
	var decel:=accel.dot(basis.z)
	if brake:decel=lerpf(decel,8.*clampf(travel*.24,-1.,1.),.37)
	var side:=lerpf(-accel.dot(basis.x),travel*yaw_rate,.34)
	var cg:=.72 if kind==5 else (.64 if kind==8 else (.45 if kind==9 else .54))
	var spring:=(axle_sag.x+axle_sag.y)*cg/9.81
	var goal:=Vector3(clampf(decel,-8.,10.)/2.744,clampf(side,-8.,8.)/1.934,0.)*spring
	if support<=0.:
		suspension=Vector3.ZERO
		suspension_rate=Vector3.ZERO
	else:
		var rest:=(axle_sag.x+axle_sag.y)*.5
		var touchdown:=clampf((previous_lift-lift)/rest,0.,support)
		suspension_rate.z+=touchdown*clampf((previous_lift-lift)/maxf(dt,.001),0.,1.5)*.30
		# Closed form of a critically damped spring. Even a long frame
		# approaches equilibrium without an unstable integration step.
		var omega:=19. if kind==5 else (27. if kind==9 else 23.)
		var decay:=exp(-omega*dt)
		var error:=suspension-goal
		var impulse:=suspension_rate+error*omega
		suspension=goal+(error+impulse*dt)*decay
		suspension_rate=(suspension_rate-impulse*(omega*dt))*decay
		if suspension.length_squared()<1e-12 and suspension_rate.length_squared()<1e-9:
			suspension=Vector3.ZERO
			suspension_rate=Vector3.ZERO
	previous_lift=lift
	var steer:=clampf(atan(2.744*yaw_rate/maxf(4.,absf(travel))),-.31,.31)
	if travel<0.:steer=-steer
	wheel_angle=lerpf(wheel_angle,steer,1.-exp(-dt*14.))
	if absf(wheel_angle)<.00001:wheel_angle=0.
	_wheel_pose()

func ground(height:float):
	var surface:=0.
	if not air and deck>=2:
		surface=.03 if mode=="route" else .03*(1.-smoothstep(1.12,2.55,absf(absf(position.z-640.)-11.05)))
	if mode==last_ground_mode and is_equal_approx(height,last_height) and is_equal_approx(surface,last_surface):return
	last_height=height
	last_surface=surface
	last_ground_mode=mode
	contact.visible=height<2.69 and mode not in ["visit","moored","approach","crossing","returning","undock"]
	if contact.visible:
		contact.position.y=-height+.022
		contact.modulate.a=1.-smoothstep(1.12,2.69,height)
	if not air:
		# The boulevard has a 30 mm raised lane; the western concourse is
		# flush. In manual mode the drive controller uses a taller datum.
		var nominal:=.957
		if mode=="route":nominal=.909 if deck<2 else .926
		lift=maxf(0.,height-nominal)
		var rest:=(axle_sag.x+axle_sag.y)*.5
		support=clampf(1.-lift/rest,0.,1.) if contact.visible else 0.
		# The tyre recovers its round shape before separating from the road.
		ride_height=.901+surface-rest-minf(height,nominal)
		if contact.visible:
			contact.modulate.a*=lerpf(.12,1.,support)
		_wheel_pose()

func light(t:float,brake:bool,flashing:bool,dt:=0.,yaw_rate:=0.):
	if mode=="route":ground(clearance)
	elif mode=="visit" or mode=="moored":ground(clearance)
	if not air and visible:
		_tyre_step(dt,brake,yaw_rate)
	elif air and visible and running!=(mode not in ["park","moored"]):
		running=not running
		chassis.set_instance_shader_parameter("fan_rate",16. if running else 0.)
	lamps.visible=brake
	blinker.visible=(flashing or hull.integrity<35.) and fmod(t,.74)<.37
	if beam:beam.visible=mode not in ["park","moored"] and (hull.integrity>24. or sin(t*19.)>.1)

func seat(active:bool,captain:Actor=null):
	if not active:
		if driver:driver.queue_free()
		driver=null
		return
	if not driver:
		var clothes:Dictionary={"resident":true,"height":1.58,"female":driver_id%2==0,"top":Models.COLORS[(kind+1)%6],"pants":Models.BLACK}
		if captain:
			clothes=captain.spec.duplicate()
			clothes.height=1.58
		driver=Actor.make("Pilot"+str(driver_id),clothes)
		lid.add_child(driver)
	driver.state="sit"
	driver.position=Vector3(-.268,-.494,.101)
	driver.rotation=Vector3.ZERO

func extend(amount:float):
	bridge.visible=amount>.002
	if bridge.visible:
		bridge.scale.z=2.76*maxf(.002,amount)
		bridge.position=Vector3(0,-.761,-1.82-1.38*amount)

func pose_driver(frame:Transform3D,pt:Vector3,outward:bool,moving:bool):
	if not driver:return
	driver.state="walk" if moving else "idle"
	driver.speed=1.75 if moving else 0.
	driver.transform=lid.global_transform.affine_inverse()*get_parent().global_transform*frame*Transform3D(Basis(Vector3.UP,PI if outward else 0.),pt)
