extends "res://scripts/cargo_preview.gd"
## The backpack and nearby inspection use the same model rig as the wrist terminal.
## The palm, projection and hit targets all use the same centred design space.
signal closed

const Glove = preload("res://scripts/cargo_glove.gd")
const LIFT_TIME := .46
const LOWER_TIME := .30
var glove: Glove
var lift := 0.
var closing := false
var power := 0.

const DESIGN := Vector2(1600,900)
const VIEW := Rect2(144,110,748,408)
const FULL := Rect2(40,105,890,680)
const TABS := ["All","Gear","Supplies","Parts","Logs","Objects","Workshop","Arsenal","Market"]
const ORDER := [0,7,1,2,3,4,5,6,8]
const PAGE := 12
const PAPER := Color("f0f8fc")
const COOL := Color("adbfca")
const ICE := Color("96ebff")
const GOLD := Color("ffd18a")
const WARN := Color("ff9981")
const INK := Color("081320")
const CELL := 224
const Facts = preload("res://scripts/cargo_readout.gd")

var selected := -1
var group := 0
var items := []
var cursor := -1
var hover := ""
var buttons := []
var status := ""
var status_t := 0.
var reading := false
var by_name := false
var expanded := false
var probe := false
var candidates := []
var compare := false
var other := -1
var stats := []
var title_font := FontVariation.new()
var label_font := FontVariation.new()

var atlas: SubViewport
var slots := {}
var anchors := []
var backdrop: ShaderMaterial
var projection: TextureRect
var light: ShaderMaterial
var rendered_pose := Vector3.INF
var extent := Vector3.ONE
var yaw := -.32
var tilt := .16
var zoom := 1.
var dragging := false
var drag_length := 0.
var turn_t := 0.
var lens := 1.
var elapsed := 0.
var focus := 0.
var slide := 0.
var drift := Vector2.ZERO
var pointer := Vector2.ZERO

func inspect_nearby():
	probe = true
	expanded = true
	items = []
	for slot in bag.nearby:
		if slot.has("locker"): continue
		if slot.token == bag.target.token: cursor = items.size()
		candidates.append(slot)
		items.append(slot.id)
	_select(cursor)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_font.base_font = Ui.body
	title_font.spacing_glyph = -2
	label_font.base_font = Ui.body_m
	label_font.spacing_glyph = 2
	if DisplayServer.get_name() != "headless":
		# Combat restores the appropriate weapon view on the first unpaused
		# frame. Keep the first-person grip out of the background until then.
		if is_instance_valid(bag.combat.visuals.view): bag.combat.visuals.view.hide()
		glove = Glove.new()
		add_child(glove)
		glove.setup(bag.game.quality)
		var area := Glove.AREA
		backdrop = Mats.sm("cargo_back",{"hand_rect":Vector4(area.position.x,area.position.y,area.size.x,area.size.y)})
		var back := _layer(glove.get_texture(),backdrop)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		atlas = _studio(Vector2i(CELL*4,CELL*3),6.,true)
		for j in 12:
			var anchor := Node3D.new()
			atlas.add_child(anchor)
			anchor.position = Vector3((j%4-1.5)*2.,2.-(j/4)*2.,0.)
			anchors.append(anchor)
		_turntable(Vector2i(1200,800),2.26)
		light = Mats.sm("cargo_projection")
		projection = _layer(studio.get_texture(),light)
	_refresh()

func _layer(tex: Texture2D, shader: ShaderMaterial) -> TextureRect:
	var view := TextureRect.new()
	view.texture = tex
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.mouse_filter = MOUSE_FILTER_IGNORE
	view.show_behind_parent = true
	view.material = shader
	add_child(view)
	return view

func _radius() -> int:
	return mini(3,(items.size()-1)/2)

func _end() -> int:
	return mini(4,items.size()-_radius())

