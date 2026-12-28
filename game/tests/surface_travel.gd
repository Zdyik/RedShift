extends SceneTree
## godot --headless --path game --fixed-fps 60 --script res://tests/surface_travel.gd
## With a display, append -- review to save views under qa/vesper.
const Routes = preload("res://scripts/planet_routes.gd")
var failed := false

func _initialize() -> void:
	# The two countryside scenes normally capture the pointer on arrival.
	node_added.connect(_review_mode)
	_run.call_deferred()

func _review_mode(node: Node) -> void:
	if node.scene_file_path in [Routes.SCENES[1],Routes.SCENES[2]]:
		node.set("headless",true)

func _check(ok: bool, details: String) -> bool:
	if not ok:
		failed = true
		printerr("FAIL ",details)
	return ok

func _key(key: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = pressed
		root.push_input(e,true)

func _click(at: Vector2) -> void:
	for pressed in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = pressed
		root.push_input(e,true)

# The flight board loads dependencies on a background thread. Fixed-FPS
# headless runs can simulate thousands of frames while that thread is
# still reading textures. Judge IO by elapsed time, and keep the original
# frame budget for playability once the requested scene is active.
func _wait_for_scene(path: String) -> bool:
	var start := Time.get_ticks_msec()
	var headless := DisplayServer.get_name()=="headless"
	var limit := 90000 if headless else 240000
	var report := 5000
	while not current_scene or current_scene.scene_file_path != path:
		var elapsed := Time.get_ticks_msec()-start
		if elapsed > report:
			print("Transfer ",path," +",elapsed," ms")
			report=elapsed+15000
		if elapsed > limit: return _check(false,"scene transfer timed out: "+path)
		if headless: OS.delay_msec(10)
		await process_frame
	print("Scene entered ",path," +",Time.get_ticks_msec()-start," ms")
	return true

func _landed(i: int) -> bool:
	if not await _wait_for_scene(Routes.SCENES[i]): return false
	for frame in 1200:
		await process_frame
		if not current_scene or current_scene.scene_file_path != Routes.SCENES[i]: continue
		var world = current_scene
		if not _check(world.get_script()!=null and world.get_script().can_instantiate(),"world script compiled"): return false
		var loading: bool = world.loading if i == 0 else world.arriving
		if loading or world.get_node("SurfacePort").handoff:continue
		for tick in 28: await physics_frame
		var player: PlayerTP = world.player if i == 0 else world.walker
		if not _check(is_instance_valid(player),"player created on "+Routes.WORLDS[i]): return false
		print("Landed on ",Routes.WORLDS[i]," at ",player.position)
		return _check(not root.disable_3d and player.cam.current and player.is_physics_processing() and player.can_process(),"active landing camera and player")
	return _check(false,"failed to arrive on "+Routes.WORLDS[i])

func _picture(label: String) -> void:
	if DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().has("review"): return
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var file := ProjectSettings.globalize_path("res://../qa/vesper/"+label+".jpg")
	_check(root.get_texture().get_image().save_jpg(file,.955) == OK,"save "+label)

func _direct(i:int,target:int) -> bool:
	var world=current_scene
	var port=world.get_node("SurfacePort")
	var hud=world.hud if i==0 else world.overlay
	if not _check(port.target<0 and port.overlay.visible and port.beacon.visible and port._can_board(),"visible boarding point without a plan"):return false
	await _picture("boarding_"+str(i))
	var anchor:Vector3=port.anchor
	port.anchor+=Vector3(175,0,0)
	_key(KEY_F)
	await process_frame
	if not _check(not port._open() and not port.handoff,"no remote launch without a course"):return false
	await _picture("away_"+str(i))
	port.anchor=anchor
	await process_frame
	_key(KEY_F)
	await process_frame
	var panel=hud.get_node_or_null("PlanetRoutes")
	if not _check(panel!=null and panel.boarding and panel.current==i,"F opens departures on "+Routes.WORLDS[i]):return false
	_key(KEY_ESCAPE)
	await process_frame
	if not _check(not root.disable_3d and not port._open() and not hud.has_node("PlanetRoutes") and port.walker.can_process() and port.walker.control,"cancel directly to walking"):return false
	_key(KEY_P)
	await process_frame
	_key(KEY_1+target)
	_key(KEY_ENTER)
	await process_frame
	_key(KEY_P)
	await process_frame
	_key(KEY_X)
	await process_frame
	if not _check(port.target<0 and port.overlay.visible and port._can_board(),"clearing a plan keeps the boarding point"):return false
	_key(KEY_F)
	await process_frame
	_key(KEY_1+target)
	await _picture("launch_"+str(i))
	_key(KEY_ENTER)
	if not _check(port.handoff and not root.disable_3d,"confirm departure from the link"):return false
	if not await _wait_for_scene(Routes.ORBIT):return false
	for frame in 6:await process_frame
	if not _check(current_scene.source==i and current_scene.target==target,"boarded planned leg"):return false
	if not await _fly(current_scene,true):return false
	return await _landed(target)

func _transfer(i: int, target: int) -> bool:
	var scene = current_scene
	var hud = scene.hud if i==0 else scene.overlay
	var player: PlayerTP = scene.player if i==0 else scene.walker
	var before := player.position
	_key(KEY_2)
	await process_frame
	_check(player.position.distance_to(before)<.05 and current_scene==scene,"local pin stays in place")
	_check(not (scene.loading if i==0 else scene.arriving),"no intra-planet load")
	await _picture("bearing_"+str(i))
	_key(KEY_M)
	await process_frame
	await _picture("map_"+str(i))
	_key(KEY_P)
	await process_frame
	var panel = hud.get_node_or_null("PlanetRoutes")
	if not _check(panel != null and panel.current == i,"P opens planet selection"): return false
	_key(KEY_1+i)
	_key(KEY_ENTER)
	for f in 4: await process_frame
	if not _check(current_scene==scene and is_instance_valid(panel),"current world cannot reload"): return false
	_key(KEY_ESCAPE)
	await process_frame
	_check(not hud.has_node("PlanetRoutes") and (hud.open if i==0 else hud.show_map),"cancel to local map")
	_key(KEY_P)
	await process_frame
	panel = hud.get_node_or_null("PlanetRoutes")
	if not _check(panel != null,"reopen planet selection"): return false
	if i == 1:
		_click(panel._frame()*panel._row(target).get_center())
	else:
		_key(KEY_1+target)
	if not _check(panel.selected==target and is_instance_valid(panel),"select before confirming"): return false
	if i == 0: await _picture("planet_routes")
	if i == 1: _click(panel._frame()*Routes.SET.get_center())
	else: _key(KEY_ENTER)
	await process_frame
	if not await _board(i,target):return false
	return await _landed(target)

func _run() -> void:
	if change_scene_to_file(Routes.SCENES[0]) != OK or not await _landed(0):
		quit(1)
		return
	var i := 0
	var tour := [1,2,0]
	if DisplayServer.get_name() == "headless": tour.append_array([2,1,0])
	for target in tour:
		var direct:bool=target==(i+1)%3
		var success:=await _direct(i,target) if direct else await _transfer(i,target)
		if not success:
			failed = true
			break
		i = target
	unload_current_scene()
	for tick in 10: await process_frame
	print("SURFACE TRAVEL ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func _hold(key:Key, on:bool) -> void:
	if Input.is_physical_key_pressed(key)==on:return
	var evt:=InputEventKey.new()
	evt.keycode=key
	evt.physical_keycode=key
	evt.pressed=on
	Input.parse_input_event(evt)
	Input.flush_buffered_events()

func _steer(f) -> void:
	var local:Vector3=f.ship.global_basis.inverse()*f.route
	_hold(KEY_RIGHT,local.x>.045 or local.z>0.)
	_hold(KEY_LEFT,local.x<-.045 and local.z<=0.)
	_hold(KEY_UP,local.y>.04)
	_hold(KEY_DOWN,local.y<-.04)

func _center() -> void:
	for k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_S,KEY_SPACE]:_hold(k,false)

func _fly(f,assist:=false) -> bool:
	var pos:Vector3=f.ship.global_position
	_hold(KEY_SPACE,true)
	_hold(KEY_W,true)
	for j in 32:await process_frame
	if not _check(f.charge==0. and f.miss>4.5 and f.ship.global_position.distance_to(pos)>1.,"thrust moves the ship but cannot charge off course"):return false
	_hold(KEY_SPACE,false)
	_key(KEY_V)
	for j in 5:await process_frame
	if not _check(f.chase.current,"external camera"):return false
	_key(KEY_V)
	for j in 200:
		_steer(f)
		await process_frame
		if f.jump_ok:break
	_center()
	print("VECTOR ",f.miss," speed ",f.speed," target ",f.target)
	if not _check(f.jump_ok and f.cam.current,"lock requires speed and angle"):return false
	_hold(KEY_SPACE,true)
	for j in 15:await process_frame
	if not _check(f.charge>0.,"charge starts"):return false
	_hold(KEY_SPACE,false)
	for j in 28:await process_frame
	if not _check(f.charge==0.,"released charge dissipates"):return false
	_hold(KEY_SPACE,true)
	for j in 360:
		_steer(f)
		await process_frame
		if f.phase==f.Phase.BURN:break
	_center()
	if not _check(f.phase==f.Phase.BURN,"entered jump"):return false
	if OS.get_cmdline_user_args().has("interrupt=1"):return true
	for j in 300:
		await process_frame
		if f.phase==f.Phase.APPROACH:break
	if not _check(f.phase==f.Phase.APPROACH and f.speed>400.,"emerge in planetary orbit"):return false
	_key(KEY_F)
	await process_frame
	if not _check(f.phase==f.Phase.APPROACH and f.approach_requested,"early F accepted without skipping the approach"):return false
	if assist:
		var from:Vector3=f.ship.global_position
		var until:=Time.get_ticks_msec()+120000
		while f.phase==f.Phase.APPROACH:
			if Time.get_ticks_msec()>until or (not f.waiting and f.elapsed>18.):return _check(false,"automatic approach timeout")
			if f.waiting and f.capture_ok and DisplayServer.get_name()=="headless":OS.delay_msec(10)
			if f.distance>3000. and f.elapsed>.9 and f.elapsed<.92:await _picture("docking_"+str(f.source))
			await process_frame
		print("ASSIST ",f.miss," speed ",f.entry_speed," range ",f.distance)
		return _check(f.phase==f.Phase.DESCENT and f.capture_ok and f.ship.global_position.distance_to(from)>1500. and f.entry_speed<=f.MAX_CAPTURE,"one request guides to a safe final approach")
	_key(KEY_F)
	await process_frame
	if not _check(not f.approach_requested,"release automatic approach"):return false
	for j in 640:
		_steer(f)
		if f.distance<=2170.:break
		await process_frame
	_key(KEY_F)
	await process_frame
	if not _check(f.speed>180. and f.distance<2200. and f.phase==f.Phase.APPROACH and f.approach_requested,"high-speed request must brake first"):return false
	_key(KEY_F)
	await process_frame
	_hold(KEY_S,true)
	for j in 146:
		_steer(f)
		await process_frame
		if f.capture_ok:break
	_center()
	print("FIX ",f.miss," speed ",f.speed," range ",f.distance)
	if not _check(f.capture_ok,"braking into entry envelope"):return false
	var until:=Time.get_ticks_msec()+120000
	while f.waiting:
		_steer(f)
		_hold(KEY_S,true)
		if Time.get_ticks_msec()>until:return _check(false,"port read timeout")
		if DisplayServer.get_name()=="headless":OS.delay_msec(10)
		await process_frame
	_center()
	if not _check(not f.error and f.capture_ok,"loaded and in range"):return false
	_key(KEY_F)
	await process_frame
	await process_frame
	return _check(f.phase==f.Phase.DESCENT,"pilot hands off to landing control")

func _board(i:int,target:int) -> bool:
	var world=current_scene
	var port=world.get_node("SurfacePort")
	if not _check(port.target==target and not root.disable_3d,"plot leaves pilot on ground"):return false
	var anchor:Vector3=port.anchor
	port.anchor+=Vector3(180,0,0)
	_key(KEY_F)
	await process_frame
	if not _check(not port.handoff,"no remote boarding"):return false
	port.anchor=anchor
	_key(KEY_F)
	if not _check(port.handoff,"board at port "+str(i)+" range "+str(port._range())+" control "+str(port.walker.control)):return false
	if not await _wait_for_scene(Routes.ORBIT):return false
	for frame in 6:await process_frame
	if not _check(current_scene.source==i and current_scene.target==target,"correct flight plan"):return false
	return await _fly(current_scene)
