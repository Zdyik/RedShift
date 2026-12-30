extends Control
## Fleet selection. Both entry points inspect the same live rig the player
## will fly. Only the model changes during preview. ESC restores its loadout.
const Fleet = preload("res://scripts/ship_roster.gd")
const DIM := Color("bac9db")
# Keep controls outside the zero-based berth IDs.
const ASSIGN := 100
const BACK := 101
const PREVIEW := 102
var screen := "fleet"
var game
var ship: Vessel
var eye := Camera3D.new()
var previous: Camera3D
var hud_visible := true
var hidden_layers: Array[CanvasLayer] = []
var berthed := false
var current := 0
var cursor := 0.
var focus := -1
var images: Array[Texture2D] = []
var heading := 2.17
var pitch := .449
var dragging := false
var elapsed := 0.
var k: float:
	get: return minf(size.x/1720.,size.y/1080.)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	berthed = game.chapter != null
	ship = game.chapter.vessel if berthed else game.title_scene.ship
	current = game.ship_index
	cursor = current
	previous = get_viewport().get_camera_3d()
	hud_visible = game.hud.visible
	game.hud.hide()
	if berthed:
		for layer: CanvasLayer in game.chapter.find_children("*","CanvasLayer",true,false):
			if layer.visible and layer.get_viewport()==get_viewport():
				hidden_layers.append(layer)
				layer.hide()
	for spec: Dictionary in Fleet.SHIPS:
		images.append(load("res://assets/fleet/%s.png" % spec.name.to_lower()))
	eye.near = 1.
	eye.far = previous.far
	eye.cull_mask = Vessel.OUTSIDE_MASK
	if not berthed:
		eye.environment = previous.environment
		var bounce := DirectionalLight3D.new()
		bounce.basis = Basis.looking_at(Vector3(.87,-.31,.54),Vector3.UP)
		bounce.light_color = Color("a0cdff")
		bounce.light_energy = .52
		bounce.light_specular = .35
		add_child(bounce)
	add_child(eye)
	_camera()
	eye.make_current()

func _camera() -> void:
	var aim := Vector3(0,14. if ship.aperture and not berthed else 5.,-3.)
	if ship.fixed_hull: aim.y = 11. if not berthed else 9.
	var angle := heading + (.035 if berthed else .12)*sin(elapsed*.29)
	var distance := 161. if berthed else 199.
	if current==2:
		var extension := smoothstep(.18,.74,ship.bow.stroke)
		distance += 29.*extension
		aim.z -= 10.*extension
		aim.y -= 2.*extension
	var offset := Vector3(-sin(angle)*cos(pitch),sin(pitch),cos(angle)*cos(pitch))*distance
	eye.global_position = ship.to_global(aim+offset)
	eye.look_at(ship.to_global(aim),ship.global_basis.y)
	var aspect := size.x/maxf(1.,size.y)
	eye.fov = rad_to_deg(2.*atan(maxf(.326,.579/aspect) * (1.18 if berthed else 1.)))
	eye.rotate_object_local(Vector3.UP,atan(tan(deg_to_rad(eye.fov)*.5)*aspect*.268))
	eye.rotate_object_local(Vector3.RIGHT,-.061)

func _process(delta: float) -> void:
	if not visible: return
	if not dragging: elapsed += delta
	cursor = lerpf(cursor,float(current),1.-exp(-16.*delta))
	_camera()
	queue_redraw()

func _preview(index: int) -> void:
	var to := wrapi(index,0,Fleet.SHIPS.size())
	if to == current: return
	current = to
	ship.fit_ship(to)
	game.sfx.play("blip",-11.)

func _profile() -> void:
	if not berthed and not ship.fixed_hull:
		ship.set_mode("combat" if ship.sweep_goal >= 0. else "flight")

func _finish(accept: bool) -> void:
	hide()
	set_process_input(false)
	if accept:
		if berthed and current != game.ship_index and ship.cabin:
			ship.cabin.place_after_exchange(game.chapter.pl)
		game.ship_index = current
		if game.test_mode == "": game._save_settings()
	else:
		ship.fit_ship(game.ship_index)
	if not berthed: ship.set_mode("flight",true)
	previous.make_current()
	game.hud.visible = hud_visible
	for layer in hidden_layers: layer.show()
	if berthed and accept and game.chapter.shore and game.chapter.shore.explore:
		game.chapter.shore.explore.boarding_point.title = ship.spec.name
	game.sfx.play("select",-5.)
	if not berthed: game.show_title()
	elif accept: game._resume()
	else: game._pause_menu()

func _tab(i: float) -> Rect2:
	var step := (size.x-192.*k)/Fleet.SHIPS.size()
	return Rect2(96.*k+i*step,size.y-243.*k,step,137.*k)

func _action(i: int) -> Rect2:
	if i == ASSIGN: return Rect2(size.x-385.*k,size.y-92.*k,289.*k,61.*k)
	if i == BACK: return Rect2(96.*k,size.y-92.*k,192.*k,61.*k)
	return Rect2(330.*k,size.y-92.*k,398.*k,61.*k)

func _hover(p: Vector2) -> int:
	for i in Fleet.SHIPS.size():
		if _tab(i).has_point(p): return i
	for i in range(ASSIGN,PREVIEW if berthed or ship.fixed_hull else PREVIEW+1):
		if _action(i).has_point(p): return i
	return -1

