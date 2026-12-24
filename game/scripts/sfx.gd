class_name Sfx
extends Node
## A persistent mixer shared by the title, chapter, cinematics and overlays.
const Dialogue = preload("res://audio/dialogue_index.gd")
const MUSIC := &"Score"
const AMBIENCE := &"Environment"
const FX := &"Effects"
const VOICE := &"Dialogue"
const SILENT := -70.0
const DISTRICTS := [
	["docks", "hub", "metal"], ["docks", "bridge", "metal"],
	["bazaar", "street", "stone"], ["garden", "leaves", "green"],
	["lagoon", "tide", "stone"], ["mesa", "wind", "sand"],
	["aurora", "snow", "snow"]]
var levels := {MUSIC: 0.88, AMBIENCE: 0.82, FX: 0.9, VOICE: 1.0}
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var voice: AudioStreamPlayer
var nearby: AudioStreamPlayer3D
var engine: AudioStreamPlayer
var channels := {}
var zone := ""
var duck := 0.0
var focus := 0.0
var power := -1.0
var boosting := false
var steps := {}
var last_fx := {}
var speaker := ""
var _rng := RandomNumberGenerator.new()

func _player(bus_name: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for bus_name in levels:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, &"Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limiter)
	for i in 16: pool.append(_player(FX))
	for lane in ["music", "room", "detail"]:
		var bus_name := MUSIC if lane == "music" else AMBIENCE
		channels[lane] = {"pair": [_player(bus_name), _player(bus_name)], "index": 0, "key": "", "fade": null}
	voice = _player(VOICE)
	voice.process_mode = PROCESS_MODE_PAUSABLE
	nearby = AudioStreamPlayer3D.new()
	nearby.bus = VOICE
	nearby.unit_size = 3.5
	nearby.max_distance = 11.0
	nearby.max_db = -2.0
	nearby.process_mode = PROCESS_MODE_PAUSABLE
	add_child(nearby)
	engine = _player(FX)
	engine.volume_db = SILENT
	volume_update()

func volume_update() -> void:
	for bus_name in levels:
		var index := AudioServer.get_bus_index(bus_name)
		AudioServer.set_bus_mute(index, levels[bus_name] <= 0.)
		var db := linear_to_db(maxf(levels[bus_name], 0.001))
		if bus_name == MUSIC: db -= 8.0 * duck + 4.0 * focus
		if bus_name == AMBIENCE: db -= 5.0 * duck + 8.0 * focus
		if bus_name == FX: db -= 3.0 * duck
		AudioServer.set_bus_volume_db(index, db)

func _process(dt: float) -> void:
	var target := 0.
	if levels[VOICE] > 0.:
		if voice.playing: target = 1.
		elif nearby.playing: target = 0.48
	var prev := duck
	var prev_focus := focus
	duck = move_toward(duck, target, dt * (8.0 if target > duck else 1.45))
	focus = move_toward(focus, 1.0 if get_tree().paused else 0.0, dt * 3.0)
	if prev != duck or prev_focus != focus: volume_update()
	if engine.playing:
		var gain := -21.0 + 11.0 * power - 13.0 * focus if power >= 0. else SILENT
		engine.volume_db = move_toward(engine.volume_db, gain, dt * 85.)
		engine.pitch_scale = lerpf(engine.pitch_scale, .76 + .76 * maxf(0.,power), 1.-exp(-dt*4.))
		if engine.volume_db <= SILENT and power < 0.: engine.stop()

func stream(n: String) -> AudioStream:
	if streams.has(n): return streams[n]
	var path := "res://audio/mix/%s.ogg" % n
	if not ResourceLoader.exists(path): path = "res://audio/%s.wav" % n
	if not ResourceLoader.exists(path): return null
	var s := load(path) as AudioStream
	streams[n] = s
	return s

func play(n: String, vol_db := 0.0, pitch := 1.0) -> void:
	if n.begins_with("step_"):
		var step := (int(steps.get(n, -1)) + _rng.randi_range(1, 3)) % 4
		steps[n] = step
		n += "_%d" % step
	if n in ["select", "blip", "door", "objective", "clunk"]:
		var now := Time.get_ticks_msec()
		if now - int(last_fx.get(n, -1000)) < (150 if n == "door" else 48): return
		last_fx[n] = now
	var s := stream(n)
	if not s: return
	for p in pool:
		if not p.playing:
			p.stream = s
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return

func play_at(n: String, pos: Vector3, parent: Node, vol_db := 0.0, pitch := 1.0, max_d := 60.0) -> void:
	var s := stream(n)
	if not s or not is_instance_valid(parent) or not parent.is_inside_tree(): return
	var p := AudioStreamPlayer3D.new()
	p.bus = FX
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.max_distance = max_d
	p.unit_size = 5.
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()

func _loop(lane: String, key: String, db: float, seconds: float) -> void:
	var ch: Dictionary = channels[lane]
	if ch.key == key: return
	var s := stream(key) as AudioStreamOggVorbis if key != "" else null
	if key != "" and not s: return
	if ch.fade: ch.fade.kill()
	var old: AudioStreamPlayer = ch.pair[ch.index]
	ch.key = key
	var fade := create_tween().set_parallel()
	ch.fade = fade
	fade.tween_property(old, "volume_linear", 0., seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	fade.tween_callback(old.stop).set_delay(seconds)
	if s:
		ch.index = 1 - ch.index
		var fresh: AudioStreamPlayer = ch.pair[ch.index]
		s.loop = true
		if fresh.stream != s or not fresh.playing:
			fresh.stream = s
			fresh.volume_db = SILENT
			fresh.play()
		fade.tween_property(fresh, "volume_linear", db_to_linear(db), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		var other: AudioStreamPlayer = ch.pair[1 - ch.index]
		fade.tween_property(other, "volume_linear", 0., seconds)
		fade.tween_callback(other.stop).set_delay(seconds)

func scene(key: String, score: String, room: String, detail := "") -> void:
	if zone == key: return
	zone = key
	_loop("music", score, -5. if key == "title" else -10., 1.65)
	_loop("room", room, -13.0, .95)
	_loop("detail", detail, -18., .82)

func drive(amount := -1.0, boost := false) -> void:
	power = clampf(amount, -1., 1.)
	if power >= 0. and not engine.playing:
		var s := stream("motor") as AudioStreamOggVorbis
		if not s: return
		s.loop = true
		engine.stream = s
		engine.play()
	if boost and not boosting: play("boost", -8.)
	boosting = boost

func station(shore, p: PlayerTP, lp: Vector3) -> void:
	if shore.ops.phase not in ["idle", "recall"]:
		scene("shuttle","rush","bridge")
		drive(shore.ops.velocity.length()/43.)
		return
	if not p: return
	if shore.traffic.pilot:
		scene("city","rush","wind","hub")
		drive(shore.traffic.dash/49., Input.is_action_pressed("sprint") and shore.traffic.dash > 12.)
		return
	if shore.lift_busy or not shore.explore.line.ride.is_empty():
		scene("transit","docks","bridge")
		drive(.36)
		return
	drive()
	var deck: int = clampi(shore.explore.floor_id(lp), 0, 6)
	var indoor: int = shore.cy.blocks.interior_deck
	if indoor >= 0: deck = indoor
	var setting: Array = DISTRICTS[deck]
	p.surface = "stone" if indoor >= 0 else setting[2]
	if shore.residents.club.visible or shore.residents.shift.duty != "" or not shore.cy.districts.active.is_empty():
		scene("arcade","arcade","bridge")
	elif shore.cargo and shore.cargo.combat and shore.cargo.combat.patrol.alarm > 0.:
		scene("alert","rush",setting[1])
	elif indoor >= 0:
		scene("indoor%d" % deck, setting[0], "bridge", setting[1])
	elif deck == 0 and lp.z > 136. and lp.z < 188. and lp.x < -28. and lp.x > -78.:
		scene("bar","bazaar","street","hub")
	elif deck == 0 and lp.z > 98. and lp.z < 213. and absf(lp.x) < 66.:
		scene("concourse","docks","hub","street")
	elif deck == 0 and shore.cargo and shore.cargo._aboard():
		scene("cabin","docks","bridge","hub")
	else:
		scene("deck%d" % deck, setting[0], setting[1], "hub" if deck == 2 else "")

func line_stream(who: String, words: String) -> AudioStream:
	var bank: Dictionary = Dialogue.LINES.get(who, {})
	if not bank.has(words): return null
	var path := "res://audio/dialogue/%s_%02d.ogg" % [who, bank[words]]
	return load(path) as AudioStream if ResourceLoader.exists(path) else null

func silence() -> void:
	voice.stop()
	nearby.stop()
	speaker = ""

func speak(who: String, words: String) -> float:
	silence()
	var s := line_stream(who, words)
	if not s: return 0.
	voice.stream = s
	voice.volume_db = 0.
	speaker = who
	voice.play()
	return s.get_length()

func remark(who: String, words: String, at: Vector3) -> float:
	if voice.playing: return 0.
	var s := line_stream("ctrl" if who == "asan" else who, words)
	if not s: return 0.
	nearby.global_position = at
	nearby.stream = s
	nearby.play()
	return s.get_length()
