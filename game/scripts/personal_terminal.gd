extends "res://scripts/cargo_preview.gd"
## The on-foot terminal is a pack modal. World input, combat and the player
## camera remain suspended until the combiner has folded away.
signal closed
const SIZE := Vector2(880,690)
const RES := 1.5
const ICE := Color("99eaff")
const PEARL := Color("f5faff")
const MUTED := Color("b3ccdb")
const AMBER := Color("ffcb83")
const MODEL := Rect2(50,237,430,313)
var chart := preload("res://scripts/terminal_chart.gd").new()
var plan: Dictionary
var surface: SubViewport
var ink: Control
var glass: ShaderMaterial
var tracking_font: FontVariation
var panel := Rect2()
var tilt := .082
var pointer := Vector2.ZERO
var drift := Vector2.ZERO
var hover := ""
var elapsed := 0.
var deploy := 0.
var closing := false
var refresh := 0.
var cargo := false
var tab := 0.
var arrival := 0.
var rows: Array[Dictionary] = []
var selected := -1
var taken := {}
var dragging := false
var model: MeshInstance3D
var rotor := false
var inspect_time := 0.
var yaw := -.52
var pitch := 0.
var zoom := 1.
var note := ""
var note_time := 0.

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	plan = bag.guidance.snapshot(bag)
	tracking_font = FontVariation.new()
	tracking_font.base_font = Ui.body_m
	tracking_font.spacing_glyph = 2
	pointer = size*.5
	if DisplayServer.get_name()!="headless":
		surface = SubViewport.new()
		surface.size = Vector2i(SIZE*RES)
		surface.transparent_bg = true
		surface.disable_3d = true
		surface.gui_disable_input = true
		surface.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(surface)
		ink = Control.new()
		ink.size = SIZE*RES
		surface.add_child(ink)
		ink.draw.connect(_paint)
		var pane := TextureRect.new()
		pane.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pane.texture = surface.get_texture()
		pane.mouse_filter = MOUSE_FILTER_IGNORE
		glass = Mats.sm("terminal_glass")
		pane.material = glass
		add_child(pane)
		pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout()

func _layout() -> void:
	if size.x <= 0. or size.y <= 0.: return
	var k := minf(size.x/1540.,size.y/900.)
	var focus := (pointer/size*2.-Vector2.ONE).limit_length()
	drift = drift.lerp(focus,.12)
	var show := 1.-pow(1.-deploy,3.)
	var extent := SIZE*k*Vector2(.73+.27*show,.50+.50*show)
	var centre := Vector2(size.x*.655,size.y*.5)+k*(drift*5.+Vector2(62.,72.)*(1.-show))
	tilt = .084 + .018*drift.x + .004*sin(.86*elapsed)
	panel = Rect2(centre-extent*.5,extent)
	if glass:
		glass.set_shader_parameter("centre",centre/size)
		glass.set_shader_parameter("extent",extent/size)
		glass.set_shader_parameter("tilt",tilt)
		glass.set_shader_parameter("glint",-.044*drift.x+.021*drift.y)
		glass.set_shader_parameter("elapsed",elapsed)
		glass.set_shader_parameter("reveal",smoothstep(0.,1.,deploy))

func _process(dt: float) -> void:
	elapsed += dt
	deploy = move_toward(deploy,0. if closing else 1.,dt*(6.4 if closing else 2.8))
	if closing and deploy <= 0.:
		set_process(false)
		closed.emit()
		return
	tab = lerpf(tab,float(cargo),1.-exp(-dt*20.))
	arrival = minf(1.,arrival+dt*4.8)
	note_time -= dt
	_layout()
	refresh -= dt
	if refresh > 0. or not surface: return
	refresh = 1./36.
	if cargo and selected >= 0 and studio:
		if not dragging: inspect_time += dt
		stage.rotation.x = pitch
		spin.rotation = Vector3(0.,yaw+.25*sin(inspect_time*.77),PI*.5 if rotor else 0.)
		if rotor: model.rotation.y = inspect_time*.52
		spin.scale = Vector3.ONE*zoom*(.92+.08*arrival)
		studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	ink.queue_redraw()
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE

