class_name Mfd
extends Control
## Multi-function display content rendered into a SubViewport and shown on a cockpit screen.
## The Kestrel uses main, planet, graph, comms and power. All read shared flight data.

var kind := "status"
var data := {}
var font: Font
var tt := 0.0
var refresh := true
var _next_frame := 0.
var _scan_lines := PackedVector2Array()
const C := Color(0.42, 0.86, 1.0)
const A := Color(1.0, 0.62, 0.22)
const R := Color(1.0, 0.3, 0.22)
const G := Color(0.4, 1.0, 0.6)

static func make(parent: Node3D, kind: String, size: Vector2, px: Vector2i, f: Font, pos: Vector3, rot: Vector3, data: Dictionary) -> Mfd:
	var vp := SubViewport.new(); vp.size = px; vp.transparent_bg = false; vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(vp)
	var m := Mfd.new(); m.kind = kind; m.font = f; m.data = data
	m.size = Vector2(px); vp.add_child(m)
	var mat := Mats.sm("lcd", {"tex": vp.get_texture(), "px": Vector2(px), "laminated": true})
	Kit.quad(parent, size, mat, pos, rot)
	return m

func _process(delta: float) -> void:
	tt += delta
	if refresh and kind == "main":
		travel.x = fposmod(travel.x + delta * data.get("speed", 0.) * .009, TAU)
		travel.y = fposmod(travel.y + delta * data.get("throttle", 0.) * 7., TAU)
	# Instruments use the simulation clock even when the viewport sleeps.
	# Limit offscreen rendering, not the frequency of flight data updates.
	if not refresh or tt < _next_frame: return
	var interval := 1. / 60. if kind == "main" else 1. / 30.
	_next_frame = maxf(_next_frame + interval, tt + interval * .5)
	(get_viewport() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _scan(alpha: float) -> void:
	if _scan_lines.is_empty():
		for y in range(0, int(size.y), 4):
			_scan_lines.append(Vector2(0, y))
			_scan_lines.append(Vector2(size.x, y))
	draw_multiline(_scan_lines, Color(C, alpha), 1.)

func _t(p: Vector2, s: String, sz: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(font, p, s, al, w, sz, c)

func _frame(title: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.03))
	_scan(.025)
	draw_rect(Rect2(6, 6, size.x - 12, size.y - 12), Color(C, 0.35), false, 1.0)
	draw_rect(Rect2(6, 6, size.x - 12, 26), Color(C, 0.12))
	_t(Vector2(14, 25), title, 15, C)
	_t(Vector2(size.x - 14, 25), "%02d:%02d" % [int(tt / 60) % 60, int(tt) % 60], 13, Color(C, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, -1)
	# soft-key labels along the bottom (matching the physical bezel buttons)
	var keys: Array = data.get("keys_" + kind, ["MODE", "RNG", "SEL", "BACK"])
	for i in keys.size():
		var x := 14 + i * (size.x - 28) / keys.size()
		draw_rect(Rect2(x, size.y - 30, (size.x - 28) / keys.size() - 6, 20), Color(C, 0.1))
		_t(Vector2(x + 6, size.y - 15), keys[i], 12, Color(C, 0.8))

func _draw() -> void:
	match kind:
		"status": _status()
		"scanner": _scanner()
		"nav": _nav()
		"comms": _comms()
		"power": _power()
		"main": _main()
		"planet": _planet()
		"graph": _graph()

func _status() -> void:
	_frame("SHIP STATUS  ·  " + data.get("ship_name","KESTREL 07"))
	var c := Vector2(size.x * 0.36, size.y * 0.55)
	# top-down ship silhouette with shield arcs
	var pts := [Vector2(0, -80), Vector2(12, -40), Vector2(16, 10), Vector2(54, 30), Vector2(58, 60), Vector2(18, 58), Vector2(12, 74), Vector2(-12, 74), Vector2(-18, 58), Vector2(-58, 60), Vector2(-54, 30), Vector2(-16, 10), Vector2(-12, -40)]
	var pp := PackedVector2Array()
	for p in pts: pp.append(c + p)
	pp.append(pp[0])
	draw_polyline(pp, C, 1.6, true)
	draw_colored_polygon(pp.slice(0, pp.size() - 1), Color(C, 0.08))
	var sh: Array = data.get("shields", [1.0, 0.9, 1.0, 0.85])
	for i in 4:
		var a0 := -PI * 0.5 + i * PI * 0.5 - PI * 0.22
		var col := G if sh[i] > 0.6 else (A if sh[i] > 0.3 else R)
		draw_arc(c, 100, a0, a0 + PI * 0.44 * sh[i], 24, Color(col, 0.85), 3.0, true)
	var sys := [["HULL", data.get("hull", 1.0)], ["JUMP CORE", data.get("core", 0.94)], ["REACTOR", 0.98], ["LIFE SUP", 1.0], ["RCS", 0.91]]
	for i in sys.size():
		var y := 60 + i * 36
		var v: float = sys[i][1]
		_t(Vector2(size.x * 0.66, y), sys[i][0], 13, Color(C, 0.85))
		draw_rect(Rect2(size.x * 0.66, y + 6, size.x * 0.28, 7), Color(C, 0.12))
		draw_rect(Rect2(size.x * 0.66, y + 6, size.x * 0.28 * v, 7), G if v > 0.6 else A)
		_t(Vector2(size.x - 14, y), "%d%%" % int(v * 100), 12, Color(C, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, -1)

func _scanner() -> void:
	_frame("SCAN  ·  %s" % data.get("range_lbl", "8 KM"))
	var c := Vector2(size.x * 0.5, size.y * 0.55)
	var r := size.y * 0.38
	draw_set_transform(c, 0.0, Vector2(1.0, 0.45))
	for k in 4: draw_arc(Vector2.ZERO, r * (k + 1) / 4.0, 0, TAU, 48, Color(C, 0.35), 1.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(C, 0.25), 1.0)
	draw_line(c - Vector2(0, r * 0.45), c + Vector2(0, r * 0.45), Color(C, 0.25), 1.0)
	var sw := fmod(tt * 1.2, TAU)
	draw_set_transform(c, 0.0, Vector2(1.0, 0.45))
	for k in 10: draw_line(Vector2.ZERO, Vector2(cos(sw - k * 0.05), sin(sw - k * 0.05)) * r, Color(C, 0.2 * (1.0 - k / 10.0)), 2.0)
	draw_set_transform(Vector2.ZERO)
	for b in data.get("blips3d", []):
		var v: Vector3 = b[0]  # x right, y up, z forward (normalised to range)
		var base := c + Vector2(v.x, -v.z * 0.45) * r
		var top := base - Vector2(0, v.y * r * 0.6)
		var col: Color = b[1]
		draw_line(base, top, Color(col, 0.6), 1.0)
		draw_circle(base, 2.0, Color(col, 0.5))
		draw_rect(Rect2(top - Vector2(3, 3), Vector2(6, 6)), col)
		if b.size() > 2: _t(top + Vector2(6, -4), b[2], 11, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 5), c + Vector2(-5, 5)]), Color.WHITE)