# Cache the two neighbours outside the arc. A single step usually inserts
# just one mesh. Static objects need no further atlas updates while idle.
func _thumbnails():
	if not atlas or probe: return
	var wanted := []
	if not items.is_empty():
		for i in range(-4,5):
			var id: int = items[posmod(cursor+i,items.size())]
			if not wanted.has(id): wanted.append(id)
	if other >= 0: wanted.append(other)
	var dirty := false
	for id in slots.keys():
		if wanted.has(id): continue
		for node in anchors[slots[id]].get_children():
			node.hide()
			node.queue_free()
		slots.erase(id)
		dirty = true
	for id in wanted:
		if slots.has(id): continue
		var cell := 0
		while slots.values().has(cell): cell += 1
		slots[id] = cell
		var anchor: Node3D = anchors[cell]
		anchor.rotation = Vector3(_pitch(id),-.38 if C.ARMS.has(id) else -.52,0.)
		_mesh(anchor,id,1.87)
		dirty = true
	if dirty: atlas.render_target_update_mode = SubViewport.UPDATE_ONCE

func _refresh():
	var current := selected if cursor >= 0 else -1
	items.clear()
	if group == 6:
		items = C.FORMULAE.keys()
	elif group == 7:
		items = range(C.PISTOL,C.BRACERS+1)+range(C.REVOLVER,C.GLAIVE+1)
	else:
		for id in C.STOCK.size():
			if group == 8:
				if C.group(id) in [2,3]: items.append(id)
			elif bag.stock.has(id) and (group == 0 or C.group(id) == group):
				items.append(id)
		if by_name: items.sort_custom(func(a,b): return C.title(a)<C.title(b))
		elif group == 0:
			# A consistent first spread with the daily carry on either side.
			for id in [C.TEA,C.LAMP,C.SCAN,C.REVOLVER]:
				if items.has(id):
					items.erase(id)
					items.push_front(id)
			for id in [C.TONIC,C.WATCH,C.COFFEE]:
				if items.has(id):
					items.erase(id)
					items.push_back(id)
	_select(items.find(current) if items.has(current) else clampi(cursor,0,maxi(0,items.size()-1)))
	slide = 0.

func _select(i: int):
	var old := cursor
	cursor = posmod(i,items.size()) if not items.is_empty() else -1
	var id: int = items[cursor] if cursor >= 0 else -1
	other = Facts.pair(id,bag) if id >= 0 and not probe else -1
	stats = Facts.stats(id,bag) if id >= 0 else []
	_thumbnails()
	if selected != id:
		if selected >= 0: bag.game.sfx.play("blip",-10.)
		slide = clampf(slide+i-old,-3.,3.) if old >= 0 else 0.
		selected = id
		reading = false
		compare = false
		dragging = false
		zoom = 1.
		lens = 1.
		turn_t = .31
		tilt = _pitch(id)
		yaw = -.32 if C.ARMS.has(id) else -.56
		if spin:
			for node in spin.get_children():
				node.hide()
				node.queue_free()
			if id >= 0:
				var model = _mesh(spin,id,2.12)
				extent = model.mesh.get_aabb().size * model.scale / 2.26
			studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS if C.ARMS.has(id) else SubViewport.UPDATE_ONCE
	elif other < 0:
		compare = false
	hover = ""
	buttons.clear()
	queue_redraw()

func _dismiss():
	if closing: return
	dragging = false
	closing = true
	# With no rendered hand there is no gesture to finish.
	if not glove: closed.emit()

func _process(dt: float):
	status_t -= dt
	elapsed += dt
	slide *= exp(-dt*17.)
	if not projection: return
	# Keep the world paused until the hand clears the screen. Reversing
	# during the lift starts here, at the player's current wrist pose.
	lift = move_toward(lift,0. if closing else 1.,dt/(LOWER_TIME if closing else LIFT_TIME))
	if closing and lift == 0.:
		set_process(false)
		closed.emit()
		return
	focus = lerpf(focus,float(expanded),1.-exp(-dt*16.))
	drift = drift.lerp(pointer,1.-exp(-dt*6.))
	var k := _scale()
	backdrop.set_shader_parameter("frame",size/(DESIGN*k))
	backdrop.set_shader_parameter("inspect",focus)
	power = smoothstep(.50,.92,lift)*(1.-focus) if selected >= 0 else 0.
	glove.pose(lift,elapsed,drift,power)
	backdrop.set_shader_parameter("source",glove.source)
	backdrop.set_shader_parameter("power",power)
	backdrop.set_shader_parameter("reveal",smoothstep(.04,.79,lift))
	backdrop.set_shader_parameter("elapsed",elapsed)
	self_modulate.a = smoothstep(.33,.83,lift)
	projection.visible = selected >= 0 and lift > .50
	if projection.visible: _project(dt,k)
	queue_redraw()

