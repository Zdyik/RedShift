class_name Ui
extends RefCounted
## REDSHIFT interface style: one palette, one type scale, one set of primitives shared by the HUD
## and every menu. Everything is drawn in "design pixels" at 1080p and scaled by k = height / 1080.

const TXT := Color(0.93, 0.95, 0.97)
const TXT2 := Color(0.64, 0.69, 0.74)
const TXT3 := Color(0.42, 0.47, 0.52)
const ACC := Color(1.0, 0.56, 0.24)          # signal orange (ship livery / bay lights)
const ACC_HI := Color(1.0, 0.74, 0.48)
const DATA := Color(0.46, 0.86, 0.97)        # systems / telemetry cyan
const WARN := Color(1.0, 0.32, 0.25)
const OK := Color(0.47, 0.95, 0.62)
const BG := Color(0.025, 0.035, 0.05)

static var head: FontVariation     # condensed semibold caps, tracked
static var head_wide: FontVariation
static var title: FontVariation    # condensed light, very wide tracking
static var body: Font
static var body_m: Font
static var mono: Font
static var cond: FontVariation     # condensed medium, untracked
static var ready := false

static func init() -> void:
	if ready: return
	var fb: Font = load("res://assets/fonts/ui.ttf")             # symbol fallback
	var mk := func(path: String) -> FontFile:
		var f: FontFile = load(path)
		f.fallbacks = [fb]
		f.hinting = TextServer.HINTING_LIGHT
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		f.oversampling = 1.0
		return f
	var c6: FontFile = mk.call("res://assets/fonts/barlowc_600.woff2")
	var c5: FontFile = mk.call("res://assets/fonts/barlowc_500.woff2")
	var c3: FontFile = mk.call("res://assets/fonts/barlowc_300.woff2")
	body = mk.call("res://assets/fonts/barlow_400.woff2")
	body_m = mk.call("res://assets/fonts/barlow_500.woff2")
	mono = mk.call("res://assets/fonts/mono_500.woff2")
	head = FontVariation.new(); head.base_font = c6; head.spacing_glyph = 1
	head_wide = FontVariation.new(); head_wide.base_font = c6; head_wide.spacing_glyph = 3
	title = FontVariation.new(); title.base_font = c3; title.spacing_glyph = 7
	cond = FontVariation.new(); cond.base_font = c5; cond.spacing_glyph = 1
	ready = true

static func k(ci: CanvasItem) -> float:
	return ci.get_viewport_rect().size.y / 1080.0

# ---------------------------------------------------------------- text
static func text(ci: CanvasItem, p: Vector2, s: String, size: float, col: Color, f: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, shadow := 0.55) -> void:
	var ff: Font = f if f else body
	var sz := maxi(int(round(size)), 6)
	if shadow > 0.0: ci.draw_string(ff, p + Vector2(0, maxf(1.0, size * 0.06)), s, align, w, sz, Color(0, 0, 0, col.a * shadow))
	ci.draw_string(ff, p, s, align, w, sz, col)

static func tw(s: String, size: float, f: Font = null) -> float:
	return (f if f else body).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(round(size)), 6)).x

# ---------------------------------------------------------------- shapes
static func hgrad(ci: CanvasItem, r: Rect2, c0: Color, c1: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([c0, c1, c1, c0]))

static func vgrad(ci: CanvasItem, r: Rect2, c0: Color, c1: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([c0, c0, c1, c1]))

