extends Node3D
## Chapter one lends us its live ship, station, collision solver and cameras.
## A flight from a port uses the selected ship in a smaller orbital scene.
const Plan = preload("res://scripts/planet_routes.gd")
const Loader = preload("res://scripts/destination_load.gd")
const Visit = preload("res://scripts/surface_visit.gd")
const Display = preload("res://scripts/flight_guidance.gd")
const Beacon=preload("res://scripts/approach_beacon.gd")
const CHARGE := 2.2
const MIN_SPEED := 320.
const MAX_CAPTURE := 180.
const RANGE := 2200.
const RADIUS := 22000.
enum Phase { CLEARANCE, BURN, APPROACH, DESCENT, TRANSFER }
var ch
var source := 3
var target := 0
var ship_index := 0
var quality := 2
var sfx: Sfx
var ship: Node3D
var vessel: Vessel
var cam: Camera3D
var chase: Camera3D
var dash: OmniLight3D
const Spill=preload("res://scripts/cockpit_spill.gd")
var canopy_bounce: OmniLight3D
var wake: MeshInstance3D
var body: Node3D
var key: DirectionalLight3D
var beacon: Beacon
var final_from: Transform3D
var entry_time := .0
var entry_speed := .0
var sensitivity := Vector2.ONE
var strike := .0
var layer: CanvasLayer
var guidance: Display
var panel: Plan
var route := Vector3.FORWARD
var departure_axes := Basis.IDENTITY
var gate := Vector3.ZERO
var momentum := Vector3.ZERO
var throttle := .12
var speed := 0.
var bank := 0.
var stick := Vector2.ZERO
var mouse := Vector2.ZERO
var elapsed := .0
var phase := Phase.CLEARANCE
var last_ready := false
var charge := .0
var miss := 180.
var distance := .0
var jump_ok := false
var capture_ok := false
var scene: PackedScene
var waiting := false
var error := false
var clock := .0
var flash := .0
var own_pause := false
var view_button := false
var land_button := false
var approach_requested := false
var holding_point := Vector3.ZERO

# Ports assemble this branch outside the tree. It owns the unfinished
# ship even if the player closes the window in the middle of a launch.
func prepare_orbit(staging = null) -> void:
	if staging:
		ship_index=staging.ship_index
		var settings := ConfigFile.new()
		if settings.load("user://settings.cfg")==OK:
			quality=clampi(settings.get_value("s","quality",2),0,2)
	ship=Node3D.new()
	add_child(ship)
	vessel=Vessel.new()
	ship.add_child(vessel)
	await vessel.build(self,true,staging,false)
	vessel.position=-vessel.pilot_local

func _ready() -> void:
	Ui.init()
	layer=CanvasLayer.new()
	layer.layer=7
	add_child(layer)
	if ch:
		set_process(false)
		ship=ch.ship
		vessel=ch.vessel
		cam=ch.cam
		chase=ch.ext_cam
		dash=ch.dash_light
		canopy_bounce=ch.canopy_bounce
		wake=ch.jump_field
		key=ch.sun_light
		sfx=ch.game.sfx
		throttle=ch.throttle
		speed=ch.spd
		quality=ch.game.quality
		ch.hud.hide()
		ch._seat()
	else:
		var root:=get_tree().root
		var trip:Vector2i=root.get_meta("kestrel_leg",Vector2i(3,0))
		if root.has_meta("kestrel_leg"):root.remove_meta("kestrel_leg")
		source=trip.x
		target=trip.y
		sfx=Sfx.new()
		var settings:=ConfigFile.new()
		if settings.load("user://settings.cfg")==OK:
			sensitivity=Vector2(1,-1 if settings.get_value("s","invert",false) else 1)*float(settings.get_value("s","sens",1.))
			quality=clampi(settings.get_value("s","quality",2),0,2)
			for bus in sfx.levels:
				sfx.levels[bus]=clampf(settings.get_value("audio",bus,sfx.levels[bus]),0.,1.)
		add_child(sfx)
		_space()
		if not vessel: await prepare_orbit()
		vessel.set_mode("flight",true)
		vessel.set_engines(true)
		cam=Camera3D.new()
		cam.cull_mask=0xfffff & ~2
		cam.fov=74.
		cam.near=.03
		cam.far=200000.
		cam.rotation_degrees.x=-7.
		ship.add_child(cam)
		cam.make_current()
		chase=Camera3D.new()
		chase.fov=50.
		chase.far=200000.
		add_child(chase)
		var field:=QuadMesh.new()
		field.size=Vector2(1440,616)
		wake=Kit.mi(ship,field,Mats.sm("ch01_jump"),Vector3(0,0,-140),Vector3.ZERO,Vector3.ONE,false)
		wake.hide()
		dash=Kit.omni(vessel.pit,Vector3(-.35,.44,-.81),Color(.43,.74,1.),.0,2.5)
		Spill.link(vessel.pit)
		dash.light_cull_mask=Spill.DASH_MASK
		dash.light_volumetric_fog_energy=0.
		dash.light_specular=.38
		canopy_bounce=Spill.attach(dash)
		var lamp:=Kit.omni(vessel.pit,Vector3(.36,.42,-.38),Color(.85,.91,1.),.45,2.85)
		lamp.light_cull_mask=Spill.DASH_MASK
		lamp.light_volumetric_fog_energy=0.
		lamp.light_specular=.18
		_world(source,Vector3(-12100,-23000,-22300))
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		sfx.scene("flight","drift","bridge")
	guidance=Display.new()
	guidance.flight=self
	layer.add_child(guidance)
	momentum=-ship.global_basis.z*speed
	departure_axes=ship.global_basis
	plot_course(target)

