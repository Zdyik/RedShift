extends Node3D
## Rider positions use the same rebased coordinates as PlayerTP. The player
## capsule is disabled while mounted, so the three hulls use swept queries.
const Atlas = preload("atlas.gd")
const Bridge = preload("bridge.gd")
const Horse = preload("mounts_horse.gd")
const Ferry = preload("mounts_sampan.gd")
const Effects = preload("mounts_fx.gd")
const UP := Vector3.UP
const HORSE := 17.0
const BOAT := 12.0
const SWORD := 60.0
var mode := "foot"
var rider := Transform3D.IDENTITY
var speed := 0.0
var hint := ""
var camera := Camera3D.new()
var horse := Horse.new()
var effects := Effects.new()
var boat := MeshInstance3D.new()
var _spray: MeshInstance3D
var _spray_finish := ShaderMaterial.new()
var _boat_finish: ShaderMaterial
var _oar := MeshInstance3D.new()
var world: Node3D
var _heading := 0.0
var _view := 0.0
var _pitch := -0.22
var _bank := 0.0
var _climb := 0.0
var _drive := 0.0
var _age := 0.0
var _splash := 0.0
var _boom := 1.0
var _horse_body := CapsuleShape3D.new()
var _air := CapsuleShape3D.new()
var _person := CapsuleShape3D.new()
var _hull := BoxShape3D.new()
var _lens := SphereShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()

func setup(host: Node3D) -> void:
	world = host
	add_child(camera)
	camera.far = 5100.0
	camera.near = .07
	camera.fov = 65.0
	_horse_body.radius = .44
	_horse_body.height = 2.38
	_air.radius = .42
	_air.height = 2.08
	_person.radius = .33
	_person.height = 1.78
	_lens.radius = .21
	_hull.size = Vector3(2.32,2.61,7.97)
	add_child(horse)
	add_child(effects)
	var ferry := Ferry.new()
	boat.mesh = ferry.mesh()
	if world.photo: preload("paper_lights.gd").submit(boat,boat.mesh,[Transform3D.IDENTITY])
	_boat_finish = ferry.material
	world.ground.bind_bank(_boat_finish)
	world.daylight.period_changed.connect(_boat_light)
	_boat_light(world.daylight.period)
	_oar.mesh = ferry.paddle()
	_oar.position = ferry.PIVOT
	boat.add_child(_oar)
	const Jets = preload("breaking_water.gd")
	var sheet := Jets.new().build(Jets.HULL,_spray_finish)
	world.ground.bind_bank(_spray_finish)
	_spray = Jets.attach(boat,sheet,AABB(Vector3(-4.,-1.,-10.),Vector3(8.,3.,20.)))
	add_child(boat)
	effects.setup(world.sfx)
	reset()

func _boat_light(hour: int) -> void:
	_boat_finish.set_shader_parameter("lamplight",world.district.LAMP_LEVELS[hour])

func reset() -> void:
	if mode == "boat":
		world.ground.current.vessel(Vector4.ZERO)
	mode = "foot"
	hint = ""
	speed = 0.0
	_drive = 0.0
	_bank = 0.0
	_climb = 0.0
	_age = 0.0
	_boom = 1.0
	_splash = 0.0
	boat.hide()
	horse.hide()
	effects.reset()
	camera.current = false

func _ray(a: Vector3,b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a,b,1,[world.walker.get_rid()])
	q.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(q)

func _cast(shape: Shape3D,at: Vector3,motion: Vector3,turn := Basis.IDENTITY) -> float:
	_query.exclude = [world.walker.get_rid()]
	_query.collision_mask = 1
	_query.transform = Transform3D(turn,at)
	_query.shape = shape
	_query.motion = motion
	var space := get_world_3d().direct_space_state
	if motion.is_zero_approx():
		return 1.0 if space.intersect_shape(_query,1).is_empty() else 0.0
	return space.cast_motion(_query)[0]

func _floor(p: Vector3,above: float,below: float) -> Vector3:
	var hit := _ray(p+UP*above,p-UP*below)
	if hit.is_empty() or hit.normal.y < .69:
		return Vector3.INF
	return hit.position

func _landing(p: Vector3,reach: float) -> Vector3:
	var origin := _floor(p,.45,reach)
	if origin.is_finite() and _cast(_person,origin+UP*1.06,Vector3.ZERO) == 1.0:
		return origin
	for i in 16:
		var point := p+Vector3.RIGHT.rotated(UP,i*TAU/8)*(1.2 if i < 8 else 2.6)
		var floor_pos := _floor(point,.45,reach)
		if floor_pos.is_finite() and _cast(_person,floor_pos+UP*1.06,Vector3.ZERO) == 1.0:
			return floor_pos
	return Vector3.INF

