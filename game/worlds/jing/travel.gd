extends Control
## The survey map is derived from the same river beds and elevation field as
## the playable land. Bake it in strips during planet arrival, never in _draw().
signal chosen(key: Vector2i)
signal close_requested()
const Atlas = preload("atlas.gd")
const Peaks = preload("peak_sites.gd")
const IVORY := Color("fff2d5")
const GOLD := Color("e8c38c")
const RED := Color("b63a24")
const DARK := Color("14241f")
const VEIL := Color("0d1e20db")
const INVALID := Vector2i(99,99)
const WARDS := ["绛京正殿","澄江水市","雁回校场"]
const BEARINGS := ["北","东北","东","东南","南","西南","西","西北"]
const RES := 432
const STRIP_ROWS := 6
var atlas: Atlas
var loading := true
var progress := 0.0
var show_map := false
var here := Vector2i.ZERO
var _hover_peak := -1
var _peak_slots: Array[Rect2] = []
var _hover_vale := -1
var _vale_slots: Array[Rect2] = []
var hover := INVALID:
	set(value):
		hover=value
		_hover_peak=-1
		_hover_vale=-1
var in_town := true
var player_pos := Vector2.ZERO
var heading := 0.0
var marker := Vector2.INF
var marker_name := ""
var chinese := SystemFont.new()
var text_face := SystemFont.new()
var relief: Texture2D
var _chart := Image.create(RES,RES,false,Image.FORMAT_RGB8)
var _history := PackedFloat32Array()
var _next_row := 0
var paper := Rect2()
var zoom := 1.0
var focus := Vector2.ZERO
var shown := 0.0
var slots: Array[Rect2] = []
var hint := ""
var mode := "foot"
var landmark := ""
var note := ""
var note_time := 0.
const ICONS := {"horse": preload("materials/compass.svg"),"boat": preload("materials/anchor.svg"),
	"sword": preload("materials/wind.svg"), "kite": preload("materials/feather.svg")}

func notify(message: String) -> void:
	note = message
	note_time = 3.2

func _altitude(i:int)->String:
	return "高出%s地面 %d 米" % [Atlas.TITLES[i],roundi(Peaks.vale_entry(i).y)]

func mark_vale(i:int)->void:
	mark(Peaks.vale_mark(atlas,i),Peaks.VALE_NAMES[i])
	if marker.is_finite():notify("已标记  %s    %s" % [marker_name,_altitude(i)])

func mark(point: Vector2, title: String) -> void:
	if point == marker:
		marker = Vector2.INF
		marker_name = ""
		notify("已取消标记")
	else:
		marker = point
		marker_name = title
		notify("已标记  " + title + ("    R  御剑接近山门" if title in Peaks.NAMES else ""))
	queue_redraw()

func _bearing(delta: Vector2) -> String:
	var dist := delta.length()
	if dist < 1.: return "标记点  ·  0 m"
	var sector := posmod(roundi(Vector2.UP.angle_to(delta)*4./PI),8)
	var length_text := "%.0f m" % dist if dist < 1000. else "%.2f km" % (dist*.001)
	return BEARINGS[sector] + "  ·  " + length_text

func _guide(compass: Vector2) -> void:
	var delta := marker-player_pos
	var text := compass-Vector2(248,4)
	_label(text,marker_name,24,GOLD,true,false,true)
	_label(text+Vector2(0,23),_bearing(delta),16,IVORY,false,false,true)
	var vale:=Peaks.VALE_NAMES.find(marker_name)
	if vale>=0:_label(text+Vector2(0,45),_altitude(vale),15,GOLD,false,false,true)
	if delta.length_squared() < 1.: return
	var ray := delta.normalized().rotated(-heading)
	var wing := ray.orthogonal()*7.
	var tip := compass+ray*61.
	draw_colored_polygon(PackedVector2Array([tip,tip-ray*13.+wing,tip-ray*9.,tip-ray*13.-wing]),GOLD)

func _ready() -> void:
	_history.resize(RES)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	chinese.font_names = PackedStringArray(["KaiTi","STKaiti","Noto Serif CJK SC","SimSun"])
	text_face.font_names = PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","SimHei"])
	chinese.allow_system_fallback = true
	text_face.allow_system_fallback = true