func _project(dt: float,k: float):
	turn_t = maxf(0.,turn_t-dt) if not dragging else 0.
	lens = lerpf(lens,zoom,1.-exp(-dt*21.))
	var weapon := C.ARMS.has(selected)
	var pose := Vector3(tilt,yaw+turn_t*turn_t*2.5,lerpf(.17 if weapon else .04,0.,focus))
	if not rendered_pose.is_equal_approx(pose):
		rendered_pose = pose
		stage.rotation = Vector3(pose.x,0.,pose.z)
		spin.rotation.y = pose.y
		if not weapon: studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Fit tall items and the rotated barrel between the tabs and the palm.
	var upright := (stage.basis*spin.basis).transposed().y.abs().dot(extent)
	var height := 571. if weapon else (447. if selected in [C.SCAN,C.LAMP,C.CAMERA] else 384.)
	height = minf(height,387./maxf(.01,upright))
	var emergence := smoothstep(.5,.98,lift)
	var center := (glove.source+Vector2(-2.,-288.)*emergence).lerp(Vector2(473,434),focus)
	center += (drift*4.+Vector2(0.,sin(elapsed*1.8)*2.+turn_t*37.))*(1.-focus)
	projection.size = Vector2(1.5,1.)*lerpf(height,705.,focus)*k*lens*lerpf(.16,1.,emergence)
	projection.position = _offset()+center*k-projection.size*.5
	light.set_shader_parameter("reveal",1.-turn_t/.31)
	light.set_shader_parameter("gain",minf(1.,(1.-turn_t/.31)*3.)*emergence)
	light.set_shader_parameter("inspect",focus)

func _scale() -> float:
	return minf(size.x/DESIGN.x,size.y/DESIGN.y)

func _offset() -> Vector2:
	return (size-DESIGN*_scale())*.5

func _act(command: String):
	dragging = false
	if command == "exit":
		if reading: reading = false
		elif expanded and not probe: expanded = false
		elif compare: compare = false
		else: _dismiss()
		return
	if reading:
		if command == "use": reading = false
		return
	if command in ["next","prev"]:
		_select(cursor+(1 if command == "next" else -1))
		return
	if probe:
		if command in ["use","hold"] and cursor >= 0:
			bag.pickup = candidates[cursor].token
			bag.grasp = command == "hold"
			_dismiss()
		return
	if command == "inspect" and selected >= 0:
		expanded = not expanded
		zoom = minf(zoom,1.24) if not expanded else zoom
		return
	if expanded: return
	if command == "compare" and other >= 0:
		compare = not compare
		return
	if command.begins_with("tab"):
		group = posmod(int(command.substr(3)),TABS.size())
		compare = false
		cursor = -1
		status_t = 0.
		_refresh()
		return
	if command.begins_with("slot"):
		_select(int(command.substr(4)))
		return
	if command == "sort" and group not in [6,7]:
		by_name = not by_name
		_refresh()
		return
	if selected < 0: return
	if command in ["pgup","pgdn"]:
		var page := posmod(cursor/PAGE+(-1 if command == "pgup" else 1),ceili(items.size()/float(PAGE)))
		_select(page*PAGE)
		return
	_apply_item(command)

func _apply_item(command: String):
	if group == 8:
		if command != "use": return
		status = bag.purchase(selected)
	elif group == 6:
		if command != "use": return
		status = bag.assemble(selected)
	elif C.is_arm(selected) and not bag.stock.has(selected):
		if command != "use": return
		status = bag.combat.replace_item(selected)
	elif C.is_arm(selected) and command in ["use","hold"]:
		status = bag.activate(selected)
	elif command == "sell" and bag.vendor:
		status = bag.sell(selected)
	elif command == "place":
		bag.pending = selected
		_dismiss()
		return
	elif command == "use" and C.group(selected) == 4:
		reading = true
		return
	elif command == "hold" or (command == "use" and C.group(selected) > 2):
		bag.hold(-1 if selected == bag.hand else selected)
		_dismiss()
		return
	elif command == "use":
		status = bag.activate(selected)
	else: return
	status_t = 2.7
	_refresh()

