extends Node3D
## Independent destination. This scene can be loaded directly or with
## change_scene_to_file. It never constructs a station or advances a chapter.
const Plan = preload("res://scripts/vesper/plan.gd")
const RADIUS := 7
const TOTAL := (2 * RADIUS + 1) * (2 * RADIUS + 1)
var street := preload("res://scripts/vesper/streetscape.gd").new()
var port:=preload("res://scripts/surface_port.gd").new(preload("boarding.gd"))
var weather := preload("res://scripts/vesper/weather.gd").new()
var transit := preload("res://scripts/vesper/transit.gd").new()
var contacts:=preload("res://scripts/vesper/road_contacts.gd").new()
var injury:=preload("res://scripts/vesper/pedestrian_hit.gd").new()
var air_traffic := preload("res://scripts/vesper/air_traffic.gd").new()
var crowd := preload("res://scripts/vesper/crowd.gd").new()
var player: PlayerTP
var overlook := Camera3D.new()
var _survey_floor:=85.
var _survey_layers := overlook.cull_mask
var hud := preload("res://scripts/vesper/atlas.gd").new()
var visits := preload("res://scripts/vesper/visits.gd").new()
var sfx := Sfx.new()
var origin := Vector2i.ZERO
var center := Vector2i.ZERO
var blocks := {}
var jobs: Array[Vector2i] = []
var loading := true
var mouse := Vector2.ZERO
var job_count := 0
var capture := false
var sensitivity := 1.
var invert_y := false
var review_quality := -1
var fixtures := preload("res://scripts/task_lighting.gd").new()
var lamp_return := preload("res://scripts/vesper/lamp_return.gd").new()
const Lobby = preload("res://scripts/vesper/lobby.gd")
const Interior = preload("res://scripts/vesper/interior.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
var quality := 2
const SurfaceWater = preload("res://scripts/vesper/surface_water.gd")
var water := SurfaceWater.new()
var shelter_bounds := PackedVector4Array()
var footprints := PackedVector4Array()
var foot_phase := 0.
var next_foot := 0

func _ready() -> void:
	# Rebase after the character has moved, before the next physics tick.
	process_physics_priority = 1
	capture = DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("review")
	var keys := {"f":[KEY_W,KEY_UP],"b":[KEY_S,KEY_DOWN],"l":[KEY_A,KEY_LEFT],
		"r":[KEY_D,KEY_RIGHT],"sprint":[KEY_SHIFT],"down":[KEY_CTRL],"jump":[KEY_SPACE]}
	for action in keys:
		if InputMap.has_action(action): continue
		InputMap.add_action(action)
		for key in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)
	var config := ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		for bus in sfx.levels:
			sfx.levels[bus] = clampf(config.get_value("audio",bus,sfx.levels[bus]),0.,1.)
		sensitivity = config.get_value("s","sens",1.)
		invert_y = config.get_value("s","invert",false)
		quality = config.get_value("s","quality",2)
		var volume: float = config.get_value("s","volume",.8)
		AudioServer.set_bus_mute(0,volume <= 0.)
		AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,.001)))
	if review_quality >= 0: quality = review_quality
	add_child(sfx)
	if capture: sfx.scene("vesper","","street","wind")
	weather.quality = quality
	weather.frontages = street.sign_map
	weather.bind_rain_receiver(street.deck,street.squares.concourse.gardens)
	street.quality = quality
	footprints.resize(SurfaceWater.PRINTS)
	street.deck.set_shader_parameter("rain_detail",quality)
	add_child(weather)
	water.setup(self,quality,weather.weather_cycle.forecast.runoff)
	if weather.rebound:
		for texture_name in ["road_level","paver_level","binder","cast_rough","alloy"]:
			weather.rebound.set_shader_parameter(texture_name,street.deck.get_shader_parameter(texture_name))
	add_child(transit)
	transit.physics_driven=true
	add_child(contacts)
	air_traffic.name = "VesperAirTraffic"
	air_traffic.quality = quality
	air_traffic.sound = capture
	add_child(air_traffic)
	# An analytic plane avoids precision loss when a capsule sweeps across
	# a multi-kilometre box. The perimeter walls still bound the city.
	var ground := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = WorldBoundaryShape3D.new()
	ground.add_child(collider)
	add_child(ground)
	player = PlayerTP.make(self, {"top":Color("904329"),"pants":Color("202631"),"coat":true})
	player.minimum_y = -4.
	player.fov0 = 68.
	player.cam_dist = 3.35
	player.cam.far = 1500.
	add_child(player)
	injury.attach(player)
	overlook.far = player.cam.far
	overlook.near = 1.
	overlook.fov = 64.
	add_child(overlook)
	add_child(crowd)
	crowd.player = player
	crowd.populate()
	if quality > 0:
		# Apply the lens response to the scene, leaving maps and text untouched.
		var optics := CanvasLayer.new()
		optics.layer = 0
		add_child(optics)
		var glass := ColorRect.new()
		glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var lens := ShaderMaterial.new()
		lens.shader = preload("res://shaders/vesper/lens.gdshader")
		glass.material = lens
		optics.add_child(glass)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	layer.add_child(visits)
	hud.map_changed.connect(_map_changed)
	arrive(Plan.STOPS[0])
	add_child(port)

