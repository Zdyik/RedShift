extends "res://tests/ch01_districts.gd"
const ALBUM="res://../qa/evidence/traffic/"
var roads
var hub:Dictionary
var v

func snap(id:String):
	if DisplayServer.get_name()=="headless":return
	for i in 5:await RenderingServer.frame_post_draw
	var file:=ProjectSettings.globalize_path(ALBUM+id+".jpg")
	check(root.get_texture().get_image().save_jpg(file,.96)==OK,"PHOTO "+id)

func tour():
	roads=ch.shore.traffic
	ch.shore.cargo.hud.modulate.a=0.
	for deck in [0,2,3,4,5,6]:
		hub=street.hubs[deck]
		await visit(hub,Vector3(-2.,0,4.54))
		var y:float=hub.frame.origin.y
		if deck<2:
			await shoot("cargo_lane",Vector3(-135.,y+2.05,197.9),Vector3(-191.,y+3.16,191.8),71.)
		else:
			await shoot(L.IDS[deck]+"_cars",Vector3(38.,y+1.84,626.1),Vector3(-8.,y+3.17,631.),72.)
			await shoot(L.IDS[deck]+"_air",Vector3(41.,y+23.7,644.1),Vector3(-15.,y+25.2,636.2),76.)
			await shoot(L.IDS[deck]+"_street",Vector3(9.4,y+2.08,639.),Vector3(23.,y+3.8,610.),78.)
	await routes()
	if not roads.pilot:await high_route()

func settle(secs:float):
	await create_timer(secs).timeout

func aim_at(pos:Vector3):
	var d:=pos-point()
	p.face(rad_to_deg(st.global_basis.get_euler().y+atan2(-d.x,-d.z)))
	p.pitch=-8.
	await settle(.27)

func routes():
	roads=ch.shore.traffic
	if game.targs.has("decks"):
		await all_decks()
		return
	if game.targs.has("high"):
		await high_route()
		return
	if game.targs.has("impact"):
		await vehicle_contact()
		return
	if game.targs.has("kestrel"):
		ship_contact()
		return
	hub=street.hubs[3]
	await visit(hub,Vector3(5.11,0,10.84))
	v=roads.first_car[3]
	await aim_at(v.position)
	check(roads.prompt.on and roads.focus==v,"Personal skiff in reach "+game.hud.prompt_txt)
	await snap("board")
	await key(KEY_F)
	await settle(.55)
	check(roads.pilot==v and p.passenger==roads,"Street flight")
	if not roads.pilot:return
	Input.action_press("jump")
	await settle(.51)
	Input.action_release("jump")
	Input.action_press("aim")
	await settle(.62)
	Input.action_release("aim")
	print("FLIGHT ",hub.inv*v.position," target ",roads.candidate.get("id","---"))
	check((hub.inv*v.position).y>4.,"Vertical thrust")
	await snap("flight")
	await approach(1)
	if not roads.pilot:return
	await settle(.58)
	Input.action_press("sprint")
	Input.action_press("f")
	await settle(1.04)
	Input.action_release("sprint")
	Input.action_release("f")
	print("HIT ",hub.inv*v.position," hull ",v.hull.integrity)
	check(v.hull.integrity<99 and (hub.inv*v.position).z>2.1,"Collision reduces hull and stops penetration")
	await snap("damage")
	Input.action_press("reload")
	await settle(3.58)
	Input.action_release("reload")
	check(v.hull.integrity==100,"Field service")
	v.transform=hub.frame.translated_local(Vector3(5.12,1.07,7.84))
	v.velocity=Vector3.ZERO
	await settle(.31)
	await key(KEY_F)
	await settle(.76)
	check(not roads.pilot and p.is_on_floor() and p.cam.current,"Ground dismount "+str(point()))
	if roads.pilot:return
	await seize(true)
	await seize(false)
	if roads.pilot:return
	await visit(hub,Vector3(-6.06,0.,5.13))
	var fleet:int=roads.traffic.size()+roads.visits.size()
	var arrived:=false
	var crossed:=false
	var earlier:int=roads.visits_done
	for j in 90:
		await settle(.45)
		for visitor in roads.visits:
			if j%8==3:print("VISIT ",visitor.dock.id," ",visitor.timer," at ",visitor.position)
			if visitor.timer>3.6 and visitor.timer<7.4:
				arrived=true
			if visitor.timer>6. and visitor.timer<8. and not crossed:
				var relative:Vector3=visitor.dock.frame.affine_inverse()*st.to_local(visitor.driver.global_position)
				check(relative.z< -1.4,"Actual pilot walks into the building "+str(relative))
				crossed=true
				await shoot("visitor",visitor.dock.frame*Vector3(-2.6,1.68,-3.57),visitor.dock.frame*Vector3(.81,1.63,.79),79.)
		if arrived and crossed and roads.visits_done>earlier and roads.merges>0:break
	check(arrived and crossed,"NPC window arrival and walk")
	print("COMMUTES ",roads.visits_started," ",roads.visits_done,"   ROUTE ",roads.diversions,"   REJOIN ",roads.merges)
	check(roads.merges>0,"Through traffic returns to its route")
	check(roads.visits_done>earlier,"Pilot completes visit and departs")
	await visit(street.hubs[3],Vector3(1.,0.,29.))
	await place_on(st,Q.frame(3,187.,640.).origin)
	await settle(.51)
	check(roads.traffic.size()+roads.visits.size()==fleet,"Unloading homes preserves the fleet")

