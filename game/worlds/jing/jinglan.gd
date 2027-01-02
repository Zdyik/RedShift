extends Node3D
## Standalone planet. A chapter transition can load jinglan.tscn directly.
const Atlas = preload("atlas.gd")
const Bridge = preload("bridge.gd")
const Realm = preload("realm.gd")
const Rainforest = preload("rainforest.gd")
const Peaks = preload("peak_sites.gd")
const VIEWS := {6:"太虚宫",7:"青窑埠",8:"问剑崖",9:"金穗梯田",10:"千愿古树",
	11:Peaks.NAMES[0],12:Peaks.NAMES[1],13:Peaks.NAMES[2]}
const KEYS := {"f": KEY_W, "b": KEY_S, "l": KEY_A, "r": KEY_D,
	"sprint": KEY_SHIFT, "down": KEY_CTRL, "jump": KEY_SPACE}

var atlas := Atlas.new()
var ground := preload("terrain.gd").new()
var entry := preload("res://scripts/water_entry.gd").new()
var district := preload("districts.gd").new()
var overlay := preload("travel.gd").new()
var daylight := preload("daylight.gd").new()
var mist := preload("mist.gd").new()
var realm := Realm.new()
var folk := preload("folk.gd").new()
var mounts := preload("mounts.gd").new()
var skylife := preload("skylife.gd").new()
var auspices := preload("mountain_flight.gd").new()
var orders := preload("peak_orders.gd").new()
var hero
var sfx := Sfx.new()
var walker: PlayerTP
var survey := Camera3D.new()
var offset := Vector2.ZERO
var pointer := Vector2.ZERO
var last_plan := Vector2.INF
var arriving := true
# Only the first port arrival is covered by the approach overlay. Keep
# ordinary route planning and explicit camera placement synchronous.
signal arrival_step
var _planning := false
var overhead := false
var distance := 184.0
var angle := 0.48
var tilt := 0.49
var active_site := Vector2i.ZERO
var remain := 0
var free_pointer := false
var headless := DisplayServer.get_name() == "headless"
@export var photo := true
@export var first_person_start := false
# The middle pass of the comparison changes only the environment lighting.
var light_test := false
var bounce:=preload("res://scripts/surface_bounce.gd").new()

func _ready() -> void:
	daylight.photo = photo or light_test
	mist.photo = daylight.photo
	if photo:
		atlas.photo = true
		district.architecture.set_photo(true)
		district.garden.set_photo(true)
		district.settlements.set_photo(true)
		district.ferry.photo = true
		skylife.set_photo()
		folk.set_photo()
	for action: String in KEYS:
		if not InputMap.has_action(action): InputMap.add_action(action)
		var e := InputEventKey.new()
		e.physical_keycode = KEYS[action]
		if not InputMap.action_has_event(action, e): InputMap.action_add_event(action, e)
	add_child(sfx)
	add_child(daylight)
	bounce.watch(self,daylight.environment,daylight.sun,photo,false)
	add_child(mist)
	ground.setup(atlas,bounce.enabled())
	district.settlements._street.pools.bind(ground,daylight,bounce.enabled() and photo)
	add_child(ground)
	add_child(entry)
	entry.setup(ground.current.waves,.125,Vector2.INF,photo)
	district.atlas = atlas
	district.ground = ground
	add_child(district)
	survey.far = 5100.0
	survey.near = .4
	survey.fov = 54
	add_child(survey)
	var hud := CanvasLayer.new()
	add_child(hud)
	overlay.atlas = atlas
	hud.add_child(overlay)
	overlay.chosen.connect(_mark)
	overlay.close_requested.connect(_toggle_map)
	process_priority = 5
	process_physics_priority = 1
	for module in [realm,folk,mounts,skylife,auspices,orders]:
		add_child(module)
		module.setup(self)
	if bounce.enabled():
		daylight.bind_water_sky(ground.water.mesh.material)
		daylight.bind_water_sky(realm.mist)
	hero = folk.hero()
	add_child(hero)
	var arrival := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("city="): arrival = clampi(arg.trim_prefix("city=").to_int()-1, 0, 2)
	visit(Atlas.CITIES[arrival])
	add_child(preload("res://scripts/surface_port.gd").new(preload("boarding.gd")))

