class_name Hud
extends CanvasLayer
## All in-game HUD drawing (vector, one canvas) plus the dialogue/choice runner.

var game: Node
var cv: Control
var _flight_plate: Control
var _plate_key: Array = []
var _compass: Control
var _compass_heading := INF
var font: Font
var font_b: Font
var font_logo: Font
var location_text:=""
var location_tint:=Color.WHITE
var mode := "tp"

const GOLD := Color(0.93, 0.74, 0.32)
const CYAN := Color(0.36, 0.85, 0.95)
const WHITE := Color(0.92, 0.94, 0.96)
const DIM := Color(0.62, 0.66, 0.7)
const RED := Color(1.0, 0.28, 0.2)

# objectives
var obj_title := ""
var obj_keys: Array = []
var obj_done: Array = []
var side: Array = []             # optional side jobs / finds: [text, done]
var obj_flash := 0.0
var obj_args := {}
var compact_mission := false
var planned_port := ""
# compass / marker / radar
var heading := 0.0                 # degrees, 0 = north (-Z)
var marker = null                  # {pos, label, dist, unit}
var marker_screen = null           # Vector2 or null
var blips: Array = []              # [Vector2 rel (x right, y forward) metres, Color]
var radar_range := 120.0
# subtitles / dialogue
var sub_spk := ""
var sub_txt := ""
var sub_t := 0.0
var sub_len := 0.0
var choices: Array = []
var choice_cb: Callable
var choice_hover := -1
var partner := ""
var seq: Array = []
var seq_done: Callable
var seq_wait := 0.0
var prompt_txt := ""
var prompt_prog := -1.0
var hint := ""
var hint_t := 0.0
# fades / cards
var fade := 1.0
var fade_target := 0.0
var card_a := ""
var card_b := ""
var card_c := ""
var card_t := -1.0
var flash := 0.0
var flash_col := Color.WHITE
var vignette := 0.0
var hitmark := 0.0
var opening_alpha := 0.0
var letterbox := 0.0
var letterbox_target := 0.0
# fp state
var fp := {"hp": 100.0, "o2": 96.0, "ammo": 30, "reserve": 240, "items": [3, 2, 1], "gren": 3, "squad": [1.0, 1.0, 1.0], "reload": 0.0, "ads": 0.0}
# fleet state
var fleet := {"cd": [0.0, 0.0, 0.0], "ready": [true, true, true], "lock": 0.0, "window": 0.0, "target": null, "ghost": null, "label": "", "dist": "", "well": false, "torps": []}
# fly state
var fly := {"throttle": 0.0, "speed": 0.0, "stick": Vector2.ZERO}
var show_weapon := true
var combat_panel: Control

func _ready() -> void:
	Ui.init()
	layer = 10
	_flight_plate = Control.new()
	_flight_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flight_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flight_plate.hide()
	add_child(_flight_plate)
	_flight_plate.draw.connect(_draw_plate)
	_compass = Control.new()
	_compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flight_plate.add_child(_compass)
	_compass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_compass.draw.connect(_draw_compass)
	cv = Control.new()
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cv)
	cv.draw.connect(_draw_hud)

func setup_fonts(f: Font, fb: Font, fl: Font) -> void:
	font = f; font_b = fb; font_logo = fl

func reset() -> void:
	if game and game.sfx: game.sfx.silence()
	partner = ""
	seq_done = Callable()
	choice_cb = Callable()
	seq_wait = 0.
	compact_mission = false
	planned_port = ""
	opening_alpha = 0.0
	fly = {"throttle": 0.0, "speed": 0.0, "stick": Vector2.ZERO}
	obj_title = ""; obj_keys = []; obj_done = []; marker = null; blips = []; side = []
	sub_txt = ""; choices = []; seq = []; prompt_txt = ""; prompt_prog = -1.0; hint = ""
	vignette = 0.0; letterbox_target = 0.0; letterbox = 0.0; show_weapon = true

func set_objectives(title: String, keys: Array) -> void:
	obj_title = title; obj_keys = keys.duplicate(); obj_done = []
	for k in keys: obj_done.append(false)
	obj_flash = 1.0

func check(i: int) -> void:
	if i < obj_done.size(): obj_done[i] = true
	obj_flash = 1.0

func active_index() -> int:
	for i in obj_done.size():
		if not obj_done[i]: return i
	return -1

func show_card(a: String, b: String, c := "") -> void:
	card_a = a; card_b = b; card_c = c; card_t = 0.0

func show_hint(h: String, dur := 7.0) -> void:
	hint = h; hint_t = dur

# ------------------------------------------------------------------ dialogue runner
## seq items: {"s": speaker_key, "k": text_key} | {"choice": [keys], "then": [seqA, seqB...]} | {"call": Callable} | {"wait": secs}
func run(items: Array, done: Callable) -> void:
	seq = items.duplicate()
	seq_done = done
	_next()

func _next() -> void:
	game.sfx.silence()
	sub_txt = ""; choices = []
	if seq.is_empty():
		var d := seq_done
		seq_done = Callable()
		if d.is_valid(): d.call()
		return
	var it: Dictionary = seq.pop_front()
	if it.has("k"):
		sub_spk = Loc.speaker(it.get("s", "")) if it.get("s", "") != "" else ""
		if it.has("who"): sub_spk=it.who
		sub_txt = it.k
		sub_t = 0.0
		sub_len = clampf(Loc.t(it.k).length() * 0.045 + 1.6, 2.2, 9.0)
		if game.test_mode != "" and game.test_mode != "arrival" and not game.targs.has("manual_dialog"):
			sub_len = 0.3
		else:
			var actor: String = it.get("voice", it.get("s", ""))
			var words := Loc.t(it.get("spoken", it.k))
			var duration: float = game.sfx.speak(actor, words)
			if duration > 0.: sub_len = maxf(1.75, duration + .28)
			elif not actor.is_empty(): push_warning("Missing dialogue for %s / %s" % [actor, words])
	elif it.has("choice"):
		choice_hover = -1
		choices = it.choice
		var branches: Array = it.get("then", [])
		choice_cb = func(i: int):
			var b: Array = branches[i] if i < branches.size() else []
			seq = b + seq
			_next()
		game.set_ui_mouse(true)
		if game.test_mode != "" and not game.targs.has("manual_dialog"): _pick(0)
	elif it.has("call"):
		it.call.call()
		_next()
	elif it.has("wait"):
		seq_wait = it.wait
	else:
		_next()

func _pick(i: int) -> void:
	if choices.is_empty(): return
	game.sfx.play("select")
	choices = []
	game.set_ui_mouse(false)
	var respond:=choice_cb
	choice_cb=Callable()
	respond.call(i)

func advance() -> void:
	if not choices.is_empty(): return
	if sub_txt != "":
		if sub_t < 0.4: return
		_next()

func dialogue_active() -> bool:
	return sub_txt != "" or not choices.is_empty() or seq_done.is_valid()

func _input(e: InputEvent) -> void:
	if get_tree().paused: return
	if choices.is_empty(): return
	if e is InputEventKey and e.pressed and not e.echo:
		var n: int = e.keycode - KEY_1
		if n >= 0 and n < choices.size(): _pick(n); get_viewport().set_input_as_handled()
	if e is InputEventMouseMotion:
		choice_hover = _choice_at(e.position)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _choice_at(e.position)
		if i >= 0: _pick(i); get_viewport().set_input_as_handled()

func _choice_at(p: Vector2) -> int:
	for i in choices.size():
		if _choice_rect(i).has_point(p): return i
	return -1

func _process(delta: float) -> void:
	if seq_wait > 0.0 and not get_tree().paused:
		seq_wait -= delta
		if seq_wait <= 0.0: _next()
	if sub_txt != "" and not get_tree().paused:
		sub_t += delta
		if sub_t > sub_len: _next()
	fade = move_toward(fade, fade_target, delta * 1.6)
	letterbox = move_toward(letterbox, letterbox_target, delta * 1.5)
	obj_flash = maxf(0.0, obj_flash - delta * 0.8)
	flash = maxf(0.0, flash - delta * 2.5)
	hitmark = maxf(0.0, hitmark - delta * 4.0)
	vignette = maxf(0.0, vignette - delta * 0.8)
	hint_t -= delta
	if card_t >= 0.0:
		card_t += delta
		if card_t > 6.0: card_t = -1.0
	_refresh_plate()
	cv.queue_redraw()

