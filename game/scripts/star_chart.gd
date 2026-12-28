extends Control
## The atlas keeps its own camera and runs while the underlying chapter is paused.
signal closed(stage: int, read_log: bool)
const Space = preload("res://scripts/atlas_space.gd")
const FIELD := Rect2(0,85,1185,709)
const PIN := Rect2(1207,661,330,48)
const INSPECT := Rect2(1207,710,330,48)
const NEXT := Rect2(1207,817,330,48)
const EXIT := Rect2(62,818,174,48)
const AMBER := Color("ffca7c")
const MIST := Color("c5d4e1")
const INK := Color("060b14")
const BODIES := [
	["High Council Relay","Orbital station","Docking berth","Bay 03","Operator","High Council"],
	["Nereid","Ocean world","Atmosphere","Nitrogen / oxygen","Surface","Open seas"],
	["Cinder","Rocky world","Atmosphere","Trace carbon dioxide","Surface","Basalt / iron oxide"],
	["Vesper","Ice giant","Atmosphere","Hydrogen / helium","Rings","Ice / silicate dust"]
]
const GUIDE := [
	["Select a planet","Click a world or press Tab to bring it into focus."],
	["Inspect the surface","Scroll up or press + to move closer. Drag to orbit the selected world."],
	["Set a waypoint","Press F to mark a planet. The marker leaves auto-cruise on its current heading."],
	["Map linked to suit","Press M during free movement to return to the map. Open the flight log to continue."]
]
var game: Node
var archive := false
var selected := 3
var progress := 0
var reading := false
var clk := 0.
var k := 1.
var origin := Vector2.ZERO
var space: Space
var viewport: SubViewport
var canvas: TextureRect
var ui: Control
var pointer := Vector2(-1,-1)
var held := 0
var pressed_at := Vector2.ZERO
var dragging := false
var hover := -1
var label_zones := [Rect2(),Rect2(),Rect2(),Rect2()]
var placed: Array[Rect2] = []
var focus_time := 1.
var route_time := 1.
var caps := FontVariation.new()
var tracked := FontVariation.new()
var title := FontVariation.new()
var locked_flash := 0.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X if game.quality>=2 else Viewport.MSAA_2X
	viewport.gui_disable_input = true
	add_child(viewport)
	space=Space.new()
	viewport.add_child(space)
	space.setup(game.quality)
	canvas=TextureRect.new()
	canvas.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	canvas.texture=viewport.get_texture()
	add_child(canvas)
	ui=Control.new()
	add_child(ui)
	ui.draw.connect(_paint)
	resized.connect(_layout)
	_layout()
	caps.base_font = Ui.body_m
	caps.spacing_glyph = 2
	tracked.base_font = Ui.mono
	tracked.spacing_glyph = 2
	title.base_font = Ui.body
	title.spacing_glyph = -2
	game.sfx.play("scan",-11.)

func _layout() -> void:
	k = maxf(.01,minf(size.x/1600.,size.y/900.))
	origin = (size-Vector2(1600,900)*k)*.5
	canvas.position = origin
	canvas.size = Vector2(1600,900)*k
	viewport.size = Vector2i(canvas.size.round()).max(Vector2i(16,9))
	queue_redraw()

func _process(delta:float) -> void:
	clk+=delta
	focus_time+=delta
	route_time+=delta
	locked_flash=maxf(0.,locked_flash-delta)
	if not reading:
		space.step(delta,selected)
		hover=_pick(pointer)
	ui.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("030811"))

func _pos(i:int) -> Vector2:
	return space.project(i)

func _pick(p:Vector2) -> int:
	if not FIELD.has_point(p): return -1
	var best := -1
	var depth := INF
	for i in 4:
		if not space.objects[i].visible: continue
		var r := space.radius(i)
		if p.distance_to(_pos(i))<r+12. or label_zones[i].has_point(p):
			var d := -space.eye.to_local(Space.POINTS[i]).z
			if d<depth:
				depth=d
				best=i
	return best

func _choose(i:int) -> void:
	selected=posmod(i,4)
	if selected>0: progress=maxi(progress,2 if space.zoom>1. else 1)
	focus_time=0.
	if space.zoom>1.: space.visit(1.38)
	game.sfx.play("select",-9.)

