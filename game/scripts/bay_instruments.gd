extends Control
## Viewport-scaled pilot display. Never competes with the pause menu for input.
var bay
var unit:=1.
var width:=1600.
const ICE:=Color("78e5ff")
const AMBER:=Color("ffaf57")
const WHITE:=Color("eaf7ff")
const MUTED:=Color("a3bac8")
const GLASS:=Color("04101bdb")
const MINT:=Color("7cf3c2")

func bind(controller):
	bay=controller
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	visible=false

func _notification(what:int):
	if what==NOTIFICATION_PAUSED: visible=false
	if what==NOTIFICATION_UNPAUSED and bay: visible=bay.phase!="idle"

func _label(x:float,y:float,txt:String,sz:int,c:Color,span:=0.,font:Font=null):
	Ui.text(self,Vector2(x,y),txt,sz,c,font if font else Ui.mono,HORIZONTAL_ALIGNMENT_CENTER if span>0. else HORIZONTAL_ALIGNMENT_LEFT,span)

func _box(x:float,y:float,w:float,h:float):
	Ui.soft(self,Rect2(x,y,w,h),GLASS,11.,11.,4.,4.)

func _draw():
	if not bay or not bay.ship or bay.game.paused:return
	unit=minf(size.y/900.,size.x/1470.)
	width=size.x/unit
	draw_set_transform(Vector2(0,(size.y-900.*unit)*.5),0.,Vector2.ONE*unit)
	var cx:=width*.5
	var manual:bool=bay.phase=="manual"
	var linked:bool=bay.remote!=0
	var status:String={"link":"CLEARING CRANES","up":"VERTICAL LIFT","clear":"ENTERING LANE","manual":"PILOT CONTROL","align":"AUTO RETURN","down":"FINAL APPROACH","release":"SECURED"}.get(bay.phase,"")
	var label:String="COURIER  %02d"%bay.remote if linked else "PIPIT   /   03"
	if bay.phase=="brake": status="F   CANCEL APPROACH"
	elif manual:
		if bay.braking:status="AIR BRAKE"
		elif bay.fine:status="PRECISION"
		elif Input.is_action_pressed("fire") and not bay.fp:status="FREE LOOK"
	_box(44,34,342,88)
	draw_rect(Rect2(45,52,4,53),AMBER if linked else ICE)
	_label(66,67,label,24,WHITE,0.,Ui.head)
	_label(66,98,"REMOTE LINK" if linked else "SHUTTLE",16,AMBER if linked else ICE)
	_label(204,98,"BOW CAM" if bay.fp else "CHASE CAM",16,MUTED)
	_box(cx-152,36,304,47)
	_label(cx-152,67,bay.limit if bay.limit!="" else status,19,AMBER if bay.limit!="" or not manual else MINT,304.)
	_box(width-373,34,329,88)
	_label(width-351,65,"GUIDANCE TEST",17,ICE)
	_label(width-160,65,"%02d / 03"%bay.scans,17,WHITE)
	_label(width-351,98,"CALIBRATED" if bay.scans==3 else "Fly into range   +180 cr",17,MINT if bay.scans==3 else WHITE)
	var hp:int=bay.hull.integrity
	_box(44,131,342,41)
	_label(66,159,"HULL   %03d%%   /   PAD SERVICE"%hp,16,AMBER if hp<65 else MINT)
	var velocity:Vector3=bay.velocity
	var pos:Vector3=bay.ship.position
	for i in 2:
		var x:=44. if i==0 else width-233.
		_box(x,684,189,92)
		_label(x+17,716,"GROUND SPD" if i==0 else "DECK ALT",16,ICE)
		var val:=Vector2(velocity.x,velocity.z).length() if i==0 else pos.y+205.
		_label(x+17,756,"%03d"%roundi(val),32,WHITE,0.,Ui.head)
		_label(x+106,754,"m/s" if i==0 else "m",20,MUTED)
	# Relative compass, plus two projected markers. Off-screen goals stay at the edge.
	if manual:
		_scope(pos)
		var center:=Vector2(cx,450.)
		draw_arc(center,16.,.27,PI-.27,25,Color(WHITE,.67),1.8,true)
		for s in [-1.,1.]:
			draw_line(center+Vector2(16.*s,0),center+Vector2(36.*s,0),Color(WHITE,.87),2.,true)
		draw_circle(center,2.1,WHITE)
		if bay.scans<3:
			_marker(bay.CHECKS[bay.scans],"RELAY  %02d"%(bay.scans+1),ICE,true)
		var deck:int=bay._nearest()
		var berth:Vector3=bay.departure.origin if linked else bay.PADS[deck]
		var name_:String="PAD  %02d"%bay.remote if linked else bay.NAMES[deck]
		_marker(berth,name_,AMBER,false)
		_box(cx-414,733,828,46)
		var selection:="NEAREST" if bay.selected<0 else "PAD  %d/6"%(bay.selected+1)
		_label(cx-414,763,"F   RETURN TO PAD %02d"%bay.remote if linked else "C   "+selection+"     /     F   LAND AT  "+name_+"     /     R   RETURN TO  "+bay.NAMES[bay.berth],18,AMBER,828.)
		if bay.pulse>0.:
			_box(cx-260,170,520,42)
			_label(cx-260,200,"RELAY CALIBRATED" if bay.scans<3 else "TEST COMPLETE    /    +180 CR ON LANDING",21,MINT,520.)
	elif bay.phase in ["align","down"]:
		_label(cx-240,755,"RETURNING   /   "+("PAD %02d"%bay.remote if linked else bay.NAMES[bay.target]),22,AMBER,480.)
	_box(cx-639,807,1278,56)
	_label(cx-639,842,"WASD  Move   Q/E  Turn   Space/Ctrl  Up/Down   Shift  Boost   Z  Fine   RMB  Brake   LMB  Look   V  Camera",18,WHITE,1278.)

