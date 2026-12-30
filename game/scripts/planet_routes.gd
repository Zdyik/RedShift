extends Control
## A route only changes the flight computer's target. The pilot releases
## the clamps and flies the leg. No surface scene can be entered here.
const SCENES := ["res://scenes/vesper.tscn", "res://worlds/jing/jinglan.tscn",
	"res://worlds/brumere/brumere.tscn", "res://scenes/main.tscn"]
const WORLDS := ["VESPER", "JINGLAN", "BRUMERE", "RELAY"]
const PORTS := ["Nacre", "Jiangjing", "Belford", "Relay Station"]
const BERTHS := ["GLASS MARKET", "SOUTH GATE", "CLOCK TOWER", "M2  /  ARRIVALS"]
const LANDSCAPE := ["Glass spires and skyways above the clouds.", "A river city on the edge of the forest.", "Stone bridges span a windswept coast.", "Return to the station in high orbit."]
const PLATE := preload("res://shaders/travel_globe.gdshader")
const ORBIT := "res://scenes/kestrel.tscn"
const SET := Rect2(1180,766,326,72)
const CLOSE := Rect2(1368,40,144,54)
const CLEAR := Rect2(86,660,214,46)
const INK := Color("091019")
const TYPE := Color("edf4f8")
const DIM := Color("a3bbcb")
const LINE := Color("637f94",.57)
const AMBER := Color("ff9953")
const FRAME := Vector2(1600,900)
signal cancelled
signal launch_confirmed
var director
var boarding := false
var current := 3
var selected := 0
var course := -1
# The same four plates are shared by the chapter, the ports and orbit.
# Closing the chart must not evict and upload them again on the next keypress.
const PREVIEWS := [
	preload("res://assets/ui/travel/transit_vesper.jpg"),
	preload("res://assets/ui/travel/transit_jinglan.png"),
	preload("res://assets/ui/travel/transit_brumere.png"),
	preload("res://assets/ui/ch01.jpg"),
]
var globes: Array[ColorRect] = []
var sky: ShaderMaterial
var hover := Vector2(-1,-1)
var drift := Vector2.ZERO
var intro := .0
var phase := .0
var _disabled := false
var _closed := false

static func launch(tree: SceneTree, source: int, dest: int, prepared: Node = null) -> Error:
	tree.root.set_meta("kestrel_leg",Vector2i(source,dest))
	tree.paused=false
	var result := tree.change_scene_to_node(prepared) if prepared else tree.change_scene_to_file(ORBIT)
	if result != OK: tree.root.remove_meta("kestrel_leg")
	return result

func begin_boarding(on_launch:Callable) -> void:
	boarding=true
	launch_confirmed.connect(on_launch,CONNECT_ONE_SHOT)
	queue_redraw()

func _ready() -> void:
	name="PlanetRoutes"
	process_mode=Node.PROCESS_MODE_ALWAYS
	Ui.init()
	if not director:
		director=get_tree().current_scene.get_node("SurfacePort")
	current=director.route_origin()
	course=director.route_target()
	selected=course if course>=0 else (current+1)%4
	_disabled=get_viewport().disable_3d
	get_viewport().disable_3d=true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 5:
		var globe:=ColorRect.new()
		globe.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var m:=ShaderMaterial.new()
		m.shader=PLATE
		m.set_shader_parameter("preview",i!=0)
		m.set_shader_parameter("destination",selected if i==0 else i-1)
		globe.material=m
		if i==0:
			sky=m
			globe.show_behind_parent=true
		add_child(globe)
		globes.append(globe)
	resized.connect(_layout)
	_layout()

func _frame() -> Transform2D:
	var k:=minf(size.x/FRAME.x,size.y/FRAME.y)
	return Transform2D(Vector2.RIGHT*k,Vector2.DOWN*k,(size-FRAME*k)*.5)

func _row(i: int) -> Rect2:
	return Rect2(92+251*i,756,233,88)

func _layout() -> void:
	var f:=_frame()
	if f.x.x<=0.:return
	globes[0].size=size
	sky.set_shader_parameter("screen",size/f.x.x)
	for i in 4:
		var globe:=globes[i+1]
		globe.position=f*(_row(i).position+Vector2(0,10))
		globe.size=Vector2.ONE*(66.*f.x.x)
	queue_redraw()