# The compact mission text, compass graduations and keycaps are relatively
# expensive to shape. Retain their canvas commands while the inputs match.
# All moving symbols, including the actual bearing, stay on the live layer.
func _refresh_plate() -> void:
	if not (mode == "fly" and compact_mission and partner.is_empty() and not Input.is_key_pressed(KEY_TAB)):
		if _flight_plate.visible:
			_flight_plate.hide()
			_plate_key.clear()
			_compass_heading = INF
		return
	var active := active_index()
	# A turn scrolls the scale without shaping the objectives and keycaps again.
	if heading != _compass_heading or _plate_key.is_empty() or _plate_key[0] != cv.size:
		_compass_heading = heading
		_compass.queue_redraw()
	var key := [cv.size, Loc.lang, obj_title, active, _obj_text(active) if active >= 0 else "",
		planned_port, obj_flash, fly.get("departing", false), fly.get("view_allowed", true),
		fly.get("profile_allowed",false), fly.get("combat",false), fly.get("profile_motion",false)]
	if key == _plate_key: return
	_plate_key = key
	_flight_plate.show()
	_flight_plate.queue_redraw()

func _draw_plate() -> void:
	var foreground := cv
	cv = _flight_plate
	K = cv.size.y / 1080.0
	_draw_objectives(cv.size)
	_draw_flight_keys(cv.size)
	cv = foreground

func _draw_compass() -> void:
	var foreground := cv
	cv = _compass
	K = cv.size.y / 1080.0
	_draw_scale(cv.size)
	cv = foreground

# ------------------------------------------------------------------ drawing (REDSHIFT UI v2)
# Everything is laid out in 1080p design pixels and multiplied by K.
var K := 1.0
var marker_behind := false
var _t := 0.0

func _v(x: float, y: float) -> Vector2: return Vector2(x, y) * K

func _txt(p: Vector2, s: String, size: int, col: Color, f: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, shadow := true) -> void:
	Ui.text(cv, p, s, size * K, col, f if f else Ui.body, align, w, 0.55 if shadow else 0.0)

func _txt_w(s: String, size: int, f: Font = null) -> float:
	return Ui.tw(s, size * K, f if f else Ui.body)

func _draw_hud() -> void:
	var s := cv.size
	K = s.y / 1080.0
	_t = Time.get_ticks_msec() / 1000.0
	var visor := mode=="tp" and is_instance_valid(combat_panel) and combat_panel.visible
	var armed: bool = visor and combat_panel.c.weapon>=0
	var alert: bool = visor and combat_panel.c.patrol.alarm>0.
	if mode != "none" and mode != "cine" and mode != "menu" and partner=="":
		if not _flight_plate.visible:
			if not (armed or alert) or Input.is_key_pressed(KEY_TAB): _draw_objectives(s)
			if mode != "fleet" and mode != "map": _draw_scale(s)
		if mode != "fleet" and mode != "map": _draw_bearing(s)
		if mode in ["tp", "fleet"] and not armed: _draw_radar(Vector2(140, s.y / K - 140) * K, 86.0 * K)
		if mode == "fp": _draw_fp(s)
		elif mode == "fleet": _draw_fleet(s)
		elif mode == "fly": _draw_fly(s)
		elif mode == "tp" and show_weapon: _draw_tp(s)
		if not armed or Input.is_key_pressed(KEY_TAB): _draw_marker(s)
		if mode=="tp" and location_text!="" and choices.is_empty():
			var parts:=location_text.split("/",true,1)
			var deck:=parts[0].strip_edges()
			var place:="" if parts.size()<2 else parts[1].strip_edges()
			var w:=_txt_w(deck,21,Ui.mono)+_txt_w(place,22,Ui.head_wide)+62.*K
			var at:=Vector2(s.x-w-36.*K,59.*K)
			Ui.soft(cv,Rect2(at-Vector2(36,34)*K,Vector2(w+54.*K,56.*K)),Color("06131eb8"),33*K,16*K,8*K,8*K)
			_txt(at,deck,21,location_tint.lerp(CYAN,.5),Ui.mono)
			if place!="":
				at.x+=_txt_w(deck,21,Ui.mono)+18.*K
				cv.draw_line(at-Vector2(0,20)*K,at+Vector2(0,4)*K,Color(WHITE,.55),1.2*K)
				_txt(at+Vector2(18,0)*K,place,22,Ui.TXT,Ui.head_wide)
	if letterbox > 0.0:
		var h := s.y * 0.11 * letterbox
		cv.draw_rect(Rect2(0, 0, s.x, h), Color.BLACK); cv.draw_rect(Rect2(0, s.y - h, s.x, h), Color.BLACK)
	if opening_alpha > 0.0:
		var baseline := s.y - 47.0 * K
		_txt(Vector2(66.0 * K,baseline), "01", 24, Color(1,.71,.42,opening_alpha), Ui.title)
		_txt(Vector2(128.0 * K,baseline), card_b.to_upper(), 24, Color(Ui.TXT,opening_alpha))
		_txt(Vector2(0,baseline), "ENTER    " + Loc.t("p_skip"), 17, Color(Ui.TXT2,opening_alpha), Ui.body, HORIZONTAL_ALIGNMENT_RIGHT, s.x - 66.0*K)
	_draw_subs(s)
	_draw_prompt(s)
	if hint_t > 0.0 and hint != "" and sub_txt == "" and choices.is_empty() and not (compact_mission and mode == "cine") and not armed:
		var a := clampf(hint_t, 0.0, 1.0)
		Ui.hintbar(cv, Vector2(s.x * 0.5, s.y - 40.0 * K), hint, K, a * 0.9)
	if vignette > 0.0: _draw_vignette(s, Color(0.7, 0.0, 0.0, vignette * 0.6))
	if flash > 0.0: cv.draw_rect(Rect2(Vector2.ZERO, s), Color(flash_col, flash))
	if card_t >= 0.0 and not compact_mission: _draw_card(s)
	if fade > 0.0: cv.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, fade))

func _draw_vignette(s: Vector2, col: Color) -> void:
	var w := 220.0 * K
	var c0 := col; var c1 := Color(col, 0.0)
	Ui.vgrad(cv, Rect2(0, 0, s.x, w), c0, c1); Ui.vgrad(cv, Rect2(0, s.y - w, s.x, w), c1, c0)
	Ui.hgrad(cv, Rect2(0, 0, w, s.y), c0, c1); Ui.hgrad(cv, Rect2(s.x - w, 0, w, s.y), c1, c0)

func _obj_text(i: int) -> String:
	var k: String = obj_keys[i]
	var txt := Loc.t(k)
	if obj_args.has(k): txt = txt % obj_args[k]
	return txt

