extends Control
## Shared by the relay, the main menu and each planet map.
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
const Visit = preload("res://scripts/surface_visit.gd")
const HOME := "res://scenes/main.tscn"
const LANDSCAPE := ["Glass towers and elevated streets", "River ports and forest paths", "Coastal railways and old stone bridges"]
const CONFIRM := Rect2(704,465,256,54)
const CANCEL := Rect2(32,465,136,54)
const RETURN := Rect2(192,465,300,54)
const FRAME := Vector2(992,552)
signal cancelled
var director: Node
var current := -1
var selected := 0
var departing := false
var returning := false
var error := false
var visit: Node
var previews: Array[Texture2D] = []
var hover := Vector2(-1,-1)
var globes: Array[ColorRect] = []
var phase := 0.0
var loader: DestinationLoad
var _previous_3d_disabled := false

func _ready() -> void:
	name = "PlanetRoutes"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var scene := get_tree().current_scene
	if scene and not director:
		current = SCENES.find(scene.scene_file_path)
		if scene.scene_file_path == "res://worlds/jing/jinglan_photo.tscn": current = 1
	if current < 0 and not director:
		queue_free()
		return
	visit = get_tree().root.get_node_or_null(Visit.SLOT)
	if current >= 0: selected = current
	for world in WORLDS:
		var path: String = "res://assets/ui/travel/transit_" + world.to_lower() + (".jpg" if world == "VESPER" else ".png")
		previews.append(load(path) if ResourceLoader.exists(path) else null)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in SCENES.size():
		var globe := ColorRect.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/travel_globe.gdshader")
		mat.set_shader_parameter("destination",i)
		globe.material = mat
		globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(globe)
		globes.append(globe)
	resized.connect(_layout)
	_layout()
	set_process(false)

func _layout() -> void:
	var frame := _frame()
	for i in globes.size():
		globes[i].position = frame * (_row(i).position+Vector2(47,7))
		globes[i].size = Vector2.ONE * (84.*frame.x.x)
	queue_redraw()

func _process(delta: float) -> void:
	phase = fposmod(phase+delta*.7,1.)
	queue_redraw()

func _row(i: int) -> Rect2:
	return Rect2(32,113+i*109,376,98)

func _cancel() -> void:
	cancelled.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if departing: return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode if event.keycode else event.physical_keycode
		match key:
			KEY_ESCAPE,KEY_P,KEY_M: _cancel()
			KEY_UP,KEY_W: selected = posmod(selected-1,SCENES.size())
			KEY_DOWN,KEY_S: selected = (selected+1)%SCENES.size()
			KEY_1,KEY_2,KEY_3: selected = key-KEY_1
			KEY_ENTER,KEY_KP_ENTER: _travel()
			KEY_R: if current >= 0: _travel(true)
		queue_redraw()
	elif event is InputEventMouseMotion:
		hover = _frame().affine_inverse()*event.position
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT: _cancel()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var pos: Vector2 = _frame().affine_inverse()*event.position
			for i in SCENES.size():
				if _row(i).has_point(pos): selected = i
			if CANCEL.has_point(pos): _cancel()
			if CONFIRM.has_point(pos): _travel()
			if current >= 0 and RETURN.has_point(pos): _travel(true)
			queue_redraw()

# A loader may outlive the menu. Attaching it beside the current scene
# lets Godot keep dispatching deferred resource work if the menu closes.
# Never block the main thread waiting on an active resource reader.
class DestinationLoad extends Node:
	signal finished(scene: PackedScene)
	var worker := Thread.new()
	var watch_close := false
	var closing := false

	static func _read(path: String) -> PackedScene:
		return load(path) as PackedScene

	func start(path: String) -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var tree := get_tree()
		watch_close = tree.auto_accept_quit
		if watch_close:
			tree.auto_accept_quit = false
			tree.root.close_requested.connect(_close)
		if worker.start(_read.bind(path)) != OK:
			_finish(_read(path))

	func _close() -> void:
		closing = true

	func _process(_delta: float) -> void:
		if worker.is_alive(): return
		_finish(worker.wait_to_finish() as PackedScene)

	func _finish(scene: PackedScene) -> void:
		set_process(false)
		var tree := get_tree()
		if watch_close:
			tree.root.close_requested.disconnect(_close)
			tree.auto_accept_quit = true
		queue_free()
		if closing: tree.quit()
		else: finished.emit(scene)

func _exit_tree() -> void:
	if is_instance_valid(loader):
		loader.finished.disconnect(_arrive)
		loader = null
		get_tree().root.disable_3d = _previous_3d_disabled