func approach(i:int):
	v.transform=hub.frame.translated_local(Vector3(B.WINDOW,H*i+1.09,8.63))
	v.velocity=Vector3.ZERO
	roads.yaw=0.
	roads.heading=0.
	await settle(.68)
	var key_id:=Vector2i(hub.id,i)
	check(roads.candidate.get("id",Vector2i(-1,-1))==key_id,"Select "+str(key_id))
	if roads.candidate.is_empty():return
	print("LOCKED ",roads.candidate.state.locked)
	await key(KEY_F)
	await settle(1.43)
	await snap("link")
	await settle(.72)
	await snap("cross")
	await settle(1.87)
	print("DOCK ",v.mode," player ",here()," note ",roads.message)
	check(v.mode=="moored" and p.control and here().z< -1. and p.is_on_floor(),"Walk into apartment")
	if v.mode!="moored":return
	check(roads.sockets.has(key_id) and v.bridge.visible,"Dock retained")
	await aim_at(v.position)
	await snap("inside")
	print("RETURN ",game.hud.prompt_txt)
	await key(KEY_F)
	await settle(2.99)
	check(roads.pilot==v and v.mode=="manual" and not roads.sockets.has(key_id),"Reboard same craft")

func seize(air:bool):
	var taxi
	for vehicle in roads.traffic:
		if vehicle.air==air and vehicle.lane.z==(620.8 if air else 628.95) and absf(vehicle.run)<98.:
			taxi=vehicle
			break
	if not taxi:
		check(false,"Street traffic present")
		return
	taxi.stop_time=4.6
	taxi.speed=0.
	taxi.clearance=1.085 if air else .955
	taxi.transform=roads._lane_pose(taxi)
	var near:Vector3=taxi.position+taxi.basis.x*2.46-taxi.basis.y*taxi.clearance
	await place_on(st,near)
	await aim_at(taxi.position)
	print("TAKEOVER ",taxi.position," ",point()," ",game.hud.prompt_txt)
	await snap("takeover" if air else "curb")
	Input.action_press("interact")
	await settle(.89)
	Input.action_release("interact")
	check(roads.pilot==taxi and not roads.traffic.has(taxi) and not roads.evicted.is_empty(),"Take over "+taxi.owner_label)
	if not roads.pilot:return
	Input.action_press("f")
	await settle(.61)
	Input.action_release("f")
	check(taxi.velocity.length()>2.,"New driver controls vehicle")
	await snap("commandeered" if air else "sedan")
	Input.action_press("aim")
	await settle(.86)
	Input.action_release("aim")
	await key(KEY_F)
	await settle(.83)
	check(not roads.pilot and p.control,"Exit "+taxi.owner_label)

