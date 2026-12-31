extends Node3D
## Birds follow atlas-space paths, kites follow their holders. All transforms
## are reconstructed relative to the current floating origin each frame.
const Atlas = preload("atlas.gd")
const Y := Vector3.UP
const MIN_LINE := 6.
const MAX_LINE := 68.
const SPECIES := ["phoenix","ray","ray","phoenix","crane","crane","crane","crane","crane",
	"crane","crane","crane","ray","phoenix","crane","crane","crane"]
const SKEIN := 7
var flying := false
var line_length := 19.
var _world: Node3D
var _models := preload("skylife_models.gd").new()
var _birds: Array[MultiMesh] = []
var _slots := PackedInt32Array()
var _kites := []
var _held: MeshInstance3D
var _line: MeshInstance3D
var _handle: MeshInstance3D
var _time := 0.
var _heading := 0.
var _pitch := .5
var _deployed := 0.
var _lift := 0.
var _probe_time := 0.
var _last_walker := 0
var _launches := 0

func set_photo() -> void:
	_models._material.set_shader_parameter("photo",true)

func setup(world: Node3D) -> void:
	_world = world
	# Apply the tether after the hero has finished animating the right hand.
	process_priority = 12
	_held = _draw("swallow")
	_line = _draw("thread")
	_handle = _draw("reel")
	set_kite(false)
	for i in 5:
		var sail := _draw("dragon" if i in [1,3] else "swallow")
		sail.set_instance_shader_parameter("pattern_id",float((i+1)%3))
		_kites.append([sail,_draw("thread"),_draw("stake")])
	_flights()

func _flights() -> void:
	# Slots never move between individuals. In particular, a departing
	# migration cannot give its transform history to the next crane.
	var species := SPECIES.duplicate()
	if _world.photo:
		for i in 2*SKEIN: species.append("crane")
	var groups := {}
	var counts := {}
	for kind: String in species:
		if not groups.has(kind):
			var flock := MultiMesh.new()
			flock.transform_format = MultiMesh.TRANSFORM_3D
			flock.use_custom_data = true
			flock.mesh = _models.mesh(kind)
			flock.instance_count = species.count(kind)
			var draw := MultiMeshInstance3D.new()
			draw.name = kind + "_flight"
			draw.multimesh = flock
			# Poses are computed in render time, as is the kite tether.
			draw.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			draw.extra_cull_margin = 14.
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(draw)
			draw.set_instance_shader_parameter("flight_batch",true)
			groups[kind] = flock
			counts[kind] = 0
		_birds.append(groups[kind])
		_slots.append(counts[kind])
		_fold(_slots.size()-1)
		counts[kind] += 1

func _fold(i: int) -> void:
	_birds[i].set_instance_transform(_slots[i],Transform3D.IDENTITY)
	_birds[i].set_instance_custom_data(_slots[i],Color.TRANSPARENT)

func _draw(kind: String) -> MeshInstance3D:
	var draw := MeshInstance3D.new()
	draw.mesh = _models.mesh(kind)
	draw.name = kind
	draw.extra_cull_margin = 84. if kind=="thread" else 2.2
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.visible = false
	add_child(draw)
	return draw

func set_kite(enabled: bool) -> void:
	if enabled and not is_instance_valid(_world.walker): return
	if enabled and flying: return
	flying = enabled
	_handle.visible = enabled
	_line.visible = enabled
	_held.visible = enabled
	if enabled:
		# Each fresh launch takes the next kite off the rack.
		_held.mesh = _models.mesh("swallow" if _launches%2==0 else "dragon")
		_held.set_instance_shader_parameter("pattern_id",float((_launches >> 1)%3))
		_launches += 1
		_last_walker = _world.walker.get_instance_id()
		_heading = deg_to_rad(_world.walker.yaw)-.18
		_pitch = .43
		_deployed = 2.6
		_lift = 0.
		_probe_time = 0.
		_fly(0.)

func reel(amount: float) -> void:
	if flying:
		line_length = clampf(line_length + amount*3.,MIN_LINE,MAX_LINE)

func _hand() -> Vector3:
	var hero = _world.get("hero")
	if is_instance_valid(hero) and hero.has_method("hand"):
		return hero.hand()
	var actor: Node3D = _world.walker.actor
	return _world.walker.position + actor.global_basis * Vector3(.26,1.38,-.54)

func _paused() -> bool:
	if not _world or _world.arriving or _world.free_pointer or _world.overlay.show_map:
		return true
	return _world.has_method("paused_play") and _world.paused_play()

func _physics_process(delta: float) -> void:
	if not flying or _paused(): return
	_probe_time -= delta
	if _probe_time > 0.: return
	_probe_time = .09
	# Clear nearby rooflines by taking a steeper angle in the wind.
	var start := _hand()
	var space := get_world_3d().direct_space_state
	var probe := PhysicsRayQueryParameters3D.create(start,start+Y,1,[_world.walker.get_rid()])
	_lift = 0.
	for i in 4:
		var angle := .47+i*.228
		var dir := Vector3(0,sin(angle),-cos(angle)).rotated(Y,_heading)
		probe.to = start+dir*line_length
		if space.intersect_ray(probe).is_empty(): break
		_lift = (i+1)*.228

