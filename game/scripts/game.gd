extends Node
## Game director: title screen, settings, pause, chapter sequencing, interaction, test harness.

const CHAPTERS := ["ch01_cockpit"]

var chapter: Chapter
var chapter_idx := -1
var hud: Hud
var sfx: Sfx
var quality := 2
var sens := 1.0
var invert := false
var volume := 0.8
var fullscreen := false
const Fleet = preload("res://scripts/ship_roster.gd")
var ship_index := 0
var test_mode := ""
var targs := {}
var mouse_delta := Vector2.ZERO
var portraits: Array = []
var paused := false
var ui_mouse := false
var font: Font
var font_b: Font
var font_logo: Font
var theme: Theme
var menu_layer: CanvasLayer
var menu_root: Control
var title_scene: Node3D
const ChapterLoading = preload("res://scripts/chapter_loading.gd")
const FirstChapter = preload("res://scripts/chapters/ch01_cockpit.gd")
var loading: ChapterLoading
var transitioning := false
var hold_t := 0.0
var cur_interact = null
var flow_t := 0.0
var flow_log := []
const StarChart = preload("res://scripts/star_chart.gd")
var chart: StarChart
const PlanetRoutes = preload("res://scripts/planet_routes.gd")
var planet_panel: PlanetRoutes
var launch_target := -1
var directory
var chart_unlocked := false
var chart_target := 3
var chart_pin := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: targs[kv[0]] = kv[1]
	test_mode = targs.get("test", "")
	_inputs()
	sfx = Sfx.new()
	_load_settings()
	if test_mode != "": ship_index = clampi(int(targs.get("airframe",0)),0,Fleet.SHIPS.size()-1)
	font = load("res://assets/fonts/ui.ttf")
	font_b = load("res://assets/fonts/ui_bold.ttf")
	font_logo = load("res://assets/fonts/Poppins-Light.ttf")
	_theme()
	add_child(sfx)
	hud = Hud.new(); hud.game = self; hud.setup_fonts(font, font_b, font_logo); add_child(hud)
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_layer = CanvasLayer.new(); menu_layer.layer = 20; add_child(menu_layer)
	if targs.has("q"): quality = int(targs["q"])
	_apply_settings()
	# These server overrides outlive the scene and its viewport. Release
	# them on both title departures and parked trips, then reapply only
	# the shadow and fog budgets when resuming the same chapter.
	tree_exiting.connect(_restore_project_shadows)
	tree_entered.connect(_apply_chapter_shadows)
	if get_tree().root.has_meta("relay_arrival"):
		get_tree().root.remove_meta("relay_arrival")
		if get_tree().root.has_meta(&"relay_ship"):
			ship_index = get_tree().root.get_meta(&"relay_ship")
			get_tree().root.remove_meta(&"relay_ship")
		launch_target=3
		_prepare_chapter()
		start_chapter(0)
	elif test_mode != "" and targs.has("fromtitle"):
		# test the real path: title screen first, then the chapter (like pressing New Game)
		show_title()
		get_tree().create_timer(1.5).timeout.connect(func(): start_chapter(int(targs.get("ch", "1")) - 1))
	elif test_mode != "" and targs.get("ch", "1") != "0":
		start_chapter(int(targs.get("ch", "1")) - 1)
	else:
		show_title()

func _inputs() -> void:
	var keys := {
		"f": [KEY_W, KEY_UP], "b": [KEY_S, KEY_DOWN], "l": [KEY_A, KEY_LEFT], "r": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT], "jump": [KEY_SPACE], "down": [KEY_CTRL], "interact": [KEY_F], "reload": [KEY_R],
		"item1": [KEY_Q], "item2": [KEY_E], "item3": [KEY_C], "grenade": [KEY_G], "ab1": [KEY_1], "ab2": [KEY_2], "ab3": [KEY_3],
		"cont": [KEY_B], "pause": [KEY_ESCAPE], "advance": [KEY_ENTER], "view": [KEY_V],
		"fine_thrust": [KEY_Z], "flight_profile": [KEY_T],
	}
	for a in keys:
		if not InputMap.has_action(a): InputMap.add_action(a)
		for k in keys[a]:
			var e := InputEventKey.new(); e.physical_keycode = k
			if not InputMap.action_has_event(a, e): InputMap.action_add_event(a, e)
	for a in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT]]:
		if not InputMap.has_action(a[0]): InputMap.add_action(a[0])
		var e := InputEventMouseButton.new(); e.button_index = a[1]
		if not InputMap.action_has_event(a[0], e): InputMap.action_add_event(a[0], e)