# ---------------------------------------------------------------- objective tracker (top left)
func _draw_objectives(s: Vector2) -> void:
	if obj_keys.is_empty(): return
	var x := 56.0 * K; var y := 54.0 * K
	var act := active_index()
	var collapsed := compact_mission and not Input.is_key_pressed(KEY_TAB)
	var h := (110.0 if collapsed else 92.0 + obj_keys.size() * 30.0) * K
	Ui.soft(cv, Rect2(0, y - 40.0 * K, 560.0 * K, h + 50.0 * K), Color(0, 0, 0, 0.4), 0.0, 340.0 * K, 30.0 * K, 40.0 * K)
	# mission tag
	Ui.diamond(cv, Vector2(x + 5.0 * K, y), 5.0 * K, Ui.ACC, true)
	var tag := Loc.t(obj_title).to_upper()
	if compact_mission: tag = "01   /   " + tag
	if collapsed and planned_port!="":tag="FLIGHT PLAN   /   "+planned_port
	_txt(Vector2(x + 20.0 * K, y + 6.0 * K), tag, 16, Color(Ui.TXT2, 0.95), Ui.head_wide)
	cv.draw_line(Vector2(x, y + 20.0 * K), Vector2(x + 34.0 * K, y + 20.0 * K), Ui.ACC, 2.0 * K)
	cv.draw_line(Vector2(x + 38.0 * K, y + 20.0 * K), Vector2(x + 330.0 * K, y + 20.0 * K), Color(Ui.TXT, 0.14), 1.0)
	# flash banner on update
	var yy := y + 56.0 * K
	if obj_flash > 0.0:
		var fa := clampf(obj_flash * 1.6, 0.0, 1.0)
		Ui.hgrad(cv, Rect2(x - 12.0 * K, yy - 26.0 * K, 420.0 * K, 36.0 * K), Color(Ui.ACC, 0.28 * fa), Color(Ui.ACC, 0.0))
	# active objective, large
	if act >= 0:
		cv.draw_rect(Rect2(x, yy - 20.0 * K, 3.0 * K, 26.0 * K), Ui.ACC)
		var goal := _obj_text(act)
		if collapsed and planned_port!="":goal="Take the helm aboard Kestrel" if mode=="tp" else "Clearing the hangar"
		if compact_mission and mode == "fly" and fly.get("departing", false):
			goal = Loc.t("c1_outbound")
		_txt(Vector2(x + 16.0 * K, yy), goal, 23, Ui.TXT, Ui.body_m)
		if obj_flash > 0.0 and not compact_mission:
			_txt(Vector2(x + 16.0 * K, yy - 30.0 * K), "OBJECTIVE UPDATED", 13, Color(Ui.ACC, clampf(obj_flash * 2.0, 0, 1)), Ui.head_wide)
		yy += 40.0 * K
	if collapsed:
		if planned_port!="":Ui.keyhint(cv,Vector2(x,yy-7.*K),"P","Flight plan",K*.9,.87)
		else:Ui.keyhint(cv, Vector2(x, yy - 7.0 * K), "Tab", Loc.t("c1_log"), K * 0.9, 0.87)
		return
	# remaining and completed, compact
	for i in obj_keys.size():
		if i == act: continue
		var done: bool = obj_done[i]
		var bx := Rect2(x + 3.0 * K, yy - 11.0 * K, 9.0 * K, 9.0 * K)
		if done:
			cv.draw_polyline(PackedVector2Array([bx.position + Vector2(0, 5) * K, bx.position + Vector2(3.5, 8.5) * K, bx.position + Vector2(10, 0) * K]), Color(Ui.OK, 0.8), 1.6 * K, true)
			_txt(Vector2(x + 22.0 * K, yy), _obj_text(i), 17, Color(Ui.TXT3, 0.9))
			cv.draw_line(Vector2(x + 22.0 * K, yy - 6.0 * K), Vector2(x + 22.0 * K + _txt_w(_obj_text(i), 17), yy - 6.0 * K), Color(Ui.TXT3, 0.6), 1.0)
		else:
			Ui.diamond(cv, bx.get_center(), 4.5 * K, Color(Ui.TXT2, 0.8), false, 1.0)
			_txt(Vector2(x + 22.0 * K, yy), _obj_text(i), 17, Color(Ui.TXT2, 0.95))
		yy += 28.0 * K
	# optional side jobs and finds: [text, done] pairs, drawn as a smaller second list
	if not side.is_empty() and (not compact_mission or mode == "tp"):
		yy += 14.0 * K
		_txt(Vector2(x + 2.0 * K, yy), Loc.t("side_title").to_upper(), 13, Color(Ui.ACC, 0.85), Ui.head_wide)
		yy += 26.0 * K
		for e in side:
			var dn: bool = e[1]
			var col := Color(Ui.TXT3, 0.85) if dn else Color(Ui.TXT2, 0.9)
			var bx2 := Rect2(x + 3.0 * K, yy - 10.0 * K, 8.0 * K, 8.0 * K)
			if dn:
				cv.draw_polyline(PackedVector2Array([bx2.position + Vector2(0, 4.5) * K, bx2.position + Vector2(3, 7.5) * K, bx2.position + Vector2(9, 0) * K]), Color(Ui.OK, 0.8), 1.4 * K, true)
			else:
				cv.draw_rect(bx2, Color(Ui.TXT2, 0.7), false, 1.0)
			_txt(Vector2(x + 22.0 * K, yy), str(e[0]), 15, col)
			yy += 24.0 * K

# ---------------------------------------------------------------- compass tape (top centre)
func _draw_scale(s: Vector2) -> void:
	var cx := s.x * 0.5
	var y := 72.0 * K
	var half := minf(285.*K,s.x*.155)
	var span := 52.
	var deg_px := half/span
	Ui.band(cv,Rect2(cx-half-70.*K,y-57.*K,half*2.+140.*K,89.*K),Color("020918a3"),.24)
	Ui.fline(cv,Vector2(cx-half,y),Vector2(cx+half,y),Color(Ui.TXT,.63),1.3*K)
	var base := floori(heading / 5.0) * 5
	for i in range(-11,12):
		var deg := base+i*5
		var x := cx+(deg-heading)*deg_px
		var fade:=1.-smoothstep(half*.64,half,absf(x-cx))
		if fade<=0.: continue
		var d:=posmod(deg,360)
		cv.draw_line(Vector2(x,y),Vector2(x,y-(14. if d%15==0 else 8.)*K),Color(Ui.TXT,fade*.86),1.4*K)
		if d%45==0 and absf(x-cx)>55.*K:
			var lab: String=["N","NE","E","SE","S","SW","W","NW"][d/45]
			_txt(Vector2(x-28.*K,y-21.*K),lab,21,Color(Ui.TXT,fade*.87),Ui.head,HORIZONTAL_ALIGNMENT_CENTER,56.*K)
	Ui.tri(cv,Vector2(cx,y+2.*K),10.*K,PI*.5,Color("ffca82"))
	_txt(Vector2(cx-52.*K,y-21.*K),"%03d°"%posmod(roundi(heading),360),25,WHITE,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,104.*K)

func _draw_bearing(s: Vector2) -> void:
	var cx := s.x * 0.5
	var y := 72.0 * K
	var half := minf(285.*K,s.x*.155)
	var span := 52.
	var deg_px := half/span
	# objective bearing
	if marker != null and marker.get("compass", true) and game.chapter and game.chapter.player:
		var pl: Node3D = game.chapter.player
		var dv: Vector3 = marker.pos - pl.global_position
		var bearing := rad_to_deg(atan2(dv.x, -dv.z))
		var rel := wrapf(bearing - heading, -180.0, 180.0)
		var clamped := absf(rel) > span
		var mx := cx + clampf(rel, -span, span) * deg_px
		if clamped:
			Ui.tri(cv, Vector2(mx, y - 4.0 * K), 6.0 * K, PI if rel < 0 else 0.0, Ui.ACC)
		else:
			Ui.diamond(cv, Vector2(mx, y - 4.0 * K), 7.0 * K, Ui.ACC, false, 1.6 * K)
			Ui.diamond(cv, Vector2(mx, y - 4.0 * K), 2.5 * K, Ui.ACC, true)

func _fmt_dist(m: float, unit: String) -> String:
	if unit == "ly": return Loc.t("c1_dist")
	if unit == "km" or m > 2000.0: return "%.1f KM" % (m / 1000.0)
	return "%d M" % int(m)

# ---------------------------------------------------------------- world marker
func _draw_marker(s: Vector2) -> void:
	if marker == null or not marker.get("world", true): return
	if marker_screen == null: return
	var p: Vector2 = marker_screen
	var col: Color = marker.get("col", Ui.ACC)
	var m := 70.0 * K
	var inside := not marker_behind and Rect2(Vector2(m, m), s - Vector2(m, m) * 2.0).has_point(p)
	var pl = game.chapter.player if game.chapter else null
	var dist := ""
	if marker.get("dist", true) and pl:
		dist = _fmt_dist(pl.global_position.distance_to(marker.pos), marker.get("unit", "m"))
	if not inside:
		# clamp to screen edge with a direction chevron
		var c := s * 0.5
		var d := (p - c)
		if d.length() < 1.0: d = Vector2(0, -1)
		var sc := minf((s.x * 0.5 - m) / maxf(absf(d.x), 0.001), (s.y * 0.5 - m) / maxf(absf(d.y), 0.001))
		var e := c + d * sc
		Ui.diamond(cv, e, 8.0 * K, col, false, 1.6 * K)
		Ui.tri(cv, e + d.normalized() * 18.0 * K, 6.0 * K, d.angle(), col)
		if dist != "": _txt(e + Vector2(-60, 30) * K, dist, 13, Ui.TXT, Ui.mono, HORIZONTAL_ALIGNMENT_CENTER, 120.0 * K)
		return
	if mode=="fly" and compact_mission:
		_bay_target(s,p,false)
		return
	var pulse := fmod(_t * 0.8, 1.0)
	Ui.ring(cv, p, (10.0 + 18.0 * pulse) * K, 0, TAU, Color(col, 0.35 * (1.0 - pulse)), 1.0)
	Ui.diamond(cv, p, 10.0 * K, col, false, 1.8 * K)
	Ui.diamond(cv, p, 3.5 * K, col, true)
	var lab: String = marker.get("label", "")
	if lab != "":
		var lw := _txt_w(lab.to_upper(), 15, Ui.head_wide)
		_txt(Vector2(p.x - lw * 0.5, p.y - 22.0 * K), lab.to_upper(), 15, Ui.TXT, Ui.head_wide)
	if dist != "":
		cv.draw_line(p + Vector2(0, 14) * K, p + Vector2(0, 24) * K, Color(col, 0.6), 1.0)
		_txt(p + Vector2(-70, 44) * K, dist, 14, Ui.TXT, Ui.mono, HORIZONTAL_ALIGNMENT_CENTER, 140.0 * K)

