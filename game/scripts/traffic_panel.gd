extends Control
const WHITE:=Color("e4f0f3")
const ICE:=Color("8de4fa")
const GOLD:=Color("ffd08b")
const RED:=Color("ff6551")
const GLASS:=Color("06131ce4")
var road

func bind(scene):
	road=scene
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func text(x:float,y:float,s:String,sz:float,c:Color,font:Font=Ui.mono):
	Ui.text(self,Vector2(x,y),s,sz,c,font)

func _draw():
	if not road or not road.pilot:return
	var v=road.pilot
	var k:=minf(size.x/1600.,size.y/900.)
	var margin:=(size-Vector2(1600,900)*k)*.5
	draw_set_transform(margin,0.,Vector2.ONE*k)
	var hp:int=v.hull.integrity
	var tone:=ICE if hp>=60 else (GOLD if hp>=30 else RED)
	if v.hull.flash>.0:draw_rect(Rect2(0,0,1600,900),Color(RED,v.hull.flash*.54),false,15.)
	if not road.interior:
		draw_rect(Rect2(48,49,378,134),GLASS)
		draw_rect(Rect2(48,49,4,134),tone)
		text(73,81,v.owner_label,20,WHITE,Ui.head)
		text(71,146,"%03d"%roundi(road.dash*3.6),55,WHITE,Ui.head)
		text(183,146,"KM/H",16,ICE)
		text(257,113,"HULL   %03d%%"%hp,18,tone)
		for i in 10:
			draw_rect(Rect2(259+14*i,126,11,18),tone if i*10<hp else Color("384349"))
	var phase:String=v.mode.to_upper()
	if v.mode=="manual" and hp<=0:phase="LIMP MODE"
	if v.hull.service>0.:phase="REPAIR   %03d%%"%roundi(v.hull.service*100.)
	draw_rect(Rect2(1218,49,332,93),GLASS)
	text(1242,82,road.L.label(v.deck),18,ICE)
	text(1242,117,phase,22,tone,Ui.head)
	if road.message_time>0.:
		draw_rect(Rect2(511,53,578,51),GLASS)
		Ui.text(self,Vector2(511,86),road.message,19,GOLD,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,578.)
	if v.mode=="manual" and not road.candidate.is_empty():
		var r:Dictionary=road.candidate
		var point:Vector3=road.to_global(road.marker)
		var here:=Vector2(800,680)
		if not road.camera.is_position_behind(point):
			var screen:Vector2=(road.camera.unproject_position(point)-margin)/k
			here=screen.clamp(Vector2(224,254),Vector2(1376,697))
			draw_arc(here,29.,0.,TAU,48,ICE,2.,true)
			for i in 4:
				var n:=Vector2.RIGHT.rotated(i*PI*.5)
				draw_line(here+n*24.,here+n*36.,WHITE,2.)
		var tag:String="F   "+("REQUEST" if r.state.locked and not r.state.window else "DOCK")+"    /    "+r.d.address+"   %02d"%(1+r.i)
		draw_rect(Rect2(here+Vector2(-181,46),Vector2(362,43)),GLASS)
		Ui.text(self,here+Vector2(-181,74),tag,19,ICE,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,362.)
	var help:="WASD   Move     Mouse / Q E   Steer     Shift   Boost     RMB   Brake     R   Repair     F   Exit"
	if v.air:help="WASD   Fly    Space / Ctrl   Elevation    Z   Precision    RMB   Brake    R   Repair    F   Dock / Exit"
	if v.mode=="approach":help="Approach locked     /     F   Cancel"
	if v.mode in ["crossing","returning","undock"]:help="WINDOW LINK    /    "+str(v.dock.get("address",""))
	if v.mode=="manual":
		if road.interior:help="V   Chase camera     Alt + Mouse   Look around     RMB   Brake     R   Repair     F   Dock / Exit" if v.air else "V   Chase camera     Alt + Mouse   Look around     RMB   Brake     R   Repair     F   Exit"
		else:help+="    V   Cabin"
	draw_rect(Rect2(162,861 if road.interior else 808,1276,36 if road.interior else 53),GLASS)
	Ui.text(self,Vector2(162,884 if road.interior else 842),help,17,WHITE,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,1276.)