func _theme() -> void:
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 20
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, 0.0); sb.content_margin_left = 14; sb.content_margin_right = 14; sb.content_margin_top = 6; sb.content_margin_bottom = 6
	var sh := sb.duplicate(); sh.bg_color = Color(0.93, 0.74, 0.32, 0.12); sh.border_width_left = 3; sh.border_color = Color(0.93, 0.74, 0.32)
	for t in ["Button", "OptionButton", "CheckButton"]:
		theme.set_stylebox("normal", t, sb); theme.set_stylebox("hover", t, sh); theme.set_stylebox("pressed", t, sh); theme.set_stylebox("focus", t, sh)
		theme.set_color("font_color", t, Color(0.88, 0.9, 0.92)); theme.set_color("font_hover_color", t, Color(0.93, 0.74, 0.32)); theme.set_color("font_focus_color", t, Color(0.93, 0.74, 0.32))
	var pn := StyleBoxFlat.new(); pn.bg_color = Color(0.02, 0.03, 0.04, 0.85); pn.border_color = Color(0.93, 0.74, 0.32, 0.4); pn.border_width_left = 1; pn.content_margin_left = 30; pn.content_margin_right = 30; pn.content_margin_top = 24; pn.content_margin_bottom = 24
	theme.set_stylebox("panel", "PanelContainer", pn)
	theme.set_color("font_color", "Label", Color(0.88, 0.9, 0.92))

# ------------------------------------------------------------------ settings
func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		ship_index = clampi(int(c.get_value("s","ship",0)),0,Fleet.SHIPS.size()-1)
		for key in sfx.levels:
			sfx.levels[key] = clampf(c.get_value("audio", key, sfx.levels[key]), 0., 1.)
		sens = c.get_value("s", "sens", 1.0); invert = c.get_value("s", "invert", false)
		quality = c.get_value("s", "quality", 2); volume = c.get_value("s", "volume", 0.8); fullscreen = c.get_value("s", "full", false)

func _save_settings() -> void:
	var c := ConfigFile.new()
	for key in sfx.levels: c.set_value("audio", key, sfx.levels[key])
	c.set_value("s", "lang", Loc.lang); c.set_value("s", "sens", sens); c.set_value("s", "invert", invert)
	c.set_value("s", "quality", quality); c.set_value("s", "volume", volume); c.set_value("s", "full", fullscreen)
	c.set_value("s","ship",ship_index)
	c.save("user://settings.cfg")

func _apply_master_volume() -> void:
	AudioServer.set_bus_mute(0, volume <= 0.)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))

func _set_quality(value: int) -> void:
	quality = clampi(value, 0, 2)
	if test_mode == "": _save_settings()
	_apply_settings()

func _apply_settings() -> void:
	_apply_master_volume()
	if test_mode == "":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	# High: TAA (stable specular, SSR/SSIL/fog denoise) and no MSAA so compositor effects see resolved buffers
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality == 1 else Viewport.MSAA_DISABLED
	get_viewport().use_taa = quality >= 2
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	# Sculpted relief on every hard surface (shaders/relief.gdshaderinc). Depth inside the fittings on High.
	RenderingServer.global_shader_parameter_set("relief_detail", 2.0 if quality >= 2 else 1.0)
	ProjectSettings.set_setting("rendering/lights_and_shadows/contact_shadow/enabled", quality >= 2)
	get_viewport().mesh_lod_threshold = 0.5 if quality >= 2 else 1.0
	_apply_chapter_shadows()
	if not transitioning and chapter is FirstChapter:
		chapter.apply_quality()

func _apply_chapter_shadows() -> void:
	preload("res://scripts/local_air.gd").resolution(quality)
	var filter := RenderingServer.SHADOW_QUALITY_SOFT_HIGH if quality >= 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW
	RenderingServer.directional_shadow_atlas_set_size(8192 if quality >= 2 else (4096 if quality == 1 else 2048), quality < 2)
	RenderingServer.directional_soft_shadow_filter_set_quality(filter)
	RenderingServer.positional_soft_shadow_filter_set_quality(filter)

func _restore_project_shadows() -> void:
	preload("res://scripts/local_air.gd").restore_resolution()
	const DIR := "rendering/lights_and_shadows/directional_shadow/"
	const LOCAL := "rendering/lights_and_shadows/positional_shadow/"
	RenderingServer.directional_shadow_atlas_set_size(
		ProjectSettings.get_setting_with_override(DIR + "size"),
		ProjectSettings.get_setting_with_override(DIR + "16_bits"))
	RenderingServer.directional_soft_shadow_filter_set_quality(ProjectSettings.get_setting_with_override(DIR + "soft_shadow_filter_quality"))
	RenderingServer.positional_soft_shadow_filter_set_quality(ProjectSettings.get_setting_with_override(LOCAL + "soft_shadow_filter_quality"))

# ------------------------------------------------------------------ input
func _pack_open()->bool:
	return chapter and chapter.get("shore") and chapter.shore.cargo and chapter.shore.cargo.menu!=null

