extends "res://tests/ch01_contact.gd"
## Run with --fixed-fps 60 --script res://tests/ch01_blocks.gd -- test=blocks ch=1 q=2 docked=1
const B=preload("res://scripts/relay_blocks.gd")
const H=B.H
var blocks
var basis_node:Node3D
var addr:Dictionary

func address(x:float,z:float) -> Dictionary:
	for d in blocks.plots:
		if absf(d.x-x)<.2 and absf(d.z-z)<.2:return d
	return {}

func visit(d:Dictionary,v:Vector3):
	addr=d
	basis_node.transform=d.frame
	blocks._stream(d.frame*v,true)
	await place_on(basis_node,v)

func here() -> Vector3:
	return basis_node.to_local(p.global_position)

func room(i:int=0) -> Dictionary:
	return blocks.live.get(Vector2i(addr.id,i),{})

func press(label:String,delay:=.79):
	print("USE ",label,"  /  ",game.hud.prompt_txt,"  /  ",here())
	await key(KEY_F)
	await create_timer(delay).timeout

func plan():
	var towers:=[0,0]
	var rooms_total:=[0,0]
	var homes:=0
	var overlap:=0
	var by_deck:={}
	var names:={}
	for d in blocks.plots:
		if not by_deck.has(d.deck):by_deck[d.deck]=[]
		by_deck[d.deck].append(d)
		if names.has(d.address):check(false,"Duplicate address "+d.address)
		names[d.address]=true
		var index:=int(d.home)
		if d.home:homes+=1
		if d.n>=10:towers[index]+=1
		rooms_total[index]+=d.n
		for b in by_deck[d.deck]:
			if b.id==d.id:continue
			if absf(b.x-d.x)>(b.size.x+d.size.x)*.5-.1:continue
			var z1:float=d.z-d.frame.basis.z.z*d.size.y*.5
			var z2:float=b.z-b.frame.basis.z.z*b.size.y*.5
			if absf(z1-z2)<(b.size.y+d.size.y)*.5-.1:
				print("OVERLAP ",d.address," ",b.address)
				overlap+=1
	print("PLOTS ",blocks.plots.size()," residential ",homes," towers [trade, home] ",towers," rooms ",rooms_total)
	check(overlap==0,"No overlapping plots")
	print("SKYWALKS ",blocks.crossings)
	for deck in range(7):print("DECK ",deck,"  buildings ",by_deck[deck].size())

func survey():
	# Probe address volumes against existing deck infrastructure before
	# any of the new interior bodies load, in the local frame of each lot.
	var q:=PhysicsShapeQueryParameters3D.new()
	var box:=BoxShape3D.new()
	q.shape=box
	var faults:=0
	for d in blocks.plots:
		for side in 2:
			var h:float=d.n*H
			var mid:=Vector3(0,h*.5+.2,-d.size.y*.5)
			box.size=Vector3(d.size.x-.25,h-.44,d.size.y-.23)
			if side:
				mid=Vector3(B.ENTRY,1.17,1.23)
				box.size=Vector3(1.31,1.79,2.37)
			q.transform=st.global_transform*d.frame.translated_local(mid)
			var hits:=space.intersect_shape(q,12)
			for hit in hits:
				var body:CollisionObject3D=hit.collider
				if not body is StaticBody3D:continue
				var owner_id:=body.shape_find_owner(hit.shape)
				var t:=body.global_transform*body.shape_owner_get_transform(owner_id)
				var pos:Vector3=d.inv*st.to_local(t.origin)
				if faults<26:print("BLOCKED ",d.address," ",d.x," ",d.z," door " if side else " building ",body.get_parent().name," ",body.name," ",pos)
				faults+=1
	check(faults==0,"Static intrusions "+str(faults))
	var tested:={}
	var count:=0
	for d in blocks.plots:
		for i in d.n:
			count+=1
			var kit=blocks._storey(d,i)
			if tested.has(kit):continue
			tested[kit]=true
			var exits:int=d.openings if i==d.link else 0
			check(clear_paths(kit,i==0,exits),"Open paths "+d.address+" floor "+str(i+1)+" "+kit.title)
	print("ROOM ADDRESSES ",count,"    UNIQUE KITS ",tested.size())

