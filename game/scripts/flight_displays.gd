extends Mfd
## The three forward instruments keep their own cadence on the existing LCDs.
## The lower power and comms panels continue to use the standard Mfd driver.
var _speed_tape: Node2D
var _thrust_tape: Node2D
var _digits: Node2D
var _glass_lines: Node2D
var _nav_text: Node2D
var _nav_key := []
var _next_frame := 0.
var _raster_lines := PackedVector2Array()

func _process(delta: float) -> void:
	tt += delta
	if refresh and kind == "main":
		travel.x = fposmod(travel.x + delta * data.get("speed", 0.) * .009, TAU)
		travel.y = fposmod(travel.y + delta * data.get("throttle", 0.) * 7., TAU)
	# Instruments use the simulation clock even when the viewport sleeps.
	# Limit offscreen rendering, not the frequency of flight data updates.
	if not refresh:
		if not _last_readout.is_empty(): _last_readout.clear()
		if not _nav_key.is_empty(): _nav_key.clear()
		return
	if tt < _next_frame: return
	var interval := 1. / 60. if kind == "main" else 1. / 30.
	_next_frame = maxf(_next_frame + interval, tt + interval * .5)
	# Keep the shader animation running at the native LCD cadence. Reuse
	# text and tape geometry while their input values match exactly.
	var panel := get_viewport() as SubViewport
	if kind == "main":
		var speed: float = data.get("speed", 0.)
		var thrust: float = data.get("throttle", 0.)
		var bank: float = data.get("bank", 0.)
		var pitch: float = data.get("pitch", 0.)
		var reset: bool = _last_readout.is_empty() or size != _last_readout[0]
		var velocity_changed: bool = reset or speed != _last_readout[1] or data.get("max_speed",650.) != _last_readout[5]
		var thrust_changed: bool = reset or thrust != _last_readout[2]
		var tilt_changed: bool = reset or bank != _last_readout[3] or pitch != _last_readout[4]
		if not (velocity_changed or thrust_changed or tilt_changed or travel != _presented_travel): return
		if velocity_changed or thrust_changed:
			optics.set_shader_parameter("load_level", Vector2(clampf(speed/data.get("max_speed",650.),0.,1.),thrust))
			if velocity_changed: _speed_tape.queue_redraw()
			if thrust_changed: _thrust_tape.queue_redraw()
			if reset or roundi(speed) != roundi(_last_readout[1]) or roundi(thrust*100.) != roundi(_last_readout[2]*100.):
				_digits.queue_redraw()
		if reset: _glass_lines.queue_redraw()
		if tilt_changed: queue_redraw()
		if velocity_changed or thrust_changed or tilt_changed:
			_last_readout = [size, speed, thrust, bank, pitch, data.get("max_speed",650.)]
		_presented_travel = travel
		optics.set_shader_parameter("travel", travel)
		panel.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	elif kind == "graph":
		var index: int = data.get("ship_index",0)
		if index != displayed_ship:
			displayed_ship = index
			optics.set_shader_parameter("plates",load(preload("res://scripts/ship_roster.gd").scan_path(index)))
			_last_readout.clear()
		var health: float = data.get("hull",1.)
		var service: float = data.get("repair",0.)
		var sweep: float = data.get("wing_fold",0.)
		optics.set_shader_parameter("clock", tt)
		optics.set_shader_parameter("sweep", sweep)
		optics.set_shader_parameter("integrity", health)
		optics.set_shader_parameter("service", service)
		optics.set_shader_parameter("drive", data.get("throttle",0.))
		panel.render_target_update_mode = SubViewport.UPDATE_ONCE
		var key := [size, roundi(health*100.), health >= 1., service <= 0., roundi(service*100.), sweep > .98]
		if key == _last_readout: return
		_last_readout = key
	elif kind == "planet":
		var outbound: bool = data.get("outbound", false)
		var dist: float = data.get("dist",0.)
		var number := str(roundi(data.get("jump_charge",0.)*100.)) if outbound else ("%.1f" % (dist*.001) if dist >= 1000. else str(roundi(dist)))
		var axis: float = data.get("vector_error",0.)
		var key := [size, outbound, data.get("destination"), number, dist >= 1000.,
			["%.1f" % axis, axis <= 4.5] if data.has("vector_error") else posmod(roundi(data.get("bearing",0.)),360)]
		if key != _nav_key:
			_nav_key = key
			_nav_text.queue_redraw()
	panel.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _raster(alpha: float, canvas: CanvasItem = self) -> void:
	if _scan_size != size:
		_scan_size = size
		_raster_lines.clear()
		for y in range(0, int(size.y), 4):
			_raster_lines.append(Vector2(0, y))
			_raster_lines.append(Vector2(size.x, y))
	canvas.draw_multiline(_raster_lines, Color(C, alpha), 1.)

# The forward glass uses its existing 2D viewport. The shader sits behind
# native text, so the optics never smear the scale markings or the digits.
const FROST := Color("cff5ff")
const SKY := Color("78e3ff")
const PEACH := Color("ffb47c")
const DIRECTOR := Vector2(800., 233.)
const PITCH_STEP := 12.0 # pixels per degree
var displayed_ship := 0
var optics: ShaderMaterial
var travel := Vector2.ZERO
var _presented_travel := Vector2.ZERO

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
	# Children retain the original painter's order. The attitude ladder
	# stays on the parent, above the shader and below both curved scales.
	if kind == "main":
		_speed_tape = _layer(_tape.bind(true))
		_thrust_tape = _layer(_tape.bind(false))
		_digits = _layer(_draw_digits)
		_glass_lines = _layer(_draw_raster)
	elif kind == "planet":
		_nav_text = _layer(_draw_nav_text)