func _travel(back := false) -> void:
	if departing or (not back and selected == current): return
	departing = true
	set_process(true)
	returning = back
	error = false
	queue_redraw()
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame
	if back and visit:
		visit.resume_chapter()
		return
	var path: String = HOME if back else SCENES[selected]
	# A paused station still renders its geometry, shadows and reflections.
	# Leave the animated boarding screen running on its own while the loader
	# uploads textures. Restore the viewport even if a resource cannot load.
	var viewport := tree.root
	_previous_3d_disabled = viewport.disable_3d
	viewport.disable_3d = true
	loader = DestinationLoad.new()
	tree.root.add_child(loader)
	loader.finished.connect(_arrive)
	loader.start(path)

func _arrive(landing: PackedScene) -> void:
	loader = null
	var tree := get_tree()
	tree.root.disable_3d = _previous_3d_disabled
	if landing and director and director.chapter:
		var session := Visit.new()
		session.name = Visit.SLOT
		tree.root.add_child(session)
		if session.depart(director, landing) == OK:
			director.planet_panel = null
			queue_free()
			return
	elif landing and tree.change_scene_to_packed(landing) == OK:
		return
	departing = false
	set_process(false)
	error = true
	queue_redraw()

func _frame() -> Transform2D:
	var scale_factor := minf(1.45,minf(size.x/(FRAME.x+72.),size.y/(FRAME.y+72.)))
	return Transform2D(0.,Vector2.ONE*scale_factor,0.,(size-FRAME*scale_factor)*.5)

func _type(x: float,y: float,line: String,px: int,color: Color,font: Font = MONO) -> void:
	draw_string(font,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _button(r: Rect2,label: String,ink: Color,fill: Color) -> void:
	draw_rect(r,fill.lightened(.13) if r.has_point(hover) else fill)
	var extent := MONO.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16)
	_type(r.get_center().x-extent.x*.5,r.position.y+33,label,16,ink)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("020912") if departing else Color("020912dc"))
	draw_set_transform_matrix(_frame())
	draw_rect(Rect2(Vector2.ZERO,FRAME),PANEL)
	var accent: Color = COLORS[selected]
	draw_rect(Rect2(0,0,FRAME.x,3),accent)
	_type(32,54,"PLANET TRAVEL",36,PAPER,FACE)
	var origin: String = WORLDS[current] if current >= 0 else ("CHAPTER 01" if director.chapter else "FREE EXPLORATION")
	var tag := "FROM    /    " + origin if current >= 0 else origin
	_type(960-MONO.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x,48,tag,15,accent)
	var parked: bool = visit != null or (director != null and director.chapter != null)
	var hint := "Your chapter stays paused. On the surface press P, then R to return." if parked else "Choose a landing site. On the surface press P for return flights."
	_type(33,85,"Transfer failed. Select a destination to retry." if error else hint,15,Color("ff9b7b") if error else DIM)
	for i in SCENES.size():
		var row := _row(i)
		var color: Color = COLORS[i]
		var y := row.position.y
		draw_rect(row,Color(color,.14 if selected==i else (.085 if row.has_point(hover) else .035)))
		if selected == i:
			draw_rect(row,color,false,1.2)
			draw_rect(Rect2(row.position,Vector2(4,row.size.y)),color)
		_type(50,y+54,"[%d]"%(i+1),15,color)
		_type(170,y+43,WORLDS[i],25,PAPER,FACE)
		_type(170,y+68,PORTS[i],14,DIM)
		if current == i: _type(342,y+39,"HERE",13,color)
	var preview := Rect2(432,113,528,297)
	if previews[selected]: draw_texture_rect(previews[selected],preview,false)
	draw_rect(preview,Color(accent,.35),false,1.)
	_type(433,436,LANDSCAPE[selected],15,accent)
	if departing:
		for i in 15:
			var intensity := .2+.8*pow(maxf(.0,cos(phase*TAU-i*.42)),3.)
			draw_rect(Rect2(705+i*17,490,13,3),Color(accent,intensity))
		_type(32,500,("RETURNING TO CHAPTER" if visit else "RETURNING TO TITLE") if returning else "DEPARTING FOR   /   "+WORLDS[selected],18,accent)
		return
	_button(CANCEL,"[ESC] BACK",DIM,Color("182e3d"))
	if current >= 0:
		_button(RETURN,"[R] RETURN TO CHAPTER" if visit else "[R] RETURN TO TITLE",PAPER,Color("203c4d"))
	var enabled := current != selected
	_button(CONFIRM,"[ENTER] TRAVEL" if enabled else "CURRENT PLANET",PANEL if enabled else DIM,accent if enabled else Color("243745"))
