extends Control
## Invoked from an open planet map. The local map keeps its player paused
## and its cursor visible until this overlay is dismissed or the scene exits.
const SCENES := ["res://scenes/vesper.tscn", "res://worlds/jing/jinglan.tscn",
	"res://worlds/brumere/brumere.tscn"]
const WORLDS := ["VESPER", "JINGLAN", "BRUMERE"]
const PORTS := ["Nacre   /   Glass Market", "Jiangjing   /   South Gate", "Belford   /   Clock Tower"]
const COLORS := [Color("72eaf6"),Color("8fe6b7"),Color("ffbf7c")]
const FACE = preload("res://assets/fonts/barlowc_600.woff2")
const MONO = preload("res://assets/fonts/mono_500.woff2")
const PAPER := Color("eef8fc")
const DIM := Color("a4bac7")
const PANEL := Color("0b1b27")
const CONFIRM := Rect2(438,408,206,46)
const CANCEL := Rect2(35,408,168,46)
var current := -1
var selected := -1
var departing := false
var error := false

func _ready() -> void:
	name = "PlanetRoutes"
	var scene := get_tree().current_scene
	if scene:
		current = SCENES.find(scene.scene_file_path)
		if scene.scene_file_path == "res://worlds/jing/jinglan_photo.tscn": current = 1
	if current < 0:
		queue_free()
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	selected = current

func _row(i: int) -> Rect2:
	return Rect2(36,117+i*86,608,78)

func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if departing: return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode if event.keycode else event.physical_keycode
		match key:
			KEY_ESCAPE,KEY_P,KEY_M: queue_free()
			KEY_UP,KEY_W: selected = posmod(selected-1,SCENES.size())
			KEY_DOWN,KEY_S: selected = (selected+1)%SCENES.size()
			KEY_1,KEY_2,KEY_3: selected = key-KEY_1
			KEY_ENTER,KEY_KP_ENTER: _travel()
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			queue_free()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var pos: Vector2 = _frame().affine_inverse()*event.position
			for i in SCENES.size():
				if _row(i).has_point(pos): selected = i
			if CANCEL.has_point(pos): queue_free()
			if CONFIRM.has_point(pos): _travel()
			queue_redraw()

func _travel() -> void:
	if selected < 0 or current == selected or departing: return
	departing = true
	error = false
	queue_redraw()
	# Present the departure notice before Godot opens the other planet.
	await get_tree().process_frame
	await get_tree().process_frame
	if get_tree().change_scene_to_file(SCENES[selected]) != OK:
		departing = false
		error = true
		queue_redraw()

func _frame() -> Transform2D:
	var scale_factor := minf(1.15,minf(size.x/720.,size.y/530.))
	return Transform2D(0.,Vector2.ONE*scale_factor,0.,(size-Vector2(680,490)*scale_factor)*.5)

func _type(x: float,y: float,line: String,px: int,color: Color,font: Font = MONO) -> void:
	draw_string(font,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	if current < 0: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("020912dc"))
	draw_set_transform_matrix(_frame())
	draw_rect(Rect2(0,0,680,490),PANEL)
	draw_rect(Rect2(0,0,680,3),COLORS[current])
	_type(36,54,"INTERPLANETARY TRAVEL",34,PAPER,FACE)
	_type(36,87,"Choose a planet to land at its starting point.",15,DIM)
	for i in SCENES.size():
		var row := _row(i)
		var color: Color = COLORS[i]
		var y := row.position.y
		draw_rect(row,Color(color,.13 if selected == i else .035))
		if selected == i: draw_rect(row,color,false,1.4)
		_type(53,y+45,"0%d"%(i+1),15,color)
		var p := row.position + Vector2(84,39)
		draw_circle(p,20.,color,true,-1.,true)
		draw_circle(p+Vector2(6,-4),17.,PANEL,true,-1.,true)
		draw_arc(p,20.,0.,TAU,40,color,1.,true)
		_type(155,y+34,WORLDS[i],26,PAPER,FACE)
		_type(155,y+57,PORTS[i],14,DIM)
		if current == i: _type(516,y+45,"YOU ARE HERE",14,color)
		elif selected == i: _type(516,y+45,"DESTINATION",14,color)
	if departing:
		_type(36,438,"DEPARTING FOR   /   "+WORLDS[selected],18,COLORS[selected])
		return
	_type(36,437,"[ESC]  BACK",15,DIM)
	if error: _type(204,437,"Transfer failed",15,Color("ff9b7b"))
	var enabled := current != selected
	draw_rect(CONFIRM,COLORS[selected] if enabled else Color("243745"))
	_type(463,437,"[ENTER]  TRAVEL",16,PANEL if enabled else DIM)