func _local_point(pos: Vector2) -> Vector2:
	var q := (pos-panel.get_center())/panel.size
	return (Vector2(q.x,(q.y+.009*q.x)/(1.+tilt*q.x))+Vector2(.5,.5))*SIZE

func _hit(pos: Vector2) -> String:
	var pt := _local_point(pos)
	if not Rect2(Vector2.ZERO,SIZE).has_point(pt): return "outside"
	if pt.y < 107.:
		if pt.x>752.: return "close"
		if pt.x>103. and pt.x<228.: return "route"
		if pt.x>=228. and pt.x<359.: return "cargo"
	if pt.y>576. and pt.x>550.: return "use"
	if cargo and selected >= 0:
		if MODEL.has_point(pt): return "model"
		if Rect2(507,472,69,68).has_point(pt): return "prev"
		if Rect2(664,472,69,68).has_point(pt): return "next"
	return ""

func handle(event: InputEvent) -> void:
	if closing: return
	if event is InputEventMouseMotion:
		pointer = event.position
		hover = _hit(pointer)
		if dragging:
			yaw += event.relative.x*.013
			pitch = clampf(pitch+event.relative.y*.011,-1.5,1.5)
	elif event is InputEventMouseButton:
		if not event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT: dragging = false
			return
		if event.button_index == MOUSE_BUTTON_RIGHT:
			closing = true
			return
		pointer = event.position
		hover = _hit(pointer)
		if event.button_index == MOUSE_BUTTON_LEFT:
			match hover:
				"outside","close": closing = true
				"route","cargo": _switch(hover=="cargo")
				"use": _action()
				"prev": _step(-1)
				"next": _step(1)
				"model": dragging = true
		elif cargo and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			if hover=="model": zoom = clampf(zoom-.1*step,.67,1.38)
			else: _step(step)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode if event.keycode else event.physical_keycode:
			KEY_J,KEY_ESCAPE: closing = true
			KEY_TAB: _switch(not cargo)
			KEY_LEFT,KEY_A: _step(-1)
			KEY_RIGHT,KEY_D: _step(1)
			KEY_E,KEY_ENTER,KEY_KP_ENTER: _action()
			KEY_I: _pack()

func _switch(to_cargo: bool) -> void:
	if to_cargo==cargo: return
	dragging = false
	cargo = to_cargo
	arrival = 0.
	refresh = 0.
	note_time = 0.
	bag.game.sfx.play("blip",-11.)
	if cargo and rows.is_empty(): _rebuild()
	if not cargo and studio: studio.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _step(delta: int) -> void:
	if not cargo:
		_switch(true)
	elif rows.size()>1:
		bag.game.sfx.play("blip",-12.)
		_select(posmod(selected+delta,rows.size()))

func _pack() -> void:
	var id: int = rows[selected].id if cargo and selected>=0 else -1
	set_process(false)
	closed.emit()
	bag._refresh()
	bag._open()
	if bag.menu.items.has(id): bag.menu._select(bag.menu.items.find(id))

func _rebuild(prefer := -1, token := "") -> void:
	bag._refresh()
	rows.clear()
	var choice := 0
	for slot in bag.nearby:
		if slot.has("locker"): continue
		if slot.token == (token if token!="" else bag.target.get("token","")): choice = rows.size()
		rows.append({"id":slot.id,"token":slot.token})
	for id in bag.stock:
		if id == prefer: choice = rows.size()
		rows.append({"id":id,"token":""})
	_select(choice if not rows.is_empty() else -1)

func _select(index: int) -> void:
	selected = index
	arrival = 0.
	refresh = 0.
	dragging = false
	note_time = 0.
	if selected < 0 or not surface: return
	if studio == null:
		_turntable(Vector2i(924,672),2.26)
		# Render the item before the parent viewport samples it for the
		# glass. Sibling viewports can otherwise show the last item for a frame.
		studio.reparent(surface)
		display_mat.set_shader_parameter("projection",true)
	for old in spin.get_children():
		old.hide()
		old.queue_free()
	var id: int = rows[index].id
	rotor = id==C.ROTOR
	inspect_time = 0.
	model = _mesh(spin,id,2.11 if rotor else 2.36)
	if rotor: _spindle()
	pitch = .51 if rotor else _pitch(id)
	yaw = .38 if rotor else -.52
	zoom = 1.

