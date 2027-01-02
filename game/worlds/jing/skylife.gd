extends Node3D
## Birds follow atlas-space paths, kites follow their holders. All transforms
## are reconstructed relative to the current floating origin each frame.
const Atlas = preload("atlas.gd")
const Heights = preload("taixu_heights.gd")
const Peaks = preload("peak_sites.gd")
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
	_models.photo=true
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
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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

func _orbit(i: int, at: Vector2, h: float, city: bool, fade: float) -> void:
	# Use the derivative of each winding path, including its climb. Keep
	# the spacing in metres in the flock's moving frame, even mid-turn.
	var palace:bool=city and at==_world.atlas.sites[Atlas.CITIES[0]].pos
	var speed:=.125
	var offset:=Vector2(-12.,482.)
	var radius:=Vector2(101.,72.)
	var start:=-.33
	var altitude:=46.
	var size:=1.95
	var frequency:=5.51
	var rank:=0.
	var arm:=0.
	var beat:=i*1.517
	if i in [1,2]:
		offset=Vector2(-31.,117.)
		radius=Vector2(286.,254.)
		speed=.061
		start=1.87+i*.153
		altitude=157. if i==1 else 139.
		size=6.3 if i==1 else 3.92
		frequency=1.43+i*.17
	elif i==3:
		# Pass east of the upper pagoda and its hanging roots.
		offset=Vector2(128. if palace else 82.,139.)
		radius=Vector2(131.,94.)
		altitude=89.
		size=2.24
		frequency=4.8
		start=.46
	elif i>=4:
		var near_gate:=i<9
		var j:=i-4 if near_gate else i-9
		rank=ceili(j*.5)
		arm=rank*(-1. if j%2 else 1.)
		offset=Vector2(0.,487. if near_gate else 668.)
		radius=Vector2(99.,58. if near_gate else 74.)
		speed=-.137
		start=.33 if near_gate else -.12
		altitude=39. if near_gate else 32.
		if palace and near_gate:
			# Clear the seven-storey pagoda on the northern leg. Dip in
			# front of the hanging walks, well south of the eaves.
			offset=Vector2(Heights.DECK.x,Heights.DECK.z+42.)
			radius=Vector2(117,71)
			speed=.118
			start=3.31
			altitude=Heights.DECK.y+35.
		size=.846+.053*sin(i*7.1)
		frequency=9.63+.13*j
		beat+=.513*rank
	if not city:
		offset*=.021
		radius*=.74
		speed*=1.22
		altitude*=.83
		if i in [1,2]:offset.x+=103.
		elif i==3:offset.x-=85.
	var a:=start+speed*_time
	var rise:=.41*_time+.32*beat
	var sway:=sin(rise)*1.06
	var along:=Vector2(cos(a),-sin(a))*radius*speed
	var fore:=along.normalized()
	var right:=Vector2(-fore.y,fore.x)
	var point:=offset+Vector2(sin(a),cos(a))*radius
	var trail:=fore*(-rank*4.92+.46*sway)+right*(arm*4.61+.49*cos(rise))
	var target:=at+point+trail
	var climb:=1.15*cos(rise)*.41
	var height:=h+altitude+sway*1.15+arm*.62
	if palace and i>=4 and i<9:
		height-=17.*cos(a)
		climb+=17.*speed*sin(a)
	elif i<4:
		height+=4.8*sin(1.81*a)
		climb+=4.8*1.81*speed*cos(1.81*a)
	# Look ahead when the flight leaves the level city pad.
	if not city or point.y>563. or point.y< -92.:
		height=maxf(height,23.+maxf(_world.atlas.sample(target).x,_world.atlas.sample(target+fore*19.).x))
	var turn:=-radius.x*radius.y*speed*speed*speed/maxf(1.,along.length_squared())
	var velocity:=along+Vector2(-trail.y,trail.x)*turn
	var roll:=-atan(velocity.length()*turn/9.81)+.049*sin(rise*1.82)
	var direction:=Vector3(velocity.x,climb,velocity.y).normalized()
	_pose(i,target,height,direction,clampf(roll,-.61,.61),size*fade,_time*frequency+beat+.21*sin(rise))