# ---------------------------------------------------------------- radar (bottom left)
func _draw_radar(c: Vector2, r: float) -> void:
	cv.draw_circle(c, r, Color(Ui.BG, 0.55))
	# forward view cone
	var cone := PackedVector2Array([c])
	for i in 13:
		var a := -PI * 0.5 - 0.55 + 1.1 * i / 12.0
		cone.append(c + Vector2(cos(a), sin(a)) * r)
	cv.draw_colored_polygon(cone, Color(Ui.DATA, 0.07))
	Ui.ring(cv, c, r, 0, TAU, Color(Ui.TXT, 0.35), 1.2 * K)
	Ui.ring(cv, c, r * 0.5, 0, TAU, Color(Ui.TXT, 0.1), 1.0)
	for k in 36:
		var a := TAU * k / 36.0
		var l := (7.0 if k % 9 == 0 else 3.0) * K
		cv.draw_line(c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a), sin(a)) * (r - l), Color(Ui.TXT, 0.45 if k % 9 == 0 else 0.2), 1.0)
	# north tick rotates with heading
	var na := -PI * 0.5 - deg_to_rad(heading)
	_txt(c + Vector2(cos(na), sin(na)) * (r + 14.0 * K) - Vector2(10, -6) * K, "N", 13, Ui.ACC, Ui.head, HORIZONTAL_ALIGNMENT_CENTER, 20.0 * K)
	for b in blips:
		var rel: Vector2 = b[0]
		var p := c + Vector2(rel.x, -rel.y) / radar_range * r
		if p.distance_to(c) > r - 4.0 * K: p = c + (p - c).normalized() * (r - 4.0 * K)
		var col: Color = b[1]
		if b.size() > 2 and b[2] == "diamond": Ui.diamond(cv, p, 5.0 * K, col, true)
		else: cv.draw_circle(p, 3.0 * K, col)
	Ui.tri(cv, c, 7.0 * K, -PI * 0.5, Ui.TXT)
	var rl := "%d M" % int(radar_range) if radar_range < 2000 else "%d KM" % int(radar_range / 1000)
	_txt(c + Vector2(-50, r / K + 26) * K, rl, 11, Ui.TXT3, Ui.mono, HORIZONTAL_ALIGNMENT_CENTER, 100.0 * K, false)

# ---------------------------------------------------------------- shared blocks
func _weapon_block(s: Vector2, wname: String, ammo: int, reserve: int, mode_txt := "AUTO", low := 5) -> Rect2:
	# right-aligned ammo readout with name strip; returns its rect
	var r := Rect2(s.x - 400.0 * K, s.y - 150.0 * K, 344.0 * K, 92.0 * K)
	Ui.soft(cv, Rect2(r.position.x - 80.0 * K, r.position.y - 26.0 * K, r.size.x + 140.0 * K, r.size.y + 52.0 * K), Color(0, 0, 0, 0.42), 220.0 * K, 30.0 * K, 26.0 * K, 26.0 * K)
	_txt(Vector2(r.end.x - _txt_w(wname, 15, Ui.head_wide), r.position.y + 12.0 * K), wname, 15, Ui.TXT2, Ui.head_wide)
	cv.draw_line(Vector2(r.end.x - 230.0 * K, r.position.y + 24.0 * K), Vector2(r.end.x, r.position.y + 24.0 * K), Color(Ui.TXT, 0.2), 1.0)
	cv.draw_line(Vector2(r.end.x - 26.0 * K, r.position.y + 24.0 * K), Vector2(r.end.x, r.position.y + 24.0 * K), Ui.ACC, 2.0 * K)
	var rs := "/ %d" % reserve
	var rw := _txt_w(rs, 20, Ui.mono)
	_txt(Vector2(r.end.x - rw, r.end.y - 8.0 * K), rs, 20, Ui.TXT2, Ui.mono)
	var as_ := "%02d" % ammo
	var aw := _txt_w(as_, 50, Ui.mono)
	_txt(Vector2(r.end.x - rw - 12.0 * K - aw, r.end.y - 6.0 * K), as_, 50, Ui.WARN if ammo <= low else Ui.TXT, Ui.mono)
	_icon_rifle(Rect2(r.end.x - rw - 12.0 * K - aw - 138.0 * K, r.end.y - 44.0 * K, 118.0 * K, 26.0 * K), Color(Ui.TXT, 0.85))
	_txt(Vector2(r.end.x - rw - 12.0 * K - aw - 138.0 * K, r.end.y - 6.0 * K), mode_txt, 12, Ui.TXT3, Ui.head_wide)
	return r

func _slot(c: Vector2, sz: float, key: String, count: String, ready := true, cd := 0.0, label := "") -> void:
	var r := Rect2(c - Vector2(sz, sz) * 0.5, Vector2(sz, sz))
	cv.draw_rect(r, Color(Ui.BG, 0.6))
	cv.draw_rect(r, Color(Ui.TXT, 0.28 if ready else 0.12), false, 1.0)
	Ui.brackets(cv, r, 7.0 * K, Color(Ui.TXT, 0.75 if ready else 0.3), 1.4 * K)
	if cd > 0.0: cv.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * (1.0 - cd), r.size.x, r.size.y * cd), Color(0, 0, 0, 0.55))
	if count != "": _txt(r.end - Vector2(_txt_w(count, 13, Ui.mono) + 4.0 * K, 4.0 * K), count, 13, Ui.TXT, Ui.mono)
	if key != "": Ui.keycap(cv, Vector2(c.x - Ui.keycap_w(key, K) * 0.5, r.end.y + 20.0 * K), key, K, Ui.TXT, 0.9)
	if label != "": _txt(Vector2(c.x - 60.0 * K, r.end.y + 54.0 * K), label.to_upper(), 11, Ui.TXT3, Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, 120.0 * K, false)

func _vital(p: Vector2, label: String, v: float, col: Color, w: float, segs := 20) -> void:
	_txt(p, label, 13, Ui.TXT2, Ui.head_wide)
	var val := "%d" % int(round(v * 100.0))
	_txt(Vector2(p.x + w - _txt_w(val, 16, Ui.mono), p.y), val, 16, Ui.TXT, Ui.mono)
	Ui.segbar(cv, Rect2(p.x, p.y + 8.0 * K, w, 6.0 * K), v, segs, col if v > 0.25 else Ui.WARN, 2.0 * K)

# ---------------------------------------------------------------- third person
func _draw_tp(s: Vector2) -> void:
	_weapon_block(s, "SIDEARM  ·  VX-9", 30, 120, "SEMI")

