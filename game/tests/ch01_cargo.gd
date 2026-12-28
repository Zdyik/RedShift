extends "res://tests/ch01_blocks.gd"
const C=preload("res://scripts/cargo_list.gd")
var bag

func snap(id:String):
	if not render or "no_capture=1" in OS.get_cmdline_user_args():return
	for i in 9:await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../qa/evidence/cargo/"+id+".jpg")
	check(root.get_texture().get_image().save_jpg(path,.96)==OK,"Image "+id)

func run():
	seed(1371)
	render=DisplayServer.get_name()!="headless"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(3.48).timeout
	p=ch.pl
	bag=ch.shore.cargo
	blocks=st.city.blocks
	basis_node=Node3D.new()
	st.add_child(basis_node)
	while game.hud.dialogue_active():
		game.hud.advance()
		await process_frame
	await create_timer(.7).timeout
	print("BRIDGE ",ch.vessel.spawn_bridge," RAMP ",ch.vessel.spawn_ramp," GROUPS ",bag.groups.size())
	await snap("bridge")
	await key(KEY_I)
	check(bag.menu!=null and paused,"Open pack")
	if bag.menu:
		await snap("backpack")
		await key(KEY_7)
		await key(KEY_RIGHT)
		await snap("craft")
		await key(KEY_5)
		await key(KEY_F)
		await snap("journal")
		await key(KEY_ESCAPE)
		await key(KEY_ESCAPE)
		if bag.menu: await create_timer(.34).timeout
		check(bag.menu==null and not paused,"Restore play")
		await create_timer(.4).timeout
	await exercise()
	print("CARGO OK" if not errors else "CARGO FAIL "+str(errors))
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)

func pose(label:String):
	if not render:return
	var c:Camera3D=ch.ext_cam
	c.attributes=null
	c.make_current()
	game.hud.hide()
	bag.hud.modulate.a=0.
	c.near=.04
	c.fov=57.
	c.global_position=p.actor.to_global(Vector3(1.1,1.42,-1.34))
	c.look_at(p.actor.to_global(Vector3(.08,1.18,-.18)),p.actor.global_basis.y)
	await snap(label)
	bag.hud.modulate.a=1.
	game.hud.show()
	p.cam.make_current()