func _zoom(f:float) -> void:
	space.visit(space.zoom*f)
	if space.zoom<=1.: space.reset()
	if f>1. and selected>0: progress=maxi(progress,2)

func _pin() -> void:
	if archive and (progress<2 or (progress==2 and selected==0)):
		locked_flash=.65
		return
	if archive and progress==2:
		progress=3
		game.chart_unlocked=true
		game.chart_pin=selected
	else:
		game.chart_pin=selected if game.chart_pin!=selected else -1
	route_time=0.
	game.sfx.play("objective",-7.)

func _inspect() -> void:
	if space.zoom>1.:
		_choose(selected+1)
	else:
		_zoom(1.38)
		game.sfx.play("scan",-11.)

func _back() -> void:
	if not archive and space.zoom>1.:
		space.reset()
	else:
		_exit()

func _next() -> void:
	if reading or not archive:
		_exit()
	elif progress==3:
		reading=true
		held=0
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		game.sfx.play("blip",-5.)
	else:
		locked_flash=.65

func _exit() -> void:
	game.sfx.play("blip",-9.)
	closed.emit(progress,reading)

func _travel() -> void:
	if archive: return
	_exit()
	game.open_planets()

func handle(e:InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_P and not archive: _travel(); return
		if e.keycode==KEY_ESCAPE: _back(); return
		if e.keycode==KEY_M: _exit(); return
		if e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_L]:
			if e.keycode!=KEY_L or (archive and not reading): _next()
			return
		if reading: return
		match e.keycode:
			KEY_TAB,KEY_RIGHT: _choose(selected+1)
			KEY_LEFT: _choose(selected-1)
			KEY_EQUAL,KEY_PLUS,KEY_KP_ADD,KEY_UP: _zoom(1.38)
			KEY_MINUS,KEY_KP_SUBTRACT,KEY_DOWN: _zoom(.72)
			KEY_R: space.reset()
			KEY_F: _pin()
	elif e is InputEventMouseMotion:
		pointer=(e.position-origin)/k
		if held and not reading:
			if pointer.distance_to(pressed_at)>5.: dragging=true
			if not dragging: return
			var d:Vector2=e.relative/k
			if held==MOUSE_BUTTON_LEFT:
				space.yaw-=d.x*.005
				space.pitch=clampf(space.pitch+d.y*.004,-1.35,1.35)
			else:
				space.pan=(space.pan+d).clamp(Vector2(-290,-176),Vector2(290,176))
	elif e is InputEventMouseButton:
		pointer=(e.position-origin)/k
		if not e.pressed:
			if held==e.button_index:
				if not dragging and held==MOUSE_BUTTON_LEFT:
					var id := _pick(pointer)
					if id>=0: _choose(id)
				held=0
				dragging=false
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			if EXIT.has_point(pointer): _back(); return
			if NEXT.has_point(pointer):
				if archive: _next()
				else: _travel()
				return
			if not reading and PIN.has_point(pointer): _pin(); return
			if not reading and INSPECT.has_point(pointer): _inspect(); return
			if not reading and e.double_click and _pick(pointer)==selected and space.zoom<=1.:
				_inspect()
				return
		if reading or not FIELD.has_point(pointer): return
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: _zoom(1.32)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom(1./1.32)
			MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT:
				held=e.button_index
				pressed_at=pointer
				dragging=false

func _t(x:float,y:float,s:String,fs:float,col:Color,font:Font=null) -> void:
	Ui.text(ui,Vector2(x,y),s,fs,col,font)

