extends RefCounted
## Neighbourhood view. Use the parcel/door transforms directly, including at
## the coastal edge or after the floating origin has moved.
const Access = preload("res://scripts/vesper/access.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Atlas = preload("res://scripts/vesper/atlas.gd")
const FILL := Color("09131d")
const SLATE := Color("283c50")
const TEXT := Color("adc1cd")
const PITCH := 164.
const SCALE := PITCH / Plan.BLOCK

func draw(canvas: Control, player: PlayerTP, origin: Vector2i) -> void:
	var cell := Plan.cell_at(player.position,origin)
	var start := cell-Vector2i.ONE
	var top_left := Vector2(26,80)
	var local := player.position-Plan.offset(start-origin)
	var marker := top_left+Vector2(local.x,local.z)*SCALE
	var angle := Vector2.UP.rotated(deg_to_rad(-player.yaw))
	var doors: Array = []
	var zoom := minf(1.15,minf(canvas.size.x/920.,canvas.size.y/680.))
	canvas.draw_rect(Rect2(Vector2.ZERO,canvas.size),Color(.01,.03,.05,.51))
	canvas.draw_set_transform(canvas.size*.5-Vector2(436.,319.)*zoom,0.,Vector2.ONE*zoom)
	canvas.draw_rect(Rect2(0,0,872,638),Color(FILL,.966))
	var accent: Color = Plan.INK[Plan.district(cell)]
	canvas.draw_rect(Rect2(0,0,872,4),accent)
	_label(canvas,26,51,Plan.NAMES[Plan.district(cell)].to_upper(),29,Color.WHITE,Atlas.TEXT)
	_label(canvas,365,48,"NORTH UP   /   576 M",13,TEXT)
	_label(canvas,546,48,"PUBLIC ENTRANCES",18,accent)
	for i in 3:
		for j in 3:
			var c := start+Vector2i(i,j)
			var at := top_left+Vector2(i,j)*PITCH
			if not Plan.valid(c): continue
			canvas.draw_rect(Rect2(at,Vector2.ONE*PITCH),Color("112437"))
			if Plan.square(c):
				canvas.draw_rect(Rect2(at+Vector2.ONE*12.,Vector2.ONE*140),Color("173d43"))
				_label(canvas,at.x+57,at.y+87,"PLAZA",15,TEXT)
				continue
			for k in 4:
				var center := Access.centre(k)
				var size := Vector2.ONE*(Plan.LOT*SCALE)
				var rect := Rect2(at+Vector2(center.x,center.z)*SCALE-size*.5,size)
				canvas.draw_rect(rect,SLATE)
				if not Access.is_open(c,k): continue
				canvas.draw_rect(rect,Color(accent,.27))
				canvas.draw_rect(rect,accent,false,1.6)
				var entry := Access.entry(c,k).origin
				var point := at+Vector2(entry.x,entry.z)*SCALE
				doors.append([point.distance_to(marker)/SCALE,point,rect.get_center(),c,k])
	doors.sort_custom(func(a,b): return a[0]<b[0])
	for i in doors.size():
		var row: Array = doors[i]
		var num := "%02d" % (i+1)
		var ink := Color.WHITE if i == 0 else accent
		_label(canvas,row[2].x-9,row[2].y+6,num,16,ink)
		canvas.draw_circle(row[1],6.,FILL,true,-1.,true)
		canvas.draw_circle(row[1],4.,ink,true,-1.,true)
		var y := 80+i*54
		if i==0: canvas.draw_rect(Rect2(538,y,309,51),Color(accent,.13))
		_label(canvas,548,y+29,num,16,ink)
		_label(canvas,582,y+22,Access.title(row[3]),20,Color.WHITE,Atlas.TEXT)
		_label(canvas,582,y+40,Access.address(row[3],row[4]),13,TEXT)
		_label(canvas,776,y+29,"%3d M" % roundi(row[0]),14,ink)
	canvas.draw_circle(marker,10.,FILL,true,-1.,true)
	canvas.draw_colored_polygon([marker+angle*11.,marker+angle.rotated(2.42)*9.,marker+angle.rotated(-2.42)*9.],Color.WHITE)
	canvas.draw_circle(Vector2(32.,605.),4.,accent,true,-1.,true)
	_label(canvas,48,610,"DOOR      [F]  OPEN      /      DISTANCES IN A STRAIGHT LINE",14,TEXT)
	_label(canvas,666,610,"RELEASE TAB TO CLOSE",14,accent)

func _label(c: Control, x: float, y: float, text: String, px: int, ink: Color, font: Font = Atlas.MONO) -> void:
	c.draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)
