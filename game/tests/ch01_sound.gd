extends SceneTree
## Run with --headless --script res://tests/ch01_sound.gd -- test=sound ch=0 manual_dialog=1
## The optional capture uses the game mixer, without changing device or system levels.
const Story = preload("res://scripts/relay_stories.gd")
const Outbound = preload("res://scripts/chapters/ch01_outbound.gd")
var failures := 0
var game
var mixer:Sfx
var hud:Hud

func check(ok:bool, msg:String):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize():
	run.call_deferred()

func heard(bus:StringName,seconds:=.35)->bool:
	var idx:=AudioServer.get_bus_index(bus)
	var peak:=-200.
	var until:=Time.get_ticks_msec()+int(seconds*1000.)
	while Time.get_ticks_msec()<until:
		await process_frame
		peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(idx,0))
	print(bus," peak ",peak)
	return peak > -62.

func run():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	mixer=game.sfx
	hud=game.hud
	var total:=0
	for actor in Sfx.Dialogue.LINES:
		for words in Sfx.Dialogue.LINES[actor]:
			var s:=mixer.line_stream(actor,words)
			check(s and s.get_length()>.2,actor+" / "+words)
			total+=1
	print("Voice bank ",Sfx.Dialogue.LINES.size()," speakers, ",total," takes")
	for id in Story.PEOPLE:
		var d:Array=Story.PEOPLE[id]
		for i in [2,4,5]:check(mixer.line_stream(id,d[i])!=null,id+" "+d[i])
	for row in Outbound.LINES:
		var line:=mixer.line_stream(row[2],row[3])
		check(line and line.get_length()<=row[1]-row[0]+.07,"outbound timing "+row[3])
	for file in ResourceLoader.list_directory("res://audio/mix"):
		if file.ends_with(".ogg"):
			var clip:=mixer.stream(file.get_basename())
			check(clip and clip.get_length()>.045,file)
	print("Mix bank ",mixer.streams.size())
	check(mixer.streams.size()>=71,"score, ambience and effects")
	game._settings_menu(game.show_title)
	game.menu_root._set_tab(2)
	check(game.menu_root.items.size()==5,"master and stems")
	game.show_title()
	await create_timer(1.9).timeout
	check(await heard(Sfx.MUSIC),"title score")
	mixer.scene("bay","docks","hub")
	mixer.play("scan")
	check(await heard(Sfx.FX),"effect playback")
	check(await heard(Sfx.AMBIENCE,.8),"station bed")
	hud.run([{"s":"orin","k":"c1_l1"},Story.line("nell",Story.PEOPLE.nell[2]),{"choice":["Yes","No"],"then":[[Story.line("rook",Story.PEOPLE.rook[2])],[]]}],func():pass)
	check(await heard(Sfx.VOICE,.68),"ORIN in dialogue")
	check(mixer.duck>.95 and mixer.speaker=="orin" and hud.sub_len>mixer.voice.stream.get_length(),"subtitle and ducking")
	paused=true
	await process_frame
	var cursor:=hud.sub_t
	await create_timer(.3).timeout
	check(is_equal_approx(hud.sub_t,cursor) and mixer.voice.stream_paused,"pause sync")
	paused=false
	await process_frame
	hud.advance()
	check(mixer.speaker=="nell" and mixer.voice.playing,"skip switches speakers")
	await create_timer(.45).timeout
	hud.advance()
	check(not mixer.voice.playing and not hud.choices.is_empty(),"choices stop voice")
	hud._pick(0)
	check(mixer.speaker=="rook" and mixer.voice.playing,"branch response")
	hud.reset()
	check(not mixer.voice.playing,"reset")
	mixer.levels[Sfx.VOICE]=0.
	mixer.volume_update()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(Sfx.VOICE)),"mute dialogue")
	mixer.levels[Sfx.VOICE]=1.
	mixer.volume_update()
	mixer.scene("yard","docks","hub","street")
	mixer.scene("bar","bazaar","street")
	mixer.scene("flight","drift","bridge")
	mixer.drive(.66)
	await create_timer(2.).timeout
	for lane in mixer.channels:
		var ch:Dictionary=mixer.channels[lane]
		check(not ch.pair[1-ch.index].playing and (ch.key=="" or ch.pair[ch.index].playing),"crossfade "+lane)
	check(mixer.duck==0. and mixer.engine.playing,"release and engine")
	mixer.drive()
	await create_timer(.9).timeout
	check(not mixer.engine.playing,"engine release")
	if game.targs.has("capture"): await preview()
	print("SOUND OK" if failures==0 else "SOUND FAILURES "+str(failures))
	game.queue_free()
	for i in 8:await process_frame
	quit(0 if failures==0 else 1)

func preview():
	var tap:=AudioEffectRecord.new()
	tap.format=AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0,tap)
	tap.set_recording_active(true)
	await create_timer(1.2).timeout
	mixer.drive(.53)
	mixer.play("scan",-5.)
	await create_timer(.85).timeout
	await say("orin",Loc.t("c1_l1"))
	mixer.drive()
	mixer.scene("bay","docks","hub")
	mixer.play("clamp_lock",-5.)
	await create_timer(1.65).timeout
	for i in 4:
		mixer.play("step_metal",-8.)
		await create_timer(.42).timeout
	await say("hale",Loc.t("c1_l2"))
	await say("cap",Loc.t("c1_l3"))
	mixer.play("door",-8.)
	mixer.scene("bar","bazaar","street")
	await create_timer(1.85).timeout
	await say("juno","Welcome to the Last Light. Last place on the relay that still pours real coffee and fake whisky.")
	mixer.play("trade",-6.)
	await create_timer(1.35).timeout
	mixer.scene("end","","")
	await create_timer(2.).timeout
	tap.set_recording_active(false)
	var recorded:=tap.get_recording()
	check(recorded!=null and recorded.get_length()>20.,"capture duration")
	if recorded: recorded.save_to_wav(ProjectSettings.globalize_path("res://../qa/sound/Redshift.wav"))
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)

func say(actor:String,words:String):
	var secs:=mixer.speak(actor,words)
	check(secs>0.,words)
	await create_timer(secs+.24).timeout