func _paint() -> void:
	ui.draw_set_transform(origin,0.,Vector2.ONE*k)
	Ui.hgrad(ui,Rect2(970,0,380,900),Color(INK,0.),Color(INK,.78))
	Ui.hgrad(ui,Rect2(1350,0,250,900),Color(INK,.78),Color(INK,.9))
	Ui.vgrad(ui,Rect2(0,0,1600,128),Color(INK,.38),Color(INK,0.))
	Ui.vgrad(ui,Rect2(0,742,1600,158),Color(INK,0.),Color(INK,.95 if archive else .51))
	for j in 2:
		var p := Vector2(72+j*6,55+j*6)
		var w := 28.-j*12.
		ui.draw_colored_polygon(PackedVector2Array([p,p+Vector2(w,0),p+Vector2(w-4,4),p+Vector2(4,4)]),Ui.TXT)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(83,67),Vector2(89,67),Vector2(86,70)]),Ui.TXT)
	_t(115,69,"LOCAL SYSTEM",17,MIST,caps)
	if reading:
		_log()
		return
	var fade := 1.-smoothstep(.0,.48,space.detail)
	placed.clear()
	for i in 4: label_zones[i]=Rect2()
	if fade>.0:
		if game.chart_pin>=0: _route(game.chart_pin,fade)
		for j in 4:
			_label(posmod(j+selected,4),fade)
	_details()
	_action(EXIT,"Esc","Overview" if space.zoom>1. and not archive else "Return",MIST)
	if not archive: _action(NEXT,"P","Flight plan",AMBER)
	if archive: _guide()
	elif dragging or abs(space.yaw)>.01 or space.pan.length()>1.:
		_t(258,848,"R   Reset view",17,MIST,Ui.body_m)

func _details() -> void:
	var body:Array = BODIES[selected]
	var slide := exp(-focus_time*13.)
	var x := 1216.+roundf(slide*15.)
	Ui.diamond(ui,Vector2(x+5,171),6.5,AMBER,true)
	_t(x+22,176,body[1].to_upper(),16,AMBER,tracked)
	if selected==0:
		_t(x,243,"High Council",52,Ui.TXT,title)
		_t(x,294,"Relay",52,Ui.TXT,title)
	else:
		_t(x,260,body[0],68,Ui.TXT,title)
	for j in 2:
		var y := 321.+76.*j+(31. if selected==0 else 0.)
		_t(x,y,body[j*2+2],17,Color("9eb3c8"),Ui.body_m)
		_t(x,y+32.,body[j*2+3],22,Color("e0eaf2"),Ui.body_m)
	ui.draw_line(Vector2(1216,659),Vector2(1536,659),Color(MIST,.3))
	var allowed := not archive or progress==3 or (progress==2 and selected!=0)
	_action(PIN,"F","Clear waypoint" if game.chart_pin==selected else "Set waypoint",AMBER if allowed else Color(MIST,.5))
	_action(INSPECT,"","Next body" if space.zoom>1. else "Inspect",MIST)

func _action(rect:Rect2,key:String,label:String,color:Color) -> void:
	var p := Vector2(rect.position.x+9.,rect.get_center().y)
	if rect.has_point(pointer) and color.a>.6:
		Ui.hgrad(ui,rect.grow(-1.),Color(color,.16),Color(color,0.))
		color=Color.WHITE
	var w := 24.
	if key.is_empty():
		var c := p+Vector2(10,-2)
		Ui.ring(ui,c,7.5,0,TAU,color,1.8)
		ui.draw_line(c+Vector2(5,5),c+Vector2(13,13),color,1.8,true)
		if space.zoom>1.:
			ui.draw_polyline(PackedVector2Array([c+Vector2(-2,-4),c+Vector2(2,0),c+Vector2(-2,4)]),color,1.6,true)
		else:
			for d in [Vector2.UP,Vector2.RIGHT]:
				ui.draw_line(c-d*3.5,c+d*3.5,color,1.4,true)
	else:
		w=maxf(w,Ui.tw(key,15,Ui.mono)+10.)
		ui.draw_rect(Rect2(p.x,p.y-12,w,24),color,false,1.)
		Ui.text(ui,p+Vector2(0,5),key,15,color,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,w)
	_t(p.x+w+13.,p.y+6.,label,18,color,Ui.body_m)