func clear_paths(kit,ground:bool,exits:int) -> bool:
	# In local coordinates, sweep a conservative standing box over the
	# access lanes with the movable leaves open. The sill is a 32 cm step.
	var routes:=[
		[Vector3(B.ENTRY,0,-2.4),Vector3(kit.desk.x,0,-2.4)],
		[Vector3(B.ENTRY,0,-2.4),Vector3(B.WINDOW,0,-2.4)],
		[Vector3(B.WINDOW,0,-2.4),Vector3(B.WINDOW,.33,.41)]]
	if ground:routes.append([Vector3(B.ENTRY,.24,.71),Vector3(B.ENTRY,0,-2.4)])
	if not kit.compact:
		routes.append([Vector3(B.ENTRY,0,-2.4),Vector3(B.ENTRY,0,-6.95)])
		routes.append([Vector3(-7.7 if exits&1 else B.ENTRY,0,-6.95),Vector3(7.7 if exits&2 else 6.39,0,-6.95)])
		routes.append([Vector3(B.CAR,0,-6.95),Vector3(B.CAR,0,-9.65)])
		routes.append([Vector3(4.27,0,-6.95),Vector3(4.27,0,-.72)])
		routes.append([Vector3(4.27,0,-.72),Vector3(6.32,0,-.72)])
	for path in routes:
		var steps:=ceili(path[0].distance_to(path[1])/.2)
		for j in steps+1:
			var p0:Vector3=path[0].lerp(path[1],float(j)/steps)
			if p0.z>-.46 and absf(p0.x-B.WINDOW)<.01:p0.y=.33
			elif p0.z>-.49 and ground:p0.y=.24
			var center:=p0+Vector3.UP*.89
			for part in kit.shapes:
				var local:Vector3=part[1].inverse()*center
				var limit:Vector3=part[0].size*.5+Vector3(.32,.87,.32)
				if absf(local.x)<limit.x and absf(local.y)<limit.y and absf(local.z)<limit.z:
					print("ROUTE OBSTACLE ",p0," at ",part[1].origin)
					return false
	return true

func upper_homes():
	for deck in range(4,7):
		var towers:=0
		var homes:=0
		var unit:={}
		for d in blocks.plots:
			if d.deck!=deck:continue
			homes+=1
			if d.n<10:continue
			towers+=1
			if (d.id+deck-3)%3==0 and absf(d.x)<94.:unit=d
		check(homes==1878 and towers==846,"R%d  %d buildings, %d towers"%[deck,homes,towers])
		if unit.is_empty():
			check(false,"Locked home R%d"%deck)
			continue
		await visit(unit,Vector3(B.ENTRY,0,1.42))
		check(room().state.locked,"Separate lock R%d"%deck)
		await press("visitor",2.)
		check(not room().state.locked and room().door>.99,"Intercom R%d"%deck)
		await walk_to(basis_node,Vector3(B.ENTRY,0,-3.),"f","Enter R%d"%deck)
		await visit(unit,Vector3(6.36,0,-.81))
		await walk_to(basis_node,Vector3(6.36,H,-6.72),"f","Climb R%d"%deck)
		check(st.city.residential_deck(st.to_local(p.global_position))==deck,"Storey R%d"%deck)

func noodle_entry():
	var site: Array = B.D.PLAN.noodle[0]
	var shop := address(site[0], site[1])
	check(not shop.is_empty(), "Noodle shop address")
	if shop.is_empty(): return
	var outside := Vector3(B.ENTRY, 0, 1.42)
	await visit(shop, outside)
	if not room().state.door: await press("noodle shop", 2.)
	check(room().door > .99, "Noodle shop door opens under the curtain")
	await walk_to(basis_node, Vector3(B.ENTRY, 0, -1.6), "f", "walk under the curtain")
	await walk_to(basis_node, outside, "b", "leave across the sill")