func _space() -> void:
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=Mats.sm("sky_space",{"neb_a":Color(.08,.14,.32),"neb_b":Color(.3,.12,.25),"neb_amt":.72,"star_amt":1.55,"band_dir":Vector3(-.3,.9,.3),"sun_size":.006,"sun_glow":2.})
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.65
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_white=6.
	env.glow_enabled=quality>0
	env.glow_intensity=.65
	var backdrop:=WorldEnvironment.new()
	backdrop.environment=env
	add_child(backdrop)
	key=DirectionalLight3D.new()
	key.light_color=Color(1.,.89,.76)
	key.light_energy=3.25
	key.light_cull_mask=0xfffff & ~4
	key.shadow_enabled=quality>0
	key.directional_shadow_max_distance=240.
	add_child(key)
	key.look_at(Vector3(.71,-.56,-.44))
	var fill:=DirectionalLight3D.new()
	fill.light_color=Color(.44,.68,1.)
	fill.light_energy=.52
	fill.light_specular=.12
	fill.rotation_degrees=Vector3(56,15,-12)
	add_child(fill)

func _world(id:int, center:Vector3) -> void:
	if body:body.queue_free()
	body=Node3D.new()
	add_child(body)
	body.global_position=center
	body.rotation=Vector3(.29,.0,.31)
	var sun:=key.global_basis.z.normalized()
	for coating:ShaderMaterial in vessel.coatings.values():
		if coating.get_shader_parameter("finish")!=1:continue
		coating.set_shader_parameter("relay",false)
		coating.set_shader_parameter("orbital_body",Vector4(center.x,center.y,center.z,RADIUS))
		coating.set_shader_parameter("orbital_key",sun)
		coating.set_shader_parameter("orbital_destination",id)
	var surf:=Mats.sm("kestrel_planet",{"destination":id,"sun_dir":sun})
	var atmosphere:=Mats.sm("planet_atmo",{"sun_dir":sun,"inner":1./1.024,"strength":1.32,"atmo_col":[Color("68bbff"),Color("60ecfc"),Color("ffc986"),Color("90bdff")][id]})
	var shell:=Kit.mi(body,Geo.sphere(RADIUS,216),surf)
	var air:=Kit.mi(body,Geo.sphere(RADIUS*1.024,192),atmosphere)
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id==0:
		var plane:=PlaneMesh.new()
		plane.size=Vector2.ONE*RADIUS*4.
		var rings:=Kit.mi(body,plane,Mats.sm("kestrel_rings",{"sun_dir":sun}))
		rings.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func route_origin() -> int:return source
func route_target() -> int:return target
func allow_clear() -> bool:return false
func can_plan() -> bool:return phase==Phase.CLEARANCE

