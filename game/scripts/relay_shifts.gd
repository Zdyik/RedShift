extends Control
## Short, replayable shifts and an on-foot footrace. The world keeps running.
const Story=preload("res://scripts/relay_stories.gd")
const G=preload("res://scripts/relay_garden.gd")
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const LIGHT:=Color("ecf6fa")
const INK:=Color("091827")
const MUTED:=Color("9bb2bf")
const ICE:=Color("67dffa")
const GREEN:=Color("64edb7")
const GOLD:=Color("ffc16d")
const ROSE:=Color("ff8075")
const START:=14.
const Y:=Vector3.UP
const TURN:=94.
const WALL:=[Vector2i(2,0),Vector2i(2,1),Vector2i(4,2),Vector2i(4,3),Vector2i(1,3)]
const CASES:=[Vector2i(1,1),Vector2i(5,3),Vector2i(0,4)]
const BAYS:=[Vector2i(5,0),Vector2i(3,4),Vector2i(6,2)]
const SIGNALS:=[Vector2i(4,2),Vector2i(7,6),Vector2i(3,1)]
const GUESTS:=["Sol","Neve","Orr"]
const ORDERS:=["Light and grassy","Sweet with a red tint","Dark and bitter"]
const TEA:=["Ember red","Jade leaf","Night roast"]
const TONES:=[ROSE,GREEN,GOLD]
const RECIPE:=[1,0,2]
const TEMPS:=[.69,.47,.83]
var crew
var s
var duty:=""
var completed:=false
var stage:=0
var elapsed:=0.
var flash:=0.
var prompt:=""
var color:=GOLD
var hook:=Vector2i(0,2)
var previous:=Vector2.ZERO
var carrying:=false
var step_t:=0.
var moves:=0
var tune:=Vector2i(2,0)
var tin:=0
var steep:=-1.
var runner:Actor
var gates:Node3D
var turned:=false
var start_time:=0.
var pos:=0.
var first_win:=false
var old_mode:=""

func build(residents):
	crew=residents
	s=crew.s
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()
	runner=s.npcs.jogger.a
	gates=Node3D.new()
	gates.name="CherryDash"
	s.cy.terrace.add_child(gates)
	gates.hide()
	for x in [START,TURN]:
		var n:=Node3D.new()
		gates.add_child(n)
		n.transform=G.spot(x,430.)
		var g:=F.new()
		var accent:=GREEN if x==START else GOLD
		g.paint(Color("1a2934"),.33,.44)
		g.bevel(Vector3(0,3.8,0),Vector3(.124,1.03,4.52),Basis.IDENTITY,.024)
		for side:float in [-1.,1.]:
			g.rod(Vector3(0,4.28,side*2.09),Vector3(0,4.55,side*2.09),.044)
			g.paint(accent,.28,.17,1.94,F.PULSE)
			g.rod(Vector3(0,0,side*3.72),Vector3(0,4.,side*3.72),.064)
			g.rod(Vector3(0,4.,side*3.72),Vector3(0,4.55,side*3.),.053)
			g.box(Vector3(0,4.55,side*1.5),Vector3(.107,.09,3.))
			var l:=Kit.label(n,"FINISH" if x==START else "TURN BACK",Vector3(side*.066,3.8,0),80,accent,1.,Vector3(0,90.*side,0),Kit.Type.DIN,"glass")
			l.pixel_size=.0081
		for j in 16:
			g.paint(accent,.31,.21,1.6)
			g.box(Vector3(0,.026,(j-7.5)*.46),Vector3(.37,.027,.38))
		g.place(n,"Gate",W.lit([]),115.)

func start(id:String):
	var p:PlayerTP=s.ch.pl
	if duty!="" or s.ch.busy or not p.control or p.passenger:return
	duty=id
	s.ch.busy=true
	stage=0
	elapsed=0.
	completed=false
	prompt=""
	flash=0.
	color=GOLD
	hook=Vector2i(0,2)
	previous=Vector2(hook)
	carrying=false
	moves=0
	step_t=0.
	tune=Vector2i(2,0)
	tin=0
	steep=-1.
	s.hud.hint_t=0.
	s.hud.prompt_txt=""
	old_mode=s.hud.mode
	s.hud.mode="cine"
	s.game.take_mouse()
	if id=="jogger":
		gates.show()
		turned=false
		start_time=0.
		pos=crew.to_local(runner.global_position).x
		p.yaw=rad_to_deg(crew.global_basis.get_euler().y)-90.
	else:p.control=false
	show()
	queue_redraw()

