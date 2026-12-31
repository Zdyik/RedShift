extends Control
## One atlas for all eight terminals. Refresh only on state changes and
## while an instrument is in motion in a nearby room.
const INK:=Color("0b1521")
const RULE:=Color("294151")
const TYPE:=Color("a2b8c5")
const MILK:=Color("dcebe8")
const GREEN:=Color("72ebb3")
const AMBER:=Color("ffbb65")
const TILE:=Vector2(512,216)
var wing
var target:SubViewport
var previous:=[]
var next_update:=-1.

func attach(host:Node3D)->void:
	wing=host
	target=SubViewport.new()
	target.disable_3d=true
	target.gui_disable_input=true
	target.size=Vector2i(1024,864)
	target.render_target_update_mode=SubViewport.UPDATE_ONCE
	wing.add_child(target)
	size=target.size
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	target.add_child(self)

func refresh()->void:
	if wing.clock<next_update:return
	next_update=wing.clock+.09
	var near:=false
	for n in wing.rooms:
		if n.visible:near=true
	if not near:return
	var state:=[wing.paint,wing.sample,wing.planted,wing.watering,wing.scanning,wing.scan_held,
		wing.analysed,wing.feeding,wing.grid.duplicate(),wing.linked,wing.speed,wing.world]
	if state==previous and not wing.rooms[2].visible:return
	previous=state
	target.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()