func plot_course(id:int) -> void:
	if panel:_resume()
	target=id
	charge=0.
	# Lock to an inertial vector, independent of the selected camera.
	var yaw:float=[.34,-.39,.29,-.32][id]
	var pitch:float=[.055,.11,.1,.06][id]
	route=(departure_axes*Vector3(yaw,pitch,-1.)).normalized()
	_measure()

func _resume() -> void:
	own_pause=false
	get_tree().paused=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	guidance.show()
	panel=null
	mouse=Vector2.ZERO

func _input(e: InputEvent) -> void:
	if not guidance or panel or get_tree().paused and not own_pause:return
	if e is InputEventMouseMotion and not ch:
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:mouse+=e.relative*sensitivity
	if not (e is InputEventKey and e.pressed and not e.echo):return
	var k:Key=e.physical_keycode if e.physical_keycode else e.keycode
	if not ch and k in [KEY_P,KEY_ESCAPE]:
		if k==KEY_P and not can_plan():return
		get_viewport().set_input_as_handled()
		if own_pause:
			_resume()
			guidance.queue_redraw()
		else:
			own_pause=true
			get_tree().paused=true
			process_mode=PROCESS_MODE_ALWAYS
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			if k==KEY_P:
				panel=Plan.new()
				panel.director=self
				panel.cancelled.connect(_resume)
				guidance.hide()
				layer.add_child(panel)
			else:guidance.queue_redraw()
		return
	if own_pause:
		if k==KEY_Q and not get_tree().root.has_node(Visit.SLOT):
			_resume()
			get_tree().change_scene_to_file(Plan.SCENES[3])
		return
	if k in [KEY_1, KEY_2] and cam.current and phase in [Phase.CLEARANCE, Phase.APPROACH]:
		vessel.pit.projections.toggle(1 if k==KEY_1 else 2)
	if k==KEY_V:view_button=true
	if k==KEY_F:land_button=true

func _process(dt:float) -> void:
	if own_pause or not guidance:return
	tick(dt,mouse)
	mouse=Vector2.ZERO

func _pressed(key:Key) -> bool:
	return Input.is_physical_key_pressed(key) or Input.is_key_pressed(key)

func _fly(dt:float, motion:Vector2) -> void:
	var steering:=Vector2(int(_pressed(KEY_RIGHT))-int(_pressed(KEY_LEFT)),int(_pressed(KEY_DOWN))-int(_pressed(KEY_UP)))
	var demand:=(steering*.76+motion*.0026/maxf(dt,.003)).limit_length(1.)
	stick=stick.lerp(demand,1.-exp(-dt*12.))
	var roll:=float(int(_pressed(KEY_A))-int(_pressed(KEY_D)))
	vessel.roll_jets(clampf(roll-bank,-1.,1.))
	bank=lerpf(bank,roll,1.-exp(-dt*5.))
	var lever:=float(int(_pressed(KEY_W))-int(_pressed(KEY_S)))
	throttle=clampf(throttle+dt*lever*(.84 if lever<0. else .52),0.,1.)
	ship.rotate_object_local(Vector3.UP,-stick.x*.85*dt)
	ship.rotate_object_local(Vector3.RIGHT,-stick.y*.77*dt)
	ship.rotate_object_local(Vector3.BACK,bank*1.16*dt)
	var thrust:=1.
	if ch and phase==Phase.CLEARANCE:
		ch.hull.tick(dt)
		ch.hull.repair(dt,_pressed(KEY_R) and throttle<.05)
		thrust=ch.hull.thrust()
	var desired:=-ship.global_basis.z*throttle*float(vessel.spec.speed.x)*thrust
	momentum=momentum.lerp(desired,1.-exp(-dt*(1.88 if lever<0. else 1.21)))
	_advance(dt)

# Keep control authority until the pilot calls the port. The same integrator,
# camera and collision checks run on both sides of the control handover.
func _request_approach() -> void:
	if error:
		_preload_port()
		approach_requested=false
	approach_requested=not approach_requested
	if not approach_requested:
		sfx.play("select",-6.,.8)
		return
	# Hold short of the frame if the port is still loading. A pilot already
	# past the gate can recover on the near side without reversing instantly.
	var axis:=beacon.global_basis.z
	if (ship.global_position-gate).dot(axis)<0.:axis=-axis
	holding_point=gate+axis*680.
	vessel.roll_jets(0.)
	sfx.play("lock",-5.)

