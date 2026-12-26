extends RefCounted
## The plan is fixed to the building, with the street entrance at the bottom.
## Suites retain their transforms even when furniture has streamed out.
const Atlas = preload("res://scripts/vesper/atlas.gd")
const Access = preload("res://scripts/vesper/access.gd")
const Suite = preload("res://scripts/relay_suite.gd")
const SIZE := Vector2(1088,690)
const MAP := Rect2(30,83,538,538)
const INK := Color("08141f")
const FLOOR := Color("102532")
const WALL := Color("536d80")
const SOFT := Color("b4cbd8")
const EXIT := Color("90f3b5")
const LIFT := Color("ffca81")
var _scale := 1.

func _point(x: float, z: float) -> Vector2:
	return MAP.get_center() + Vector2(x,z+Access.DEPTH)*_scale

func _rect(x: float, z: float, w: float, h: float) -> Rect2:
	var size := Vector2(w,h)*_scale
	return Rect2(_point(x,z)-size*.5,size)

func _label(c: Control, at: Vector2, text: String, px: int, ink: Color, font: Font = Atlas.MONO) -> void:
	c.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func _center(c: Control, at: Vector2, text: String, px: int, ink: Color, font: Font = Atlas.MONO) -> void:
	var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	_label(c,at+Vector2(-w*.5,px*.35),text,px,ink,font)

func _arrow(c: Control, p: Vector2, dir: Vector2, size: float) -> void:
	c.draw_circle(p,size+2.,INK,true,-1.,true)
	c.draw_colored_polygon([p+dir*size,p+dir.rotated(2.36)*size*.95,p-dir*size*.35,
			p+dir.rotated(-2.36)*size*.95],Color.WHITE)

