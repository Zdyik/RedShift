extends Control
## The atlas keeps its own camera and runs while the underlying chapter is paused.
signal closed(stage: int, read_log: bool)
const Space = preload("res://scripts/atlas_space.gd")
const FIELD := Rect2(0,94,1160,638)
const PIN := Rect2(1180,573,348,55)
const NEXT := Rect2(1190,764,346,59)
const TRAVEL := Rect2(897,764,270,59)
const EXIT := Rect2(1392,36,145,44)
const RESET := Rect2(52,669,182,45)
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
var selected := 0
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
	if selected>0: space.visit(selected,1.34)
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
	locked_flash=maxf(0.,locked_flash-delta)
	if not reading:
		space.step(delta,selected,game.chart_pin)
		hover=_pick(pointer)
	ui.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("030811"))

func _pos(i:int) -> Vector2:
	return space.project(i)

func _pick(p:Vector2) -> int:
	if not FIELD.has_point(p) or RESET.has_point(p): return -1
	var best := -1
	var depth := INF
	for i in 4:
		if not space.objects[i].visible: continue
		var r := space.radius(i)
		if p.distance_to(_pos(i))<r+12. or label_zones[i].has_point(p):
			var d := space.eye.position.distance_to(Space.POINTS[i])
			if d<depth:
				depth=d
				best=i
	return best

func _choose(i:int) -> void:
	selected=posmod(i,4)
	if selected>0: progress=maxi(progress,1)
	focus_time=0.
	space.visit(selected,1.68 if selected!=3 else 1.42)
	game.sfx.play("select",-9.)

func _zoom(f:float) -> void:
	space.visit(selected,space.zoom*f)
	if space.zoom<=1.: space.reset()
	if f>1. and selected>0 and progress==1: progress=2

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
	game.sfx.play("objective",-7.)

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
		if e.keycode in [KEY_ESCAPE,KEY_M]: _exit(); return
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
			if EXIT.has_point(pointer): _exit(); return
			if not archive and TRAVEL.has_point(pointer): _travel(); return
			if NEXT.has_point(pointer): _next(); return
			if not reading and PIN.has_point(pointer): _pin(); return
			if not reading and RESET.has_point(pointer): space.reset(); return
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

func _button(r:Rect2,key:String,label:String,active:=true,bright:=false) -> void:
	var over := r.has_point(pointer) and active
	var c := Ui.ACC_HI if over else (Ui.TXT if active else Ui.TXT3)
	var solid := active and bright
	var ink := Ui.BG if solid else c
	ui.draw_rect(r,Ui.ACC_HI if solid and over else (Ui.ACC if solid else Color(c,.12 if over else .045)))
	ui.draw_rect(r,Color(c,.74 if over else .24),false,1.)
	var x := r.position.x+16.
	var y := r.get_center().y
	var wide := maxf(31.,Ui.tw(key,16,Ui.mono)+14)
	ui.draw_rect(Rect2(x,y-13,wide,26),Color(ink,.66),false,1.)
	Ui.text(ui,Vector2(x,y+5),key,16,ink,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,wide,0.)
	Ui.text(ui,Vector2(x+wide+14,y+6),label,18,ink,Ui.head,HORIZONTAL_ALIGNMENT_LEFT,-1,0.)

func _target(i:int) -> void:
	label_zones[i]=Rect2()
	var p := _pos(i)
	if not space.objects[i].visible or not FIELD.has_point(p): return
	var r := space.radius(i)
	var active := i==selected
	var pinned:bool = game.chart_pin==i
	var col := Ui.ACC if pinned else Ui.DATA if active or i==hover else Ui.TXT
	if active or i==hover or pinned:
		var a := r+17.+(18.*exp(-focus_time*9.) if active else 0.)
		Ui.ring(ui,p,a,0,TAU,Color(col,.28),1.)
		for j in 4:
			var angle := j*PI*.5+.63
			Ui.ring(ui,p,a,angle-.16,angle+.16,col,2.)
			ui.draw_line(p+Vector2.from_angle(angle)*(a+3.),p+Vector2.from_angle(angle)*(a+8.),col,1.4,true)
	if pinned: Ui.diamond(ui,p+Vector2(0,-r-32),8,Ui.ACC,true)
	var label := str(BODIES[i][0]).to_upper()
	var w := Ui.tw(label,19,Ui.head)+33.
	var dir := 1. if p.x+r+40.+w<1145. else -1.
	var vertical := -1. if p.y<410. else 1.
	if p.y+r+52.>713.: vertical=-1.
	if p.y-r-52.<125.: vertical=1.
	var d := Vector2(.72*dir,.69*vertical)
	var mark := p+d*(r+23.)
	var end := mark+d*31.
	var x := end.x+dir*8. - (w if dir<0 else 0.)
	if x<26. or x+w>1155. or end.y<104. or end.y>715.: return
	if not active and p.distance_to(_pos(selected))<space.radius(selected)+r+40.: return
	var label_rect := Rect2(x,end.y-17,w,36)
	for used in placed:
		if used.intersects(label_rect): return
	placed.append(label_rect.grow(7.))
	label_zones[i] = label_rect
	ui.draw_line(mark,end,Color(col,.72),1.3,true)
	ui.draw_line(end,end+Vector2(dir*10.,0),col,1.4,true)
	Ui.soft(ui,label_zones[i].grow(9.),Color(.006,.022,.047,.66),16.,16.,12.,12.)
	Ui.diamond(ui,Vector2(x+12,end.y),5.,col,pinned or active)
	_t(x+26,end.y+7.,label,19,col,Ui.head)