func _input(e: InputEvent) -> void:
	if is_instance_valid(planet_panel): return
	if loading and transitioning:
		get_viewport().set_input_as_handled()
		return
	if _pack_open():
		chapter.shore.cargo.handle(e)
		get_viewport().set_input_as_handled()
		return
	if not paused and not transitioning and chapter and chapter.get("shore") and chapter.shore.residents:
		if chapter.shore.residents.handle(e):
			get_viewport().set_input_as_handled()
			return
	if directory:
		get_viewport().set_input_as_handled()
		directory.handle(e)
		return
	if chart:
		get_viewport().set_input_as_handled()
		chart.handle(e)
		return
	if chapter and chapter.get("shore") and chapter.shore.cargo and chapter.shore.cargo.handle(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_P and not transitioning:
		if (menu_root and menu_root.screen in ["pause", "title"]) or (chapter and not paused and not chapter.busy and not hud.dialogue_active() and hud.mode in ["tp","fly"] and not ui_mouse):
			get_viewport().set_input_as_handled()
			open_planets()
			return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_N and not paused and not transitioning and chapter and chapter.get("shore"):
		if chapter.dock_state=="docked" and chapter.shore.explore and hud.mode=="tp" and not chapter.busy and not hud.dialogue_active() and not ui_mouse and chapter.pl and chapter.pl.control:
			get_viewport().set_input_as_handled()
			_open_directory()
			return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_M and not paused and not transitioning:
		if chapter and chapter.get("leg"):return
		if (not chapter and menu_root and menu_root.screen == "title") or (chapter and chart_unlocked and not chapter.busy and hud.mode in ["tp", "fly"] and not hud.dialogue_active() and not ui_mouse):
			get_viewport().set_input_as_handled()
			open_chart()
			return
	if e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or test_mode != ""):
		mouse_delta += e.relative * sens
	if e is InputEventMouseButton and e.pressed and chapter and not paused and not ui_mouse and not transitioning and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and menu_root == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e.is_action_pressed("pause") and chapter and not transitioning and not paused:
		_pause()
	if chapter and not paused and (e.is_action_pressed("advance") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and hud.sub_txt != "" and chapter.mode in ["cine", "none"])):
		hud.advance()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and chapter and not chart and not directory and not _pack_open() and not paused and test_mode == "" and not transitioning:
		_pause()

func _open_directory():
	sfx.play("tablet",-6.)
	var layer:=CanvasLayer.new()
	layer.layer=24
	add_child(layer)
	directory=preload("res://scripts/relay_directory.gd").new()
	directory.ex=chapter.shore.explore
	layer.add_child(directory)
	get_tree().paused=true
	hud.hide()
	set_ui_mouse(true)
	take_mouse()
	directory.closed.connect(func():
		sfx.play("lock",-9.)
		directory=null
		layer.queue_free()
		set_ui_mouse(false)
		take_mouse()
		hud.show()
		get_tree().paused=false)

func _can_visit() -> bool:
	if not chapter: return true
	# During the docking and helm fades the player is being replaced by
	# scene-tree timers. Wait for control to return before parking the chapter.
	if not chapter.has_method("plot_course") or chapter.jumping or chapter.outbound or chapter.opening:return false
	if chapter.dock_state not in ["","docked"] or chapter.returning:return false
	if chapter.leg and not chapter.leg.can_plan():return false
	if chapter.dock_state=="docked" and (not chapter.on_foot or not chapter.pl or not chapter.pl.control):return false
	return not chapter.busy and not hud.dialogue_active() and hud.mode in ["tp","fly"] and hud.fade_target <= 0.0

func route_origin() -> int:return 3
func route_target() -> int:return chapter.flight_target if chapter else -1
func allow_clear() -> bool:return true

func plot_course(id:int) -> void:
	planet_panel=null
	if chapter:
		_resume()
		chapter.plot_course(id)
	else:
		launch_target=id
		start_chapter(0)

# A cancelled trip goes back to the menu or gameplay that opened it.
func open_planets() -> void:
	if not _can_visit() or transitioning or chart or directory or is_instance_valid(planet_panel): return
	var from_play := not paused and chapter != null
	if from_play: _pause()
	if not menu_root: return
	menu_root.hide()
	planet_panel = PlanetRoutes.new()
	planet_panel.director = self
	planet_panel.cancelled.connect(func():
		planet_panel = null
		if from_play: _resume()
		else: menu_root.show())
	menu_layer.add_child(planet_panel)

