extends "res://tests/ch01_ops.gd"
const Y:=Vector3.UP
const G=preload("res://scripts/relay_garden.gd")
var crew
var shift
var shore
var hud
var start:int
var person:=""

func shot(id:String):
	if not render:return
	for j in 4:await RenderingServer.frame_post_draw
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/crew/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_jpg(dir+id+".jpg",.96)

func _speak(id:String,offset:=Vector3(0,0,1.98))->bool:
	person=id
	var a:Actor=shore.npcs[id].a
	var here:Vector3=st.to_local(a.global_position)
	if id=="jogger":
		here=G.spot(13,428.45).origin
		shore.npcs[id].wait=2.
		a.global_position=st.to_global(here)
	var yaw:=rad_to_deg(atan2(offset.x,offset.z))
	await walk_fixture(here+offset,yaw)
	var ok:bool=game.cur_interact==shore.npcs[id].it and p.control and p.is_on_floor()
	check(ok,"reach "+id+"  "+str(st.to_local(a.global_position)))
	if not ok:return false
	await key(KEY_F)
	await create_timer(.65).timeout
	ok=crew.current==id and ch.busy and not p.control and hud.sub_txt!="" and not hud.sub_spk.begins_with("spk_")
	check(ok,"address "+id+"   "+hud.sub_spk+"   "+hud.sub_txt)
	if not ok:return false
	await shot(id)
	await key(KEY_F)
	check(hud.choices.size()>=2,"has choices "+id+"   "+str(hud.choices))
	await shot(id+"_choice")
	return hud.choices.size()>=2

func choose(index:=0):
	if hud.choices.size()<=index:
		check(false,"invalid choice index")
		return
	await key(KEY_1+index)
	for i in 10:
		if not hud.dialogue_active() or not hud.choices.is_empty():break
		await create_timer(.48).timeout
		await key(KEY_F)
	await create_timer(.37).timeout

func restored():
	check(p.control and not ch.busy and p.cam.current and not game.ui_mouse and hud.partner=="" and not hud.dialogue_active() and shift.duty=="" and hud.mode=="tp","free movement restored")

func service(id:String,offset:Vector3)->bool:
	if not await _speak(id,offset):return false
	await choose()
	var ok:bool=shift.duty==id and ch.busy and p.control==(id=="jogger")
	check(ok,"begin "+id)
	if ok:await shot(id+"_duty")
	return ok

func leave(id:String):
	check(shift.completed and crew.wins.has(id),"completed "+id)
	await shot(id+"_win")
	await key(KEY_F)
	await create_timer(.64).timeout
	restored()

func moves(path:String):
	for letter in path:
		await key({"u":KEY_W,"d":KEY_S,"l":KEY_A,"r":KEY_D,"f":KEY_F}[letter])

func cargo():
	if not await service("rook",Vector3(0,0,1.85)):return
	await key(KEY_ESCAPE)
	restored()
	check(not crew.wins.has("rook") and not game.paused,"cancel safely")
	await create_timer(.56).timeout
	if not await service("rook",Vector3(0,0,1.88)):return
	await moves("furfr")
	check(shift.hook==Vector2i(1,1) and shift.carrying,"bulkhead blocks loaded hook")
	await moves("drruurrfdddfdllflllfrrrrrruuf")
	await leave("rook")

func radio():
	if not await service("sena",Vector3(0,0,-1.78)):return
	await key(KEY_F)
	check(shift.stage==0,"no lock on wrong wave")
	await moves("rruufrrruuuuflllldddddf")
	await leave("sena")

func pear():
	if not await _speak("rook",Vector3(0,0,1.9)):return
	await choose(1)
	check(shore.explore.target.get("person","")=="grp2_0","Rook marks Eli")
	var eli:Actor=shore.npcs.grp2_0.a
	var side:=Vector3(.88,.094,1.84)
	var where:Vector3=st.to_local(eli.global_position)+side
	crew.next_bark=0.
	hud.hint_t=0.
	await walk_fixture(where,25.)
	check(crew.nearby=="grp2_0" and eli.speaking and p.control,"overhear Eli without locking controls")
	await create_timer(3.54).timeout
	check(crew.nearby=="grp2_1" and shore.npcs.grp2_1.a.speaking,"Vik answers")
	if not await _speak("grp2_0",side):return
	check(crew.nearby=="" and hud.choices.front().contains("pear"),"conversation takes priority")
	await choose()
	restored()
	check(crew.pear_given and eli.J.wr_l.has_node("Winter pear") and shore.explore.target.is_empty(),"pear changes hands")
	check(crew.Story.conversation(crew,"rook").front().k.contains("seeds"),"crew remember the gift")
	crew.next_bark=0.
	await create_timer(.52).timeout
	check(crew.nearby=="grp2_0" and hud.hint.contains("orchard"),"changed street conversation")
	await shot("orchard")

