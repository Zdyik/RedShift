extends "res://tests/ch01_blocks.gd"
const L=preload("res://scripts/relay_levels.gd")
const Q=preload("res://scripts/relay_quarters.gd")
const OUT="res://../qa/evidence/districts/"
var street
func point()->Vector3:return st.to_local(p.global_position)

func run():
	seed(1721)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(2.75).timeout
	p=ch.pl
	space=p.get_world_3d().direct_space_state
	blocks=st.city.blocks
	street=blocks.neighbourhoods
	basis_node=Node3D.new()
	st.add_child(basis_node)
	while game.hud.dialogue_active():
		game.hud.advance()
		await process_frame
	if DisplayServer.get_name()!="headless":await tour()
	elif game.targs.has("access"):await access()
	elif game.targs.has("styles"):await styles()
	elif game.targs.has("services"):await services()
	else:await routes()
	print("DISTRICTS OK" if not errors else "DISTRICTS FAIL "+str(errors))
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)

func drive(axis:int,goal:float,act:String,desc:String):
	var last:=point()
	var dir:=signf(goal-last[axis])
	var faults:=0
	Input.action_press("sprint")
	Input.action_press(act)
	for j in 3200:
		await physics_frame
		var here_pt:=point()
		if dir*(goal-here_pt[axis])<.18:break
		if j%30==29:
			if here_pt.distance_to(last)<.15:break
			last=here_pt
			var ray:=PhysicsRayQueryParameters3D.create(p.global_position+p.up_direction*1.5,p.cam.global_position,1,[p.get_rid()])
			if not space.intersect_ray(ray).is_empty():faults+=1
	Input.action_release("sprint")
	Input.action_release(act)
	for j in 21:await physics_frame
	check(absf(point()[axis]-goal)<.85 and p.is_on_floor(),desc+"  "+str(point()))
	check(faults==0,desc+" camera obstructions "+str(faults))

func routes():
	for deck in range(7):
		var badge:String=L.DECK[deck]
		if deck<2:
			var start:= -60. if deck==0 else -93.
			await place_on(st,Vector3(start,L.LANDINGS[deck],199.))
			await drive(0,-154.,"l",badge+" West")
			check(ch.shore.explore.floor_id(point())==deck,"West location "+badge)
			await drive(0,start,"r",badge+" East")
		else:
			await place_on(st,Q.frame(deck,9.4,484.).origin)
			await drive(2,748.,"b",badge+" Outer boundary")
			check(ch.shore.explore.floor_id(point())==deck,"District location "+badge)
			await drive(2,484.,"f",badge+" Return")

func access():
	for deck in range(7):
		var h:Dictionary=street.hubs[deck]
		await visit(h,Vector3(B.ENTRY,0,1.34))
		check(ch.shore.explore.floor_id(point())==deck,"Deck "+L.DECK[deck])
		check(game.hud.location_text.contains(Q.NAMES[deck].to_upper()),"HUD "+game.hud.location_text)
		if room().door<.01:await press("door",2.11)
		check(room().door>.95,"Open "+h.address)
		await walk_to(basis_node,Vector3(B.ENTRY,0,-2.66),"f","Enter "+h.address)
		await visit(h,Vector3(6.36,0,-.81))
		await walk_to(basis_node,Vector3(6.36,H,-6.72),"f","Climb "+h.address)
		await place_on(st,Q.frame(deck,-171. if deck<2 else 0.,199. if deck<2 else 640.).origin)
		await key(KEY_N)
		await key(KEY_W)
		await key(KEY_W)
		await key(KEY_ENTER)
		await create_timer(.23).timeout
		check(ch.shore.explore.target.get("title","")==Q.NAMES[deck],"Directory "+Q.NAMES[deck])
		ch.shore.explore.clear_pin()
		if deck<2:continue
		for x in [-1.,1.]:
			var dist:float=2030. if deck>=3 else 2410.
			await place_on(st,Q.frame(deck,x*dist,640.).origin)
			check(p.is_on_floor() and ch.shore.explore.floor_id(point())==deck,"Promenade "+str(point()))