func _layer(paint: Callable) -> Node2D:
	var canvas := Node2D.new()
	canvas.draw.connect(paint)
	add_child(canvas)
	return canvas

func _draw_raster() -> void:
	_raster(.02, _glass_lines)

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
func _tape(port: bool) -> void:
	var canvas := _speed_tape if port else _thrust_tape
	var speed: float = data.get("speed",0.)
	var thrust: float = data.get("throttle",0.)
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
		canvas.draw_line(pos, pos + Vector2(side*(29. if major else 15.),0), ink, 3.5 if major else 2.4, true)
		if major and (port or i % 10 == 0):
			var label := str(i*10 if port else i*5)
			Ui.text(canvas, pos + Vector2(side*67. - 35.,10.), label, 30, ink, Ui.cond, HORIZONTAL_ALIGNMENT_CENTER, 70.)
	var y := 0. if port else 164. - thrust*328.
	var mark := DIRECTOR + Vector2(side*(661.+.00085*y*y),y)
	canvas.draw_line(mark - Vector2(side*20.,0), mark+Vector2(side*19.,0), Color(accent,.42), 15., true)
	canvas.draw_line(mark - Vector2(side*20.,0), mark+Vector2(side*19.,0), Color.WHITE, 5., true)

func _readout(x: float, label: String, value: String, unit: String, accent: Color) -> void:
	var sz := 108 if value.length() >= 4 else 133
	var w := Ui.tw(value,sz,Ui.body_m)
	var start := x - .5*(w + 17. + Ui.tw(unit,50,Ui.body_m))
	Ui.text(_digits, Vector2(x-166.,126.), label, 42, accent, Ui.head_wide, HORIZONTAL_ALIGNMENT_CENTER, 332.)
	_digits.draw_string(Ui.body_m, Vector2(start,276.), value, HORIZONTAL_ALIGNMENT_LEFT, -1., sz, Color.WHITE)
	Ui.text(_digits, Vector2(start+w+17.,273.), unit, 50, accent, Ui.body_m)

func _main() -> void:
	_director(data.get("bank",0.), rad_to_deg(data.get("pitch",0.)))

func _draw_digits() -> void:
	var speed: float = data.get("speed",0.)
	var thrust: float = data.get("throttle",0.)
	_readout(338., "VELOCITY", str(roundi(speed)), "m/s", SKY)
	_readout(1286., "THRUST", str(roundi(thrust*100.)), "%", PEACH)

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

func _draw_nav_text() -> void:
	var outbound: bool = data.get("outbound", false)
	var accent := Color("bdbeff") if outbound else SKY
	var bearing: float = data.get("bearing",0.)
	var dist: float = data.get("dist",0.)
	var charge: float = data.get("jump_charge",0.)
	var label: String = data.get("destination", "CRUISE" if outbound else "BAY 03")
	var number := str(roundi(charge*100.)) if outbound else ("%.1f" % (dist*.001) if dist >= 1000. else str(roundi(dist)))
	var units := "%" if outbound else ("km" if dist >= 1000. else "m")
	Ui.text(_nav_text, Vector2(378.,93.), label, 41, accent, Ui.head_wide, HORIZONTAL_ALIGNMENT_RIGHT, 252.)
	var offset := Ui.tw(units,44,Ui.body_m)
	Ui.text(_nav_text, Vector2(287.,206.), number, 94, Color.WHITE, Ui.body_m, HORIZONTAL_ALIGNMENT_RIGHT, 326.-offset)
	Ui.text(_nav_text, Vector2(630.-offset,205.), units, 44, accent, Ui.body_m)
	Ui.hgrad(_nav_text, Rect2(356.,247.,274.,2.), Color(accent,0.), Color(accent,.75))
	if data.has("vector_error"):
		var error: float = data.vector_error
		Ui.text(_nav_text, Vector2(332.,323.), "OFF AXIS", 29, FROST, Ui.head_wide, HORIZONTAL_ALIGNMENT_RIGHT, 149.)
		Ui.text(_nav_text, Vector2(481.,326.), "%.1f\u00b0" % error, 40, SKY if error<=4.5 else PEACH, Ui.mono, HORIZONTAL_ALIGNMENT_RIGHT, 149.)
	else:
		Ui.text(_nav_text, Vector2(332.,323.), "HDG", 31, FROST, Ui.head_wide, HORIZONTAL_ALIGNMENT_RIGHT, 163.)
		Ui.text(_nav_text, Vector2(496.,326.), "%03d°" % posmod(roundi(bearing),360), 49, FROST, Ui.mono, HORIZONTAL_ALIGNMENT_RIGHT, 134.)
	_raster(.027,_nav_text)

func _graph() -> void:
	var health: float = data.get("hull",1.)
	var service: float = data.get("repair",0.)
	var sweep: float = data.get("wing_fold",0.)
	var ink := SKY if health >= 1. else PEACH
	var value := str(roundi(health*100.))
	var status := "WINGS FOLDED" if sweep > .98 else "DRIVE ONLINE"
	if health < 1.: status = "IDLE + R" if service <= 0. else "REPAIR  %d%%" % roundi(service*100.)
	Ui.text(self, Vector2(68.,93.), "HULL", 41, ink, Ui.head_wide)
	Ui.text(self, Vector2(63.,206.), value, 94, Color.WHITE, Ui.body_m)
	Ui.text(self, Vector2(78.+Ui.tw(value,94,Ui.body_m),205.), "%", 44, ink, Ui.body_m)
	Ui.hgrad(self, Rect2(68.,247.,253.,2.), Color(ink,.75), Color(ink,0.))
	Ui.text(self, Vector2(68.,322.), status, 33, FROST if health>=1. else ink, Ui.head_wide)
	_raster(.027)