func _paint() -> void:
	ui.draw_set_transform(origin,0.,Vector2.ONE*k)
	Ui.vgrad(ui,Rect2(0,0,1600,176),Color("020811e6"),Color("02081100"))
	Ui.vgrad(ui,Rect2(0,640,1600,260),Color("02081100"),Color("020811fa"))
	Ui.hgrad(ui,Rect2(1030,0,570,900),Color("02081100"),Color("020811eb"))
	if reading: ui.draw_rect(Rect2(0,0,1600,900),Color("040b16a6"))
	# Compass and navigation header.
	var centre := Vector2(84,68)
	Ui.ring(ui,centre,25.,0,TAU,Color(Ui.DATA,.75),1.2)
	Ui.diamond(ui,centre,14.,Ui.DATA)
	Ui.diamond(ui,centre,5.,Ui.TXT,true)
	for i in 4:
		var ray := Vector2.from_angle(PI*.5*i-space.angle.x)
		ui.draw_line(centre+ray*20.,centre+ray*31.,Ui.TXT,2.,true)
	_t(132,68,"FLIGHT LOG" if reading else "STAR MAP",37,Ui.TXT,Ui.head_wide)
	_t(134,94,"KESTREL    /    ARCHIVES" if archive else "KESTREL    /    NAVIGATION",14,Ui.DATA,Ui.mono)
	_button(EXIT,"ESC","EXIT")
	if reading:
		_log()
		return
	placed.clear()
	_target(selected)
	for i in 4:
		if i!=selected: _target(i)
	_details()
	_button(RESET,"R","OVERVIEW")
	_t(256,698,"%.2f×"%(Space.RANGE/space.distance),16,Ui.TXT2,Ui.mono)
	_footer()

func _details() -> void:
	var row:Array=BODIES[selected]
	var col := Space.TINT[selected] as Color
	var x := 1180.
	Ui.soft(ui,Rect2(1092,160,508,540),Color(.006,.018,.032,.77),104.,0.,104.,92.)
	ui.draw_line(Vector2(x,230.),Vector2(x+348.,230.),Color(col,.45))
	ui.draw_rect(Rect2(x,228,58,4),col)
	_t(x,270,"0%d   /   %s"%[selected+1,str(row[1]).to_upper()],16,col,Ui.mono)
	var title := "High Council" if selected==0 else str(row[0])
	_t(x-2,339,title,57,Ui.TXT,Ui.head)
	_t(x,380,"RELAY" if selected==0 else "LOCAL SYSTEM",19,Ui.TXT2,Ui.head_wide)
	for j in 2:
		var y := 428.+j*57.
		_t(x,y,str(row[2+j*2]).to_upper(),14,Ui.DATA,Ui.mono)
		_t(x,y+26.,row[3+j*2],21,Ui.TXT,Ui.body_m)
	var allowed := not archive or progress==3 or (progress==2 and selected!=0)
	var pinned:bool = game.chart_pin==selected and (not archive or progress==3)
	_button(PIN,"F","REMOVE WAYPOINT" if pinned else "SET WAYPOINT",allowed,allowed and not pinned)

func _footer() -> void:
	ui.draw_line(Vector2(56,736),Vector2(1536,736),Color(Ui.TXT,.24))
	if archive:
		var stage := progress
		if stage in [1,2] and selected==0: stage=0
		for j in 3:
			ui.draw_rect(Rect2(56+j*42,735,36,3),Ui.ACC if j<=stage else Ui.TXT3)
		_t(57,781,"0%d   /   03"%(stage+1) if stage<3 else "LINKED",17,Ui.ACC,Ui.mono)
		_t(214,784,GUIDE[stage][0],29,Ui.TXT,Ui.head)
		_t(57,822,GUIDE[stage][1],21,Ui.TXT,Ui.body)
		_button(NEXT,"L","OPEN FLIGHT LOG",progress==3,progress==3)
		if locked_flash>0.: _t(1190,855,"Complete the chart tutorial first",18,Ui.ACC_HI)
	else:
		_t(57,789,"LOCAL SYSTEM",23,Ui.TXT,Ui.head_wide)
		_t(57,825,"01  RELAY    /    03  PLANETS",16,Ui.DATA,Ui.mono)
		_button(TRAVEL,"P","PLANET TRAVEL",true,true)
		_button(NEXT,"ENTER","RETURN")
	var hint := "LMB  Orbit     RMB  Pan     Wheel  Zoom     Tab  Focus     F  Waypoint"
	_t(57,869,hint,16,Ui.TXT2,Ui.mono)

func _log() -> void:
	Ui.panel(ui,Rect2(186,160,1228,490),1.,.95)
	_t(246,237,"01    /    CAPTAIN’S LOG",18,Ui.ACC,Ui.mono)
	_t(246,310,"Outbound from the relay",46,Ui.TXT,Ui.head)
	ui.draw_line(Vector2(246,348),Vector2(1350,348),Color(Ui.TXT,.26))
	_t(246,430,"……",36,Ui.TXT,Ui.body)
	_t(246,595,"KESTREL      /      PRIVATE RECORD",16,Ui.TXT3,Ui.mono)
	_button(NEXT,"ENTER","CLOSE ARCHIVE",true,true)
