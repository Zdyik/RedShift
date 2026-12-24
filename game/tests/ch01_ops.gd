extends SceneTree
## Exercise public interaction, pilot controls, guide beacons, touchdown and remote links.
var game
var ch
var st
var p
var ops
var errors:=0
var render:=false

func _initialize(): run.call_deferred()

func check(ok:bool,txt:String):
	print("OK " if ok else "FAIL ",txt)
	if not ok: errors+=1

func shot(id:String):
	if not render:return
	await RenderingServer.frame_post_draw
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/decks/" if game.targs.has("decks") else "res://../qa/evidence/ops/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_jpg(dir+id+".jpg",.95)

func key(code:Key):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	Input.parse_input_event(e)
	await process_frame
	e=e.duplicate()
	e.pressed=false
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func walk_fixture(at:Vector3,yaw:float):
	p.global_position=st.to_global(at+Vector3.UP*.07)
	p.face(rad_to_deg(st.global_basis.get_euler().y)+yaw)
	p.pitch=-6.
	await create_timer(.55).timeout
	print("PROMPT  ",game.hud.prompt_txt,"  at ",st.to_local(p.global_position))

func wait_for(id:String):
	var n:=0
	while ops.phase!=id and n<780:
		await process_frame
		if ops.phase=="idle" and id!="idle":break
		n+=1
	check(ops.phase==id,id+" reached from current phase "+ops.phase)

func stick(a:String,amount:float):
	if amount<.01:Input.action_release(a)
	else:Input.action_press(a,minf(1.,amount))

func fly_to(at:Vector3):
	for j in 440:
		if ops.phase!="manual":break
		var d:Vector3=Basis(Vector3.UP,-ops.heading)*(at-ops.ship.position)
		if d.length()<6.:break
		stick("r",d.x/18.)
		stick("l",-d.x/18.)
		stick("f",-d.z/18.)
		stick("b",d.z/18.)
		stick("jump",d.y/9.)
		stick("down",-d.y/9.)
		await process_frame
	for a in ["r","l","f","b","jump","down"]: Input.action_release(a)
	if ops.ship:check(ops.ship.position.distance_to(at)<9.,"steer to "+str(at))

func restored():
	check(p.control and p.cam.current and p.is_physics_processing() and p.actor.visible and p.is_on_floor() and not ch.busy and game.hud.mode=="tp","walk restored")
	check(not st.service.flight_reserved and not ops.display.visible,"cranes and UI restored")