func _nav() -> void:
	_frame("NAV  ·  %s" % data.get("nav_target", "HIGH COUNCIL RELAY"))
	var d: float = data.get("dist", 0.0)
	var v: float = data.get("speed", 0.0)
	_t(Vector2(18, 70), "RANGE", 13, Color(C, 0.7)); _t(Vector2(18, 102), ("%.2f KM" % (d / 1000.0)) if d > 1000 else ("%d M" % int(d)), 30, Color.WHITE)
	_t(Vector2(18, 134), "VELOCITY", 13, Color(C, 0.7)); _t(Vector2(18, 162), "%d M/S" % int(v), 24, Color.WHITE)
	_t(Vector2(18, 192), "ETA", 13, Color(C, 0.7)); _t(Vector2(18, 218), ("%ds" % int(d / maxf(v, 1.0))) if v > 1.0 else "--", 20, Color.WHITE)
	# docking alignment cross
	var c := Vector2(size.x * 0.7, size.y * 0.52)
	var rr := size.y * 0.32
	draw_arc(c, rr, 0, TAU, 48, Color(C, 0.4), 1.0, true)
	draw_arc(c, rr * 0.35, 0, TAU, 32, Color(C, 0.4), 1.0, true)
	draw_line(c - Vector2(rr, 0), c + Vector2(rr, 0), Color(C, 0.3), 1.0); draw_line(c - Vector2(0, rr), c + Vector2(0, rr), Color(C, 0.3), 1.0)
	var off: Vector2 = data.get("align", Vector2.ZERO)
	var p := c + off.limit_length(1.0) * rr
	var ok := off.length() < 0.25
	draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), G if ok else A, false, 2.0)
	_t(Vector2(c.x - rr, c.y + rr + 22), data.get("dock_msg", "DOCKING: NOT REQUESTED"), 13, G if ok else Color(C, 0.8))