func _end(message:=""):
	var p:PlayerTP=s.ch.pl
	if duty=="jogger":
		gates.hide()
		s.npcs.jogger.i=0
		s.npcs.jogger.wait=0.
		runner.state="idle"
		runner.speed=0.
	p.control=true
	s.ch.busy=false
	s.hud.mode=old_mode
	s.talk_cd=.46
	s.game.take_mouse()
	duty=""
	hide()
	if message!="":s.hud.show_hint(message,4.)

func _win():
	s.game.sfx.play("objective",-6.)
	completed=true
	first_win=not crew.wins.has(duty)
	if first_win:
		crew.wins[duty]=true
		s._earn(Story.DUTIES[duty][3])
		crew.refresh()
	if duty=="jogger":
		s.game.sfx.speak(duty,"You got me!")
		_end("Rhea   /   You got me!    %.2f s"%start_time+("    +110 cr" if first_win else ""))
	else:
		flash=0.
		prompt=Story.DONE[duty]
		if duty=="rook" and not first_win:prompt="Three cases in the right berths. Good work, Captain."
		s.game.sfx.speak(duty,prompt)
		s.npcs[duty].a.state="wave"

func _note(t:String):
	prompt=t
	flash=1.8

func handle(e:InputEvent)->bool:
	if duty=="" or not (e is InputEventKey and e.pressed):return false
	var key:Key=e.keycode
	if duty=="jogger":
		if key==KEY_Q:
			_end("Cherry dash   /   Left the course")
			return true
		return false
	if key==KEY_ESCAPE:
		_end("" if completed else "Shift cancelled   /   Talk to the crew to try again")
		return true
	if key in [KEY_F,KEY_ENTER,KEY_SPACE] and not e.echo and elapsed>.18:
		if completed:_end()
		elif duty=="rook":_lift()
		elif duty=="sena":_lock()
		else:_pour()
		return true
	if completed:return true
	var v:=Vector2i.ZERO
	match key:
		KEY_A,KEY_LEFT:v.x=-1
		KEY_D,KEY_RIGHT:v.x=1
		KEY_W,KEY_UP:v.y=-1
		KEY_S,KEY_DOWN:v.y=1
		KEY_1,KEY_2,KEY_3:
			if duty=="teahand" and steep<0.:tin=key-KEY_1
	if v==Vector2i.ZERO:return true
	s.game.sfx.play("blip",-11.)
	match duty:
		"rook":
			var next:=hook+v
			if next in WALL:_note("Bulkhead ahead. Go around.")
			elif Rect2i(0,0,7,5).has_point(next):
				previous=Vector2(hook)
				hook=next
				step_t=.1
				moves+=1
				flash=0.
		"sena":
			tune.x=clampi(tune.x+v.x,1,9)
			tune.y=posmod(tune.y-v.y,8)
			flash=0.
		"teahand":
			if steep<0.:tin=posmod(tin+v.x+v.y,3)
	return true

func _lift():
	if carrying and hook==BAYS[stage]:
		s.game.sfx.play("clunk",-8.)
		carrying=false
		stage+=1
		if stage==3:_win()
		else:_note("Delivered. Pick up the next case.")
	elif not carrying and hook==CASES[stage]:
		s.game.sfx.play("lock",-4.)
		carrying=true
		_note("Sling locked. Move to the striped berth.")
	else:_note("Line up directly over the striped berth." if carrying else "Move over the amber case first.")

func _lock():
	var target:Vector2i=SIGNALS[stage]
	if tune==target:
		s.game.sfx.play("scan",-9.)
		stage+=1
		if stage==3:_win()
		else:_note(["","Weather buoy   /   carrier acquired","Telemetry   /   coordinates acquired"][stage])
	elif target.x!=tune.x:_note("Add more peaks with D." if target.x>tune.x else "Fewer peaks. Try A.")
	else:_note("Frequency matched. Shift the phase with W or S.")