func _spindle() -> void:
	# Inspection jig only. The loose impeller and its pickup volume stay
	# unchanged. A fixed shaft and bearing behind the moving blades give
	# the player a scale reference when turning the assembly.
	var jig := preload("res://scripts/cargo_field_models.gd").new()
	jig.f = jig.F.new()
	jig.pin(jig.B,Vector3.DOWN*104.,Vector3.UP*244.,7.,7.,48)
	for y in [-103.,139.]:
		jig.rim(jig.G,Vector3.UP*y,Vector3.UP,7.,.75)
	for y in [-96.,-88.]:
		jig.band(jig.M,y,4.,23.,25.)
		jig.rim(jig.T,Vector3.UP*y,Vector3.UP,24.,1.)
	jig.band(jig.D,-92.,5.,21.)
	jig.band(jig.B,-84.,5.,15.,11.)
	jig.band(jig.B,-37.,34.,29.,64.)
	for y in [-36.,-18.,0.]:
		jig.band(jig.D,y-4.,5.,64.,70.)
		jig.rim(jig.M,Vector3.UP*y,Vector3.UP,68.,2.6)
		jig.rim(jig.T,Vector3.UP*(y-3.),Vector3.UP,65.,1.2)
	jig.rim(jig.S,Vector3.UP*24.,Vector3.UP,67.,1.4)
	jig.coat(jig.B)
	jig.f.turned(Vector3.ZERO,[Vector2(.070,.022),Vector2(.069,.032),
		Vector2(.067,.035),Vector2(.063,.035),Vector2(.061,.032),Vector2(.061,.025)],64)
	jig.rim(jig.S,Vector3.UP*35.,Vector3.UP,66.,1.15)
	jig.rim(jig.T,Vector3.UP*33.,Vector3.UP,62.,.8)
	jig.rim(jig.G,Vector3.UP*36.,Vector3.UP,11.,1.)
	jig.band(jig.D,140.,1.,6.)
	var mount := Kit.mi(spin,jig.f.mesh(),display_mat)
	mount.scale = model.scale
	mount.position = model.position

func _action() -> void:
	if not cargo:
		if plan.valid or bag.guidance.tracked:
			bag.guidance.tracked = not bag.guidance.tracked
			bag.game.sfx.play("lock",-8.)
			refresh = 0.
		return
	if selected < 0: return
	var row := rows[selected]
	var id: int = row.id
	var count: int = bag.stock.get(id,0)
	if row.token!="":
		bag.locked = row.token
		bag.cycle = 2.65
		bag._collect(false,row.token)
		if bag.stock.get(id,0) > count:
			taken[id] = taken.get(id,0)+1
			_rebuild(id)
			return
	elif taken.get(id,0)>0:
		bag._place(id)
		if bag.stock.get(id,0)<count:
			taken[id] -= 1
			var drop: Dictionary = bag.groups["drop/"+str(bag.next_drop)]
			_rebuild(-1,drop.slots[0].token)
			return
	else:
		_pack()
		return
	note = bag.banner
	note_time = 3.

func _caps(at: Vector2, text: String, font_size: int, color: Color) -> void:
	Ui.text(ink,at,text.to_upper(),font_size,color,tracking_font,HORIZONTAL_ALIGNMENT_LEFT,-1.,.13)

