extends Control
## A collimated target, a nose reference and the same type used on the chart.
## Project with the current camera so changing seats never moves a nav fix.
const Plan = preload("res://scripts/planet_routes.gd")
const WHITE := Color("eef7fb")
const CYAN := Color("94edff")
const ORANGE := Color("ffaf69")
const DARK := Color("050c17")
var flight

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _label(point:Vector2, value:String, size_px:float, color:Color, font:Font, centered:=false) -> void:
	var x:=Ui.tw(value,size_px,font)*.5 if centered else 0.
	var p:=point-Vector2(x,0)
	draw_string_outline(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,int(size_px),5,Color(DARK,.78))
	Ui.text(self,p,value,size_px,color,font,0,-1,.0)

func _hint() -> String:
	var f=flight
	if f.strike>0.:return "PROXIMITY   /   THRUST CUT"
	if f.error:return "F    RETRY PORT LINK"
	if f.phase==f.Phase.APPROACH:
		if f.approach_requested:
			if f.waiting and f.capture_ok:return "HOLDING   /   CONTACTING PORT"
			if f.miss>10.:return "AUTO DOCK   /   ALIGNING"
			if f.speed>f.MAX_CAPTURE and f.distance<3000.:return "AUTO DOCK   /   BRAKING"
			return "AUTO DOCK   /   CLOSING ON GATE"
		return "F    BEGIN FINAL APPROACH" if f.capture_ok else "F    REQUEST DOCKING"
	if f.ch and f.ch.hull.integrity<45.:return "CUT THROTTLE    /    HOLD R TO REPAIR"
	if f.miss>4.5:return "STEER NOSE TO TARGET"
	if not f.jump_ok:
		if f.speed>=f.MIN_SPEED and f.ch and f.ch.station.global_position.distance_to(f.ship.global_position)<1050.:return "CLEAR THE STATION"
		return "W    ACCELERATE TO  320 M/S"
	if f.charge>0.:return "CHARGING    %02d%%"%int(f.charge*100.)
	return "HOLD SPACE    /    JUMP"

func _draw() -> void:
	var f=flight
	var k:=minf(size.x/1600.,size.y/900.)
	if k<=0.:return
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*k)
	var extent:=size/k
	var mid:=extent*.5
	var area:=Rect2(Vector2.ZERO,extent)
	if f.own_pause:
		draw_rect(area,Color(DARK,.8))
		_label(mid-Vector2(0,18),"FLIGHT PAUSED",45,WHITE,Ui.title,true)
		_label(mid+Vector2(0,41),"ESC   RESUME" if get_tree().root.has_node(f.Visit.SLOT) else "ESC   RESUME       Q   TITLE",17,ORANGE,Ui.mono,true)
		return
	if f.phase>=f.Phase.DESCENT:
		var reveal:=smoothstep(.1,.72,f.elapsed)
		Ui.vgrad(self,Rect2(0.,extent.y-270.,extent.x,270.),Color(DARK,0),Color(DARK,.72*reveal))
		Ui.text(self,Vector2(84,extent.y-145),"ARRIVING   /   "+Plan.WORLDS[f.target],19,Color(ORANGE,reveal),Ui.mono)
		Ui.text(self,Vector2(81,extent.y-68),Plan.PORTS[f.target].to_upper(),66,Color(WHITE,reveal),Ui.title)
		draw_rect(area,Color(DARK,smoothstep(4.61,5.38,f.elapsed)))
		return
	if f.phase==f.Phase.BURN or f.flash>.15:return
	var inbound:bool=f.phase==f.Phase.APPROACH
	var locked:bool=f.approach_requested or f.capture_ok or f.jump_ok
	var tint:=CYAN if locked else ORANGE
	var view:=get_viewport().get_camera_3d()
	if not view:return
	var forward:Vector3=-f.ship.global_basis.z
	var nose:Vector2=view.unproject_position(f.ship.global_position+forward*50000.)/k
	var aim:Vector3=f.gate if inbound else f.ship.global_position+f.route*50000.
	var point:=view.unproject_position(aim)/k
	var rear:=view.is_position_behind(aim)
	var arrow:=(point-mid).normalized()
	if rear:
		arrow=-arrow if not arrow.is_zero_approx() else Vector2.RIGHT
		point=mid+arrow*extent.length()
	var edge:=point.clamp(Vector2(100,183),extent-Vector2(100,228))
	if point.distance_to(edge)>3.:
		draw_colored_polygon(PackedVector2Array([edge+arrow*32.,edge+arrow*15.+arrow.orthogonal()*6.,edge+arrow*15.-arrow.orthogonal()*6.]),tint)
	point=edge
	# Fine dark underprint keeps the reticle legible against the limb.
	for color in [Color(DARK,.64),tint]:
		var width:=5. if color!=tint else 2.
		for i in 4:
			var a:=float(i)*PI*.5
			draw_arc(point,23.,a+.23,a+1.34,16,color,width,true)
		for i in [-1.,1.]:
			draw_line(nose+Vector2(i*8.,0),nose+Vector2(i*22.,0),color,width,true)
		draw_line(nose+Vector2(0.,6.),nose+Vector2(0.,12.),color,width,true)
	draw_circle(nose,2.8,WHITE)
	if point.distance_to(nose)>82.:
		var dir:=nose.direction_to(point)
		draw_dashed_line(nose+dir*33.,point-dir*35.,Color(tint,.51),1.2,5.,true,true)
	if f.charge>0.:
		draw_arc(nose,38.,-PI*.5,TAU*f.charge-PI*.5,90,CYAN,3.8,true)
	var text:="%.2f KM"%(f.distance*.001) if inbound else "%.1f°"%f.miss
	if inbound and f.distance<1000.:text="%d M"%int(f.distance)
	_label(point-Vector2(0,43 if f.charge>.0 else 34),text,17,WHITE,Ui.mono,true)
	Ui.vgrad(self,Rect2(0,0,extent.x,172.),Color(DARK,.72),Color(DARK,.0))
	_label(Vector2(66,59),"ENTRY   /   "+Plan.BERTHS[f.target] if inbound else "COURSE   /   "+Plan.WORLDS[f.source],15,ORANGE,Ui.mono)
	_label(Vector2(64,100),Plan.PORTS[f.target].to_upper() if inbound else Plan.WORLDS[f.target],37,WHITE,Ui.head_wide)
	var right:=extent.x-216.
	_label(Vector2(right,64),"%04d"%int(f.speed),30,WHITE,Ui.mono)
	_label(Vector2(right+85.,64),"M/S",16,CYAN,Ui.mono)
	for i in 24:
		var p:=Vector2(right+6.*i,80.)
		draw_line(p,p+Vector2(0,10 if i%4==0 else 6),tint if f.throttle*24.>i else Color(WHITE,.38),2.)
	Ui.vgrad(self,Rect2(0,extent.y-162.,extent.x,162.),Color(DARK,0),Color(DARK,.84))
	_label(Vector2(mid.x,extent.y-87.),_hint(),24,tint,Ui.head_wide,true)
	var keys:="MOUSE / ARROWS   STEER      W / S   THRUST      A / D   ROLL      V   VIEW"
	if not inbound:keys+="      P   COURSE"
	elif f.approach_requested:keys="F   RESUME MANUAL FLIGHT      V   VIEW"
	else:keys="MOUSE / ARROWS   STEER      S   BRAKE      V   VIEW      MANUAL   2.2 KM  /  180 M/S  /  10°"
	_label(Vector2(mid.x,extent.y-40.),keys,15,WHITE,Ui.mono,true)