func _bridge(p: Vector3) -> Vector3:
	var absolute: Vector2 = world.offset+Vector2(p.x,p.z)
	var site: Dictionary = world.atlas.sites[world.atlas.cell(absolute)]
	if site.city not in [0,1]:
		return Vector3.INF
	var local: Vector2 = site.pos+Vector2(0,Atlas.RIVER_Z)-world.offset
	return Vector3(local.x,4.0,local.y)

func _floatable(p: Vector3,angle: float) -> bool:
	var turn := Basis(UP,angle)
	# Water is at y=0, with an invisible wading plane at -.83. Check all
	# three sections plus a box around the hull, hood, and standing rider.
	for z in [-3.86,0.0,3.86]:
		var point: Vector3 = p+turn.z*z
		var abs_pos: Vector2 = world.offset+Vector2(point.x,point.z)
		if world.ground.height(abs_pos) > -.54:
			return false
	return _cast(_hull,p+UP*.86,Vector3.ZERO,turn) == 1.0

func _board(p: Vector3) -> Vector3:
	var bridge := _bridge(p)
	if bridge.is_finite() and absf(p.x-bridge.x)<12.0 and absf(p.z-bridge.z)<65.0:
		# Leave one broadside open under the middle arch, clear of the piers.
		var side := 1.0 if p.x>=bridge.x else -1.0
		var launch := Vector3(bridge.x+15.0*side,0,bridge.z)
		_heading = PI*.5*side
		if _floatable(launch,_heading):
			return launch
	if p.y > 5.0:
		return Vector3.INF
	var base := Vector3(p.x,0,p.z)
	if _floatable(base,_heading):
		return base
	for r in [2.5,5.0,8.0,12.0]:
		for i in 12:
			var angle := _heading+i*TAU/12.0
			var point: Vector3 = base+Vector3.FORWARD.rotated(UP,angle)*r
			if _floatable(point,angle):
				_heading = angle
				return point
	return Vector3.INF

func _ashore(p: Vector3) -> Vector3:
	var bridge := _bridge(p)
	if bridge.is_finite() and absf(p.x-bridge.x) <= 24.0 and absf(p.z-bridge.z) <= 60.0:
		var z := clampf(p.z-bridge.z,-60.0,60.0)
		return _landing(bridge+Vector3(0,Bridge.rise(z),z),1.0)
	for r in [3.,5.,8.,12.]:
		for i in 12:
			var q: Vector3 = p+Vector3.RIGHT.rotated(UP,_heading+i*TAU/12.0)*r
			var y: float = world.ground.height(world.offset+Vector2(q.x,q.z))
			if y < .14 or y > 2.5: continue
			var safe := _landing(q+UP*(y+.2),1.0)
			if safe.is_finite() and safe.y > 0.0: return safe
	# In open water the same wading floor as PlayerTP is always available.
	return _landing(p,2.0)

func _unmount() -> String:
	var p: PlayerTP = world.walker
	var safe := _ashore(p.position) if mode == "boat" else _landing(p.position,1500.0)
	if not safe.is_finite():
		return "此处无法落脚，请移至平坦处"
	var feedback := "收剑落地" if mode == "sword" else ("离舟登岸" if mode == "boat" else "翻身下马")
	if safe.y < -.05: feedback = "涉水而行"
	p.position = safe + UP*.12
	p.velocity = Vector3.ZERO
	p.face(rad_to_deg(_heading))
	p.pitch = -7.0
	p._reset_after_warp()
	reset()
	if not world.overhead: p.cam.current = true
	return feedback