## soft plate: solid core with independently feathered edges (l, r, t, b in px)
static func soft(ci: CanvasItem, rc: Rect2, col: Color, l: float, r: float, t: float, b: float) -> void:
	var xs := [rc.position.x, rc.position.x + l, rc.end.x - r, rc.end.x]
	var ys := [rc.position.y, rc.position.y + t, rc.end.y - b, rc.end.y]
	var ax := [0.0 if l > 0.0 else 1.0, 1.0, 1.0, 0.0 if r > 0.0 else 1.0]
	var ay := [0.0 if t > 0.0 else 1.0, 1.0, 1.0, 0.0 if b > 0.0 else 1.0]
	for i in 3:
		for j in 3:
			if xs[i + 1] - xs[i] <= 0.01 or ys[j + 1] - ys[j] <= 0.01: continue
			var pts := PackedVector2Array([Vector2(xs[i], ys[j]), Vector2(xs[i + 1], ys[j]), Vector2(xs[i + 1], ys[j + 1]), Vector2(xs[i], ys[j + 1])])
			var cs := PackedColorArray([Color(col, col.a * ax[i] * ay[j]), Color(col, col.a * ax[i + 1] * ay[j]), Color(col, col.a * ax[i + 1] * ay[j + 1]), Color(col, col.a * ax[i] * ay[j + 1])])
			ci.draw_polygon(pts, cs)

## horizontal band that fades out at both ends (used behind subtitles, compass, banners)
static func band(ci: CanvasItem, r: Rect2, col: Color, fade := 0.3) -> void:
	var f := r.size.x * fade
	var v := r.size.y * 0.3
	soft(ci, r, col, f, f, v, v)

## line that fades at both ends
static func fline(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := 1.0) -> void:
	var m := (a + b) * 0.5
	ci.draw_polyline_colors(PackedVector2Array([a, m, b]), PackedColorArray([Color(col, 0.0), col, Color(col, 0.0)]), w, true)

## panel: translucent dark plate with a 1px top highlight and clipped corner
static func panel(ci: CanvasItem, r: Rect2, kk: float, a := 0.72, clip := 10.0, edge := TXT) -> void:
	var c := clip * kk
	var pts := PackedVector2Array([r.position, Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c), r.end, Vector2(r.position.x, r.end.y)])
	ci.draw_colored_polygon(pts, Color(BG, a))
	ci.draw_line(r.position, Vector2(r.end.x - c, r.position.y), Color(edge, 0.22), 1.0)
	ci.draw_line(Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c), Color(edge, 0.22), 1.0)

## four L-shaped corner brackets around a rect
static func brackets(ci: CanvasItem, r: Rect2, len_px: float, col: Color, w := 1.5) -> void:
	var l := len_px
	for cx: int in [0, 1]:
		for cy: int in [0, 1]:
			var p := Vector2(r.position.x + r.size.x * cx, r.position.y + r.size.y * cy)
			var dx: float = l * (1 - 2 * cx); var dy: float = l * (1 - 2 * cy)
			ci.draw_polyline(PackedVector2Array([p + Vector2(dx, 0), p, p + Vector2(0, dy)]), col, w, true)

static func diamond(ci: CanvasItem, c: Vector2, r: float, col: Color, filled := false, w := 1.5) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if filled: ci.draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0]); ci.draw_polyline(pts, col, w, true)

static func ring(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, col: Color, w: float) -> void:
	ci.draw_arc(c, r, a0, a1, maxi(8, int(absf(a1 - a0) * r * 0.25)), col, w, true)

static func tri(ci: CanvasItem, c: Vector2, r: float, ang: float, col: Color) -> void:
	var d := Vector2(cos(ang), sin(ang)); var n := Vector2(-d.y, d.x)
	ci.draw_colored_polygon(PackedVector2Array([c + d * r, c - d * r * 0.6 + n * r * 0.75, c - d * r * 0.6 - n * r * 0.75]), col)

## segmented bar (health, shields, oxygen)
static func segbar(ci: CanvasItem, r: Rect2, v: float, segs: int, col: Color, gap := 2.0) -> void:
	var sw := (r.size.x - gap * (segs - 1)) / segs
	for i in segs:
		var x := r.position.x + i * (sw + gap)
		var fill := clampf(v * segs - i, 0.0, 1.0)
		ci.draw_rect(Rect2(x, r.position.y, sw, r.size.y), Color(1, 1, 1, 0.1))
		if fill > 0.0: ci.draw_rect(Rect2(x, r.position.y, sw * fill, r.size.y), col)