func reveal() -> void:
	shown = 7.0
	note_time = 0.
	hover = INVALID
	zoom = 1.0
	focus = Vector2.ZERO
	queue_redraw()

func _process(dt: float) -> void:
	if not loading and not show_map and shown > 0: shown = maxf(0, shown - dt)
	if note_time > 0.: note_time = maxf(0.,note_time-dt)

func _label(at: Vector2, words: String, px: int, ink: Color, brush := false, centre := false, outline := false) -> void:
	var font := chinese if brush else text_face
	if centre: at.x -= font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x * .5
	if outline: draw_string_outline(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(0.035,.07,.075,ink.a * .64))
	draw_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func _draw() -> void:
	if atlas == null: return
	var place: String = atlas.sites[here].title
	if loading:
		draw_rect(Rect2(Vector2.ZERO,size), DARK)
		var mid := size * .5
		_label(mid + Vector2(0,-79),"第  二  行  星     /     镜  岚",17,GOLD,false,true)
		_label(mid + Vector2(0,9),place if landmark.is_empty() else landmark,64,IVORY,true,true)
		draw_line(mid + Vector2(-138,64),mid + Vector2(138,64),Color("445854"),2.)
		draw_line(mid + Vector2(-138,64),mid + Vector2(276*progress-138,64),GOLD,2.)
	elif show_map:
		_map()
	else:
		var seal := Vector2(40,40)
		draw_rect(Rect2(seal,Vector2(31,54)),RED)
		draw_rect(Rect2(seal+Vector2(3,3),Vector2(25,48)),Color("ffdcb1"),false,1.0)
		_label(seal+Vector2(15.5,23),"镜",19,IVORY,true,true)
		_label(seal+Vector2(15.5,44),"岚",19,IVORY,true,true)
		var title := place if in_town else place + "郊外"
		_label(seal+Vector2(46,27),title if landmark.is_empty() else landmark,32,IVORY,true,false,true)
		var to: Vector2 = atlas.sites[here].pos - player_pos
		var sub := "山  河  志     M" if in_town else "距此地  %.0f m" % to.length()
		if not landmark.is_empty(): sub = place+"   ·   山河志  M"
		_label(seal+Vector2(48,51),sub,15,IVORY,false,false,true)
		var compass := Vector2(size.x-73,70)
		draw_arc(compass,24,0,TAU,48,Color("16282588"),4.0,true)
		draw_arc(compass,24,0,TAU,48,IVORY,1.0,true)
		var north := Vector2.UP.rotated(-heading)
		draw_colored_polygon(PackedVector2Array([compass+north*22,compass+north.orthogonal()*5,
			compass-north*6,compass-north.orthogonal()*5]),RED)
		_label(compass+north*37+Vector2(0,6),"北",17,IVORY,true,true,true)
		if marker.is_finite(): _guide(compass)
		if note_time > 0.:
			_label(Vector2(size.x*.5,size.y-104),note,24,Color(IVORY,minf(note_time*2.,1.)),true,true,true)
		if not hint.is_empty() and mode in ICONS:
			draw_texture_rect(ICONS[mode],Rect2(41,size.y-73,26,26),false,GOLD)
			_label(Vector2(81,size.y-53),hint,18,IVORY,false,false,true)
		elif shown > 0:
			var tip := "WASD  行走    H  骑马    B  行舟    R  御剑    K  纸鸢    N  时辰    G  俯瞰    M  山河志"
			_label(Vector2(size.x*.5,size.y-52),tip,19,Color(IVORY,minf(shown,1.)),false,true,true)

func _project(p: Vector2) -> Vector2:
	return paper.get_center() + (p-focus) * paper.size.x * zoom / (2 * Atlas.LIMIT)

func _unproject(p: Vector2) -> Vector2:
	return focus + (p-paper.get_center()) * (2 * Atlas.LIMIT) / (paper.size.x * zoom)

func _paths() -> void:
	var roads := PackedVector2Array()
	var extent := Atlas.LIMIT / zoom
	for route in atlas.routes:
		var d := (route[0]-focus).abs()
		if maxf(d.x,d.y)>extent+3100: continue
		for j in range(1,route.size()):
			var a := _project(route[j-1])
			var b := _project(route[j])
			if paper.has_point(a) and paper.has_point(b):
				roads.append(a)
				roads.append(b)
	if roads.size()>0: draw_multiline(roads,Color("8f5e37bb"),1.34,true)

