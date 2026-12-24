extends SceneTree
## Isolated mechanics checks. Run without constructing the station.
const Grid=preload("res://scripts/arcade/grid.gd")
const Hockey=preload("res://scripts/arcade/hockey.gd")
const Lander=preload("res://scripts/arcade/lander.gd")
const Pond=preload("res://scripts/arcade/pond.gd")
var rng:=RandomNumberGenerator.new()
var held:={}
var s:Dictionary
var fish:={}
var win:=false
var result:=false
var errors:=0

func _initialize():
	s={"game":{"sfx":self}}
	go.call_deferred()
func play(_a,_b=0):
	pass
func finish(w:bool,_score:int,_text:String):
	win=w
	result=true
func check(ok:bool,what:String):
	if not ok:
		print("FAIL ",what)
		errors+=1
func start(g):
	result=false
	win=false
	held.clear()
	g.ui=self
	g.rng=rng
	g.setup()
func rally(fps:int,index:int)->int:
	var g:=Hockey.new()
	start(g)
	var last:=Vector2.ZERO
	var still:=0
	for j in 180*fps:
		if g.serving and g.pause<=0.:g.press(KEY_F)
		if not g.serving:
			var a:Vector2=g.puck
			var at:=Vector2(370,442)
			if a.x<805.:
				at=Vector2(a.x-22.,a.y+clampf((a.y-428.)*.058,-14.,14.)+7.)
				if a.distance_to(g.mallet[0])<127. and g.cooldown<=0.:g.press(KEY_F)
			g.hover(at.clamp(Vector2(322,266),Vector2(766,618)))
		g.frame(1./fps)
		if result:return int(win)
		if j%fps==0:
			if g.puck.distance_to(last)<12.:still+=1
			else:still=0
			last=g.puck
			if still>=3:
				print("JAM ",fps," ",index," ",g.puck," ",g.v," ",g.mallet)
				return -1
		if not Rect2(280,225,1040,440).has_point(g.puck):
			check(false,"puck left field")
			return -1
	return -2

func go():
	rng.seed=23
	for fps in [20,30,60,120]:
		var counts:=[0,0,0,0]
		for i in 12:
			var outcome:=rally(fps,i)
			counts[outcome+2]+=1
		print("HOCKEY ",fps,"   long / stuck / lost / won    ",counts)
		check(counts[0]+counts[1]==0 and counts[3]>0,"hockey at "+str(fps))
	for i in 200:
		var g:=Grid.new()
		start(g)
		check(g.lit.size()<20 and g.layout.size()==20,"unsolved initial grid")
		for j in 20:
			g.cursor=j
			for k in 3:
				if result or g.tiles[j]==g.layout[j]:break
				g.turn(1)
		check(result and win and g.lit.size()==20 and g.moves<=g.budget,"solvable board "+str(i))
	print("GRID 200 layouts")
	var wires:=Grid.new()
	start(wires)
	wires.cursor=wires.tiles.find(1)
	if wires.cursor<0:wires.cursor=wires.tiles.find(2)
	if wires.cursor<0:wires.cursor=0
	for j in wires.budget:wires.turn(1)
	check(result and not win,"budget loss")
	var home:=Hockey.new()
	start(home)
	for i in 3:
		home.serving=false
		home.pause=0.
		home.puck=Vector2(305,442)
		home.v=Vector2(-440,0)
		home.frame(.02)
	check(result and not win and home.score==[0,3],"Cass wins on the third goal")
	var g:=Lander.new()
	start(g)
	g.press(KEY_F)
	for i in 150:
		g.frame(1./30.)
		if result:break
	check(result and not win,"uncontrolled descent")
	for id in 6:
		var game:=Pond.new()
		start(game)
		for j in 6:
			game.fish[j].x=550.+j*4 if j==id else 1185.
			game.fish[j].v=6.
		game.hover(Vector2(555,300))
		game.press(KEY_F)
		for j in 450:
			if game.cast==2 and game.tension<.55:held[KEY_F]=true
			else:held.clear()
			game.frame(1./30.)
			if result:break
		check(result and win and fish.has(id),"species "+str(id))
	var line:=Pond.new()
	start(line)
	line.hover(line.where(0))
	line.press(KEY_F)
	held[KEY_F]=true
	for j in 210:
		line.frame(1./30.)
		if result:break
	check(result and not win,"overtension")
	print("FISH ",fish.size()," species")
	print("RULES OK" if errors==0 else "RULES FAIL")
	quit(1 if errors else 0)
