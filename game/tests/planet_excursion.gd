extends "res://tests/surface_travel.gd"
## --script res://tests/planet_excursion.gd -- test=flight ch=0 q=2 docked=1
## Real menus, controls and scene transfers. The dock fixture only shortens the approach.
## Append armed=1 to check the pistol and ammunition after docking.
## Append direct=1 to launch from the seat and shorten the return after lock.
## Append free=1 without docked=1 for the title to orbit path.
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

func _interrupt(_game) -> bool:
	Routes.launch(self,3,1)
	await scene_changed
	var f=current_scene
	if not await _fly(f):return false
	if not _check(f.waiting,"reader started"):return false
	unload_current_scene()
	var deadline:=Time.get_ticks_msec()+120000
	while not auto_accept_quit:
		if Time.get_ticks_msec()>deadline:return _check(false,"reader shutdown timeout")
		OS.delay_msec(10)
		await process_frame
	return _check_here(not current_scene and not root.disable_3d and auto_accept_quit,"interrupted transfer cleaned up")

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
	if OS.get_cmdline_user_args().has("free=1"):
		_click(game.planet_panel._frame()*Routes.SET.get_center())
		for frame in 6000:
			await process_frame
			if game.chapter and game.chapter.leg:break
		if not _check_here(game.chapter and game.chapter.leg,"title launches live Kestrel"):return false
		if not await _fly(game.chapter.leg):return false
		return await _landed(0)
	_key(KEY_ESCAPE)
	await process_frame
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
	var route_row := 2 if game._can_change_ship() else 1
	_click(game.menu_root._item_rect(route_row).get_center())
	await process_frame
	if not _check_here(is_instance_valid(game.planet_panel),"pause travel"): return false
	_key(KEY_3)
	await _snap("leave_chapter")
	_key(KEY_ENTER)
	for frame in 3:await process_frame
	if not _check_here(ch.flight_target==2 and ch.on_foot and not paused and not root.disable_3d,"P only sets course"):return false
	_key(KEY_P)
	await process_frame
	_key(KEY_X)
	for frame in 4:await process_frame
	if not _check_here(ch.flight_target<0 and ch.step==step and ch.trip_helm.on and ch.hud.marker==ch.trip_marker,"clear restores story and leaves a usable helm"):return false
	pl.global_position=ch.trip_helm.pos
	pl.face(rad_to_deg(ch.ship.global_basis.get_euler().y)+180.)
	for frame in 4:await process_frame
	_hold(KEY_F,true)
	for frame in 3:await process_frame
	_hold(KEY_F,false)
	if not _check_here(is_instance_valid(game.planet_panel) and game.planet_panel.boarding and paused,"helm opens departures without a plan"):return false
	_key(KEY_ESCAPE)
	for frame in 3:await process_frame
	if not _check_here(not paused and pl.control and ch.flight_target<0 and ch.on_foot,"cancel to the same helm"):return false
	var direct:=OS.get_cmdline_user_args().has("direct=1")
	if direct:
		_hold(KEY_F,true)
		for frame in 4:await process_frame
		_hold(KEY_F,false)
	else:_key(KEY_P)
	await process_frame
	_key(KEY_3)
	_key(KEY_ENTER)
	for frame in 3:await process_frame
	if direct:
		if not _check_here(ch.flight_target==2 and not pl.control and not paused,"launch straight from the helm"):return false
	else:
		if not _check_here(game.cur_interact==ch.trip_helm,"pilot seat interaction "+game.hud.prompt_txt):return false
		_hold(KEY_F,true)
		for frame in 4:await process_frame
		_hold(KEY_F,false)
	for frame in 2600:
		await process_frame
		if ch.leg:break
	if not _check_here(ch.leg!=null and ch.boarded==pl and not ch.on_foot,"real hangar launch"):return false
	_key(KEY_P)
	await process_frame
	_key(KEY_ESCAPE)
	await process_frame
	if not _check_here(not game.paused and ch.leg.target==2,"cancel retarget at helm"):return false
	if not await _fly(ch.leg):return false
	if not await _landed(2):return false
	if not _check_here(current_scene.get_node("SurfacePort").ship_index == game.ship_index, "first landing keeps selected ship"):return false
	var clock:float=ch.t
	if not _check_here(not game.is_inside_tree() and not paused and ch.step==step,"chapter suspended"):return false
	if not await _transfer(2,1):return false
	if not _check_here(current_scene.get_node("SurfacePort").ship_index == game.ship_index, "second landing keeps selected ship"):return false
	_key(KEY_P)
	await process_frame
	var panel=current_scene.overlay.get_node_or_null("PlanetRoutes")
	if not _check_here(is_instance_valid(panel),"plot on Jinglan"): return false
	_key(KEY_R)
	await process_frame
	if not _check_here(panel.selected==3 and ch.t==clock,"R selects station only"):return false
	await _snap("return")
	_click(panel._frame()*Routes.SET.get_center())
	await process_frame
	if not await _board(1,3):return false
	if direct:
		_hold(KEY_SPACE,true)
		for frame in 2000:
			await process_frame
			if current_scene==game and ch.dock_state=="corridor" and ch.dock_t>1.4:break
		_hold(KEY_SPACE,false)
		if not _check_here(current_scene==game and ch.short_hold<0. and ch.dock_state=="corridor","held jump does not skip docking"):return false
		for frame in 5:await process_frame
		_hold(KEY_SPACE,true)
		for frame in 19:await process_frame
		_hold(KEY_SPACE,false)
		for frame in 5:await process_frame
		if not _check_here(ch.short_hold==0. and ch.dock_state=="corridor","short tap cancels the cut"):return false
		_hold(KEY_SPACE,true)
		for frame in 140:
			await process_frame
			if ch.dock_state=="enter" and ch.dock_t>=17.4:break
		_hold(KEY_SPACE,false)
		if not _check_here(ch.dock_state=="enter" and ch.dock_t>=17.4 and ch.vessel.sweep==1. and ch.field_done,"skip to actual landing gear"):return false
	for i in 5600:
		await process_frame
		if current_scene==game and ch.on_foot:break
	if not _check_here(current_scene==game and ch.on_foot and not paused,"relay landing"):return false
	for i in 48:await physics_frame
	_check_here(game.chapter==ch and ch.pl==pl and ch.step==step and ch.vessel.ship_index==game.ship_index,"same player, ship and objective")
	_check_here(root.get_camera_3d()==old_camera,"walk camera retained")
	_check_here([root.use_taa,root.msaa_3d,root.screen_space_aa,root.mesh_lod_threshold]==old_aa,"native screen settings restored")
	if not _check_here(is_instance_valid(rig) and rig==combat.visuals.view and rig.get_parent()==pl.cam,"weapon rig retained"):return false
	if armed:
		_check_here(combat.clip[Cargo.PISTOL]==rounds,"no accidental shot while boarding")
		if not combat.active or combat.weapon!=Cargo.PISTOL:
			_key(KEY_1)
			await create_timer(.85).timeout
		await _mouse(root.size*.5,true)
		await _mouse(root.size*.5,false)
		_check_here(combat.clip[Cargo.PISTOL]==rounds-1,"next click fires exactly once")
		_key(KEY_H)
		await create_timer(.65).timeout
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
	var choice: int = game.hud.choices.find("Flight plan")
	if not _check_here(choice >= 0,"route is offered by the projection"): return false
	await _snap("projection")
	_key(KEY_1+choice)
	for frame in 4: await process_frame
	if not _check_here(is_instance_valid(game.planet_panel),"projection opens flight board"): return false
	_key(KEY_ESCAPE)
	await process_frame
	_check_here(not paused and not ch.busy and not game.hud.dialogue_active(),"cancel restores local controls")
	return true