# At full atlas scale the three gates would sit on their neighbouring
# cities. From 2x, draw each label on the side facing away from the city.
func _peak_tags() -> Dictionary:
	var tags:={}
	if zoom<=1.: return tags
	for i in Peaks.NAMES.size():
		var p:=_project(Peaks.mark(atlas,i))
		if not paper.grow(-9.).has_point(p): continue
		var width:=chinese.get_string_size(Peaks.NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+10.
		var town:=_project(atlas.sites[Atlas.CITIES[i]].pos)
		var margin:=chinese.get_string_size(Atlas.TITLES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,23).x*.5+10.
		var x:=maxf(p.x+16.,town.x+margin) if p.x>town.x else minf(p.x-16.,town.x-margin)-width
		var y:=p.y-13.
		if x<paper.position.x or x+width>paper.end.x:
			x=clampf(x,paper.position.x,paper.end.x-width)
			y=p.y+14. if p.y<paper.position.y+44. else p.y-42.
		tags[i]=Rect2(x,clampf(y,paper.position.y,paper.end.y-26.),width,26.)
	return tags

func _mountain(i:int, tag:Rect2) -> void:
	var p:=_project(Peaks.mark(atlas,i))
	var ink:=IVORY if _hover_peak==i else GOLD
	draw_circle(p,9.,DARK,true,-1,true)
	draw_polyline(PackedVector2Array([p+Vector2(-6,3),p+Vector2(-2,-5),
		p+Vector2(1,1),p+Vector2(3,-3),p+Vector2(6,3)]),ink,1.9,true)
	_label(tag.get_center()+Vector2(0,7),Peaks.NAMES[i],19,ink,true,true,true)

func _map() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),VEIL)
	var span := minf(size.y-142, size.x-518)
	paper = Rect2(Vector2((size.x-span+378)*.5,(size.y-span)*.5),Vector2.ONE*span)
	var left := paper.position - Vector2(382,0)
	var rect := Rect2(_unproject(paper.position)/(2*Atlas.LIMIT)+Vector2(.5,.5), Vector2.ONE/zoom)
	draw_texture_rect_region(relief,paper,Rect2(rect.position*relief.get_size(),rect.size*relief.get_size()))
	if zoom > 1: _paths()
	draw_rect(paper.grow(6),GOLD,false,1.0)
	draw_rect(paper.grow(10),Color("af9e7666"),false,1.0)
	_label(left+Vector2(0,51),"镜岚山河志",53,IVORY,true)
	_label(left+Vector2(2,95),"三城    /    九百五十八处乡聚    /    纵横六十四公里",15,GOLD)
	draw_line(left+Vector2(0,120),left+Vector2(328,120),Color("c9b0878d"),1.0)
	var entry := ["宫阙与重楼","长桥与水榭","山门与烽台"]
	slots.clear()
	for i in 3:
		var anchor := left + Vector2(0, 174+i*62)
		var k: Vector2i = Atlas.CITIES[i]
		slots.append(Rect2(anchor-Vector2(0,41),Vector2(324,59)))
		_label(anchor+Vector2(3,-4),"0%d" % (i+1),16,GOLD)
		_label(anchor+Vector2(51,0),Atlas.TITLES[i],32,GOLD if hover == k else IVORY,true)
		_label(anchor+Vector2(194,-4),entry[i],17,IVORY)
	var tags:=_peak_tags()
	for k: Vector2i in atlas.sites:
		var site: Dictionary = atlas.sites[k]
		var p := _project(site.pos)
		if site.city >= 0 or not paper.has_point(p): continue
		draw_circle(p,1.65 if zoom == 1 else 3.25,DARK,true,-1,true)
		if zoom >= 4 and paper.grow(-26).has_point(p) and k != hover:
			var clear:=true
			for i:int in tags:
				if tags[i].intersects(Rect2(p-Vector2(26,26),Vector2(52,23))):
					clear=false
					break
			if clear: _label(p + Vector2(0,-8),site.title,15,DARK,true,true)
	for k: Vector2i in Atlas.CITIES:
		var site: Dictionary = atlas.sites[k]
		var p := _project(site.pos)
		if not paper.has_point(p): continue
		draw_circle(p,8,IVORY)
		draw_rect(Rect2(p - Vector2.ONE*5,Vector2.ONE*10),RED)
		_label(p+Vector2(0,-10),site.title,23,IVORY,true,true,true)
	for i:int in tags: _mountain(i,tags[i])
	var cursor := _project(player_pos)
	if marker.is_finite():
		var pin := _project(marker)
		if paper.has_point(pin):
			if paper.has_point(cursor): draw_line(cursor,pin,RED,1.6,true)
			draw_arc(pin,13,0,TAU,32,IVORY,5.,true)
			draw_arc(pin,13,0,TAU,32,RED,2.5,true)
			draw_circle(pin,3.6,RED)
	if paper.has_point(cursor):
		draw_arc(cursor,10,0,TAU,32,Color("fff8d8"),4.,true)
		draw_arc(cursor,10,0,TAU,32,Color("157171"),2.,true)
		var facing := Vector2.UP.rotated(heading)
		draw_line(cursor+facing*10,cursor+facing*18,Color("157171"),3.0,true)
	var target := here if hover == INVALID else hover
	var dest: Dictionary = atlas.sites[target]
	var selected:=hover!=INVALID or _hover_peak>=0 or _hover_vale>=0
	var point:Vector2=Peaks.mark(atlas,_hover_peak) if _hover_peak>=0 else dest.pos
	var title:String=Peaks.NAMES[_hover_peak] if _hover_peak>=0 else dest.title
	if _hover_vale>=0:
		point=Peaks.vale_mark(atlas,_hover_vale)
		title=Peaks.VALE_NAMES[_hover_vale]
	var pt := _project(point)
	if selected and paper.has_point(pt):
		if paper.has_point(cursor) and point != marker: draw_line(cursor,pt,DARK,1.2,true)
		draw_arc(pt,11 if _hover_peak>=0 else 9,0,TAU,28,RED,2.0,true)
		if _hover_peak<0 and (_hover_vale>=0 or dest.city < 0):
			var label := (pt+Vector2(0,-14)).clamp(paper.position+Vector2(33,23),paper.end-Vector2(32,12))
			if _hover_vale>=0:label.y=minf(paper.end.y-6.,pt.y+33.)
			_label(label,title,21,IVORY,true,true,true)
	var extra := left + Vector2(0,336)
	_label(extra,"6  太虚宫    7  青窑埠    8  问剑崖",17,GOLD)
	_label(extra+Vector2(0,31),"9  金穗梯田    0  千愿古树    J  听雨榕谷",17,GOLD)
	draw_line(extra+Vector2(0,52),extra+Vector2(328,52),Color("c9b0878d"),1.0)
	_peak_slots.clear()
	for i in Peaks.NAMES.size():
		var pos:=extra+Vector2(115*i,84)
		_peak_slots.append(Rect2(pos-Vector2(0,26),Vector2(103,36)))
		_label(pos,OS.get_keycode_string(Peaks.KEYS[i]),16,GOLD)
		_label(pos+Vector2(20,1),Peaks.NAMES[i],19,GOLD if _hover_peak==i else IVORY,true)
	_vale_slots.clear()
	for i in Peaks.VALE_NAMES.size():
		var pos:=extra+Vector2(115*i,121)
		_vale_slots.append(Rect2(pos-Vector2(0,26),Vector2(103,36)))
		_label(pos,OS.get_keycode_string(Peaks.VALE_KEYS[i]),16,GOLD)
		_label(pos+Vector2(20,1),Peaks.VALE_NAMES[i],19,GOLD if _hover_vale==i else IVORY,true)
	var vale:=_hover_vale if selected else Peaks.VALE_NAMES.find(marker_name)
	var tip:=_altitude(vale) if vale>=0 else "放大地图查看宗门"
	_label(extra+Vector2(0,151),"R  御剑   ·   "+tip,16,GOLD)
	if span >= 717:
		_label(extra+Vector2(0,186),"V 第一人称   长按 C 看水下   F 问候   N 时辰",16,IVORY)
		_label(extra+Vector2(0,215),"H  骑马    B  行舟    R  御剑    K  纸鸢",16,IVORY)
	var info := left + Vector2(0,maxf(514,span-144))
	var pinned := not selected and marker.is_finite()
	var caption := "已标" if pinned else "所在"
	if selected: caption = "取消" if point == marker else "标记"
	_label(info,caption,17,GOLD)
	_label(info+Vector2(54,4),marker_name if pinned else title,28,IVORY,true)
	_label(info+Vector2(186,0),_bearing((marker if pinned else point)-player_pos),16,IVORY)
	_label(info+Vector2(0,54),"滚轮缩放   ·   点选标记   ·   再选取消",17,IVORY)
	var ward: String = WARDS[atlas.sites[here].style]
	_label(info+Vector2(0,90),"4  澄江长桥   ·   5  " + ward,17,IVORY)
	_label(info+Vector2(0,126),"P  航线   ·   G  俯瞰   ·   F1  隐藏   ·   M  返回",16,GOLD)
	draw_line(paper.end+Vector2(-span/8,30),paper.end+Vector2(0,30),GOLD,2.0)
	_label(paper.end+Vector2(-span/8-58,35),"%d km" % int(8/zoom),15,IVORY)