func mentor():
	var kid:Dictionary=shore.npcs.kid
	kid.a.global_position=kid.route[0]
	kid.wait=2.
	if not await _speak("kid"):return
	await choose(1)
	restored()
	check(shore.flags.get("perry_wings",false),"Perry remembers the pilot suggestion")
	check(crew.Story.conversation(crew,"orla").front().k.contains("Perry"),"Orla reacts on another deck")
	if not await _speak("kid"):return
	check(hud.choices[0].contains("instructor"),"Perry has a follow-up question")
	await choose()
	restored()

func tea():
	if not await service("teahand",Vector3(1.14,-.15,-3.04)):return
	await key(KEY_F)
	check(shift.steep<0. and shift.stage==0,"wrong tea")
	await key(KEY_2)
	await key(KEY_F)
	await key(KEY_F)
	check(shift.steep<0. and shift.stage==0,"lifted early")
	for j in 3:
		await key([KEY_2,KEY_1,KEY_3][j])
		await key(KEY_F)
		for i in 220:
			if shift.steep<0. or shift.steep>=shift.TEMPS[j]-.044:break
			await process_frame
		if j==0 and render:
			await shot("pour")
			for i in 55:
				if shift.steep<0.:break
				await process_frame
			await key(KEY_F)
			await create_timer(2.37).timeout
		await key(KEY_F)
		check(shift.stage==j+1,"serve order "+str(j))
	await leave("teahand")

func race():
	if not await service("jogger",Vector3(0,0,2.14)):return
	await key(KEY_Q)
	restored()
	await create_timer(.64).timeout
	if not await service("jogger",Vector3(0,0,2.14)):return
	await create_timer(2.73).timeout
	Input.action_press("f")
	Input.action_press("sprint")
	for j in 680:
		await process_frame
		if j==105:await shot("dash")
		if shift.turned or not crew.racing():break
	Input.action_release("f")
	check(shift.turned,"turnaround gate  "+str(st.to_local(p.global_position)))
	Input.action_press("b")
	for j in 680:
		await process_frame
		if not crew.racing():break
	Input.action_release("b")
	Input.action_release("sprint")
	check(crew.wins.has("jogger"),"beat Rhea in %.2f s"%shift.start_time)
	restored()

func letter():
	var offsets:=[Vector3(0,0,2.),Vector3(0,0,2.),Vector3(0,0,2.),Vector3(0,0,1.84)]
	for i in 4:
		var id:String=crew.Story.LETTER[i]
		if not await _speak(id,offsets[i]):return
		await choose(1 if i==3 and game.targs.has("private") else 0)
		check(crew.mail==i+1,"letter stage "+str(i+1))
		if i<3:check(shore.explore.target.get("person","")==crew.Story.LETTER[i+1],"next person marked")
		restored()
	var public_:bool=not game.targs.has("private")
	check(crew.keepsake.visible==public_ and crew.letter.visible!=public_ and shore.jobs.red_letter.done,"letter outcome")
	var before:int=shore.credits
	crew.deliver("ada",not public_)
	check(shore.credits==before and crew.shared==public_,"letter cannot pay twice")
	if await _speak("nell"):
		check(hud.choices.size()==2 and not hud.choices[0].contains("sealed"),"postmaster remembers outcome")
		await choose()
	restored()

func directory():
	await walk_fixture(Vector3(1,-155,199),180.)
	await key(KEY_N)
	if not game.directory:check(false,"directory");return
	await key(KEY_TAB)
	for i in 4:
		await key(KEY_1+i)
		check(game.directory.people and game.directory._entries().size()==crew.ROSTER[i].size(),"people list "+str(i))
		var field:=Rect2(64,225,1056,536)
		var entries:Array=game.directory._entries()
		var marks:Array=game.directory._markers(entries,Vector2(592,490),field)
		var clear:=true
		for j in marks.size():
			var point:Vector2=marks[j]
			if not field.grow(-18.).has_point(point):clear=false
			for k in j:
				if absf(point.x-marks[k].x)<36. and absf(point.y-marks[k].y)<36.:clear=false
		check(clear,"separate map hit areas "+str(i))
		await shot("people"+str(i))
	await key(KEY_1)
	await key(KEY_ENTER)
	check(shore.explore.target.get("person","")=="rook" and hud.marker.label.contains("Lift"),"cross-deck tracking")
	await key(KEY_N)
	check(game.directory.people,"reopen on selected person")
	await key(KEY_DELETE)
	restored()