func _pour():
	if tin!=RECIPE[stage]:
		_note("That's the wrong tin. Read the order again.")
		return
	if steep<0.:
		s.game.sfx.play("hiss",-13.)
		steep=0.
		flash=0.
		return
	if absf(steep-TEMPS[stage])<=.106:
		s.game.sfx.play("trade",-8.)
		stage+=1
		steep=-1.
		if stage==3:_win()
		else:_note("Perfect. Next order.")
	else:
		_note("Too light. Steep a little longer." if steep<TEMPS[stage] else "Too strong. Try a shorter steep.")
		steep=-1.

func tick(dt:float,p:PlayerTP,lp:Vector3):
	if duty=="":return
	elapsed+=dt
	flash=maxf(0.,flash-dt)
	step_t=maxf(0.,step_t-dt)
	if duty=="jogger":_race(dt,p,lp)
	elif not completed and steep>=0.:
		steep+=dt*.27
		if steep>1.:
			steep=-1.
			_note("Oversteeped. Try another cup.")
	queue_redraw()

func _race(dt:float,p:PlayerTP,lp:Vector3):
	if absf(lp.z-430.)>5.2 or lp.x<START-7. or lp.x>TURN+11. or s.explore.floor_id(lp)!=3:
		_end("Cherry dash   /   Stay on Cherry Walk. Return for another try.")
		return
	var old:=pos
	if elapsed<3.:
		pos=move_toward(pos,START,dt*2.4)
		if lp.x>START+1.4:
			elapsed=0.
			_note("Step behind the green line")
	else:
		start_time=elapsed-3.
		var distance:=start_time*6.32
		pos=START+(TURN-START)-absf(TURN-START-distance)
		if lp.x>=TURN-.34 and absf(lp.z-430.)<=3.72:turned=true
		if turned and lp.x<=START+.12 and absf(lp.z-430.)<=3.72:
			_win()
			return
		if distance>=2.*(TURN-START):
			s.game.sfx.speak("jogger","I got there first. Race me again whenever you're ready.")
			_end("Rhea   /   I got there first. Race me again whenever you're ready.")
			return
	var where:=G.spot(pos,428.45,0.,.1).origin
	runner.global_position=crew.to_global(where)
	runner.state="walk" if absf(pos-old)>.001 else "stretch"
	runner.speed=absf(pos-old)/maxf(dt,.0001)
	var yaw:float=crew.global_basis.get_euler().y+(-PI*.5 if pos>=old else PI*.5)
	runner.global_rotation.y=lerp_angle(runner.global_rotation.y,yaw,1.-exp(-dt*14.))
	s.npcs.jogger.it.pos=runner.global_position+Y*1.2

func _tx(x:float,y:float,msg:String,size:int,c:Color,font:Font=Ui.mono):
	Ui.text(self,Vector2(x,y),msg,size,c,font,HORIZONTAL_ALIGNMENT_LEFT,-1.,0.)

func _draw():
	if duty=="":return
	var k:=minf(size.x/1600.,size.y/900.)
	draw_set_transform((size-Vector2(1600,900)*k)*.5,0.,Vector2.ONE*k)
	if duty=="jogger":
		_race_panel()
		return
	var accent:Color={"rook":GOLD,"sena":ICE,"teahand":GREEN}[duty]
	Ui.soft(self,Rect2(259,90,1082,720),Color("051220f8"),19,19,22,22)
	draw_rect(Rect2(312,133,5,70),accent)
	_tx(340,154,"RELAY    /    "+Story.PEOPLE[duty][1].to_upper()+"    /    "+Story.PEOPLE[duty][0].to_upper(),16,accent)
	_tx(338,203,Story.DUTIES[duty][0],46,LIGHT,Ui.head)
	_tx(1070,171,"SHIFT   %02d / 03"%mini(stage+1,3),18,MUTED)
	for i in 3:draw_rect(Rect2(1070+i*61,188,53,6),accent if stage>i else Color("344b5d"))
	draw_line(Vector2(314,228),Vector2(1286,228),Color("324459"),1.5)
	if completed:
		for j in 4:draw_arc(Vector2(800,396),51.+j*15.,elapsed*.4+j,elapsed*.4+j+4.84,68,Color(accent,1.-.22*j),2.,true)
		draw_polyline(PackedVector2Array([Vector2(779,396),Vector2(795,411),Vector2(823,381)]),accent,6.,true)
		Ui.text(self,Vector2(0,562),"SHIFT COMPLETE",40,LIGHT,Ui.head,HORIZONTAL_ALIGNMENT_CENTER,1600)
		Ui.text(self,Vector2(0,609),prompt,22,LIGHT,Ui.body_m,HORIZONTAL_ALIGNMENT_CENTER,1600)
		Ui.text(self,Vector2(0,655),"+%d cr"%Story.DUTIES[duty][3] if first_win else "Practice complete",21,accent,Ui.mono,HORIZONTAL_ALIGNMENT_CENTER,1600)
		_tx(325,751,"[ F ]   Return to the station",18,LIGHT)
		return
	var keys:=""
	match duty:
		"rook":
			_cargo()
			keys="W A S D    Move hook       F    "+("Release" if carrying else "Pick up")
		"sena":
			_signal()
			keys="A / D    Frequency      W / S    Phase      F    Lock"
		"teahand":
			_tea()
			keys="1 / 2 / 3    Choose tin     F    "+("Lift strainer" if steep>=0. else "Start steeping")
	draw_line(Vector2(314,709),Vector2(1286,709),Color("324459"),1.5)
	_tx(324,750,keys,18,LIGHT)
	_tx(1132,750,"ESC   Leave",17,MUTED)
	if flash>0.:_tx(324,688,prompt,19,GOLD,Ui.body_m)

