class_name Mfd
extends Control
## Multi-function display content rendered into a SubViewport and shown on a cockpit screen.
## kinds: status, scanner, nav, comms, power. Reads live values from `data`.

var kind := "status"
var data := {}
var font: Font
var tt := 0.0
var refresh := true
var _last_readout := []
var _scan_size := Vector2.ZERO
var _scan_lines := PackedVector2Array()
static var _features: ArrayMesh
var _planet_surface: MeshInstance2D
var _planet_material: ShaderMaterial
var _grid: Node2D
var _graph_fill := PackedVector2Array()
var _graph_pts := PackedVector2Array()
var _graph_indices := PackedInt32Array()
static var _fill_colors := PackedColorArray([Color(0.42, 0.86, 1.0, 0.12)])
const C := Color(0.42, 0.86, 1.0)
const A := Color(1.0, 0.62, 0.22)
const R := Color(1.0, 0.3, 0.22)
const G := Color(0.4, 1.0, 0.6)

static func make(parent: Node3D, kind: String, size: Vector2, px: Vector2i, f: Font, pos: Vector3, rot: Vector3, data: Dictionary, display: Mfd = null) -> Mfd:
	var vp := SubViewport.new(); vp.size = px; vp.transparent_bg = false; vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(vp)
	var m := display if display else Mfd.new()
	m.kind = kind; m.font = f; m.data = data
	m.size = Vector2(px); vp.add_child(m)
	var mat := Mats.sm("lcd", {"tex": vp.get_texture(), "px": Vector2(px)})
	Kit.quad(parent, size, mat, pos, rot)
	return m

func _process(delta: float) -> void:
	tt += delta
	if not refresh:
		_last_readout.clear()
		return
	if _planet_material:
		_planet_material.set_shader_parameter("angle", fmod(tt * (0.08 if kind == "planet" else 0.05), TAU))
	# Keep the animated globe rendering, but let the two auxiliary LCDs
	# keep their last texture between changes (including the clock tick).
	if kind == "power" or kind == "comms" or kind == "planet":
		var key := [int(tt), size, data.get("keys_" + kind), data.get("speaker", "")]
		if kind == "power":
			key.append_array([data.get("power"), int(data.get("throttle", 0.0) * 100), data.get("jump_charge"), data.get("outbound")])
		elif kind == "comms":
			key.append(data.get("channel"))
		if (kind != "comms" or key[3] == "") and key == _last_readout: return
		_last_readout = key.duplicate(true)
		if kind != "planet":
			var panel := get_viewport() as SubViewport
			if panel: panel.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _scan(alpha: float):
	if _scan_size != size:
		_scan_size = size
		_scan_lines.clear()
		for y in range(0, int(size.y), 4):
			_scan_lines.append(Vector2(0, y))
			_scan_lines.append(Vector2(size.x, y))
	if not _scan_lines.is_empty(): draw_multiline(_scan_lines, Color(C, alpha), 1.0)

func _t(p: Vector2, s: String, sz: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	# Clock and gauge readouts supply the right margin as the endpoint.
	# draw_string expects the left end and a positive alignment width.
	if al == HORIZONTAL_ALIGNMENT_RIGHT and w < 0.:
		w = p.x
		p.x = 0.
	draw_string(font, p, s, al, w, sz, c)

func _frame(title: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.03))
	_scan(0.025)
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
	var vector:=data.has("vector_error")
	var reading:=("%.2f KM"%(d*.001)) if d>1000. else "%d M"%int(d)
	if vector:reading="%.1f°"%data.vector_error
	_t(Vector2(18,70),"OFFSET" if vector else "RANGE",13,Color(C,.7))
	_t(Vector2(18,102),reading,30,Color.WHITE)
	_t(Vector2(18, 134), "VELOCITY", 13, Color(C, 0.7)); _t(Vector2(18, 162), "%d M/S" % int(v), 24, Color.WHITE)
	_t(Vector2(18,192),"CHARGE" if vector else "ETA",13,Color(C,.7))
	var eta:=("%ds"%int(d/maxf(v,1.))) if v>1. else "--"
	_t(Vector2(18,218),"%d%%"%int(100.*data.jump_charge) if vector else eta,20,Color.WHITE)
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


