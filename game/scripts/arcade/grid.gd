extends "res://scripts/arcade/challenge.gd"
## Build a spanning tree, scramble its couplers, and budget a valid solution.
const DIR:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const ORIGIN:=Vector2(265,229)
const SIZE:=105.
const SOURCE:=10
var layout:=[]
var tiles:=[]
var lit:={}
var moves:=0
var budget:=0
var cursor:=10
var spins:={}
func setup():
	keys="WASD  Select     F / click  Rotate      Space  Rotate back"
	goal="Light every stop from the amber substation. Match the tracks on adjoining tiles."
	help=["Join the cables on adjacent tiles. Anything connected to the source glows.",
		"All 20 stops must have power. No wires should point out of the board.",
		"Click or press F for a clockwise turn. Space turns the other way.",
		"Every turn spends one charge. Start at a corner if you get stuck."]
	layout.resize(20)
	layout.fill(0)
	var stack:=[SOURCE]
	var seen:={SOURCE:true}
	while not stack.is_empty():
		var i:int=stack.back()
		var options:=[]
		for d in 4:
			var j:=neighbour(i,d)
			if j>=0 and not seen.has(j):options.append(d)
		if options.is_empty():
			stack.pop_back()
			continue
		var d:int=options[rng.randi_range(0,options.size()-1)]
		var j:=neighbour(i,d)
		layout[i]|=1<<d
		layout[j]|=1<<((d+2)%4)
		seen[j]=true
		stack.append(j)
	for i in 20:
		var turn:=rng.randi_range(0,3)
		var tile:=rotate(layout[i],turn)
		tiles.append(tile)
		for n in 4:
			if rotate(tile,n)==layout[i]:
				budget+=n
				break
	budget+=16
	trace()

func rotate(mask:int,n:int)->int:
	n=posmod(n,4)
	return ((mask<<n)|(mask>>(4-n)))&15
func neighbour(i:int,d:int)->int:
	var p:Vector2i=Vector2i(i%5,i/5)+DIR[d]
	return p.x+p.y*5 if Rect2i(0,0,5,4).has_point(p) else -1

func trace():
	lit={SOURCE:true}
	var queue:=[SOURCE]
	while not queue.is_empty():
		var i:int=queue.pop_back()
		for d in 4:
			if not (tiles[i]&(1<<d)):continue
			var j:=neighbour(i,d)
			if j<0 or lit.has(j) or not (tiles[j]&(1<<((d+2)%4))):continue
			lit[j]=true
			queue.append(j)
	status="POWER   %02d / 20       TURNS   %02d"%[lit.size(),budget-moves]

func turn(n:int):
	if tiles[cursor]==15:return
	var prev:=lit
	tiles[cursor]=rotate(tiles[cursor],n)
	spins[cursor]=-n*PI*.5
	moves+=1
	trace()
	for i in lit:
		if not prev.has(i):burst(center(i),TEAL,5)
	if lit.size()==20:end(true,1000+20*(budget-moves),"All stops live   /   %d turns"%moves)
	elif moves>=budget:end(false,lit.size()*15,"Out of charge   /   %d lit"%lit.size())
	else:ui.s.game.sfx.play("select",-10.)
func press(k:int):
	var d:int=[KEY_W,KEY_D,KEY_S,KEY_A].find(k)
	if d<0:d=[KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT].find(k)
	if d>=0:
		var j:=neighbour(cursor,d)
		if j>=0:cursor=j
	elif confirm(k):turn(-1 if k==KEY_SPACE else 1)

func hover(p:Vector2):
	if Rect2(ORIGIN,Vector2(5,4)*SIZE).has_point(p):
		var t:=Vector2i((p-ORIGIN)/SIZE)
		cursor=t.x+5*t.y
func click(p:Vector2):
	if Rect2(ORIGIN,Vector2(5,4)*SIZE).has_point(p):
		hover(p)
		turn(1)
func tick(dt:float):
	for i in spins:spins[i]=move_toward(spins[i],0.,dt*12.)
func center(i:int)->Vector2:return ORIGIN+Vector2((i%5+.5)*SIZE,(i/5+.5)*SIZE)
func paint():
	Ui.vgrad(ui,FIELD,Color("192e39"),Color("0a1721"))
	for i in 20:
		var c:=center(i)
		var color:=accent if i==SOURCE else (TEAL if lit.has(i) else Color("638295"))
		var r:=Rect2(c-Vector2.ONE*50.,Vector2.ONE*100.)
		ui.draw_rect(r,Color("153e46") if lit.has(i) else Color("182936"))
		if i==cursor:ui.draw_rect(r,accent,false,2.5)
		for j in [-42,42]:dot(c+Vector2(j,-42),2.,FAINT)
		for d in 4:
			if tiles[i]&(1<<d):
				var v:=Vector2(DIR[d]).rotated(spins.get(i,0.))
				line(c,c+v*52.5,INK,17.)
				line(c,c+v*52.5,color,8.)
				if lit.has(i):dot(c+v*fmod(time*51.,52.),3.,PAPER)
		dot(c,15.,INK)
		ring(c,12.,color,3.)
		if i==SOURCE:badge(c,8.,accent)
		elif lit.has(i):dot(c,5.,TEAL)
	txt(868,283,"LINE  03     /     NIGHT SERVICE",18,accent)
	txt(866,343,"Kessari Cross",44,PAPER,Ui.head)
	txt(869,384,"Amber feeds the grid. Mint carries power.",23,FAINT,Ui.body)
	for j in 4:
		var p:=Vector2(914,458+j*43)
		line(p,p+Vector2(392,0),Color("415e6c"),4.)
		for k in 5:
			var c:=p+Vector2(98*k,0)
			dot(c,12.,INK)
			var col:=TEAL if lit.has(j*5+k) else FAINT
			ring(c,9.,col)
			if lit.has(j*5+k):dot(c,5.,col)
	txt(869,647,"SOURCE       11       /       20 STOPS",17,FAINT)