func open_chart(archive := false, progress := 0, on_close := Callable()) -> void:
	if chart or transitioning or paused: return
	var old_mouse := ui_mouse
	var overlay := CanvasLayer.new()
	overlay.layer = 24
	add_child(overlay)
	chart = StarChart.new()
	chart.game = self
	chart.archive = archive
	chart.progress = progress
	chart.selected = chart_target
	overlay.add_child(chart)
	get_tree().paused = true
	hud.visible = false
	menu_layer.visible = false
	set_ui_mouse(true)
	take_mouse()
	chart.closed.connect(func(stage: int, read_log: bool):
		chart_target = chart.selected
		# A Forward+ viewport teardown can stall while the title loader is
		# uploading ship models. Restore input now, retire the 3D world later.
		if loading and not loading.prepared:
			overlay.hide()
			chart.set_process(false)
			chart.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			loading.staging_finished.connect(overlay.queue_free, CONNECT_ONE_SHOT)
		else:
			overlay.queue_free()
		chart = null
		hud.visible = true
		menu_layer.visible = true
		set_ui_mouse(old_mouse)
		take_mouse()
		get_tree().paused = false
		if on_close.is_valid(): on_close.call(stage, read_log)
	)

func take_mouse() -> Vector2:
	var d := mouse_delta
	mouse_delta = Vector2.ZERO
	if invert: d.y = -d.y
	return d

func set_ui_mouse(on: bool) -> void:
	ui_mouse = on
	if test_mode != "": return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED

# ------------------------------------------------------------------ chapters
func _prepare_chapter() -> void:
	if loading or targs.has("view") or DisplayServer.get_name() == "headless": return
	loading = ChapterLoading.new()
	loading.quality = quality
	menu_layer.add_child(loading)

func start_chapter(i: int) -> void:
	if transitioning: return
	transitioning = true
	if chapter and (test_mode == "" or targs.has("fromtitle")):
		chapter.process_mode = Node.PROCESS_MODE_DISABLED
		_prepare_chapter()
	# The HUD keeps running during a transition. Retire old dialogue callbacks
	# before the first await so they cannot act on the departing chapter.
	hud.reset()
	hud.show()
	sfx.silence()
	sfx.drive()
	_clear_menu()
	hud.fade_target = 1.0
	if loading:
		await loading.begin(quality)
	if title_scene:
		title_scene.queue_free()
		title_scene = null
		if loading: await get_tree().process_frame
	if chapter:
		if not loading: await get_tree().create_timer(0.9, true, false, true).timeout
		chapter.queue_free(); chapter = null
		await get_tree().process_frame
	chapter_idx = i
	var scr: GDScript = FirstChapter if i == 0 else load("res://scripts/chapters/%s.gd" % CHAPTERS[i])
	if targs.has("view"): scr = load("res://scripts/viewer.gd")
	chapter = scr.new()
	chapter.game = self; chapter.hud = hud
	chapter.process_mode = Node.PROCESS_MODE_DISABLED if loading else Node.PROCESS_MODE_PAUSABLE
	add_child(chapter)
	_add_bounce_gi(chapter)
	await chapter.setup()
	if loading: await loading.step(0.95, "PREPARING FLIGHT" if loading.cache.shader_hit else "COMPILING SHADERS")
	RenderFx.apply(chapter, chapter.render_opts())
	if chapter is FirstChapter and launch_target < 0:
		await chapter.prepare_shore(loading)
	if chapter is FirstChapter:
		chapter.apply_quality()
	if loading:
		await loading.step(0.96)
		await loading.reveal(chapter)
		loading.queue_free()
		loading = null
		mouse_delta = Vector2.ZERO
		chapter.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud.mode = chapter.mode
	paused = false
	get_tree().paused = false
	set_ui_mouse(chapter.mode == "map")
	await get_tree().process_frame
	hud.fade = 1.0; hud.fade_target = 0.0
	if launch_target>=0:
		if launch_target==3:chapter.relay_entry()
		else:chapter.plot_course(launch_target)
		launch_target=-1
	else:hud.show_card(Loc.t("chapter") % _num(i + 1), chapter.chapter_name(), chapter.time_away())
	transitioning = false

func _num(n: int) -> String:
	return str(n)

func next_chapter() -> void:
	if chapter_idx + 1 < CHAPTERS.size():
		start_chapter(chapter_idx + 1)
	else:
		_credits()

func _credits() -> void:
	if test_mode == "flow":
		print("FLOW OK ", flow_log)
		# Tear down active audio players before the headless driver shuts down.
		var tree := get_tree()
		tree.process_frame.connect(tree.quit, CONNECT_ONE_SHOT)
		queue_free()
		return
	transitioning = true
	hud.fade_target = 1.0
	await get_tree().create_timer(1.5).timeout
	if chapter: chapter.queue_free(); chapter = null
	hud.reset(); hud.mode = "none"
	sfx.drive()
	sfx.scene("title", "orbit", "")
	hud.show_card("", Loc.t("credits").split("\n")[0], Loc.t("credits").split("\n")[2])
	hud.fade_target = 0.0
	await get_tree().create_timer(6.0).timeout
	transitioning = false
	show_title()