func draw(canvas: Control, storey: Node3D, player: PlayerTP, level: int, tint: Color, address: String) -> void:
	var c := canvas
	var ground := level == 1
	var span := 77. if ground else 38.
	_scale = MAP.size.x/span
	var pos := storey.to_local(player.global_position)
	var rooms: Array = storey.suites.rooms
	var kinds: Array = storey.suites.kinds
	var zoom := minf(1.25,minf(c.size.x/(SIZE.x+52.),c.size.y/(SIZE.y+48.)))
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color(.012,.028,.048,.59))
	c.draw_set_transform((c.size-SIZE*zoom)*.5,0.,Vector2.ONE*zoom)
	c.draw_rect(Rect2(Vector2.ZERO,SIZE),Color(INK,.98))
	c.draw_rect(Rect2(0,0,SIZE.x,4),tint)
	_label(c,Vector2(30,48),"FLOOR  %02d" % level,30,Color.WHITE,Atlas.TEXT)
	_label(c,Vector2(185,46),"STREET LOBBY" if ground else "SKY GALLERY",16,tint)
	_label(c,Vector2(598,46),"NACRE    /    FLOOR PLAN",15,SOFT)
	_label(c,Vector2(935,46),address,16,tint)
	c.draw_line(Vector2(30,65),Vector2(1058,65),Color("2b4457"))
	_paths(c,ground)
	# Find the occupied room first, otherwise only consider doorways that
	# face the player. A room across a solid partition cannot win.
	var selected := -1
	# Shorter than half the central sky-gallery passage, so that a marker
	# on its centre line doesn't favour either of the two facing doors.
	var nearest := 2.6
	var inside := false
	for i in rooms.size():
		var pose: Transform3D = rooms[i]
		var at := pose.affine_inverse()*pos
		if absf(at.x)<4.35 and absf(at.z)<4.3:
			selected = i
			inside = true
			break
		var distance := Vector2(at.x,at.z-4.26).length()
		if at.z >= 4.2 and distance < nearest:
			selected = i
			nearest = distance
	var title := "Main gallery" if ground else "Sky gallery"
	var status := "LOCATION"
	if ground and pos.z > -16. and absf(pos.x) < 11.:
		title = "Street lobby" if pos.z < -.4 else "Street entrance"
	if pos.distance_to(storey.lift_at) < 2.35: title = "Lift lobby"
	if selected >= 0:
		title = "%d%02d   /   %s" % [level,selected+1,Suite.NAMES[kinds[selected]]]
		status = "ROOM" if inside else "NEARBY"
	c.draw_rect(Rect2(598,83,460,54),Color(tint,.115))
	c.draw_rect(Rect2(598,83,3,54),tint)
	_label(c,Vector2(613,115),status,14,tint)
	_label(c,Vector2(716,118),title,24,Color.WHITE,Atlas.TEXT)
	_label(c,Vector2(598,164),"ROOM DIRECTORY     /     %02d" % rooms.size(),14,SOFT)
	for i in rooms.size():
		var number := "%d%02d" % [level,i+1]
		var kind: String = Suite.NAMES[kinds[i]]
		_room(c,rooms[i],number,kind,tint,ground,i==selected)
		var column := floori(i/18.)
		var p := Vector2(598.+column*236.,176.+(i%18)*(24.7 if ground else 45.))
		var row := Rect2(p,Vector2(224,24) if ground else Vector2(460,44))
		if i == selected or i%2 == 0:
			c.draw_rect(row,Color(tint,.19 if i==selected else .035))
		var baseline := Vector2(p.x+9.,row.get_center().y+5.)
		_label(c,baseline,number,14 if ground else 16,tint)
		_label(c,baseline+Vector2(48 if ground else 82,1),kind,18 if ground else 23,
				Color.WHITE if i == selected else SOFT,Atlas.TEXT)
	if not ground:
		c.draw_line(Vector2(598,470),Vector2(1058,470),WALL)
		_label(c,Vector2(598,510),"STREET EXIT",15,EXIT)
		_label(c,Vector2(598,547),"Take the lift to floor 01.",26,Color.WHITE,Atlas.TEXT)
		_label(c,Vector2(598,598),"[F]    SELECT FLOOR AT THE LIFT",14,LIFT)
	var forward := storey.global_basis.inverse()*player.global_basis*Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(player.yaw))
	var marker := _point(pos.x,pos.z)
	_arrow(c,marker,Vector2(forward.x,forward.z).normalized(),11.)
	_arrow(c,Vector2(41,657),Vector2.UP,9.)
	_label(c,Vector2(60,662),"YOU",14,Color.WHITE)
	c.draw_rect(Rect2(133,652,18,6),tint)
	_label(c,Vector2(162,662),"DOOR",14,SOFT)
	_label(c,Vector2(253,662),"LIFT    %d M" % roundi(pos.distance_to(storey.lift_at)),14,LIFT)
	_label(c,Vector2(423,662),"%d M ACROSS" % int(span),14,SOFT)
	_label(c,Vector2(869,662),"RELEASE TAB TO CLOSE",14,tint)
	c.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func _paths(c: Control, ground: bool) -> void:
	c.draw_rect(MAP,FLOOR)
	c.draw_rect(MAP,WALL,false,1.6)
	var route := Color("25465a")
	if ground:
		for z: float in [-11.,-24.7,-49.,-73.]:
			c.draw_rect(_rect(0.,z,75.,2.2),route)
		c.draw_rect(_rect(0.,-11.,3.2,22.),route)
		c.draw_rect(_rect(0.,-49.,3.2,48.),route)
		for s: float in [-1.,1.]:
			for z: float in [-31.,-41.,-57.,-66.]:
				c.draw_rect(_rect(6.6*s,z,1.2,1.13),WALL)
				c.draw_rect(_rect(5.21*s,z,.88,3.12),WALL)
			for z: float in [-4.6,-17.3]:
				c.draw_rect(_rect(11.*s,z,.24,8.6),WALL)
		_center(c,_point(0.,-73.1),"SOUTH GALLERY",13,SOFT)
		_center(c,_point(0.,-11.),"LOBBY",14,Color.WHITE)
		_center(c,_point(6.2,-2.1),"EXIT",14,EXIT)
		c.draw_rect(_rect(0.,0.,3.2,.61),EXIT)
	else:
		c.draw_rect(_rect(0.,-41.,3.5,27.),route)
		_center(c,_point(0.,-21.),"SKY GALLERY",14,SOFT)
		for s: float in [-1.,1.]:
			c.draw_rect(_rect(s*9.6,-23.9,3.12,.88),WALL)
			for z: float in [-28.9,-48.1]:
				c.draw_rect(_rect(s*14.6,z,.88,3.12),WALL)
	var lift := _rect(0.,-24.25,6.4,4.5)
	c.draw_rect(lift,INK)
	c.draw_rect(lift,LIFT,false,1.6)
	_center(c,lift.get_center(),"LIFT",13 if ground else 17,LIFT)
	c.draw_rect(_rect(0.,-22. if ground else -26.5,2.85,.4),LIFT)

func _room(c: Control, pose: Transform3D, number: String, kind: String, tint: Color,
		ground: bool, highlight: bool) -> void:
	var rect := _rect(pose.origin.x,pose.origin.z,8.64,8.64)
	c.draw_rect(rect,Color(tint,.31) if highlight else Color("243b4c"))
	c.draw_rect(rect,tint if highlight else WALL,false,2. if highlight else 1.)
	var door := pose*Vector3(0,0,4.26)
	var size := Vector2(2.5,.46) if absf(pose.basis.z.z)>.5 else Vector2(.46,2.5)
	c.draw_rect(_rect(door.x,door.z,size.x,size.y),tint)
	var center := rect.get_center()
	_center(c,center if ground else center-Vector2(0,10),number,16 if ground else 20,Color.WHITE)
	if not ground: _center(c,center+Vector2(0,15),kind,17,SOFT,Atlas.TEXT)
