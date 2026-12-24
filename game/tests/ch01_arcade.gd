extends "res://tests/ch01_crew.gd"
## Full game scene, player inputs, and deterministic practice opponents.
var club
var held_keys:={}
func shot(id:String):
	if not render:return
	for i in 2:await RenderingServer.frame_post_draw
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/arcade/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_jpg(dir+id+".jpg",.96)

func button(k:Key,on:bool):
	if held_keys.get(k,false)==on:return
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=on
	game._input(e)
	held_keys[k]=on
func tap(k:Key):
	button(k,true)
	button(k,false)
func mouse(pt:Vector2,click:=false):
	var m:=InputEventMouseMotion.new()
	m.position=club._offset()+pt*club._scale()
	game._input(m)
	if click:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=m.position
		e.pressed=true
		game._input(e)
		e.pressed=false
		game._input(e)

func open_game(id:String)->bool:
	var n:Dictionary=shore.npcs[id]
	n.wait=2.
	await physics_frame
	if not accessible(id):
		check(false,"approach "+id)
		return false
	var offset:Vector3=st.to_local(p.global_position)-st.to_local(n.a.global_position)
	if id=="teaguest1":
		# Aim at the tracked electrician with Orr closer to the camera.
		shore.explore.track(club.records[2][1])
	if not await _speak(id,offset):return false
	if id=="teaguest1":check(shore.explore.target.is_empty(),"addressing Neve clears the games pin")
	await choose()
	var ok:bool=club.host==id and game.ui_mouse and ch.busy and not p.control
	check(ok,"start game with "+id)
	if not ok:return false
	await key(KEY_H)
	var t:float=club.game_round.time
	await key(KEY_N)
	await key(KEY_M)
	check(club.helping and t==club.game_round.time and not game.directory and not game.chart,"help pauses and blocks map")
	await key(KEY_H)
	return true

func close_game():
	var id:String=club.host
	for code in held_keys:button(code,false)
	check(club.win and club.result,"round won "+id+"  "+club.message)
	await create_timer(.57).timeout
	if club.result:await shot(id+"_score")
	await key(KEY_F if club.result else KEY_ESCAPE)
	await create_timer(.52).timeout
	restored()
	check(not game.paused and club.host=="" and crew.routines[id].tag.text.begins_with("✓"),"freed controls and updated badge "+id)
	if club.win:
		check(crew.Story.conversation(crew,id).front().k==club.BOOK[id][4] and not club.followups.has(id),"host remembers the win "+id)

func retry():
	await create_timer(.54).timeout
	await key(KEY_R)
	await create_timer(.27).timeout
	check(not club.result and club.host!="" and club.held.is_empty(),"new round")

func cards(lose:=false):
	var g=club.game_round
	for i in 7:
		var value:int=g.hand[0]
		if lose:value=g.bid
		else:
			for candidate in g.hand:
				if candidate>g.bid and g.pot>1:
					value=candidate
					break
		await key(KEY_1+value-1)
		if i==1:await shot(club.host+"_reveal")
		for j in 95:
			if g.reveal<=0.:break
			await process_frame

func scan():
	await key(KEY_F)
	var g=club.game_round
	for b in g.bots:
		if not b.hot:
			mouse(b.p,true)
			break
	check(g.misses==1 and g.timer<19.1,"blue drones incur penalty")
	for i in 850:
		if club.result:break
		if g.waiting<=0.:
			for b in g.bots:
				if b.hot and not b.done:
					mouse(b.p,true)
					break
		await process_frame
	check(g.hits==12,"all four formations")

func wires():
	var g=club.game_round
	for i in 20:
		for j in 3:
			if club.result or g.tiles[i]==g.layout[i]:break
			mouse(g.center(i),true)
			await process_frame
		if i==10:await shot("cables")
	check(g.lit.size()==20,"all stops powered")