# ------------------------------------------------------------------ per-frame
func _process(delta: float) -> void:
	if loading and transitioning: return
	if chart or directory or is_instance_valid(planet_panel) or _pack_open(): return
	if test_mode == "shot": _shot(delta)
	if targs.has("lightdump") and shot_t > 5.0 and not has_meta("ld"):
		set_meta("ld", true)
		# audit: every light in the scene with where it is and what it hangs off
		if chapter and chapter.get("pl"): print("PLAYERPOS ", chapter.pl.global_position)
		for l in get_tree().root.find_children("*", "Light3D", true, false):
			var lt: Light3D = l
			if not lt.is_visible_in_tree(): continue
			var rng := 0.0
			if lt is OmniLight3D: rng = (lt as OmniLight3D).omni_range
			elif lt is SpotLight3D: rng = (lt as SpotLight3D).spot_range
			print("LIGHT ", lt.get_class(), " | ", str(lt.get_parent().name), "/", lt.name, " | pos ", lt.global_position.snappedf(0.1), " | e ", snappedf(lt.light_energy, 0.01), " r ", snappedf(rng, 0.1), " sh ", lt.shadow_enabled, " col ", lt.light_color.to_html(false))
	if chapter == null or paused or transitioning:
		if test_mode == "flow" and chapter and not transitioning: _flow(delta)
		return
	# heading for compass
	var cam := get_viewport().get_camera_3d()
	if cam:
		var f := -cam.global_transform.basis.z
		hud.heading = fposmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)
		if hud.marker != null:
			var mp: Vector3 = hud.marker.pos
			var behind := cam.is_position_behind(mp)
			var sp := cam.unproject_position(mp)
			if behind:
				# mirror through the screen centre so the edge arrow points the right way
				var vs := get_viewport().get_visible_rect().size
				sp = vs - sp
				sp = vs * 0.5 + (sp - vs * 0.5).normalized() * vs.length()
			hud.marker_screen = sp
			hud.marker_behind = behind
	if not chapter.get("leg"):_interact(delta)
	if test_mode == "flow": _flow(delta)

func _interact(delta: float) -> void:
	hud.prompt_txt = ""; hud.prompt_prog = -1.0
	if hud.dialogue_active() and Input.is_action_just_pressed("interact"):
		hud.advance()
		return
	if chapter.player == null or chapter.busy or hud.dialogue_active(): return
	if chapter.get("shore") and chapter.shore.cargo:
		if chapter.shore.cargo.delay>0. or chapter.shore.cargo.combat.recovery>0.:return
	var pp := chapter.player.global_position
	var cam := get_viewport().get_camera_3d()
	var best = null; var bd := 1e9
	for it in chapter.interactables:
		if not it.on: continue
		if it.has("guide") and it.guide.incapacitated():continue
		var d: float = pp.distance_to(it.pos)
		if d > it.r: continue
		if cam:
			var to: Vector3 = (it.pos - cam.global_position).normalized()
			if to.dot(-cam.global_transform.basis.z) < 0.35 and d > 1.2: continue
			if it.has("person"):
				# Aim between nearby patrons and let the player select the one in view.
				var aim:=to.dot(-cam.global_transform.basis.z)
				d+=clampf((1.-aim)*14.,0.,4.)
				if not chapter.shore.residents.can_reach(it.person,pp):continue
				var tracked:Dictionary=chapter.shore.explore.target
				if aim>.89 and tracked.has("arcade") and tracked.person==it.person:d-=1.45
		if d < bd: bd = d; best = it
	if best != cur_interact: hold_t = 0.0
	cur_interact = best
	if best == null: return
	# live prompt text (e.g. "Lower ramp" / "Raise ramp") when the interactable provides one
	hud.prompt_txt = (best.label_fn as Callable).call() if best.has("label_fn") else Loc.t(best.key)
	if best.hold > 0.0:
		if Input.is_action_pressed("interact"):
			hold_t += delta
			if hold_t >= best.hold:
				hold_t = 0.0
				if not best.get("repeat", false): best.on = false
				best.cb.call()
		else: hold_t = maxf(0.0, hold_t - delta * 2.0)
		hud.prompt_prog = hold_t / best.hold
	elif Input.is_action_just_pressed("interact"):
		if not best.get("repeat", false): best.on = false
		best.cb.call()

