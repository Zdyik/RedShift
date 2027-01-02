extends Node3D
## Load from a chapter with change_scene_to_file("res://worlds/brumere/brumere.tscn").
const Atlas = preload("atlas.gd")
const Threshold = preload("threshold.gd")
## Optional station extras. Without a scene we use simple scale figures.
@export var station_travellers: Array[PackedScene] = []
const KEYS := {"f":KEY_W,"b":KEY_S,"l":KEY_A,"r":KEY_D,"down":KEY_CTRL,"sprint":KEY_SHIFT,"jump":KEY_SPACE}
var atlas := Atlas.new()
var ground := preload("terrain.gd").new()
var entry := preload("res://scripts/water_entry.gd").new()
var district := preload("districts.gd").new()
var traffic := preload("traffic.gd").new()
var overlay := preload("timetable.gd").new()
var sfx := Sfx.new()
var sky := preload("weather.gd").new()
var fixtures := preload("res://scripts/task_lighting.gd").new()
var gas := preload("gas_pool.gd").new()
var post := preload("dirigibles.gd").new()
const Tailor = preload("res://scripts/relay_tailor.gd")
var leather := ShaderMaterial.new()
var wet_gear: Array[ShaderMaterial] = []
var wet_depth := 0.
var walker: PlayerTP
var survey := Camera3D.new()
var offset := Vector2.ZERO
var pointer := Vector2.ZERO
var last_plan := Vector2.INF
var arriving := true
var bounce:=preload("res://scripts/surface_bounce.gd").new()
var overhead := false
var _square_bound := false
var _iron_bound := false
var distance := 186.
var angle := .48
var tilt := .49
var stop := 0
var total := 0
var free_pointer := false
var headless := DisplayServer.get_name()=="headless"

func _ready() -> void:
	# Rebase after the character's move_and_slide. Physics can then commit
	# all shifted static bodies before the next floor query.
	process_physics_priority = 1
	for action: String in KEYS:
		if not InputMap.has_action(action): InputMap.add_action(action)
		var e := InputEventKey.new()
		e.physical_keycode = KEYS[action]
		if not InputMap.action_has_event(action,e): InputMap.action_add_event(action,e)
	for arg in OS.get_cmdline_user_args():
		match arg:
			"quality=low": sky.quality = 0
			"quality=medium": sky.quality = 1
	add_child(sfx)
	add_child(sky)
	bounce.watch(self,sky.environment,sky.key,sky.quality==2,true)
	district.palette["surface_bounce"]=bounce.enabled()
	if bounce.enabled():
		ground.bounce_ground=ShaderMaterial.new()
		ground.bounce_ground.shader=preload("bounce_ground.gdshader")
	district.traveller_models = station_travellers
	ground.high_detail = sky.quality==2
	district.palette["deep_setts"] = sky.quality==2
	district.palette["gas_shadows"] = sky.quality==2
	leather.shader = preload("leather.gdshader")
	leather.set_shader_parameter("hide",preload("res://assets/surfaces/fabric_leather_01_diff_1k.jpg"))
	for node in [ground,district,traffic,post]:
		node.atlas = atlas
		add_child(node)
	if bounce.enabled():
		sky.bind_water_sky(ground.lake.mesh.material)
	add_child(entry)
	if sky.quality>0:
		entry.setup(ground.waves,.065,Atlas.PIER,ground.high_detail)
		if entry.multimesh:
			ground._bind_bank(entry.multimesh.mesh.surface_get_material(0))
	traffic.setup(district.palette,null if headless else sfx.stream("rail"))
	post.setup(district.palette)
	survey.name = &"Survey"
	survey.far = 4500.
	survey.near = .22
	survey.fov = 56
	add_child(survey)
	var grade := CanvasLayer.new()
	grade.layer = 0
	add_child(grade)
	var film := ColorRect.new()
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lab := ShaderMaterial.new()
	lab.shader = preload("film.gdshader")
	film.material = lab
	grade.add_child(film)
	var hud := CanvasLayer.new()
	add_child(hud)
	overlay.atlas = atlas
	hud.add_child(overlay)
	overlay.close_requested.connect(_toggle_map)
	# A launch override selects the very first location for field tests.
	# Once play starts the map and number keys only control a compass bearing.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("city="): stop = clampi(arg.trim_prefix("city=").to_int()-1,0,atlas.stops.size()-1)
	_enter_planet()
	add_child(preload("res://scripts/surface_port.gd").new(preload("boarding.gd")))

