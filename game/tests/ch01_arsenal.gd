extends "res://tests/ch01_combat.gd"
## The nine weapons added beside the original eight, their techniques, and what the second press of a key does.
## Run in a real chapter like ch01_combat.gd.
var line:=[]

func person(at:Vector3,tag:String)->Actor:
	var a:=Actor.make(tag,{"resident":true,"top":Color("35515f"),"pants":Color("282f3b")})
	st.add_child(a)
	a.transform=site.translated_local(at).rotated_local(Vector3.UP,PI)
	a.add_collider()
	line.append(a)
	return a

func fresh():
	c.patrol.clear()
	c.patrol.alarm=0.
	for a in line:
		a.down_time=0.
		a.health=100.
		a.trailing=100.
		a.hit_body.collision_layer=1
		a.shield=0.
		a.shield_limit=0.
		a.stagger=0.
		a.exposed=0.
	p.velocity=Vector3.ZERO
	p.global_position=stable
	await settle(.12)

func take(id:int):
	var n:=C.slot(id)
	for j in 2:
		if c.weapon!=id:
			await key(KEY_0+n)
			await settle(.05)
	await settle(.75)
	check(c.weapon==id,"Key %d draws %s"%[n,C.title(id)])

func put(list:Array):
	for j in line.size():
		line[j].transform=site.translated_local(list[j] if j<list.size() else Vector3(40.+j*2.,0.,40.)).rotated_local(Vector3.UP,PI)
	dummy=line[0]
	await fresh()

func hold(act:String,t:float):
	Input.action_press(act)
	await settle(t)
	Input.action_release(act)
	await process_frame

func hurt(a:Actor)->bool:return a.health<100.

func check_impacts():
	var neck:=dummy.hit_neck()
	var chest:Vector3=dummy.J.chest.global_position
	var through:=dummy.global_basis.z
	var edge:=dummy.global_basis.x
	var contact:=chest-through*.18
	dummy.react_to_hit(contact,through,edge,.8,false)
	var right:float=dummy.J.chest.rotation_degrees.z-dummy.blend.chest.z
	dummy.react_to_hit(contact,through,-edge,.8,false)
	var left:float=dummy.J.chest.rotation_degrees.z-dummy.blend.chest.z
	check(right < -5. and left>5.,"Opposite cuts drive the shoulders apart on contact")
	for j in 8:dummy.react_to_hit(contact,through,Vector3.ZERO,.55,false)
	check(dummy.impact_weight<=1.25 and dummy.hit_neck().is_equal_approx(neck),"Pellet flinch is bounded and preserves the critical plane")
	await settle(.42)
	check(dummy.impact_length==0. and dummy.J.chest.rotation_degrees.is_equal_approx(dummy.blend.chest),"Hit reaction hands back to locomotion")