# ---------------------------------------------------------------- flight
# Keep the mouth and its painted bay number visible. The bearing pin sits
# just outside the lip, and the readout stays on the same side through lock.
func _bay_target(s: Vector2, p: Vector2, locked: bool) -> void:
	var distance: float = fly.get("distance", 0.)
	var km := distance >= 1000.
	var num := "%.1f" % (distance * .001) if km else str(roundi(distance))
	var unit := "km" if km else "m"
	var ink := Color("75f9dd") if locked else Color("9ce4fa")
	var caption := "BAY 03   /   LOCK" if locked else "BAY 03"
	var numeral := _txt_w(num, 40, Ui.body_m)
	var width := maxf(_txt_w(caption, 18, Ui.head_wide), numeral + 45. * K)
	var clearance := clampf(156000. / maxf(distance, 1.), 15., 66.) * K
	var side := -1. if p.x + width + clearance + 124.*K > s.x else 1.
	var pin := p + Vector2(.68 * side, .74) * clearance
	var ledge := pin + Vector2(side * 34., 34.) * K
	ledge.y = clampf(ledge.y, 142. * K, s.y - 122. * K)
	# Leave the fixed flight reference and the chase instruments clear.
	if absf(ledge.y - s.y*.5) < 104.*K and absf(ledge.x - s.x*.5) < (374. if fly.get("chase",false) else 80.)*K:
		ledge.y = minf(ledge.y, s.y*.5 - 85.*K)
	var edge := ledge + Vector2(side * 29. * K, 0)
	var at := edge + Vector2(12.*K if side > 0. else -width - 12.*K, 0)
	Ui.soft(cv, Rect2(at - Vector2(21, 34)*K, Vector2(width + 46.*K, 85.*K)),
		Color("010a15c4"), 22.*K, 27.*K, 16.*K, 14.*K)
	var trace := PackedVector2Array([pin, ledge, edge])
	cv.draw_polyline(trace, Color("071322b6"), 3.7*K, true)
	cv.draw_polyline(trace, Color(ink,.82), 1.4*K, true)
	var pulse := .5 + .5 * sin(_t * (3.2 if locked else 1.8))
	cv.draw_circle(pin, (5. + pulse*2.) * K, Color(ink,.16), true, -1., true)
	cv.draw_circle(pin, 2.7*K, Color.WHITE, true, -1., true)
	if locked:
		var flow := fmod(_t*.85, 1.)
		cv.draw_circle(edge.lerp(ledge, flow), 2.*K, Color(ink, sin(flow*PI)), true, -1., true)
	_txt(at - Vector2(0, 4)*K, caption, 18, ink, Ui.head_wide)
	_txt(at + Vector2(-1, 33)*K, num, 40, Ui.TXT, Ui.body_m)
	_txt(at + Vector2(numeral + 8.*K, 32.*K), unit, 23, ink, Ui.body_m)

func _flight_sight(s: Vector2) -> void:
	var p := s*.5
	var col := Color("cef1ff")
	var stick: Vector2 = fly.stick*84.*K
	if stick.length() > 4.*K:
		cv.draw_line(p, p + stick, Color(col,.48), 1.5*K, true)
		cv.draw_circle(p + stick, 3.5*K, col, true, -1., true)
	for side in [-1., 1.]:
		var blade := PackedVector2Array([p + Vector2(side*41, 0)*K, p + Vector2(side*18, 0)*K, p + Vector2(side*8, 4)*K])
		cv.draw_polyline(blade, Color("051124ab"), 5.*K, true)
		cv.draw_polyline_colors(blade, PackedColorArray([Color(col,.2), col, Color.WHITE]), 2.3*K, true)
	cv.draw_circle(p, 4.*K, Color("031422ad"), true, -1., true)
	cv.draw_circle(p, 2.*K, Color.WHITE, true, -1., true)
	if fly.get("stage","")=="approach":
		var tracked:Vector2=fly.get("lock_point",Vector2.INF)
		if Rect2(Vector2.ZERO,s).grow(-85.*K).has_point(tracked):_bay_target(s,tracked,true)
	if fly.get("chase",false):return
	# Keep projector legends out of the exterior camera and off the MFD glass.
	for i in 2:
		var anchor:Vector2=fly.get("relay_anchor" if i==0 else "ship_anchor",Vector2.INF)
		if not anchor.is_finite():continue
		var dir := 1. if i==0 else -1.
		var x:=anchor.x+dir*124.*K
		var y:=anchor.y-(176. if fly.get("focus",0)==i+1 else 145.)*K
		var text: String="1   RELAY" if i==0 else "2   " + fly.get("ship_name","KESTREL 07")
		var ink:=Color("ffcd8c") if fly.get("focus",0)==i+1 else col
		var wide:=_txt_w(text,18,Ui.head_wide)+20.*K
		Ui.band(cv,Rect2(x-wide,y-24.*K,2.*wide,40.*K),Color("040b16b0"),.25)
		_txt(Vector2(x-wide,y+3.*K),text,18,ink,Ui.head_wide,HORIZONTAL_ALIGNMENT_CENTER,2.*wide)
		var tip:=Vector2(x-dir*(wide*.54+33.*K),y+42.*K)
		cv.draw_polyline(PackedVector2Array([Vector2(x+dir*wide*.54,y+12.*K),Vector2(x-dir*wide*.54,y+12.*K),tip]),Color(ink,.56),1.2*K,true)
		cv.draw_circle(tip,2.3*K,ink,true,-1.,true)

const FLY_INK := Color("a7e7ff")