func _fly(delta: float) -> void:
	var grip := _hand()
	_handle.position = grip
	_handle.rotation = Vector3(-_deployed*2.8,deg_to_rad(_world.walker.yaw),.1)
	_handle.visible = _world.walker.first_person < .5
	var speed: float = _world.walker.velocity.length()
	var gust := sin(_time*.81)*.063+sin(_time*1.74)*.024
	# Keep the line to the right of the player's shoulder in chase view.
	var wind := deg_to_rad(_world.walker.yaw)-.18+.081*sin(_time*.63)
	_heading = lerp_angle(_heading,wind,1.-exp(-delta*2.14))
	_pitch = lerpf(_pitch,minf(1.42,.537+gust+_lift+.009*speed),1.-exp(-delta*3.34))
	_deployed = move_toward(_deployed,line_length,delta*12.5)
	var dir := Vector3(0,sin(_pitch),-cos(_pitch)).rotated(Y,_heading)
	var target := grip+dir*_deployed
	var scale_factor := smoothstep(1.2,5.,_deployed)
	if _launches%2 == 0: scale_factor *= lerpf(.72,1.,smoothstep(6.,12.,_deployed))
	_sail(_held,_line,grip,target,_heading,_time,scale_factor)

func _sail(draw: MeshInstance3D,line: MeshInstance3D,anchor: Vector3,tip: Vector3,yaw: float,t: float,size: float) -> void:
	var bank := .134*sin(t*2.52)+.083*cos(t*1.41)
	var basis := Basis(Y,yaw)*Basis(Vector3.RIGHT,.31+.12*cos(t*1.19))*Basis(Vector3.BACK,bank)
	draw.transform = Transform3D(basis.scaled(Vector3.ONE*size),tip)
	draw.set_instance_shader_parameter("phase",t)
	line.position = anchor
	line.set_instance_shader_parameter("strand",tip-anchor)
	line.set_instance_shader_parameter("phase",t)

func _process(delta: float) -> void:
	if _paused(): return
	_time += delta
	if flying:
		if _world.walker.get_instance_id() != _last_walker:
			set_kite(false)
		else:
			_fly(delta)
	var loc: Vector2 = _world.at()
	var atlas: Atlas = _world.atlas
	var site: Dictionary = atlas.sites[atlas.cell(loc)]
	var center: Vector2 = site.pos
	var city: bool = site.city >= 0
	var height := atlas.site_y(site)
	var distance := loc.distance_to(center)
	for i in _kites.size():
		var trio: Array = _kites[i]
		var anchor: Vector2
		if city:
			anchor = [Vector2(-8,492),Vector2(8,496),Vector2(111,191),Vector2(-7,58),Vector2(8,589)][i]
		else:
			anchor = Vector2(-5 if i==0 else 5,44)
		var near := loc.distance_to(center+anchor) < 285. and (city or i<2)
		for draw in trio: draw.visible = near
		if not near: continue
		var local: Vector2 = center+anchor-_world.offset
		var base := Vector3(local.x,height,local.y)
		trio[2].position = base
		var t := _time+i*2.73
		var flight := Vector3((-3.4 if i%2==0 else 5.35)+sin(t*.72)*1.32,
				15.7+(i%2)*3.27+sin(t*.85)*1.16,-13.7+sin(t*1.22)*1.12)
		var kite_size := 1.22 if city else 1.
		if _world.photo: kite_size *= .65
		_sail(trio[0],trio[1],base+Y*1.22,base+flight,-.14+.24*sin(t*.57),t,kite_size)
	var range_limit := 918. if city else 496.
	for i in SPECIES.size():
		if i>=12:
			_migration(i,loc)
			continue
		if distance < range_limit:
			_orbit(i,center,height,city,1.-smoothstep(range_limit-115.,range_limit,distance))
		else:
			_fold(i)
	if _birds.size()>SPECIES.size():
		_distant(0,loc)
		_distant(1,loc)