func _race_panel():
	Ui.soft(self,Rect2(472,36,656,138),Color("061725ee"),17.,17.,12.,12.)
	_tx(508,75,"CHERRY DASH    /    RHEA",16,GREEN)
	_tx(945,75,"Q   Leave",15,MUTED)
	var dist:float=crew.to_local(s.ch.pl.global_position).x
	var title:="Turn at amber" if not turned else "Back to green"
	if elapsed<3.:title=prompt if flash>0. else "Ready   %d"%ceili(3.-elapsed)
	else:title+="   /   %d m"%ceili(absf(dist-(START if turned else TURN)))
	_tx(507,114,title,26,LIGHT,Ui.head)
	_tx(941,114,"%05.2f s"%start_time,20,GOLD)
	draw_rect(Rect2(508,140,584,3),Color("48606a"))
	for j in 2:
		var fraction:float=(pos if j else dist)-START
		draw_circle(Vector2(508+584*clampf(fraction/(TURN-START),0.,1.),141+(5 if j else -5)),6.,GOLD if j else GREEN)
	Ui.soft(self,Rect2(542,787,516,58),Color("061725ee"),16,16,12,12)
	_tx(577,823,"SHIFT   Sprint     •     Stay inside the gates",18,LIGHT,Ui.body_m)

func _cargo():
	var origin:=Vector2(344,276)
	var cell:=73.
	for i in 7:
		for j in 5:
			var v:=Vector2i(i,j)
			var center:=origin+Vector2(v)*cell+Vector2(34,34)
			var rect:=Rect2(center-Vector2.ONE*34,Vector2.ONE*68)
			draw_rect(rect,Color("203749") if v in WALL else Color("102637"))
			if v in WALL:
				for l in 6:
					var d:=l*10.
					draw_line(rect.position+Vector2(4+d,4),rect.position+Vector2(4+d,63),Color("385260"),3.)
			elif v==BAYS[stage]:
				draw_rect(rect.grow(-4.),GREEN,false,2.)
				for m in 5:draw_line(rect.position+Vector2(16+m*10,14),rect.position+Vector2(6+m*10,54),Color(GREEN,.4),4.)
			elif not carrying and v==CASES[stage]:
				draw_rect(rect.grow(-13.),GOLD)
				for m in [-1.,1.]:draw_line(center+Vector2(m*12,-21),center+Vector2(m*12,21),INK,3.)
	var cursor:=origin+previous.lerp(Vector2(hook),1.-step_t*10.)*cell+Vector2(34,34)
	draw_line(Vector2(cursor.x,256),Vector2(cursor.x,655),Color(ICE,.36),1.5)
	draw_line(Vector2(328,cursor.y),Vector2(869,cursor.y),Color(ICE,.36),1.5)
	if carrying:draw_rect(Rect2(cursor-Vector2.ONE*16.,Vector2.ONE*32.),GOLD)
	draw_arc(cursor,28.,elapsed,elapsed+5.5,40,ICE,4.,true)
	for j in 4:
		var b:=Vector2.from_angle(j*PI*.5)
		draw_line(cursor+b*21.,cursor+b*34.,ICE,4.)
	_tx(910,310,"CARGO   %02d"%(stage+1),17,GOLD)
	_tx(910,359,["Orchard pears","Medical glass","Survey lens"][stage],32,LIGHT,Ui.head)
	_tx(910,413,"Sling locked" if carrying else "Sling open",23,ICE,Ui.body_m)
	_tx(910,462,"Amber square   /   Collection",20,GOLD,Ui.body)
	_tx(910,497,"Mint stripes   /   Delivery",20,GREEN,Ui.body)
	_tx(910,532,"Steel bars   /   Keep clear",20,MUTED,Ui.body)
	_tx(910,611,"%03d   MOVES"%moves,20,MUTED)