func _map_changed(open: bool) -> void:
	player.control = not open and not hud.aerial
	mouse = Vector2.ZERO
	if capture: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if capture: sfx.play("tablet" if open else "select",-9.)

func _aerial(on: bool) -> void:
	hud.aerial = on
	hud.queue_redraw()
	player.control = not on and not hud.open
	mouse = Vector2.ZERO
	if not on:
		player.cam.current = true
		return
	# Look down from the nearest intersection, clear of the tall buildings.
	var p := player.position
	overlook.position = Vector3(snappedf(p.x,Plan.BLOCK),218.,snappedf(p.z,Plan.BLOCK))
	overlook.rotation_degrees = Vector3(-48.,player.yaw-24.,0.)
	_survey_floor=85.
	# Beside a transfer, look along the road canyon. Keep the vertical
	# zoom column over an open pavement and clear of both rail lines.
	var block:=Plan.cell_at(p,origin)
	for i in range(-1,2):
		for j in range(-1,2):
			var hub:=block+Vector2i(i,j)
			if not Plan.exchange(hub):continue
			var base:=Plan.offset(hub-origin)
			var local:=p-base
			if not Rect2(-36.,-36.,228.,228.).has_point(Vector2(local.x,local.z)):continue
			_survey_floor=66.
			overlook.look_at_from_position(base+Vector3(-7.,81.,161.),base+Vector3(52.,49.,52.))
	overlook.current = true

# Initial landing and isolated test fixtures only. Districts share this world.
func arrive(stop: Vector2i) -> void:
	contacts.clear()
	crowd.reset()
	injury.reset()
	visits.reset(self)
	if hud.aerial: _aerial(false)
	loading = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.cam.clear_current(false)
	for node in blocks.values(): node.queue_free()
	blocks.clear()
	origin = stop
	street.sign_center = Vector2i.MAX
	footprints.fill(Vector4.ZERO)
	water.clear()
	foot_phase=0.
	next_foot=0
	street.deck.set_shader_parameter("steps",footprints)
	street.deck.set_shader_parameter("has_steps",false)
	street.deck.set_shader_parameter("origin_m",Vector2(origin)*Plan.BLOCK)
	var market := stop == Plan.STOPS[0]
	player.position = Plan.spawn_at(stop)
	player.velocity = Vector3.DOWN * .5
	player.pitch = 8. if market else 12.
	player.face(9. if market else -40.)
	player._reset_after_warp()
	weather.last = Vector2i.MAX
	_schedule(stop)
	job_count = jobs.size()
	hud.level = 0.
	hud.district = Plan.district(stop)
	hud.queue_redraw()
	mouse = Vector2.ZERO