func services():
	for deck in [2,3]:
		for k in 4:
			var unit:Dictionary={}
			for d in blocks.plots:
				if d.deck==deck and d.z>=610. and d.z<612. and d.theme==(9 if deck==2 else 6)+k and absf(d.x)<42.:
					unit=d
					break
			check(not unit.is_empty(),"Address %d / %d"%[deck,k])
			if unit.is_empty():continue
			await visit(unit,Vector3(-5.88,0.,-2.41))
			await press("bench",.35)
			var job:Dictionary=blocks.travel
			check(job.get("work",-1)==k,"Operate "+room().kit.title)
			if job.is_empty():return
			match k:
				0:
					for c in [KEY_F,KEY_D,KEY_F,KEY_D,KEY_F]:await key(c)
				1:
					for frame in 450:
						await process_frame
						if blocks.travel.is_empty():break
						if absf(job.value-blocks.Works.TARGETS[job.progress])<.08:await key(KEY_F)
				2:
					for i in 3:
						var target:float=blocks.Works.TARGETS[i]
						var action:="r" if target>job.value else "l"
						Input.action_press(action)
						for j in 95:
							await process_frame
							if absf(target-job.value)<.026:break
						Input.action_release(action)
						await key(KEY_F)
				3:
					for c in [KEY_W,KEY_W,KEY_D,KEY_D,KEY_D,KEY_D,KEY_S,KEY_S,KEY_A,KEY_A,KEY_W,KEY_W]:await key(c)
			await create_timer(.22).timeout
			check(blocks.travel.is_empty() and p.control and room().state.active and blocks.workshops.paid.has(Vector2i(deck,k)),"Finish "+room().kit.title)
			if not blocks.travel.is_empty():await key(KEY_SPACE)
			await press("replay",.25)
			await key(KEY_SPACE)
			await create_timer(.2).timeout
			check(blocks.travel.is_empty() and p.control and not ch.busy,"Cancel "+room().kit.title)

func profiles(deck:int)->Dictionary:
	var samples:={}
	for d in blocks.plots:
		if d.deck!=deck or d.z<610. or d.z>=612.:continue
		if not samples.has(d.style) or absf(d.x)<absf(samples[d.style].x):samples[d.style]=d
	return samples

func styles():
	for deck in range(3,7):
		var samples:=profiles(deck)
		check(samples.size()==6,"Facade selection R%d"%deck)
		var last:=-1
		var count:=[0,0,0,0,0,0]
		for d in blocks.plots:
			if d.deck!=deck:continue
			count[d.style]+=1
			if d.z<610. or d.z>=612.:continue
			check(last!=d.style,"Adjacent styles "+d.address)
			last=d.style
		print("R",deck," styles ",count)
		for kind in samples:
			var d:Dictionary=samples[kind]
			await visit(d,Vector3(B.ENTRY,0.,1.41))
			if room().door<.05:await press("entry",2.14)
			if room().door<.99:await create_timer(.55).timeout
			var leaf:Node3D=room().panel
			var mesh:MeshInstance3D=leaf.get_child(0)
			var bounds:=mesh.get_aabb()
			check(bounds.end.z<=.098 and bounds.position.z>=-.098 and leaf.position.x+bounds.end.x< -2.1,"Pocket "+d.address)
			await walk_to(basis_node,Vector3(B.ENTRY,0,-2.66),"f","Enter "+d.address)
			await visit(d,Vector3(B.RAIL,0.,1.38))
			await press("ladder",.64)
			Input.action_press("sprint")
			Input.action_press("f")
			await create_timer(d.n*H/5.8+1.2).timeout
			Input.action_release("f")
			Input.action_release("sprint")
			check(absf(here().y-d.n*H)<.15 and p.control,"Roof "+d.address+" "+str(here()))
			await visit(d,Vector3(B.WINDOW,H,-1.15))
			p.face(rad_to_deg(basis_node.global_basis.get_euler().y)+180.)
			await create_timer(.26).timeout
			await press("window")
			expect(basis_node,Vector3(B.WINDOW,H+1.1,0),false,"Open "+d.address)
			await visit(d,Vector3(B.WINDOW,H,-.75))
			p.face(rad_to_deg(basis_node.global_basis.get_euler().y)+180.)
			await create_timer(.27).timeout
			await press("grab",.67)
			Input.action_press("l")
			await create_timer(2.64).timeout
			Input.action_release("l")
			check(absf(here().x-B.RAIL)<.14,"Rail "+d.address+" "+str(here()))
			await key(KEY_SPACE)
			await create_timer(1.3).timeout
			check(here().y<.1 and p.control and p.is_on_floor(),"Jump "+d.address)
			print("PROFILE ",d.address," ",B.Architecture.TYPES[kind])