func _process(delta: float) -> void:
	phase+=delta
	intro=move_toward(intro,1.,delta*2.9)
	var desired:=(hover-FRAME*.5)*.012 if hover.x>0 else Vector2.ZERO
	drift=drift.lerp(desired,1.-exp(-delta*6.))
	sky.set_shader_parameter("drift",drift)
	sky.set_shader_parameter("reveal",ease(intro,.32))
	queue_redraw()

func _choose(i: int) -> void:
	if selected==i:return
	selected=i
	intro=0.
	sky.set_shader_parameter("destination",i)
	if director.get("sfx"):director.sfx.play("blip")

func _exit_tree() -> void:
	if not _closed:get_viewport().disable_3d=_disabled

func _close(set_route:=false) -> void:
	if _closed:return
	if set_route and selected==current:return
	get_viewport().disable_3d=_disabled
	_closed=true
	queue_free()
	if set_route:
		director.plot_course(selected)
		if boarding and selected>=0:launch_confirmed.emit()
	else:cancelled.emit()

func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if _closed:return
	if event is InputEventKey and event.pressed and not event.echo:
		var key:Key=event.keycode if event.keycode else event.physical_keycode
		match key:
			KEY_ESCAPE,KEY_P,KEY_M:_close()
			KEY_UP,KEY_W,KEY_LEFT,KEY_A:_choose(posmod(selected-1,4))
			KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D:_choose((selected+1)%4)
			KEY_1,KEY_2,KEY_3,KEY_4:_choose(key-KEY_1)
			KEY_R:_choose(3)
			KEY_ENTER,KEY_KP_ENTER:_close(true)
			KEY_X:
				if course>=0 and director.allow_clear():
					selected=-1
					_close(true)
	elif event is InputEventMouse:
		hover=_frame().affine_inverse()*event.position
		if event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_RIGHT:_close()
				MOUSE_BUTTON_WHEEL_UP:_choose(posmod(selected-1,4))
				MOUSE_BUTTON_WHEEL_DOWN:_choose((selected+1)%4)
				MOUSE_BUTTON_LEFT:
					for i in 4:
						if _row(i).has_point(hover):_choose(i)
					if CLOSE.has_point(hover):_close()
					elif SET.has_point(hover):_close(true)
					elif course>=0 and director.allow_clear() and CLEAR.has_point(hover):
						selected=-1
						_close(true)

