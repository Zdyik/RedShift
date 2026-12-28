class_name UiMenu
extends Control
## Custom-drawn menu screens (title, chapters, settings, pause) in the REDSHIFT UI language.
## Keyboard: Up/Down select, Left/Right change, Enter confirm, Esc back, Q/E switch tabs. Mouse fully supported.

var game: Node
var screen := ""
var items: Array = []        # {label, desc, kind: btn|choice|slider|toggle, cb, get, set, opts, lo, hi, step}
var sel := 0
var hl := []                 # per-item highlight 0..1 (animated)
var t := 0.0
var back_cb := Callable()
var tabs: Array = []         # [[name, builder Callable]]
var tab := 0
var thumbs := {}
var blur: ColorRect
var drag := -1
var K := 1.0
var wordmark: TextureRect
var title_label: FontVariation
var title_focus: FontVariation
const SIGNAL := Color("ff654a")
const SYN := [
	"Bring a classified courier to the High Council relay in orbit, and dock at Bay 3.",
	]

func _ready() -> void:
	Ui.init()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	if screen == "title":
		_setup_title()

func with_blur(dim := 0.55) -> void:
	blur = ColorRect.new(); blur.set_anchors_preset(Control.PRESET_FULL_RECT); blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ui_blur.gdshader"); m.set_shader_parameter("dim", dim)
	blur.material = m; blur.show_behind_parent = true
	add_child(blur)

func set_items(list: Array, keep_sel := false) -> void:
	items = list
	if not keep_sel: sel = 0
	sel = clampi(sel, 0, maxi(0, items.size() - 1))
	hl = []
	for i in items.size(): hl.append(1.0 if i == sel else 0.0)

# ---------------------------------------------------------------- layout
func _item_rect(i: int) -> Rect2:
	match screen:
		"title":
			var width := _title_width()
			var row := width * 0.0402
			return Rect2(size.x * 0.0825, size.y * 0.46 + i * row, width * 0.32, row)
		"pause": return Rect2(Vector2(108, 520 + i * 62) * K, Vector2(560, 54) * K)
		"chapters": return Rect2(Vector2(108, 262 + i * 58) * K, Vector2(520, 50) * K)
		"settings": return Rect2(Vector2(108, 324 + i * 70) * K, Vector2(900, 60) * K)
	return Rect2()

func _tab_rect(i: int) -> Rect2:
	return Rect2(Vector2(170 + i * 210, 236) * K, Vector2(190, 40) * K)

# ---------------------------------------------------------------- input
func _move(d: int) -> void:
	if items.is_empty(): return
	var n := sel
	for _i in items.size():
		n = posmod(n + d, items.size())
		if items[n].get("enabled", true): break
	if n != sel: sel = n; game.sfx.play("blip", -12.0)

func _activate() -> void:
	if items.is_empty(): return
	var it: Dictionary = items[sel]
	if not it.get("enabled", true): return
	match it.get("kind", "btn"):
		"btn": game.sfx.play("select"); it.cb.call()
		"toggle": _change(1)
		"choice": _change(1)

func _change(d: int) -> void:
	var it: Dictionary = items[sel]
	match it.get("kind", "btn"):
		"toggle": it.set.call(not it.get.call()); game.sfx.play("blip", -8.0)
		"choice":
			var n: int = it.opts.size()
			it.set.call(posmod(int(it.get.call()) + d, n)); game.sfx.play("blip", -8.0)
		"slider":
			var v: float = clampf(float(it.get.call()) + d * float(it.step), float(it.lo), float(it.hi))
			it.set.call(v); game.sfx.play("blip", -14.0)

