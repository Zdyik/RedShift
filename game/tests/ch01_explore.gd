extends "res://tests/ch01_ops.gd"
const T=preload("res://scripts/relay_transit.gd")
const D=preload("res://scripts/relay_district.gd")
const G=preload("res://scripts/relay_garden.gd")
const Y:=Vector3.UP
var ex
var city
var line

func shot(id:String):
	if not render:return
	await RenderingServer.frame_post_draw
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/explore/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_jpg(dir+id+".jpg",.96)

func scene(id:String,pos:Vector3,aim:Vector3,fov:=64.):
	if not render:return
	var cam:Camera3D=ch.ext_cam
	cam.attributes=null
	cam.near=.07
	cam.global_position=st.to_global(pos)
	cam.look_at(st.to_global(aim),st.global_basis.y)
	cam.fov=fov
	cam.current=true
	game.hud.visible=false
	for j in 22:await RenderingServer.frame_post_draw
	await shot(id)
	game.hud.visible=true
	p.cam.current=true

func stride(start:Vector3,finish:Vector3,name_:String):
	var dir:Vector3=finish-start
	var yaw:=rad_to_deg(atan2(-dir.x,-dir.z))
	await walk_fixture(start,yaw)
	Input.action_press("f")
	for j in 270:
		await process_frame
		var at:Vector3=st.to_local(p.global_position)
		if (finish-at).slide(Y).dot(dir.normalized())<.15:break
	Input.action_release("f")
	await create_timer(.25).timeout
	var end:Vector3=st.to_local(p.global_position)
	check(p.is_on_floor() and end.distance_to(finish)<.94,name_+"  "+str(end))

func use(id:String,delta:Vector3,yaw:float):
	var pt:Vector3=ex.anchors[id]
	await walk_fixture(Vector3(pt.x,pt.y-.98,pt.z)+delta,yaw)
	check(game.hud.prompt_txt==ex._prompt(id),"F  "+id+"  "+game.hud.prompt_txt)
	await key(KEY_F)

func directory():
	await walk_fixture(Vector3(0,-155.,198.),0.)
	var old=game.hud.marker
	await key(KEY_N)
	check(paused and game.directory!=null,"directory open")
	if not game.directory:return
	for j in 4:
		await key([KEY_1,KEY_2,KEY_3,KEY_4][j])
		check(game.directory.level==j,"deck "+str(j))
		await shot("map"+str(j))
	await key(KEY_S)
	await key(KEY_ENTER)
	check(not paused and not game.ui_mouse and game.hud.visible,"directory closed")
	check(not ex.target.is_empty() and ex.pin.label.contains("Lift"),"route to lift")
	await walk_fixture(G.spot(1,374).origin,180.)
	check(ex.pin.label=="Moonwell","switch to local marker")
	await key(KEY_N)
	await key(KEY_DELETE)
	check(ex.target.is_empty() and is_same(game.hud.marker,old),"restore objective")
	await key(KEY_N)
	await key(KEY_ESCAPE)
	check(not paused and not game.paused,"escape only closes the directory")

func board(id:String):
	var point:Dictionary=line.points[id]
	var transit=city.transit
	var tr:Array=transit.trains[0 if point.way>0 else T.SERVICE]
	var due:float=transit.legs[point.from*2+1][0] if point.way>0 else transit._mirror_due(point.from)
	city.t=due-tr[3]+3.46+transit.round_time
	await walk_fixture(point.at,180. if point.way>0 else 0.)
	check(game.hud.prompt_txt.contains("Board Line 3"),"open train "+id)
	if id=="1:1":await shot("platform")
	var mask:int=p.collision_mask
	await key(KEY_F)
	await create_timer(2.4).timeout
	check(not line.ride.is_empty() and p.passenger==line and not p.control and p.collision_mask==0,"on board "+id)
	if line.ride.is_empty():return
	var leg:float=transit.legs[mini(point.from,point.to)*2+2][3]
	var continuous:bool=id=="1:1" and not render
	if continuous:
		var last:Vector3=p.global_position
		var worst:=0.
		var begin:float=city.t
		while city.t<begin+leg*.48+7.:
			await process_frame
			worst=maxf(worst,p.global_position.distance_to(last))
			last=p.global_position
		check(worst<1.47,"continuous departure to mid-leg, max frame delta "+str(worst))
	else:city.t+=leg*.48+7.
	await create_timer(.6).timeout
	var seat:Vector3=tr[0][1].to_local(p.global_position)
	check(absf(seat.z)<.07 and absf(seat.x+4.152)<.12,"player fixed to actual car "+str(seat))
	if id=="1:1":await shot("train")
	if continuous:
		while city.t<due-tr[3]+T.DWELL+leg+transit.round_time:await process_frame
	else:city.t=due-tr[3]+T.DWELL+leg+transit.round_time
	await create_timer(5.67).timeout
	var dest:Vector3=D.street(T.STOPS[point.to],430.,0. if point.way>0 else PI,T.DECK)*Vector3(T.DOOR,0,-7.13)
	var end:Vector3=st.to_local(p.global_position)
	check(end.distance_to(dest)<.42 and line.ride.is_empty(),"exit "+id+"  "+str(end))
	check(p.is_on_floor() and p.passenger==null and p.control and p.cam.current and p.actor.visible and p.collision_mask==mask and not ch.busy,"walk restored "+id)