# ------------------------------------------------------------------ test harness
var shot_t := 0.0
var shot_steps := 0
func _shot(delta: float) -> void:
	shot_t += delta
	for pair in [["simv", "view", 1.0], ["simdock", "interact", 1.5]]:
		if targs.has(pair[0]):
			var at: float = targs.get(pair[0]).to_float() if str(targs.get(pair[0])) != "" and str(targs.get(pair[0])).is_valid_float() else pair[2]
			if shot_t > at and shot_t - delta <= at:
				var e1 := InputEventAction.new(); e1.action = pair[1]; e1.pressed = true; Input.parse_input_event(e1)
			if shot_t > at + 0.1 and shot_t - delta <= at + 0.1:
				var e2 := InputEventAction.new(); e2.action = pair[1]; e2.pressed = false; Input.parse_input_event(e2)
	if targs.has("simf") and chapter and chapter.player:
		var pl = chapter.player
		if shot_t > 1.0 and shot_t - delta <= 1.0:
			if chapter.interactables.size() > 0: pl.global_position = chapter.interactables[0].pos + Vector3(0, 0.05, 1.5)
			print("SIM tp ", pl.global_position)
		if shot_t > 2.0 and shot_t - delta <= 2.0:
			var ev := InputEventAction.new(); ev.action = "interact"; ev.pressed = true; Input.parse_input_event(ev)
		if shot_t > 2.1 and shot_t - delta <= 2.1:
			var ev := InputEventAction.new(); ev.action = "interact"; ev.pressed = false; Input.parse_input_event(ev)
			print("SIM pressed F, dialogue ", hud.dialogue_active(), " busy ", chapter.busy)
		if shot_t > 20.0 and shot_t - delta <= 20.0:
			print("SIM after dlg active ", hud.dialogue_active(), " busy ", chapter.busy, " sub '", hud.sub_txt, "' ctrl ", pl.get("control"), " step ", chapter.step, " paused ", get_tree().paused)
			Input.action_press("b"); set_meta("p0", pl.global_position)
		if shot_t > 22.0 and shot_t - delta <= 22.0:
			print("SIM moved ", pl.global_position.distance_to(get_meta("p0")))
			Input.action_release("b")
	var steps := int(targs.get("steps", "0"))
	if chapter and shot_steps < steps and shot_t > 0.5 + shot_steps * 0.6 and not chapter.busy and not hud.dialogue_active():
		chapter.skip_step(); shot_steps += 1
	if targs.has("campos") and chapter:
		var c := get_viewport().get_camera_3d()
		if not targs.has("camrel"):
			if not has_meta("dbgcam"):
				var dc := Camera3D.new(); dc.far = 200000.0; dc.fov = 50.0; add_child(dc); set_meta("dbgcam", dc)
			c = get_meta("dbgcam"); c.current = true
		var pv: PackedStringArray = str(targs["campos"]).split(","); var lv: PackedStringArray = str(targs["camlook"]).split(",")
		var par: Node3D = chapter.player if targs.has("camrel") else chapter
		var p := par.to_global(Vector3(float(pv[0]), float(pv[1]), float(pv[2])))
		var l := par.to_global(Vector3(float(lv[0]), float(lv[1]), float(lv[2])))
		c.global_position = p; c.look_at(l, Vector3.UP)
	if targs.has("nohud"): hud.visible = false
	if targs.has("menu") and shot_t > 1.5 and shot_t - delta <= 1.5:
		match str(targs["menu"]):
			"pause": _pause()
			"settings": _settings_menu(show_title)
			"chapters": _chapter_menu()
	if hud.sub_txt != "" and targs.has("keep_sub"): hud.sub_t = 0.6; hud.sub_len = 9.0
	if targs.has("seq"):
		# several frames from one run: seq=t1,t2,... -> shot_00.png, shot_01.png ...
		var ts: PackedStringArray = str(targs["seq"]).split(",")
		for i in ts.size():
			var at := float(ts[i])
			if shot_t >= at and shot_t - delta < at:
				var im := get_viewport().get_texture().get_image()
				var base: String = str(targs.get("shot", "/tmp/shot.png")).get_basename()
				im.save_jpg("%s_%02d.jpg" % [base, i], 0.88)
				print("SEQ ", i, " t ", snappedf(shot_t, 0.01))
		if shot_t > float(ts[ts.size() - 1]) + 0.05:
			print("SHOT seq done"); get_tree().quit()
		return
	if shot_t > float(targs.get("t", "4")):
		var img := get_viewport().get_texture().get_image()
		img.save_png(targs.get("shot", "/tmp/shot.png"))
		print("SHOT saved ", targs.get("shot", ""))
		OS.kill(OS.get_process_id())

func _flow(delta: float) -> void:
	flow_t += delta
	if chapter.finished: return
	if flow_t > 1.2:
		flow_t = 0.0
		if not chapter.busy and not hud.dialogue_active():
			print("FLOW ch%d step%d %s" % [chapter_idx + 1, chapter.step, str(chapter.get("dock_state")) if chapter.get("dock_state") != null else ""])
			chapter.skip_step()
	if chapter.t > 150.0:
		print("FLOW TIMEOUT ch%d step %d" % [chapter_idx + 1, chapter.step])
		get_tree().quit(1)

# ------------------------------------------------------------------ menus
func _clear_menu() -> void:
	if menu_root: menu_root.hide()
	for c in menu_layer.get_children():
		if c != loading: c.queue_free()
	menu_root = null

func _vbox(parent: Control, sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); parent.add_child(v)
	return v