func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		var code: Key = e.keycode if e.keycode else e.physical_keycode
		match code:
			KEY_LEFT, KEY_A, KEY_UP: _preview(current-1)
			KEY_RIGHT, KEY_D, KEY_DOWN: _preview(current+1)
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7: _preview(code-KEY_1)
			KEY_T: _profile()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _finish(true)
			KEY_ESCAPE: _finish(false)
	elif e is InputEventMouseMotion:
		focus = _hover(e.position)
		if dragging:
			heading += e.relative.x*.005/k
			pitch = clampf(pitch+e.relative.y*.004/k,.1 if berthed else -.32,.60 if berthed else 1.28)
			if berthed: heading = clampf(heading,.74,2.46)
	elif e is InputEventMouseButton:
		if not e.pressed: dragging = false
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _preview(current+1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: _preview(current-1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			focus = _hover(e.position)
			match focus:
				-1: dragging = true
				ASSIGN: _finish(true)
				BACK: _finish(false)
				PREVIEW: _profile()
				_: _preview(focus)
	get_viewport().set_input_as_handled()

func _type(p: Vector2, label: String, pt: float, ink: Color, font: Font) -> void:
	Ui.text(self,p.round(),label,pt*k,ink,font)

func _draw() -> void:
	var spec: Dictionary = Fleet.SHIPS[current]
	var accent := Color(spec.accent)
	var left := 96.*k
	var top := (size.y-263.*k)*.5
	var fade := Color("05091200")
	Ui.hgrad(self,Rect2(0,0,size.x*.56,size.y),Color("020610f6"),fade)
	Ui.vgrad(self,Rect2(0,0,size.x,158.*k),Color("050916a3"),fade)
	Ui.vgrad(self,Rect2(0,size.y-445.*k,size.x,327.*k),fade,Color("040913f9"))
	draw_rect(Rect2(0,size.y-118.*k,size.x,118.*k),Color("040913f9"))
	_type(Vector2(left,79.*k),"FLEET    /    "+("BAY 03" if berthed else "CHAPTER  01"),23,Ui.TXT,Ui.head_wide)
	_type(Vector2(size.x-211.*k,79.*k),"%02d / %02d"%[current+1,Fleet.SHIPS.size()],21,DIM,Ui.mono)
	var p := Vector2(left,top-134.*k)
	_type(p,spec.role.to_upper(),25,accent,Ui.head_wide)
	var name_text: String = spec.name.to_upper()
	_type(p+Vector2(0,96)*k,name_text,99,Color.WHITE,Ui.cond)
	_type(p+Vector2(Ui.tw(name_text,99*k,Ui.cond)+18*k,96*k),spec.number,96,accent,Ui.cond)
	_type(p+Vector2(0,148)*k,spec.tag,22,Ui.TXT,Ui.body)
	for i in 3:
		var row := p+Vector2(0,225+i*52)*k
		_type(row,["CRUISE","ROLL" if ship.fixed_hull else "COMBAT ROLL","YAW"][i],20,DIM,Ui.head_wide)
		var n: int = [spec.speed.x,spec.rates.z if ship.fixed_hull else spec.attack.z,spec.rates.y][i]
		_type(row+Vector2(246,1)*k,"%3d"%n,29,Color.WHITE,Ui.mono)
		_type(row+Vector2(312,0)*k,"M/S" if i==0 else "°/S",20,DIM,Ui.head)
		var rule := row+Vector2(0,15)*k
		draw_line(rule,rule+Vector2(360,0)*k,Color("9db4d350"),1.)
	for i in Fleet.SHIPS.size():
		var r := _tab(i)
		var hi := i == current or focus == i
		var mid := r.get_center()
		var w := minf(162.*k,r.size.x*.81)
		var frame := Rect2(mid.x-w*.5,r.position.y+4.*k,w,w*.466)
		draw_texture_rect(images[i],frame,false,Color.WHITE if hi else Color(.72,.79,.86,.89))
		var origin := Vector2(r.position.x,r.end.y-33.*k)
		Ui.text(self,origin,Fleet.title(i),23*k,Color.WHITE if hi else DIM,Ui.head,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,0.)
		if i == game.ship_index:
			Ui.text(self,origin+Vector2(0,22)*k,"ASSIGNED",15*k,Ui.OK,Ui.head_wide,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,0.)
	var bar := _tab(cursor)
	draw_line(_tab(0).end-Vector2(_tab(0).size.x,0),_tab(Fleet.SHIPS.size()-1).end,Color("8094a65d"),1.)
	draw_line(bar.end-Vector2(bar.size.x,0),bar.end,accent,3.*k)
	_type(_action(BACK).position+Vector2(0,38)*k,"ESC    BACK",21,Color.WHITE if focus==BACK else DIM,Ui.head_wide)
	if not berthed and not ship.fixed_hull:
		_type(_action(PREVIEW).position+Vector2(0,38)*k,"T    PREVIEW "+("CRUISE" if ship.sweep_goal<0 else "COMBAT"),21,Color.WHITE if focus==PREVIEW else DIM,Ui.head_wide)
	_type(Vector2(size.x*.50,size.y-54.*k),"1–7    SELECT       DRAG    ORBIT",19,DIM,Ui.head)
	draw_rect(_action(ASSIGN),Color.WHITE if focus==ASSIGN else accent)
	Ui.text(self,_action(ASSIGN).position+Vector2(0,38)*k,"ENTER    ASSIGN SHIP",22*k,Ui.BG,Ui.head_wide,HORIZONTAL_ALIGNMENT_CENTER,_action(ASSIGN).size.x,0.)