func ship_contact():
	var origin:Transform3D=ch.ship.global_transform
	ch.dock_state=""
	ch.vstick=Vector2.ZERO
	ch.roll=0.
	ch.throttle=.71
	ch.spd=460.
	ch.ship.global_transform=st.global_transform*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(4040.,Station.AY,Station.RING_CZ))
	ch._fly(1./60.,Vector2.ZERO)
	ch._mfd()
	var loc:Vector3=st.to_local(ch.ship.global_position)
	print("RIM ",loc," ",ch.pit.data.dock_msg)
	check(loc.x>=4036.9 and ch.hull.integrity<100. and ch.spd<160.,"Kestrel contact with outer rim")
	check(ch.pit.data.dock_msg.contains("HULL"),"Damage readout")
	ch.ship.global_transform=origin
	ch.dock_state="docked"
	ch.throttle=0.
	ch.spd=0.
	for j in 220:ch._update_motion(1./60.)
	check(ch.hull.integrity==100.,"Landing repairs damage after flash")
	var shuttle=ch.traffic.front()
	var old:Transform3D=shuttle.global_transform
	ch.dock_state=""
	ch.throttle=.91
	ch.spd=590.
	ch.ship.global_transform=Transform3D(Basis.IDENTITY,st.to_global(Vector3(5800.,0.,1800.)))
	shuttle.global_transform=Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*2.),ch.ship.position-Vector3.BACK*45.)
	ch._fly(1./60.,Vector2.ZERO)
	print("LINER ",ch.ship.position.distance_to(shuttle.position)," HULL ",ch.hull.integrity)
	check(ch.hull.integrity<100. and ch.ship.position.distance_to(shuttle.position)>41.,"Kestrel stops at oncoming shuttle")
	shuttle.global_transform=old
	ch.throttle=0.
	Input.action_press("reload")
	for j in 220:ch._fly(1./60.,Vector2.ZERO)
	Input.action_release("reload")
	check(ch.hull.integrity==100.,"Kestrel manual repair at idle")
	ch.ship.global_transform=origin
	ch.dock_state="docked"

func vehicle_contact():
	hub=street.hubs[3]
	await visit(hub,Vector3(5.11,0.,10.84))
	v=roads.first_car[3]
	await aim_at(v.position)
	await key(KEY_F)
	await settle(.51)
	if not roads.pilot:
		check(false,"Board for traffic impact")
		return
	v.transform=hub.frame.translated_local(Vector3(B.WINDOW,H+1.09,8.63))
	await settle(.51)
	await key(KEY_F)
	await settle(.53)
	var id:=Vector2i(hub.id,1)
	check(roads.sockets.get(id)==v,"Reserve approach")
	await key(KEY_F)
	await settle(.38)
	check(v.mode=="manual" and not roads.sockets.has(id) and not v.bridge.visible,"Approach abort releases socket")
	var target
	for car in roads.traffic:
		if not car.air and car.lane.z==628.95 and (not target or absf(car.run)<absf(target.run)):
			target=car
	check(target!=null,"Street target")
	if not target:return
	target.speed=0.
	target.stop_time=8.
	target.velocity=Vector3.ZERO
	v.transform=Q.frame(3,target.run,643.).translated_local(Vector3.UP*1.12)
	v.velocity=Vector3.ZERO
	roads.yaw=0.
	roads.heading=0.
	await settle(.37)
	Input.action_press("f")
	await settle(.76)
	print("T-BONE ",v.position," / ",target.position," hulls ",v.hull.integrity," & ",target.hull.integrity)
	check(v.position.z>632. and v.hull.integrity<100. and target.hull.integrity<100.,"Direct contact damages both hulls without tunnelling")
	var hp:float=v.hull.integrity
	await settle(1.27)
	Input.action_release("f")
	check(v.position.z>632. and v.hull.integrity==hp,"Continuous contact does not drain hull")
	check(v.hull.thrust()<1.,"Reduced thrust after severe impact")
	Input.action_press("b")
	await settle(.41)
	Input.action_release("b")
	Input.action_press("aim")
	await settle(.83)
	Input.action_release("aim")
	check(v.position.z>634. and target.hull.cooldown==0.,"Back out and reset contact cooldown")
	var hull=preload("res://scripts/traffic_hull.gd").new()
	check(hull.strike(3.9)==0,"Soft landing is harmless")
	hull.strike(75.)
	check(hull.integrity==0. and hull.thrust()>0.,"Emergency propulsion at zero integrity")
	hull.tick(1.)
	hull.repair(1.36,true)
	hull.repair(.1,false)
	check(hull.service==0. and hull.integrity==0.,"Interrupted service resets")
	check(hull.repair(2.61,true) and hull.thrust()==1.,"Restore full propulsion")