func handle(e: InputEvent):
	if closing: return
	if e is InputEventKey and e.pressed:
		var code: Key = e.keycode if e.keycode else e.physical_keycode
		if e.echo and code not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]: return
		if reading:
			if code in [KEY_ESCAPE,KEY_I,KEY_F,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _act("exit")
			return
		match code:
			KEY_ESCAPE,KEY_I,KEY_K: _act("exit")
			KEY_C: _act("exit" if probe else "compare")
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9: _act("tab"+str(code-KEY_1))
			KEY_TAB:
				var index := posmod(ORDER.find(group)+(-1 if e.shift_pressed else 1),ORDER.size())
				_act("tab"+str(ORDER[index]))
			KEY_A,KEY_LEFT: _act("prev")
			KEY_D,KEY_RIGHT: _act("next")
			KEY_S,KEY_DOWN: _select(cursor+(1 if expanded else 4))
			KEY_W,KEY_UP: _select(cursor-(1 if expanded else 4))
			KEY_PAGEUP: _act("prev" if expanded else "pgup")
			KEY_PAGEDOWN: _act("next" if expanded else "pgdn")
			KEY_X: _act("next")
			KEY_R: _act("sort")
			KEY_SPACE: _act("inspect")
			KEY_F,KEY_ENTER,KEY_KP_ENTER: _act("use")
			KEY_E:
				if probe: _act("use")
			KEY_Q: _act("hold")
			KEY_G: _act("place")
			KEY_T: _act("sell")
	elif e is InputEventMouse:
		var pt: Vector2 = (e.position-_offset())/_scale()
		pointer = (pt/DESIGN-Vector2(.5,.5)).limit_length(.7)
		var over: bool = not reading and selected >= 0 and (FULL if expanded else VIEW).has_point(pt)
		hover = ""
		if not expanded and not reading:
			for i in range(-_radius(),_end()):
				if _arc_slot(i).has_point(pt): hover = "slot"+str(cursor+i)
		for button in buttons:
			if button[0].has_point(pt): hover = button[1]
		if e is InputEventMouseMotion and dragging:
			var movement: Vector2 = e.relative/_scale()
			drag_length += movement.length()
			yaw += movement.x*.011
			tilt = clampf(tilt+movement.y*.009,-1.56,1.56)
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					drag_length = 0.
					dragging = over and hover.is_empty()
					if not hover.is_empty(): _act(hover)
				elif dragging:
					dragging = false
					if drag_length < 4. and over: _act("inspect")
			if e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: _act("exit")
			if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				var up: bool = e.button_index == MOUSE_BUTTON_WHEEL_UP
				if over: zoom = clampf(zoom+(.1 if up else -.1),.6,1.4 if expanded else 1.24)
				else: _act("prev" if up else "next")

func _txt(x: float,y: float,text: String,fs: float,col := PAPER,font: Font = null):
	Ui.text(self,Vector2(x,y),text,fs,col,font,HORIZONTAL_ALIGNMENT_LEFT,-1.,.27)

func _fit(x: float,y: float,text: String,width: float,fs: int,col: Color,font: Font):
	var w := Ui.tw(text,fs,font)
	_txt(x,y,text,minf(fs,floor(fs*width/maxf(1.,w))),col,font)

func _key(x: float,y: float,key: String,caption: String,command: String,primary := false,fs := 24) -> float:
	var ink := GOLD if primary else (ICE if hover == command else PAPER)
	var width := maxf(fs*1.34,Ui.tw(key,fs-3,Ui.body_m)+14.)
	var box := Rect2(x,y-fs,width,fs*1.34)
	var total := width+11.+Ui.tw(caption,fs,Ui.body_m)
	buttons.append([Rect2(x-6.,y-fs-9.,total+12.,fs+28.),command])
	if primary:
		draw_rect(box,PAPER if command == hover else ink)
	else:
		draw_rect(box,Color("132a3966"))
		draw_rect(box,ink,false,1.5,true)
	Ui.text(self,box.get_center()+Vector2(-width*.5,(fs-3)*.34),key,fs-3,INK if primary else ink,Ui.body_m,HORIZONTAL_ALIGNMENT_CENTER,width,0.)
	_txt(x+width+11.,y,caption,fs,ink,Ui.body_m)
	return x+total+34.

func _draw():
	if not projection: return
	buttons.clear()
	draw_set_transform(_offset(),0.,Vector2.ONE*_scale())
	_header()
	if selected >= 0:
		_dust()
		_detail()
	elif not items:
		_txt(957,272,"Nothing here",60,PAPER,title_font)
		_txt(960,330,"Select a different category to browse your pack.",24,COOL)
	if not expanded and not reading:
		_carousel()
	_footer()

func _header():
	for j in 3:
		var w := 21.-8.*j
		var y := 54.+10.*j
		draw_colored_polygon(PackedVector2Array([Vector2(92.-w,y),Vector2(92.+w,y),
				Vector2(92.+w-5.,y+6.),Vector2(92.-w+5.,y+6.)]),ICE if j == 2 else PAPER)
	_txt(134,78,"NEARBY" if probe else "BACKPACK",25,PAPER,label_font)
	if not expanded and not reading:
		var x := 404.
		for n in ORDER:
			var command := "tab"+str(n)
			var width := Ui.tw(TABS[n],23,Ui.body_m)
			buttons.append([Rect2(x-14.,39.,width+28.,59.),command])
			var col := PAPER if group == n else (ICE if hover == command else COOL)
			_txt(x,77,TABS[n],23,col,Ui.body_m)
			if group == n:
				Ui.soft(self,Rect2(x-20.,75.,width+40.,35.),Color(ICE,.16),26.,26.,18.,17.)
				draw_rect(Rect2(x,91.,width,3.),ICE)
			x += width+35.
	var kg: float = bag.weight()*.001
	var limit: float = bag.limit()*.001
	var load_text := "%.2f / %d kg"%[kg,limit]
	var width := maxf(Ui.tw(load_text,19,Ui.mono),141.)
	var line := Rect2(1528.-width,85.,width,3.)
	_txt(line.position.x,70.,load_text,19,PAPER,Ui.mono)
	draw_rect(line,Color(COOL,.28))
	line.size.x *= minf(1.,kg/limit)
	draw_rect(line,ICE if kg < limit else WARN)

func _dust():
	if power <= .01: return
	for i in 64:
		var t := fposmod(i*.618+elapsed*(.12+.017*(i%5)),1.)
		var x := sin(i*78.15)*t*190.+cos(elapsed*.64+i)*10.
		var point := glove.source+Vector2(x,-t*320.)
		var opacity := t*(1.-t)*power*(.98+.89*cos(elapsed+i))
		draw_circle(point,.78+i%3*.28,Color(ICE,opacity),true,-1.,true)

func _detail():
	var y := 49. if expanded else 0.
	var kind := Facts.category(selected)
	if bag.enabled.has(selected): kind += "  /  ACTIVE"
	elif bag.hand == selected: kind += "  /  HELD"
	elif C.is_arm(selected) and not bag.stock.has(selected): kind += "  /  NOT OWNED"
	Ui.diamond(self,Vector2(967,186+y),8.5,GOLD,true)
	_txt(990,193+y,kind,20,GOLD,label_font)
	_fit(954.,276+y,C.title(selected),578.,74,PAPER,title_font)
	if reading:
		var pair := C.archive(selected)
		_txt(960,344,pair[0],27,ICE,Ui.body_m)
		draw_multiline_string(Ui.body,Vector2(960,395),pair[1],HORIZONTAL_ALIGNMENT_LEFT,570,25,11,PAPER)
		_key(960,759,"F","Return","use",true)
		return
	var reference := []
	if compare:
		reference = Facts.stats(other,bag)
		_icon(other,Vector2(1019.,357.+y),127.,1.)
		_fit(1110,349+y,"Compared with "+C.title(other),420.,24,PAPER,Ui.body_m)
		var parts := PackedStringArray()
		for field in reference: parts.append(str(field[1])+field[2])
		_txt(1110,385+y,"  /  ".join(parts),19,COOL,Ui.mono)
	else:
		draw_multiline_string(Ui.body,Vector2(960,328+y),Facts.description(selected,bag),
				HORIZONTAL_ALIGNMENT_LEFT,570,24,3,Color("cedfe6"))
	if group == 6 and not expanded: _recipe()
	else: _stats(438.+y,reference)
	var price: int = bag.cost(selected) if group == 8 else bag.offer(selected)
	var meta := [Facts.mass(C.weight(selected)),"%d cr"%price,C.code(selected)]
	var x := 960.
	for word in meta:
		if x > 960.: draw_line(Vector2(x-24.,520.+y),Vector2(x-24.,538.+y),Color(COOL,.49),1.2)
		_txt(x,536+y,word,20,COOL,Ui.mono)
		x += Ui.tw(word,20,Ui.mono)+48.
	if expanded:
		_inspect()
		return
	_key(697,424,"Space","Inspect","inspect",false,21)
	if group in [6,8]:
		_key(960,609,"F","Assemble" if group == 6 else "Buy one","use",true)
		if group == 8:
			var note := "Resale   %d cr"%bag.offer(selected) if bag.vendor else "Visit a shop counter to buy."
			_txt(1142,608,note,22,COOL)
		return
	x = _key(960,609,"F",Facts.action(selected,bag),"use",true)
	if not bag.stock.has(selected):
		if other >= 0: x = _key(x,609,"C","Details" if compare else "Compare","compare")
		if not bag.vendor: _txt(x,608,"Visit a trade counter.",21,COOL)
		return
	if other >= 0: x = _key(x,609,"C","Details" if compare else "Compare","compare")
	elif C.group(selected) in [1,2,4]: x = _key(x,609,"Q","Stow" if bag.hand == selected else "Hold","hold")
	x = _key(x,609,"G","Place","place")
	if bag.vendor: _key(x,609,"T","Sell","sell")

func _stats(y: float,reference: Array):
	var x := 960.
	for j in stats.size():
		var field: Array = stats[j]
		var label: String = field[0]
		var value: String = field[3] if field.size() > 3 else str(field[1])
		_txt(x,y,label,23,COOL)
		_fit(x,y+48.,value,1528.-x,42,PAPER,Ui.cond)
		var end := x+Ui.tw(value,42,Ui.cond)
		if not field[2].is_empty():
			_txt(end+4.,y+48.,field[2],24,COOL)
			end += 5.+Ui.tw(field[2],24)
		if reference:
			var delta: float = field[1]-reference[j][1]
			var better := delta < 0. if label == "Interval" else delta > 0.
			var diff := ("+" if delta > 0. else "")+Facts.number(delta)
			_txt(end+10.,y+48.,diff,21,COOL if is_zero_approx(delta) else (Color("8de8c4") if better else WARN),Ui.body_m)
			end += Ui.tw(diff,21,Ui.body_m)+10.
		x = maxf(x+maxf(146.,Ui.tw(label,23)+43.),end+32.)

func _recipe():
	var plan: Dictionary = C.FORMULAE[selected]
	var x := 960.
	for id in plan:
		var count: int = bag.stock.get(id,0)
		_fit(x,438.,C.title(id),173.,22,COOL,Ui.body_m)
		_txt(x,483,"%d / %d"%[count,plan[id]],32,ICE if count >= plan[id] else WARN,Ui.cond)
		x += 191.

func _inspect():
	var bounds: Vector3 = bag.models.get_mesh(selected).get_aabb().size*1000.
	var dims := "%d × %d × %d mm"%[roundi(bounds.x),roundi(bounds.y),roundi(bounds.z)]
	_txt(960,645,dims,21,COOL,Ui.mono)
	if probe:
		_key(960,739,"E","Take","use",true)
		_key(1100,739,"Q","Hold","hold")
		_key(1232,739,"X","Next","next")
		if not bag.can_fit(selected): _txt(960,687,"Load limit reached",21,WARN)
	elif C.ARMS.has(selected) or C.ARMOR.has(selected):
		_fit(960,704,bag.combat.details(selected),565.,19,ICE,Ui.mono)
	if not probe:
		_key(960,770,"A","Previous","prev",false,21)
		_key(1130,770,"D","Next","next",false,21)

func _icon(id: int,center: Vector2,span: float,opacity: float):
	if not slots.has(id): return
	var cell: int = slots[id]
	var src := Rect2(cell%4*CELL,cell/4*CELL,CELL,CELL)
	var dst := Rect2(center-Vector2.ONE*span*.5,Vector2.ONE*span)
	draw_texture_rect_region(atlas.get_texture(),dst,src,Color(Color.WHITE,opacity))

# Use the moving slot itself for hit testing, even between redraws.
func _arc_slot(i: int) -> Rect2:
	var a := float(i)+slide
	var center := Vector2(800.+181.*a,732.-3.88*a*a)
	return Rect2(center-Vector2(87.,65.),Vector2(174.,131.))

func _carousel():
	if items.is_empty(): return
	var line := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(-40,41):
		var t := i*.025
		line.append(Vector2(800.+t*735.,812.-60.*t*t))
		colors.append(Color(ICE,.26*(1.-t*t)))
	draw_polyline_colors(line,colors,1.5,true)
	Ui.soft(self,Rect2(699.,692.,202.,146.),Color(ICE,.18),89.,89.,101.,44.)
	draw_line(Vector2(765,804),Vector2(835,804),ICE,2.,true)
	for i in range(-_radius(),_end()):
		var ndx := posmod(cursor+i,items.size())
		var id: int = items[ndx]
		var cmd := "slot"+str(cursor+i)
		var a := float(i)+slide
		var distance := absf(a)
		if distance >= 4.: continue
		var center := _arc_slot(i).get_center()
		var active := distance < .6
		var over := hover == cmd
		if over: center.y -= 6.
		var opacity := clampf(1.-.08*distance,.65,1.)*minf(1.,4.-distance)
		var span := 119.+clampf(1.-distance,0.,1.)*56.
		if C.ARMS.has(id) and not active: span += 23.
		_icon(id,center,span,opacity)
		var count: int = bag.stock.get(id,0)
		if count > 1: _txt(center.x+54.,center.y-35.,"×%d"%count,18,COOL,Ui.mono)
		if bag.enabled.has(id) or bag.hand == id:
			var p := center-Vector2(61.,42.)
			draw_polyline(PackedVector2Array([p+Vector2(-7.,0.),p+Vector2(-2.,6.),p+Vector2(7.,-8.)]),GOLD,3.,true)
		if over and i != 0:
			Ui.text(self,center-Vector2(118.,71.),C.title(id),20,ICE,Ui.body_m,HORIZONTAL_ALIGNMENT_CENTER,236.)
	if items.size() < 2: return
	for side in [-1.,1.]:
		var p := Vector2(800.+side*707.,731.)
		var cmd := "prev" if side < 0 else "next"
		buttons.append([Rect2(p-Vector2(41.,48.),Vector2(82.,96.)),cmd])
		draw_polyline(PackedVector2Array([p+Vector2(-9.*side,-13.),p+Vector2(4.*side,0.),p+Vector2(-9.*side,13.)]),
				ICE if hover == cmd else COOL,2.,true)

func _footer():
	if expanded:
		_key(74.,861.,"Esc","Back","exit",false,21)
		_txt(232,861,"Drag to rotate     /     Scroll to zoom",21,COOL)
	elif reading:
		_key(74.,861.,"Esc","Back","exit",false,21)
	elif group not in [6,7]:
		_key(74.,861.,"R","By name" if by_name else "Pack order","sort",false,20)
	elif group == 7:
		_txt(72.,861.,bag.combat.summary(),17,COOL,Ui.mono)
	if not expanded and not reading:
		if bag.vendor: _txt(1030.,861.,"Trading",19,ICE,Ui.body_m)
		_key(1390,861,"Esc","Back" if compare else "Close","exit",false,21)
		Ui.text(self,Vector2(1100.,861.),bag.sh._fmt(bag.sh.credits)+" cr",20,PAPER,Ui.mono,HORIZONTAL_ALIGNMENT_RIGHT,233.)
		if bag.boost > 0. and group != 7:
			_txt(311,861,"Sprint +8%%    %d s"%ceili(bag.boost),18,ICE,Ui.mono)
	var msg := "%02d  /  %02d"%[cursor+1,items.size()]
	var notice := status_t > 0. and not expanded and not reading
	if notice: msg = status
	Ui.text(self,Vector2(490.,861.),msg,21,ICE if notice else PAPER,Ui.body_m if notice else Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,620.)