func _label(i:int,fade:float) -> void:
	var p := _pos(i)
	var r := space.radius(i)
	var active := selected==i
	var name_text:String = BODIES[i][0]
	if not FIELD.grow(r).has_point(p): return
	if active or hover==i:
		var reach := r+18.+18.*exp(-focus_time*11.)+1.4*sin(clk*2.3)
		var band := minf(.16,13./reach)
		for j in 4:
			var a := (j+.5)*PI*.5
			var ink := AMBER if active else MIST
			Ui.ring(ui,p,reach,a-band,a+band,Color(ink,fade),2.5 if active else 1.5)
	var w := Ui.tw(name_text,17,Ui.body_m)
	var shift := 8. if active else 0.
	for side in [1.,-1.]:
		var c := p+Vector2(0,side*(r+21.))
		var rect := Rect2(c-Vector2(w*.5+18.,15.),Vector2(w+36.,30.))
		if not FIELD.encloses(rect): continue
		if placed.any(func(other):return other.intersects(rect)): continue
		placed.append(rect)
		label_zones[i]=rect
		Ui.soft(ui,rect.grow(9.),Color(INK,.59*fade),24.,24.,16.,16.)
		if active: Ui.diamond(ui,c-Vector2(w*.5+8.,0),5.6,Color(AMBER,fade),true)
		if i==game.chart_pin: Ui.diamond(ui,c+Vector2(w*.5+shift+13.,0),6.,Color(AMBER,fade))
		_t(c.x-w*.5+shift,c.y+6.,name_text,17,Color(AMBER if active else Ui.TXT,fade),Ui.body_m)
		break

func _route(pin:int,fade:float) -> void:
	# A projected ship marker stays in the orbital plane while the map rotates.
	var start := space.project_point(Vector3(-1.35,0.,3.92))
	var target := _pos(pin)
	var delta := target-start
	if delta.length()<space.radius(pin)+18.: return
	var bend := start.lerp(target,.5) + delta.orthogonal()*.28
	var end := target+target.direction_to(bend)*(space.radius(pin)+10.)
	var points := PackedVector2Array()
	var extent := smoothstep(.0,.48,route_time)
	for j in 49:
		points.append(start.bezier_interpolate(bend,bend,end,j/48.*extent))
	ui.draw_polyline(points,Color(AMBER,.13*fade),5.,true)
	ui.draw_polyline(points,Color(AMBER,.85*fade),1.6,true)
	var head := start.bezier_interpolate(bend,bend,end,extent*fmod(route_time*.38,1.))
	ui.draw_circle(head,6.,Color(AMBER,.24*fade),true,-1.,true)
	ui.draw_circle(head,2.8,Color(Color.WHITE,fade),true,-1.,true)
	var d := start.direction_to(bend)
	var side := d.orthogonal()
	ui.draw_colored_polygon(PackedVector2Array([start+d*13.,start-d*9.+side*8.,start-d*4.,start-d*9.-side*8.]),Color(AMBER,fade))

func _guide() -> void:
	var stage := progress
	if stage in [1,2] and selected==0: stage=0
	Ui.soft(ui,Rect2(208,778,1004,122),Color(INK,.86),72,76,30,0)
	var c := AMBER.lerp(Color.WHITE,locked_flash)
	_t(271,838,"0%d  /  03"%(stage+1) if stage<3 else "LINKED",16,c,tracked)
	_t(409,838,GUIDE[stage][0],24,Ui.TXT,Ui.body_m)
	_t(409,868,GUIDE[stage][1],17,MIST)
	_action(NEXT,"L","Open flight log",AMBER if progress==3 else Color(MIST,.51))

func _log() -> void:
	ui.draw_rect(Rect2(0,0,1600,900),Color(INK,.77))
	Ui.hgrad(ui,Rect2(0,0,1600,900),Color(INK,.89),Color(INK,.06))
	_t(177,217,"01    /    CAPTAIN’S LOG",17,AMBER,tracked)
	_t(177,302,"Outbound from the relay",62,Ui.TXT,title)
	ui.draw_line(Vector2(177,349),Vector2(1390,349),Color(MIST,.29))
	_t(177,426,"……",36,Ui.TXT)
	_t(177,673,"KESTREL      /      PRIVATE RECORD",16,MIST,tracked)
	_action(EXIT,"Esc","Return",MIST)
	_action(NEXT,"Enter","Close archive",AMBER)
