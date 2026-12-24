extends "res://scripts/arcade/challenge.gd"
## Both hands are public. The opponent commits before the player acts.
const COLORS:=[Color("64bcca"),Color("de7f62"),Color("aea1ee"),Color("8fbf8f"),Color("e5b663"),Color("6f9de6"),Color("ea858e")]
const NAMES:=["MIST","CINDER","TWILIGHT","FERN","HONEY","REEF","EMBER"]
var hand:=[1,2,3,4,5,6,7]
var rival:=[1,2,3,4,5,6,7]
var slate:=[1,2,3,4,5,6,7]
var turn:=0
var pot:=0
var mine:=0
var theirs:=0
var bid:=0
var chosen:=4
var play:=0
var reveal:=0.
var carry:=false
var last:=""
var style:=0
func setup():
	style=["patron0","nima","seat_c"].find(ui.host)
	for j in range(6,0,-1):
		var r:=rng.randi_range(0,j)
		var temp:int=slate[j]
		slate[j]=slate[r]
		slate[r]=temp
	help=["Both pilots start with cards 1 to 7. Each card can be played once.",
		"Play a higher number than your rival to win the lit planet's points.",
		"Ties roll into the next prize. A tied final prize stays with the host.",
		"Finish with more points. A level score goes to the host.",
		"Read the rival's remaining cards and save your best for rich planets."]
	keys="1–7  Play card      A / D  Browse      F  Commit      or click a card"
	_next()

func _next():
	pot+=slate[turn]
	carry=false
	chosen=hand[hand.size()/2]
	# Price relative to the remaining contracts drives each pilot's risk.
	var rank:=0
	for j in range(turn+1,7):
		if slate[j]<pot:rank+=1
	var mood:=rng.randi_range(-1,1)
	if style==0:rank+=mood
	elif style==1:rank+=1 if pot in [2,3,4] else -1
	else:
		if mine>=theirs or pot>=5:rank+=1
		elif pot<4:rank-=1
		if rival[clampi(rank,0,rival.size()-1)]<=hand.front():rank=0
	bid=rival[clampi(rank,0,rival.size()-1)]
	status="YOU   %02d      /      %s   %02d"%[mine,ui.crew.Story.PEOPLE[ui.host][0].to_upper(),theirs]
	goal="Higher card takes the pot. Save your big cards for the rich planets. Most points wins."

func _play(n:int):
	if reveal>0. or not hand.has(n):return
	play=n
	chosen=n
	reveal=1.46
	hand.erase(n)
	rival.erase(bid)
	carry=n==bid and turn!=6
	if n>bid:
		mine+=pot
		last="You took %d points"%pot
		burst(Vector2(808,378),GOLD)
	elif carry:last="A tie. The pot rolls over."
	else:
		theirs+=pot
		last="House takes the tied last pot" if n==bid else "Rival took %d points"%pot
	if pot>=5 and n!=bid:
		var quips:Array=["You held that one back.","I felt my pulse jump.","That one cost me a whole orchard."] if n>bid else ["This old pilot still has it.","Your pulse gave you away.","A good harvest."]
		last+="     /     "+ui.crew.Story.PEOPLE[ui.host][0]+"    "+quips[style]
	say(last,1.44)
	ui.s.game.sfx.play("select",-5.)

func tick(dt:float):
	if reveal<=0.:return
	reveal=maxf(0.,reveal-dt)
	if reveal>0.:return
	if not carry:pot=0
	if turn==6:
		end(mine>theirs,mine*50,"%d   /   %d     •     %s"%[mine,theirs,"Your orbit" if mine>theirs else "House orbit"])
	else:
		turn+=1
		_next()

func press(k:int):
	if reveal>0.:return
	if k in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
		chosen=hand[posmod(hand.find(chosen)+(1 if k in [KEY_D,KEY_RIGHT] else -1),hand.size())]
	if k>=KEY_1 and k<=KEY_7:_play(k-KEY_1+1)
	if confirm(k):_play(chosen)

