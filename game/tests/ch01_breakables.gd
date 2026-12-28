extends "res://tests/ch01_blocks.gd"
## --fixed-fps 60 --script res://tests/ch01_breakables.gd -- test=blocks ch=1 docked=1 q=2
## Add stills=1 with a renderer to save the live route under qa/evidence/breakables.
const C=preload("res://scripts/cargo_list.gd")
const F=preload("res://scripts/fracture.gd")
var bag
var combat

func snapshot(tag:String):
	if not game.targs.has("stills") or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/breakables/")
	DirAccess.make_dir_recursive_absolute(dir)
	check(root.get_texture().get_image().save_png(dir+tag+".png")==OK,"Snapshot "+tag)

func click():
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=root.get_visible_rect().size*.5
	e.pressed=true
	Input.parse_input_event(e)
	await process_frame
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func equip_prop(id:int):
	await key(KEY_I)
	if not bag.menu:
		check(false,"Inventory accessible")
		return
	await key(KEY_3)
	for i in bag.menu.items.size():
		if bag.menu.selected==id:break
		await key(KEY_RIGHT)
	await key(KEY_Q)
	await create_timer(.46).timeout
	check(bag.hand==id and combat.weapon<0,"Q to hold "+C.title(id))

func aim(at:Vector3):
	var delta:Vector3=p.global_basis.inverse()*(at-p.cam.global_position)
	p.face(rad_to_deg(atan2(-delta.x,-delta.z)))
	p.pitch=rad_to_deg(atan2(delta.y,Vector2(delta.x,delta.z).length()))
	await create_timer(.43).timeout

