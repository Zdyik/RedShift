extends Control
## The city index and the streamed world use the same address space.
signal map_changed(open: bool)
const Plan = preload("res://scripts/vesper/plan.gd")
const TEXT = preload("res://assets/fonts/barlowc_600.woff2")
const MONO = preload("res://assets/fonts/mono_500.woff2")
const BLUE := Color("71edf6")
const SOFT := Color("b3c6d2")
const BLACK := Color("07121b")
const PLACE := ["The Orrery", "Furnace Nine", "North Spire", "Pulse Pavilion", "Cloud Grove", "Sun Gate"]
var open := false
var hide_hud := false
var aerial := false
var indoor := false
var level := 0.
var selected := 0
var waypoint := -1
var interchange:=false
var last_marker_update := Vector2.ZERO
var district := 0
var heading := 0
var here := Vector2.ZERO
var map: ImageTexture
var hint_time := 0.
var zoom := 1.
var corner := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	map = _chart()

func _chart() -> ImageTexture:
	const RES := Plan.LIMIT * 2
	var img := Image.create(RES,RES,false,Image.FORMAT_RGB8)
	for x in RES:
		for y in RES:
			var c := Vector2i(x-Plan.LIMIT,y-Plan.LIMIT)
			var id := Plan.district(c)
			var shade := .23 if (x%8 == 0 or y%8 == 0) else .34
			img.set_pixel(x,y,BLACK.lerp(Plan.INK[id],shade))
	return ImageTexture.create_from_image(img)

func locate(pos: Vector3, cell: Vector2i, yaw: float, dt: float) -> void:
	here = Vector2(pos.x,pos.z)
	var id := Plan.district(cell)
	var bearing := posmod(roundi(-yaw),360)
	var previous := hint_time
	hint_time += dt
	if waypoint >= 0 and here.distance_squared_to(last_marker_update) >= .0625:
		last_marker_update = here
		queue_redraw()
	if district != id or bearing != heading or (previous < 12. and hint_time >= 12.):
		queue_redraw()
	district = id
	heading = bearing

func show_map(value: bool) -> void:
	open = value
	if open:
		selected = waypoint if waypoint >= 0 else district
	hide_hud = false
	hint_time = 0.
	map_changed.emit(open)
	queue_redraw()

func _section(i: int) -> Rect2:
	return Rect2(711.,163.+70.*i,380.,62.)

func _target()->Vector2:
	if interchange:return Vector2(Plan.STOPS[waypoint]+Vector2i.ONE)*Plan.BLOCK+Vector2(22.,21.)
	return Plan.landmark(waypoint)

func _pin(i: int) -> Vector2:
	return Vector2(369.,375.) + Plan.landmark(i) * (260./Plan.HALF)

func _mark(i: int) -> void:
	waypoint = -1 if not interchange and waypoint == i else i
	interchange=false
	if open: show_map(false)
	else: queue_redraw()

func handle(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_7:
				if indoor:return false
				var id:=selected if open else district
				interchange=not (interchange and waypoint==id)
				waypoint=id if interchange else -1
				if open:show_map(false)
				else:queue_redraw()
				return true
			KEY_P:
				if not open: show_map(true)
				add_child(preload("res://scripts/planet_routes.gd").new())
				return true
			KEY_M, KEY_N, KEY_ESCAPE:
				show_map(not open)
				return true
			KEY_H:
				if not open:
					hide_hud = not hide_hud
					queue_redraw()
		if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_6:
			selected = event.physical_keycode - KEY_1
			if not open: _mark(selected)
			queue_redraw()
			return true
		if open:
			match event.physical_keycode:
				KEY_UP, KEY_W: selected = posmod(selected-1,6)
				KEY_DOWN, KEY_S: selected = (selected+1)%6
				KEY_ENTER, KEY_KP_ENTER:
					_mark(selected)
					return true
			queue_redraw()
	if open and (event is InputEventMouseMotion or event is InputEventMouseButton):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			show_map(false)
			return true
		var cursor: Vector2 = (event.position-corner)/zoom
		var pressed: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		for i in 6:
			if _section(i).has_point(cursor) or cursor.distance_to(_pin(i)) < 24.:
				if selected != i:
					selected = i
					queue_redraw()
				if pressed: _mark(i)
				return true
		if pressed and Rect2(710,599,385,58).has_point(cursor): show_map(false)
	return open

func _label(x: float, y: float, text: String, pixels: int, ink: Color, font: Font = MONO) -> void:
	draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,ink)

func _distance(meters: float) -> String:
	return "%.2f km" % (meters*.001) if meters >= 1000. else "%d m" % roundi(meters)

func _compass() -> void:
	var to := _target()-here
	var tint: Color = Plan.INK[waypoint]
	var p := Vector2(60.,130.)
	draw_rect(Rect2(28,99,256,62), Color(.01,.04,.07,.84))
	draw_rect(Rect2(28,99,3,62),tint)
	draw_arc(p,18.,0,TAU,40,Color(tint,.55),1.5,true)
	if to.length() <= 25.:
		draw_circle(p,6.,tint,true,-1.,true)
	else:
		var f := to.normalized().rotated(-deg_to_rad(float(heading)))
		var side := f.orthogonal()*8.
		draw_colored_polygon([p+f*13.,p-f*8.+side,p-f*4.,p-f*8.-side],tint)
	_label(91,125,"INTERCHANGE" if interchange else PLACE[waypoint].to_upper(),20,Color.WHITE,TEXT)
	var reached:="AT INTERCHANGE" if interchange else "AT PLAZA"
	_label(91,147,reached if to.length() <= 25. else "0%d   /   %s" % [waypoint+1,_distance(to.length())],14,tint)