func _exit_tree() -> void:
	bounce.close()
	if not headless: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func take_mouse() -> Vector2:
	var d := pointer
	pointer = Vector2.ZERO
	return d

func at() -> Vector2:
	return offset+Vector2(walker.position.x,walker.position.z)

func _rebase(p: Vector2) -> void:
	var prior := offset
	offset = (p/512.).round()*512.
	if walker:
		walker.shift_origin(Vector3(prior.x-offset.x,0.,prior.y-offset.y))
	ground.rebase(offset)
	district.rebase(offset)
	if district.palette.has("meridian"):
		district.palette.meridian.set_shader_parameter("origin",offset)
	district.palette.surface.set_shader_parameter("origin",offset)
	district.palette.flags.set_shader_parameter("origin",offset)
	district.palette.ballast.set_shader_parameter("origin",offset)
	traffic.origin = offset

func _enter_planet() -> void:
	var p := atlas.stops[stop]
	var rapids := "rapids" in OS.get_cmdline_user_args()
	if rapids:
		stop=5
		p=preload("gorge.gd").site(Vector2(-10.7,1.2))
	var y := maxf(atlas.sample(p).x,-.91)
	if stop in [5,6,7] and not rapids: y = atlas.grade(p.y)
	_rebase(p)
	# Tailor uses a static default. Bind leather only while fitting this traveller.
	var previous := Tailor.trim
	Tailor.trim = leather
	walker = PlayerTP.make(self,{"coat":true,"top":Color("3b3432"),"pants":Color("252329")})
	Tailor.trim = previous
	# Overrides belong to this one traveller. Shared tailoring patterns,
	# land-based characters and other worlds retain the dry canvas shader.
	if sky.quality>0:
		wet_gear.append(leather)
		for piece: MeshInstance3D in walker.actor.find_children("*","MeshInstance3D",true,false):
			var cloth := piece.material_override as ShaderMaterial
			if not cloth or cloth.shader!=preload("res://shaders/relay_canvas.gdshader"): continue
			var colour: Color = cloth.get_shader_parameter("dye")
			cloth.shader = preload("wet_canvas.gdshader")
			cloth.set_shader_parameter("dye",colour)
			wet_gear.append(cloth)
		for mat in wet_gear: ground._bind_bank(mat)
	walker.first_person = 1.
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	walker.position = Vector3(p.x-offset.x,y+.45,p.y-offset.y)
	walker.pitch = 11. if stop<5 else -4.
	walker.cam.far = 4500.
	walker.cam_dist = 3.67
	walker.enable_water_view(0.)
	walker.fov0 = 65.
	walker.minimum_y = -4.
	add_child(walker)
	district.palette.threshold_walker=walker
	if not headless:district.palette.threshold_sfx=sfx
	if stop==5: walker.face(-76.)
	if rapids: walker.pitch=14.
	if stop==6: walker.face(-98.)
	if stop==7:
		var d := atlas.routes[3][(atlas.routes[3].size()>>1)+1]-p
		walker.face(rad_to_deg(atan2(-d.x,-d.y)))
	if stop==8:
		walker.face(180.)
		walker.pitch = 9.
		walker._reset_after_warp()
	walker.cam.current = true
	if not headless: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	traffic.reset(p)
	_plan(p)
	total = _jobs_left()

