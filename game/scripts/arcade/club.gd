extends Control
## Chapter-local games, opponent records, medals and input isolation.
const Base=preload("res://scripts/arcade/challenge.gd")
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const TYPES:=[
	preload("res://scripts/arcade/orbit.gd"),
	preload("res://scripts/arcade/hangar.gd"),
	preload("res://scripts/arcade/lander.gd"),
	preload("res://scripts/arcade/hockey.gd"),
	preload("res://scripts/arcade/grid.gd"),
	preload("res://scripts/arcade/pond.gd")]
const TITLES:=["Last Orbit","Firefly Watch","Soft Landing","Flux Hockey","Night Line","Moonwell Angling"]
const TINT:=[Color("ffc47b"),Color("ffad62"),Color("a8cfff"),Color("63f1de"),Color("ffce60"),Color("91ebbc")]
const HOSTS:=[["patron0","mech1"],["orla","nima"],["cass","teaguest1"],["tkid0","seat_c"]]
# Format: activity, first-win fee, invitation, win and loss reactions.
const BOOK:={
	"patron0":[0,65,"Play Last Orbit with Vale","Seven cards. One trip round the sun. Watch which cards I let go cheap.","You saved your best card for the right planet. Want another hand?","You can let a small planet go. Keep an eye on the next prize."],
	"mech1":[1,85,"Run the firefly scan","My visor tags faulty units in amber. Scan three per wave. Let the blue couriers through.","The dock lights are steady. I owe you a shift.","The blue ones have pilots waiting on parts. Let them through."],
	"orla":[2,100,"Fly the landing simulator","Catch the floating beacon, then settle on the striped pad. Tap the jets early.","That landing barely stirred the dust. Ready for another moon?","Watch the speed at the last metre. Short taps on the jets."],
	"nima":[0,80,"Challenge Nima at Last Orbit","I like a steady pulse. Sometimes I take the small pots while you wait for the big one.","You read me like a chart. I'll deal the next hand.","Four modest prizes can outweigh one magnificent one."],
	"cass":[3,90,"Play a game of Flux Hockey","I'll take the coral end. First to three goals. Try a bank shot off the rail.","You have a wicked forehand. Best of another three?","Go for the corners. I can't be in two places."],
	"teaguest1":[4,75,"Rewire the night train","I made a model of the lighting grid. Spin the tiles until every lamp gets power.","The last car lit up. You should ride it tonight.","Start with the corners. No line can run off the edge."],
	"tkid0":[5,55,"Go fishing with Pip","Watch the shadows. Drop the line over one and reel it in. We put them all back.","There! Did you see the tail? Kit still thinks it's two fish.","Let the fish run a little when it pulls."],
	"seat_c":[0,95,"Challenge Bess at Last Orbit","I used to play for orchard space. I won't let a rich planet slip by twice.","Well played. Next season, we play for apples.","Count what I've spent. You'll know what I've got left."]}
var crew
var s
var host:=""
var kind:=-1
var game_round:Base
var rng:=RandomNumberGenerator.new()
var held:={}
var stats:={}
var followups:={}
var medals:={}
var fish:={}
var records:=[[],[],[],[]]
var helping:=false
var result:=false
var win:=false
var prize:=0
var message:=""
var score:=0
var record:=false
var result_time:=0.
var old_mode:=""
var badge:MeshInstance3D
var made_badge:=false
var gap:=0.

func build(residents):
	crew=residents
	s=crew.s
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()
	rng.randomize()
	for deck in 4:
		for id in HOSTS[deck]:
			var who:Array=crew.Story.PEOPLE[id]
			stats[id]={"wins":0,"losses":0,"best":0}
			records[deck].append({"person":id,"arcade":true,"deck":deck,"at":crew.to_local(s.npcs[id].a.global_position),"title":TITLES[BOOK[id][0]],"desc":who[0],"via":"upper" if id=="orla" else ""})
			crew._badge(s.npcs[id].a,id)
	refresh()

func refresh():
	for deck in records:
		for d in deck:
			var id:String=d.person
			var name_:String=crew.Story.PEOPLE[id][0]
			var done:bool=stats[id].wins>0
			var label:Label3D=crew.routines[id].tag
			label.modulate=Base.TEAL if done else Base.GOLD
			label.text=("✓  " if done else "◆  ")+name_.to_upper()+"   /   "+d.title.to_upper()
			d.desc=name_+"    /    "+("Best %d"%stats[id].best if done else "+%d cr"%BOOK[id][1])

func reaction(id:String)->String:
	# Let the conversation return to earlier quest topics after the debrief.
	var words:String=followups.get(id,"")
	followups.erase(id)
	return words