func _text(x:float,y:float,s:String,pt:=17,c:=TYPE):
	draw_string(Kit.Type.DATA,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func _rect(x:float,y:float,w:float,h:float,c:Color):
	draw_rect(Rect2(x,y,w,h),c)

func _gauge(x:float,y:float,w:float,f:float,c:Color):
	_rect(x,y,w,6,RULE)
	if f>0.:_rect(x,y,w*f,6,c)

func _draw():
	for i in 8:
		draw_set_transform(Vector2(i%2,i/2)*TILE)
		_rect(0,0,512,216,INK)
		var id:=mini(i,5) if i<6 else 4
		var c:Color=wing.ACC[id] if id!=4 else AMBER
		_rect(16,15,5,18,c)
		_text(30,31,wing.NAMES[id],21,MILK)
		_text(244,30,wing.TYPES[id],17,c)
		_text(456,30,"%02d"%[i+1],17,TYPE)
		_rect(16,41,480,1,RULE)
		_rect(16,177,480,1,RULE)
		match id:
			0:_garden(c)
			1:_livery()
			2:_shoal(c)
			3:_assay(c)
			4:_bus(0 if i==4 else i-5)
			5:_survey(c)

func _garden(c:Color):
	var level:float=1.-wing.watering/2.45 if wing.watering>0. else float(wing.planted)
	for i in 4:
		var y:=55+i*30
		_rect(28,y+7,224,3,RULE)
		for j in 9:
			var p:=Vector2(45+j*24,y+8)
			draw_circle(p,8.,RULE)
			draw_circle(p,5.,c if j+i*.4<level*10. else INK)
	_rect(26,62,3,93,c.darkened(.44))
	_text(284,76,"IRRIGATION")
	_text(282,123,"%03d %%"%roundi(level*100.),42,c)
	_gauge(284,147,195,level,c)
	_text(22,200,"SAMPLE SEALED" if wing.sample else ("PODS READY" if wing.planted else "CULTURE  /  RACK 01"))
	_text(342,200,"PUMP ACTIVE" if wing.watering>0. else "VALVE CLOSED",16,c)

func _livery():
	var c:Color=wing.PAINTS[wing.paint]
	var o:=Vector2(140,110)
	_rect(60,106,160,24,c)
	for sign_ in [-1.,1.]:
		var p:=o+Vector2(78*sign_,10)
		draw_circle(p,33.,INK)
		draw_arc(p,32.,0.,TAU,48,c,5.,true)
		draw_arc(p,22.,0.,TAU,36,RULE,2.,true)
	draw_colored_polygon(PackedVector2Array([o+Vector2(0,-59),o+Vector2(36,-20),o+Vector2(27,55),o+Vector2(-27,55),o+Vector2(-36,-20)]),c)
	draw_circle(o-Vector2(0,18),19.,RULE)
	_text(272,81,"PIPIT   /   03")
	_text(272,117,wing.FINISH[wing.paint].to_upper(),31,MILK)
	for j in 5:
		_rect(275+j*42,135,34,18,wing.PAINTS[j])
		if j==wing.paint:_rect(275+j*42,158,34,3,MILK)
	_text(22,200,"FINISH LIBRARY")
	_text(276,200,"COAT   %02d / 05"%(wing.paint+1),17,c)

func _shoal(c:Color):
	for j in 7:_rect(26+36*j,54,1,114,RULE)
	for j in 4:_rect(26,60+32*j,217,1,RULE)
	for body in wing.fish:
		var p:Vector3=body.position
		draw_circle(Vector2(134+p.x*12.,158.-p.y*13.),2.6,c)
	draw_arc(Vector2(134,105),28.,0.,TAU,48,AMBER,1.5,true)
	_text(272,81,"FEEDER   /   01")
	_text(269,126,"%04.1f S"%wing.feeding,40,c)
	_gauge(272,148,209,wing.feeding/8.,c)
	_text(22,200,"TRACKING  %02d"%wing.fish.size())
	_text(274,200,"DISPENSING" if wing.feeding>0. else "STANDBY",17,c)

func _assay(c:Color):
	var t:float=1.-wing.scanning/3.6 if wing.scanning>0. else float(wing.analysed)
	for j in 49:
		var h:=12.+sin(1.52*j)*7.+53.*exp(-.08*(j-17.)*(j-17.))+31.*exp(-.05*(j-34.)*(j-34.))
		_rect(26+5*j,147-h,3,h,c if float(j)<49.*t else RULE)
	for j in 9:_rect(26+j*30,151,2,6,TYPE)
	_rect(25+245*t,57,2,95,AMBER)
	_text(291,80,"SEED ASSAY" if wing.sample else "SELF TEST")
	_text(288,123,"%03d %%"%roundi(t*100.),39,c)
	_gauge(291,146,185,t,c)
	_text(22,200,"CARRIAGE HOLD" if wing.scan_held else ("SCANNING" if wing.scanning>0. else "STANDBY"))
	_text(295,200,"ARCHIVED" if wing.analysed else ("LOADED" if wing.sample else "NO SAMPLE"),17,AMBER)

func _bus(selected:int):
	for j in 3:
		var q:float=wing.grid[j]
		var p:=Vector2(94+161*j,117)
		var c:=GREEN if q==wing.WANTED[j] else AMBER
		if j==selected:_rect(p.x-65,53,130,111,Color("172837"))
		draw_arc(p,48.,-.93*PI,-.07*PI,44,RULE,6.,true)
		var a:=(-.93+.86*q/3.)*PI
		draw_line(p,p+Vector2.from_angle(a)*43.,c,3.,true)
		draw_circle(p,5.,c)
		_text(p.x-53,151,"%s  %d / %d Hz"%["ABC"[j],int(q),wing.WANTED[j]],18,c)
	_text(20,200,"SHAFT   %04.1f RPM"%(wing.speed*60./TAU))
	_text(338,200,"GRID LINKED" if wing.linked else "BUS   "+"ABC"[selected],17,GREEN if wing.linked else AMBER)

func _survey(c:Color):
	var p:=Vector2(121,110)
	draw_circle(p,8.,AMBER)
	for j in 3:
		var r:=23.+j*17.
		draw_arc(p,r,0.,TAU,60,RULE,2.,true)
		draw_circle(p+Vector2.from_angle(j*2.14-.7)*r,7. if j==wing.world else 4.,c if j==wing.world else TYPE)
		var data:Array=preload("res://scripts/star_chart.gd").BODIES[j+1]
		if j==wing.world:_rect(218,55+39*j,3,29,c)
		_text(230,76+39*j,"%02d   %s"%[j+1,data[0].to_upper()],21,MILK if j==wing.world else TYPE)
	_text(20,200,"ORBIT INDEX")
	_text(246,200,"PROJECTION   %02d / 03"%(wing.world+1),17,c)