func trial():
	await noodle_entry()
	var tower:=address(0.,337.)
	var high:=address(23.,470.)
	var locked={}
	var occupied_home={}
	for d in blocks.plots:
		if d.deck==3 and not d.expanded and d.n>10 and absf(d.x)<94.:
			if d.id%3==0:locked=d
			elif d.id%2:occupied_home=d
	await visit(locked,Vector3(B.ENTRY,0,1.42))
	expect(basis_node,Vector3(B.ENTRY,1.,0),true,"locked door")
	await press("visitor",2.)
	check(not room().state.locked and room().door>.99,"Intercom grants entry")
	expect(basis_node,Vector3(B.ENTRY,1.,0),false,"open door")
	await walk_to(basis_node,Vector3(B.ENTRY,0,-3.),"f","visitor enters")
	await visit(tower,Vector3(6.36,0,-.81))
	await walk_to(basis_node,Vector3(6.36,H,-6.72),"f","climb")
	await walk_to(basis_node,Vector3(4.27,H,-6.72),"l","turn")
	await walk_to(basis_node,Vector3(4.27,H,-.78),"b","return aisle")
	await walk_to(basis_node,Vector3(6.36,H,-.78),"r","next stair")
	await walk_to(basis_node,Vector3(6.36,H*2.,-6.72),"f","second flight")
	await walk_to(basis_node,Vector3(6.36,H,-.75),"b","descend")
	await visit(high,Vector3(B.CAR,0,-6.82))
	await press("lift",.24)
	check(blocks.travel.get("mode","")=="lift","Lift selector")
	await key(KEY_S)
	await key(KEY_F)
	var last:=here().y
	var peak:=0.
	var samples:=0
	for i in 1350:
		await process_frame
		if blocks.travel.is_empty():break
		var y:=here().y
		peak=maxf(absf(last-y),peak)
		if y>H and y<(high.n-2)*H:samples+=1
		last=y
	await create_timer(.35).timeout
	check(absf(here().y-(high.n-1)*H)<.18 and samples>40 and peak<.46 and p.control,"Continuous ascent to "+str(high.n)+" / "+str(here())+" max step "+str(peak))
	expect(basis_node,Vector3(B.CAR,(high.n-1)*H+1.5,B.SHAFT),true,"Top gate reclosed")
	await press("lift down",.27)
	await press("confirm lobby",15.7)
	check(absf(here().y)<.15 and p.control,"Lift returns to street "+str(here()))
	expect(basis_node,Vector3(B.CAR,1.5,B.SHAFT),true,"Street gate reclosed")
	await visit(high,Vector3(B.ENTRY,H*(high.n-1),-6.92))
	p.face(rad_to_deg(basis_node.global_basis.get_euler().y)+180.)
	await create_timer(.36).timeout
	await press("suite")
	check(room(high.n-1).door>.99,"Top room opens from hall")
	p.face(rad_to_deg(basis_node.global_basis.get_euler().y))
	await walk_to(basis_node,Vector3(B.ENTRY,H*(high.n-1),-3.),"b","suite access")
	await visit(tower,Vector3(B.WINDOW,H*3.,-1.15))
	p.face(rad_to_deg(basis_node.global_basis.get_euler().y)+180.)
	await create_timer(.27).timeout
	expect(basis_node,Vector3(B.WINDOW,H*3.+1.1,0),true,"glass blocks")
	await press("window")
	expect(basis_node,Vector3(B.WINDOW,H*3.+1.1,0),false,"open window")
	Input.action_press("f")
	await create_timer(.74).timeout
	Input.action_release("f")
	await create_timer(1.43).timeout
	check(here().z>1. and absf(here().y)<.2 and p.is_on_floor(),"Window drop to street "+str(here()))
	await visit(tower,Vector3(B.WINDOW,H*3.,-.75))
	p.face(rad_to_deg(basis_node.global_basis.get_euler().y)+180.)
	await create_timer(.27).timeout
	await press("grab rail",.67)
	check(blocks.travel.get("mode","")=="ledge","Transfer from window to exterior")
	Input.action_press("l")
	await create_timer(2.6).timeout
	Input.action_release("l")
	check(absf(here().x-B.RAIL)<.14,"Shimmy to vertical ladder "+str(here()))
	Input.action_press("r")
	await create_timer(2.6).timeout
	Input.action_release("r")
	await press("enter window",1.6)
	check(here().z< -.92 and p.control,"Window re-entry "+str(here()))
	await visit(tower,Vector3(B.RAIL,0,1.38))
	await press("climb",.62)
	Input.action_press("sprint")
	Input.action_press("f")
	await create_timer(tower.n*H/5.8+1.15).timeout
	Input.action_release("f")
	Input.action_release("sprint")
	check(absf(here().y-tower.n*H)<.15 and p.control,"Roof landing "+str(here()))
	await visit(tower,Vector3(B.RAIL,H*tower.n,-.76))
	p.face(rad_to_deg(basis_node.global_basis.get_euler().y)+180.)
	await create_timer(.26).timeout
	await press("descend",.62)
	Input.action_press("b")
	await create_timer(1.38).timeout
	Input.action_release("b")
	await key(KEY_SPACE)
	await create_timer(2.85).timeout
	check(here().y<.1 and p.control and p.is_on_floor(),"Jump from the facade "+str(here()))
	await visit(occupied_home,Vector3(-3.42,0,2.76))
	var a:Actor=room().npc
	var outside:=false
	var returned:=false
	for j in 1900:
		await physics_frame
		if a.position.z>1.6:outside=true
		if outside and a.position.z< -2.:
			returned=true
			break
	check(returned,"Resident passed out and back")
	await visit(locked,Vector3(B.ENTRY,0,1.41))
	check(not room().state.locked and room().door>.99,"Access retained after streaming")
	for source in [tower,high]:
		var y:float=H*source.link
		var length:=29. if source.home else 46.
		await visit(source,Vector3(4.26,y,-6.95))
		await walk_to(basis_node,Vector3(length*.5,y,-6.95),"r","skywalk midpoint",true)
		await walk_to(basis_node,Vector3(length-4.62,y,-6.95),"r","enter next tower",true)
	var shop:=address(-42.,393.)
	await visit(shop,Vector3(-shop.size.x*.5+1.55,0,-2.44))
	var credits:int=ch.shore.credits
	await press("noodle shop")
	check(ch.shore.credits==credits-8,"Shop transaction")
	var other:=address(-58.,393.)
	await visit(other,Vector3(-other.size.x*.5+1.55,0,-2.44))
	await press("deliver")
	check(ch.shore.credits==credits+20,"Delivery credited")
	for i in 6:
		await visit(tower,Vector3(-6.05,H*i,-2.45))
		await press("suite fixture",.38)
		var fixture:=room(i)
		check(fixture.state.active and fixture.has("display") and fixture.display.visible,"Powered "+fixture.kit.title)
		await press("standby",.24)
		check(not fixture.state.active,"Standby "+fixture.kit.title)
	for d in [address(26*B.D.FACET+23.,470.),address(-23*B.G.FACET,337.)]:
		await visit(d,Vector3(B.ENTRY,0,1.43))
		await press("outer door",2.)
		await walk_to(basis_node,Vector3(B.ENTRY,0,-2.75),"f","outer entrance")
		await visit(d,Vector3(6.36,0,-.81))
		await walk_to(basis_node,Vector3(6.36,H,-6.72),"f","outer stairs")

