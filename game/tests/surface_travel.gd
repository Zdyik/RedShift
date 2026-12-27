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
			var board := root.find_child("PlanetRoutes",true,false)
			var status := "between scenes"
			if board and board.get_script() == Routes:
				if board.error: return _check(false,"asset load failed: "+path)
				status = "waiting for input"
				if board.departing:
					status = "loading resources" if board.loader and board.loader.worker.is_alive() else "switching scenes"
			print("Transfer ",path," +",elapsed," ms, ",status)
			report = elapsed+15000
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
		if loading: continue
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
	if not _check(current_scene==scene and not panel.departing,"current world cannot reload"): return false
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
	if not _check(panel.selected==target and not panel.departing,"select before confirming"): return false
	if i == 0: await _picture("planet_routes")
	if i == 1: _click(panel._frame()*Routes.CONFIRM.get_center())
	else: _key(KEY_ENTER)
	if not _check(panel.departing,"transfer confirmed"): return false
	return await _landed(target)

func _run() -> void:
	if change_scene_to_file(Routes.SCENES[0]) != OK or not await _landed(0):
		quit(1)
		return
	var i := 0
	var tour := [1,2,0]
	if DisplayServer.get_name() == "headless": tour.append_array([2,1,0])
	for target in tour:
		if not await _transfer(i,target):
			failed = true
			break
		i = target
	unload_current_scene()
	for tick in 10: await process_frame
	print("SURFACE TRAVEL ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