func high_route():
	# No fixture stop. Pick an actual waiting service on a fresh deck.
	await visit(street.hubs[5],Vector3(-3.,0.,6.))
	v=null
	for car in roads.traffic:
		if car.air and car.lane.z==620.8 and car.stop_time>3. and car.clearance<1.5:
			v=car
			break
	check(v!=null,"Scheduled air cab at the kerb")
	if not v:return
	check(absf(Q.cab_stop(v.deck,v.run)-v.run)<.12,"Vehicle aligned with marked stand")
	await shoot("air_stop",v.transform*Vector3(5.23,3.84,-5.52),v.position-Vector3.UP*.33,70.)
	await place_on(st,v.position+v.basis.x*2.49-v.basis.y*v.clearance)
	await aim_at(v.position)
	Input.action_press("interact")
	await settle(.26)
	check(not roads.pilot,"Short press cannot seize occupied cab")
	await settle(.59)
	Input.action_release("interact")
	check(roads.pilot==v,"Take over stopped flight "+v.owner_label)
	if not roads.pilot:return
	for d in blocks.plots:
		if d.deck==5 and d.z==732. and absf(d.x)<40. and d.n>=24:
			hub=d
			break
	addr=hub
	basis_node.transform=hub.frame
	var i:=23
	while (hub.id+i+hub.deck-3)%3!=0:i-=1
	var id:=Vector2i(hub.id,i)
	var storey:Transform3D=hub.frame.translated_local(Vector3.UP*H*i)
	# Start under the window, fly all the way up under player controls.
	v.transform=hub.frame.translated_local(Vector3(B.WINDOW,1.09,8.63))
	v.velocity=Vector3.ZERO
	roads.yaw=hub.frame.basis.get_euler().y
	roads.heading=roads.yaw
	await settle(.55)
	Input.action_press("jump")
	for j in 396:
		await physics_frame
		if (storey.affine_inverse()*v.position).y>-.8:break
	Input.action_release("jump")
	Input.action_press("aim")
	await settle(.66)
	Input.action_release("aim")
	print("HIGH ",hub.address," / ",i+1,"  ",storey.affine_inverse()*v.position,"  ",roads.candidate.get("id",null))
	check(roads.candidate.get("id",null)==id and roads.candidate.state.locked,"Select locked high-rise window")
	if roads.candidate.get("id",null)!=id:return
	await snap("sky_target")
	await key(KEY_F)
	await settle(.47)
	check(roads.sockets.get(id)==v and room(i).state.locked and not room(i).state.window,"Reserve before access grant")
	await snap("sky_pass")
	await settle(3.92)
	check(v.mode=="moored" and p.control and absf(here().y-i*H)<.15,"Enter high floor from commandeered vehicle")
	if v.mode!="moored":return
	check(not room(i).state.locked and room(i).state.window and not room(i).state.door,"Window access keeps the hall door shut")
	await shoot("sky_berth",storey*Vector3(-6.77,3.6,10.56),storey*Vector3(1.2,1.46,2.8),69.)
	await shoot("sky_side",storey*Vector3(9.44,2.35,5.99),storey*Vector3(.36,1.12,3.57),72.)
	await visit(street.hubs[2],Vector3(-3.,0.,6.))
	await settle(.57)
	check(not v.visible and not blocks.live.has(id) and roads.sockets.get(id)==v,"Stream away from reserved berth")
	await visit(hub,Vector3(B.WINDOW,i*H,-1.6))
	await settle(.65)
	await aim_at(v.position)
	check(v.visible and roads.focus==v,"Find the same craft after deck change")
	await snap("sky_room")
	await key(KEY_F)
	await settle(2.96)
	check(roads.pilot==v and v.mode=="manual" and not roads.sockets.has(id),"Resume high flight after deck change")

func all_decks():
	for deck in 7:
		hub=street.hubs[deck]
		await visit(hub,Vector3(5.11,0,10.84))
		v=roads.first_car[deck]
		await aim_at(v.position)
		var active:=0
		for car in roads.traffic:
			if car.speed>1.:active+=1
		check(active>=16,"Moving vehicles "+str(deck)+" "+str(active))
		await key(KEY_F)
		await settle(.45)
		check(roads.pilot==v,"Board deck "+str(deck))
		if not roads.pilot:return
		await approach(1)
		if not roads.pilot:return
		v.transform=hub.frame.translated_local(Vector3(5.11,1.04,7.81))
		v.velocity=Vector3.ZERO
		await settle(.45)
		await key(KEY_F)
		await settle(.65)
		check(p.control and p.is_on_floor() and p.cam.current,"Release "+str(deck))
		if roads.pilot:return
