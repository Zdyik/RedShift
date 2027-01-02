extends Control
## A printed relief chart with a single survey marker in world coordinates.
signal close_requested()
const Atlas = preload("atlas.gd")
const Type = preload("rail_type.gd")
const PAPER_GRAIN = preload("res://assets/surfaces/rough_linen_diff_1k.jpg")
const INK := Color("102428")
const PAPER := Color("f8e4bc")
const GOLD := Color("d9ae6e")
const PALE := Color("b0c5b9")
const RUST := Color("bd5b36")
const CHART_SIZE := 448
const ARRIVAL := preload("prints/br_arrival.png")
const ROWS := 8
var atlas: Atlas
var loading := true
var progress := 0.
var show_map := false
var waypoint := -1
var city := 0
var town := true
var player_pos := Vector2.ZERO
var heading := 0.
var shown := 0.
var door_hint := ""
var serif: Font = Type.BOOK
var text: Font = preload("res://assets/fonts/ui.ttf")
var chart: Texture2D
var sheet := Image.create_empty(CHART_SIZE,CHART_SIZE,false,Image.FORMAT_RGB8)
var row := 0
var grain := RandomNumberGenerator.new()
var paper := Rect2()
var slots: Array[Rect2] = []
var hover := -1

func _ready() -> void:
	grain.seed = 1839
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS

func _process(dt: float) -> void:
	if not loading and not show_map: shown = maxf(0.,shown-dt)

func mark(id: int) -> void:
	waypoint = -1 if waypoint==id else id
	queue_redraw()

func _bearing(centre: Vector2) -> void:
	var delta := atlas.stops[waypoint]-player_pos
	var metres := delta.length()
	var distance := "%.1f km"%(metres/1000.) if metres>=1000. else "%d m"%roundi(metres)
	var name_pos := centre-Vector2(67.,0.)
	draw_rect(Rect2(centre-Vector2(265.,31.),Vector2(214.,62.)),Color(INK,.78))
	draw_rect(Rect2(centre-Vector2(54.,31.),Vector2(3.,62.)),GOLD)
	var title: String = Atlas.NAMES[waypoint]
	var label := distance if metres>12. else "Arrived"
	_type(name_pos-Vector2(serif.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x,2.),title,19,PAPER,true)
	_type(name_pos+Vector2(-text.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x,20.),label,16,GOLD)
	if metres<=12.: return
	var d := delta.normalized().rotated(-heading)
	var side := d.orthogonal()*6.
	var tip := centre+d*44.
	var base := centre+d*31.
	draw_colored_polygon(PackedVector2Array([tip,base-side,base+side]),GOLD)
	draw_polyline(PackedVector2Array([base-side,tip,base+side]),INK,1.6,true)