# ------------------------------------------------------------------ wide main display
func _bar(p: Vector2, w: float, v: float, col := C) -> void:
	draw_rect(Rect2(p, Vector2(w, 6)), Color(col, 0.15))
	draw_rect(Rect2(p, Vector2(w * clampf(v, 0, 1), 6)), col)

func _rows(p: Vector2, n: int, w: float, seed_: int) -> void:
	for i in n:
		var len_ := w * (0.35 + 0.6 * fposmod(sin(float(i * 7 + seed_) * 12.9898) * 43758.5, 1.0))
		draw_rect(Rect2(p + Vector2(0, i * 9), Vector2(len_, 3)), Color(C, 0.35))

# One shared disc mesh for the two animated globes. The planet clock is
# simulation time, so a pause or a hidden display behaves like the other LCDs.
static func _globe_mesh() -> ArrayMesh:
	if _features: return _features
	const STEPS := 64
	var vertices := PackedVector2Array()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	for k in 140:
		var a := fposmod(sin(k * 3.7) * 1000.0, TAU)
		var b := fposmod(sin(k * 1.3) * 777.0, 1.0) * 2.0 - 1.0
		var radius := 0.05 + 0.07 * fposmod(k * 0.618, 1.0)
		var first := vertices.size()
		for i in STEPS:
			vertices.append(Vector2.from_angle(i * TAU / STEPS) * radius)
			coords.append(Vector2(a, b))
			if i >= 2: indices.append_array(PackedInt32Array([first, first + i - 1, first + i]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_INDEX] = indices
	_features = ArrayMesh.new()
	_features.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_features.custom_aabb = AABB(Vector3(-1.2,-1.2,-0.1), Vector3(2.4,2.4,0.2))
	return _features

func _globe(c: Vector2, r: float, tint: Color, rot: float) -> void:
	draw_circle(c, r, Color(0.02, 0.05, 0.08))
	if not _planet_surface:
		_planet_material = ShaderMaterial.new()
		_planet_material.shader = preload("res://shaders/mfd_globe.gdshader")
		_planet_material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		_planet_material.set_shader_parameter("angle", fmod(rot, TAU))
		_planet_surface = MeshInstance2D.new()
		_planet_surface.mesh = _globe_mesh()
		_planet_surface.material = _planet_material
		add_child(_planet_surface)
		_grid = Node2D.new()
		add_child(_grid)
		_grid.draw.connect(_draw_grid)
	if _planet_surface.position != c or _planet_surface.scale.x != r:
		_planet_surface.position = c
		_planet_surface.scale = Vector2(r, r)
		_grid.position = c
		_grid.queue_redraw()

func _draw_grid():
	var r := _planet_surface.scale.x
	for k in 5:
		var yy := (k - 2) / 2.5
		_grid.draw_arc(Vector2(0, yy * r), r * sqrt(1.0 - yy * yy), PI, TAU, 24, Color(C, 0.15), 1.0)
	_grid.draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(C, 0.8), 1.5, true)
	_grid.draw_arc(Vector2.ZERO, r * 1.08, -0.5, 1.2, 24, Color(C, 0.5), 1.0, true)

