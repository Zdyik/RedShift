extends RefCounted
## A shallow relief model of the walkable decks. The same itinerary drives
## the model and the lights on the deck, in ship-local coordinates.
const ICE := Color("99edff")
const MINT := Color("8effda")
const HONEY := Color("ffcb81")
const HULL := [25,106,68,74,106,63,155,63,171,69,259,69,288,46,341,46,367,68,367,144,341,166,288,166,259,143,171,143,155,149,106,149,68,138]
const FIN := [185,69,185,49,251,49,264,62,255,69]
const NACELLE := [321,46,321,25,348,25,378,67,359,67]
const CABIN := [44,106,88,80,115,80,115,132,88,132]
const BAYS := [[136,81,165,97],[183,83,225,102],[251,83,267,99],[283,61,347,83]]

var canvas: Control
var drift := Vector2.ZERO
var t := 0.

func _project(x: float, y: float) -> Vector2:
	return Vector2(50. + 1.63*x, 272. + 1.47*y - .090*x) + drift

func _shape(coords: Array, mirror: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(_project(coords[i],212-coords[i+1] if mirror else coords[i+1]))
	return points

func _plate(coords: Array, depth: float, mirror := false, body := false) -> void:
	var top := _shape(coords,mirror)
	var rim := Color(ICE,.77 if body else .62)
	for i in [1.,.69,.36,0.]:
		var plane := Transform2D(0.,Vector2(1.5,depth)*i)*top
		var colors := PackedColorArray()
		for pt in plane:
			var s := clampf((pt.x + pt.y*.62-220.)/735.,0.,1.)
			var c := Color("123245").lerp(Color("4089a6"),s)
			if not body: c = c.lightened(.07)
			if i > 0.: c = c.darkened(.52 + i*.22)
			colors.append(Color(c,.92))
		canvas.draw_polygon(plane,colors)
		plane.append(plane[0])
		canvas.draw_polyline(plane,Color(rim,rim.a if i==0. else (.5 if i==1. else .08)),
			2.45 if body and i==0. else 1.3,true)

func _hull() -> void:
	for side in [false,true]:
		_plate(FIN,20,side)
		_plate(NACELLE,22,side)
	_plate(HULL,21,false,true)
	_plate(CABIN,9)
	for side in [false,true]:
		for r in BAYS:
			_plate([r[0],r[1],r[2],r[1],r[2],r[3],r[0],r[3]],9,side)
			for x in range(r[0]+15,r[2]-5,19):
				canvas.draw_line(_project(x,212-r[1] if side else r[1]),_project(x,212-r[3] if side else r[3]),Color(ICE,.45),1.2,true)
	for x in [63,156,235,282,318]:
		canvas.draw_line(_project(x,106),_project(x+11,106),Color(ICE,.48),1.5,true)

func _deck_point(pos: Vector3) -> Vector2:
	# Compress the long straight run and exaggerate the two perpendicular turns.
	var x := remap(clampf(pos.z,-34.,36.),-34.,36.,96.,399.)
	if pos.z > 36.: x += minf(24.,(pos.z-36.)*1.1)
	var y := 106. + clampf(pos.x,-22.,6.)*2.2
	y += clampf((pos.y-1.)*1.7,-9.,6.)
	return _project(x,y)

func _grid() -> void:
	for i in 24:
		var x := 57.+i*33.
		Ui.fline(canvas,Vector2(x,254),Vector2(x,558),Color(ICE,.105))
	for i in 10:
		Ui.fline(canvas,Vector2(38,261.+i*32.),Vector2(841,261.+i*32.),Color(ICE,.11))

# Project both the station directory and the live waypoint into the same
# footprint. Compress distance near the perimeter to keep distant pins visible.
var radar_origin := Vector2.ZERO
var radar_span := 1.

func _deck(x: float, z: float) -> Vector2:
	var delta := Vector2(x,z)-radar_origin
	var offset := Vector2(tanh(delta.x/radar_span),tanh(delta.y/radar_span))
	return Vector2(439,412)+drift+offset*Vector2(313.,124.)

func _room(x: float, z: float, w: float, d: float, height: float) -> void:
	var face := PackedVector2Array([_deck(x,z),_deck(x+w,z),_deck(x+w,z+d),_deck(x,z+d)])
	if face[1].x-face[0].x<1. or face[2].y-face[1].y<1.: return
	var light := Color("74d6ec")
	for i in 4:
		var a := face[i]
		var b := face[(i+1)%4]
		var off := Vector2.DOWN*height
		if a.distance_to(b)<.1 or absf(a.x-b.x)<.02: continue
		canvas.draw_colored_polygon([a,b,b+off,a+off],Color(light,.12 if i%2 else .26))
	canvas.draw_colored_polygon(face,Color(light,.07+.022*height))
	face.append(face[0])
	canvas.draw_polyline(face,Color(ICE,.33),1.2,true)

func _footprint(level: int) -> void:
	# D0 hangar and D1 control rooms share the directory's metric coordinates.
	if level == 0:
		_room(-132,215,264,440,3)
		_room(-64,118,128,91,4)
		_room(-64,136,36,52,7)
		_room(31,130,33,61,7)
		for x in [-88.,88.]:
			for z in [278.,410.,547.]:
				_room(x-33,z-41,66,82,8)
				canvas.draw_arc(_deck(x,z),6,0.,TAU,28,Color(ICE,.44),1.4,true)
	elif level == 1:
		_room(-100,192,200,22,4)
		for x in [-48.,-17.,17.,48.]: _room(x-10.5,176,21,16,8)

func _station(bag, plan: Dictionary) -> PackedVector2Array:
	var centre := Vector2(439,412)+drift
	var start: Vector3 = plan.floor_pos
	var dst: Vector3 = plan.floor_dst
	radar_origin = Vector2(start.x,start.z)
	radar_span = maxf(60.,plan.distance*1.44)
	var ex = bag.sh.explore
	for i in range(1,5):
		var ring := PackedVector2Array()
		for j in 101:
			var a := j*TAU*.01
			var pt := centre+Vector2(cos(a)*76.,sin(a)*31.)*i
			ring.append(pt)
			if i==4 and j%5==0: canvas.draw_line(pt,pt.lerp(centre,.042),Color(ICE,.48),1.42,true)
		canvas.draw_colored_polygon(ring,Color(ICE,.027))
		canvas.draw_polyline(ring,Color(ICE,.19),1.35,true)
	_footprint(plan.level)
	var finish := _deck(dst.x,dst.z)
	if ex != null:
		for place in ex.places[plan.level]:
			if place.at.distance_to(start)>radar_span: continue
			var pt := _deck(place.at.x,place.at.z)
			if pt.distance_to(finish)<12. or pt.distance_to(centre)<18.: continue
			canvas.draw_line(pt,pt-Vector2(0,11),Color(ICE,.55),1.35,true)
			Ui.diamond(canvas,pt-Vector2(0,11),4.,ICE,true)
	if plan.valid:
		Ui.text(canvas,Vector2(631,278),"%d m"%roundi(plan.distance),23,ICE,Ui.mono,HORIZONTAL_ALIGNMENT_RIGHT,174.)
	if plan.ship and plan.valid:
		var path := PackedVector2Array([centre])
		for local in plan.path:
			var pos: Vector3 = bag.station.to_local(bag.vessel.to_global(local))
			var pt := _deck(pos.x,pos.z)
			if path[-1].distance_to(pt)>5.: path.append(pt)
		return path
	return PackedVector2Array([centre,finish])

func _line(points: PackedVector2Array, tracked: bool) -> void:
	var length := 0.
	for i in points.size()-1: length += points[i].distance_to(points[i+1])
	if length<1.: return
	var full := Transform2D(0.,Vector2(0,5))*points
	canvas.draw_polyline(full,Color("031e2bb0"),15.,true)
	for w in [32.,21.,9.,5.]:
		canvas.draw_polyline(points,Color(MINT,clampf(4.5/w,.08,1.)),w,true)
	canvas.draw_polyline(points,Color("defff0"),2.,true)
	var d := fmod(t*(128. if tracked else 74.),length)
	for i in points.size()-1:
		var span := points[i].distance_to(points[i+1])
		if span >= d:
			var pt := points[i].move_toward(points[i+1],d)
			for r in [16.,9.,4.]:
				canvas.draw_circle(pt,r,Color(Color.WHITE,clampf(2.5/r,.05,.9)))
			break
		d -= span

func _pin(pt: Vector2) -> void:
	var h := pt-Vector2(0.,52.+3.*sin(2.6*t))
	var shadow := PackedVector2Array()
	for i in 49: shadow.append(pt+Vector2(26.,9.)*Vector2.from_angle(i*TAU/48.))
	canvas.draw_colored_polygon(shadow,Color(HONEY,.22))
	canvas.draw_polyline(shadow,HONEY,1.8,true)
	canvas.draw_line(pt,h,Color(HONEY,.83),1.8,true)
	for i in range(5,0,-1): Ui.diamond(canvas,h,18.+i*3.,Color(HONEY,.045),true)
	Ui.diamond(canvas,h,18.5,HONEY,true)
	canvas.draw_colored_polygon([h-Vector2(0,18),h+Vector2(0,18),h-Vector2(18,0)],Color("fff5cf"))

func _label(pt: Vector2, title: String, destination: bool, ship: bool) -> void:
	var font := 22
	while Ui.tw(title,font,Ui.body_m)>307. and font>14: font-=1
	var w := Ui.tw(title,font,Ui.body_m)
	var offset := 69. if pt.x>435. else -69.
	var x := clampf(pt.x-w*.5+offset,79.,804.-w)
	if not ship: x = 806.-w if destination else 72.
	var y := 551. if destination else 277.
	var end := Vector2(x+w*.5,y-27 if destination else y+14)
	var mid := Vector2(pt.x,end.y+(-25 if destination else 25))
	var color := HONEY if destination else Color("c7eafa")
	canvas.draw_dashed_line(pt,mid,Color(ICE,.57),1.22,3.8)
	canvas.draw_dashed_line(mid,Vector2(end.x,mid.y),Color(ICE,.57),1.22,3.8)
	Ui.text(canvas,Vector2(x,y),title,font,color,Ui.body_m)

func paint(target: Control, bag, plan: Dictionary, elapsed: float, parallax: Vector2) -> void:
	canvas=target
	t=elapsed
	drift=parallax*5.+Vector2(0,2.*sin(t*1.47))
	_grid()
	var points := PackedVector2Array()
	if plan.show_deck:
		_hull()
		for pos in plan.path:
			var pt := _deck_point(pos)
			if points.is_empty() or points[-1].distance_to(pt)>6.: points.append(pt)
		if points.is_empty(): points.append(_deck_point(plan.pos))
	else:
		points = _station(bag,plan)
	var start := points[0]
	if plan.valid:
		_label(points[-1],plan.label,true,plan.show_deck)
		_line(points,bag.guidance.tracked)
		_pin(points[-1])
	_label(start,plan.place,false,plan.show_deck)
	var heading := Vector2.RIGHT
	for pt in points:
		if pt.distance_to(start)>10.:
			heading = (pt-start).normalized()
			break
	for r in [27.,20.,14.]: canvas.draw_circle(start,r,Color(ICE,.11))
	var arrow := Transform2D(heading.angle(),start)*PackedVector2Array([Vector2(19,0),Vector2(-14,-14),Vector2(-8,0),Vector2(-14,14)])
	canvas.draw_colored_polygon(arrow,Color.WHITE)
	arrow.append(arrow[0])
	canvas.draw_polyline(arrow,ICE,2.,true)
