extends SceneTree
## Real interaction at customs, continuous travel in both directions and matched views.
var game
var ch
var st
var p
var lift
var errors:=0
var render:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if not ok:
		errors+=1
		printerr("FAULT ",what)

func capture(id:String):
	if not render: return
	await RenderingServer.frame_post_draw
	var folder:=ProjectSettings.globalize_path("res://../qa/evidence/lift/")
	DirAccess.make_dir_recursive_absolute(folder)
	var img:=root.get_texture().get_image()
	check(img.save_jpg(folder+id+".jpg",.96)==OK,id)
	print("TAKE ",id)

func views():
	var cam:Camera3D=ch.ext_cam
	cam.attributes=null
	cam.near=.09
	game.hud.visible=false
	cam.current=true
	for a in [
		["hall",Vector3(-40,-120,609),Vector3(36,-175,355),58],
		["pad",Vector3(6,-180,353),Vector3(88,-193,406),48],
		["control",Vector3(44,-187,318),Vector3(0,-173,213),54],
		["arrivals",Vector3(-10,-203.2,256),Vector3(1,-198,215),62],
		["customs",Vector3(4,-203.25,187),Vector3(-2,-200,152),68],
		["scanner",Vector3(3,-203.35,209),Vector3(-1,-202,195),66],
		["plaza",Vector3(-14,-201,170),Vector3(2,-199,153),62],
		["lobby",Vector3(-4,-203.22,136),Vector3(0,-202,119),62],
		["bridge",Vector3(0,5.75,-33.35),Vector3(0,5.45,-25),65],
		["corridor",Vector3(-.46,5.65,-23.92),Vector3(.25,5.56,-15),69],
		["hold",Vector3(-1.5,1.68,23),Vector3(0,1.98,7),66],
		["stairs",Vector3(-2.87,1.6,23.9),Vector3(2.41,2.53,17.8),67],
		["engine",Vector3(-.3,1.58,15.19),Vector3(2.31,1.86,6),67],
		["ramp",Vector3(.7,1.71,20),Vector3(0,1.53,32),70]]:
		var ship:bool=a[0] in ["bridge","corridor","hold","ramp","stairs","engine"]
		var frame:Node3D=ch.vessel if ship else st
		cam.fov=a[3]
		cam.global_position=frame.to_global(a[1])
		cam.look_at(frame.to_global(a[2]),frame.global_basis.y)
		for i in 16: await RenderingServer.frame_post_draw
		await capture(a[0])
	game.hud.visible=true
	p.cam.current=true

func run():
	seed(77601)
	render=DisplayServer.get_name()!="headless"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(2.).timeout
	p=ch.pl
	lift=ch.shore.lift
	if render and not game.targs.has("ride"): await views()
	# Start at the console. No more placement or scene changes for the entire tour.
	p.global_position=st.to_global(lift.call_point("conc")+Vector3(0,.04,1.36))
	p.face(rad_to_deg(st.global_basis.get_euler().y))
	p.pitch=-5.
	await create_timer(.52).timeout
	await capture("board")
	print("PROMPT ",game.hud.prompt_txt)
	var mask:int=p.collision_mask
	var layers:int=p.cam.cull_mask
	var prev:String="conc"
	for id in ["gal","trade","home","conc"]:
		if prev=="conc":
			var key:=InputEventKey.new()
			key.keycode=KEY_F
			key.physical_keycode=KEY_F
			key.pressed=true
			Input.parse_input_event(key)
			await process_frame
			key=key.duplicate()
			key.pressed=false
			Input.parse_input_event(key)
			await process_frame
			await process_frame
		else: lift.start(prev,id)
		var last:Vector3=p.global_position
		var jump:=0.
		var took:=false
		var heading:=0.
		var turned:=false
		var window:=false
		var count:=0
		var ok:=true
		var power:float=lift.cabin_light.light_energy
		var largest_change:=0.
		var sun_peak:=0.
		while lift.phase!="idle" and count<2200:
			await process_frame
			count+=1
			jump=maxf(jump,last.distance_to(p.global_position))
			last=p.global_position
			ok=ok and p.cam.current and game.hud.fade<.02 and game.hud.fade_target==0.
			if lift.phase=="run":
				largest_change=maxf(largest_change,absf(lift.cabin_light.light_energy-power))
				power=lift.cabin_light.light_energy
				sun_peak=maxf(sun_peak,ch.sun_light.light_energy)
				ok=ok and not p.control and p.global_position.distance_to(lift.car.global_position)<.01
				if took and absf(angle_difference(heading,deg_to_rad(p.yaw)))>.6: turned=true
			if lift.phase=="run" and lift.travelled>.32 and not took:
				took=true
				await capture("ride_"+id)
				heading=deg_to_rad(p.yaw)
				var mouse:=InputEventMouseMotion.new()
				mouse.relative=Vector2(-533./maxf(.001,game.sens),0.)
				Input.parse_input_event(mouse)
			if lift.phase=="run" and lift.travelled>.6 and not window and id=="conc":
				window=true
				await capture("window")
		check(count>60 and count<2200 and ok and jump<3.15,"ride "+id)
		print("CABIN ",id," max lamp step ",largest_change," exterior sun ",sun_peak)
		check(largest_change<.086 and sun_peak<.01,"stable cabin lighting "+id)
		check(turned,"mouse look "+id)
		check(p.control and not p.passenger and p.cam.cull_mask==layers and p.collision_mask==mask and not ch.busy,"restore "+id)
		await create_timer(.35).timeout
		var pos:Vector3=st.to_local(p.global_position)
		print("STOP ",id," ",pos," frames ",count," step ",jump," visible ",ok," control ",p.control)
		check(pos.distance_to(lift.stops[lift.IDS.find(id)]+Vector3.BACK*3.48)<.45,"arrival "+id)
		await capture("exit_"+id)
		prev=id
	print("EXPRESS OK" if errors==0 else "EXPRESS FAIL")
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for i in 20: await process_frame
	quit(0 if errors==0 else 1)