func trial():
	bag=ch.shore.cargo
	combat=bag.combat
	combat.rng.seed=91
	bag.fragile.rng.seed=328095
	var market:=address(-42.,393.)
	var wash:=address(-58.,393.)
	var elsewhere:=address(23.,470.)
	if market.is_empty() or wash.is_empty() or elsewhere.is_empty():
		check(false,"M2 storefronts")
		return
	var entry:=Vector3(B.WINDOW,0.,3.)
	await visit(market,entry)
	var id:Vector2i=room().id
	var pane:=Vector3(B.WINDOW,1.71,0.)
	check(occupied(basis_node,pane),"Closed glass blocks before damage")
	check(blocks._strike_pane(basis_node.to_global(pane+Vector3.RIGHT*1.04),1.,0.,0,id)==F.Hit.BLOCKED,"Frame resists impact")
	var near:=[{"point":Vector2.ZERO}]
	var far:=Vector2(.91,0.)
	check(F.outcome([],far,.35,.12)==F.Hit.BROKEN and F.outcome([],far,.35,.47)==F.Hit.WEB,"First shot has two outcomes")
	check(F.outcome(near,far,.35,.47)==F.Hit.BROKEN and F.outcome(near,far,.35,.93)==F.Hit.WEB,"Distant shot accumulates stress")
	check(F.outcome(near,Vector2(.15,.1),.35,.99)==F.Hit.BROKEN and F.outcome(near+near,far,.35,.99)==F.Hit.BROKEN,"Close hit or third hit always breaks")
	await key(KEY_1)
	await create_timer(.55).timeout
	await aim(basis_node.to_global(pane))
	check(combat.weapon==C.PISTOL and combat.active,"Pistol ready")
	await snapshot("01-pane")
	var before:int=combat.clip[C.PISTOL]
	await click()
	var loose=bag.fragile.falls
	check(loose.size()==1,"Stopped pistol hit frees one batch of small fragments")
	var group=loose.front() if not loose.is_empty() else null
	var origins:=PackedVector3Array()
	if group:
		print("RIGID ",group.bodies.size()," surfaces ",group.mesh.get_surface_count())
		check(group.bodies.size() in [2,3,4] and group.mesh.get_surface_count()==1,"Small rigid set in a single mesh")
		for body:RigidBody3D in group.bodies:
			origins.append(body.position)
			check(body.collision_layer==0 and body.collision_mask==1 and body.continuous_cd,"Shard collides with scenery only and cannot block shots")
	await create_timer(.55).timeout
	if group:
		for i in group.bodies.size():
			var shard:RigidBody3D=group.bodies[i]
			check(shard.position.y<origins[i].y-.65 and shard.position.z>.03,"Detached piece falls outside the window")
		print("SHARD ",group.age," ",group.bodies[0].position)
	check(combat.clip[C.PISTOL]==before-1 and room().state.get("scars",[]).size()==1,"Pistol bullet stopped in laminate")
	var sheet=room().pane.get_node("GlassSheet")
	check(sheet.visible and sheet.has_node("Spiderweb") and occupied(basis_node,pane),"Spiderweb visible and solid")
	check(bag.fragile.bursts.is_empty(),"Surviving pane has no full-sheet burst")
	verify_profile(sheet,room().state.scars[0])
	var plates=sheet.get_node("Spiderweb/RetainedGlass")
	var data=plates.mesh.surface_get_arrays(0)
	var slopes:={}
	var highest:=.0305
	var lowest:=.0305
	for j in data[Mesh.ARRAY_VERTEX].size():
		var q:Vector3=data[Mesh.ARRAY_VERTEX][j]
		var normal:Vector3=data[Mesh.ARRAY_NORMAL][j]
		if data[Mesh.ARRAY_TEX_UV][j].x<.1:slopes[normal.snappedf(.02)]=true
		highest=maxf(q.z,highest)
		lowest=minf(q.z,lowest)
	check(slopes.size()>10 and highest>.035 and lowest<.03,"Outer pieces have independent faces, raised tips and deep side walls")
	print("PLATES ",plates.get_meta("retained_count")," normals ",slopes.size()," max lift ",snappedf((highest-.0305)*1000.,.01)," mm")
	await snapshot("01-web")
	if DisplayServer.get_name()=="headless":
		await create_timer(.44).timeout
		if group:
			var first:RigidBody3D=group.bodies[0]
			print("LANDING ",first.position," contact ",group.landed)
			check(group.landed and first.position.y> -1.76 and first.position.y< -1.1,"Real impact on the sill or deck")
		await create_timer(1.07).timeout
		check(loose.is_empty() and not is_instance_valid(group) and not bag.fragile.is_physics_processing(),"Loose chips retire and simulation sleeps")
		var old=room().state.get("scars",[]).duplicate(true)
		await visit(elsewhere,entry)
		check(not blocks.live.has(id),"Cracked storefront unloaded")
		await visit(market,entry)
		check(room().state.get("scars",[])==old and room().pane.has_node("GlassSheet/Spiderweb"),"Same web reconstructed on return")
		var reloaded=room().pane.get_node("GlassSheet/Spiderweb/RetainedGlass")
		check(loose.is_empty() and reloaded.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==data[Mesh.ARRAY_VERTEX],"Streaming keeps the same missing cells without another fall")
	await aim(basis_node.to_global(pane))
	await create_timer(.68).timeout
	await click()
	await create_timer(.094).timeout
	check(combat.clip[C.PISTOL]==before-2 and room().state.get("shattered",false),"A second shot to the web releases the pane")
	check(not room().pane.get_node("GlassSheet").visible and not occupied(basis_node,pane),"Glass mesh and solid gone")
	check(occupied(basis_node,pane+Vector3.RIGHT*1.04),"Sash still solid")
	check(not bag.fragile.bursts.is_empty(),"Impact released shards")
	await snapshot("02-impact")
	await create_timer(1.77).timeout
	await snapshot("03-open")
	check(bag.fragile.bursts.is_empty() and loose.is_empty(),"Debris expired")
	check(bag.fragile.chip_budget(p.global_position+Vector3.RIGHT*30.)==0 and bag.fragile.chip_budget(p.global_position+Vector3.RIGHT*14.)==1,"Small fragments scale with distance")
	await key(KEY_H)
	await visit(elsewhere,entry)
	check(not blocks.live.has(id),"Storefront unloaded")
	await visit(market,entry)
	check(room().state.get("shattered",false) and not occupied(basis_node,pane),"Damage survives room reload")
	await visit(wash,Vector3(B.WINDOW,0.,1.17))
	check(occupied(basis_node,pane) and not room().pane.has_node("GlassSheet/Spiderweb"),"Other window shares mesh but stays intact")
	if DisplayServer.get_name()=="headless":
		# A second, distant shot can leave both raised regions on one sash.
		for i in 2:
			var side:=float(2*i-1)
			var hit:Vector3=room().pane.to_global(Vector3(side*.33,.2,side*.0305))
			check(blocks._strike_pane(hit,.35,.99,3712+i,room().id)==F.Hit.WEB,"Separate wound on side %d"%int(side))
		var both:=room().pane.get_node("GlassSheet") as MeshInstance3D
		check(both.get_child_count()==2 and occupied(basis_node,pane),"Two distinct fractures keep the sash solid")
		for scar in room().state.get("scars",[]):verify_profile(both,scar)
		var total:=0
		for batch in loose:total+=batch.bodies.size()
		var limit:int=bag.fragile.MAX_CHIPS if bag.game.quality>=2 else bag.fragile.MAX_CHIPS/2
		print("DROPS ",total," of ",limit)
		check(loose.size()==2 and total==limit and bag.fragile.chip_budget(p.global_position)==0,"Two hits fill the rigid-body budget")
		if loose.size()==2:
			check(loose[0].bodies[0].position.z<0. and loose[1].bodies[0].position.z>0.,"Front and rear shots shed different sides")
		for mark in both.get_children():
			var retained=mark.get_node("RetainedGlass")
			var other:Vector2=retained.material_override.get_shader_parameter("neighbour")
			check(absf(other.x+mark.position.x)<.001 and absf(other.y-.2)<.001,"Retained edges meet at the neighbouring cut")
	await key(KEY_7)
	await create_timer(.52).timeout
	await click()
	await create_timer(.56).timeout
	check(room().state.get("shattered",false),"Melee strike breaks second window")
	await key(KEY_H)
	await visit(market,Vector3(B.WINDOW,0.,5.))
	await equip_prop(C.COFFEE)
	var mass:int=bag.weight()
	await key(KEY_G)
	await create_timer(.32).timeout
	var drop:="drop/"+str(bag.next_drop)
	check(bag.drops.has(drop) and bag.hand<0 and bag.weight()==mass-C.weight(C.COFFEE),"G places without breaking")
	if bag.drops.has(drop):
		await key(KEY_Q)
		check(not bag.drops.has(drop) and bag.hand==C.COFFEE and bag.weight()==mass,"Q picks up same bottle")
		p.pitch=-48.
		await create_timer(.42).timeout
		await snapshot("04-hand")
		await click()
		check(bag.hand<0 and bag.weight()==mass-C.weight(C.COFFEE) and not bag.fragile.flying.is_empty(),"Click launches one bottle from hand")
		for i in 96:
			if bag.fragile.flying.is_empty():break
			await physics_frame
		check(bag.fragile.flying.is_empty() and not bag.fragile.bursts.is_empty(),"Impact on street shatters projectile")
		await create_timer(.14).timeout
		await snapshot("05-bottle")
		await create_timer(1.82).timeout
		check(bag.fragile.bursts.is_empty() and not bag.fragile.is_physics_processing(),"Simulation sleeps after impact")
	p.pitch=0.
	await equip_prop(C.TONIC)
	await key(KEY_G)
	await create_timer(.22).timeout
	drop="drop/"+str(bag.next_drop)
	check(bag.drops.has(drop),"Second prop available on the pavement")
	if bag.drops.has(drop):
		var item:Dictionary=bag.groups[drop].slots[0]
		mass=bag.weight()
		await key(KEY_1)
		await create_timer(.62).timeout
		Input.action_press("aim")
		await create_timer(.4).timeout
		await aim(item.host.to_global(item.pt))
		await snapshot("06-target")
		await click()
		Input.action_release("aim")
		await create_timer(.085).timeout
		check(not bag.drops.has(drop) and not bag.groups.has(drop) and bag.weight()==mass,"Shooting a dropped bottle never credits inventory")
		await snapshot("07-tonic")
		await key(KEY_H)
	await test_shelf()
	if DisplayServer.get_name()=="headless":
		await visit(elsewhere,entry)
		await key(KEY_1)
		await create_timer(.55).timeout
		await aim(basis_node.to_global(pane))
		bag.fragile.rng.seed=875
		await click()
		await create_timer(.15).timeout
		check(room().state.get("shattered",false),"A fresh pane can still shatter in one pistol shot")
	print("BREAKABLES ", "FAIL" if errors else "OK")