func _orbit(i: int,at: Vector2,h: float,city: bool,fade: float) -> void:
	var a := _time*.118-.33
	var radius := Vector2(74,-17)
	var offset := Vector2(0,476)
	var size := 3.83
	var alt := 29.
	var frequency := 4.33
	var roll := .32*sin(_time*.41+.67)
	var reverse := false
	match i:
		1,2:
			offset = Vector2(-11,89)
			radius = Vector2(286.,243.)
			a = _time*.063+1.87+i*.121
			alt = 112.-i*11.
			size = 12. if i==1 else 5.41
			frequency = 1.87
		3:
			offset = Vector2(82,139)
			radius = Vector2(132.,81.)
			a = _time*.16+.46
			alt = 78.
			size = 5.
		_:
			if i>=4:
				# Two loose skeins, with lag between neighbours on the turn.
				reverse = true
				var j := i-4 if i<9 else i-9
				var rank := ceili(j*.5)
				var side := -1. if j%2 else 1.
				offset = Vector2(0,478 if i<9 else 643)
				a = -.133*_time+(.26 if i<9 else -.12)+.058*rank
				radius = Vector2(75.,-14.+rank*2.17*side)
				alt = (28.2 if i<9 else 12.65)+rank*side*.79
				frequency = 6.6+.08*j
				size = 1.63+.18*sin(i*7.1)
				roll *= .38
	if not city:
		offset *= .018
		radius *= .61 if i in [1,2] else .67
		alt += 7. if i>=9 else 0.
		if i in [1,2]:
			offset.x += 103.
		elif i==3:
			offset.x -= 85.
	if _world.photo and city:
		# Give flocks breathing room above the parapets and leave the
		# silhouette of the main gate visible from the south approach.
		alt += 14. if i==0 else (8. if i>=4 else 0.)
		size *= .61 if i==0 else .81
	var point := offset+Vector2(sin(a),cos(a))*radius
	var world := at+point
	var dir := Vector3(cos(a)*radius.x,.0,-sin(a)*radius.y).normalized()
	if reverse: dir = -dir
	var y := h+alt+sin(_time*.81+i*.077)*(1.19 if i>=4 else 2.91)
	if not city or point.y>570.:
		y = maxf(y,_world.atlas.sample(world).x+23.)
	_pose(i,world,y,dir,roll,size*fade,_time*frequency+i*1.34)

func _migration(i: int,loc: Vector2) -> void:
	# A repeating flight corridor keeps life in the mountains between towns.
	# Wrap behind the haze, while retaining a continuous absolute trajectory.
	var drift := Vector2(.68,.73).normalized()
	var offs := Vector2(82.,-124.) if i==12 else Vector2(-263.,73.)
	var speed := 13. if i==12 else 10.4
	if i>=14:
		offs = Vector2(133.,172.)+Vector2((i-14)*6.,5.*sin(i*4.))
	var at := offs+drift*speed*_time
	var delta := (at-loc+Vector2.ONE*475.).posmod(950.)-Vector2.ONE*475.
	var fade := 1.-smoothstep(350.,468.,delta.length())
	if fade<=.01:
		_fold(i)
		return
	at = loc+delta
	var ground := maxf(_world.atlas.sample(at).x,_world.atlas.sample(at+drift*18.).x)
	var size := 10. if i==12 else (3.72 if i==13 else 1.76)
	var altitude := 119. if i==12 else (83. if i==13 else 72.)
	var rate := 1.7 if i==12 else (4.32 if i==13 else 6.52)
	_pose(i,at,ground+altitude+sin(_time+i)*2.,Vector3(drift.x,0,drift.y),.23*sin(_time*.72),size*fade,_time*rate+i)

func _distant(lane: int,loc: Vector2) -> void:
	# Two V formations take different ground tracks above the river and
	# the high country. The whole group wraps only past its fade radius.
	var forward := Vector2(.87,.49).normalized() if lane==0 else Vector2(-.57,.82).normalized()
	var side := forward.orthogonal()
	var anchor := Vector2(-642.,-135.) if lane==0 else Vector2(912.,747.)
	anchor += forward*(_time*(11.7+1.13*lane))
	var offset := (anchor-loc+Vector2.ONE*1950.).posmod(3900.)-Vector2.ONE*1950.
	var weight := smoothstep(338.,474.,offset.length())*(1.-smoothstep(1590.,1900.,offset.length()))
	var first := SPECIES.size()+SKEIN*lane
	if weight<.007:
		for j in SKEIN: _fold(first+j)
		return
	var lead := loc+offset
	var height := 93.+lane*36.+maxf(_world.atlas.sample(lead).x,_world.atlas.sample(lead+forward*33.).x)
	for j in SKEIN:
		var depth := ceili(j*.5)
		var arm := depth*(1. if j%2==0 else -1.)
		var t := _time*.67+1.9*lane-depth*.7
		var point := lead-forward*(depth*6.9+1.5*cos(t+j))+side*(arm*6.6+1.1*sin(t))
		var y := height+1.43*sin(t+j*.23)+arm*.81
		var phase := _time*(5.18+.087*j)-depth*.91+2.7*j
		_pose(first+j,point,y,Vector3(forward.x,0.,forward.y),.166*sin(t),weight*(1.38+.09*cos(j)),phase)

func _pose(i: int,at: Vector2,h: float,dir: Vector3,roll: float,size: float,phase: float) -> void:
	var pos: Vector2 = at-_world.offset
	var basis := Basis.looking_at(dir,Y)*Basis(Vector3.BACK,roll)
	var t := Transform3D(basis.scaled(Vector3.ONE*maxf(.001,size)),Vector3(pos.x,h+.078*size*cos(phase),pos.y))
	_birds[i].set_instance_transform(_slots[i],t)
	_birds[i].set_instance_custom_data(_slots[i],Color(phase,0.,0.,1.))