# Keep actions fixed on the coaming even if the target moves behind the pilot.
func _flight_command(s: Vector2, key: String, command: String, progress := -1.) -> void:
	var charging := progress >= 0.
	var text := command.to_upper()
	var key_width := _txt_w(key, 22, Ui.mono) + 21.*K
	var width := _txt_w(text, 21, Ui.head_wide) + key_width + 18.*K
	var at := Vector2((s.x-width)*.5, s.y*.572 + (16. if charging else 0.)*K)
	var plate := Rect2(at - Vector2(72, 36)*K, Vector2(width+144.*K, 67.*K))
	if charging: plate = plate.grow_side(SIDE_TOP, 37.*K)
	Ui.band(cv, plate, Color("020c18dd"), .18)
	var cap := Rect2(at-Vector2(0,19)*K, Vector2(key_width,34.*K))
	Ui.soft(cv, cap.grow(10.*K), Color("80dcfc36"), 13.*K, 13.*K, 13.*K, 13.*K)
	Ui.vgrad(cv, cap, Color("eeffff"), Color("a9daeb"))
	_txt(at+Vector2(0,6)*K, key, 22, Color("061726"), Ui.mono, HORIZONTAL_ALIGNMENT_CENTER, key_width, false)
	_txt(at+Vector2(key_width+18.*K, 5.*K), text, 21, Color("dcf6ff"), Ui.head_wide)
	if charging:
		_txt(Vector2(0, at.y-34.*K), Loc.t("c1_cost"), 19, FLY_INK, Ui.body_m, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		var track := Rect2(at+Vector2(0,25)*K, Vector2(width, 3.*K))
		cv.draw_rect(track, Color(FLY_INK,.24))
		track.size.x *= progress
		Ui.hgrad(cv, track, Color("86a7ff"), Color("bdffff"))

# In chase view these two compact readouts replace the entire instrument panel.
func _chase_readouts(center: Vector2) -> void:
	for port in [true,false]:
		var accent := FLY_INK if port else Color("ffc59c")
		var amount: float = clampf(fly.speed/fly.get("max_speed",650.), 0., 1.) if port else fly.throttle
		var number := str(roundi(fly.speed if port else fly.throttle*100.))
		var at := center + Vector2(-320. if port else 220., 0.)*K
		Ui.soft(cv, Rect2(at-Vector2(42,54)*K, Vector2(205,108)*K), Color("020b18cd"), 39.*K, 55.*K, 22.*K, 24.*K)
		_txt(at-Vector2(0,16)*K, "VELOCITY" if port else "THRUST", 16, accent, Ui.head_wide)
		_txt(at+Vector2(0,21)*K, number, 38, Color.WHITE, Ui.body_m)
		_txt(at+Vector2(_txt_w(number,38,Ui.body_m)+7.*K,20.*K), "m/s" if port else "%", 19, accent, Ui.body_m)
		var rail := Rect2(at+Vector2(0,31)*K, Vector2(108,2.5)*K)
		cv.draw_rect(rail, Color(accent,.32))
		rail.size.x *= amount
		Ui.hgrad(cv, rail, Color(accent,.7), Color.WHITE)

func _draw_flight_keys(s: Vector2) -> void:
	# input legend, top right
	var hints := [["Esc", Loc.t("p_menu")]]
	if fly.get("view_allowed", true): hints.push_front(["P", "Flight plan"])
	if fly.get("profile_allowed",false):
		var target := "Cruise" if fly.combat else "Combat"
		if fly.profile_motion: target = "Deploying" if fly.combat else "Retracting"
		hints.push_front(["T",target])
	if fly.get("view_allowed", true): hints.push_front(["V", Loc.t("p_view")])
	for i in hints.size():
		var y := (58.0 + i * 38.0) * K
		var w := Ui.keycap_w(hints[i][0], K) + 9.0 * K + _txt_w(hints[i][1].to_upper(), 15, Ui.head)
		Ui.keyhint(cv, Vector2(s.x - 56.0 * K - w, y), hints[i][0], hints[i][1], K)

func _draw_fly(s: Vector2) -> void:
	if not _flight_plate.visible: _draw_flight_keys(s)
	var cc := s * 0.5
	if fly.get("pilot", "") != "":
		var warning: bool = fly.get("stage", "") == "" and fly.get("hull", 1.) < 1.
		var base := cc.y - 66.*K if warning else s.y*.572
		var ink := Ui.ACC_HI if warning else Color("9df6eb")
		Ui.band(cv, Rect2(cc.x-285.*K, base-26.*K, 570.*K, 47.*K), Color("03101dc7"), .24)
		_txt(Vector2(0,base+4.*K), fly.pilot, 19, ink, Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if fly.get("jump_ready", false):
		_flight_command(s, "SPACE", Loc.t("c1_charge"), fly.charge)
	_flight_sight(s)
	if compact_mission:
		if fly.get("chase",false): _chase_readouts(cc)
		return
	# The exterior flight view can put both readouts across a sunlit cloud bank.
	if fly.get("chase", false):
		Ui.panel(cv, Rect2(cc + Vector2(-315,-44) * K, Vector2(137,86) * K), K, 0.63, 7.0)
		Ui.panel(cv, Rect2(cc + Vector2(238,-51) * K, Vector2(126,110) * K), K, 0.63, 7.0)
	# speed (left) and throttle ladder (right) flanking the boresight
	var spd := "%d" % int(fly.speed)
	_txt(Vector2(cc.x - 300.0 * K, cc.y - 22.0 * K), "VELOCITY", 12, Ui.TXT3, Ui.head_wide)
	_txt(Vector2(cc.x - 300.0 * K, cc.y + 14.0 * K), spd, 32, Ui.TXT, Ui.mono)
	_txt(Vector2(cc.x - 300.0 * K + _txt_w(spd, 32, Ui.mono) + 6.0 * K, cc.y + 14.0 * K), "M/S", 13, Ui.TXT2, Ui.head)
	cv.draw_line(Vector2(cc.x - 300.0 * K, cc.y + 26.0 * K), Vector2(cc.x - 196.0 * K, cc.y + 26.0 * K), Color(Ui.TXT, 0.2), 1.0)
	var tx := cc.x + 250.0 * K
	var th: float = fly.throttle
	for i in 12:
		var yy := cc.y + 44.0 * K - i * 8.0 * K
		var on := th * 12.0 > i
		cv.draw_rect(Rect2(tx, yy, 18.0 * K, 5.0 * K), Color(Ui.DATA, 0.85) if on else Color(1, 1, 1, 0.1))
	_txt(Vector2(tx + 28.0 * K, cc.y - 22.0 * K), "THRUST", 12, Ui.TXT3, Ui.head_wide)
	_txt(Vector2(tx + 28.0 * K, cc.y + 14.0 * K), "%d%%" % int(th * 100), 24, Ui.TXT, Ui.mono)
	# ship status, bottom left
	var p := Vector2(56.0, s.y / K - 186.0) * K
	var pr := Rect2(p, Vector2(380, 130) * K)
	Ui.panel(cv, pr, K, 0.55, 12.0)
	_txt(p + Vector2(18, 26) * K, fly.get("ship_role","COURIER") + "  ·  " + fly.get("ship_name","KESTREL 07"), 14, Ui.TXT2, Ui.head_wide)
	Ui.diamond(cv, p + Vector2(pr.size.x / K - 22, 21) * K, 4.0 * K, Ui.OK, true)
	var hull: float = fly.get("hull", 1.0)
	_vital(p + Vector2(18, 62) * K, "HULL", hull, Ui.TXT, 344.0 * K)
	_vital(p + Vector2(18, 106) * K, "SHIELD", 0.82, Ui.DATA, 160.0 * K, 10)
	_vital(p + Vector2(202, 106) * K, "O₂", 0.96, Ui.DATA, 160.0 * K, 10)
	# armament, bottom right
	var wr := _weapon_block(Vector2(s.x, s.y - 128.0 * K), "PULSE CANNONS  ·  TWIN", 30, 240, "LINKED")
	var icons := ["scan", "boost", "repair"]
	var names := ["Scan", "Boost", "Repair"]
	for i in 3:
		var ic := Vector2(s.x - 220.0 * K + i * 74.0 * K, s.y - 100.0 * K)
		_slot(ic, 50.0 * K, str(i + 1), "", true, 0.0, names[i])
		_sys_icon(ic, icons[i], Ui.TXT)

func _sys_icon(c: Vector2, kind: String, col: Color) -> void:
	match kind:
		"scan":
			Ui.ring(cv, c, 9.0 * K, 0, TAU, col, 1.5 * K)
			for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]: cv.draw_line(c + d * 5.0 * K, c + d * 13.0 * K, col, 1.5 * K)
		"boost":
			for j in 2:
				var o := Vector2(-5.0 + j * 9.0, 0) * K
				cv.draw_polyline(PackedVector2Array([c + o + Vector2(-4, -9) * K, c + o + Vector2(4, 0) * K, c + o + Vector2(-4, 9) * K]), col, 1.8 * K, true)
		"repair":
			cv.draw_rect(Rect2(c - Vector2(2.5, 10) * K, Vector2(5, 20) * K), col); cv.draw_rect(Rect2(c - Vector2(10, 2.5) * K, Vector2(20, 5) * K), col)

func _icon_compass(c: Vector2, r: float) -> void:
	Ui.ring(cv, c, r, 0, TAU, Ui.TXT, 1.4)
	cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.8), c + Vector2(r * 0.3, 0), c + Vector2(0, r * 0.8), c + Vector2(-r * 0.3, 0)]), Color(Ui.TXT, 0.8))

func _icon_rifle(r: Rect2, col: Color) -> void:
	var o := r.position; var kk := r.size / Vector2(120, 26)
	var pts := [Vector2(0, 8), Vector2(22, 8), Vector2(26, 4), Vector2(60, 4), Vector2(62, 1), Vector2(80, 1), Vector2(80, 4), Vector2(104, 4), Vector2(104, 6), Vector2(120, 6), Vector2(120, 9), Vector2(104, 9), Vector2(100, 12), Vector2(72, 12), Vector2(70, 22), Vector2(62, 22), Vector2(60, 12), Vector2(48, 12), Vector2(44, 24), Vector2(36, 24), Vector2(38, 13), Vector2(24, 13), Vector2(14, 20), Vector2(0, 20)]
	var pp := PackedVector2Array()
	for p in pts: pp.append(o + p * kk)
	cv.draw_colored_polygon(pp, col)