func _comms() -> void:
	_frame("COMMS  ·  %s" % data.get("channel", "CH 7 · COUNCIL"))
	var who: String = data.get("speaker", "")
	var live := who != ""
	var pr := Rect2(18, 44, 120, 140)
	draw_rect(pr, Color(C, 0.08)); draw_rect(pr, Color(C, 0.4), false, 1.0)
	draw_circle(pr.get_center() + Vector2(0, -16), 28, Color(C, 0.25 if live else 0.1))
	draw_rect(Rect2(pr.position + Vector2(24, 92), Vector2(72, 48)), Color(C, 0.25 if live else 0.1))
	_t(Vector2(152, 66), who if live else "NO CARRIER", 18, Color.WHITE if live else Color(C, 0.5))
	_t(Vector2(152, 90), "ENCRYPTED · DELAY 0.4s" if live else "", 12, Color(C, 0.7))
	var pts := PackedVector2Array()
	for i in 90:
		var x := 152 + i * (size.x - 172) / 90.0
		var a := 0.0
		if live: a = sin(i * 0.5 + tt * 18.0) * 0.5 + sin(i * 1.7 - tt * 31.0) * 0.3 + (randf() - 0.5) * 0.4
		pts.append(Vector2(x, 150 + a * 26))
	draw_polyline(pts, A if live else Color(C, 0.4), 1.6, true)

func _power() -> void:
	_frame("POWER  ·  DRIVE")
	var labels := ["ENG", "SYS", "WPN", "JMP"]
	var vals: Array = data.get("power", [0.7, 0.5, 0.2, 0.4])
	for i in 4:
		var x := 26 + i * (size.x - 52) / 4.0
		var h := size.y - 110
		draw_rect(Rect2(x, 46, 34, h), Color(C, 0.1))
		var v: float = vals[i]
		for k in 12:
			if float(k) / 12.0 < v: draw_rect(Rect2(x + 2, 46 + h - (k + 1) * h / 12.0 + 2, 30, h / 12.0 - 3), A if i == 3 else C)
		_t(Vector2(x, 46 + h + 18), labels[i], 12, Color(C, 0.85))
	var thr: float = data.get("throttle", 0.0)
	_t(Vector2(size.x - 120, 70), "THROTTLE", 12, Color(C, 0.7))
	_t(Vector2(size.x - 120, 100), "%d%%" % int(thr * 100), 26, Color.WHITE)
	var jc: float = data.get("jump_charge", 0.0)
	_t(Vector2(size.x - 120, 140), "CRUISE" if data.get("outbound", false) else "JUMP CHG", 12, Color(C, 0.7))
	draw_rect(Rect2(size.x - 120, 150, 100, 8), Color(A, 0.15)); draw_rect(Rect2(size.x - 120, 150, 100 * jc, 8), A)