func take_mouse() -> Vector2:
	var delta := mouse
	mouse = Vector2.ZERO
	return delta

func _input(event: InputEvent) -> void:
	if loading: return
	if visits.handle(self,event): return
	if hud.handle(event): return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var movement: Vector2 = event.relative * Vector2(sensitivity,-sensitivity if invert_y else sensitivity)
		if hud.aerial:
			var turn := overlook.rotation_degrees
			turn.x = clampf(turn.x - movement.y*.1,-85.,6.)
			turn.y -= movement.x*.12
			overlook.rotation_degrees = turn
		else:
			mouse += movement
	if hud.aerial and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: overlook.position.y = maxf(_survey_floor,overlook.position.y-15.)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: overlook.position.y = minf(440.,overlook.position.y+15.)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_B: _aerial(not hud.aerial)
			KEY_V:
				if hud.aerial: _aerial(false)
				else: player.first_person = 1. - player.first_person

func _schedule(c: Vector2i) -> void:
	center = c
	street.discard_pending()
	jobs.clear()
	for cell: Vector2i in blocks.keys():
		var d := (cell - center).abs()
		if maxi(d.x,d.y) > RADIUS:
			blocks[cell].queue_free()
			blocks.erase(cell)
	# Load inside-out. Retain the previous representation until replacement.
	for r in range(RADIUS + 1):
		for x in range(-r,r+1):
			for z in range(-r,r+1):
				if maxi(absi(x),absi(z)) != r: continue
				var cell := center + Vector2i(x,z)
				if not Plan.valid(cell): continue
				if not blocks.has(cell) or blocks[cell].get_meta("lod") != Plan.lod(cell-center):
					jobs.append(cell)

func _stream() -> void:
	var until := Time.get_ticks_usec() + (13500 if loading else 1600)
	while not jobs.is_empty():
		var cell: Vector2i = jobs.front()
		var lod := Plan.lod(cell-center)
		# The first approach to a tower promotes this ring to full detail.
		# Spread the expensive shared cable and viaduct bakes over arrival.
		if loading and lod==1:
			var d:Vector2i=(cell-center).abs()
			if maxi(d.x,d.y)==3:
				transit.Stack.warm_straights(cell)
				if not Plan.square(cell):
					street.shops.StreetPower.warm(cell,Plan.district(cell))
		# Reuse the walking streamer's exact frontage order during descent.
		# Leave the incomplete block off-tree until all four sides are ready.
		var node := street.stream(cell,lod,transit)
		if not node:
			if Time.get_ticks_usec() >= until: break
			continue
		jobs.pop_front()
		node.position = Plan.offset(cell-origin)
		node.set_meta("lod",lod)
		if blocks.has(cell): blocks[cell].queue_free()
		add_child(node)
		blocks[cell] = node
		# Entering a cell moves the wet-road atlas before the outer ring
		# has finished streaming. Publish its new fronts once, as soon as
		# the last LOD 0 job commits, including after a floating-origin shift.
		if lod==0 and (jobs.is_empty() or Plan.lod(jobs.front()-center)!=0):
			street.sign_center=Vector2i.MAX
		street.last_eye=Vector3.INF
		if Time.get_ticks_usec() >= until: break

func _physics_process(dt: float) -> void:
	if loading: return
	var exposed:=not visits.inside and not port.handoff and not player.passenger
	contacts.advance(transit.flow,transit.rapid,player,Plan.offset(origin),injury,crowd,
			weather.weather_cycle.front.y,exposed,dt)
	var cell := Plan.cell_at(player.position,origin)
	if cell == center: return
	var shift := cell-origin
	if maxi(absi(shift.x),absi(shift.y)) >= 6:
		origin = cell
		street.deck.set_shader_parameter("origin_m",Vector2(origin)*Plan.BLOCK)
		for c: Vector2i in blocks: blocks[c].position = Plan.offset(c-origin)
		player.shift_origin(-Plan.offset(shift))
		contacts.shift_origin(-Plan.offset(shift))
		crowd.shift_origin(-Plan.offset(shift))
		if hud.aerial: overlook.position -= Plan.offset(shift)
	_schedule(cell)