func _notification(what:int):
	if what==NOTIFICATION_PAUSED:held.clear()

func start(id:String):
	var p:PlayerTP=s.ch.pl
	if host!="" or s.ch.busy or not p.control or p.passenger:return
	host=id
	kind=BOOK[host][0]
	old_mode=s.hud.mode
	s.ch.busy=true
	p.control=false
	s.hud.mode="cine"
	s.hud.hint_t=0.
	s.hud.prompt_txt=""
	s.game.set_ui_mouse(true)
	s.game.take_mouse()
	show()
	_deal()

func _deal():
	if s.game.sfx.speaker==host:s.game.sfx.silence()
	if game_round:game_round.cleanup()
	result=false
	win=false
	message=""
	prize=0
	record=false
	score=0
	helping=false
	made_badge=false
	gap=.15
	held.clear()
	game_round=TYPES[kind].new()
	game_round.ui=self
	game_round.rng=rng
	game_round.accent=TINT[kind]
	game_round.setup()
	queue_redraw()

func leave():
	if s.game.sfx.speaker==host:s.game.sfx.silence()
	game_round.cleanup()
	game_round=null
	held.clear()
	s.hud.mode=old_mode
	s.game.set_ui_mouse(false)
	s.game.take_mouse()
	s.ch.pl.control=true
	s.ch.busy=false
	s.talk_cd=.48
	host=""
	hide()

func finish(won:bool,points:int,summary:String):
	if result:return
	result=true
	result_time=0.
	win=won
	message=summary
	score=points
	prize=0
	var data:Dictionary=stats[host]
	followups[host]=BOOK[host][4 if won else 5]
	s.game.sfx.play("objective" if won else "denied",-7.)
	s.game.sfx.speak(host,followups[host])
	record=won and points>data.best
	if won:
		if not data.wins:
			prize=BOOK[host][1]
			s._earn(prize)
			match host:
				"tkid0":followups.tkid1="Pip drew your catch on my sleeve. That's definitely one fish."
				"mech1":followups.hand1="Every little amber light went out. Fenn's finally going to get some sleep."
				"teaguest1":followups.walker1="Neve showed me how you wired the night train. No missing lamps now."
				"cass":followups.grp0_1="Cass is still at the table trying to work out how you got that last one in."
				"orla":followups.kid="Orla says she knows someone who can land on a postage stamp. Was it you?"
				"patron0":followups.patron1="Vale still deals out your winning hand every time someone asks for a game."
		medals[kind]=true
		data.wins+=1
		data.best=maxi(data.best,score)
		refresh()
		_pin()
	else:data.losses+=1
	held.clear()
	queue_redraw()

func _pin():
	var player:PlayerTP=s.ch.pl
	if medals.size()!=TITLES.size() or is_instance_valid(badge) or player.actor.model:return
	var f:=F.new()
	f.paint(Base.INK,.23,.55)
	f.rod(Vector3.ZERO,Vector3.BACK*.006,.066,-1.,32)
	f.paint(Base.GOLD,.26,.65,1.05)
	f.ring(Vector3.BACK*.008,Vector3.BACK,.063,.003,36,6)
	for i in 6:
		var q:=Basis(Vector3.BACK,i*TAU/6.)*Vector3(0,.04,.01)
		f.paint(TINT[i],.31,.41,1.42)
		f.ball(q,Vector3.ONE*.01)
	f.paint(Base.PAPER,.27,.28,1.35)
	f.ring(Vector3.BACK*.009,Vector3.BACK,.018,.004)
	badge=f.place(player.actor.J.chest,"SixLights",W.lit([]),20.)
	badge.position=Vector3(0,.127,.305)
	player._meshes.append(badge)
	made_badge=true

func tick(dt:float):
	for deck in records:
		for d in deck:
			if not s.npcs[d.person].route.is_empty():d.at=crew.to_local(s.npcs[d.person].a.global_position)
	if host=="":return
	gap=maxf(0.,gap-dt)
	if result:result_time+=dt
	elif not helping:game_round.frame(minf(dt,.1))
	queue_redraw()

func _scale()->float:return maxf(.001,minf(size.x/1600.,size.y/900.))
func _offset()->Vector2:return (size-Vector2(1600,900)*_scale())*.5
func point(p:Vector2)->Vector2:return (p-_offset())/_scale()