# The forward glass uses its existing 2D viewport. The shader sits behind
# native text, so the optics never smear the scale markings or the digits.
const FROST := Color("cff5ff")
const SKY := Color("78e3ff")
const PEACH := Color("ffb47c")
const DIRECTOR := Vector2(800., 233.)
const PITCH_STEP := 12.0 # pixels per degree
var optics: ShaderMaterial
var travel := Vector2.ZERO

func _ready() -> void:
	match kind:
		"main": optics = Mats.sm("flight_glass")
		"planet": optics = Mats.sm("flight_nav")
		"graph": optics = Mats.sm("flight_scan", {"plates": preload("res://assets/ui/kestrel_scan.png")})
		_: return
	var glass := ColorRect.new()
	glass.size = size
	glass.show_behind_parent = true
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.material = optics
	add_child(glass)

func _director(bank: float, pitch: float) -> void:
	optics.set_shader_parameter("bank", bank)
	optics.set_shader_parameter("pitch", pitch * PITCH_STEP)
	# The zero is provided by the atmospheric limb itself. The moving ladder
	# is drawn in the same rotated frame. The split cue stays with the ship.
	draw_set_transform(DIRECTOR, bank)
	var first := floori(pitch / 5.) * 5
	for angle in range(first - 10, first + 16, 5):
		if angle == 0 or absi(angle) > 90: continue
		var y := (pitch - angle) * PITCH_STEP
		var fade := 1. - smoothstep(86., 154., absf(y))
		var major := angle % 10 == 0
		for side in [-1., 1.]:
			var x: float = side * (108. if major else 77.)
			# Fade the pitch ladder where it passes under the two fixed blades.
			var row := absf(Vector2(x*.73,y).rotated(bank).y)
			var ink := Color(FROST, (.95 if major else .7) * fade * smoothstep(15.,38.,row))
			draw_line(Vector2(side*42.,y), Vector2(x,y), ink, 3.5, true)
			if major:
				draw_line(Vector2(x,y), Vector2(x,y+signi(angle)*11.), ink, 3., true)
				var label := Vector2(146.*side, y)
				var screen_y := absf(label.rotated(bank).y)
				ink.a *= smoothstep(24.,42.,screen_y) * (1. - smoothstep(116.,143.,screen_y))
				if ink.a > .01:
					Ui.text(self, label+Vector2(-28.,10.), str(absi(angle)), 33, ink, Ui.mono, HORIZONTAL_ALIGNMENT_CENTER, 56.)
	draw_set_transform(DIRECTOR)
	for side in [-1., 1.]:
		var blade := PackedVector2Array([Vector2(side*209.,-3.), Vector2(side*83.,-7.),
			Vector2(side*34.,11.), Vector2(side*82.,6.), Vector2(side*174.,5.)])
		var rim := PackedVector2Array([blade[0],blade[1],blade[2]])
		draw_polyline(rim, Color("001227db"), 14., true)
		draw_polygon(blade, PackedColorArray([Color(SKY, .2), Color.WHITE, FROST, SKY, Color(SKY, .26)]))
		draw_polyline(rim, Color.WHITE, 3., true)
	draw_line(Vector2(0,-13), Vector2(0,13), Color("071627cb"), 15., true)
	draw_line(Vector2(0,-11), Vector2(0,11), Color.WHITE, 6., true)
	draw_set_transform(Vector2.ZERO)
	var degrees := roundi(absf(rad_to_deg(bank)))
	var turn := (" L" if bank > 0. else " R") if degrees else ""
	_read_axis(72., "PITCH", "%d°" % roundi(pitch))
	_read_axis(417., "BANK", "%d°" % degrees + turn)

func _read_axis(y: float, title: String, value: String) -> void:
	var w := Ui.tw(title, 32, Ui.head_wide) + 22.
	var x := DIRECTOR.x - (w + Ui.tw(value, 44, Ui.body_m)) * .5
	Ui.band(self, Rect2(x-71.,y-50.,(DIRECTOR.x-x)*2.+142.,74.), Color("031125bf"))
	Ui.text(self, Vector2(x,y), title, 32, Color("97d6ec"), Ui.head_wide)
	Ui.text(self, Vector2(x+w,y+3.), value, 44, Color.WHITE, Ui.body_m)