func _exit_tree() -> void:
	bounce.close()
	if not headless: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func take_mouse() -> Vector2:
	var d := pointer
	pointer = Vector2.ZERO
	return d

func at() -> Vector2:
	return offset + Vector2(walker.position.x,walker.position.z)

func paused_play() -> bool:
	return arriving or overlay.show_map or free_pointer

func _rebase(anchor: Vector2) -> void:
	offset = (anchor / 512.0).round() * 512.0
	ground.rebase(offset)
	district.rebase(offset)
	realm.rebase()
	orders.rebase()
	mist.plan(anchor,self)

# Waypoints stay in atlas metres, independent of the player's local render origin.
func _target(key: Vector2i, bridge: bool, precinct: bool, view: int) -> Vector2:
	var site: Dictionary = atlas.sites[key]
	if view in [6,7,8]:
		var point: Vector3 = Realm.LANDINGS[view-6]
		return site.pos + Vector2(point.x,point.z)
	if view in [11,12,13]: return Peaks.mark(atlas,view-11)
	if view == 10: return site.pos + Atlas.TREE
	if view == 9: return site.pos + Vector2(155,184)
	if precinct and site.city >= 0: return site.pos + Vector2(118,201)
	if bridge and site.city in [0,1]: return site.pos + Vector2(0,Atlas.RIVER_Z)
	return site.pos

func _mark(key: Vector2i, bridge := false, precinct := false, view := 0) -> void:
	var site: Dictionary = atlas.sites[key]
	var title: String = VIEWS.get(view,site.title)
	if bridge: title = "澄江长桥"
	if precinct: title = overlay.WARDS[site.city]
	overlay.mark(_target(key,bridge,precinct,view),title)
	if overlay.show_map: _toggle_map()

# Only initial arrival and test camera placement need a new character.
func visit(key: Vector2i, bridge := false, precinct := false, view := 0) -> void:
	var site: Dictionary = atlas.sites[key]
	var target := _target(key,bridge,precinct,view)
	var y := atlas.site_y(site)
	if view in [6,7,8]:
		y += Realm.LANDINGS[view-6].y
	elif view in [11,12,13]:
		y += Peaks.foot(view-11).y
	elif view == 10:
		target.y += 36.
	elif view == 9:
		y = atlas.sample(target).x
	elif bridge and site.city in [0,1]:
		y += Bridge.rise(0.0)
	elif not precinct or site.city < 0:
		target.y += 512.0 if site.city >= 0 else 58.0
	arriving = true
	bounce.suspend()
	skylife.set_kite(false)
	mounts.reset()
	ground.current.clear()
	entry.reset()
	ground.pressure.lift()
	hero.hide()
	active_site = key
	overhead = false
	free_pointer = false
	overlay.visible = true
	overlay.show_map = false
	overlay.loading = true
	overlay.progress = 0.0
	overlay.here = key
	overlay.landmark = VIEWS.get(view,"")
	overlay.queue_redraw()
	take_mouse()
	if walker:
		remove_child(walker)
		walker.queue_free()
	_rebase(target)
	var rig := Actor.new()
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	walker = PlayerTP.make(self,{},rig)
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	walker.position = Vector3(target.x - offset.x,y + .23,target.y - offset.y)
	walker.pitch = 7.0 if site.city >= 0 else 2.0
	match view:
		6: walker.pitch = 14.
		7: walker.pitch = 3.
		8: walker.pitch = 9.
		10: walker.pitch = 17.
		11,12,13: walker.pitch = 10.
		9:
			walker.pitch = -9.
			walker.rotation_degrees.y = 40.
	walker.cam.far = 5100
	walker.cam_dist = 3.45
	walker.enable_water_view(0.)
	walker.fov0 = 65.0
	if first_person_start:
		walker.first_person = 1.
		walker.fov0 = 54.
	add_child(walker)
	walker.cam.current = true
	if not headless: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if get_tree().root.get_meta("planet_entry",-1)==1:
		_planning = true
		await arrival_step
		await _plan(target,arrival_step)
		_planning = false
	else:
		_plan(target)
	remain = _pending_arrival()