func toggle(which: String) -> String:
	if which not in ["foot","horse","boat","sword"]: return ""
	if which == mode or which == "foot":
		return _unmount() if mode != "foot" else ""
	if mode != "foot":
		var result := _unmount()
		if mode != "foot": return result
	var p: PlayerTP = world.walker
	_heading = deg_to_rad(p.yaw)
	var start := p.position
	match which:
		"horse":
			start = _floor(start,.33,1.4)
			if not start.is_finite() or start.y < -.36 or not _horse_clear(start,_heading):
				return "请在平坦开阔的陆地唤马"
			horse.show()
			hint = "H 下马    Shift 策马    Ctrl 缓行"
		"boat":
			start = _board(start)
			if not start.is_finite():
				return "请靠近开阔水面，或在石桥上唤舟"
			boat.show()
			hint = "B 离舟    A D 掌舵    Shift 疾行"
		"sword":
			var lift := UP*1.85
			var fraction := _cast(_air,start+UP*1.12,lift)
			if fraction < .41: return "头顶有遮挡，请移至开阔处"
			start += lift*(fraction-.025)
			if _cast(_air,start+UP*1.12,Vector3.ZERO) < 1.0:
				return "此处不宜御剑"
			hint = "R 收剑    空格 升    Ctrl 降    Shift 加速"
	_view = _heading
	_pitch = -.32 if which == "boat" else -.19
	mode = which
	p.position = start
	p.velocity = Vector3.ZERO
	p.yaw = rad_to_deg(_heading)
	world.take_mouse()
	display(0.0)
	return {"horse":"踏雪应召而来","boat":"登上乌篷船","sword":"御剑凌风"}[mode]

func _horse_clear(p: Vector3,yaw: float) -> bool:
	var turn := Basis(UP,yaw)
	for z in [-.86,0.0,.76]:
		var q: Vector3 = p+turn.z*z
		var land := _floor(q,1.03,1.43)
		if not land.is_finite() or absf(land.y-p.y) > .91: return false
		if _cast(_horse_body,land+UP*1.54,Vector3.ZERO) < 1.0: return false
	return true

func _ride(dt: float,steer: float,throttle: float,fast: bool) -> void:
	var p: PlayerTP = world.walker
	var max_speed := HORSE if fast else (2.6 if Input.is_action_pressed("down") else 7.8)
	var target := throttle*(max_speed if throttle>0.0 else 2.8)
	_drive = move_toward(_drive,target,(12.0 if absf(target)>absf(_drive) else 22.0)*dt)
	var angle := _heading-steer*dt*lerpf(2.35,1.25,absf(_drive)/HORSE)
	if throttle>0 and absf(steer)<.01:
		angle = rotate_toward(angle,_view,dt*2.9)
	if _horse_clear(p.position,angle):
		_view += angle-_heading if absf(steer)>.01 else 0.0
		_heading = angle
	var forward := Vector3.FORWARD.rotated(UP,_heading)
	var step := forward*_drive*dt
	var land := _floor(p.position+step,.46,.96)
	var valid := land.is_finite() and land.y > -.54 and absf(land.y-p.position.y) < .46
	if valid and _horse_clear(land,_heading):
		var delta_pos := land-p.position
		if _cast(_horse_body,p.position+UP*1.54,delta_pos) == 1.0:
			p.position = land
		else: _drive = 0.0
	else: _drive = 0.0
	var fore := _floor(p.position+forward*.76,1.02,1.2)
	var aft := _floor(p.position-forward*.76,1.02,1.2)
	if fore.is_finite() and aft.is_finite():
		_climb = lerpf(_climb,atan2(fore.y-aft.y,1.52),1.0-exp(-14.0*dt))
	_bank = lerpf(_bank,-steer*absf(_drive)*.005,1.0-exp(-5.0*dt))

func _sail(dt: float,steer: float,throttle: float,fast: bool) -> void:
	var p: PlayerTP = world.walker
	var target := throttle*((BOAT if fast else 6.6) if throttle>0.0 else 3.6)
	_drive = move_toward(_drive,target,(4.8 if absf(target)>absf(_drive) else 7.0)*dt)
	var turn := -steer*dt*(1.12-.29*absf(_drive)/BOAT)
	if _floatable(p.position,_heading+turn):
		_heading += turn
		_view += turn
	var step := Vector3.FORWARD.rotated(UP,_heading)*_drive*dt
	if _floatable(p.position+step,_heading) and _cast(_hull,p.position+UP*.86,step,Basis(UP,_heading))==1.0:
		p.position += step
	else: _drive = 0.0
	_bank = lerpf(_bank,steer*_drive*.006,1.0-exp(-3.7*dt))
	var at: Vector2 = world.at()
	world.ground.centre_water(at)
	var heading := Vector2(-sin(_heading),-cos(_heading))
	world.ground.current.sail(dt,at,heading,_drive,_age+dt,_bank)
	_splash += dt*absf(_drive)
	if _splash>4.5:
		_splash -= 4.5
		effects.splash(absf(_drive)/BOAT)