func exercise():
	check(bag.groups.size()>30,"Station displays")
	for i in C.STOCK.size():check(bag.models.get_mesh(i).get_aabb().has_volume(),C.title(i))
	var locker:Node3D
	var cabinets:=0
	for g in bag.groups.values():
		if g.node.has_meta("drawer"):
			cabinets+=1
			if st.to_local(g.node.global_position).distance_to(Vector3(-151.,-203.62,204.175))<1.:locker=g.node
	check(cabinets==52,"Salvage drawers "+str(cabinets))
	if locker:
		await place_on(locker,Vector3(0,-1.38,2.62))
		await create_timer(.55).timeout
		await snap("drawer")
		check(bag.target.has("locker"),"Locker prompt "+str(bag.nearby.size()))
		bag.stock.erase(C.TOOL)
		await key(KEY_E)
		check(bag.target.has("locker"),"Requires driver")
		bag.stock[C.TOOL]=1
		await key(KEY_E)
		await create_timer(.7).timeout
		await snap("salvage")
		check(bag.nearby.size()>=3 and not bag.target.has("locker"),"Exposed parts "+str(bag.nearby.size()))
		if not bag.target.is_empty():
			var original:int=bag.weight()
			await key(KEY_E)
			check(bag.weight()>original,"Recover part")
	else:check(false,"Find west freight locker")
	var hold:int=bag.weight()
	await key(KEY_Z)
	check(bag.enabled.has(C.SCAN),"Survey on")
	await place_on(ch.vessel,Vector3(2.32,4.01,-27.04))
	p.pitch=-28.
	await create_timer(.6).timeout
	await snap("ship")
	bag.hold(C.SCAN)
	await create_timer(.44).timeout
	await pose("scanner")
	bag.hold(-1)
	print("SHIP ",ch.vessel.to_local(p.global_position)," count ",bag.nearby.size())
	var d:Dictionary=blocks.neighbourhoods.hubs[3]
	await visit(d,Vector3(-5.9,0,-2.33))
	p.pitch=-13.
	await create_timer(.65).timeout
	await snap("shelf")
	var number:int=bag.nearby.size()
	check(number>=2,"Reachable shelf stock "+str(number))
	if number>=2:
		var a:String=bag.target.token
		await key(KEY_X)
		check(bag.target.token!=a,"Cycle selection")
		var id:int=bag.target.id
		var token:String=bag.target.token
		# The dummy renderer returns constant black with alpha 1 for
		# MultiMesh reads. Verify the GPU buffer only with a real device.
		var contact:MultiMesh=bag.target.get("contact_mm") if RenderingServer.get_rendering_device() else null
		var index:int=bag.target.get("contact_index",-1)
		if contact:check(contact.get_instance_custom_data(index).a>0.,"Visible contact before pickup")
		await key(KEY_Q)
		if contact:check(contact.get_instance_custom_data(index).a==0.,"No contact after pickup")
		check(bag.consumed.has(token) and bag.hand==id and is_instance_valid(bag.held),"Hold actual object")
		check(bag.weight()==hold+C.weight(id),"Weight added once")
		await create_timer(.28).timeout
		await snap("held")
		await pose("grip")
		await key(KEY_E)
		check(bag.hand<0,"Stow in backpack")
		await visit(d,Vector3(B.ENTRY,0.,2.12))
		check(not bag._clear(basis_node.to_global(Vector3(B.ENTRY,1.,-2.2))) if not room().state.door else bag.nearby.is_empty(),"Closed entrance blocks pickup")
		await visit(blocks.neighbourhoods.hubs[5],Vector3(B.ENTRY,0.,2.42))
		await visit(d,Vector3(-5.9,0.,-2.33))
		var key_name:="unit/%d/0"%int(d.id)
		check(not bag.groups[key_name].slots.any(func(v):return v.token==token),"Taken item remains absent after reload")
	await visit(d,Vector3(-3.24,0.,1.19))
	var check_mass:int=bag.weight()
	bag.hold(C.SCAN)
	await key(KEY_G)
	check(bag.hand==C.SCAN and bag.weight()==check_mass and bag.next_drop==0,"Reject through-wall placement without losing item")
	bag.hold(-1)
	await visit(d,Vector3(-1.15,0.,6.77))
	p.pitch=-17.
	await create_timer(.35).timeout
	var before:int=bag.weight()
	await key(KEY_I)
	await key(KEY_2)
	check(bag.menu.selected==C.SCAN,"Choose scanner from gear for placement")
	await key(KEY_G)
	if bag.menu: await create_timer(.34).timeout
	await create_timer(.38).timeout
	check(bag.weight()==before-C.weight(C.SCAN) and bag.groups.has("drop/1"),"Place held inventory outside "+bag.banner)
	print("DROP ",bag.nearby.size()," at ",here())
	await snap("placed")
	await key(KEY_E)
	check(bag.weight()==before and not bag.groups.has("drop/1"),"Recover placed gear once")
	bag.stock[C.BOX]=1
	bag.hold(C.BOX)
	await key(KEY_G)
	await create_timer(.42).timeout
	check(bag.groups.has("drop/2") and not bag.stock.has(C.BOX),"Place bulky freight")
	if bag.groups.has("drop/2"):
		var crate=bag.groups["drop/2"].slots[0]
		check(is_instance_valid(crate.solid) and crate.solid.collision_layer==1,"Solid dropped case")
		await key(KEY_Q)
		check(bag.hand==C.BOX and not bag.groups.has("drop/2"),"Reclaim solid case")
		await key(KEY_E)
		bag.remove(C.BOX)
	var at:=Vector3(-5.85,0.,-2.26)
	await visit(blocks.neighbourhoods.hubs[2],at)
	check(bag.vendor,"Shop in range")
	await key(KEY_I)
	if not bag.menu:return
	await key(KEY_3)
	var credits:int=ch.shore.credits
	await key(KEY_T)
	check(ch.shore.credits==credits+C.price(C.TEA),"Trade one stack member")
	await snap("trade")
	await key(KEY_F)
	check(bag.boost>0.,"Consume ration")
	await key(KEY_ESCAPE)
	if bag.menu: await create_timer(.34).timeout
	await create_timer(.35).timeout
	check(p.cargo_pace>1.07,"Sprint boost")
	bag.stock[C.COIL]=2
	await key(KEY_I)
	await key(KEY_7)
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await key(KEY_F)
	check(bag.stock.has(C.DRIVE) and not bag.stock.has(C.COIL),"Assemble drive")
	await key(KEY_2)
	await key(KEY_RIGHT)
	await key(KEY_F)
	await key(KEY_RIGHT)
	await key(KEY_F)
	await key(KEY_ESCAPE)
	if bag.menu: await create_timer(.34).timeout
	await create_timer(.33).timeout
	check(bag.lamp.visible and p.cargo_pace>1.19,"Enable lamp and drive")
	var count:=0
	for deck in range(7):
		var hub:Dictionary=blocks.neighbourhoods.hubs[deck]
		await visit(hub,Vector3(-5.85,0.,-2.26))
		p.pitch=-12.
		await create_timer(.25).timeout
		check(bag.nearby.size()>0,"Loose stock deck "+str(deck)+" / "+str(bag.nearby.size()))
		if bag.nearby.is_empty():continue
		var picked:String=bag.target.token
		await key(KEY_E)
		if bag.consumed.has(picked):count+=1
	check(count==7,"Collect per deck "+str(count))
	await place_on(st,Vector3(-46.,-205.,148.3))
	p.pitch=-19.
	await create_timer(.44).timeout
	await snap("cantina")
	
	check(not bag.nearby.is_empty(),"Bar table")
	if not bag.nearby.is_empty():
		var token:String=bag.target.token
		var saved:Dictionary=bag.stock.duplicate()
		bag.stock={C.BOX:5,C.BOOK:3}
		await key(KEY_E)
		check(not bag.consumed.has(token) and bag.weight()==23930,"Full backpack preserves stock")
		bag.stock=saved
	await key(KEY_I)
	if bag.menu:
		await key(KEY_1)
		await snap("collected")
		var e:=InputEventMouseButton.new()
		e.position=bag.menu._offset()+Vector2(981,733)*bag.menu._scale()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=true
		root.push_input(e,true)
		await process_frame
		check(bag.menu.cursor==1,"Select item by mouse")
		e=e.duplicate()
		e.pressed=false
		root.push_input(e,true)
		await process_frame
		await key(KEY_ESCAPE)
	await create_timer(.33).timeout
	bag.stock={}
	for i in C.STOCK.size():bag.stock[i]=1
	bag.hold(C.BOX)
	await create_timer(.49).timeout
	await pose("case")
	bag.hold(-1)
	await key(KEY_I)
	if bag.menu:
		await key(KEY_PAGEDOWN)
		check(bag.menu.cursor==12 and bag.menu.selected==bag.menu.items[12],"Second page")
		await snap("components")
		await key(KEY_PAGEDOWN)
		check(bag.menu.cursor==24 and bag.menu.selected==bag.menu.items[24],"Third page")
		await key(KEY_6)
		await key(KEY_F)
		await create_timer(.49).timeout
		check(not paused and bag.hand==C.CAMERA,"Hold from menu")