func card_at(p:Vector2)->int:
	for n in hand:
		if Rect2(229+(n-1)*166,468,146,201).has_point(p):return n
	return 0
func hover(p:Vector2):
	var n:=card_at(p)
	if n and reveal<=0.:chosen=n
func click(p:Vector2):
	_play(card_at(p))

func planet(p:Vector2,n:int,r:float):
	var c:Color=COLORS[n-1]
	glow(p,r*1.52,c)
	dot(p,r,c)
	for j in 5:
		var y:=(-.62+j*.30)*r
		var x:=sqrt(maxf(0.,r*r-y*y))*.87
		line(p+Vector2(-x,y),p+Vector2(x,y),Color(INK,.16+j*.03),r*(.06+.03*(j%3)))
	dot(p+Vector2(.18,.16)*r,r*.77,Color(INK,.27))
	ring(p,r,Color(PAPER,.4),1.)
	var path:=PackedVector2Array()
	for j in 41:
		var v:=Vector2(cos(j*PI/40.)*1.34,sin(j*PI/40.)*.36)
		path.append(p+v.rotated(-.31)*r)
	ui.draw_polyline(path,Color(PAPER,.88),2.,true)
	dot(p+Vector2.from_angle(n+time*.29)*r*1.23,3.,PAPER)

func paint():
	Ui.vgrad(ui,FIELD,Color("211e34"),Color("100f20"))
	stars(FIELD,136)
	var who:String=ui.crew.Story.PEOPLE[ui.host][0].to_upper()
	txt(229,257,who+"   /   HAND",18,FAINT)
	for j in 7:
		var x:=230.+j*53.
		box(x,279,43,54,Color("53383e") if rival.has(j+1) else Color("181928"))
		mid(x+21,314,str(j+1),24,CORAL if rival.has(j+1) else Color("505265"))
	txt(229,392,["Vale follows the prize.","Nima favours the middle.","Bess plays to catch up."][style],22,PAPER,Ui.body_m)
	txt(1003,257,"PLANET    %02d / 07"%(turn+1),18,FAINT)
	for j in 7:
		var x:=1024.+j*51.
		dot(Vector2(x,306),20.,GOLD if j==turn else Color("342f47"))
		mid(x,313,str(slate[j]),20,INK if j==turn else (PAPER if j>turn else FAINT))
	txt(1003,392,"Tie rolls over  /  house wins ties" if turn<6 else "Last hand   /   house wins ties",21,PAPER,Ui.body_m)
	if reveal>0.:
		var f:=smoothstep(1.46,1.08,reveal)
		mid(800,263,"YOU     /     "+who,18,FAINT,Ui.mono)
		mid(731+f*14,368,str(play),82,TEAL)
		mid(800,350,"vs",22)
		mid(869-f*14,368,str(bid),82,CORAL)
		mid(800,412,"%d    •    %d"%[mine,theirs],23)
	else:
		planet(Vector2(800,299),slate[turn],56.)
		mid(800,409,"POT    +%d"%pot,30,GOLD)
	for j in 7:
		var x:=229.+166.*j
		var selected:=chosen==j+1 and reveal<=0.
		var y:=468. if selected else 481.
		var c:Color=COLORS[j]
		if not hand.has(j+1):
			ui.draw_rect(Rect2(x,y,146,184),Color(c,.19),false,1.5)
			mid(x+73,y+104,"%02d"%(j+1),25,Color(c,.34))
			continue
		Ui.vgrad(ui,Rect2(x,y,146,184),c.darkened(.55),Color("111526"))
		ui.draw_rect(Rect2(x,y,146,184),GOLD if selected else Color(c,.6),false,3. if selected else 1.4)
		txt(x+13,y+39,str(j+1),34,PAPER,Ui.head)
		planet(Vector2(x+73,y+88),j+1,32.)
		mid(x+73,y+161,NAMES[j],16,GOLD if selected else PAPER,Ui.mono)