func run():
	seed(77601)
	render=DisplayServer.get_name()!="headless"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(2.5).timeout
	p=ch.pl
	ops=ch.shore.ops
	var money:int=ch.shore.credits
	await walk_fixture(Vector3(87.8,-204.69,448.),134.)
	var saved_step:int=ch.step # Leaving the Kestrel advances the disembark objective.
	await shot("ramp")
	await walk_fixture(ops.PADS[0]+Vector3(2.7,0,-1.69),103.)
	await shot("board")
	await key(KEY_F)
	await create_timer(2.65).timeout
	await shot("lift")
	await wait_for("manual")
	if ops.phase!="manual":quit(1);return
	check(ops.remote==0 and not p.control and ops.camera.current and st.service.clearance==1.,"board shuttle via F")
	await shot("pilot")
	await key(KEY_V)
	await create_timer(.34).timeout
	check(ops.fp,"switch camera")
	await shot("windshield")
	await key(KEY_V)
	for point in ops.CHECKS:await fly_to(point)
	check(ops.scans==3,"beacons")
	await shot("calibrated")
	await fly_to(Vector3(-32,-147,410))
	await key(KEY_F)
	await create_timer(3.2).timeout
	await shot("landing")
	await wait_for("idle")
	await create_timer(.48).timeout
	restored()
	check(ops.berth==3 and st.to_local(p.global_position).distance_to(ops.PADS[3])<4.,"shuttle takes passenger to pad 02")
	check(ch.shore.credits==money+180,"test reward paid")
	await shot("exit")
	await key(KEY_F)
	await wait_for("manual")
	if ops.phase!="manual":quit(1);return
	Input.action_press("fine_thrust")
	Input.action_press("f")
	await create_timer(.8).timeout
	check(ops.velocity.length()>6. and ops.velocity.length()<=10.1,"precision speed")
	Input.action_release("fine_thrust")
	Input.action_press("aim")
	await create_timer(.47).timeout
	check(ops.velocity.length()<.5,"active brake overrides throttle")
	Input.action_release("aim")
	Input.action_release("f")
	var nose:float=ops.heading
	Input.action_press("fire")
	var pan:=InputEventMouseMotion.new()
	pan.relative=root.get_final_transform().basis_xform(Vector2(194./game.sens,0.))
	Input.parse_input_event(pan)
	await create_timer(.35).timeout
	check(absf(ops.glance.x)>.2 and absf(angle_difference(nose,ops.heading))<.01,"independent look")
	Input.action_release("fire")
	Input.action_press("f")
	await create_timer(.42).timeout
	Input.action_release("f")
	await key(KEY_F)
	check(ops.phase!="manual","begin approach")
	await key(KEY_F)
	check(ops.phase=="manual" and ops.velocity.length()>3.,"abort approach with residual speed")
	Input.action_press("sprint")
	Input.action_press("l")
	Input.action_press("jump")
	Input.action_press("f")
	await create_timer(4.93).timeout
	for a in ["sprint","l","jump","f"]: Input.action_release(a)
	check(ops.ship.position.x>=-105.01 and ops.ship.position.y<=-113.99 and ops.limit!="","flight limits")
	var turn:=InputEventMouseMotion.new()
	# Headless windows use a smaller physical surface than the logical viewport.
	turn.relative=root.get_final_transform().basis_xform(Vector2(324./maxf(.01,game.sens),40.))
	Input.parse_input_event(turn)
	await create_timer(.66).timeout
	print("HEADING ",ops.heading," target ",ops.aim," sens ",game.sens)
	check(absf(ops.heading)>.24,"mouse steering")
	await key(KEY_C)
	check(ops.selected==0,"select a landing pad")
	await key(KEY_R)
	await wait_for("idle")
	await create_timer(.46).timeout
	restored()
	check(ops.berth==3 and ch.shore.credits==money+180,"return to launch, no repeat reward")
	for id in [1,2,5]:
		var k:Node3D=ops.consoles[0 if id==1 else id]
		await walk_fixture(k.position+k.basis.z*2.,180. if id==1 else 90.)
		var loc:Vector3=p.global_position
		var vessel:Node3D=st.couriers[id]
		var dock:=vessel.transform
		await shot("console%d"%id)
		await key(KEY_F)
		await wait_for("manual")
		check(ops.remote==id and ops.ship==vessel,"link courier %d"%id)
		if ops.phase!="manual":quit(1);return
		await shot("courier%d"%id)
		Input.action_press("f")
		Input.action_press("item2")
		await create_timer(1.04).timeout
		Input.action_release("f")
		Input.action_release("item2")
		check(vessel.position.distance_to(dock.origin)>50. and ops.velocity.length()>10.,"real hull moves")
		if id==1:
			await shot("bank")
			await key(KEY_V)
			await create_timer(.36).timeout
			await shot("cab")
		await key(KEY_F)
		await wait_for("idle")
		await create_timer(.46).timeout
		restored()
		check(vessel.transform.is_equal_approx(dock) and loc.distance_to(p.global_position)<.1,"remote landing")
		for m in vessel.find_children("*","Node3D",true,false):
			if m.is_in_group("engine_glow") and m.visible:check(false,"engine remained on")
	var truck:Node3D=st.tugs[2]
	await walk_fixture(truck.position+truck.basis*Vector3(2.6,0,-.74),rad_to_deg(truck.rotation.y)+90.)
	await key(KEY_F)
	check(ops.lights[2].visible,"tug lamp on")
	await shot("lights")
	await key(KEY_F)
	check(not ops.lights[2].visible,"tug lamp off")
	await walk_fixture(ops.PADS[0]+Vector3(-3.71,0,1.24),90.)
	await key(KEY_F)
	check(ops.phase=="recall" and p.control and p.cam.current,"summon without taking walking controls")
	p.global_position=st.to_global(ops.PADS[0]+Vector3.UP*.08)
	await create_timer(9.).timeout
	check(ops.waiting and ops.shuttle.position.y> -170.,"hold until the landing area is clear")
	p.global_position=st.to_global(ops.PADS[0]+Vector3(5.6,.08,-1.4))
	await create_timer(1.15).timeout
	await shot("recall")
	await wait_for("idle")
	check(ops.berth==0 and ops.board.on and not ops.calls[0].on,"recalled shuttle parked")
	await shot("parked")
	await walk_fixture(Vector3(0,-205,163.82),0.)
	await key(KEY_F)
	check(st.interiors.holo.get_meta("spin",1.)==0.,"projection pause")
	await key(KEY_F)
	check(st.interiors.holo.get_meta("spin",0.)>0.,"projection restart")
	check(ch.step==saved_step and not ch.busy,"story intact %d -> %d"%[saved_step,ch.step])
	print("OPS OK" if not errors else "OPS FAIL")
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for i in 20:await process_frame
	quit(1 if errors else 0)