func local_lifts():
	for id in line.lifts:
		var data:Dictionary=line.lifts[id]
		for up in [true,false]:
			var pt:Vector3=data.street if up else data.deck
			var dst:Vector3=data.deck if up else data.street
			await walk_fixture(pt,data.way*(90. if up else -90.))
			check(game.hud.prompt_txt.begins_with("Lift to"),"call platform lift "+id)
			await key(KEY_F)
			if line.ride.is_empty():
				check(false,"board platform lift "+id)
				continue
			var last:Vector3=p.global_position
			var worst:=0.
			for j in 480:
				await process_frame
				worst=maxf(worst,last.distance_to(p.global_position))
				last=p.global_position
				if not p.passenger:break
			await create_timer(.41).timeout
			var end:Vector3=st.to_local(p.global_position)
			check(worst<.64 and end.distance_to(dst)<.44 and p.control and p.is_on_floor() and p.cam.current and p.actor.visible and p.collision_mask!=0 and not ch.busy,"platform lift "+id+"  "+str(end))

func run():
	seed(7914)
	render=DisplayServer.get_name()!="headless"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	city=st.city
	await create_timer(2.5).timeout
	p=ch.pl
	ex=ch.shore.explore
	line=ex.line
	var before:int=ch.shore.credits
	if game.targs.has("locals"):
		await local_lifts()
		await finish()
		return
	await directory()
	await scene("skywalk",Vector3(24,-151.7,202.7),Vector3(43,-150.2,198.1))
	await scene("gallery",Vector3(48,-148.,201.1),Vector3(72,-149.,202.6))
	await scene("echo",Vector3(-79,-147.7,205),Vector3(-89,-147.1,201))
	await scene("wing",Vector3(81,-146.,196.4),Vector3(90,-147,201))
	if not render:
		for s in [-1.,1.]:
			for pair in [[Vector3(32.8*s,-155.,197.7),Vector3(46.2*s,-149.9,197.7)],[Vector3(67.3*s,-155,206),Vector3(81.*s,-149.9,206)]]:
				await stride(pair[0],pair[1],"signal up")
				await stride(pair[1],pair[0],"signal down")
			for t in [-1.,1.]:
				var a:=G.spot(24.*s,407.5+t*19.75).origin
				var b:=G.spot(24.*s,407.5+t*6.5,0,5.1).origin
				await stride(a,b,"park up")
				await stride(b,a,"park down")
	await use("Echo",Vector3(1.83,0,0),90.)
	await use("Wing",Vector3(-1.83,0,0),-90.)
	check(ex.speed.size()==2,"both instruments")
	await use("Vela",Vector3(0,0,-1.83),180.)
	check(ex.race>0.,"race started")
	await scene("market",Vector3(19,-46.1,349),Vector3(30,-45.,369))
	await scene("vela",Vector3(33,-47.1,361.4),Vector3(29,-47.1,371))
	if not render:
		for lap in 2:
			for j in 240:
				if ex._boost_window():break
				await process_frame
			await key(KEY_F)
			await key(KEY_F)
			check(ex.boosts==lap+1,"one boost per lap")
		await create_timer(3.28).timeout
		check(ex.items.has("Vela") and ch.shore.credits==before+80,"race complete and paid once")
		before=ch.shore.credits
		ex.track(ex.places[2][3])
		ex._route(D.street(0,368).origin)
		check(ex.pin.label.contains("Platform lift"),"westbound platform lift")
		ex._route(line.points["1:-1"].at)
		check(ex.pin.label.contains("Board"),"board westbound")
		ex._route(line.lifts["0:-1"].deck)
		check(ex.pin.label.contains("street"),"arrive and find exit")
		ex.clear_pin()
		await walk_fixture(line.points["1:1"].at,180.)
		city.t=city.transit.legs[3][0]-city.transit.trains[0][3]-4.
		await key(KEY_F)
		check(line.waiting!="","waiting")
		await walk_fixture(line.points["1:1"].at+Vector3.RIGHT*5.,180.)
		check(line.waiting=="" and line.ride.is_empty(),"leave queue")
		for id in ["0:1","1:-1","2:-1"]:await board(id)
	await board("1:1")
	await use("Foundry",Vector3(0,0,1.8),0.)
	await scene("foundry",D.street(399,414,0.,4.7).origin,D.street(404,398,0.,5.).origin)
	await use("SeedVault",Vector3(0,0,1.8),0.)
	await scene("seeds",D.street(-394,415,0.,4.6).origin,D.street(-398,398,0.,5.).origin)
	await use("Moonwell",Vector3(0,0,-1.8),180.)
	await create_timer(5.24).timeout
	check(ex.growth==1. and ex.blossom.visible and ch.shore.credits==before+250,"bloom and reward")
	await scene("park",Vector3(-12,193,374),Vector3(0,194,407))
	await scene("blossom",Vector3(9,197.3,401.1),Vector3(-1,196.,407))
	await scene("walk",Vector3(-23,196.94,401.3),Vector3(7,197.,402.1))
	await key(KEY_F)
	check(ch.shore.credits==before+250 and not ex.blossom.visible,"toggle without duplicate reward")
	await use("Lanterns",Vector3(0,0,1.88),0.)
	await use("Kites",Vector3(0,0,1.88),0.)
	check(ex.airborne.size()==2,"both side courts")
	if render:
		await create_timer(9.7).timeout
		await scene("kites",G.spot(192,425,0.,8.).origin,G.spot(203,404,0.,8.).origin)
	await finish()

func finish():
	print("EXPLORE OK" if not errors else "EXPLORE FAIL")
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)
