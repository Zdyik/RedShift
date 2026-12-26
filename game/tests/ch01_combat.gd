extends "res://tests/ch01_districts.gd"
const C=preload("res://scripts/cargo_list.gd")
var bag
var c
var dummy:Actor
var site:Transform3D
var stable:=Vector3.ZERO

func snap(id:String):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://../qa/evidence/combat/"+id+".jpg")
	check(root.get_texture().get_image().save_jpg(path,.96)==OK,"PHOTO "+id)

func tour():
	await routes()

func settle(t:float):
	await create_timer(t).timeout

func aim_height(y:float):
	var d:Vector3=p.global_basis.inverse()*(dummy.global_position-p.global_position)
	var yaw:=atan2(-d.x,-d.z)
	var side:float=p.shoulder*(1.-p.first_person)
	yaw+=asin(clampf(side/d.length(),-.9,.9))
	p.face(rad_to_deg(yaw))
	p.pitch=rad_to_deg(atan2(y-1.6,d.length()+p.cam_dist*(1.-p.first_person)))
	await settle(.24)

func choose(code:Key,id:int):
	await key(code)
	await settle(.36)
	check(c.weapon==id,"Quick select "+C.title(id))

func reset_dummy():
	c.patrol.clear()
	dummy.down_time=0.
	dummy.health=100.
	dummy.trailing=100.
	dummy.hit_body.collision_layer=1
	dummy.shield=0.
	dummy.shield_limit=0.
	dummy.stagger=0.
	dummy.exposed=0.

func fire(t:float):
	Input.action_press("fire")
	await settle(t)
	Input.action_release("fire")
	await process_frame