func _pending_arrival() -> int:
	return ground.pending.size() + district.pending.size() + overlay.relief_pending()

func _plan(p: Vector2, resume := Signal()) -> void:
	last_plan = p
	ground.plan(p)
	district.plan(p)
	if not resume.is_null(): await resume
	await realm.refresh(p,resume)
	orders.plan(p)
	mist.plan(p,self)

func _advance(budget: int) -> void:
	var end := Time.get_ticks_usec() + budget
	while Time.get_ticks_usec() < end:
		if not ground.pending.is_empty(): ground.advance()
		elif not district.pending.is_empty(): district.advance()
		elif arriving and overlay.relief_pending() > 0: overlay.advance_relief()
		elif district.ridgeline and not district.ridgeline.pending.is_empty(): district.ridgeline.advance()
		else: break
	if arriving:
		var todo := _pending_arrival()
		overlay.progress = 1.0 - todo / float(maxi(1,remain))
		overlay.queue_redraw()
		if todo == 0:
			arriving = false
			bounce.settled()
			walker.process_mode = Node.PROCESS_MODE_INHERIT
			overlay.loading = false
			overlay.reveal()
			take_mouse()
			_update_region()

func _physics_process(dt: float) -> void:
	if arriving: return
	if mounts.mode != "foot" and not overhead and not paused_play(): mounts.tick(dt)
	var p := at()
	var clamped := p.clamp(Vector2.ONE * -Atlas.LIMIT, Vector2.ONE * Atlas.LIMIT)
	if clamped != p:
		walker.position.x = clamped.x - offset.x
		walker.position.z = clamped.y - offset.y
		p = clamped
	if p.distance_to(offset) > 768 and walker.mantle_t < 0:
		var prior := offset
		_rebase(p)
		walker.shift_origin(Vector3(prior.x-offset.x,0.,prior.y-offset.y))
	if p.distance_squared_to(last_plan) > 24 * 24:
		_plan(p)
		_update_region()
	# _sail advances the same clock for a boat. Outside the boat let its
	# waves run out and add separate impulses for entries, boots and hooves.
	if not paused_play() and mounts.mode=="boat":
		entry.advance(dt,p,offset,0.,0.,false,false,Vector2.ZERO)
	if not paused_play() and mounts.mode=="boat" and overhead:
		# Survey view holds the hull still. Existing waves and foam keep
		# spreading until we resume the stored sailing speed.
		ground.current.sail(dt,p,Vector2.ZERO,0.,0.)
	elif not paused_play() and mounts.mode!="boat":
		var river := walker.position.y<.01
		var field := (walker.is_on_floor() or mounts.mode=="horse") and (
				(photo and atlas.flooded(p)) or district.in_basin(p,walker.position.y))
		var grounded := mounts.mode in ["foot","horse"]
		if river: ground.centre_water(p)
		var flow := ground.current.velocity(p) if river else Vector2.ZERO
		entry.advance(dt,p,offset,-walker.position.y,walker.velocity.y,river and grounded,mounts.mode=="horse",flow)
		ground.current.wade(dt,p,field and not river and grounded,mounts.mode=="horse",walker.velocity.y,true)
	if photo and not paused_play():
		var on_foot := mounts.mode=="foot" and walker.mantle_t<0.
		var planted := on_foot and walker.is_on_floor() and not walker.air
		ground.pressure.advance(dt,ground,p,walker.position.y,planted,
			walker.velocity.y if on_foot else 0.,walker.actor.rotation.y)