func _jobs_left() -> int:
	return ground.pending.size()+district.pending.size()+overlay.strips_left()+district.streets.shops.remaining()+int(district._building!=null)

func _plan(p: Vector2) -> void:
	last_plan = p
	ground.plan(p)
	district.plan(p)
	overlay.city = atlas.nearest(p)
	overlay.town = atlas.urban_distance(p-Atlas.CITIES[overlay.city],overlay.city)<Atlas.RADIUS[overlay.city]+60.
	var on_track := atlas.track_distance(p)<6.
	walker.surface = "metal" if on_track else ("stone" if overlay.town else "green")
	if headless: return
	if overlay.town: sfx.scene("avenue","","street","wind")
	elif walker.position.y < 3. or p.distance_to(Atlas.PIER)<220.: sfx.scene("estuary","","tide","wind")
	else: sfx.scene("heath","","wind","leaves")

func _stream(budget: int) -> void:
	var end := Time.get_ticks_usec()+budget
	while Time.get_ticks_usec()<end:
		if district.in_progress(): district.next_slice.emit()
		elif not ground.pending.is_empty(): ground.advance()
		elif arriving and district.streets.shops.remaining()>0: district.warm_shop()
		elif not district.pending.is_empty(): district.advance(arriving)
		elif arriving and overlay.strips_left()>0: overlay.draw_strip()
		else: break
		if district.in_progress(): break
	if arriving:
		var left := _jobs_left()
		overlay.progress = 1.-left/float(maxi(total,1))
		overlay.queue_redraw()
		if left==0:
			arriving = false
			bounce.settled()
			overlay.loading = false
			overlay.shown = 6.
			_controls()

func _physics_process(_dt: float) -> void:
	if arriving: return
	var p := at()
	var bounded := p.clamp(Vector2.ONE*-Atlas.LIMIT,Vector2.ONE*Atlas.LIMIT)
	if bounded!=p:
		walker.position.x = bounded.x-offset.x
		walker.position.z = bounded.y-offset.y
		p = bounded
	if p.distance_squared_to(offset)>768.*768.: _rebase(p)
	if p.distance_squared_to(last_plan)>24.*24.: _plan(p)
	# Keep the fine grid under the current lens, even when looking back at
	# the pier from offshore. Terrain soundings stay anchored to the walker.
	var cam := get_viewport().get_camera_3d()
	var focus := p
	if cam and not overhead and absf(cam.global_position.y)<40.:
		focus = offset+Vector2(cam.global_position.x,cam.global_position.z)
	ground.centre_water(focus,p)
	if sky.quality>0:
		var feet := walker.position.y
		if feet<.42 or wet_depth>0.:
			# Store the wet mark relative to the wearer so it climbs steps
			# with the coat. Dry at 3 cm per second after leaving the water.
			wet_depth=maxf(move_toward(wet_depth,0.,_dt*.03),-feet+.024)
			var mark := feet+wet_depth if wet_depth>0. else (-1. if feet<.41 else -20.)
			for mat in wet_gear: mat.set_shader_parameter("fabric_mark",mark)
		var water := walker.position.y<.04
		var flow := ground.current_at(p) if water else Vector2.ZERO
		var town := overlay.town and absf(walker.position.y-atlas.grade(p.y))<.19
		ground.waves.open_water = not town
		entry.advance(_dt,p,offset,-walker.position.y,walker.velocity.y,water and not walker.passenger,false,flow)
		if town: ground.waves.flow = Vector2.ZERO
		if not _iron_bound and district.palette.has("tide_iron"):
			ground.waves.bind(district.palette.tide_iron)
			_iron_bound = true
		if town and district.palette.has("meridian") and not _square_bound:
			ground.waves.bind(district.palette.meridian)
			district.palette.meridian.set_shader_parameter("origin",offset)
			_square_bound = true
		# Keep the town's original footfall strength and solver clock.
		ground.waves.walk(_dt,p,walker,town and walker.is_on_floor(),.0065)
	if sky.quality==2 and not overhead and not overlay.show_map:
		sky.meter(get_viewport().get_camera_3d(),walker,_dt)

