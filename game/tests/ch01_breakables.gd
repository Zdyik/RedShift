extends "res://tests/ch01_blocks.gd"
## --fixed-fps 60 --script res://tests/ch01_breakables.gd -- test=blocks ch=1 docked=1 q=2
## Add stills=1 with a renderer to save the live route under qa/evidence/breakables.
const C=preload("res://scripts/cargo_list.gd")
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
	check(not blocks._break_pane(basis_node.to_global(pane+Vector3.RIGHT*1.04),id),"Frame resists impact")
	await key(KEY_1)
	await create_timer(.55).timeout
	await aim(basis_node.to_global(pane))
	check(combat.weapon==C.PISTOL and combat.active,"Pistol ready")
	await snapshot("01-pane")
	var before:int=combat.clip[C.PISTOL]
	await click()
	await create_timer(.094).timeout
	check(combat.clip[C.PISTOL]==before-1 and room().state.get("shattered",false),"Pistol breaks a real shop pane")
	check(not room().pane.get_node("GlassSheet").visible and not occupied(basis_node,pane),"Glass mesh and solid gone")
	check(occupied(basis_node,pane+Vector3.RIGHT*1.04),"Sash still solid")
	check(not bag.fragile.bursts.is_empty(),"Impact released shards")
	await snapshot("02-impact")
	await create_timer(1.77).timeout
	await snapshot("03-open")
	check(bag.fragile.bursts.is_empty(),"Debris expired")
	await key(KEY_H)
	await visit(elsewhere,entry)
	check(not blocks.live.has(id),"Storefront unloaded")
	await visit(market,entry)
	check(room().state.get("shattered",false) and not occupied(basis_node,pane),"Damage survives room reload")
	await visit(wash,Vector3(B.WINDOW,0.,1.17))
	check(occupied(basis_node,pane),"Other window shares mesh but stays intact")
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
	print("BREAKABLES ", "FAIL" if errors else "OK")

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