func _btn(parent: Control, txt: String, cb: Callable, size := 24) -> Button:
	var b := Button.new(); b.text = txt; b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func(): sfx.play("select"); cb.call())
	b.mouse_entered.connect(func(): sfx.play("blip", -14.0))
	parent.add_child(b)
	return b

func _new_menu(kind: String, blur := false) -> UiMenu:
	_clear_menu()
	var m := UiMenu.new(); m.game = self; m.screen = kind
	menu_root = m
	menu_layer.add_child(m)
	if blur: m.with_blur(0.5)
	return m

func show_title() -> void:
	_clear_menu()
	if chapter:
		# Unpausing runs another frame before queue_free. Stop the outgoing
		# chapter from writing cockpit prompts back into the cleared HUD.
		chapter.process_mode = Node.PROCESS_MODE_DISABLED
		chapter.queue_free()
		chapter = null
		cur_interact = null
		hold_t = 0.0
	hud.show(); hud.reset(); hud.mode = "menu"; hud.fade_target = 0.0
	hud.card_t = -1.0
	hud.flash = 0.0
	get_tree().paused = false; paused = false
	ui_mouse = true
	if test_mode == "": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if title_scene == null:
		title_scene = load("res://scripts/title_scene.gd").new()
		title_scene.game = self
		add_child(title_scene)
	sfx.drive()
	sfx.scene("title", "orbit", "")
	var m := _new_menu("title")
	_prepare_chapter()
	m.set_items([
		{"label": Loc.t("m_new"), "desc": "Start the voyage from Chapter 1: a courier run to the High Council relay.", "cb": func(): start_chapter(0)},
		{"label": "Free flight", "desc": "Plot a course and pilot your ship from relay orbit.  [P]", "cb": open_planets},
		{"label": Loc.t("m_chapters"), "desc": "Replay any chapter of the vertical slice.", "cb": _chapter_menu},
		{"label": "Star map", "desc": "Browse the High Council relay and three nearby worlds.  [M]", "cb": open_chart},
		{"label": Loc.t("m_settings"), "desc": "Controls, graphics quality, audio and display.", "cb": func(): _settings_menu(show_title)},
		{"label": "Fleet   /   "+Fleet.title(ship_index), "desc": "Choose your ship for Chapter 1.", "cb": _fleet_menu},
		{"label": Loc.t("m_quit"), "desc": "Return to the desktop.", "cb": _quit_title},
	])

func _quit_title() -> void:
	if transitioning: return
	transitioning = true
	menu_root.set_process_input(false)
	# Quit can be selected in the same frame as the final button sound.
	# Let the mixer retire those playbacks before the scene tree goes away.
	for player in sfx.get_children():
		if player is AudioStreamPlayer or player is AudioStreamPlayer3D:
			player.stop()
	var tree := get_tree()
	var period := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	var until := Time.get_ticks_msec() + clampi(ceili(3000.0 * period), 80, 250)
	while Time.get_ticks_msec() < until:
		await tree.process_frame
	tree.quit()

func _chapter_menu() -> void:
	var m := _new_menu("chapters", title_scene != null and chapter == null)
	var list := []
	for i in CHAPTERS.size():
		# Opening the menu must not block on the threaded chapter load.
		var nm := Loc.t("c%d_name" % (i + 1))
		var idx := i
		list.append({"label": nm, "cb": func(): start_chapter(idx)})
	m.set_items(list)
	m.back_cb = show_title

func _mix_slider(key: StringName, label: String, desc: String) -> Dictionary:
	return {"label": label, "kind": "slider", "fmt": "pct", "lo": 0.0, "hi": 1.0, "step": 0.05,
		"get": func(): return sfx.levels[key],
		"set": func(v): sfx.levels[key] = v; sfx.volume_update(); _save_settings(),
		"desc": desc}