# Look for a walkable spot where the real interaction selector can pick
# this NPC. Test the player capsule as well as line of sight.
func accessible(id:String,other:="")->bool:
	var n:Dictionary=shore.npcs[id]
	var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
	var shape:=CapsuleShape3D.new()
	shape.radius=.336
	shape.height=1.73
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.collision_mask=1
	q.exclude=[p.get_rid()]
	for r in [1.65,2.23,1.04]:
		for j in 16:
			var aim:Vector3=n.it.pos
			var pt:Vector3=aim+Basis(Y,j*TAU/16.)*Vector3.BACK*r
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(pt-Y*.33,pt-Y*2.34,1,[p.get_rid()]))
			if hit.is_empty() or hit.normal.y<.9 or absf(hit.position.y-n.a.global_position.y)>.55:continue
			var feet:Vector3=hit.position+Y*.02
			q.transform=Transform3D(Basis.IDENTITY,feet+Y*.91)
			if not space.intersect_shape(q,1).is_empty():continue
			p.global_position=feet
			p.cam.global_position=feet+Y*1.56
			p.cam.look_at(aim,Y)
			game._interact(0.)
			if game.cur_interact!=n.it:continue
			if other!="" and (not crew.can_reach(other,feet) or feet.distance_to(shore.npcs[other].a.global_position)>7.):continue
			return true
	return false

func survey():
	await physics_frame
	for id in shore.npcs:
		var ok:=accessible(id)
		check(ok,"reachable "+id+"  "+str(st.to_local(shore.npcs[id].a.global_position)))
	var medic:Dictionary=shore.npcs.nima
	medic.a.global_position=medic.route[1]
	medic.it.pos=medic.a.global_position+Y*1.2
	medic.a.state="idle"
	for id in crew.Story.NEIGHBOURS:
		var other:String=crew.Story.NEIGHBOURS[id][0]
		crew._quiet()
		crew.next_bark=0.
		crew.next_check=0.
		hud.hint_t=0.
		var near:=accessible(id,other)
		crew._overhear(p)
		check(near and crew.nearby==id and crew.listener==other,"ambient pair "+id+" / "+other)
		hud.hint_t=0.
		crew._overhear(p)
		check(crew.nearby==other,"reply "+other)
	var titles:={}
	for id in crew.Story.PEOPLE:
		var seq:Array=crew.Story.conversation(crew,id)
		var returning:Array=crew.Story.conversation(crew,id)
		var choices:Dictionary=seq.back()
		var label:String=seq.front().who
		var unique:bool=not titles.has(label) and seq.front().k!=returning.front().k
		if id in crew.Story.LETTER:unique=not titles.has(label)
		check(unique and choices.choice.size()>=2 and choices.choice.size()==choices.then.size(),"responses "+id)
		titles[label]=true
	# Follow the selected prompt into each actual callback, including the
	# original vendors. Take the last response to leave without starting work.
	crew._quiet()
	crew.visits.clear()
	var speakers:={}
	for id in shore.npcs:
		for words in shore.npcs[id].bark:
			check(game.sfx.line_stream(id,words)!=null,"street voice "+id+" / "+words)
		if not accessible(id):
			check(false,"no talk pose for "+id)
			continue
		shore.talk_cd=0.
		game.cur_interact.cb.call()
		var label:String=hud.partner
		if game.targs.has("manual_dialog"):
			var voice_id:String={"gido":"vendor","asan":"ctrl"}.get(id,id)
			check(game.sfx.voice.playing and game.sfx.speaker==voice_id,"voiced "+id+" / "+game.sfx.speaker)
		var entered:bool=crew.current==id and ch.busy and not p.control and not label.is_empty() and label==hud.sub_spk and not speakers.has(label)
		speakers[label]=true
		for i in 16:
			if not hud.dialogue_active():break
			if not hud.choices.is_empty():hud._pick(hud.choices.size()-1)
			else:hud._next()
		crew._attend(.033,p)
		check(entered and p.control and not ch.busy and not game.ui_mouse and crew.current=="" and shift.duty=="","talk and leave "+id+"  "+label)
	check(speakers.size()==shore.npcs.size(),"distinct partners "+str(speakers.size()))
	print("SURVEY ",shore.npcs.size()," actors / ",titles.size()," new conversations")

func run():
	seed(777)
	render=DisplayServer.get_name()!="headless"
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(2.5).timeout
	p=ch.pl
	hud=game.hud
	shore=ch.shore
	crew=shore.residents
	shift=crew.shift
	for i in 12:
		if not hud.dialogue_active():break
		await create_timer(.52).timeout
		await key(KEY_F)
	start=shore.credits
	var count:=0
	for id in shore.npcs:
		if shore.npcs[id].it:count+=1
	check(count==shore.npcs.size(),"individual NPCs with prompts  %d / %d"%[count,shore.npcs.size()])
	if game.targs.has("survey"):
		await survey()
		await finish()
		return
	await directory()
	await mentor()
	await letter()
	if not game.targs.has("private"):
		await cargo()
		await pear()
		await radio()
		if not render:
			var bank:int=shore.credits
			await radio()
			check(shore.credits==bank,"replaying a completed shift grants no extra credits")
		await tea()
		check(crew.Story.conversation(crew,"teaguest0").front().k.contains("green"),"Sol remembers the order")
		await race()
		check(crew.wins.size()==4 and shore.credits==start+650,"four activities plus letter / credits "+str(shore.credits-start))
	await finish()

func finish():
	print("CREW OK" if not errors else "CREW FAIL")
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)