func _set_tab(i: int) -> void:
	if tabs.is_empty(): return
	tab = posmod(i, tabs.size())
	tabs[tab][1].call()
	game.sfx.play("blip", -8.0)

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventKey and e.pressed:
		var handled := true
		match e.keycode:
			KEY_UP, KEY_W: _move(-1)
			KEY_DOWN, KEY_S: _move(1)
			KEY_LEFT, KEY_A: if not items.is_empty() and items[sel].get("kind", "btn") != "btn": _change(-1)
			KEY_RIGHT, KEY_D: if not items.is_empty() and items[sel].get("kind", "btn") != "btn": _change(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: if not e.echo: _activate()
			KEY_Q: if not e.echo: _set_tab(tab - 1)
			KEY_E: if not e.echo: _set_tab(tab + 1)
			KEY_ESCAPE, KEY_BACKSPACE:
				if not e.echo and back_cb.is_valid(): game.sfx.play("blip", -6.0); back_cb.call()
			_: handled = false
		if handled: get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		for i in items.size():
			if _item_rect(i).has_point(e.position) and items[i].get("enabled", true) and i != sel:
				sel = i; game.sfx.play("blip", -16.0)
		if drag >= 0: _slide_to(drag, e.position.x)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if not e.pressed: drag = -1; return
		for i in tabs.size():
			if _tab_rect(i).has_point(e.position): _set_tab(i); get_viewport().set_input_as_handled(); return
		for i in items.size():
			var r := _item_rect(i)
			if r.has_point(e.position) and items[i].get("enabled", true):
				sel = i
				var it: Dictionary = items[i]
				match it.get("kind", "btn"):
					"slider": drag = i; _slide_to(i, e.position.x)
					"choice": _change(-1 if e.position.x < r.end.x - 150.0 * K else 1)
					_: _activate()
				get_viewport().set_input_as_handled()
				return

func _slide_to(i: int, x: float) -> void:
	var it: Dictionary = items[i]
	var r := _item_rect(i)
	var bx := r.end.x - 360.0 * K
	var f := clampf((x - bx) / (280.0 * K), 0.0, 1.0)
	var v: float = lerpf(float(it.lo), float(it.hi), f)
	v = snappedf(v, float(it.step))
	it.set.call(v)

func _process(delta: float) -> void:
	t += delta
	for i in hl.size():
		hl[i] = move_toward(hl[i], 1.0 if i == sel else 0.0, delta * 7.0)
	if wordmark:
		_update_title()
	if blur: (blur.material as ShaderMaterial).set_shader_parameter("amount", Ui.ease_out(t * 3.0))
	queue_redraw()

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var s := get_viewport_rect().size
	K = s.y / 1080.0
	match screen:
		"title":
			_draw_title(s)
			return
		"chapters": _draw_chapters(s)
		"settings": _draw_settings(s)
		"pause": _draw_pause(s)
	_draw_footer(s)

func _T(p: Vector2, str_: String, sz: float, col: Color, f: Font, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, sh := 0.5) -> void:
	Ui.text(self, p, str_, sz * K, col, f, align, w, sh)

func _reveal(i: int) -> float:
	return Ui.ease_out((t - 0.08 - i * 0.05) * 4.0)

func _list(fsz := 34.0, numbered := true) -> void:
	for i in items.size():
		var r := _item_rect(i)
		var it: Dictionary = items[i]
		var h: float = hl[i]
		var rv := _reveal(i)
		var off := (1.0 - rv) * -30.0 * K + h * 12.0 * K
		var en: bool = it.get("enabled", true)
		if h > 0.01:
			Ui.soft(self, Rect2(r.position + Vector2(-8.0 * K, 0), r.size + Vector2(80.0 * K, 0)), Color(Ui.ACC, 0.16 * h), 0.0, r.size.x * 0.75, 6.0 * K, 6.0 * K)
			draw_rect(Rect2(r.position + Vector2(-8.0 * K, 8.0 * K), Vector2(3.0 * K, r.size.y - 16.0 * K)), Color(Ui.ACC, h))
		var cy := r.get_center().y
		if numbered:
			_T(Vector2(r.position.x + 16.0 * K + off, cy + 5.0 * K), "%02d" % (i + 1), 13, Color(Ui.ACC if h > 0.5 else Ui.TXT3, rv), Ui.mono, HORIZONTAL_ALIGNMENT_LEFT, -1, 0.0)
		var col := Ui.TXT.lerp(Ui.TXT2, 1.0 - h)
		if not en: col = Ui.TXT3
		_T(Vector2(r.position.x + (60.0 if numbered else 16.0) * K + off, cy + fsz * 0.36 * K), String(it.label).to_upper(), fsz, Color(col, rv), Ui.head)

func _header(tag: String, title: String, y := 150.0) -> void:
	var rv := Ui.ease_out(t * 3.0)
	_T(Vector2(108, y) * K, tag, 15, Color(Ui.ACC, rv), Ui.head_wide)
	draw_line(Vector2(108, y + 14) * K, Vector2(108 + 40 * rv, y + 14) * K, Ui.ACC, 2.0 * K)
	draw_line(Vector2(152, y + 14) * K, Vector2(152 + 420 * rv, y + 14) * K, Color(Ui.TXT, 0.14), 1.0)
	_T(Vector2(104, y + 76) * K, title.to_upper(), 58, Color(Ui.TXT, rv), Ui.title)

func _desc_line(s: Vector2, txt: String, y := 0.0) -> void:
	if txt == "": return
	var yy := (y if y > 0.0 else s.y / K - 120.0)
	draw_line(Vector2(108, yy - 30) * K, Vector2(560, yy - 30) * K, Color(Ui.TXT, 0.12), 1.0)
	_T(Vector2(108, yy) * K, txt, 19, Ui.TXT2, Ui.body, HORIZONTAL_ALIGNMENT_LEFT, 640.0 * K)

func _draw_footer(s: Vector2) -> void:
	var hints := []
	if not items.is_empty(): hints.append(["↑↓", "Navigate"])
	if not tabs.is_empty(): hints.append(["Q/E", "Tab"])
	if not items.is_empty() and items[sel].get("kind", "btn") in ["slider", "choice"]: hints.append(["←→", "Adjust"])
	hints.append(["Enter", "Select"])
	if back_cb.is_valid(): hints.append(["Esc", "Back"])
	var y := s.y - 56.0 * K
	Ui.soft(self, Rect2(0, y - 44.0 * K, s.x, 100.0 * K), Color(0, 0, 0, 0.35), 0, 0, 40.0 * K, 0)
	draw_line(Vector2(108.0 * K, y - 30.0 * K), Vector2(s.x - 108.0 * K, y - 30.0 * K), Color(Ui.TXT, 0.08), 1.0)
	var x := s.x - 108.0 * K
	for i in range(hints.size() - 1, -1, -1):
		var w := Ui.keycap_w(hints[i][0], K) + 9.0 * K + Ui.tw(hints[i][1].to_upper(), 15.0 * K, Ui.head)
		x -= w
		Ui.keyhint(self, Vector2(x, y), hints[i][0], hints[i][1], K)
		x -= 30.0 * K
	_T(Vector2(108.0, s.y / K - 50.0) * K, "REDSHIFT  ·  VERTICAL SLICE  ·  BUILD 0.9.%d" % 412, 12, Ui.TXT3, Ui.mono, HORIZONTAL_ALIGNMENT_LEFT, -1, 0.0)

# ---------------------------------------------------------------- title
func _title_width() -> float:
	return minf(size.x, size.y * 16.0 / 9.0)

func _setup_title() -> void:
	title_label = FontVariation.new()
	title_label.base_font = Ui.body_m
	title_focus = FontVariation.new()
	title_focus.base_font = Ui.body_m
	title_focus.variation_embolden = 0.45
	wordmark = TextureRect.new()
	wordmark.name = "Redshift"
	wordmark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wordmark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wordmark.texture = preload("res://assets/ui/title/redshift.svg")
	wordmark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var metal := ShaderMaterial.new()
	metal.shader = preload("res://assets/ui/title/wordmark.gdshader")
	wordmark.material = metal
	add_child(wordmark)
	resized.connect(_layout_title)
	_layout_title()

func _layout_title() -> void:
	var width := _title_width()
	var spacing := roundi(width * 0.0026)
	title_label.spacing_glyph = spacing
	title_focus.spacing_glyph = spacing
	# 582 units of lettering plus space for the bevel and antialiasing.
	wordmark.size = Vector2(592, 72) * (width * 0.42 / 582.0)

func _update_title() -> void:
	var eye: Vector2 = game.title_scene.parallax if game.title_scene else Vector2.ZERO
	var metal := wordmark.material as ShaderMaterial
	metal.set_shader_parameter("elapsed", t)
	metal.set_shader_parameter("light_offset", eye.x)
	var origin := size * Vector2(0.081, 0.264) - Vector2.ONE * wordmark.size.x * 4.0 / 592.0
	wordmark.position = origin + (eye * Vector2(0.0048, 0.0034) + Vector2.DOWN * (1.0 - Ui.ease_out(t * 1.65)) * 0.008) * _title_width()

func _draw_title(s: Vector2) -> void:
	Ui.hgrad(self, Rect2(0, 0, s.x * 0.59, s.y), Color("02040acc"), Color("05091200"))
	Ui.vgrad(self, Rect2(0, 0, s.x, s.y * 0.14), Color("03050c51"), Color("03050c00"))
	Ui.vgrad(self, Rect2(0, s.y * 0.72, s.x, s.y * 0.28), Color("02081600"), Color("02081669"))
	var width := _title_width()
	var font_size := roundi(width * 0.015)
	for i in items.size():
		var row := _item_rect(i)
		var focus: float = smoothstep(0.0, 1.0, hl[i])
		var appear := Ui.ease_out((t - 0.09 - i * 0.045) * 2.5)
		var pos := Vector2(row.position.x, row.get_center().y + (1.0 - appear) * 0.008 * width)
		if focus > 0.0:
			var length := focus * width * 0.029
			var weight := width * 0.00195
			var ink := Color(SIGNAL, focus * appear)
			Ui.soft(self, Rect2(pos - Vector2(0.076, 0.029) * width, Vector2(0.34, 0.058) * width), Color(0.48, 0.63, 0.86, 0.10 * ink.a), 0.10 * width, 0.23 * width, 0.029 * width, 0.029 * width)
			draw_line(pos, pos + Vector2.RIGHT * length * 0.81, ink, weight, true)
			draw_line(pos + Vector2.RIGHT * length * 0.9, pos + Vector2.RIGHT * length, ink, weight, true)
		var font := title_focus if i == sel else title_label
		var col := Color("a6b1c1").lerp(Color.WHITE, focus)
		pos += Vector2(0.041 * width * focus, font_size * 0.35)
		draw_string(font, pos.round(), String(items[i].label).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(col, appear))

# ---------------------------------------------------------------- chapters
func _thumb(i: int) -> Texture2D:
	if thumbs.has(i): return thumbs[i]
	var p := "res://assets/ui/ch%02d.jpg" % (i + 1)
	var tx: Texture2D = load(p) if ResourceLoader.exists(p) else null
	thumbs[i] = tx
	return tx

func _draw_chapters(s: Vector2) -> void:
	_header("CAMPAIGN", "Chapter Select", 140.0)
	_list(26.0)
	var ci := sel
	if ci >= SYN.size(): return
	# preview card
	var r := Rect2(Vector2(720, 262) * K, Vector2(1090, 613) * K)
	var rv := Ui.ease_out(t * 3.0)
	var tx := _thumb(ci)
	if tx: draw_texture_rect(tx, r, false, Color(1, 1, 1, rv))
	else: Ui.vgrad(self, r, Color(0.1, 0.12, 0.16, rv), Color(0.03, 0.04, 0.06, rv))
	Ui.vgrad(self, Rect2(r.position + Vector2(0, r.size.y * 0.45), Vector2(r.size.x, r.size.y * 0.55)), Color(0, 0, 0, 0), Color(0, 0, 0, 0.85 * rv))
	draw_rect(r, Color(Ui.TXT, 0.14 * rv), false, 1.0)
	Ui.brackets(self, r.grow(6.0 * K), 18.0 * K, Color(Ui.TXT, 0.6 * rv), 1.5 * K)
	var bx := r.position.x + 40.0 * K
	_T(Vector2(bx, r.end.y - 176.0 * K), "CHAPTER  %02d" % (ci + 1), 16, Color(Ui.ACC, rv), Ui.head_wide)
	_T(Vector2(bx - 4.0 * K, r.end.y - 112.0 * K), String(items[ci].label).to_upper(), 52, Color(Ui.TXT, rv), Ui.title)
	_T(Vector2(bx, r.end.y - 62.0 * K), SYN[ci] if ci < SYN.size() else "", 19, Color(Ui.TXT2, rv), Ui.body, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 80.0 * K)
	# chapter progress pips
	for k in SYN.size():
		var px := r.end.x - 40.0 * K - (SYN.size() - 1 - k) * 18.0 * K
		Ui.diamond(self, Vector2(px, r.position.y + 34.0 * K), 4.5 * K, Color(Ui.ACC if k == ci else Ui.TXT, rv * (1.0 if k == ci else 0.35)), k == ci, 1.0)

# ---------------------------------------------------------------- settings
func _draw_settings(s: Vector2) -> void:
	_header("OPTIONS", "Settings", 140.0)
	# tabs
	if not tabs.is_empty():
		var kq := Ui.keycap_w("Q", K)
		Ui.keycap(self, Vector2(108.0 * K, 256.0 * K), "Q", K, Ui.TXT, 0.7)
		for i in tabs.size():
			var tr := _tab_rect(i)
			var on := i == tab
			_T(Vector2(tr.position.x, tr.get_center().y + 7.0 * K), String(tabs[i][0]).to_upper(), 19, Ui.TXT if on else Ui.TXT3, Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 0.0)
			if on: draw_line(Vector2(tr.position.x + 30.0 * K, tr.end.y + 4.0 * K), Vector2(tr.end.x - 30.0 * K, tr.end.y + 4.0 * K), Ui.ACC, 2.0 * K)
		Ui.keycap(self, Vector2(_tab_rect(tabs.size() - 1).end.x + 14.0 * K, 256.0 * K), "E", K, Ui.TXT, 0.7)
		draw_line(Vector2(108, 290) * K, Vector2(1008, 290) * K, Color(Ui.TXT, 0.1), 1.0)
	for i in items.size():
		var r := _item_rect(i)
		var it: Dictionary = items[i]
		var h: float = hl[i]
		var rv := _reveal(i)
		Ui.soft(self, r, Color(Ui.BG, 0.45 * rv), 0.0, 120.0 * K, 0, 0)
		if h > 0.01:
			Ui.soft(self, r, Color(Ui.ACC, 0.13 * h), 0.0, r.size.x * 0.6, 0, 0)
			draw_rect(Rect2(r.position, Vector2(3.0 * K, r.size.y)), Color(Ui.ACC, h))
		var cy := r.get_center().y
		_T(Vector2(r.position.x + 26.0 * K, cy + 8.0 * K), String(it.label).to_upper(), 22, Color(Ui.TXT.lerp(Ui.TXT2, 1.0 - h), rv), Ui.head)
		var vx := r.end.x - 30.0 * K
		match it.get("kind", "btn"):
			"choice":
				var opts: Array = it.opts
				var v: String = String(opts[int(it.get.call())]).to_upper()
				_T(Vector2(vx - 150.0 * K, cy + 8.0 * K), v, 20, Color(Ui.TXT, rv), Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, 150.0 * K)
				Ui.tri(self, Vector2(vx - 166.0 * K, cy), 6.0 * K, PI, Color(Ui.ACC if h > 0.5 else Ui.TXT3, rv))
				Ui.tri(self, Vector2(vx + 12.0 * K, cy), 6.0 * K, 0.0, Color(Ui.ACC if h > 0.5 else Ui.TXT3, rv))
				for k in opts.size():
					var pw := 150.0 * K / opts.size()
					draw_rect(Rect2(vx - 150.0 * K + k * pw + 2.0 * K, cy + 16.0 * K, pw - 4.0 * K, 2.0 * K), Color(Ui.ACC if k == int(it.get.call()) else Ui.TXT3, rv * (1.0 if k == int(it.get.call()) else 0.4)))
			"slider":
				var lo: float = it.lo; var hi: float = it.hi
				var v: float = it.get.call()
				var f := (v - lo) / (hi - lo)
				var bx := r.end.x - 360.0 * K
				Ui.segbar(self, Rect2(bx, cy - 3.0 * K, 280.0 * K, 6.0 * K), f, 28, Color(Ui.TXT if h < 0.5 else Ui.ACC_HI, rv), 2.0 * K)
				var vs := ("%.2f" % v) if hi <= 5.0 and it.get("fmt", "") != "pct" else "%d" % int(round(f * 100.0))
				if it.get("fmt", "") == "pct": vs = "%d" % int(round(v * 100.0))
				_T(Vector2(vx - 54.0 * K, cy + 7.0 * K), vs, 17, Color(Ui.TXT, rv), Ui.mono, HORIZONTAL_ALIGNMENT_RIGHT, 70.0 * K, 0.0)
			"toggle":
				var on: bool = it.get.call()
				var tw := 120.0 * K
				var tr := Rect2(vx - tw, cy - 15.0 * K, tw, 30.0 * K)
				draw_rect(tr, Color(Ui.TXT, 0.2 * rv), false, 1.0)
				var half := Rect2(tr.position + Vector2(tw * 0.5 if on else 0.0, 0), Vector2(tw * 0.5, tr.size.y))
				draw_rect(half.grow(-3.0 * K), Color(Ui.ACC if on else Ui.TXT3, 0.85 * rv))
				_T(Vector2(tr.position.x, cy + 6.0 * K), "OFF", 14, Color(Ui.TXT if not on else Ui.TXT3, rv), Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, tw * 0.5, 0.0)
				_T(Vector2(tr.position.x + tw * 0.5, cy + 6.0 * K), "ON", 14, Color(Ui.BG if on else Ui.TXT3, rv), Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, tw * 0.5, 0.0)
			"btn":
				Ui.tri(self, Vector2(vx, cy), 6.0 * K, 0.0, Color(Ui.TXT2, rv * h))
	# description panel
	if not items.is_empty() and items[sel].get("desc", "") != "":
		var pr := Rect2(Vector2(1100, 324) * K, Vector2(700, 160) * K)
		Ui.panel(self, pr, K, 0.55, 14.0)
		_T(pr.position + Vector2(30, 44) * K, String(items[sel].label).to_upper(), 20, Ui.TXT, Ui.head_wide)
		draw_line(pr.position + Vector2(30, 60) * K, pr.position + Vector2(64, 60) * K, Ui.ACC, 2.0 * K)
		_T(pr.position + Vector2(30, 98) * K, items[sel].desc, 19, Ui.TXT2, Ui.body, HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 60.0 * K)

# ---------------------------------------------------------------- pause
func _draw_pause(s: Vector2) -> void:
	Ui.soft(self, Rect2(0, 0, 900.0 * K, s.y), Color(0, 0.01, 0.02, 0.55), 0, 500.0 * K, 0, 0)
	var cn := ""
	if game.chapter: cn = game.chapter.chapter_name()
	_header("PAUSED  ·  CHAPTER %02d" % (game.chapter_idx + 1), cn, 330.0)
	_list(30.0)
	if not items.is_empty(): _desc_line(s, items[sel].get("desc", ""), 885.0)
	# objectives card on the right
	var hud: Hud = game.hud
	if hud.obj_keys.is_empty(): return
	var pr := Rect2(Vector2(s.x / K - 720.0, 330.0) * K, Vector2(600, 110 + hud.obj_keys.size() * 46) * K)
	var rv := Ui.ease_out((t - 0.15) * 3.0)
	Ui.panel(self, pr, K, 0.6 * rv, 14.0)
	_T(pr.position + Vector2(30, 46) * K, "CURRENT OBJECTIVES", 16, Color(Ui.ACC, rv), Ui.head_wide)
	draw_line(pr.position + Vector2(30, 62) * K, pr.position + Vector2(570, 62) * K, Color(Ui.TXT, 0.12 * rv), 1.0)
	var act: int = hud.active_index()
	for i in hud.obj_keys.size():
		var y: float = pr.position.y + (108.0 + i * 46.0) * K
		var done: bool = hud.obj_done[i]
		var c := Vector2(pr.position.x + 40.0 * K, y - 7.0 * K)
		if done: draw_polyline(PackedVector2Array([c + Vector2(-6, 0) * K, c + Vector2(-1, 5) * K, c + Vector2(7, -6) * K]), Color(Ui.OK, rv), 1.8 * K, true)
		else: Ui.diamond(self, c, 6.0 * K, Color(Ui.ACC if i == act else Ui.TXT3, rv), i == act, 1.2)
		_T(Vector2(pr.position.x + 64.0 * K, y), hud._obj_text(i), 20, Color(Ui.TXT if i == act else (Ui.TXT3 if done else Ui.TXT2), rv), Ui.body_m if i == act else Ui.body)