func _process(delta: float) -> void:
	if not jobs.is_empty(): _stream()
	if loading:
		hud.level = 1. - jobs.size()/float(job_count)
		hud.queue_redraw()
		if not jobs.is_empty():
			transit.warm_next()
			street.towers.displays.warm_next()
			air_traffic.warm_next()
			# Only the opaque transfer panel is visible here. Stagger sky,
			# street and skyline pipelines before the first walking frame.
			if hud.level>=.18 and not hud.open:
				overlook.global_transform=player.cam.global_transform
				overlook.cull_mask=0 if hud.level<.29 else _survey_layers
				overlook.far=lerpf(6.,player.cam.far,smoothstep(.37,.85,hud.level))
				overlook.current=true
			return
		overlook.cull_mask=_survey_layers
		overlook.far=player.cam.far
		loading = false
		player.process_mode = Node.PROCESS_MODE_INHERIT
		player.cam.current = true
		if capture: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	transit.update_view(player.position,origin,delta)
	street.towers.displays.tick(delta)
	if street.sign_center != center or street.sign_origin != origin:
		street.reflect_signs(blocks,center,origin)
		transit._fleet.reflect_signs(street.sign_texture,center-origin)
		_update_shelters()
	visits.update(self,delta)
	weather.rain.visible = not hud.aerial and not visits.inside
	var lens := overlook if hud.aerial else player.cam
	var flying:bool=port.handoff and is_instance_valid(port.view) and port.view.current
	if flying:lens=port.view
	street.update_profiles(blocks,center,lens.global_position,lens)
	weather.follow(player.position,lens,origin,delta,visits.inside)
	weather.weather_cycle.awning=_shelter_at(lens.global_position+Plan.offset(origin))*.66 if lens.global_position.y<4. else 0.
	if flying:weather.env.fog_sky_affect=.98
	if quality>0:
		if not hud.aerial and not visits.inside:
			var cycle:=weather.weather_cycle
			water.update(delta,cycle.front.x,cycle.front.y,cycle.forecast.runoff)
		_footfalls(delta)
	fixtures.tick_scene(self,lens,delta,quality)
	var eye := get_viewport().get_camera_3d()
	if eye:
		air_traffic.update_view(eye.global_position,origin,delta,visits.inside)
		lamp_return.tick(self,eye,[street.palette.shell,Avenue.finish,Lobby._surface,Interior.panel,
			preload("res://scripts/vesper/motor_bridge.gd")._works],quality,delta)
	crowd.rainfall=weather.weather_cycle.front.x
	crowd.wetness=weather.weather_cycle.front.y
	crowd.signal_clock=transit.flow.clock+transit.flow.accumulator-transit.flow.STEP
	crowd.wind=Vector2(weather.weather_cycle.wind.x,weather.weather_cycle.wind.y)
	crowd.follow(player.position,origin,delta)
	var bearing := overlook.rotation_degrees.y if hud.aerial else player.yaw
	hud.locate(player.position+Plan.offset(origin),center,bearing,delta)

func _update_shelters() -> void:
	var covers := PackedVector4Array()
	covers.resize(3)
	var kitchen := get_tree().get_first_node_in_group("vesper_kitchens") as Node3D
	if kitchen:
		var poses: Array = kitchen.get_meta("kitchen_poses")
		for i in poses.size():
			var stand: Transform3D = kitchen.transform * poses[i]
			# Thirteen 295 mm panels and both pitched wings of Piazza._stall.
			var span := (stand.basis * Vector3(1.9195,0.,.982)).abs()
			covers[i] = Vector4(stand.origin.x,stand.origin.z,span.x,span.z)
	street.deck.set_shader_parameter("canopies",covers)
	shelter_bounds=covers
	weather.rain.material_override.set_shader_parameter("canopies",covers)
	if weather.rebound: weather.rebound.set_shader_parameter("canopies",covers)