func _draw() -> void:
	if _closed or not sky:return
	draw_set_transform_matrix(_frame())
	var o:=Vector2(1090,419)+drift
	var a:=ease(intro,.32)
	var rad:float=(248. if selected==0 else 272.)*lerpf(.94,1.,a)
	var c:=Vector2(115,68)
	draw_arc(c,18,.41,5.85,52,AMBER,1.6,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(15,-16),c+Vector2(-1,9),c+Vector2(-2,1),c+Vector2(-11,0)]),TYPE)
	var ship_id: int = director.ship_index if "ship_index" in director else 0
	var nameplate := String(preload("res://scripts/ship_roster.gd").SHIPS[ship_id].name).to_upper()
	Ui.text(self,Vector2(161,76),nameplate,23,TYPE,Ui.head_wide)
	Ui.text(self,Vector2(302,75),"/",21,LINE,Ui.mono)
	Ui.text(self,Vector2(344,75),"BOARDING   /   "+PORTS[current].to_upper() if boarding else "FLIGHT PLAN",20,DIM,Ui.head_wide)
	Ui.text(self,Vector2(1380,74),"ESC",17,AMBER,Ui.mono)
	Ui.text(self,Vector2(1437,75),"CLOSE",20,TYPE if CLOSE.has_point(hover) else DIM,Ui.head)
	draw_line(Vector2(95,110),Vector2(1506,110),LINE)
	draw_line(Vector2(95,110),Vector2(131,110),AMBER,2.)
	for i in 96:
		var v:=Vector2.from_angle(float(i)*TAU/96.)
		var l:=9. if i%4==0 else 3.
		if absf(v.y)<.85:draw_line(o+v*(rad+46.),o+v*(rad+46.+l),LINE,1.,true)
	draw_arc(o,rad+46.,2.16,3.46,96,LINE,1.,true)
	draw_arc(o,rad+46.,-.98,.14,100,LINE,1.,true)
	var p:=o+Vector2(-.325,-.035)*rad
	var n:=p+Vector2(72,-86)
	var tag:=n+Vector2(156,0)
	draw_arc(p,16.+fmod(phase*13.,23.),0.,TAU,54,Color(TYPE,.6*(1.-fmod(phase*13.,23.)/23.)),1.,true)
	draw_arc(p,10.,0.,TAU,44,INK,4.,true)
	draw_arc(p,10.,0.,TAU,44,TYPE,2.,true)
	draw_circle(p,4.,AMBER)
	draw_polyline(PackedVector2Array([p+Vector2(8,-10),n,tag]),TYPE,1.3,true)
	Ui.text(self,n+Vector2(10,-10),PORTS[selected].to_upper(),21,TYPE,Ui.head_wide)
	var x:=95.+(1.-a)*22.
	Ui.text(self,Vector2(x,206),"DEPARTURE   /   "+WORLDS[current],17,DIM,Ui.mono)
	Ui.text(self,Vector2(x-5.,329),WORLDS[selected],119,TYPE,Ui.title)
	Ui.text(self,Vector2(x,380),LANDSCAPE[selected],25,TYPE,Ui.body)
	var plate:=Rect2(x,441,436,172)
	var img: Texture2D = PREVIEWS[selected]
	if img:
		var h:=img.get_size().x*plate.size.y/plate.size.x
		draw_texture_rect_region(img,plate,Rect2(0.,(img.get_size().y-h)*.48,img.get_size().x,h),Color(1,1,1,.58+.37*a))
	Ui.vgrad(self,plate,Color(INK,.0),Color(INK,.89))
	for side in [plate.position,plate.end]:
		var l:=15. if side==plate.position else -15.
		draw_line(side,side+Vector2(l,0),TYPE,2.)
		draw_line(side,side+Vector2(0,l),TYPE,2.)
	Ui.text(self,plate.position+Vector2(19,145),PORTS[selected],28,TYPE,Ui.head)
	Ui.text(self,plate.position+Vector2(193,144),BERTHS[selected],16,TYPE,Ui.mono,HORIZONTAL_ALIGNMENT_RIGHT,220)
	if course>=0 and director.allow_clear():
		Ui.text(self,Vector2(95,689),"X   CLEAR COURSE",17,AMBER if CLEAR.has_point(hover) else DIM,Ui.mono)
	draw_line(Vector2(95,735),Vector2(1506,735),LINE)
	for i in 4:
		var r:=_row(i)
		var lit:=i==selected
		if lit or r.has_point(hover):draw_line(Vector2(r.position.x,735),Vector2(r.end.x-20.,735),AMBER if lit else DIM,3.)
		Ui.text(self,r.position+Vector2(76,35),"0%d"%(i+1)+("   ORIGIN" if i==current else ""),15,AMBER if lit else DIM,Ui.mono)
		Ui.text(self,r.position+Vector2(76,65),WORLDS[i],24,TYPE if lit or r.has_point(hover) else DIM,Ui.head_wide)
	var active:=selected!=current
	draw_rect(SET,(Ui.ACC_HI if SET.has_point(hover) else AMBER) if active else LINE)
	if active:
		Ui.text(self,SET.position+Vector2(21,43),"ENTER",16,INK,Ui.mono,0,-1,0.)
		Ui.text(self,SET.position+Vector2(105,44),"LAUNCH" if boarding else "SET COURSE",23,INK,Ui.head,0,-1,0.)
		var tip:=SET.position+Vector2(297,36)
		draw_line(tip-Vector2(24,0),tip,INK,2.)
		draw_polyline(PackedVector2Array([tip-Vector2(9,9),tip,tip-Vector2(9,-9)]),INK,2.,true)
	else:Ui.text(self,SET.position+Vector2(0,44),"CURRENT LOCATION",21,DIM,Ui.head,HORIZONTAL_ALIGNMENT_CENTER,SET.size.x)