func _draw() -> void:
	if hide_hud: return
	var tint: Color = Plan.INK[district]
	if level >= 1. and not open:
		draw_rect(Rect2(28,28,256,65), Color(.01,.04,.07,.79))
		draw_rect(Rect2(28,28,3,65),tint)
		_label(45,50,"VESPER   /   NACRE",13,tint)
		_label(45,81,Plan.NAMES[district].to_upper(),25,Color.WHITE,TEXT)
		_label(229,80,"%03d°"%heading,14,SOFT)
		if waypoint >= 0: _compass()
		if hint_time < 12. or aerial:
			var x := size.x - 421.
			draw_rect(Rect2(x,size.y-64.,393.,36.), Color(.01,.04,.07,.77))
			var hint := "[7] INTERCHANGE  [TAB] DOORS  [M] MAP  [P] TRAVEL"
			if indoor: hint = "[TAB] FLOOR PLAN   [F] LIFT   [V] VIEW   [H] HUD"
			if aerial: hint = "[B] STREET    WHEEL  ALTITUDE    [H] HIDE HUD"
			_label(x+14.,size.y-41.,hint,13,SOFT)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color(.012,.027,.048,.954 if open else 1.))
	zoom = minf(size.x/1200.,size.y/750.)
	corner = (size-Vector2(1200,750)*zoom)*.5
	draw_set_transform(corner,0,Vector2.ONE*zoom)
	if level < 1.:
		_label(114,293,"VESPER   /   SURFACE TRANSFER",17,tint)
		_label(110,405,"NACRE",124,Color.WHITE,TEXT)
		_label(115,454,Plan.NAMES[district].to_upper(),24,SOFT,TEXT)
		draw_rect(Rect2(116.,503.,966.,3.),Color("263948"))
		draw_rect(Rect2(116.,503.,966.*level,3.),tint)
		_label(1035,487,"%3d%%"%int(100.*level),16,SOFT)
		return
	_label(109,89,"NACRE   /   VESPER",34,Color.WHITE,TEXT)
	_label(498,87,"73.728 KM",17,SOFT)
	draw_texture_rect(map,Rect2(109.,115.,520.,520.),false)
	var pin := Vector2(369.,375.)+here*(260./Plan.HALF)
	if waypoint >= 0:
		draw_dashed_line(pin,Vector2(369.,375.)+_target()*(260./Plan.HALF),Plan.INK[waypoint],2.,6.)
	for i in 6:
		var p := _pin(i)
		draw_circle(p,17.,Plan.INK[i] if waypoint == i else BLACK)
		draw_arc(p,17.,0,TAU,48,Plan.INK[i],2.5,true)
		if selected == i: draw_arc(p,23.,0,TAU,48,Color.WHITE,1.5,true)
		_label(p.x-4.5,p.y+5.,str(i+1),15,BLACK if waypoint == i else Plan.INK[i])
	var arrow := Vector2.UP.rotated(deg_to_rad(float(heading)))
	draw_circle(pin,11.,BLACK,true,-1.,true)
	draw_colored_polygon([pin+arrow*11.,pin+arrow.rotated(2.3)*9.,pin+arrow.rotated(-2.3)*9.],Color.WHITE)
	_label(109,672,"YOU   /   E %+.2f   N %+.2f KM" % [here.x*.001,-here.y*.001],16,SOFT)
	_label(712,90,"CITY LANDMARKS",35,Color.WHITE,TEXT)
	_label(971,87,"[P] FLIGHT",15,BLUE)
	_label(712,131,"[1-6] SELECT   /   [ENTER] MARK OR CLEAR",15,SOFT)
	for i in 6:
		var rect := _section(i)
		var y := rect.position.y
		var col: Color = Plan.INK[i]
		var distance := here.distance_to(Plan.landmark(i))
		draw_rect(rect,Color(col,.18 if i == selected else .04))
		draw_rect(Rect2(711.,y,3.,62.),col)
		if i == waypoint: draw_circle(Vector2(740.,y+31.),18.,col,true,-1.,true)
		_label(730.,y+37.,"0%d"%(i+1),16,BLACK if i == waypoint else col)
		_label(773.,y+28.,Plan.NAMES[i].to_upper(),23,Color.WHITE,TEXT)
		_label(773.,y+49.,PLACE[i],14,SOFT)
		_label(995.,y+37.,_distance(distance),15,col)
	_label(712,632,"[M] CLOSE MAP",15,BLUE)
	_label(712,660,"[7] MARK DISTRICT INTERCHANGE",15,BLUE)
	_label(888,632,"STRAIGHT-LINE DISTANCE",14,SOFT)
	_label(109,712,"WASD  Move    SHIFT  Sprint    CTRL  Walk    SPACE  Jump    TAB  Local map    F  Door / Lift    V  View    H  HUD",15,SOFT)