# ---------------------------------------------------------------- first-person combat
func _draw_fp(s: Vector2) -> void:
	# squad roster, left
	var names := ["name_renn", "name_mira", "name_tao"]
	var roles := ["BREACHER", "MEDIC", "TECH"]
	for i in 3:
		var y := s.y - (400.0 - i * 62.0) * K
		var pr := Rect2(Vector2(56.0 * K, y), Vector2(46, 46) * K)
		_portrait(pr, i)
		_txt(Vector2(pr.end.x + 14.0 * K, y + 18.0 * K), Loc.t(names[i]).to_upper(), 16, Ui.TXT, Ui.head_wide)
		_txt(Vector2(pr.end.x + 14.0 * K + _txt_w(Loc.t(names[i]).to_upper(), 16, Ui.head_wide) + 10.0 * K, y + 18.0 * K), roles[i], 11, Ui.TXT3, Ui.head_wide)
		var hp: float = fp.squad[i]
		Ui.segbar(cv, Rect2(pr.end.x + 14.0 * K, y + 30.0 * K, 150.0 * K, 4.0 * K), hp, 10, Ui.TXT if hp > 0.3 else Ui.WARN, 2.0 * K)
	# vitals, bottom left
	var p := Vector2(56.0, s.y / K - 156.0) * K
	Ui.panel(cv, Rect2(p, Vector2(380, 100) * K), K, 0.5, 12.0)
	_vital(p + Vector2(18, 34) * K, "VITALS", fp.hp / 100.0, Ui.TXT, 344.0 * K)
	_vital(p + Vector2(18, 76) * K, "O₂ RESERVE", fp.o2 / 100.0, Ui.DATA, 344.0 * K, 30)
	# quick items, bottom centre
	var keys := ["Q", "E", "C"]
	var labels := ["Medkit", "Breach", "Scanner"]
	for i in 3:
		var c := Vector2(s.x * 0.5 + (i - 1) * 78.0 * K, s.y - 138.0 * K)
		_slot(c, 54.0 * K, keys[i], str(fp.items[i]), fp.items[i] > 0, 0.0)
		var col := Ui.TXT
		match i:
			0:
				cv.draw_rect(Rect2(c - Vector2(12, 9) * K, Vector2(24, 18) * K), col, false, 1.6 * K)
				cv.draw_line(c + Vector2(-5, 0) * K, c + Vector2(5, 0) * K, col, 2.4 * K); cv.draw_line(c + Vector2(0, -5) * K, c + Vector2(0, 5) * K, col, 2.4 * K)
			1:
				cv.draw_set_transform(c, -0.75); cv.draw_rect(Rect2(Vector2(-5, -12) * K, Vector2(10, 20) * K), col, false, 1.6 * K); cv.draw_line(Vector2(0, 8) * K, Vector2(0, 14) * K, col, 1.6 * K); cv.draw_set_transform(Vector2.ZERO)
			2:
				for k in 3: Ui.ring(cv, c, (4.0 + k * 4.0) * K, -2.4 + k * 0.2, -0.7 - k * 0.2, col, 1.4 * K)
				cv.draw_circle(c, 2.0 * K, col)
	# weapon, bottom right
	var wr := _weapon_block(Vector2(s.x - 96.0 * K, s.y), "M-27 CARBINE", fp.ammo, fp.reserve, "AUTO")
	if fp.reload > 0.0:
		_txt(Vector2(wr.position.x + 120.0 * K, wr.position.y - 14.0 * K), Loc.t("c6_reload").to_upper(), 13, Ui.ACC, Ui.head_wide)
		cv.draw_rect(Rect2(wr.position.x + 120.0 * K, wr.position.y - 6.0 * K, (wr.size.x - 120.0 * K) * fp.reload, 2.0 * K), Ui.ACC)
	var gc := Vector2(s.x - 70.0 * K, s.y - 120.0 * K)
	_slot(gc, 46.0 * K, "G", str(fp.gren), fp.gren > 0)
	cv.draw_rect(Rect2(gc - Vector2(6, 9) * K, Vector2(12, 18) * K), Ui.TXT, false, 1.5 * K); cv.draw_rect(Rect2(gc - Vector2(3, 13) * K, Vector2(6, 4) * K), Ui.TXT, false, 1.2 * K)
	# reticle (hip only)
	var cc := s * 0.5
	var ca: float = 1.0 - fp.ads
	if ca > 0.05:
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
			cv.draw_line(cc + d * 8.0 * K, cc + d * 17.0 * K, Color(Ui.TXT, 0.85 * ca), 1.6 * K)
		cv.draw_circle(cc, 1.6 * K, Color(Ui.TXT, 0.9 * ca))
		Ui.ring(cv, cc, 26.0 * K, -PI * 0.85, -PI * 0.15, Color(Ui.TXT, 0.25 * ca), 1.0)
	if hitmark > 0.0:
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			cv.draw_line(cc + d * 7.0 * K, cc + d * 15.0 * K, Color(Ui.WARN.lerp(Ui.TXT, 0.5), hitmark), 2.0 * K)

func _portrait(r: Rect2, i: int) -> void:
	var tex = game.portraits[i] if game.portraits.size() > i else null
	cv.draw_rect(r, Color(0.08, 0.1, 0.12))
	if tex: cv.draw_texture_rect(tex, r, false)
	else:
		var skin: Color = [Color(0.55, 0.4, 0.32), Color(0.7, 0.55, 0.47), Color(0.66, 0.52, 0.44)][i]
		var c := r.get_center()
		cv.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.15, r.size.y * 0.7), Vector2(r.size.x * 0.7, r.size.y * 0.3)), Color(0.2, 0.22, 0.25))
		cv.draw_circle(c + Vector2(0, -0.04) * r.size.y, r.size.x * 0.24, skin)
		var hair: Color = [Color(0.06, 0.05, 0.04), Color(0.55, 0.55, 0.55), Color(0.6, 0.6, 0.6)][i]
		cv.draw_arc(c + Vector2(0, -0.08) * r.size.y, r.size.x * 0.24, PI, TAU, 16, hair, r.size.x * 0.12)
	Ui.vgrad(cv, Rect2(r.position + Vector2(0, r.size.y * 0.6), Vector2(r.size.x, r.size.y * 0.4)), Color(0, 0, 0, 0), Color(0, 0, 0, 0.5))
	Ui.brackets(cv, r, 6.0 * K, Color(Ui.TXT, 0.7), 1.2 * K)

func _body_icon(c: Vector2, kk: float) -> void:
	pass

func _draw_logo(p: Vector2, size: int) -> void:
	_txt(p, "REDSHIFT", size, Color(Ui.TXT, 0.9), Ui.title)