func _marker(point:Vector3,txt:String,c:Color,primary:bool):
	var cam:Camera3D=bay.camera
	var delta:=cam.to_local(bay.to_global(point))
	var center:=Vector2(width*.5,450.)
	var screen:=center
	if delta.z< -.1:
		screen=(cam.unproject_position(bay.to_global(point))-Vector2(0,(size.y-900.*unit)*.5))/unit
	else:
		screen+=Vector2(signf(delta.x+.001)*width,-delta.y)
	var edge:=Vector2(center.x-157.,237.)
	if _over_scope(center,screen):edge.x=center.x-353.
	var d:=screen-center
	var ratio:=maxf(absf(d.x)/edge.x,absf(d.y)/edge.y)
	var at:=center+d/maxf(1.,ratio)
	if not primary and ratio>1. and bay.selected<0:return
	if ratio>1.:
		var n:=d.normalized()
		draw_polyline(PackedVector2Array([at-n*14.+n.orthogonal()*10.,at,at-n*14.-n.orthogonal()*10.]),c,3.,true)
	else:
		var r:=clampf(2950./maxf(1.,delta.length()),22.,82.) if primary else 12.
		for i in 4:
			var a:=i*PI*.5
			draw_arc(at,r,a+.12,a+1.45,20,c,2.41,true)
	var where:=at+Vector2(0,(-58. if primary else 38.))
	_box(where.x-106.,where.y-21.,212.,34.)
	_label(where.x-106.,where.y+3.,txt+"   %d m"%roundi(point.distance_to(bay.ship.position)),16,c,212.)

func _over_scope(center:Vector2,screen:Vector2) -> bool:
	if screen.x>=center.x-250.:return false
	var y:=lerpf(center.y,screen.y,clampf((center.x-235.)/(center.x-screen.x),0.,1.))
	return y>294. and y<747.

func _map(at:Vector3) -> Vector2:
	return Vector2(138.5+at.x*.554,526.+(at.z-435.)*.554)

func _scope(pos:Vector3):
	_box(44.,367.,189.,306.)
	_label(59.,397.,"BAY 03",17,WHITE)
	_label(160.,397.,"D0",16,ICE)
	draw_rect(Rect2(56,404,165,244),Color(ICE,.38),false,1.5)
	for side in [-1.,1.]:
		for z in [290.,410.,530.]:
			draw_circle(_map(Vector3(side*88.,0,z)),16.4,Color(WHITE,.26),false,1.3,true)
	for j in 11:draw_line(Vector2(138.,407.+22*j),Vector2(138.,416.+22*j),Color(WHITE,.24),1.5)
	if bay.scans<3:
		var pt:=_map(bay.CHECKS[bay.scans])
		draw_dashed_line(_map(pos),pt,Color(ICE,.68),1.3,4.)
		draw_arc(pt,9.,0.,TAU,24,ICE,1.6,true)
		draw_circle(pt,2.7,ICE)
	var pick:int=bay._nearest()
	if bay.remote:
		draw_circle(_map(bay.departure.origin),5.,AMBER)
	else:
		for i in bay.PADS.size():
			var pt:=_map(bay.PADS[i])
			draw_circle(pt,3.7,AMBER if pick==i else MUTED)
			if pick==i:draw_arc(pt,8.4,0.,TAU,24,AMBER,1.3,true)
	var origin:=_map(pos)
	var arrow:=Vector2.UP.rotated(-bay.heading)
	var off:=arrow.orthogonal()*6.
	draw_colored_polygon(PackedVector2Array([origin+arrow*9.,origin-arrow*6.+off,origin-arrow*3.,origin-arrow*6.-off]),WHITE)
	_label(44.,666.,"CUSTOMS   /   TOP",13,MUTED,189.)