func land():
	var g=club.game_round
	await key(KEY_F)
	for i in 950:
		if club.result:break
		var delta_x:float=g.pad.x-g.pos.x
		var goal_y:float=g.gate.y if not g.scanned or delta_x>130. else minf(620.,g.pos.y+66.)
		var vx:=clampf(.97*delta_x,0.,136.)
		var vy:=clampf((goal_y-g.pos.y)*.8,-60.,53.)
		button(KEY_D,g.v.x<vx-7.)
		button(KEY_S,g.v.x>vx+5.)
		button(KEY_W,g.v.y>vy)
		if i==87:await shot("flight")
		await process_frame
	for code in [KEY_W,KEY_D,KEY_S]:button(code,false)
	check(g.scanned and club.win,"logged beacon, soft touchdown "+str(g.pos)+" v="+str(g.v))

func angle():
	var g=club.game_round
	mouse(Vector2(g.where(0).x+8.,301),true)
	for i in 850:
		if club.result:break
		if g.cast==2:
			button(KEY_F,g.tension<.56)
			if i==45:await shot("reel")
		await process_frame
	button(KEY_F,false)
	check(club.fish.size()==1,"catch recorded")

func hockey():
	var g=club.game_round
	var serves:=0
	for j in 2050:
		if club.result:break
		if g.serving and g.pause<=0.:
			tap(KEY_F)
			serves+=1
		if not g.serving:
			var a:Vector2=g.puck
			var at:=Vector2(370,442)
			if a.x<805.:
				at=Vector2(a.x-22.,a.y+clampf((a.y-428.)*.058,-14.,14.)+7.)
				if a.distance_to(g.mallet[0])<127. and g.cooldown<=0.:tap(KEY_F)
			mouse(at.clamp(Vector2(322,266),Vector2(766,618)))
		if j==23:await shot("puck")
		await process_frame
	check(club.result,"hockey reaches a final score "+str(g.score)+" serves="+str(serves))

func contest(id:String):
	if not await open_game(id):return
	await shot(id+"_play")
	match club.kind:
		0:
			if id=="patron0":
				var before:int=shore.credits
				await cards(true)
				check(club.result and not club.win and shore.credits==before,"tied hands go to the house")
				await retry()
			await cards()
			if id=="patron0" and club.win:
				var before:int=shore.credits
				await retry()
				await cards()
				check(club.win and club.prize==0 and shore.credits==before,"no duplicate prize")
		1:await scan()
		2:await land()
		3:await hockey()
		4:await wires()
		5:await angle()
	await close_game()

func find_games():
	await walk_fixture(Vector3(1,-155,199),180.)
	await key(KEY_N)
	await key(KEY_G)
	for i in 4:
		await key(KEY_1+i)
		check(game.directory.games and game.directory._entries().size()==2,"games on deck "+str(i))
		await shot("directory"+str(i))
	await key(KEY_ENTER)
	check(shore.explore.target.get("person","")=="tkid0" and hud.marker.label.contains("Lift"),"track moving host across decks")
	await key(KEY_N)
	check(game.directory.games,"reopen on games")
	await key(KEY_DELETE)
	restored()

func run():
	seed(193)
	render=DisplayServer.get_name()!="headless"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(2.5).timeout
	p=ch.pl
	hud=game.hud
	shore=ch.shore
	crew=shore.residents
	shift=crew.shift
	club=crew.club
	club.rng.seed=777
	for i in 12:
		if not hud.dialogue_active():break
		await create_timer(.52).timeout
		await key(KEY_F)
	start=shore.credits
	if game.targs.has("only"):
		await contest(game.targs.only)
	else:
		await find_games()
		if await open_game("mech1"):
			await key(KEY_ESCAPE)
			await create_timer(.57).timeout
			restored()
			check(not game.paused and club.stats.mech1.losses==0,"cancel scan restores player camera")
		for pair in club.HOSTS:
			for id in pair:
				await contest(id)
				if club.host!="":club.leave()
				if ch.busy:break
		check(club.medals.size()==6 and is_instance_valid(club.badge),"earned six game pin")
		check(shore.credits-start==645,"eight first awards "+str(shore.credits-start))
		check(crew.Story.conversation(crew,"tkid1").front().k.contains("sleeve"),"Kit saw the catch")
		check(crew.Story.conversation(crew,"walker1").front().k.contains("Neve"),"Otis heard about the grid")
		await shot("backpack")
		await key(KEY_N)
		if game.directory:
			await key(KEY_G)
			await shot("scores")
			await key(KEY_N)
	print("ARCADE OK" if not errors else "ARCADE FAIL")
	await finish()
