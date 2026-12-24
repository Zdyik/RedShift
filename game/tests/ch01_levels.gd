extends "res://tests/ch01_contact.gd"
const L=preload("res://scripts/relay_levels.gd")
const G=preload("res://scripts/relay_garden.gd")
const OUT="res://../qa/evidence/levels/"
var hub
var biome
var lift
var home
var fps:=60

func pos()->Vector3:
	return st.to_local(p.global_position)

func go(pt:Vector3,yaw:=0.):
	await place_on(st,pt)
	p.face(rad_to_deg(st.global_basis.get_euler().y)+yaw)
	await create_timer(.25).timeout

func save(id:String):
	if not render:return
	for j in 7:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path(OUT+id+".jpg"),.95)
	print("TAKE ",id)

func view(id:String,pt:Vector3,target:Vector3,fov:=71.):
	if not render:return
	var cam:Camera3D=ch.ext_cam
	game.hud.visible=false
	cam.make_current()
	cam.attributes=null
	cam.near=.087
	cam.global_position=st.to_global(pt)
	cam.look_at(st.to_global(target),st.global_basis.y)
	cam.fov=fov
	await create_timer(.82).timeout
	await save(id)
	p.cam.make_current()
	game.hud.visible=true

func sightseeing():
	await go(Vector3(115.,L.LANDINGS[0],137.),-90.)
	await key(KEY_F)
	await create_timer(2.4).timeout
	check(hub.flight.get("phase","")=="pilot","Vista flight")
	if hub.flight.is_empty():return
	for i in 7:
		await save("window_"+L.IDS[i])
		if i==6:break
		var sampled:=false
		var h:float=L.LANDINGS[i+1]
		var mid:float=(h+L.LANDINGS[i])*.5
		Input.action_press("f")
		for frame in 235:
			await process_frame
			if not sampled and pos().y>mid-4. and i>0:
				sampled=true
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path(OUT+"rise_"+L.IDS[i]+".jpg"),.95)
			if pos().y>h-6.5:break
		Input.action_release("f")
		await create_timer(.93).timeout
		check(absf(pos().y-h)<9.,"Vista at "+L.DECK[i+1]+"  "+str(pos()))
	await key(KEY_F)
	await create_timer(5.5).timeout

func pictures():
	for i in range(3,7):
		var high:=190.+L.shift(i).y
		var name_id:String=L.IDS[i]
		await go(Vector3(7.,high+.1,367.),180.)
		await save(name_id+"_hud")
		await view(name_id,Vector3(21.,high+9.6,372.),Vector3(-13.,high+7.,429.),71.)
		await view(name_id+"_row",Vector3(-2.4,high+2.3,376.),Vector3(-39.,high+5.,359.),73.)
		if i!=3:
			for plot in st.city.blocks.plots:
				if plot.deck!=i or plot.x!=0. or plot.z!=337.:continue
				var frame:Transform3D=plot.frame
				await go(frame*Vector3(-1.1,0,3.))
				await view(name_id+"_entry",frame*Vector3(6.7,1.89,9.15),frame*Vector3(-1.4,4.32,0),84.)
				await go(frame*Vector3(-1.1,15.2,-2.7))
				await view(name_id+"_room",frame*Vector3(2.65,16.89,-.51),frame*Vector3(-3.85,16.61,-3.58),81.)
				break
			await go(Vector3(7.,high+.1,367.),180.)
			await view(name_id+"_pool",Vector3(8.4,high+1.57,393.),Vector3(-5.1,high+4.2,408.),79.)
			await view(name_id+"_grove",Vector3(1.56,high+1.84,464.),Vector3(28.6,high+3.96,477.),78.)
			await go(Vector3(-.3,high+.04,386.),180.)
			await key(KEY_N)
			await create_timer(.29).timeout
			await save(name_id+"_map")
			await key(KEY_N)
			await create_timer(.19).timeout
	await go(lift.call_point("aurora")+Vector3.BACK*1.2)
	await key(KEY_F)
	await create_timer(.32).timeout
	await save("express")
	await key(KEY_7)
	await create_timer(.4).timeout
	var level:float=L.LANDINGS[4]
	await go(Vector3(110.,level,181.),-90.)
	await save("steps_hud")
	await view("steps",Vector3(106.5,level+1.9,184.4),Vector3(125.,level+7.,182.),78.)
	await view("crossing",Vector3(134.,level+10.,192.8),Vector3(113.,level+4.,170.),76.)
	await go(Vector3(114.86,level,137.),-90.)
	await view("dock",Vector3(112.,level+2.2,142.),Vector3(120.,level+1.6,137.),73.)
	await key(KEY_F)
	await create_timer(2.25).timeout
	Input.action_press("f")
	await create_timer(2.).timeout
	await save("flight")
	Input.action_release("f")
	await key(KEY_F)
	await create_timer(6.).timeout