func _shelter_at(foot:Vector3) -> float:
	var block := Plan.cell_at(foot,Vector2i.ZERO)
	var d := foot-Plan.offset(block)-Plan.CENTRE
	var east := absf(d.x)>absf(d.z)
	var run := absf(d.x) if east else absf(d.z)
	if not Plan.square(block):
		# Two ten-metre service streets cut through the middle of each
		# block. Only the last metre runs under the loading canopies.
		var eaves:=smoothstep(3.78,5.,minf(absf(d.x),absf(d.z)))
		return smoothstep(10.85,13.6,96.-run)*eaves
	var side := (1 if d.x>0. else 3) if east else (0 if d.z>0. else 2)
	var hand := -1. if ((hash(block)>>side)&1) else 1.
	var x := hand*(-d.z*signf(d.x) if east else d.x*signf(d.z))
	# Smaller squares have paired roofs, but no petal or outer canopy.
	if not Plan.STOPS.has(block+Vector2i.DOWN):
		var inner := (Vector2(absf(x),run)-Vector2(18.,40.)).abs()-Vector2(5.,2.)
		return 1.-smoothstep(.2,1.6,inner.maxf(0.).length())
	var local := Vector2(x,run)
	var near := ((local-Vector2(18.,40.)).abs()-Vector2(5.,2.)).maxf(0.).length()
	var far := ((local-Vector2(-37.,64.8)).abs()-Vector2(6.8,2.85)).maxf(0.).length()
	var roof := 1.-smoothstep(.2,1.6,minf(near,far))
	var flower := Vector2(absf(x),run).distance_to(Vector2(10.7,28.4))
	roof=maxf(roof,1.-smoothstep(4.4,6.3,flower))
	for c in shelter_bounds:
		if c.z<.01: continue
		var q := (Vector2(foot.x,foot.z)-Vector2(origin)*Plan.BLOCK-Vector2(c.x,c.y)).abs()-Vector2(c.z,c.w)
		roof=maxf(roof,1.-smoothstep(-.24,.17,maxf(q.x,q.y)))
	return roof

func _footfalls(dt: float) -> void:
	var dirty := false
	var active := false
	for i in footprints.size():
		var p := footprints[i]
		if p.z<=0.: continue
		p.z = maxf(0.,p.z-dt)
		footprints[i] = p
		active=active or p.z>0.
		dirty = true
	# Use the same phase as the audible impact, including when sprinting.
	if player.step_t < foot_phase and player.is_on_floor() and not visits.inside and absf(player.position.y-.06)<.095:
		var velocity := Vector2(player.velocity.x,player.velocity.z)
		var at := player.position+Plan.offset(origin)
		var direction := velocity.normalized()
		var side := direction.orthogonal()*(.115 if next_foot%2 else -.115)
		at+=Vector3(side.x,0.,side.y)
		water.stamp(at,direction,next_foot,_shelter_at(at))
		footprints[next_foot] = Vector4(at.x,at.z,SurfaceWater.TRACE_LIFE,clampf(velocity.length()*.16,.36,1.24))
		street.deck.set_shader_parameter("stride",water.directions)
		active=true
		next_foot = (next_foot+1)%footprints.size()
		dirty = true
	foot_phase = player.step_t
	if dirty:
		street.deck.set_shader_parameter("steps",footprints)
		street.deck.set_shader_parameter("has_steps",active)
		water.spray(footprints,Vector2(origin)*Plan.BLOCK,player.position)

func _exit_tree() -> void:
	water.release()
	street.discard_pending()
	for child in sfx.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D: child.stop()
	if capture: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