func _guide(dt:float) -> void:
	var to_hold:=holding_point-ship.global_position
	# Reserve braking distance for the speed we still carry after breakout.
	# Close the final stretch at approach speed, then settle at the hold.
	var limit:=sqrt(145.*145.+2.*134.*maxf(0.,distance-RANGE-50.))
	var demand:=minf(minf(540.,vessel.spec.speed.x),minf(limit,to_hold.length()*.83))
	var desired:=to_hold.normalized()*demand
	momentum=momentum.move_toward(desired,dt*185.)
	throttle=lerpf(throttle,demand/float(vessel.spec.speed.x),1.-exp(-dt*4.))
	stick=stick.move_toward(Vector2.ZERO,4.*dt)
	bank=move_toward(bank,0.,3.*dt)
	var nose:=-ship.global_basis.z.normalized()
	if not route.is_zero_approx():
		# Rotate by the shortest arc without flipping the cockpit at the poles.
		var turn:=Quaternion(nose,route)
		var weight:=minf(1.-exp(-3.6*dt),1.24*dt/maxf(turn.get_angle(),.001))
		ship.global_basis=(Basis(Quaternion.IDENTITY.slerp(turn,weight))*ship.global_basis).orthonormalized()
	_advance(dt)

func _advance(dt:float) -> void:
	speed=momentum.length()
	var np:=ship.global_position+momentum*dt
	if ch and phase==Phase.CLEARANCE:
		var near:Vector4=ch._avoid_traffic(np,dt)
		var fixed:Vector3=ch.station.resolve(Vector3(near.x,near.y,near.z),22.)
		if np.distance_to(fixed)>.01 or near.w>0.:
			ch.hull.strike(maxf(near.w,momentum.dot((np-fixed).normalized()))*.097)
			momentum*=.24
			throttle=minf(throttle,.15)
			if ch.bump_cd<=0.:
				sfx.play("explosion",-8.,1.6)
				ch.bump_cd=1.
		np=fixed
	if body:
		var radial:=np-body.global_position
		if radial.length()<RADIUS*1.075:
			np=body.global_position+radial.normalized()*RADIUS*1.075
			momentum=momentum.slide(radial.normalized())
	if beacon and beacon.contact(np):
		np=ship.global_position
		momentum=-momentum*.22
		throttle=0.
		if strike<=0.:
			strike=.68
			sfx.play("thud",-3.,.76)
	ship.global_position=np
	speed=momentum.length()
	if view_button:
		if cam.current:chase.make_current()
		else:cam.make_current()
	if chase.current:_follow(dt)
	cam.rotation_degrees=Vector3(-7.+stick.y*1.8,stick.x*1.8,-bank*1.45)
	cam.position=Vector3(sin(clock*2.08),sin(clock*1.74),0.)*.003

func _follow(dt:float) -> void:
	var basis:=ship.global_basis
	var center:=ship.global_position+basis*Vector3(0,4,30)
	var desired:=ship.global_position+basis*Vector3(18.-stick.x*16.,27.-stick.y*12.,147.)
	chase.global_position=desired if view_button else chase.global_position.lerp(desired,1.-exp(-dt*15.))
	chase.look_at(center,basis.y)

func _measure() -> void:
	if phase==Phase.APPROACH:
		distance=gate.distance_to(ship.global_position)
		route=ship.global_position.direction_to(gate)
	miss=rad_to_deg(route.angle_to(-ship.global_basis.z))
	jump_ok=phase==Phase.CLEARANCE and miss<4.5 and momentum.dot(route)>=MIN_SPEED
	if ch and jump_ok and ch.station.global_position.distance_to(ship.global_position)<1050.:jump_ok=false
	capture_ok=phase==Phase.APPROACH and miss<=10. and speed<=MAX_CAPTURE and distance<=RANGE

func _boost() -> void:
	phase=Phase.BURN
	elapsed=0.
	cam.make_current()
	cam.rotation_degrees=Vector3(-7,0,0)
	sfx.play("jump")
	if target!=3 or not get_tree().root.has_node(Visit.SLOT):_preload_port()

func _preload_port() -> void:
	error=false
	waiting=true
	var reader:=Loader.new()
	get_tree().root.add_child(reader)
	reader.finished.connect(_received)
	reader.start(Plan.SCENES[target])