func handle(e:InputEvent)->bool:
	if host=="":return false
	if e is InputEventKey:
		var k:int=e.keycode
		if not e.pressed:
			held.erase(k)
			return true
		if e.echo:return true
		if k==KEY_ESCAPE:
			if helping:helping=false
			else:leave()
			return true
		if gap>0.:return true
		if result:
			if result_time>.35:
				if k==KEY_R:_deal()
				elif game_round.confirm(k):leave()
			return true
		if k==KEY_H:
			helping=not helping
			held.clear()
		elif not helping:
			held[k]=true
			game_round.press(k)
	elif e is InputEventMouseMotion and not result and not helping:
		game_round.hover(point(e.position))
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:held.erase(-1)
		elif gap<=0.:
			var at:=point(e.position)
			if result:
				if result_time>.35 and Rect2(508,591,280,60).has_point(at):_deal()
				elif result_time>.35 and Rect2(812,591,280,60).has_point(at):leave()
			elif helping:helping=false
			elif Rect2(1150,744,142,65).has_point(at):
				helping=true
				held.clear()
			elif Rect2(1292,744,140,65).has_point(at):leave()
			elif Base.FIELD.has_point(at):
				held[-1]=true
				game_round.click(at)
	return true

func _draw():
	if host=="":return
	var g:=game_round
	var col:Color=g.accent
	draw_rect(Rect2(Vector2.ZERO,size),Color("03081352") if g.real_world else Color("03081391"))
	draw_set_transform(_offset(),0.,Vector2.ONE*_scale())
	if not g.real_world:
		Ui.soft(self,Rect2(138,79,1324,742),Color("08121ef9"),22,22,22,22)
	else:
		Ui.soft(self,Rect2(138,79,1324,115),Color("08121ef4"),20,20,18,18)
		Ui.soft(self,Rect2(138,683,1324,138),Color("08121ef4"),20,20,18,18)
	Ui.hgrad(self,Rect2(180,99,640,3),col,Color(col,0.))
	g.txt(181,134,"OFF DUTY     /     "+str(crew.Story.PEOPLE[host][0]).to_upper()+"    •    "+str(crew.Story.PEOPLE[host][1]).to_upper(),17,col)
	g.txt(180,181,TITLES[kind],43,Base.PAPER,Ui.head)
	g.right(1418,135,"SIX LIGHTS     %d / 6"%medals.size(),16,Base.FAINT)
	for i in 6:
		var c:Color=TINT[i] if medals.has(i) else Color("344959")
		g.badge(Vector2(1210+i*39,168),11.,c)
		if i==kind:g.ring(Vector2(1210+i*39,168),15.,col,1.4)
	g.right(1130,171,"" if result else g.status,22,col)
	g.paint()
	g.particles()
	if helping or result:
		draw_rect(Base.FIELD,Color("050e1af7"))
		if helping:
			g.mid(800,296,"HOW TO PLAY",36,col)
			for i in g.help.size():g.mid(800,366+i*51,g.help[i],24,Base.PAPER,Ui.body_m)
			g.mid(800,617,"[ H ]   RESUME",20,col,Ui.mono)
		else:
			g.mid(800,280,"PERSONAL BEST" if record else ("ROUND WON" if win else "ROUND LOST"),22,col if win else Base.CORAL,Ui.mono)
			g.mid(800,354,message,42)
			g.mid(800,407,"SCORE   %04d      BEST   %04d      /      %d W   %d L"%[score,stats[host].best,stats[host].wins,stats[host].losses],20,Base.FAINT,Ui.mono)
			g.mid(800,469,crew.Story.PEOPLE[host][0]+"    /    "+BOOK[host][4 if win else 5],23,Base.PAPER,Ui.body_m)
			var bonus:="First win    +%d cr"%prize if prize else ("Rematch   /   Practice round" if win else "No credits lost")
			if made_badge:bonus+="     •     Six Lights backpack pin unlocked"
			g.mid(800,532,bonus,24,col)
			for i in 2:
				g.box(508+i*304,591,280,60,col if i==0 else Color("25394a"))
				g.mid(648+i*304,629,["[ R ]   Play again","[ F ]   Leave"][i],23,Base.INK if i==0 else Base.PAPER)
	g.line(Vector2(180,741),Vector2(1420,741),Color("2f4557"),1.4)
	if not result:
		g.txt(182,719,g.callout if g.remaining>0. else g.goal,24,col if g.remaining>0. else Base.PAPER,Ui.body_m)
		g.txt(182,783,g.keys,19,Base.PAPER)
		g.txt(1162,783,"H  Rules",19,col)
		g.txt(1302,783,"Esc  Exit",19,Base.FAINT)
	else:g.mid(800,778,"Six Lights   /   Backpack pin earned" if medals.size()==6 else "Win all six types of game to earn the Six Lights pin.",22,Base.FAINT,Ui.body_m)