# ---------------------------------------------------------------- fleet battle
func _draw_fleet(s: Vector2) -> void:
	var tp = fleet.target
	if tp != null:
		var p: Vector2 = tp
		var lk: float = fleet.lock
		var col := Ui.WARN
		var r := (34.0 + 26.0 * (1.0 - lk)) * K
		Ui.brackets(cv, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), 12.0 * K, col, 2.0 * K)
		Ui.diamond(cv, p, 5.0 * K, col, false, 1.4 * K)
		if lk > 0.0 and lk < 1.0:
			Ui.ring(cv, p, r + 10.0 * K, -PI * 0.5, -PI * 0.5 + TAU * lk, Color(Ui.TXT, 0.9), 2.0 * K)
			_txt(Vector2(p.x - 60.0 * K, p.y + r + 34.0 * K), "LOCKING %d%%" % int(lk * 100), 13, Ui.TXT, Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, 120.0 * K)
		if lk >= 1.0:
			var wn: float = fleet.window
			var wc := Ui.WARN.lerp(Ui.OK, clampf(wn, 0.0, 1.0))
			Ui.ring(cv, p, r + 10.0 * K, 0, TAU, wc, 2.0 * K)
			_txt(Vector2(p.x - 80.0 * K, p.y + r + 34.0 * K), ("FIRING WINDOW" if wn >= 1.0 else "LOCKED"), 13, wc, Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, 160.0 * K)
		_txt(p + Vector2(r + 18.0 * K, -r + 10.0 * K), String(fleet.label).to_upper(), 15, col, Ui.head_wide)
		_txt(p + Vector2(r + 18.0 * K, -r + 32.0 * K), String(fleet.dist).to_upper(), 13, Ui.TXT, Ui.mono)
		if fleet.ghost != null:
			var g: Vector2 = fleet.ghost
			cv.draw_dashed_line(g, p, Color(col, 0.6), 1.2 * K, 6.0 * K)
			Ui.diamond(cv, g, 6.0 * K, Color(col, 0.6), false, 1.2 * K)
	for tp2 in fleet.torps:
		Ui.diamond(cv, tp2, 6.0 * K, Ui.ACC, true)
		Ui.ring(cv, tp2, 12.0 * K, 0, TAU, Color(Ui.ACC, 0.5), 1.0)
	if fleet.well:
		var wl := Loc.t("c5_well").to_upper()
		Ui.band(cv, Rect2(s.x * 0.5 - 200.0 * K, s.y - 214.0 * K, 400.0 * K, 30.0 * K), Color(Ui.DATA, 0.14))
		_txt(Vector2(0, s.y - 193.0 * K), wl, 15, Ui.DATA, Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	var names := ["c5_ab1", "c5_ab2", "c5_ab3"]
	for i in 3:
		var c := Vector2(s.x - 260.0 * K + i * 84.0 * K, s.y - 116.0 * K)
		var ready: bool = fleet.ready[i]
		var cd: float = fleet.cd[i]
		_slot(c, 58.0 * K, str(i + 1), "", ready and cd <= 0.0, cd, Loc.t(names[i]))
		var col := Ui.TXT if ready else Ui.TXT3
		match i:
			0: Ui.ring(cv, c, 13.0 * K, 0.3, TAU - 0.3, col, 1.6 * K); cv.draw_circle(c, 4.0 * K, col)
			1: Ui.diamond(cv, c, 12.0 * K, col, false, 1.6 * K); Ui.diamond(cv, c + Vector2(5, 5) * K, 6.0 * K, Color(col, 0.6), false, 1.2 * K)
			2: cv.draw_line(c + Vector2(-13, 13) * K, c + Vector2(11, -11) * K, col, 2.6 * K); Ui.tri(cv, c + Vector2(11, -11) * K, 6.0 * K, -PI * 0.25, col)

# ---------------------------------------------------------------- subtitles and choices
func _draw_subs(s: Vector2) -> void:
	if sub_txt != "":
		var a := clampf(sub_t * 5.0, 0.0, 1.0) * clampf((sub_len - sub_t) * 4.0, 0.0, 1.0)
		var lines := Loc.t(sub_txt).split("\n")
		var fs := 27
		var lh := 38.0 * K
		var base := s.y - (letterbox * s.y * 0.11) - 120.0 * K - (lines.size() - 1) * lh
		var w := 0.0
		for l in lines: w = maxf(w, _txt_w(l, fs, Ui.body_m))
		Ui.band(cv, Rect2(s.x * 0.5 - w * 0.5 - 180.0 * K, base - 62.0 * K, w + 360.0 * K, lines.size() * lh + 56.0 * K), Color(0, 0, 0, 0.42 * a), 0.28)
		if sub_spk != "":
			var sp := sub_spk.to_upper()
			var sw := _txt_w(sp, 15, Ui.head_wide)
			_txt(Vector2(s.x * 0.5 - sw * 0.5, base - 34.0 * K), sp, 15, Color(Ui.ACC, a), Ui.head_wide)
			cv.draw_line(Vector2(s.x * 0.5 - sw * 0.5 - 34.0 * K, base - 39.0 * K), Vector2(s.x * 0.5 - sw * 0.5 - 12.0 * K, base - 39.0 * K), Color(Ui.ACC, 0.6 * a), 1.0)
			cv.draw_line(Vector2(s.x * 0.5 + sw * 0.5 + 12.0 * K, base - 39.0 * K), Vector2(s.x * 0.5 + sw * 0.5 + 34.0 * K, base - 39.0 * K), Color(Ui.ACC, 0.6 * a), 1.0)
		for i in lines.size():
			_txt(Vector2(0, base + i * lh), lines[i], fs, Color(Ui.TXT, a), Ui.body_m, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		var kx := s.x * 0.5 + w * 0.5 + 40.0 * K
		Ui.keyhint(cv, Vector2(kx, base - 9.0 * K + (lines.size() - 1) * lh), "F", Loc.t("p_skip"), K * 0.85, a * 0.55)
	if not choices.is_empty():
		var r0 := _choice_rect(0)
		if partner!="":
			Ui.soft(cv,Rect2(r0.position-Vector2(29,78)*K,Vector2(r0.size.x+55*K,(90+56*choices.size())*K)),Color("071320ed"),22*K,22*K,16*K,20*K)
		_txt(Vector2(r0.position.x, r0.position.y - 24.0 * K), "RESPOND" if partner=="" else partner.to_upper(), 16, Ui.ACC, Ui.head_wide)
		cv.draw_line(Vector2(r0.position.x, r0.position.y - 8.0 * K), Vector2(r0.position.x + r0.size.x, r0.position.y - 8.0 * K), Color(Ui.TXT, 0.18), 1.0)
		for i in choices.size():
			var r := _choice_rect(i)
			var hov := i == choice_hover
			Ui.hgrad(cv, r, Color(Ui.BG, 0.85 if hov else 0.6), Color(Ui.BG, 0.0))
			if hov:
				Ui.hgrad(cv, r, Color(Ui.ACC, 0.22), Color(Ui.ACC, 0.0))
				cv.draw_rect(Rect2(r.position, Vector2(3.0 * K, r.size.y)), Ui.ACC)
			Ui.keycap(cv, Vector2(r.position.x + 16.0 * K, r.get_center().y), str(i + 1), K, Ui.ACC if hov else Ui.TXT)
			_txt(Vector2(r.position.x + 58.0 * K, r.get_center().y + 8.0 * K), Loc.t(choices[i]), 21, Ui.TXT if hov else Color(Ui.TXT, 0.85), Ui.body_m)

func _choice_rect(i: int) -> Rect2:
	var s := cv.size
	var kk := s.y / 1080.0
	var x:=minf(s.x*.5+260.*kk,s.x-605.*kk)
	return Rect2(x, s.y - (maxf(380.,96.+choices.size()*56.) - i * 56.0) * kk, 560.0 * kk, 48.0 * kk)

# ---------------------------------------------------------------- interaction prompt
func _draw_prompt(s: Vector2) -> void:
	if prompt_txt == "" or dialogue_active(): return
	if compact_mission and mode == "fly" and prompt_txt == Loc.t("p_dock"):
		_flight_command(s, "F", prompt_txt)
		return
	var p := Vector2(s.x * 0.5 + 70.0 * K, s.y * 0.5 + 80.0 * K)
	var kw := Ui.keycap_w("F", K)
	var kc := p + Vector2(kw * 0.5, 0)
	if prompt_prog >= 0.0:
		Ui.ring(cv, kc, 22.0 * K, 0, TAU, Color(Ui.TXT, 0.18), 2.0 * K)
		Ui.ring(cv, kc, 22.0 * K, -PI * 0.5, -PI * 0.5 + TAU * prompt_prog, Ui.ACC, 2.5 * K)
	Ui.keycap(cv, p, "F", K, Ui.TXT)
	var lab := prompt_txt.to_upper()
	Ui.hgrad(cv, Rect2(p.x + kw + 8.0 * K, p.y - 16.0 * K, _txt_w(lab, 18, Ui.head) + 60.0 * K, 32.0 * K), Color(Ui.BG, 0.6), Color(Ui.BG, 0.0))
	_txt(Vector2(p.x + kw + 16.0 * K, p.y + 7.0 * K), lab, 18, Ui.TXT, Ui.head)

# ---------------------------------------------------------------- chapter title card
func _draw_card(s: Vector2) -> void:
	var a := clampf(card_t * 1.2, 0.0, 1.0) * clampf((6.0 - card_t) * 1.0, 0.0, 1.0)
	var e := Ui.ease_out(card_t * 0.7)
	var y := s.y * 0.44
	var top := card_a
	var rx := RegEx.new(); rx.compile("(\\d+)")
	var m := rx.search(card_a)
	if m: top = "CHAPTER  %02d" % int(m.get_string(1))
	top = top.to_upper()
	Ui.band(cv, Rect2(0, y - 110.0 * K, s.x, 190.0 * K), Color(0, 0, 0, 0.35 * a), 0.35)
	var tw := _txt_w(top, 17, Ui.head_wide)
	_txt(Vector2(0, y - 52.0 * K), top, 17, Color(Ui.ACC, a), Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	var lw := 160.0 * K * e
	Ui.fline(cv, Vector2(s.x * 0.5 - tw * 0.5 - 24.0 * K - lw, y - 58.0 * K), Vector2(s.x * 0.5 - tw * 0.5 - 24.0 * K, y - 58.0 * K), Color(Ui.ACC, a * 0.8), 1.0)
	Ui.fline(cv, Vector2(s.x * 0.5 + tw * 0.5 + 24.0 * K, y - 58.0 * K), Vector2(s.x * 0.5 + tw * 0.5 + 24.0 * K + lw, y - 58.0 * K), Color(Ui.ACC, a * 0.8), 1.0)
	_txt(Vector2(0, y + 22.0 * K + (1.0 - e) * 14.0 * K), card_b.to_upper(), 64, Color(Ui.TXT, a), Ui.title, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if card_c != "":
		_txt(Vector2(0, y + 66.0 * K), card_c, 18, Color(Ui.TXT2, a * 0.95), Ui.body, HORIZONTAL_ALIGNMENT_CENTER, s.x)