func stride(axis:int,goal:float,action:String,txt:String,seconds:=24.):
	Input.action_press(action)
	Input.action_press("sprint")
	var dir:=signf(goal-pos()[axis])
	for j in int(seconds*60.):
		await physics_frame
		if (goal-pos()[axis])*dir<=.18:break
	Input.action_release(action)
	Input.action_release("sprint")
	for j in 24:await physics_frame
	check(absf(goal-pos()[axis])<.81 and p.is_on_floor(),txt+" "+str(pos()))

func entrances():
	for deck in range(7):
		var y:float=L.LANDINGS[deck]
		var ex=ch.shore.explore
		if deck<2:
			await go(L.entrance(deck))
			ex.track(ex.places[deck].back())
			check(not ex.target.is_empty(),"Pin active "+L.DECK[deck])
			await stride(0,109.3,"r","Exit "+L.DECK[deck],8.)
			check(ex.target.is_empty(),"Pin reached "+L.DECK[deck])
			await stride(0,L.entrance(deck).x,"l","Return "+L.DECK[deck],8.)
		else:
			await go(Vector3(109.3,y,200.))
			await stride(2,346. if deck==2 else 343.,"b","Door to "+L.DECK[deck])
			if deck>2:
				await stride(0,102.46,"l","Stagger "+L.DECK[deck],3.)
				await stride(2,373.,"b","Park "+L.DECK[deck],6.)
				ex.track(ex.places[deck].back())
				check(absf(st.to_local(ex.pin.pos).x-102.46)<.1,"Pin through passage "+L.DECK[deck])
				await stride(2,343.,"f","Park exit "+L.DECK[deck],6.)
				check(absf(st.to_local(ex.pin.pos).x-L.GATE_X)<.1,"Pin after turn "+L.DECK[deck])
				await stride(0,109.3,"r","Turn "+L.DECK[deck],3.)
			else:ex.track(ex.places[deck].back())
			await stride(2,199.,"f","Atrium "+L.DECK[deck])
			check(ex.target.is_empty(),"Pin reached "+L.DECK[deck])
			check(absf(pos().y-y)<.24,"Right height "+L.DECK[deck])

func belts():
	for j in hub.lanes.size():
		var b:Dictionary=hub.lanes[j]
		var a:Vector3=b.a if b.up else b.b
		var c:Vector3=b.b if b.up else b.a
		var dir:Vector3=(c-a).normalized()
		await go(a+dir*1.58)
		var start:=pos()
		for i in 58:await physics_frame
		check((pos()-start).dot(dir)>3.5 and p.is_on_floor(),"Passive lane %02d"%j+" "+str(start)+" -> "+str(pos()))
	# One uninterrupted transfer, mount, turn on the intermediate landing, dismount.
	await go(Vector3(111.,L.LANDINGS[3],184.))
	var ex=ch.shore.explore
	ex.track(ex.places[4].back())
	check(absf(st.to_local(ex.pin.pos).z-184.)<.1,"Select R4 escalator")
	await stride(0,304.,"r","Up to turn",22.)
	check(absf(st.to_local(ex.pin.pos).z-169.)<.1,"Turn marker")
	await stride(2,169.,"f","Cross landing",4.)
	check(absf(st.to_local(ex.pin.pos).x-110.)<.1,"Return lane marker")
	await stride(0,110.,"l","Dismount",22.)
	check(ex.target.is_empty(),"Arrive at R4 atrium")
	check(absf(pos().y-L.LANDINGS[4])<.29,"R3 to R4 on foot "+str(pos()))
	# A fall outside the lanes must restore the last visited landing.
	p.global_position=st.to_global(Vector3(146.,L.LANDINGS[4],158.))
	for j in 172:await physics_frame
	check(p.is_on_floor() and pos().distance_to(Vector3(109.,L.LANDINGS[4],177.))<.25,"Safety tether R4 "+str(pos()))

func flight():
	var y:float=L.LANDINGS[0]
	await go(Vector3(115.,y,137.),-90.)
	print("TAXI PROMPT ",game.hud.prompt_txt)
	await key(KEY_F)
	await create_timer(2.43).timeout
	check(hub.flight.get("phase","")=="pilot" and not p.control,"Pilot controls")
	if hub.flight.is_empty():return
	Input.action_press("sprint")
	Input.action_press("f")
	Input.action_press("r")
	await create_timer(1.3).timeout
	Input.action_release("r")
	var seen:={}
	var last:=pos()
	var largest:=0.
	for i in 980:
		await physics_frame
		var point:=pos()
		seen[L.nearest(point.y)]=true
		largest=maxf(largest,point.distance_to(last))
		last=point
		if point.y>878.:break
	Input.action_release("sprint")
	Input.action_release("f")
	check(seen.size()>=6 and largest<2.15 and pos().x>164.,"Manual flight through "+str(seen.keys())+" "+str(pos())+" step "+str(largest))
	await key(KEY_F)
	await create_timer(6.).timeout
	check(hub.flight.is_empty() and p.control and p.cam.current and p.is_on_floor() and absf(pos().y-L.LANDINGS[6])<.18,"Land R6 "+str(pos()))
	await key(KEY_F)
	await create_timer(2.12).timeout
	Input.action_press("b")
	await create_timer(4.8).timeout
	Input.action_release("b")
	await key(KEY_F)
	await create_timer(5.89).timeout
	check(hub.flight.is_empty() and p.control and p.cam.current and absf(pos().y-L.LANDINGS[5])<.18,"Return flight R5 "+str(pos()))