func _settings_menu(back: Callable) -> void:
	var m := _new_menu("settings", true)
	m.back_cb = back
	var gameplay := func():
		m.set_items([
			{"label": Loc.t("s_sens"), "kind": "slider", "lo": 0.2, "hi": 3.0, "step": 0.05, "get": func(): return sens, "set": func(v): sens = v; _save_settings(), "desc": "How far the camera turns per unit of mouse movement."},
			{"label": Loc.t("s_invert"), "kind": "toggle", "get": func(): return invert, "set": func(v): invert = v; _save_settings(), "desc": "Invert vertical look and flight pitch."},
		])
	var graphics := func():
		m.set_items([
			{"label": Loc.t("s_quality"), "kind": "choice", "opts": [Loc.t("q_low"), Loc.t("q_med"), Loc.t("q_high")], "get": func(): return quality, "set": _set_quality, "desc": "High adds contact shadows, indirect lighting, bay reflections and TAA. Medium reduces shadow resolution. Low disables volume fog and screen-space effects."},
			{"label": Loc.t("s_full"), "kind": "toggle", "get": func(): return fullscreen, "set": func(v): fullscreen = v; _save_settings(); _apply_settings(), "desc": "Exclusive fullscreen at the desktop resolution."},
		])
	var audio := func():
		m.set_items([
			{"label": Loc.t("s_volume"), "kind": "slider", "fmt": "pct", "lo": 0.0, "hi": 1.0, "step": 0.05, "get": func(): return volume, "set": func(v): volume = v; _save_settings(); _apply_master_volume(), "desc": "Overall level for music, ambience, effects and dialogue."},
			_mix_slider(Sfx.MUSIC, "Music", "The title theme, flight score and district music."),
			_mix_slider(Sfx.AMBIENCE, "Ambience", "Air systems, crowds, water and weather."),
			_mix_slider(Sfx.FX, "Effects", "Footsteps, vehicles, gear and interface sounds."),
			_mix_slider(Sfx.VOICE, "Dialogue", "Crew, residents, ship AI and archive readings. Subtitles stay on."),
		])
	m.tabs = [["Gameplay", gameplay], ["Graphics", graphics], ["Audio", audio]]
	gameplay.call()

func _pause() -> void:
	paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause_menu()

func _can_change_ship() -> bool:
	if not chapter: return title_scene != null
	if chapter_idx != 0 or not ("dock_state" in chapter) or not paused: return false
	if chapter.dock_state != "docked" or not chapter.on_foot or not chapter.pl: return false
	if chapter.busy or hud.dialogue_active() or not chapter.pl.control: return false
	var st: Station = chapter.station
	if st.on_street or (st.service and st.service.flight_reserved): return false
	var p := st.to_local(chapter.pl.global_position)
	return absf(p.x) < Station.HALL_X and p.y < Station.HALL_Y0+30. and p.z > Station.HALL_Z0 and p.z < Station.HALL_Z1

func _fleet_menu() -> void:
	if not _can_change_ship(): return
	_clear_menu()
	var fleet := preload("res://scripts/fleet_menu.gd").new()
	fleet.game = self
	menu_root = fleet
	menu_layer.add_child(fleet)

func _pause_menu() -> void:
	var m := _new_menu("pause", true)
	var choices := [
		{"label": Loc.t("m_resume"), "cb": _resume},
		{"label": "Flight plan", "desc": "Fly a route and return to the relay.  [P]" if _can_visit() else "Available when flight or walking controls return.", "cb": open_planets, "enabled": _can_visit()},
		{"label": Loc.t("m_settings"), "cb": func(): _settings_menu(_pause_menu)},
		{"label": Loc.t("m_restart"), "cb": func(): _clear_menu(); paused = false; get_tree().paused = false; start_chapter(chapter_idx)},
		{"label": Loc.t("m_title"), "cb": func(): paused = false; show_title()},
	]
	if _can_change_ship(): choices.insert(1,{"label":"Fleet   /   Bay 03","cb":_fleet_menu})
	m.set_items(choices)
	m.back_cb = _resume

func _resume() -> void:
	_clear_menu()
	take_mouse()
	# A held Resume click still reaches the polling weapon controller.
	if chapter and chapter.get("shore") and chapter.shore.cargo:
		var bag = chapter.shore.cargo
		bag.combat.wait_release = true
		bag.combat.queued_press = false
		bag.combat.trigger_held = false
		bag.toss = -1
	paused = false
	get_tree().paused = false
	if not ui_mouse and test_mode == "": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif ui_mouse: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Dynamic one-bounce GI from the C++ extension (bin/redshift_lighting.gdextension). Optional: the game
## runs without it. Lights join by being in the "gi_source" group.
func _add_bounce_gi(ch: Node) -> void:
	if targs.has("nogi") or not ClassDB.class_exists("BounceLightRig"): return
	var rig: Node3D = ClassDB.instantiate("BounceLightRig")
	rig.name = "BounceGI"
	if chapter_idx == 0 and not targs.has("view"):
		# Bay 3 and the two ship decks share a dense collision world. Budget
		# the physics ray queries per step, including catch-up steps. Keep
		# all four bounce clusters and the native temporal smoothing.
		rig.set("cull_distance", 45.0)
		var preset := clampi(quality, 0, 2)
		rig.set("max_sources", [4, 6, 8][preset])
		rig.set("rays_per_source", [12, 16, 20][preset])
	else:
		rig.set("max_sources", 10 if quality == 0 else 16)
		rig.set("rays_per_source", 40 if quality == 0 else 64)
	rig.set("vpls_per_source", 4)
	rig.set("bounce", 1.3)
	rig.set("max_distance", 45.0)
	ch.add_child(rig)
	if targs.has("gidbg"):
		get_tree().create_timer(7.0).timeout.connect(func(): print("GI vpls ", rig.call("get_vpl_count"), " sources ", get_tree().get_nodes_in_group("gi_source").size()))