func snap(id:String):
	for i in 6:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path(OUT+id+".jpg"),.94)
	print("PHOTO ",id)

func shoot(id:String,start:Vector3,end:Vector3,angle:=75.):
	var cam:Camera3D=ch.ext_cam
	game.hud.visible=false
	cam.make_current()
	cam.attributes=null
	cam.near=.083
	cam.fov=angle
	cam.global_position=st.to_global(start)
	cam.look_at(st.to_global(end),st.global_basis.y)
	await create_timer(.64).timeout
	await snap(id)
	p.cam.make_current()
	game.hud.visible=true

func tour():
	for deck in range(7):
		var street_id:String=L.IDS[deck]
		var badge:String=L.DECK[deck]
		var h:Dictionary=street.hubs[deck]
		var y:float=L.LANDINGS[deck] if deck<2 else Q.frame(deck,0.,640.).origin.y
		await visit(h,Vector3(B.ENTRY,0.,2.19))
		await shoot(street_id+"_front",h.frame*Vector3(8.4,2.08,12.),h.frame*Vector3(-4.1,6.78,0.),81.)
		if deck<2:
			await shoot(street_id,Vector3(-127.,y+2.36,201.),Vector3(-189.,y+6.,186.))
			await shoot(street_id+"_wide",Vector3(-141.,y+34.,208.),Vector3(-188.,y+17.,152.))
		else:
			await place_on(st,Q.frame(deck,4.,640.).origin)
			if deck>=3:
				await shoot(street_id+"_neighbours",Vector3(0.,y+6.1,646.8),Vector3(0.,y+8.8,608.),78.)
				await visit(h,Vector3(B.ENTRY,0.,2.3))
				await shoot(street_id+"_pair",Vector3(25.,y+1.91,621.4),Vector3(27.9,y+5.19,610.),84.)
				await shoot(street_id+"_corner",Vector3(13.9,y+2.12,622.6),Vector3(26.,y+5.53,610.),74.)
				await shoot(street_id+"_row",Vector3(42.,y+3.1,620.6),Vector3(8.,y+7.2,608.),77.)
				await place_on(st,Q.frame(deck,4.,640.).origin)
			await shoot(street_id,Vector3(4.,y+1.78,645.),Vector3(-43.,y+7.4,625.),78.)
			await shoot(street_id+"_wide",Vector3(4.,y+64.,611.),Vector3(71.,y+22.,676.),78.)
			await shoot(street_id+"_edge",Vector3(2.,y+39.,438.) if deck==2 else Vector3(16.,y+39.,454.),Vector3(9.,y+22.,582.) if deck==2 else Vector3(41.,y+22.,582.),74.)
		await key(KEY_N)
		await key(KEY_W)
		await key(KEY_W)
		await create_timer(.25).timeout
		await snap(street_id+"_map")
		await key(KEY_N)
		await create_timer(.21).timeout
		if deck>=3:
			await visit(h,Vector3(-5.92,0,-2.39))
			await shoot(street_id+"_shop",h.frame*Vector3(-2.58,1.58,-1.17),h.frame*Vector3(-5.93,1.43,-3.77),68.)
			p.face(rad_to_deg(st.global_basis.get_euler().y)+55.)
			await press("work",.52)
			await snap(street_id+"_work")
			await key(KEY_SPACE)
			await create_timer(.16).timeout
	for d in profiles(3).values():
		await visit(d,Vector3(B.ENTRY,0.,2.3))
		await shoot("style"+str(d.style),d.frame*Vector3(3.38,3.04,11.64),d.frame*Vector3(0.,6.39,0.),76.)