func _type(p: Vector2, s: String, pt: int, c: Color, title := false, centre := false, on_paper := false) -> void:
	var face: Font = Type.TITLE if title and pt>=40 else (serif if title else text)
	if centre: p.x -= face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*.5
	if on_paper:
		# The surveyor left a narrow reserve in the wash behind the type.
		# The final fibre pass crosses labels, rails and topography together.
		draw_string_outline(face,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color(PAPER,.94))
		draw_string_outline(face,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,1,Color(c,.43))
	draw_string(face,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func _rose(p: Vector2, r: float, rotation_angle: float) -> void:
	draw_circle(p,r,Color(INK,.85),true,-1,true)
	for a in [r,r-5.]: draw_arc(p,a,0,TAU,64,GOLD,1.,true)
	for i in 24:
		var v := Vector2.UP.rotated(i*TAU/24.)
		draw_line(p+v*(r-2.),p+v*(r-(8. if i%3==0 else 4.)),GOLD,1.,true)
	var n := Vector2.UP.rotated(rotation_angle)
	var e := n.orthogonal()*r*.145
	for signum in [-1.,1.]:
		draw_colored_polygon(PackedVector2Array([p+e,p+n*r*.75*signum,p-e,p]),PAPER if signum<0 else RUST)
	draw_circle(p,2.7,GOLD,true,-1,true)

func _draw() -> void:
	if loading:
		var p := size*.5
		var source := ARRIVAL.get_size()
		var span := source*maxf(size.x/source.x,size.y/source.y)
		draw_texture_rect(ARRIVAL,Rect2(p-span*.5,span),false)
		draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.33))
		_rose(p-Vector2(0,110),39.,PI*.25)
		_type(p+Vector2(0,-21),"P L A N E T      /      I I I",18,GOLD,true,true)
		_type(p+Vector2(0,50),"Brumere",54,PAPER,true,true)
		draw_line(p+Vector2(-144,102),p+Vector2(144,102),Color("4d605c"),2.)
		draw_line(p+Vector2(-144,102),p+Vector2(288*progress-144,102),GOLD,2.)
	elif show_map: _map()
	else:
		var place := city
		for i in range(5,atlas.stops.size()):
			if player_pos.distance_to(atlas.stops[i])<300.: place = i
		var district: String = Atlas.TITLES[place] if place>=5 or town else "Outskirts"
		draw_rect(Rect2(38,37,314,76),Color(INK,.78))
		draw_rect(Rect2(38,37,3,76),GOLD)
		_type(Vector2(59,71),Atlas.NAMES[place],25,PAPER,true)
		_type(Vector2(59,96),district.to_upper(),13,GOLD,true)
		draw_line(Vector2(273,55),Vector2(273,95),Color(GOLD,.38),1.)
		_type(Vector2(311,81),"M  Map",15,PALE,false,true)
		var compass := Vector2(size.x-74,74)
		_rose(compass,34,-heading)
		if waypoint>=0: _bearing(compass)
		if not door_hint.is_empty():
			var p:=Vector2(size.x*.5,size.y-72.)
			var width:=serif.get_string_size(door_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+44.
			draw_rect(Rect2(p-Vector2(width*.5,30.),Vector2(width,45.)),Color(INK,.85))
			draw_line(p-Vector2(width*.5,30.),p+Vector2(width*.5,-30.),Color(GOLD,.78),1.5)
			_type(p,door_hint,20,PAPER,true,true)
		elif shown>0:
			var a := minf(shown,1.)
			var p := Vector2(size.x*.5,size.y-57)
			draw_rect(Rect2(p-Vector2(330,28),Vector2(660,43)),Color(INK,a*.8))
			_type(p,"WASD  Move    Shift  Sprint    V  View    Hold C  Submerge    G  Survey    M  Map",16,Color(PAPER,a),false,true)

func strips_left() -> int:
	return ceili(float(CHART_SIZE-row)/ROWS)

# Draw the survey in strips during initial planet entry. Opening the map later
# only draws the cached sheet, lines, pins and current player position.
func draw_strip() -> void:
	var end := mini(row+ROWS,CHART_SIZE)
	for j in range(row,end):
		var last := 0.
		for i in CHART_SIZE:
			var p := (Vector2(i,j)/CHART_SIZE-Vector2.ONE*.5)*Atlas.LIMIT*2.
			var land := atlas.sample(p)
			var h := land.x
			var tone := Color("e0c898").lerp(Color("817761"),smoothstep(10.,345.,h))
			var shade := clampf((h-last)*.00165,-.19,.19)
			if land.z>.5: tone = Color("b18a67") if (i+j)%3 else Color("cfac86")
			elif h<0.: tone = Color("527e7c")
			elif fposmod(h,64.)<4.: tone = tone.darkened(.093)
			sheet.set_pixel(i,j,tone*(1.+shade+grain.randf_range(-.046,.046)))
			last = h
	row = end
	if row==CHART_SIZE:
		chart = ImageTexture.create_from_image(sheet)
		sheet = null

func _project(p: Vector2) -> Vector2:
	return paper.get_center()+p*paper.size.x/(2.*Atlas.LIMIT)

func _map() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b1d20f8"))
	var span := minf(size.y-126.,size.x-620.)
	var x := (size.x-span-478.)*.5
	var corner := Vector2(x,(size.y-span)*.5)
	paper = Rect2(corner+Vector2(478,0),Vector2.ONE*span)
	draw_texture_rect(chart,paper,false)
	draw_rect(paper,Color(PAPER,.114))
	for j in range(1,8):
		var d := span*j/8.
		draw_line(paper.position+Vector2(d,0),paper.end+Vector2(d-span,0),Color(INK,.23),1.)
		draw_line(paper.position+Vector2(0,d),paper.end+Vector2(0,d-span),Color(INK,.23),1.)
	for width in [5.,2.]:
		for i in atlas.routes.size():
			var line := PackedVector2Array()
			var pts := atlas.routes[i]
			for j in range(0,pts.size(),16): line.append(_project(pts[j]))
			line.append(_project(pts[-1]))
			draw_polyline(line,INK if width>3. else (RUST if i<=2 or i>=7 else PAPER),width,true)
	draw_rect(paper.grow(5),GOLD,false,1.)
	draw_rect(paper.grow(10),Color(GOLD,.47),false,1.)
	_rose(paper.position+Vector2(span-52,53),30,0.)
	_type(corner+Vector2(0,18),"B R U M E R E     •     I I I",18,GOLD,true)
	_type(corner+Vector2(297,18),"P   Flight",17,GOLD,true)
	_type(corner+Vector2(-2,89),"Railway Guide",47,PAPER,true)
	draw_line(corner+Vector2(0,122),corner+Vector2(400,122),GOLD,1.)
	slots.clear()
	for i in atlas.stops.size():
		var step := (span-228.)/9.
		var pos := corner+Vector2(0,161.+i*step)
		var col := GOLD if hover==i or waypoint==i else PAPER
		slots.append(Rect2(pos-Vector2(0,23),Vector2(406,step-2.)))
		if hover==i: draw_rect(slots.back(),Color(GOLD,.11))
		if waypoint==i:
			draw_rect(Rect2(pos-Vector2(10.,18.),Vector2(3.,40.)),GOLD)
		_type(pos+Vector2(4,7),"%02d"%(i+1),16,GOLD,true)
		_type(pos+Vector2(49,0),Atlas.NAMES[i],25,col,true)
		_type(pos+Vector2(49,20),Atlas.TITLES[i],15,PALE)
		var km := "%.1f km"%(player_pos.distance_to(atlas.stops[i])/1000.)
		_type(pos+Vector2(398-text.get_string_size(km,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,7),km,17,col)
		var pin := _project(atlas.stops[i])
		var offset: Vector2 = [Vector2(-9,-22),Vector2(0,-22),Vector2(0,-22),Vector2(0,-22),Vector2(0,-22),
			Vector2(-18,34),Vector2(62,34),Vector2(0,-17),Vector2(0,34)][i]
		draw_circle(pin,10. if i<5 else 6.,INK,true,-1,true)
		draw_circle(pin,6. if i<5 else 3.,RUST if i<5 else GOLD,true,-1,true)
		if waypoint==i:
			draw_arc(pin,16.,0,TAU,40,INK,5.,true)
			draw_arc(pin,16.,0,TAU,40,GOLD,2.5,true)
		elif hover==i: draw_arc(pin,16.,0,TAU,36,RUST,2.,true)
		var ink := Color("702113") if hover==i or waypoint==i else Color("261d14")
		_type(pin+offset,Atlas.NAMES[i],24 if i<5 else 18,ink,true,true,true)
	draw_texture_rect(PAPER_GRAIN,paper,false,Color(1.,.94,.83,.086))
	var me := _project(player_pos)
	draw_arc(me,13.,0,TAU,40,PAPER,3.,true)
	draw_line(me,me+Vector2.UP.rotated(heading)*21.,INK,3.,true)
	draw_circle(me,4.,PAPER,true,-1,true)
	_type(corner+Vector2(0,span-44),"Click or use 1–9 to toggle a pin    ·    M / Esc to close",16,PAPER)
	_type(corner+Vector2(0,span-5),"8 km per square     /     Straight-line distances",16,GOLD)

func _hit(p: Vector2) -> int:
	for i in slots.size():
		if slots[i].has_point(p) or p.distance_to(_project(atlas.stops[i]))<13.: return i
	return -1

func _gui_input(e: InputEvent) -> void:
	if loading or not show_map: return
	if e is InputEventMouseMotion:
		hover = _hit(e.position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover>=0 else Control.CURSOR_ARROW
		queue_redraw()
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT: close_requested.emit()
		if e.button_index==MOUSE_BUTTON_LEFT:
			var id := _hit(e.position)
			if id>=0: mark(id)