func _overflight(point:Vector2, forward:Vector2, height:float)->Vector2:
	# Cross below the elevated palace. Rise before the sword or a sect's
	# peaks, allowing for the trailing end of a seven-bird formation.
	# Return height and its analytic slope along the ground track.
	var city:=0
	if point.x<Atlas.CITIES[2].x*Atlas.GRID*.5:city=2
	elif point.x>Atlas.CITIES[1].x*Atlas.GRID*.5:city=1
	var site:Dictionary=_world.atlas.sites[Atlas.CITIES[city]]
	var center:Vector3=Peaks.THRONES[city]
	var local:Vector2=point-site.pos
	var relative:=local-Vector2(center.x,center.z)
	var clearance:=center.y+115.
	var plateau:=212.
	var climb:=684.
	if city==2 and local.distance_squared_to(Vector2(714.,278.))<614.*614.:
		# The corridor begins clear of the peak envelope to the north-west.
		relative=local-Vector2(714.,278.)
		clearance=257.
		plateau=164.
		climb=450.
	var d:=relative.length()
	if d>=plateau+climb:return Vector2(height,0.)
	var safe:float=_world.atlas.site_y(site)+clearance
	var rise:=maxf(.0,safe-height)
	var x:=clampf((d-plateau)/climb,.0,1.)
	var slope:=-6.*x*(1.-x)*relative.normalized().dot(forward)/climb
	return Vector2(height+rise*(1.-x*x*(3.-2.*x)),rise*slope)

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
	var size := 6.6 if i==12 else (2.42 if i==13 else .872)
	var altitude := 119. if i==12 else (83. if i==13 else 72.)
	var rate := 1.41 if i==12 else (4.97 if i==13 else 9.47)
	var lift:=.47*_time+i
	var path:=_overflight(at,drift,ground+altitude)
	var pitch:=path.y+.94*cos(lift)/speed
	_pose(i,at,path.x+sin(lift)*2.,Vector3(drift.x,pitch,drift.y).normalized(),.08*sin(lift),size*fade,_time*rate+i)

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
	var path:=_overflight(lead,forward,height)
	var speed:=11.7+1.13*lane
	for j in SKEIN:
		var depth := ceili(j*.5)
		var arm := depth*(1. if j%2==0 else -1.)
		var t := _time*.67+1.9*lane-depth*.7
		var point := lead-forward*(depth*6.9+1.5*cos(t+j))+side*(arm*6.6+1.1*sin(t))
		var y := path.x+1.43*sin(t+j*.23)+arm*.81
		var phase := _time*(9.21+.087*j)-depth*.91+2.7*j
		var drift:=forward*(speed+1.005*sin(t+j))+side*(.737*cos(t))
		var pitch:=speed*path.y+.9581*cos(t+j*.23)
		var tangent:=Vector3(drift.x,pitch,drift.y).normalized()
		_pose(first+j,point,y,tangent,.071*sin(t),weight*(.86+.054*cos(j)),phase)

func _pose(i: int,at: Vector2,h: float,dir: Vector3,roll: float,size: float,phase: float) -> void:
	var pos: Vector2 = at-_world.offset
	var basis := Basis.looking_at(dir,Y)*Basis(Vector3.BACK,roll)
	# The phase is continuous while the stroke envelope falls away.
	# Individual beats and body heave slow independently during glides.
	var seed:=fposmod(.618*i+.392,1.)
	var thermal:=_time*(.76+.24*seed)+TAU*seed
	var effort:=.5+.39*cos(thermal)+.18*sin(thermal*1.73+seed)
	var power:=lerpf(.062,.982,smoothstep(.23,.69,effort))
	var ray:=i in [1,2,12]
	if ray:power=.5+.47*smoothstep(.08,.8,effort)
	var heave:=(.039 if ray else .064)*size*power*sin(phase-.57)
	var t:=Transform3D(basis.scaled(Vector3.ONE*maxf(.001,size)),Vector3(pos.x,h+heave,pos.y))
	_birds[i].set_instance_transform(_slots[i],t)
	_birds[i].set_instance_custom_data(_slots[i],Color(phase,power,seed,1.))
