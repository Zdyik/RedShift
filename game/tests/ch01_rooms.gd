extends "res://tests/ch01_ops.gd"
## Walk from the existing deck, use actual interact prompts and leave through the same door.
var wing
var ids:=["garden","workshop","reef","clinic","power","survey"]

func capture(n:Node3D,id:String,where:Vector3,target:Vector3):
	if not render:return
	var cam:Camera3D=ch.ext_cam
	cam.attributes=null
	cam.global_position=n.to_global(where)
	cam.look_at(n.to_global(target),st.global_basis.y)
	cam.fov=63.
	cam.near=.1
	cam.current=true
	game.hud.visible=false
	for k in 11:await RenderingServer.frame_post_draw
	await shot(id)
	p.cam.current=true
	game.hud.visible=true

func walk(n:Node3D,to:float,button:String):
	var j:=0
	Input.action_press(button)
	while j<240:
		j+=1
		await process_frame
		var local:=n.to_local(p.global_position)
		if (local.z<to if button=="f" else local.z>to):break
	Input.action_release(button)
	await create_timer(.32).timeout
	var end:=n.to_local(p.global_position)
	check(j<240 and absf(end.y)<.47,n.name+" walk "+button+"  "+str(end))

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
	wing=st.interiors.wing
	if not wing:quit(1);return
	var before:int=ch.shore.credits
	var menu:Dictionary=wing.directory()
	check(menu.choice.size()==6,"directory")
	await walk_fixture(Vector3(-30,-155,199.78),0.)
	check(game.hud.prompt_txt.contains("Deck chart"),"chart interaction")
	await key(KEY_F)
	await create_timer(.34).timeout
	check(game.hud.marker!=null and game.hud.marker.label.contains("CANOPY"),"find a room from Dock Control")
	game.hud.marker=null
	for i in 6:
		var n:Node3D=wing.rooms[i]
		var deck:Vector3=wing.AT[i]
		var k:int=i if i<5 else 7
		var pad:Vector3=wing.actions[k].spot
		await walk_fixture(deck+Vector3(0,0,8.42),0.)
		menu.then[i][0].call.call()
		check(game.hud.marker.pos.distance_to(n.global_position)<3.,"waypoint "+n.name)
		game.hud.marker=null
		if i==0:await capture(n,"hall",Vector3(20,4.81,23),Vector3(0,3.28,0))
		if i==4:await capture(n,"gallery",Vector3(20,4.56,16),Vector3(-2,3.84,0))
		await walk(n,pad.z+1.8,"f")
		check(wing.room_id==i,"threshold "+n.name)
		check(game.hud.prompt_txt!="","prompt "+game.hud.prompt_txt)
		if i==0 or i==5:await shot(ids[i]+"_walk")
		await key(KEY_F)
		await create_timer(.4).timeout
		match i:
			0:
				check(wing.watering>0.,"irrigation")
				await create_timer(2.3).timeout
				await capture(n,ids[i],Vector3(2.78,3.27,-2.91),Vector3(-.89,3.27,-9.55))
				await key(KEY_F)
				check(wing.sample and ch.shore.jobs.has("culture"),"harvest")
			1:
				check(wing.paint==1 and wing.model.get_node("DuctedLift").mesh==ops.shuttle.get_node("DuctedLift").mesh,"paint on both hulls")
			2:
				check(wing.feeding>0. and wing.flakes.visible,"feeding")
				await create_timer(1.14).timeout
			3:
				check(wing.scanning>0.,"diagnostic in progress")
			4:
				check(wing.grid[1]==1,"cycle centre bus B")
				for j in [0,2]:
					await walk_fixture(deck+Vector3((j-1)*4,0,-4.62),0.)
					for num in wing.WANTED[j]:await key(KEY_F)
				check(wing.linked,"grid calibrated")
				await key(KEY_F)
				check(ch.shore.credits==before+300,"no repeat credits")
				await walk_fixture(deck+Vector3(0,0,-4.38),0.)
			5:
				check(wing.world==1 and wing.planets[1].visible,"Cinder")
				await key(KEY_F)
				check(wing.world==2 and wing.planets[2].visible,"Vesper")
		if i!=0:await capture(n,ids[i],Vector3(-2.82,3.18,-2.51),Vector3(.64,3.69 if i==5 else 3.12,-10.52))
		if i==3:
			await create_timer(3.55).timeout
			check(wing.analysed and ch.shore.credits==before+140,"sample analysed")
		if i==5:
			await key(KEY_F)
			check(wing.world==0 and wing.planets[0].visible,"Nereid")
		await walk(n,6.1,"b")
		check(wing.room_id==-1,"exit "+n.name)
	print("ROOMS OK" if not errors else "ROOMS FAIL")
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)