## keyboard key cap; returns its width
static func keycap(ci: CanvasItem, p: Vector2, key: String, kk: float, col := TXT, a := 1.0) -> float:
	var h := 26.0 * kk
	var fs := 15.0 * kk
	var label := key.to_upper()
	var wdt := maxf(h, tw(label, fs, head) + 14.0 * kk)
	var r := Rect2(p.x, p.y - h * 0.5, wdt, h)
	ci.draw_rect(r, Color(0.06, 0.08, 0.1, 0.78 * a))
	ci.draw_rect(Rect2(r.position.x, r.end.y - 2.0 * kk, r.size.x, 2.0 * kk), Color(col, 0.35 * a))
	ci.draw_rect(r, Color(col, 0.55 * a), false, 1.0)
	text(ci, Vector2(r.position.x, r.position.y + h * 0.5 + fs * 0.36), label, fs, Color(col, a), head, HORIZONTAL_ALIGNMENT_CENTER, wdt, 0.0)
	return wdt

## "KEY action" hint group; returns width
static func keyhint(ci: CanvasItem, p: Vector2, key: String, label: String, kk: float, a := 1.0, col := TXT) -> float:
	var w := keycap(ci, p, key, kk, col, a)
	var fs := 15.0 * kk
	text(ci, Vector2(p.x + w + 9.0 * kk, p.y + fs * 0.36), label.to_upper(), fs, Color(TXT2, a), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 0.4)
	return w + 9.0 * kk + tw(label.to_upper(), fs, head)

## parse a hint line like "WASD move · Shift sprint · F interact" into key/label pairs
const KEYWORDS := ["Mouse", "Space", "Shift", "Ctrl", "Esc", "Enter", "Tab", "Alt", "Click", "LMB", "RMB", "MMB", "WASD"]

static func _is_key(tok: String) -> bool:
	if tok in KEYWORDS: return true
	if tok.length() == 1: return true
	if tok == tok.to_upper() and tok.length() <= 5: return true
	if "/" in tok:
		for part in tok.split("/"):
			if not _is_key(part): return false
		return true
	return false

## parse a hint line like "WASD move · Shift sprint · F interact" into [key, label] pairs ("" key = plain text)
static func parse_hints(line: String) -> Array:
	var out := []
	for seg in line.split("·"):
		var s := seg.strip_edges()
		if s == "": continue
		var words := s.split(" ")
		if words.size() >= 3 and words[0] == "Hold" and _is_key(words[1]):
			out.append([words[1], "Hold " + " ".join(words.slice(2))]); continue
		if words.size() >= 2 and _is_key(words[0]):
			out.append([words[0], " ".join(words.slice(1))]); continue
		out.append(["", s])
	return out

static func hintbar(ci: CanvasItem, center: Vector2, line: String, kk: float, a := 1.0) -> void:
	var items := parse_hints(line)
	var widths := []
	var total := 0.0
	var gap := 26.0 * kk
	for it in items:
		var w := (tw(it[1].to_upper(), 15.0 * kk, head) + (keycap_w(it[0], kk) + 9.0 * kk if it[0] != "" else 0.0))
		widths.append(w); total += w
	total += gap * maxf(0, items.size() - 1)
	var x := center.x - total * 0.5
	for i in items.size():
		var it: Array = items[i]
		if it[0] != "": keyhint(ci, Vector2(x, center.y), it[0], it[1], kk, a)
		else: text(ci, Vector2(x, center.y + 15.0 * kk * 0.36), it[1].to_upper(), 15.0 * kk, Color(TXT2, a), head)
		x += widths[i] + gap

static func keycap_w(key: String, kk: float) -> float:
	return maxf(26.0 * kk, tw(key.to_upper(), 15.0 * kk, head) + 14.0 * kk)

static func ease_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)