func _main() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.02, 0.03))
	_scan(0.02)
	var W := size.x; var H := size.y
	# frame and header
	# The topmost strip sits behind the illuminated lip from the pilot seat.
	# Keep destination and clearance in separate bays below it.
	draw_polyline(PackedVector2Array([Vector2(16, 62), Vector2(16, H - 16), Vector2(W - 16, H - 16), Vector2(W - 16, 62), Vector2(W * 0.7, 62), Vector2(W * 0.68, 67), Vector2(W * 0.32, 67), Vector2(W * 0.3, 62), Vector2(16, 62)]), Color(C, 0.55), 1.5, true)
	_t(Vector2(30, 50), data.get("ship_name","KESTREL 07") + "  //  FLIGHT", 24, Color(C, 0.9))
	_t(Vector2(W * .32, 50), data.get("nav_target", "NAV"), 23, Color(C, .93), HORIZONTAL_ALIGNMENT_CENTER, W * .36)
	_t(Vector2(W - 30, 50), data.get("dock_msg", ""), 23, Color(C, .95), HORIZONTAL_ALIGNMENT_RIGHT)
	# left: ship schematic + system bars
	var sc := Vector2(W * 0.12, H * 0.55)
	var fold := float(data.get("wing_fold",0.0))
	var tip := Vector2(70,55).lerp(Vector2(36,32),fold)
	var pts := [Vector2(0,-120),Vector2(11,-96),Vector2(20,-67),Vector2(23,-39),Vector2(28,-8),
		Vector2(35,20),tip,Vector2(31,39),
		Vector2(23,38),Vector2(21,98),Vector2(17,112),Vector2(0,112)]
	for i in range(pts.size()-2,0,-1): pts.append(pts[i]*Vector2(-1,1))
	var pp := PackedVector2Array()
	for p in pts: pp.append(sc + p * 0.9)
	pp.append(pp[0])
	draw_colored_polygon(pp.slice(0, pp.size() - 1), Color(C, 0.1))
	draw_polyline(pp, C, 3.0, true)
	draw_arc(sc+Vector2(0,-64),12,0,PI,14,C,2.0,true)
	if fold > 0:
		draw_rect(Rect2(sc+Vector2(-33,19),Vector2(66,10)),Color(C,fold),false,2.5)
	draw_rect(Rect2(sc+Vector2(-24,33),Vector2(48,9)),Color(C,0.8),false,2.0)
	for i in [-1,0,1]: draw_line(sc+Vector2(i*11,82),sc+Vector2(i*11,100),C,2.0)
	var sysv := [["SYS", 0.82], ["PWR", 0.4 + data.get("throttle", 0.0) * 0.55], ["SHD", 0.9], ["HUL", data.get("hull", 1.0)]]
	for i in 4:
		var y := H * 0.3 + i * 50
		_t(Vector2(W * 0.21, y), sysv[i][0], 28, Color(C, 0.95))
		draw_rect(Rect2(W * 0.21 + 80, y - 16, 190, 10), Color(C, 0.15)); draw_rect(Rect2(W * 0.21 + 80, y - 16, 190 * clampf(sysv[i][1], 0, 1), 10), C)
	# centre: scanner with heading
	var c := Vector2(W * 0.5, H * 0.56); var r := H * 0.36
	for k in 3: draw_arc(c, r * (k + 1) / 3.0, 0, TAU, 64, Color(C, 0.6 if k == 2 else 0.3), 3.0 if k == 2 else 1.5, true)
	for k in 36:
		var a := TAU * k / 36.0
		draw_line(c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a), sin(a)) * (r + (10 if k % 3 == 0 else 5)), Color(C, 0.6), 1.0)
	var sw := fmod(tt * 1.4, TAU)
	for k in 14: draw_line(c, c + Vector2(cos(sw - k * 0.04), sin(sw - k * 0.04)) * r, Color(C, 0.14 * (1.0 - k / 14.0)), 2.0)
	for b in data.get("blips3d", []):
		var v: Vector3 = b[0]
		var p := c + Vector2(v.x, -v.z) * r
		if p.distance_to(c) > r: p = c + (p - c).normalized() * r
		var col: Color = b[1]
		if b.size() > 2:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(7, 0), p + Vector2(0, 7), p + Vector2(-7, 0)]), Color(A, 0.9))
			_t(p + Vector2(10, -6), b[2], 13, A)
		else: draw_circle(p, 3.0, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(10, 10), c + Vector2(0, 4), c + Vector2(-10, 10)]), C)
	# right: target body + readouts
	_globe(Vector2(W * 0.8, H * 0.42), H * 0.17, Color(0.55, 0.62, 0.7), tt * 0.05)
	_t(Vector2(W * 0.88, H * 0.27), "OFFSET" if data.has("vector_error") else "TGT", 14, Color(C, 0.7))
	var d: float = data.get("dist", 0.0)
	var distance_text := ("%.1f km" % (d / 1000.0)) if d > 1000 else ("%d m" % int(d))
	if data.has("vector_error"):distance_text="%.1f°"%data.vector_error
	_t(Vector2(W * 0.88, H * 0.38), distance_text, 32, Color.WHITE)
	_t(Vector2(W * 0.88, H * 0.48), "%d m/s" % int(data.get("speed", 0.0)), 24, Color(C, 0.9))
	var vals:Array=data.get("power",[.7,.45,.85,.3])
	for i in 4:_bar(Vector2(W*.7,H*.68+i*18),W*.24,vals[i],Color(C,.8))
	_rows(Vector2(36, H - 60), 4, W * 0.18, 3)
	_rows(Vector2(W * 0.7, H - 60), 4, W * 0.2, 9)