func _header() -> void:
	ink.draw_colored_polygon([Vector2(47,42),Vector2(90,42),Vector2(84,49),Vector2(53,49)],Color("e7fbff"))
	ink.draw_colored_polygon([Vector2(56,53),Vector2(81,53),Vector2(75,60),Vector2(62,60)],ICE)
	ink.draw_colored_polygon([Vector2(65,63),Vector2(73,63),Vector2(69,69)],Color("4dacce"))
	_caps(Vector2(130,65),"Route",22,PEARL if not cargo or hover=="route" else MUTED)
	_caps(Vector2(254,65),"Cargo",22,PEARL if cargo or hover=="cargo" else MUTED)
	var c := Vector2(801,56)
	for d in [Vector2(7,7),Vector2(-7,7)]:
		ink.draw_line(c-d,c+d,PEARL if hover=="close" else MUTED,2.,true)
	for y in [108.,578.]:
		ink.draw_line(Vector2(48,y),Vector2(830,y),Color(ICE,.32),1.,true)
	var mark := Vector2(130.+124.*tab,108.)
	var width := lerpf(79.,84.,tab)
	Ui.soft(ink,Rect2(mark-Vector2(21,11),Vector2(width+42,22)),Color(ICE,.14),20,20,10,10)
	ink.draw_line(mark,mark+Vector2(width,0),ICE,2.3,true)

func _title(section: String, title: String) -> void:
	_caps(Vector2(48,166),section,17,ICE)
	var font_size := 46
	while Ui.tw(title,font_size,Ui.body)>779. and font_size>19: font_size-=1
	Ui.text(ink,Vector2(47,227),title,font_size,PEARL,Ui.body)

func _footer(info: String, action: String, key := "") -> void:
	_caps(Vector2(48,640),info,19,MUTED)
	if action.is_empty(): return
	var x := 830.-Ui.tw(action.to_upper(),22,tracking_font)
	var color := PEARL if hover=="use" else AMBER
	if key.is_empty():
		Ui.diamond(ink,Vector2(x-29,633),8.5,color,true)
	else:
		Ui.keycap(ink,Vector2(x-49,633),key,1.15,color)
	_caps(Vector2(x,641),action,22,color)

func _cargo_page() -> void:
	var weight := "%.2f kg"%(bag.weight()*.001)
	if selected<0:
		_title("Cargo","No items in reach")
		_footer(weight,"")
		return
	var row := rows[selected]
	var id: int = row.id
	var nearby: bool = row.token!=""
	var category := "Nearby" if nearby else "In pack   /   %d"%bag.stock.get(id,0)
	_title(category,C.title(id))
	Ui.soft(ink,MODEL,Color(ICE,.074),180,180,135,135)
	if rotor:
		var axis := stage.basis*spin.basis*Vector3.UP
		var d := Vector2(axis.x,-axis.y).normalized()
		d *= 211./maxf(1.,absf(d.y)*1.42)
		ink.draw_dashed_line(MODEL.get_center()-d,MODEL.get_center()+d,Color(ICE,.53),1.3,9.)
	ink.draw_texture_rect(studio.get_texture(),MODEL,false)
	Ui.text(ink,Vector2(522,355),C.code(id),23,ICE,Ui.mono)
	Ui.text(ink,Vector2(521,408),"%d g"%C.weight(id),28,PEARL,Ui.mono)
	Ui.text(ink,Vector2(521,459),"%d cr"%bag.offer(id),28,PEARL,Ui.mono)
	if rows.size()>1:
		for dir in [-1.,1.]:
			var pos := Vector2(620.+dir*88.,506)
			var col := PEARL if hover==("prev" if dir<0. else "next") else MUTED
			ink.draw_polyline([pos+Vector2(-dir*6.,-7),pos,pos+Vector2(-dir*6.,7)],col,2.,true)
		Ui.text(ink,Vector2(550,512),"%02d / %02d"%[selected+1,rows.size()],17,MUTED,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,140.)
	if note_time>0.:
		Ui.text(ink,Vector2(51,555),note,19,AMBER,Ui.body_m)
	if nearby: _footer(weight,"Take","E")
	elif taken.get(id,0)>0: _footer(weight,"Put back","E")
	else: _footer(weight,"Backpack","I")

func _paint() -> void:
	ink.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*RES)
	_header()
	ink.draw_set_transform(Vector2(0.,12.*(1.-arrival)*(1.-arrival))*RES,0.,Vector2.ONE*RES)
	if cargo:
		_cargo_page()
	else:
		_title(plan.title,plan.action)
		chart.paint(ink,bag,plan,elapsed,drift)
		var label := "Stop tracking" if bag.guidance.tracked else "Track route"
		_footer(plan.address,label if plan.valid or bag.guidance.tracked else "")