func _update_region() -> void:
	var p := at()
	var site: Dictionary = atlas.sites[atlas.cell(p)]
	var extent := 565 if site.city >= 0 else 71
	var dist: Vector2 = (p - site.pos).abs()
	var in_town := maxf(dist.x,dist.y) < extent
	var wet: bool = walker.position.y < 1.4 or (site.city in [0,1] and absf(p.y - site.pos.y - Atlas.RIVER_Z) < 83)
	walker.surface = "stone" if in_town or wet else "green"
	if not headless:
		if wet: sfx.scene("river","","tide","wind")
		elif in_town: sfx.scene("town","","leaves","wind")
		else: sfx.scene("hills","","wind","leaves")
	overlay.here = atlas.cell(p)
	overlay.in_town = in_town
	overlay.queue_redraw()

func _landmark() -> String:
	var site: Dictionary = atlas.sites[overlay.here]
	var q: Vector2 = at() - site.pos
	for i:int in orders.active:
		var origin:Vector3=orders.active[i].position
		if walker.position.distance_squared_to(origin+Peaks.VALES[i])<85.*85.:
			return Peaks.VALE_NAMES[i]
		if walker.position.y>origin.y-54. and walker.position.distance_squared_to(origin)<180.*180.:
			return Peaks.NAMES[i]
	if Rainforest.humidity(at(),site)>.42 and walker.position.y<72.: return "听雨榕谷"
	match site.city:
		0:
			var height:float=walker.position.y-atlas.site_y(site)-Realm.SHRINE.y
			if height>-34. and height<179. and q.distance_to(Vector2(Realm.SHRINE.x,Realm.SHRINE.z-65))<186.: return "太虚宫"
		1:
			if Rect2(43,530,170,125).has_point(q): return "青窑埠"
		2:
			if Rect2(536,86,335,401).has_point(q): return "问剑崖"
		_:
			if site.sacred and q.distance_to(Atlas.TREE) < 57.: return "千愿古树"
			if site.rice and atlas.field(site,at()) > .63: return "金穗梯田"
	return ""

func _process(dt: float) -> void:
	if _planning:
		arrival_step.emit()
		return
	_advance(10500 if arriving else (11500 if mounts.speed > 16. else 4200))
	if arriving: return
	if paused_play(): dt = 0.
	mounts.display(dt)
	hero.visible = walker.visible and (mounts.mode != "foot" or walker.actor.visible or overhead)
	if mounts.mode == "foot":
		hero.global_transform = walker.actor.global_transform
		hero.pose("kite" if skylife.flying else walker.actor.state,walker.actor.speed,dt)
	else:
		hero.global_transform = mounts.rider
		hero.pose(mounts.mode,mounts.speed,dt)
	overlay.mode = "kite" if skylife.flying else mounts.mode
	overlay.hint = "K 收线    滚轮调线   %.0f m" % skylife.line_length if skylife.flying else mounts.hint
	overlay.player_pos = at()
	overlay.landmark = _landmark()
	overlay.heading = -angle if overhead else -deg_to_rad(walker.yaw)
	if not overhead and mounts.mode != "foot": overlay.heading = -mounts.camera.rotation.y
	if overhead:
		var focus := walker.position + Vector3.UP * 2.0
		var boom := Vector3(sin(angle)*cos(tilt),sin(tilt),cos(angle)*cos(tilt))
		survey.position = focus + boom * distance
		var above := offset + Vector2(survey.position.x,survey.position.z)
		survey.position.y = maxf(survey.position.y,ground.height(above)+6.)
		survey.look_at(focus)
	if overlay.visible and not overlay.show_map: overlay.queue_redraw()