func _signal():
	var goal:Vector2i=SIGNALS[stage]
	var box:=Rect2(329,280,941,246)
	draw_rect(box,Color("0d2634"))
	for j in 25:draw_line(box.position+Vector2(j*39.2,0),box.position+Vector2(j*39.2,246),Color(ICE,.09))
	for j in 7:draw_line(box.position+Vector2(0,41*j),box.position+Vector2(941,41*j),Color(ICE,.13))
	for i in 2:
		var q:=goal if i==0 else tune
		var pts:=PackedVector2Array()
		for j in 471:
			var a:=TAU*(j/470.*q.x+q.y/8.)
			pts.append(Vector2(329.+2*j,403.+81*sin(a)+14.*sin(2.*a)))
		draw_polyline(pts,GOLD if i==0 else ICE,5. if i==0 else 2.8,true)
	var sweep:=329.+fmod(elapsed*.29,1.)*941.
	draw_line(Vector2(sweep,280),Vector2(sweep,526),Color(LIGHT,.52),1.6)
	_tx(330,264,["01   CARRIER","02   TELEMETRY","03   IDENTIFIER"][stage],16,GOLD)
	_tx(1013,264,"MATCH THE AMBER TRACE",16,ICE)
	for j in 2:
		var x:=334+j*504
		_tx(x,578,("FREQUENCY     %d"%tune.x) if j==0 else ("PHASE     %03d°"%(tune.y*45)),21,LIGHT)
		for m in (9 if j==0 else 8):
			var on:=m==(tune.x-1 if j==0 else tune.y)
			draw_rect(Rect2(x+44*m,603,37,18),ICE if on else Color("243e50"))
	if tune==goal:_tx(1071,659,"LOCK READY",18,GREEN)

func _tea():
	_tx(332,279,"ORDER   %02d     /     "%(stage+1)+GUESTS[stage].to_upper(),18,GREEN)
	_tx(332,339,ORDERS[stage],40,LIGHT,Ui.head)
	for i in 3:
		var y:=385.+79.*i
		var r:=Rect2(330,y,410,68)
		var c:Color=TONES[i]
		draw_rect(r,Color(c,.17 if tin==i else .04))
		if tin==i:draw_rect(r,c,false,1.6)
		draw_rect(Rect2(352,y+19,26,33),c)
		draw_rect(Rect2(350,y+14,30,4),LIGHT)
		_tx(408,y+43,"[%d]    "%(i+1)+TEA[i],22,c,Ui.body_m)
	var c:Color=TONES[tin]
	var water:=maxf(0.,steep)
	for i in 4:
		var pts:=PackedVector2Array()
		for j in 42:
			pts.append(Vector2(934.+i*38+sin(elapsed*2.+j*.152+i)*11,396.-j*2.76))
		draw_polyline(pts,Color(c,.14+water*.25),3.,true)
	draw_arc(Vector2(1125,450),51.,-PI*.5,PI*.5,40,LIGHT,9.,true)
	draw_colored_polygon(PackedVector2Array([Vector2(861,398),Vector2(1134,398),Vector2(1100,535),Vector2(897,535)]),Color("d8e2d9"))
	draw_colored_polygon(PackedVector2Array([Vector2(870,412),Vector2(1125,412),Vector2(1094,526),Vector2(903,526)]),Color("394343").lerp(c,water))
	draw_line(Vector2(845,542),Vector2(1154,542),LIGHT,7.)
	draw_rect(Rect2(803,596,405,22),Color("283d4b"))
	draw_rect(Rect2(803+405*(TEMPS[stage]-.106),596,405*.212,22),GOLD)
	draw_rect(Rect2(800+405*water,588,6,38),LIGHT)
	_tx(810,660,"Lift in the gold band",18,MUTED)