func routes():
	bag=ch.shore.cargo
	c=bag.combat
	c.rng.seed=14
	bag.fade=0.
	site=Q.frame(3,-4.,616.65,PI*.5)
	await place_on(st,site.origin)
	stable=p.global_position
	await settle(.7)
	c.invulnerable=9999.
	for j in 4:person(Vector3(0,0,-8.-j),"Range%d"%j)
	check(C.KEYS.size()==9 and C.RACK.size()==17,"Nine keys carry seventeen weapons")
	var mass:int=bag.weight()
	bag.stock.erase(C.HAMMER)
	check(bag.weight()==mass and bag.can_fit(C.HAMMER),"Weapons ride outside the pack limit")
	bag.stock[C.HAMMER]=1

	# every sound a weapon can ask for is in the bank
	var need:=["body_0","ward_2","on_metal_3","on_stone_3","on_soft_2","case_3","tick","crit","down_0","down_4","ward_break","boom_0","boom_1","zap_0","zap_1","sw_light_2","sw_blade_2","sw_heavy_2","cut_2","clang_1","slam_2","charge_1","charge_3","parry","draw_blade","draw_light","draw_heavy","morph_axe","morph_sword","phial","dash","spirit","jets","vent","dry","ratchet","rail_up","spin_down","beam_loop","spin_loop","charge_loop","shell_in","pump_back","pump_home","bolt","cloth"]
	var R=load("res://scripts/arsenal_rig.gd")
	for id in C.ARMS:
		if not C.melee(id) and id!=C.BEAM:
			for j in 3:need.append("%s_%d"%[c.D.SPEC[id].shot,j])
		if not C.melee(id):
			var rig=R.new()
			root.add_child(rig)
			rig.setup(id,1,false)
			for q in rig.events():need.append(q[1])
			rig.free()
	need=need.filter(func(n):return c.voice._sound(n)==null)
	check(need.is_empty(),"Sound bank complete "+str(need))
	for pair in [[c.fx.sprites,"jet"],[c.fx.near,"branches"],[c.fx.smoke,"plume"],[c.fx.decals,"scorch"]]:
		var tex:Texture2D=pair[0].mat.get_shader_parameter(pair[1])
		check(tex!=null and tex.get_width()>0,"Particle map "+pair[1])

	# first person is the default and the choice survives a change of weapon
	await put([Vector3(0,0,-8.)])
	await check_impacts()
	await take(C.PISTOL)
	check(p.first_person>.98 and c.visuals.view.visible,"Firearms open in first person")
	c.visuals.view.bump(Vector3(.1,0.,.2),Vector3(20.,0.,5.))
	await key(KEY_V)
	await settle(.5)
	check(p.first_person<.02 and c.visuals.body.rig.visible,"Shoulder view shows the weapon in hand")
	check(not c.visuals.view.shown and c.visuals.view.push.x==Vector3.ZERO and c.visuals.view.turn.v==Vector3.ZERO,"Leaving first person clears weapon inertia")
	await take(C.REVOLVER)
	check(p.first_person<.02,"Shoulder view is remembered")
	await key(KEY_V)
	await settle(.5)
	await key(KEY_1)
	await settle(.2)
	check(c.weapon==C.PISTOL,"Same key swaps to the other weapon")
	await key(KEY_2)
	await settle(.2)
	await key(KEY_1)
	await settle(.2)
	check(c.weapon==C.PISTOL,"Key remembers the last weapon used on it")

	await take(C.REVOLVER)
	await aim_height(1.22)
	await fire(.05)
	check(c.clip[C.REVOLVER]==5 and hurt(dummy),"Revolver "+str(dummy.health))
	check(c.visuals.view.turn.x.x>0. and dummy.impact_length>0.,"Revolver lifts and flinches the target on the same shot")
	if c.fx.struck.has(dummy):
		var h:Dictionary=c.fx.struck[dummy]
		var light:Vector3=h.mat.get_shader_parameter("point")
		check(light.distance_to(h.bone.to_global(h.offset))<.055,"The impact pulse follows the moving joint")
	await key(KEY_R)
	await settle(1.1)
	check(c.clip[C.REVOLVER]==5 and c.loading>0.,"Rounds are not in before the loader is home")
	await settle(.5)
	check(c.clip[C.REVOLVER]==6 and c.loading>0.,"Count returns when the loader seats")
	await settle(.9)
	check(c.loading<=0.,"Revolver ready")

	await fresh()
	await take(C.LMG)
	await aim_height(1.22)
	await fire(.14)
	check(c.clip[C.LMG]==90,"Barrels must turn before they fire")
	await settle(1.2)
	Input.action_press("aim")
	await settle(.65)
	check(c.state.spin>.98,"Right mouse spins them up")
	await fire(.35)
	Input.action_release("aim")
	check(c.clip[C.LMG]<=86 and hurt(dummy),"Rotary fire "+str(90-c.clip[C.LMG]))
	check(c.pops.filter(func(q):return q.a==dummy and q.id==C.LMG).size()==1,"Rotary hits add up in one readable number")

	await put([Vector3(0,0,-9.),Vector3(1.2,0,-9.4)])
	await take(C.LAUNCHER)
	Input.action_press("aim")
	await settle(.5)
	check(c.arc_path.size()>3,"Lob preview")
	Input.action_release("aim")
	await aim_height(.95)
	await fire(.05)
	var before:=dummy.health
	dummy.health=10.
	c.equip(C.PISTOL)
	await settle(.9)
	check(before==100. and dummy.incapacitated() and hurt(line[1]),"The charge travels, then the blast reaches both")
	check(c.weapon==C.PISTOL and c.feed and c.feed.back()[1]==C.LAUNCHER,"A charge keeps its launcher finisher after a swap")

	await put([Vector3(0,0,-7.),Vector3(0,0,-9.),Vector3(0,0,-11.)])
	await take(C.RAIL)
	await aim_height(1.22)
	Input.action_press("fire")
	await settle(.3)
	check(c.fx.near.held==1 and c.state.charge>0.,"The rail coils gather at the muzzle")
	Input.action_release("fire")
	await settle(.3)
	check(c.clip[C.RAIL]==4 and c.fx.near.held==0,"Early release clears the charge without firing")
	await fire(.75)
	check(c.clip[C.RAIL]==3 and line.slice(0,3).all(func(a):return a.incapacitated()),"One slug through three targets")

	await put([Vector3(0,0,-7.),Vector3(2.2,0,-8.5),Vector3(-2.2,0,-9.),Vector3(.6,0,-12.)])
	await take(C.ARC)
	await aim_height(1.22)
	await fire(.05)
	check(line.all(hurt),"Lightning finds four "+str(line.map(func(a):return roundi(a.health))))

	await put([Vector3(0,0,-7.)])
	await take(C.BEAM)
	await aim_height(1.22)
	dummy.shield=900.
	Input.action_press("fire")
	await settle(.3)
	var early:float=c.stats[1]*(1.+1.5*c.ramp)
	var beam_slot:int=c.fx.beam_line
	var trace_at:int=c.fx.streaks.at
	await settle(1.2)
	check(beam_slot>=0 and c.fx.beam_line==beam_slot,"Sustained beam reuses one ribbon")
	check(c.stats[1]*(1.+1.5*c.ramp)>early*1.4,"The beam bites harder while it holds")
	check(c.fx.streaks.held==2 and c.fx.streaks.at==trace_at,"One beam and filament reuse their slots without displacing tracers")
	check(c.fx.contact_light.visible and c.fx.contact_light.light_energy>0.,"Beam illuminates its contact")
	if DisplayServer.get_name()!="headless" and "emitter_review" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var out:=ProjectSettings.globalize_path("res://../qa/emitters/")
		DirAccess.make_dir_recursive_absolute(out)
		var filename:="helion_fine.jpg" if "emitter_fine" in OS.get_cmdline_user_args() else "helion.jpg"
		check(root.get_texture().get_image().save_jpg(out+filename,.97)==OK,"Beam first person")
	check(c.fx.struck.has(dummy) and c.fx.struck[dummy].shield>0. and c.fx.struck[dummy].flash==0.,"Shield absorbs the beam without a health flash")
	await settle(3.)
	var left:int=c.clip[C.BEAM]
	check(c.vent>0. and c.fx.streaks.held==0,"Overheating cuts the beam")
	check(not c.fx.contact_light.visible,"Beam contact fades after release")
	await settle(.3)
	check(c.clip[C.BEAM]==left,"Nothing fires while it vents")
	Input.action_release("fire")

	await put([Vector3(0,0,-7.)])
	await take(C.BURST)
	Input.action_press("aim")
	await settle(.4)
	await aim_height(1.17)
	await fire(.4)
	Input.action_release("aim")
	check(dummy.incapacitated() or 100.-dummy.health>=c.stats[1]*3.*.9+17.,"Prismatic bonus "+str(dummy.health))

	await fresh()
	await take(C.SHOTGUN)
	c.clip[C.SHOTGUN]=1
	c.state.ammo=1
	await key(KEY_R)
	await settle(.95)
	var loaded:int=c.clip[C.SHOTGUN]
	check(loaded>=3 and loaded<8 and c.loading>0.,"Shell by shell "+str(loaded))
	Input.action_press("fire")
	await settle(.06)
	Input.action_release("fire")
	await settle(.45)
	check(c.loading<=0. and c.clip[C.SHOTGUN]<8,"Trigger interrupts the loading")

	await put([Vector3(0,0,-1.9)])
	await take(C.KATANA)
	check(p.first_person<.02,"Blades use the shoulder view")
	c.blade.gauge=0.
	await fire(.4)
	var shoulder=c.visuals.body
	check(shoulder.samples.size()>1 and shoulder.ribbon.mesh!=null,"A cut leaves an arc through impact")
	await settle(.5)
	check(shoulder.samples.is_empty() and shoulder.ribbon.mesh==null,"The arc fades after recovery")
	check(c.blade.gauge>0.,"Cuts fill the spirit gauge")
	c.blade.gauge=1.
	await fresh()
	await key(KEY_R)
	await settle(2.4)
	check(c.blade.gauge<.7 and dummy.incapacitated(),"Spirit combo")
	await fresh()
	c.invulnerable=0.
	Input.action_press("aim")
	await settle(.06)
	c.harm(30.,dummy.global_position)
	Input.action_release("aim")
	check(c.hp==100. and c.blade.parry>0.,"Last-moment parry")
	c.invulnerable=9999.

	await fresh()
	await take(C.ECLIPSE)
	await fire(.05)
	await settle(.6)
	check(c.blade.phials==1 and not c.blade.axe,"Sword hits load a phial")
	c.blade.phials=3
	await fresh()
	await key(KEY_R)
	await settle(1.3)
	check(c.blade.axe and c.blade.morph>.98 and c.blade.phials<3,"Morph into the axe spends a phial")
	await key(KEY_R)
	await settle(1.1)
	check(not c.blade.axe and c.blade.morph<.02,"And back again")

	await put([Vector3(.9,0,-1.9),Vector3(-1.4,0,-2.6),Vector3(0.,0,-4.4)])
	await take(C.HAMMER)
	Input.action_press("fire")
	await settle(2.3)
	check(c.blade.level==3 and line.slice(0,3).all(func(a):return not hurt(a)),"Three charge rings")
	var landing:int=c.fx.decals.at
	check(c.fx.sprites.held==3,"Three physical coils follow the charged hammer")
	check(p.actor.J.an_l.global_basis.is_conformal() and p.actor.J.an_r.global_basis.is_conformal(),"Hammer stance keeps both ankle frames orthogonal")
	Input.action_release("fire")
	await settle(1.1)
	check(line.slice(0,3).all(hurt),"The slam reaches everyone near it")
	check(c.fx.decals.at==(landing+1)%c.fx.decals.mm.instance_count,"One ground mark per charged slam")
	# The headless dummy renderer returns identity transforms and empty data.
	if RenderingServer.get_rendering_device()!=null:
		var imprint:Color=c.fx.decals.mm.get_instance_custom_data(landing)
		var footprint:Transform3D=c.fx.decals.mm.get_instance_transform(landing)
		check(roundi(imprint.b)==c.fx.SPALL,"Paving chips under the hammer even on the park deck")
		check(footprint.basis.x.length()<1. and footprint.basis.z.dot(p.up_direction)>.95,"A charged slam leaves a local mark aligned with the floor")
	check(c.fx.sprites.held==0,"Maul coils and jets clear after the slam")

	await put([Vector3(0,0,-9.)])
	await take(C.GLAIVE)
	await fire(.24)
	var pace:=0.
	for sample in shoulder.samples:
		pace=maxf(pace,sample.release.length())
	check(pace>1. and pace<=5.11 and shoulder.ribbon.mesh!=null,"Glaive carries bounded tip momentum")
	await settle(.54)
	check(shoulder.samples.is_empty() and shoulder.ribbon.mesh==null and not hurt(dummy),"A sweep clears without launching a projectile")
	await aim_height(1.22)
	await key(KEY_R)
	await settle(1.2)
	check(hurt(dummy),"Thrown crescent "+str(dummy.health))

	await fresh()
	await take(C.KNIFE)
	var from:Vector3=p.global_position
	await key(KEY_R)
	await settle(.6)
	check(p.global_position.distance_to(from)>1.2,"Dash "+str(snappedf(p.global_position.distance_to(from),.01)))

	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_MIDDLE
	e.pressed=true
	root.push_input(e,true)
	await process_frame
	check(c.ring.open,"Weapon wheel")
	var m:=InputEventMouseMotion.new()
	m.relative=Vector2(0,-90)
	var yaw:float=p.yaw
	c.handle(m)
	await settle(.1)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)
	await settle(.2)
	check(c.weapon==C.RACK[0] and absf(p.yaw-yaw)<.01,"Pick from the wheel without turning")
	await key(KEY_H)
	check(c.weapon<0,"Holster")