func _controls() -> void:
	var frozen := overhead or paused_play() or mounts.mode != "foot"
	walker.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	survey.current = overhead
	if not overhead:
		if mounts.mode == "foot": walker.cam.current = true
		else: mounts.display(0.)
	if not headless:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free_pointer or overlay.show_map else Input.MOUSE_MODE_CAPTURED
	take_mouse()

func _toggle_map() -> void:
	overlay.show_map = not overlay.show_map
	overlay.hover = overlay.INVALID
	overlay.visible = true
	free_pointer = false
	_controls()
	overlay.queue_redraw()

func _input(e: InputEvent) -> void:
	if arriving: return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_P:
			if not overlay.show_map: _toggle_map()
			overlay.add_child(preload("res://scripts/planet_routes.gd").new())
			return
		if e.keycode in Peaks.VALE_KEYS:
			overlay.mark_vale(Peaks.VALE_KEYS.find(e.keycode))
			if overlay.show_map: _toggle_map()
			return
		match e.keycode:
			KEY_ESCAPE, KEY_M:
				_toggle_map()
				return
			KEY_1, KEY_2, KEY_3:
				_mark(Atlas.CITIES[e.keycode - KEY_1])
				return
			KEY_4:
				_mark(Atlas.CITIES[1], true)
				return
			KEY_5:
				_mark(Atlas.CITIES[atlas.sites[overlay.here].style],false,true)
				return
			KEY_6,KEY_7,KEY_8:
				_mark(Atlas.CITIES[e.keycode-KEY_6],false,false,6+e.keycode-KEY_6)
				return
			KEY_U,KEY_I,KEY_O:
				var site_index:=Peaks.KEYS.find(e.keycode)
				_mark(Atlas.CITIES[site_index],false,false,11+site_index)
				return
			KEY_9:
				_mark(Atlas.PADDY,false,false,9)
				return
			KEY_J:
				overlay.mark(Rainforest.MARK,"听雨榕谷")
				if overlay.show_map: _toggle_map()
				return
			KEY_0:
				_mark(Atlas.TREE_SITE,false,false,10)
				return
		if overlay.show_map: return
		match e.keycode:
			KEY_G:
				overhead = not overhead
				angle = deg_to_rad(walker.yaw) + .37
				_controls()
			KEY_V:
				if mounts.mode == "foot": walker.first_person = 1.0 - walker.first_person
			KEY_H,KEY_B,KEY_R:
				if overhead or free_pointer: return
				skylife.set_kite(false)
				overlay.notify(mounts.toggle({KEY_H:"horse",KEY_B:"boat",KEY_R:"sword"}[e.keycode]))
				_controls()
			KEY_K:
				if mounts.mode != "foot" or overhead or free_pointer: return
				skylife.set_kite(not skylife.flying)
				overlay.notify("纸鸢乘风" if skylife.flying else "收起纸鸢")
			KEY_N:
				daylight.set_period((daylight.period+1)%4)
				mist.set_period(daylight.period)
				district.set_period(daylight.period)
				realm.light_changed()
				overlay.notify(daylight.NAMES[daylight.period])
			KEY_F:
				var person := folk.nearest()
				overlay.notify("近旁无人" if person.is_empty() else person.name + "   " + person.line)
			KEY_F1: overlay.visible = not overlay.visible
	if overlay.show_map: return
	if e is InputEventMouseMotion and not free_pointer:
		if overhead:
			angle -= e.relative.x * .004
			tilt = clampf(tilt + e.relative.y * .003, .16, 1.48)
		else: pointer += e.relative
	if e is InputEventMouseButton and e.pressed:
		if free_pointer:
			free_pointer = false
			_controls()
		elif overhead:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: distance = maxf(20,distance*.87)
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: distance = minf(960,distance*1.15)
		elif skylife.flying:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: skylife.reel(1.)
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: skylife.reel(-1.)

func _notification(what: int) -> void:
	# Automated captures and travel tests manage their own cameras. A
	# focus change must not reactivate the walker in the middle of a shot.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not headless and walker and not arriving:
		free_pointer = true
		_controls()