func verify_profile(sheet:MeshInstance3D,scar:Dictionary):
	# The impact must be cut into the main pane itself. An extra decal
	# on a box would have no vertices at either end of the test segment.
	var skin:PackedVector3Array=sheet.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var front:=-INF
	var rear:=INF
	var lips:=0
	var filaments:=0
	for v in skin:
		var r:float=scar.point.distance_to(Vector2(v.x,v.y))
		if r<.001:
			front=maxf(front,v.z*scar.side)
			rear=minf(rear,v.z*scar.side)
		elif r<.075 and v.z*scar.side>.0306:lips+=1
		elif r<.085 and v.z*scar.side<-.002:filaments+=1
	check(front<.015 and rear>-.026 and front-rear>.005,"Recessed entry, rear spall and retained core")
	check(lips>0 and filaments>0,"Uneven raised chip edges on the real pane")
	print("PROFILE entry %.1f mm / rear %.1f mm / residual %.1f mm"%[(.0305-front)*1000.,(.0305+rear)*1000.,(front-rear)*1000.])

func test_shelf():
	# A small fixture on the existing street exercises the stacked batch,
	# token lifetime, obstruction and the separation from the movement mask.
	var shelf:=Node3D.new()
	basis_node.add_child(shelf)
	shelf.position=Vector3(B.WINDOW,.71,2.5)
	var rows:=[[C.JAR,Vector3.ZERO],[C.JAR,Vector3.RIGHT*.57],[C.TOOL,Vector3.LEFT*.57]]
	var group:="breakable-fixture"
	bag.mount(shelf,group,rows)
	await physics_frame
	var rear:Dictionary=bag.groups[group].slots[1]
	var first:Dictionary=bag.groups[group].slots[0]
	var at:=shelf.to_global(first.pt)
	var front:=shelf.global_basis.z
	var h:Dictionary=combat.ray(at+front*.28,at,[p.get_rid()])
	check(not occupied(shelf,first.pt) and h.get("collider")==first.fragile_body,"Shot-only target does not block walking")
	var old_mass:int=bag.weight()
	check(bag.fragile.impact(h,-front),"Jar responds to hit")
	check(not bag.fragile.impact(h,-front),"Repeat hit cannot remove another item")
	check(rear.index==0 and rear.mm.visible_instance_count==1 and bag.weight()==old_mass,"MultiMesh compaction and stock remain consistent")
	check(not bag.groups[group].slots[-1].has("fragile_owner"),"Metal tools excluded")
	bag.unmount(group)
	shelf.queue_free()
	await physics_frame
	shelf=Node3D.new()
	basis_node.add_child(shelf)
	shelf.position=Vector3(B.WINDOW,.71,2.5)
	bag.mount(shelf,group,rows)
	await physics_frame
	check(bag.groups[group].slots.size()==2 and bag.groups[group].slots[0].token==rear.token,"Shattered stock stays gone after remount")
	bag.fragile.blast(shelf.to_global(rear.pt)+front*.46,front,{},.96)
	check(bag.groups[group].slots.size()==1,"Blast breaks a nearby jar")
	bag.unmount(group)
	shelf.queue_free()