func photo(id:String,at:Vector3,look:Vector3,angle:=73.):
	var cam:Camera3D=ch.ext_cam
	cam.make_current()
	cam.attributes=null
	cam.near=.09
	for i in 20:
		cam.global_position=basis_node.to_global(at)
		cam.look_at(basis_node.to_global(look))
		cam.fov=angle
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../qa/evidence/towers/"+id+".jpg"),.96)
	print("PHOTO ",id)

func photos():
	game.hud.visible=false
	var tower:=address(0.,337.)
	await visit(tower,Vector3(-.5,0,3.))
	await photo("court",Vector3(8.,1.94,10.21),Vector3(-9.,5.7,0),82.)
	await photo("terrace",Vector3(37.,24.,54.),Vector3(-6.,17.,0),69.)
	await photo("hall",Vector3(-2.12,1.46,-6.09),Vector3(1.91,1.64,-7.73),81.)
	await photo("stairs",Vector3(6.32,1.63,-.52),Vector3(6.32,4.55,-5.76),73.)
	await visit(tower,Vector3(13.,H*9,-6.98))
	await photo("skywalk",Vector3(8.26,H*9+1.71,-6.91),Vector3(23.,H*9+1.74,-6.92),77.)
	await visit(tower,Vector3(-1.12,4*H,-2.74))
	await photo("loft",Vector3(2.65,4*H+1.62,-.51),Vector3(-3.85,4*H+1.23,-3.58),77.)
	await visit(tower,Vector3(-6.05,4*H,-2.45))
	p.cam.make_current()
	await create_timer(.26).timeout
	await press("orrery",.3)
	p.actor.hide()
	await photo("orrery",Vector3(-3.46,H*4+1.7,-1.24),Vector3(-6.02,H*4+1.53,-3.82),64.)
	p.actor.show()
	await photo("outlook",Vector3(-.66,4*H+1.55,-3.4),Vector3(1.39,4*H+1.54,0),75.)
	await visit(address(-42.,393.),Vector3(-1.,0,2.))
	await photo("noodles",Vector3(2.41,1.62,-1.16),Vector3(-4.46,1.35,-4.88),75.)
	await photo("front",Vector3(-5.74,1.76,9.4),Vector3(.17,1.79,-.15),68.)
	var high:=address(23.,470.)
	await visit(high,Vector3(-1.,0,2.))
	await photo("trade",Vector3(11.,21.,29.),Vector3(5.,32.,0),69.)
	await photo("arcade",Vector3(-5.3,2.,10.8),Vector3(1.1,2.78,0.),74.)
	await visit(high,Vector3(-1.,H*7,-2.12))
	await photo("showroom",Vector3(2.75,1.53+H*7,-.71),Vector3(-3.,1.35+H*7,-3.72),74.)
	p.cam.make_current()
	game.hud.visible=true
	await visit(high,Vector3(B.CAR,0,-6.58))
	await press("lift",.32)
	await key(KEY_S)
	await capture("select")
	await key(KEY_F)
	await create_timer(7.46).timeout
	await capture("cabin")
	await create_timer(8.4).timeout
	await visit(tower,Vector3(B.RAIL,0,1.4))
	await press("rail",.58)
	Input.action_press("f")
	await create_timer(4.75).timeout
	Input.action_release("f")
	await capture("climbing")
	await key(KEY_SPACE)
	await create_timer(2.4).timeout
	await key(KEY_N)
	await create_timer(.43).timeout
	await capture("directory")

func capture(id:String):
	for j in 10:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../qa/evidence/towers/"+id+".jpg"),.96)
	print("PLAY ",id)

func run():
	seed(77601)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(2.25).timeout
	p=ch.pl
	space=p.get_world_3d().direct_space_state
	ball.radius=.044
	blocks=st.city.blocks
	basis_node=Node3D.new()
	st.add_child(basis_node)
	plan()
	await create_timer(1.).timeout
	while game.hud.dialogue_active():
		game.hud.advance()
		await process_frame
	if game.targs.has("survey"):survey()
	elif game.targs.has("upper"):await upper_homes()
	elif game.targs.has("photos"):await photos()
	else:await trial()
	print("BLOCKS OK" if not errors else "BLOCKS FAIL "+str(errors))
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)