func _received(result:PackedScene) -> void:
	waiting=false
	scene=result
	error=not scene

func _breakout() -> void:
	if ch:
		for x in ch.orbit:x.hide()
		ch.station.hide()
		for x in ch.traffic:x.hide()
	# Place the exit on the daylight side of the destination. Its horizon
	# and the entry fix are world objects shared by both pilot cameras.
	var away:=key.global_basis.z.normalized()
	var heading:=(Vector3(0.,-.08,-1.) if not ch else (-away*Vector3(1,0,1)).normalized().rotated(Vector3.UP,-1.)).normalized()
	var basis:=Basis.looking_at(heading,Vector3.UP)
	ship.global_transform=Transform3D(basis,Vector3(0,18000,0) if ch else Vector3.ZERO)
	_world(target,ship.global_position+basis*Vector3(17400.,-7600.,-39300.))
	gate=ship.global_position+basis*Vector3(890.,285.,-3980.)
	beacon=Beacon.new()
	add_child(beacon)
	beacon.global_position=gate
	beacon.look_at(gate+ship.global_position.direction_to(gate))
	phase=Phase.APPROACH
	elapsed=0.
	speed=520.
	momentum=-basis.z*speed
	throttle=.8
	charge=0.
	stick=Vector2.ZERO
	bank=0.
	flash=1.
	sfx.play("thud",-5.,.72)
	_measure()

func _capture() -> void:
	phase=Phase.DESCENT
	elapsed=0.
	final_from=ship.global_transform
	entry_speed=speed
	entry_time=clampf(2.*distance/(1280.+speed),.12,3.25)
	chase.make_current()
	sfx.play("select",-4.,.84)

func _descent(dt:float) -> void:
	var t:=clampf(elapsed/5.4,0.,1.)
	# Rendezvous at the centre of the aperture, then bank planetward.
	var encounter:=final_from.origin.direction_to(gate)
	var transit:=maxf(0.,2.*distance/entry_time-entry_speed)
	if elapsed<=entry_time:
		var u:=elapsed/entry_time
		speed=lerpf(entry_speed,transit,u)
		ship.global_position=final_from.origin+encounter*(entry_speed+speed)*elapsed*.5
		if distance>1.:
			ship.global_basis=final_from.basis.slerp(Basis.looking_at(encounter,final_from.basis.y),smoothstep(0.,.65,u))
	else:
		var beyond:=elapsed-entry_time
		var aim:=ship.global_position.direction_to(body.global_position+Vector3(-7000,8800,0))
		var b:=Basis.looking_at(aim,Vector3.UP).rotated(aim,-.38*sin(PI*t))
		ship.global_basis=ship.global_basis.slerp(b,1.-exp(-dt*1.16))
		speed=lerpf(speed,3240.,1.-exp(-dt*.52))
		ship.global_position-=ship.global_basis.z*minf(dt,beyond)*speed
	throttle=.81
	var offset:=Vector3(83.-108.*t,21.+12.*t,93.+80.*t)
	chase.global_position=ship.global_position+ship.global_basis*offset
	chase.look_at(ship.global_position+ship.global_basis*Vector3(0,2,21),ship.global_basis.y)
	chase.fov=49.-7.*sin(t*PI)
	if t>=1. and not waiting:
		phase=Phase.TRANSFER
		_land.call_deferred()

func _land() -> void:
	var tree:=get_tree()
	var saved:=tree.root.get_node_or_null(Visit.SLOT)
	if target==3 and saved:
		saved.resume_chapter()
		return
	tree.root.set_meta(&"relay_ship",vessel.ship_index)
	if target==3:tree.root.set_meta("relay_arrival",true)
	else:tree.root.set_meta("planet_entry",target)
	if ch:
		var visit:=Visit.new()
		visit.name=Visit.SLOT
		tree.root.add_child(visit)
		var game:Node=ch.game
		ch.stow_flight()
		if visit.depart(game,scene)!=OK:
			game._resume()
			game.chapter.return_from_trip()
	elif tree.change_scene_to_packed(scene)!=OK:
		phase=Phase.APPROACH
		error=true