func _planet() -> void:
	_frame("NAV BODY  ·  KEPLER-9 b")
	_globe(Vector2(size.x * 0.36, size.y * 0.52), size.y * 0.3, Color(0.5, 0.62, 0.72), tt * 0.08)
	var x := size.x * 0.68
	_t(Vector2(x, 70), "ORBIT", 13, Color(C, 0.7)); _t(Vector2(x, 94), "LEO 1,310 KM", 16, Color.WHITE)
	_t(Vector2(x, 124), "GRAV", 13, Color(C, 0.7)); _t(Vector2(x, 148), "0.97 g", 16, Color.WHITE)
	_t(Vector2(x, 178), "ATMO", 13, Color(C, 0.7)); _t(Vector2(x, 202), "N2 / O2", 16, Color.WHITE)
	_rows(Vector2(x, 230), 6, size.x * 0.25, 5)

func _graph() -> void:
	_frame("REACTOR  ·  FLUX")
	var r := Rect2(24, 50, size.x - 48, size.y - 110)
	for k in 6: draw_line(Vector2(r.position.x, r.position.y + k * r.size.y / 5.0), Vector2(r.end.x, r.position.y + k * r.size.y / 5.0), Color(C, 0.12), 1.0)
	# The curve is monotone in x. Its fill always has the same triangle
	# connectivity, so there is no need to triangulate a polygon per frame.
	if _graph_indices.is_empty():
		_graph_fill.resize(240)
		_graph_pts.resize(120)
		for i in 119:
			var j := i * 2
			_graph_indices.append_array(PackedInt32Array([j, j+1, j+2, j+2, j+1, j+3]))
	for i in 120:
		var x := r.position.x + i * r.size.x / 119.0
		var v := 0.5 + 0.25 * sin(i * 0.17 + tt * 1.5) + 0.12 * sin(i * 0.53 - tt * 2.3) + 0.08 * sin(i * 1.7 + tt)
		var p := Vector2(x, r.end.y - v * r.size.y)
		_graph_pts[i] = p
		_graph_fill[i * 2] = p
		_graph_fill[i * 2 + 1] = Vector2(x, r.end.y)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _graph_indices, _graph_fill, _fill_colors)
	draw_polyline(_graph_pts, C, 1.6, true)
	for i in 8:
		var h := (0.3 + 0.6 * fposmod(sin(i * 4.1 + floor(tt * 2.0)) * 99.0, 1.0)) * 40.0
		draw_rect(Rect2(r.end.x - 90 + i * 11, r.position.y + 40 - h, 7, h), Color(A, 0.8))