func stops():
	for i in [4,5,6]:
		var from:String=L.IDS[i-1]
		await go(lift.call_point(from)+Vector3.BACK*1.19)
		await key(KEY_F)
		await create_timer(.24).timeout
		print("MENU ",game.hud.choices)
		check(game.hud.choices.size()==7,"Seven lift choices at "+from)
		await key(KEY_1+i-1)
		await create_timer(.57).timeout
		for j in 1350:
			if not ch.shore.lift_busy:break
			await process_frame
		await create_timer(.39).timeout
		var loc:=pos()
		check(ch.shore.explore.floor_id(loc)==i and p.control and p.is_on_floor() and loc.distance_to(lift.stops[i]+Vector3.BACK*3.48)<.42,"Lift exit "+str(loc))
		check(game.hud.location_text==L.label(i),"HUD "+game.hud.location_text)
		for x in [-2030.,2030.]:
			await go(biome.at(i,x,430.,.1).origin)
			check(p.is_on_floor() and ch.shore.explore.floor_id(pos())==i,"Outer "+str(x)+" "+L.DECK[i]+" "+str(pos()))
		await key(KEY_N)
		await key(KEY_TAB)
		await key(KEY_G)
		await key(KEY_ENTER)
		await create_timer(.24).timeout
		check(ch.shore.explore.target.get("deck",0)==i,"Navigation "+L.DECK[i])
		ch.shore.explore.clear_pin()

func guides():
	for i in range(4,7):
		var stand:Transform3D=biome.fixtures[Vector2i(i,0)].root.transform
		await go(stand*Vector3(3.,.2,-5.45),180.)
		print("GUIDE ",game.hud.prompt_txt)
		await key(KEY_F)
		await create_timer(.62).timeout
		game.hud.advance()
		await process_frame
		check(game.hud.choices.size()==3,"Meet "+biome.NAMES[i-4])
		if game.hud.choices.is_empty():return
		await key(KEY_1)
		await create_timer(.4).timeout
		check(biome.active.get("deck",0)==i,"Dialogue starts "+biome.GAMES[i-4])
		if biome.active.is_empty():return
		if i==5:await create_timer(22.).timeout
		else:await key(KEY_SPACE)
		await create_timer(.3).timeout
		check(p.control and not ch.busy and biome.active.is_empty(),"Return control "+L.DECK[i])
		await go(stand*Vector3(0.,0.,-20.))
		await key(KEY_N)
		await key(KEY_TAB)
		await key(KEY_ENTER)
		await create_timer(.24).timeout
		var target:Dictionary=ch.shore.explore.target
		check(target.get("title","")==biome.NAMES[i-4] and target.at.distance_to(stand*Vector3(3.,.21,-4.))<1.1,"Guide marker "+L.DECK[i])
		await key(KEY_N)
		check(game.directory!=null and game.directory.people and game.directory.level==i,"Reopen People "+L.DECK[i])
		await key(KEY_DELETE)
		await create_timer(.2).timeout

func activities():
	for i in range(4,7):
		var entry:Dictionary=biome.fixtures[Vector2i(i,0)]
		await go(entry.at,180.)
		print("PROMPT ",game.hud.prompt_txt)
		await key(KEY_F)
		await create_timer(.44).timeout
		check(biome.active.get("deck",0)==i,"Start "+L.DECK[i])
		if biome.active.is_empty():continue
		match i:
			4:
				for j in 390:
					await process_frame
					if biome.active.is_empty():break
					if absf(biome.active.mark-.5)<.07:await key(KEY_F)
			5:
				p.face(rad_to_deg(st.global_basis.get_euler().y))
				await stride(0,-9.,"l","Bypass sculpture",3.)
				await stride(2,430.,"b","Reach course",5.)
				await stride(0,-93.,"l","Finish west run",13.)
			6:
				await create_timer(3.4).timeout
				for symbol in biome.active.order:
					await key([KEY_A,KEY_W,KEY_S,KEY_D][symbol])
		check(biome.reward.has(i) and p.control and not ch.busy,"Complete "+L.DECK[i])
		if not biome.active.is_empty():biome._finish(false)

func run():
	seed(33201)
	render=DisplayServer.get_name()!="headless"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(3.17).timeout
	p=ch.pl
	hub=st.city.routes
	biome=st.city.districts
	lift=ch.shore.lift
	while game.hud.dialogue_active():
		game.hud.advance()
		await process_frame
	if render and game.targs.has("vista"):await sightseeing()
	elif render:await pictures()
	elif game.targs.has("paths"):await entrances()
	elif game.targs.has("belts"):await belts()
	elif game.targs.has("flight"):await flight()
	elif game.targs.has("guides"):await guides()
	else:
		await stops()
		await activities()
	print("LEVELS OK" if not errors else "LEVELS FAIL "+str(errors))
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)