func tick(dt:float, motion:Vector2) -> void:
	if phase==Phase.TRANSFER:return
	dt=minf(.08,dt)
	clock+=dt
	elapsed+=dt
	flash=move_toward(flash,0.,dt*1.62)
	strike=maxf(0.,strike-dt)
	if beacon:beacon.signal_inbound(clock)
	if phase in [Phase.CLEARANCE,Phase.APPROACH]:
		if phase==Phase.APPROACH and land_button:_request_approach()
		if approach_requested:_guide(dt)
		else:_fly(dt,motion)
		_measure()
		if (jump_ok or capture_ok) and not last_ready:sfx.play("blip",-8.,1.37)
		last_ready=jump_ok or capture_ok
		if phase==Phase.CLEARANCE:
			var hold:=jump_ok and _pressed(KEY_SPACE)
			if hold and charge==0.:sfx.play("ignite",-5.,.81)
			charge=move_toward(charge,1. if hold else 0.,dt/CHARGE if hold else dt*2.)
			if charge>=1.:_boost()
		elif approach_requested and capture_ok and not waiting and not error:
			approach_requested=false
			_capture()
	elif phase==Phase.BURN:
		speed+=dt*2220.
		ship.global_position-=ship.global_basis.z*speed*dt
		if elapsed>=2.68:_breakout()
	elif phase==Phase.DESCENT:_descent(dt)
	view_button=false
	land_button=false
	var burn:=elapsed if phase==Phase.BURN else .0
	cam.fov=74.+charge*3.+21.*(smoothstep(.0,1.8,burn)+flash)
	wake.visible=cam.current and (burn>0. or charge>0. or flash>0.)
	if wake.visible:
		wake.material_override.set_shader_parameter("charge",charge)
		wake.material_override.set_shader_parameter("elapsed",burn if flash==0. else 2.68+elapsed)
		wake.material_override.set_shader_parameter("veil",flash*flash if flash>0. else 1.)
	Spill.apply(dash,canopy_bounce,charge,burn,flash,.0)
	sfx.drive(throttle,phase==Phase.BURN)
	vessel.base_throttle=throttle
	var dd:=vessel.pit.data
	var attitude:=ship.global_basis.get_euler()
	dd.bank=attitude.z
	dd.pitch=attitude.x
	dd.bearing=fposmod(rad_to_deg(atan2(-ship.global_basis.z.x,ship.global_basis.z.z)),360.)
	dd.hull=ch.hull.integrity*.01 if ch else 1.
	dd.repair=ch.hull.service if ch else 0.
	dd.destination=Plan.WORLDS[target]
	dd.speed=speed
	dd.throttle=throttle
	dd.jump_charge=charge
	dd.dist=distance if phase==Phase.APPROACH else .0
	if phase<=Phase.BURN:dd.vector_error=miss
	else:dd.erase("vector_error")
	dd.power=[.4+throttle*.55,.55,.15,.3+.7*charge]
	dd.outbound=phase in [Phase.CLEARANCE,Phase.BURN]
	dd.nav_target=Plan.WORLDS[target]+"   /   "+Plan.PORTS[target].to_upper()
	dd.dock_msg=["VECTOR LOCK" if jump_ok else "ALIGN NOSE","JUMP DRIVE","AUTO DOCK" if approach_requested else "ENTRY FIX","GUIDANCE","LANDING"][phase]
	var local:=ship.global_basis.inverse()*route
	dd.align=Vector2(local.x,-local.y)*4.
	var symbol:=Vector3(local.x,local.y,-local.z)*(.8 if phase<Phase.APPROACH else clampf(distance/5100.,.12,.92))
	dd.blips3d=[[symbol,Ui.ACC,Plan.WORLDS[target]]]
	if ch and phase==Phase.CLEARANCE:
		var rel:=ship.to_local(ch.relay_pos)
		dd.blips3d.append([Vector3(rel.x,rel.y,-rel.z)/8000.,Ui.DATA,"RELAY"])
	dd.wing_fold=0. if vessel.fixed_hull else vessel.sweep_travel
	vessel.pit.tick(dt,stick*30.,bank*30.,throttle)
	vessel.pit.projections.update_display(dd,clock,dt,cam.current and phase in [Phase.CLEARANCE,Phase.APPROACH])
	guidance.queue_redraw()