func _gui_input(event: InputEvent) -> void:
	if loading or not show_map: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		close_requested.emit()
		return
	if not event is InputEventMouse: return
	hover = INVALID
	for i in slots.size():
		if slots[i].has_point(event.position): hover = Atlas.CITIES[i]
	for i in _peak_slots.size():
		if _peak_slots[i].has_point(event.position): _hover_peak=i
	for i in _vale_slots.size():
		if _vale_slots[i].has_point(event.position): _hover_vale=i
	if paper.has_point(event.position):
		var pos := _unproject(event.position)
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom*(2.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .5),1.,8.)
			var limit := Vector2.ONE * Atlas.LIMIT * (1.-1./zoom)
			focus = (focus+pos-_unproject(event.position)).clamp(-limit,limit)
			pos = _unproject(event.position)
		var near := atlas.cell(pos)
		var best := 1450.0 / zoom
		for z in range(near.y-1,near.y+2):
			for x in range(near.x-1,near.x+2):
				var key := Vector2i(x,z)
				if not atlas.sites.has(key): continue
				var dist := pos.distance_to(atlas.sites[key].pos)
				if dist < best:
					best = dist
					hover = key
		var tags:=_peak_tags()
		for i:int in tags:
			var gate:=_project(Peaks.mark(atlas,i))
			if tags[i].has_point(event.position) or event.position.distance_squared_to(gate)<121.:
				hover=INVALID
				_hover_peak=i
				break
	queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _hover_vale>=0:
			mark_vale(_hover_vale)
			close_requested.emit()
		elif _hover_peak>=0:
			mark(Peaks.mark(atlas,_hover_peak),Peaks.NAMES[_hover_peak])
			close_requested.emit()
		elif hover != INVALID: chosen.emit(hover)

func relief_pending() -> int:
	return ceili(float(RES - _next_row) / STRIP_ROWS)

func advance_relief() -> void:
	var stop := mini(_next_row + STRIP_ROWS, RES)
	for z in range(_next_row, stop):
		var west := 0.0
		for x in RES:
			var p := (Vector2(x,z)+Vector2.ONE*.5-Vector2.ONE*RES*.5)*2.0*Atlas.LIMIT/RES
			var h := atlas.sample(p).x
			var shade := clampf((h - (_history[x]+west)*.5)*.00071,-.12,.12)
			_history[x] = h
			west = h
			var tint := Color("e8dbc0").lerp(Color("61837b"),smoothstep(0,340,h))
			tint = tint.lightened(shade) if shade > 0 else tint.darkened(-shade)
			if h < 0.0: tint = Color("a2c2b6")
			_chart.set_pixel(x,z,tint)
	_next_row = stop
	if stop < RES: return
	_chart.resize(RES/2,RES/2,Image.INTERPOLATE_BILINEAR)
	_chart.resize(RES,RES,Image.INTERPOLATE_CUBIC)
	relief = ImageTexture.create_from_image(_chart)
	_chart = null
	_history.clear()
