extends "res://tests/surface_travel.gd"
## --script res://tests/planet_excursion.gd -- test=flight ch=0 q=2 docked=1
## Real menus, controls and scene transfers. The dock fixture only shortens the approach.
## Append armed=1 to keep a drawn pistol across the transfer, hold the
## Resume button, and check that only the subsequent shot spends ammo.
## Append interrupt=1 for a separate unload test during resource loading.
const Cargo = preload("res://scripts/cargo_list.gd")
const TITLE := "res://scenes/main.tscn"
const OUT := "res://../qa/evidence/routes/"

func _check_here(ok: bool, what: String) -> bool:
	if ok: print("OK ", what)
	return _check(ok,what)

func _snap(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	_check(root.get_texture().get_image().save_jpg(dir+label+".jpg",.96)==OK,"save "+label)

func _menu() -> bool:
	if not await _wait_for_scene(TITLE): return false
	for i in 2400:
		await process_frame
		if current_scene and current_scene.scene_file_path == TITLE and current_scene.get("menu_root"):
			if current_scene.menu_root.screen == "title":
				for frame in 45: await process_frame
				return true
	return _check(false,"title timeout")

func _run() -> void:
	var ok := await _tour()
	if current_scene and current_scene.scene_file_path==TITLE:
		for p in current_scene.sfx.get_children():
			if p is AudioStreamPlayer:
				p.stop()
				p.stream = null
	if current_scene: unload_current_scene()
	paused = false
	for i in 15: await process_frame
	print("EXCURSION ", "PASS" if ok and not failed else "FAIL")
	quit(0 if ok and not failed else 1)

func _mouse(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	Input.parse_input_event(event)
	for i in 4: await process_frame

func _interrupt(game) -> bool:
	_key(KEY_P)
	await process_frame
	if not _check_here(is_instance_valid(game.planet_panel),"open before interrupt"): return false
	_key(KEY_2)
	_key(KEY_ENTER)
	for tick in 30:
		await process_frame
		if not is_instance_valid(game.planet_panel): break
		if game.planet_panel.loader and game.planet_panel.loader.worker.is_alive():
			var task: Node = game.planet_panel.loader
			var deadline := Time.get_ticks_msec()+90000
			unload_current_scene()
			while is_instance_valid(task):
				if Time.get_ticks_msec()>deadline: return _check(false,"reader shutdown timeout")
				if DisplayServer.get_name()=="headless": OS.delay_msec(10)
				await process_frame
			return _check_here(not current_scene and not root.disable_3d and auto_accept_quit,"interrupted transfer cleaned up")
	return _check(false,"missed active reader")

func _tour() -> bool:
	if change_scene_to_file(TITLE) != OK or not await _menu(): return false
	var game = current_scene
	if OS.get_cmdline_user_args().has("interrupt=1"): return await _interrupt(game)
	await _snap("title")
	_click(game.menu_root._item_rect(1).get_center())
	await process_frame
	if not _check_here(is_instance_valid(game.planet_panel),"visible title entry"): return false
	_key(KEY_2)
	_check_here(game.planet_panel.selected == 1,"select Jinglan")
	await _snap("jinglan")
	_key(KEY_ESCAPE)
	await process_frame
	if not _check_here(game.menu_root.visible and not game.planet_panel,"cancel to title"): return false
	_key(KEY_M)
	await process_frame
	if not _check_here(game.chart != null,"open system chart"): return false
	await _snap("chart")
	_key(KEY_P)
	await process_frame
	if not _check_here(game.planet_panel != null and game.chart == null,"chart travel"): return false
	_key(KEY_1)
	await _snap("vesper")
	_click(game.planet_panel._frame()*Routes.CONFIRM.get_center())
	if not await _landed(0): return false
	_key(KEY_P)
	await process_frame
	var panel = current_scene.hud.get_node_or_null("PlanetRoutes")
	if not _check_here(is_instance_valid(panel),"P opens directly on Vesper"): return false
	_key(KEY_3)
	await _snap("brumere")
	_key(KEY_R)
	if not await _menu(): return false
	game = current_scene
	_check_here(not paused and game.chapter==null,"return to title with no leftover chapter")
	_click(game.menu_root._item_rect(0).get_center())
	for frame in 6000:
		await process_frame
		if not game.transitioning and game.chapter and game.chapter.shore and game._can_visit(): break
	if not _check_here(game.chapter!=null and game.chapter.shore!=null and game._can_visit(),"docked chapter ready"): return false
	for i in 40: await physics_frame
	var ch = game.chapter
	var pl = ch.pl
	var armed := OS.get_cmdline_user_args().has("armed=1")
	var combat = ch.shore.cargo.combat
	if armed:
		await create_timer(1.2).timeout
		_key(KEY_1)
		await create_timer(.85).timeout
		if not _check_here(combat.active and combat.weapon == Cargo.PISTOL,"pistol equipped before excursion"): return false
	var rounds: int = combat.clip[Cargo.PISTOL]
	var rig = combat.visuals.view
	var step: int = ch.step
	var where: Vector3 = pl.global_position
	var old_camera := root.get_camera_3d()
	var old_aa := [root.use_taa,root.msaa_3d,root.screen_space_aa,root.mesh_lod_threshold]
	await _snap("before")
	_key(KEY_P)
	await process_frame
	if not _check_here(paused and is_instance_valid(game.planet_panel),"direct trip from play"): return false
	_key(KEY_ESCAPE)
	await process_frame
	if not _check_here(not paused and not game.planet_panel,"cancel back to play"): return false
	_key(KEY_ESCAPE)
	await process_frame
	if not _check_here(paused and game.menu_root.screen=="pause","pause menu"): return false
	for i in 30: await process_frame
	_click(game.menu_root._item_rect(1).get_center())
	await process_frame
	if not _check_here(is_instance_valid(game.planet_panel),"pause travel"): return false
	_key(KEY_3)
	await _snap("leave_chapter")
	var clock: float = ch.t
	_key(KEY_ENTER)
	if not _check_here(game.planet_panel.departing,"departure to Brumere confirmed"): return false
	if not await _landed(2): return false
	_check_here(not game.is_inside_tree() and not paused and ch.t==clock,"chapter suspended")
	if not await _transfer(2,1): return false
	_key(KEY_P)
	await process_frame
	panel = current_scene.overlay.get_node_or_null("PlanetRoutes")
	if not _check_here(is_instance_valid(panel),"direct return desk on Jinglan"): return false
	await _snap("return")
	_click(panel._frame()*Routes.RETURN.get_center())
	for i in 480:
		await process_frame
		if current_scene==game: break
	if not _check_here(current_scene==game and paused and game.menu_root.visible,"chapter pause restored"): return false
	_check_here(game.chapter==ch and ch.pl==pl and ch.t==clock and ch.step==step,"same player, time and objective")
	_check_here(root.get_camera_3d()==old_camera and pl.global_position.distance_to(where)<.2,"pose and camera retained")
	_check_here([root.use_taa,root.msaa_3d,root.screen_space_aa,root.mesh_lod_threshold]==old_aa,"native screen settings restored")
	if not _check_here(is_instance_valid(rig) and rig==combat.visuals.view and rig.get_parent()==pl.cam,"weapon rig retained"): return false
	if armed:
		# The new menu has to draw once to calculate its scale. parse_input_event
		# expects window pixels, unlike push_input(..., true) above.
		for i in 5: await process_frame
		var resume: Vector2 = root.get_final_transform()*game.menu_root._item_rect(0).get_center()
		await _mouse(resume,true)
		if paused: return _check(false,"Resume did not unpause")
		await create_timer(.32).timeout
		await _mouse(resume,false)
		_check_here(not paused and combat.weapon==Cargo.PISTOL and combat.clip[Cargo.PISTOL]==rounds,"holding Resume does not shoot")
		await create_timer(.5).timeout
		await _mouse(root.size*.5,true)
		await _mouse(root.size*.5,false)
		_check_here(combat.clip[Cargo.PISTOL]==rounds-1,"next click fires exactly once")
		_key(KEY_H)
		await create_timer(.65).timeout
	else:
		_key(KEY_ESCAPE)
	for i in 15: await physics_frame
	_check_here(not paused and ch.t>clock and ch.step==step and pl.is_on_floor(),"walking resumed")
	await _snap("resumed")
	_check_here(not root.has_node("SurfaceVisit") and not game.planet_panel,"no duplicate travel layer")
	# Test the public concourse control as well as the menu path. Start
	# just outside the pedestal so the ordinary proximity query selects it.
	var station: Node3D = ch.station
	pl.global_position = station.to_global(Vector3(0.,-204.93,163.82))
	pl.face(rad_to_deg(station.global_basis.get_euler().y))
	pl.pitch = -6.
	await create_timer(1.6).timeout
	if not _check_here(game.hud.prompt_txt.begins_with("Planet projection"),"standing at the concourse projection"): return false
	game.targs["manual_dialog"] = "1"
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_F
		event.keycode = KEY_F
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	for frame in 3: await process_frame
	var choice: int = game.hud.choices.find("Planet travel")
	if not _check_here(choice >= 0,"route is offered by the projection"): return false
	await _snap("projection")
	_key(KEY_1+choice)
	for frame in 4: await process_frame
	if not _check_here(is_instance_valid(game.planet_panel),"projection opens flight board"): return false
	_key(KEY_ESCAPE)
	await process_frame
	_check_here(not paused and not ch.busy and not game.hud.dialogue_active(),"cancel restores local controls")
	return true