func _fly(dt: float,move: Vector2,fast: bool) -> void:
	var p: PlayerTP = world.walker
	var boost := fast
	var max_speed := SWORD if boost else 26.0
	var lift := Input.get_axis("down","jump")
	var thrust := Vector3(move.x,0,move.y).rotated(UP,_view)*max_speed
	thrust.y = lift*(26.0 if boost else 14.0)
	var v := p.velocity.lerp(thrust,1.0-exp(-dt*6.3))
	var center := p.position+UP*1.12
	var rise := clampf(v.y*dt,.48-p.position.y,1100.0-p.position.y)
	var up_step := UP*rise
	var fraction := _cast(_air,center,up_step)
	if fraction<1.0:
		up_step *= maxf(0.0,fraction-.022)
	var across := Vector3(v.x,0,v.z)*dt
	var room := _cast(_air,center+up_step,across)
	if room<1.0:
		across *= maxf(0.0,room-.024)
	p.position += across+up_step
	var direction := _heading
	if move.length_squared() > .02:
		direction = _view+atan2(-move.x,-move.y)
	var angle := angle_difference(_heading,direction)
	_heading = rotate_toward(_heading,direction,dt*4.1)
	_bank = lerpf(_bank,clampf(angle*.52,-.33,.33),1.0-exp(-dt*5.2))
	_climb = lerpf(_climb,clampf(up_step.y/dt*.016,-.29,.29),1.0-exp(-dt*5.5))

func tick(dt: float) -> void:
	if mode == "foot" or dt <= 0: return
	var p: PlayerTP = world.walker
	var before := p.position
	var mouse: Vector2 = world.take_mouse()
	_view -= mouse.x*.0021
	_pitch = clampf(_pitch-mouse.y*.00182,-1.16,.44)
	var input := Input.get_vector("l","r","f","b")
	var fast := Input.is_action_pressed("sprint")
	match mode:
		"horse": _ride(dt,input.x,-input.y,fast)
		"boat": _sail(dt,input.x,-input.y,fast)
		"sword": _fly(dt,input,fast)
	p.velocity = (p.position-before)/dt
	p.yaw = wrapf(rad_to_deg(_heading),-180.0,180.0)
	speed = p.velocity.length()
	_age += dt

func display(dt: float) -> void:
	if mode == "foot": return
	if world.paused_play(): dt = 0.0
	var feet: Vector3 = world.walker.position
	var turn := Basis(UP,_heading)*Basis(Vector3.RIGHT,_climb)*Basis(Vector3.BACK,_bank)
	var focus := feet+UP*1.37
	var distance := 6.8
	var fov := 65.0
	match mode:
		"horse":
			horse.transform = Transform3D(turn,feet)
			rider = horse.transform*horse.pose(dt,_drive,_age,effects)
			focus.y += .64
			fov += .41*speed
		"boat":
			var boat_pose := Transform3D(turn*Ferry.sway(_age),feet+UP*Ferry.heave(_age))
			boat.transform = boat_pose.rotated_local(UP,PI)
			rider = boat_pose.translated_local(Vector3(.146,.275,-1.93))
			_oar.rotation = world.ground.current.oar_rotation(_age,_drive)
			var wake_speed := 0. if world.overhead else _drive
			_spray.visible = absf(wake_speed)>1.
			if _spray.visible:
				var flow: Vector2 = world.ground.current.waves.flow
				var local_flow: Vector3 = boat.basis.transposed()*Vector3(flow.x,0.,flow.y)
				_spray_finish.set_shader_parameter("sweep",Vector4(_drive,_age,local_flow.x,local_flow.z))
			distance = 10.8
			focus.y += .25
			var bow := -turn.z*wake_speed
			var p: Vector2 = world.at()
			world.ground.current.vessel(Vector4(p.x,p.y,bow.x,bow.z))
		"sword":
			rider = Transform3D(turn,feet+UP*(.08+.075*sin(_age*3.1)))
			effects.flight(rider,speed,_age,dt)
			distance = 6.0+speed*.038
			fov = 66.0+speed*.24
	if world.overhead: return
	camera.current = true
	var arm := Basis(UP,_view)*Basis(Vector3.RIGHT,_pitch)*Vector3.BACK*distance
	var free := _cast(_lens,focus,arm)
	_boom = minf(free,move_toward(_boom,1.0,dt*2.3))
	camera.position = focus+arm*maxf(.018,_boom-.012)
	camera.look_at(focus)
	camera.fov = lerpf(camera.fov,fov,1.0-exp(-dt*6.0))