func routes():
	bag=ch.shore.cargo
	c=bag.combat
	c.rng.seed=14
	bag.fade=0.
	site=Q.frame(3,-4.,616.65,PI*.5)
	await place_on(st,site.origin)
	stable=p.global_position
	await settle(.7)
	bag.fade=0.
	check(c.active and c.hp==100.,"On foot vitals ready")
	print("MASS ",bag.weight())
	await key(KEY_K)
	check(bag.menu!=null and bag.menu.group==7 and bag.menu.items.size()==21,"Arsenal and equipment")
	if not bag.menu:return
	await key(KEY_RIGHT)
	await key(KEY_F)
	await settle(.36)
	await snap("armory")
	check(c.weapon==C.RIFLE and bag.enabled.has(C.RIFLE),"Equip from inventory")
	await key(KEY_DOWN)
	await key(KEY_RIGHT)
	await settle(.35)
	await snap("blade")
	await key(KEY_DOWN)
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	await key(KEY_F)
	check(c.defense==15 and c.capacity==18.,"Light armor")
	await key(KEY_RIGHT)
	await key(KEY_F)
	check(c.defense==26 and c.capacity==32. and not bag.enabled.has(C.VEST),"Mutually exclusive torso plates")
	await key(KEY_RIGHT)
	await key(KEY_F)
	await key(KEY_RIGHT)
	await key(KEY_F)
	await key(KEY_LEFT)
	await key(KEY_LEFT)
	await settle(.36)
	await snap("plate")
	check(c.defense==43 and c.capacity==52. and c.shield==52.,"Helmet, arms and chest stack")
	await key(KEY_ESCAPE)
	await settle(.66)
	dummy=Actor.make("Courier",{"resident":true,"armor":true,"top":Color("35515f"),"pants":Color("282f3b")})
	st.add_child(dummy)
	dummy.transform=site.translated_local(Vector3(0,0,-8.)).rotated_local(Vector3.UP,PI)
	dummy.add_collider()
	await aim_height(1.17)
	print("AIM ",point()," ",dummy.position," ",p.pitch," ",c.target)
	check(c.target==dummy and c.tags.has(dummy),"Visible NPC selected")
	await snap("street")
	await key(KEY_V)
	await settle(.46)
	await snap("hip")
	await key(KEY_V)
	await settle(.36)
	Input.action_press("aim")
	await settle(.53)
	check(p.first_person>.98 and p.optic>.98,"Right mouse shoulder to first person")
	await aim_height(1.22)
	await snap("sight")
	var before:int=c.clip[C.RIFLE]
	Input.action_press("fire")
	await settle(.024)
	await snap("flash")
	await settle(.091)
	Input.action_release("fire")
	await process_frame
	await snap("hit")
	print("RIFLE ",c.fired," hp ",dummy.health," shield ",dummy.shield)
	check(c.clip[C.RIFLE]<=before-2 and dummy.health<100. and dummy.shield<=0. and c.hit_time>0.,"Automatic fire breaks the shield")
	Input.action_release("aim")
	await key(KEY_R)
	await settle(.47)
	check(c.loading>0.,"Timed reload")
	await snap("reload")
	await settle(1.61)
	check(c.clip[C.RIFLE]==before and c.reserve[C.RIFLE]==before*5-c.fired,"Reload conserves rounds")
	check(c.patrol.squad.size()>0,"Security team dispatched")
	await settle(1.47)
	check(c.shield<52. and c.hp==100.,"Security fire intercepted by armor")
	await snap("alarm")
	reset_dummy()
	await choose(KEY_1,C.PISTOL)
	await key(KEY_V)
	await settle(.33)
	await aim_height(1.59)
	await snap("pistol")
	await fire(.34)
	check(c.clip[C.PISTOL]==13 and dummy.health<50.,"Single shot critical")
	await key(KEY_V)
	reset_dummy()
	await choose(KEY_3,C.SMG)
	await aim_height(1.2)
	await fire(.25)
	check(c.clip[C.SMG]<=35 and dummy.health<100.,"SMG")
	reset_dummy()
	await choose(KEY_4,C.SHOTGUN)
	await aim_height(1.2)
	await fire(.1)
	check(c.clip[C.SHOTGUN]==6 and dummy.health<100.,"Shotgun pattern")
	reset_dummy()
	await choose(KEY_5,C.MARKSMAN)
	Input.action_press("aim")
	await settle(.45)
	await aim_height(1.59)
	await snap("scope")
	await fire(.1)
	Input.action_release("aim")
	check(dummy.incapacitated() and dummy.hit_body.collision_layer==0,"Scoped shot and downed target")
	await snap("down")
	reset_dummy()
	await choose(KEY_6,C.BURST)
	await aim_height(1.23)
	await fire(.38)
	check(c.clip[C.BURST]==21,"Three rounds per burst")
	reset_dummy()
	await choose(KEY_7,C.KATANA)
	dummy.transform=site.translated_local(Vector3(0,0,-2.03)).rotated_local(Vector3.UP,PI)
	await aim_height(1.26)
	await snap("drawn")
	await fire(.32)
	await snap("slash")
	check(dummy.health==46.,"Katana arc")
	await fire(.55)
	check(dummy.incapacitated(),"Second strike downs NPC")
	dummy.down_time=.31
	await settle(.49)
	check(dummy.health==100. and dummy.hit_body.collision_layer==1,"NPC recovers")
	reset_dummy()
	await choose(KEY_8,C.KNIFE)
	dummy.transform=site.translated_local(Vector3(0,0,-1.36))
	await aim_height(1.23)
	await fire(.18)
	check(dummy.health<50.,"Knife rear bonus")
	reset_dummy()
	await settle(.33)
	c.shield=0.
	c.hp=100.
	Input.action_press("aim")
	await settle(.24)
	c.harm(25.,dummy.global_position)
	Input.action_release("aim")
	print("GUARD ",c.hp)
	check(c.hp>92. and c.hp<99.,"Guard reduces frontal damage")
	await settle(.08)
	c.shield=0.
	c.hp=100.
	c.harm(40.,dummy.global_position)
	check(absf(c.hp-77.2)<.01,"Flat armor after shield loss")
	await key(KEY_T)
	check(c.hp==100. and not bag.stock.has(C.TONIC),"Consume tonic")
	await choose(KEY_1,C.PISTOL)
	c.clip[C.PISTOL]=0
	c.reserve[C.PISTOL]=0
	await key(KEY_B)
	await settle(1.6)
	check(c.clip[C.PISTOL]==14 and c.reserve[C.PISTOL]==28,"Cell to reserve")
	var cover:=StaticBody3D.new()
	st.add_child(cover)
	cover.transform=site.translated_local(Vector3(0,1.06,-.78))
	Kit.box_part(cover,Vector3.ZERO,Vector3(3.8,2.32,.19))
	await aim_height(1.18)
	await fire(.09)
	check(dummy.health==100. and c.target!=dummy and not c.tags.has(dummy),"Wall blocks aim and damage")
	cover.queue_free()
	await key(KEY_H)
	check(c.weapon<0 and not p.armed,"Holster")
	c.harm(400.,dummy.global_position)
	await settle(.33)
	check(c.hp==0. and not p.control,"Emergency recovery immobilizes player")
	await snap("recovery")
	await settle(2.77)
	check(c.hp==100. and p.control and p.cam.current,"Recovery restores camera, controls and health")
	for id in [C.CUIRASS,C.HELMET,C.BRACERS]:bag.activate(id)
	check(c.defense==0 and c.capacity==0.,"Unequip resets protection")
	await choose(KEY_2,C.RIFLE)
	bag.remove(C.RIFLE)
	check(c.weapon<0 and not bag.enabled.has(C.RIFLE),"Remove last equipped item")
	bag.vendor=true
	var balance:int=ch.shore.credits
	bag.combat.replace_item(C.RIFLE)
	check(bag.stock.has(C.RIFLE) and ch.shore.credits==balance-C.price(C.RIFLE),"Replace equipment with credits")
	dummy.queue_free()
	await actual_resident()

func actual_resident():
	var nell:Dictionary=ch.shore.npcs.nell
	var npc:Actor=nell.a
	var offset:Vector3=st.to_local(npc.global_position)
	await walk_fixture(offset+Vector3(0,0,1.98),0.)
	check(game.cur_interact==nell.it,"Story NPC available before combat")
	await choose(KEY_1,C.PISTOL)
	c._damage(npc,140.,false)
	await settle(.26)
	check(not ch.shore.residents.can_reach("nell",p.global_position) and game.cur_interact!=nell.it,"No conversation while incapacitated")
	c.patrol.clear()
	await place_on(st,offset+Vector3(0.,0.,.22))
	npc.down_time=.11
	await settle(.25)
	check(npc.incapacitated() and npc.hit_body.collision_layer==0,"Do not reactivate the collider under the player")
	await walk_fixture(offset+Vector3(0,0,1.98),0.)
	check(npc.health==100. and game.cur_interact==nell.it,"Restore NPC interaction and collision")
	await key(KEY_F)
	await settle(.46)
	check(ch.shore.residents.current=="nell" and not p.control and not c.active,"Talking suspends combat")
	var count:int=c.fired
	await fire(.22)
	check(c.fired==count,"Cannot shoot through dialogue")