# The port tape scrolls past a fixed index. On starboard the index moves
# along the stationary idle-to-full quadrant of the throttle lever.
func _tape(speed: float, thrust: float, port: bool) -> void:
	var side := -1. if port else 1.
	var accent := SKY if port else PEACH
	var start := maxi(0, floori(speed/10.)-10) if port else 0
	var finish := start + 21 if port else 21
	for i in range(start, finish):
		var dy := (speed - i*10.) * 2.1 if port else 164. - i*16.4
		if absf(dy) > 205.: continue
		var pos := DIRECTOR + Vector2(side*(661.+.00085*dy*dy), dy)
		var major := i % 5 == 0
		var alpha := 1. - smoothstep(155., 218., absf(dy))
		var ink := Color(FROST, alpha * (.94 if major else .45))
		if not port and i <= thrust*20.: ink = accent
		draw_line(pos, pos + Vector2(side*(29. if major else 15.),0), ink, 3.5 if major else 2.4, true)
		if major and (port or i % 10 == 0):
			var label := str(i*10 if port else i*5)
			Ui.text(self, pos + Vector2(side*67. - 35.,10.), label, 30, ink, Ui.cond, HORIZONTAL_ALIGNMENT_CENTER, 70.)
	var y := 0. if port else 164. - thrust*328.
	var mark := DIRECTOR + Vector2(side*(661.+.00085*y*y),y)
	draw_line(mark - Vector2(side*20.,0), mark+Vector2(side*19.,0), Color(accent,.42), 15., true)
	draw_line(mark - Vector2(side*20.,0), mark+Vector2(side*19.,0), Color.WHITE, 5., true)

func _readout(x: float, label: String, value: String, unit: String, accent: Color) -> void:
	var sz := 108 if value.length() >= 4 else 133
	var w := Ui.tw(value,sz,Ui.body_m)
	var start := x - .5*(w + 17. + Ui.tw(unit,50,Ui.body_m))
	Ui.text(self, Vector2(x-166.,126.), label, 42, accent, Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, 332.)
	draw_string(Ui.body_m, Vector2(start,276.), value, HORIZONTAL_ALIGNMENT_LEFT, -1., sz, Color.WHITE)
	Ui.text(self, Vector2(start+w+17.,273.), unit, 50, accent, Ui.body_m)

func _main() -> void:
	var speed: float = data.get("speed",0.)
	var thrust: float = data.get("throttle",0.)
	optics.set_shader_parameter("load_level", Vector2(clampf(speed/data.get("max_speed",650.),0.,1.),thrust))
	optics.set_shader_parameter("travel", travel)
	_director(data.get("bank",0.), rad_to_deg(data.get("pitch",0.)))
	_tape(speed, thrust, true)
	_tape(speed, thrust, false)
	_readout(338., "VELOCITY", str(roundi(speed)), "m/s", SKY)
	_readout(1286., "THRUST", str(roundi(thrust*100.)), "%", PEACH)
	_scan(.02)