func _process(dt: float) -> void:
	if not arriving and sky.quality==2:
		var lens:=get_viewport().get_camera_3d()
		if lens:district.project(lens)
	_stream(10500 if arriving else 3600)
	if arriving: return
	var cam := get_viewport().get_camera_3d()
	if cam:
		sky.track(offset,atlas,cam)
		if sky.quality==2 and district.pending.is_empty():
			district.settle_plaza(overlay.city)
		fixtures.tick_scene(self,cam,dt,sky.quality)
		gas.advance(self,cam,district.palette.chimney,dt)
	district.palette["timetable_seconds"]=float(district.palette.get("timetable_seconds",0.))+dt
	post.advance(at(),offset,dt)
	traffic.advance(at(),dt)
	overlay.player_pos = at()
	var door=null if overhead or free_pointer or overlay.show_map else Threshold.nearby(walker)
	overlay.door_hint=door.prompt() if door else ""
	overlay.heading = -angle if overhead else -deg_to_rad(walker.yaw)
	if overhead:
		var focus := walker.position+Vector3.UP*2.
		var boom := Vector3(sin(angle)*cos(tilt),sin(tilt),cos(angle)*cos(tilt))
		survey.position = focus+boom*distance
		var above := offset+Vector2(survey.position.x,survey.position.z)
		survey.position.y = maxf(survey.position.y,atlas.sample(above).x+6.)
		survey.look_at(focus)
	if overlay.visible and not overlay.show_map: overlay.queue_redraw()

func _controls() -> void:
	var frozen := overhead or overlay.show_map or free_pointer or arriving
	walker.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	survey.current = overhead
	if not overhead: walker.cam.current = true
	if not headless:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free_pointer or overlay.show_map else Input.MOUSE_MODE_CAPTURED
	take_mouse()

func _toggle_map() -> void:
	overlay.show_map = not overlay.show_map
	overlay.visible = true
	overlay.hover = -1
	overlay.mouse_default_cursor_shape = Control.CURSOR_ARROW
	free_pointer = false
	_controls()
	overlay.queue_redraw()

func _input(e: InputEvent) -> void:
	if arriving: return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE,KEY_M]:
			_toggle_map()
			return
		if e.keycode == KEY_P:
			if not overlay.show_map: _toggle_map()
			overlay.add_child(preload("res://scripts/planet_routes.gd").new())
			return
		if e.keycode>=KEY_1 and e.keycode<=KEY_9:
			overlay.mark(e.keycode-KEY_1)
			return
		if overlay.show_map: return
		if (e.keycode==KEY_E or e.physical_keycode==KEY_E) and not overhead and not free_pointer:
			var door=Threshold.nearby(walker)
			if door:
				door.toggle()
				get_viewport().set_input_as_handled()
			return
		match e.keycode:
			KEY_G:
				overhead = not overhead
				angle = deg_to_rad(walker.yaw)+.37
				_controls()
			KEY_V: walker.first_person = 1.-walker.first_person
			KEY_F1: overlay.visible = not overlay.visible
	if overlay.show_map: return
	if e is InputEventMouseMotion and not free_pointer:
		if overhead:
			angle -= e.relative.x*.004
			tilt = clampf(tilt+e.relative.y*.003,.16,1.48)
		else: pointer += e.relative
	if e is InputEventMouseButton and e.pressed:
		if free_pointer:
			free_pointer = false
			_controls()
		elif overhead:
			if e.button_index==MOUSE_BUTTON_WHEEL_UP: distance = maxf(20.,distance*.87)
			if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance = minf(1250.,distance*1.15)

func _notification(what: int) -> void:
	# Offscreen fixtures own a separate camera. An OS focus event must not
	# switch one of those measurements back to the stationary player.
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not headless and walker and not arriving:
		free_pointer = true
		_controls()