# Inboard typography stays inside the seated camera frustum even when
# the outer ends of the angled displays are cropped by the canopy.
func _planet() -> void:
	var outbound: bool = data.get("outbound", false)
	var bearing: float = data.get("bearing", 0.)
	var charge: float = data.get("jump_charge", 0.)
	var dist: float = data.get("dist", 0.)
	optics.set_shader_parameter("course", deg_to_rad(bearing))
	optics.set_shader_parameter("charge", charge)
	var direction: Vector2 = data.get("align", Vector2.ZERO)
	var tip := Vector2(345,110) + direction.limit_length(1.) * Vector2(36.,55.)
	var route := 1. - clampf(dist/16000., 0., 1.)
	if outbound:
		tip = Vector2(376,49)
		route = charge
	var base := Vector2(176,367)
	var ctrl := Vector2(235,91)
	# A single great arc and a lit moving fix. The outbound arc doubles as
	# the cruise accumulator, including whenever the pilot releases Space.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var accent := Color("bdbeff") if outbound else SKY
	for i in 65:
		var f := i / 64.
		points.append(base.lerp(ctrl,f).lerp(ctrl.lerp(tip,f),f))
		colors.append(Color(accent, 1. if f <= route else .36))
	draw_polyline(points, Color("031424b0"), 8., true)
	draw_polyline_colors(points, colors, 4., true)
	var fix := base.lerp(ctrl,route).lerp(ctrl.lerp(tip,route),route)
	draw_circle(fix, 16., Color(accent,.23), true, -1., true)
	draw_circle(fix, 7., Color.WHITE, true, -1., true)
	draw_circle(tip, 13.+4.*sin(tt*2.), Color(PEACH,.28), true, -1., true)
	draw_circle(tip, 7., PEACH, true, -1., true)
	var label := "CRUISE" if outbound else "BAY 03"
	var number := str(roundi(charge*100.)) if outbound else ("%.1f" % (dist*.001) if dist >= 1000. else str(roundi(dist)))
	var units := "%" if outbound else ("km" if dist >= 1000. else "m")
	Ui.text(self, Vector2(378.,93.), label, 41, accent, Ui.head_wide, HORIZONTAL_ALIGNMENT_RIGHT, 252.)
	var offset := Ui.tw(units,44,Ui.body_m)
	Ui.text(self, Vector2(287.,206.), number, 94, Color.WHITE, Ui.body_m, HORIZONTAL_ALIGNMENT_RIGHT, 326.-offset)
	Ui.text(self, Vector2(630.-offset,205.), units, 44, accent, Ui.body_m)
	Ui.hgrad(self, Rect2(356.,247.,274.,2.), Color(accent,0.), Color(accent,.75))
	Ui.text(self, Vector2(332.,323.), "HDG", 31, FROST, Ui.head_wide, HORIZONTAL_ALIGNMENT_RIGHT, 163.)
	Ui.text(self, Vector2(496.,326.), "%03d°" % posmod(roundi(bearing),360), 49, FROST, Ui.mono, HORIZONTAL_ALIGNMENT_RIGHT, 134.)
	_scan(.027)

var displayed_ship := 0

func _graph() -> void:
	var index: int = data.get("ship_index",0)
	if index != displayed_ship:
		displayed_ship = index
		optics.set_shader_parameter("plates",load(preload("res://scripts/ship_roster.gd").scan_path(index)))
	var health: float = data.get("hull",1.)
	var service: float = data.get("repair",0.)
	var sweep: float = data.get("wing_fold",0.)
	optics.set_shader_parameter("sweep", sweep)
	optics.set_shader_parameter("integrity", health)
	optics.set_shader_parameter("service", service)
	optics.set_shader_parameter("drive", data.get("throttle",0.))
	optics.set_shader_parameter("clock", tt)
	var ink := SKY if health >= 1. else PEACH
	var value := str(roundi(health*100.))
	var status := "LIFT LOCKED" if sweep >= 1. else ("VECTORING" if sweep > .0 else "DRIVE ONLINE")
	if sweep < 0.: status = "COMBAT" if sweep <= -1. else "SHIFTING"
	if health < 1.: status = "IDLE + R" if service <= 0. else "REPAIR  %d%%" % roundi(service*100.)
	Ui.text(self, Vector2(68.,93.), "HULL", 41, ink, Ui.head_wide)
	Ui.text(self, Vector2(63.,206.), value, 94, Color.WHITE, Ui.body_m)
	Ui.text(self, Vector2(78.+Ui.tw(value,94,Ui.body_m),205.), "%", 44, ink, Ui.body_m)
	Ui.hgrad(self, Rect2(68.,247.,253.,2.), Color(ink,.75), Color(ink,0.))
	Ui.text(self, Vector2(68.,322.), status, 33, FROST if health>=1. else ink, Ui.head_wide)
	_scan(.027)
