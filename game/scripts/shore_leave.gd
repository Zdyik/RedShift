class_name ShoreLeave
extends Node3D
## Chapter 1's free time aboard the High Council Relay and inside the Kestrel.
## Everything here is optional: people to talk to (with choices that stick), side jobs, archive terminals to
## find, lifts up to the control gallery, the trade canyon and the residential terrace, and a ship whose doors, switches, ramp,
## lockers and terminals all work. The main line (Hale, then the helm) never waits on any of it.

var ch                        # the chapter (ch01)
var game: Node
var hud: Node
var st: Station
var ri: RelayInteriors
var cy: RingCity
var vessel: Vessel

var credits := 1200
var flags := {}
var jobs := {}                # id -> {"text": String, "done": bool}
var job_order: Array = []
var logs := {}                # archive id -> read
var npcs := {}                # id -> {"a": Actor, "it": interactable, "route": [], "i": int, "wait": float, "spd": float, "bark": [], "bark_t": float}
var cargo
var carry: Node3D = null
var carry_kind := ""
var drop_it = null
var areas := {}
var ship_doors: Array = []    # {"leaves": [[node, closed, open]], "at": Vector3 (vessel local), "k": float, "locked": String}
var light_mode := 0
const Hardware=preload("res://scripts/service_hardware.gd")
var lighting_key:Node3D
var tele_cam: Camera3D
var tele_t := -1.0
var lift_busy := false
const Lift = preload("res://scripts/relay_lift.gd")
var lift: Lift
var explore
var residents
var traffic
const BayOps = preload("res://scripts/bay_ops.gd")
var ops: BayOps
var arch_cd := 0.0
var talk_cd := 0.0

const LOG_TEXT := {
	"hangar": ["Dock 3 commissioning plaque, relay year 212.", "\"Every ship that leaves here arrives in a future none of us will see. So build the doors wide, and light them well.\""],
	"conc": ["Courier Guild bulletin, posted at every customs arch.", "\"Subjective time aboard. Station time ashore. Couriers are advised not to keep calendars, and never to promise to be back for a birthday.\""],
	"bar": ["The Last Light, founded relay year 240.", "Named for the old habit of leaving one lamp lit in the window for a courier who will walk back in thirty years from now and swear it has been a week."],
	"gal": ["Dock control traffic log, last cycle.", "Outbound 412. Inbound 389. Twenty-three ships unaccounted for. Annotation in the margin: \"Not lost. Late. Probably.\""],
	"obs": ["Placard beside the terrace telescope.", "The far-side chapel was built by the first ring crew, facing the hollow, so that every home on the ring could look up and see it lit. They knew their families below would age a decade for every year they stood watch out here."],
	"cap": ["Captain's log, ship time day 1,204.", "\"Hale says this run is important. They all are. I stopped counting the goodbyes a long time ago; the ship counts them for me.\""],
}

## Called once the player first steps out of the pilot's seat (ch01._go_on_foot).
func equip_pack():
	if cargo:return
	if _prepared_cargo:
		cargo = _prepared_cargo
		_prepared_cargo = null
	else:
		cargo = Hold.new()
		add_child(cargo)
		cargo.prepare_stock(self, null, false)
	cargo.equip()

const Hold = preload("res://scripts/cargo_hold.gd")
var _prepared_cargo: Hold
var _seed_stall: MeshInstance3D
var _bay_actions: Array
var _resident_actions: Array
var _ramp_key: Node3D
var _wheels: Array[Node3D] = []
var _talk_actions: Array
var _venue_actions: Array
var _district_actions: Array
var _staged: Array[Node3D] = []

# The market and the train platforms belong to different deck roots.
# Disable processing as well as visibility so their bodies stay out of
# physics until the original disembarkation event.
func stage_branch(node: Node3D):
	node.hide()
	node.process_mode = Node.PROCESS_MODE_DISABLED
	_staged.append(node)

func _take_actions(first: int) -> Array:
	var actions: Array = ch.interactables.slice(first)
	ch.interactables.resize(first)
	return actions

func prepare(chapter, loading) -> void:
	ch = chapter; game = ch.game; hud = ch.hud; st = ch.station; vessel = ch.vessel
	ri = st.interiors
	cy = st.city as RingCity
	stage_branch(self)
	lift = Lift.new()
	stage_branch(lift)
	st.add_child(lift)
	lift.build(self)
	if loading: await loading.step()
	await _city_dressing(loading)
	if loading: await loading.step()
	# Keep the original order for nearby prompts with equal priority.
	var first: int = ch.interactables.size()
	_station_npcs()
	_talk_actions = _take_actions(first)
	if loading: await loading.step()
	explore = preload("res://scripts/relay_explore.gd").new()
	st.add_child(explore)
	await explore.prepare(self, loading)
	_venue_actions = _take_actions(first)
	_prepared_cargo = Hold.new()
	add_child(_prepared_cargo)
	await _prepared_cargo.prepare_stock(self, loading, true)
	await cy.districts.prepare_people(self, loading)
	_district_actions = _take_actions(first)
	if loading: await loading.step()
	ops = BayOps.new()
	stage_branch(ops)
	st.add_child(ops)
	ops.build(self)
	_bay_actions = _take_actions(first)
	if loading: await loading.step()
	residents = preload("res://scripts/relay_residents.gd").new()
	stage_branch(residents)
	st.add_child(residents)
	residents.build(self)
	_resident_actions = _take_actions(first)
	if loading: await loading.step()
	# Ship hardware follows the vessel during approach. Its world-space
	# interaction points must wait until the ship is actually parked.
	var first_child := vessel.model.get_child_count()
	build_ship_doors()
	lighting_key = Hardware.panel(vessel.model, false)
	_ramp_key = Hardware.panel(vessel.model, true)
	for side in [-1., 1.]: _wheels.append(Hardware.valve(vessel.model, side))
	for i in range(first_child, vessel.model.get_child_count()):
		stage_branch(vessel.model.get_child(i))
	if loading:
		await _warm_views(loading.staging_camera)

# The loading cover still owns the screen. Draw the actual bridge and pad
# once so Forward+ can finish the walk camera, shadow and exposure variants
# here. The chapter, bodies and interaction lists remain inactive.
func _warm_views(probe: Camera3D) -> void:
	var opening := get_viewport().get_camera_3d()
	for node in _staged: node.show()
	probe.environment = null
	probe.attributes = CameraAttributesPractical.new()
	probe.attributes.auto_exposure_enabled = true
	probe.cull_mask = 0xfffff
	probe.near = 0.05
	probe.far = 30000.0
	probe.fov = 58.0
	probe.global_position = st.to_global(st.pad + Vector3(-18, 2, 52))
	probe.look_at(st.to_global(st.pad + Vector3(-22, 1.5, 58)), st.global_basis.y)
	probe.make_current()
	# Exercise the real high-quality mirror while the chapter cover owns
	# the screen. Its compute pipelines and history buffers are otherwise
	# created on the first camera cut into the hall.
	ch._update_bay()
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	# Warm the two distinct street entrances before giving back control.
	# Physics, passengers and interaction dispatch remain disabled.
	for deck in [2, 3]:
		var eye:Vector3=lift.stops[deck]+Vector3(0,1.62,-1.98)
		probe.global_position=st.to_global(eye)
		var view:=Vector3(-19.2,0,31.) if deck==2 else Vector3(.5,0,1.)
		probe.look_at(st.to_global(eye+view),st.global_basis.y)
		ch._update_bay()
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	probe.global_position = vessel.to_global(vessel.spawn_bridge + Vector3(-0.55, 1.6, -2.7))
	probe.look_at(vessel.to_global(Vector3(0, 4.8, -25)), vessel.global_basis.y)
	ch._update_bay()
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	for node in _staged: node.hide()
	if opening:
		opening.make_current()
		ch._update_bay()

func begin() -> void:
	for node in _staged:
		node.process_mode = Node.PROCESS_MODE_INHERIT
		node.show()
	_staged.clear()
	st.service.pedestrian=ch.pl
	# The packet rotations consume the same global RNG as pedestrian
	# wait times. Sample them at disembarkation, in their original order.
	Vendors.fill_trays(_seed_stall)
	ri.on_door = func(at: Vector3): game.sfx.play_at("door", S(at), st, -7., 1., 18.)
	_ship_interactables()
	ch.interactables.append_array(_talk_actions)
	_talk_actions.clear()
	_station_interactables()
	ops.p = ch.pl
	ch.interactables.append_array(_bay_actions)
	_bay_actions.clear()
	ri.wing.connect_rooms(self)
	ch.interactables.append_array(_venue_actions)
	_venue_actions.clear()
	explore.open()
	equip_pack()
	cy.blocks.bind(self)
	cy.routes.bind(self)
	ch.interactables.append_array(_district_actions)
	_district_actions.clear()
	traffic=preload("res://scripts/street_traffic.gd").new()
	st.add_child(traffic)
	traffic.bind(self)
	ch.interactables.append_array(_resident_actions)
	_resident_actions.clear()
	_job("archive", "Relay archive: 0 / 6 terminals read")
	_refresh_side()

# ================================================================== helpers
func S(v: Vector3) -> Vector3: return st.to_global(v)
## Blender coordinates of the ship's interior -> world.
func V(bx: float, by: float, bz: float) -> Vector3: return vessel.to_global(Vector3(bx, bz, -by))

func _say(seq: Array, then := Callable()) -> void:
	if ch.busy or hud.dialogue_active(): return
	ch.say(seq, then)

func _bark(spk: String, line: String) -> void:
	var length: float = 0.
	if not hud.dialogue_active(): length = game.sfx.speak(spk, line)
	hud.show_hint(Loc.speaker(spk) + ":  " + line, maxf(4.5,length+.2))

func _pay(n: int) -> bool:
	if credits < n:
		game.sfx.play("denied", -8.)
		hud.show_hint("Not enough credits (%d cr)." % credits, 3.0); return false
	credits -= n
	game.sfx.play("trade", -8.)
	hud.show_hint("-%d credits  ·  %s cr" % [n, _fmt(credits)], 3.0)
	return true

func _earn(n: int) -> void:
	credits += n
	hud.show_hint("+%d credits  ·  %s cr" % [n, _fmt(credits)], 3.5)
	game.sfx.play("objective", -6.0, 1.3)

func _fmt(n: int) -> String:
	var s := str(n)
	return s if s.length() <= 3 else s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3)

func _job(id: String, text: String) -> void:
	if not jobs.has(id): job_order.append(id)
	jobs[id] = {"text": text, "done": false}
	_refresh_side()
	if id != "archive": game.sfx.play("select", -6.0, 1.2)

func _job_done(id: String, text := "") -> void:
	if not jobs.has(id): return
	jobs[id].done = true
	if text != "": jobs[id].text = text
	_refresh_side()
	game.sfx.play("objective", -4.0, 1.15)

func _refresh_side() -> void:
	var out := []
	for id in job_order: out.append([jobs[id].text, jobs[id].done])
	hud.side = out

func _player() -> Node3D:
	return ch.pl if ch.pl and is_instance_valid(ch.pl) else null

func _npc(id: String, spec: Dictionary, p: Vector3, look: Vector3, state := "idle") -> Actor:
	spec.resident=true
	var a := Actor.make(id, spec)
	add_child(a); a.global_position = p
	_face(a, look)
	a.state = state
	a.add_collider(.25 if state == "walk" else .3)
	npcs[id] = {"a": a, "it": null, "route": [], "i": 0, "wait": 0.0, "spd": 1.3, "bark": [], "bark_t": 0.0, "spk": "", "floor_r": 0.0}
	return a

func _face(a: Node3D, look: Vector3) -> void:
	var d := look - a.global_position; d.y = 0.0
	if d.length() > 0.01: a.global_rotation.y = atan2(-d.x, -d.z)      # actors are built facing -Z

func _talkable(id: String, spk: String, cb: Callable, r := 3.2) -> void:
	var a: Actor = npcs[id].a
	npcs[id].spk = spk
	npcs[id].it = ch.add_use(a.global_position + Vector3(0, 1.2, 0), func(): return "Talk to " + Loc.speaker(spk), func():
		if talk_cd > 0.0: return
		talk_cd = 0.5
		residents.focus(id,Loc.speaker(spk))
		cb.call(), r)
	npcs[id].it.person=id

# ================================================================== the Kestrel's own interior
func build_ship_doors() -> void:
	# sliding doors on the deck-2 rooms and the bridge; the armory stays locked until the captain says so
	var rooms := [[-1.3, -9.5, "MEDBAY", ""], [-1.3, 5.0, "MESS", ""], [-1.3, 18.92, "NAV", ""], [1.3, -9.5, "ARMORY", "armory"], [1.3, 5.0, "QUARTERS", ""], [1.3, 18.92, "CAPTAIN", ""]]
	var DOORM := Mats.sm("hull", {"base_col": Color(0.55, 0.57, 0.6), "alt_col": Color(0.48, 0.5, 0.53), "scale": 2.0, "grime": 0.2, "wear": 0.25, "metal": 0.5, "rough": 0.4, "groove": 0.6})
	for r in rooms:
		_ship_door_x(float(r[0]), float(r[1]), DOORM, str(r[3]))
	_ship_door_bridge(DOORM)

func _ship_interactables() -> void:
	var lk = null
	for d in ship_doors:
		if d.locked == "armory": lk = d
	ch.add_use(V(1.3, -9.5, 5.2), func(): return "Armory: locked (captain's authorization)" if lk.locked != "" else "Armory", func():
		if lk.locked != "": _say([{"s": "orin", "k": "Armory's sealed while we're docked, Captain. Station rules. You can lift it from the terminal in your quarters."}]), 1.6)
	# bridge light switch: normal / night / red alert
	ch.add_use(V(1.45, 25.1, 5.35), func(): return ["Cabin lights: Normal (switch to Night)", "Cabin lights: Night (switch to Red alert)", "Cabin lights: Red alert (switch to Normal)"][light_mode], _cycle_lights, 1.6)
	# hold: ramp control at the ramp head
	var ramp_key := _ramp_key
	ramp_key.position.y=-.105 if vessel.target["ramp"]>.5 else .007
	ch.add_use(V(-4.42, -21.0, 1.35), func(): return "Raise the ramp" if vessel.target["ramp"] > 0.5 else "Lower the ramp", func():
		if vessel.ch["legs"] < 0.95: return
		vessel.set_mode("landed" if vessel.target["ramp"] > 0.5 else "docked")
		ramp_key.position.y=-.105 if vessel.target["ramp"]>.5 else .007
		game.sfx.play("servo", -6.0), 1.8)
	# mess: the galley's coffee machine
	ch.add_use(V(-4.35, 0.5, 5.1), func(): return "Make coffee", func():
		game.sfx.play("hiss", -10.0, 1.4)
		var lines := ["One flat white, extra hot. I'd tell you it's bad for you, but you'll outlive the research.", "Coffee number three. I'm logging it under 'morale'.", "The machine says it needs descaling. The machine has said that for six years."]
		_say([{"s": "orin", "k": lines[mini(int(flags.get("coffee", 0)), 2)]}])
		flags["coffee"] = int(flags.get("coffee", 0)) + 1, 1.5)
	# medbay scanner
	ch.add_use(V(-3.6, -9.0, 4.9), func(): return "Run a medical scan", func():
		if cargo:cargo.combat.restore(100.)
		game.sfx.play("scan", -6.0)
		_say([{"s": "orin", "k": "Heart rate 61. Bone density fine. Biological age: thirty-eight. Calendar age, if anyone's still counting: one hundred and twelve."}]), 1.6)
	# nav table: the relay directory and waypoints
	ch.add_use(V(-3.3, 18.5, 5.0), func(): return "Relay directory (set a waypoint)", _directory, 1.6)
	# quarters: your locker, your bunk
	ch.add_use(V(4.35, 9.3, 5.0), func(): return "Open your locker" if not flags.has("photo") else "Your locker", func():
		if not flags.has("photo"):
			flags["photo"] = true
			_say([{"s": "cap", "k": "An old photograph. A woman on a beach under a yellow sun, laughing at whoever's holding the camera."}, {"s": "orin", "k": "The date on the back says ninety years ago. You took it last spring."}])
		else: _bark("cap", "Still there."), 1.4)
	ch.add_use(V(3.6, 1.0, 4.7), func(): return "Rest a while", func():
		hud.fade_target = 1.0
		get_tree().create_timer(1.2).timeout.connect(func():
			hud.fade_target = 0.0
			_say([{"s": "orin", "k": "Twenty minutes, ship time. Seven minutes, station time. Don't ask me how; the relay's clock runs fast near the hub."}])), 1.5)
	# captain's desk: the log (an archive entry) and the armory authorization
	ch.add_use(V(4.4, 16.0, 5.0), func(): return "Captain's terminal", func():
		var seq := []
		if not logs.has("cap"): seq.append({"call": func(): _read_log("cap", false)})
		seq += [{"s": "cap", "k": LOG_TEXT.cap[0]}, {"s": "cap", "k": LOG_TEXT.cap[1]}]
		if lk.locked != "":
			seq.append({"choice": ["Lift the armory seal", "Leave it sealed"], "then": [[{"call": func():
				lk.locked = ""
				game.sfx.play("select", -4.0, 1.4)}, {"s": "orin", "k": "Armory seal lifted. Please don't shoot anything that belongs to the Council."}], []]})
		_say(seq), 1.4)
	# armory: your sidearm
	ch.add_use(V(2.9, -6.5, 5.0), func(): return "Take your sidearm" if not flags.has("sidearm") else "Weapons table", func():
		if lk.locked != "": return
		cargo.combat.restock()
		if not flags.has("sidearm"):
			flags["sidearm"] = true
			game.sfx.play("reload", -4.0)
			_say([{"s": "orin", "k": "Sidearm checked out. I'll note it in the log as 'precaution', not 'mood'."}]), 1.6)
	# engineering: coolant loop B (ORIN's job)
	for s in [-1.0, 1.0]:
		var vp := V(s * 4.3, -8.5, 1.1)
		var wheel := _wheels[0 if s < 0. else 1]
		var key := "valve_%d" % int(s)
		ch.add_use(vp, func(): return "Reseat coolant valve (hold)" if jobs.has("coolant") and not flags.has(key) else ("Coolant valve: seated" if flags.has(key) else "Coolant valve"), func():
			if not jobs.has("coolant") or flags.has(key): return
			flags[key] = true
			wheel.create_tween().tween_property(wheel,"rotation:z",PI*.67,.51).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			game.sfx.play("clunk", -4.0)
			if flags.has("valve_-1") and flags.has("valve_1"):
				_job_done("coolant", "ORIN: coolant loop B reseated")
				_say([{"s": "orin", "k": "Loop B pressure nominal. Thank you, Captain. I'd have done it myself, but I'm a ship."}])
			else: _bark("orin", "One down."), 1.5, 1.2)

## A room door in a corridor wall (wall plane at Blender x = wx, centre y = wy): one leaf sliding along the wall.
func _ship_door_x(wx: float, wy: float, mat: Material, locked: String) -> void:
	var body := AnimatableBody3D.new(); body.sync_to_physics = false
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.06, 2.3, 1.3); cs.shape = bs; body.add_child(cs)
	Kit.box(body, Vector3(0.05, 2.3, 1.3), mat, Vector3.ZERO, Vector3.ZERO, 0.012).layers = 4
	var lm := Mats.std(Color(0.1, 0.1, 0.1), 0.3, 0.0, Color(1.0, 0.25, 0.2) if locked != "" else Color(0.4, 0.9, 1.0), 3.0)
	var stripe := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(0.07, 0.05, 1.0); sm.material = lm; stripe.mesh = sm; stripe.layers = 4
	stripe.position = Vector3(0, 0.3, 0); body.add_child(stripe)
	var closed := Vector3(wx, 4.0 + 1.15, -wy)
	preload("res://scripts/kestrel_interior.gd").leaf(body,signf(wx))
	body.position = closed; vessel.model.add_child(body)
	ship_doors.append({"leaves": [[body, closed, closed + Vector3(0, 0, 1.32)]], "at": Vector3(wx, 4.0, -wy), "k": 0.0, "locked": locked, "stripe": lm})

func _ship_door_bridge(mat: Material) -> void:
	var leaves := []
	for s in [-1.0, 1.0]:
		var body := AnimatableBody3D.new(); body.sync_to_physics = false
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.85, 2.3, 0.06); cs.shape = bs; body.add_child(cs)
		Kit.box(body, Vector3(0.85, 2.3, 0.05), mat, Vector3.ZERO, Vector3.ZERO, 0.012).layers = 4
		var closed := Vector3(s * 0.425, 4.0 + 1.15, -25.0 + 0.08)
		preload("res://scripts/kestrel_interior.gd").leaf(body,0.)
		body.position = closed; vessel.model.add_child(body)
		leaves.append([body, closed, closed + Vector3(s * 0.84, 0, 0)])
	ship_doors.append({"leaves": leaves, "at": Vector3(0, 4.0, -25.0), "k": 0.0, "locked": "", "stripe": null})

func _cycle_lights() -> void:
	light_mode = (light_mode + 1) % 3
	if lighting_key:lighting_key.position.y=.0255-light_mode*.075
	game.sfx.play("select", -6.0, 0.9 + light_mode * 0.1)
	for l in vessel.interior_lights:
		var o := l as Light3D
		if not o.has_meta("e0"): o.set_meta("e0", o.light_energy); o.set_meta("c0", o.light_color)
		match light_mode:
			0: o.light_energy = float(o.get_meta("e0")); o.light_color = o.get_meta("c0")
			1: o.light_energy = float(o.get_meta("e0")) * 0.32; o.light_color = Color(1.0, 0.72, 0.48)
			2: o.light_energy = float(o.get_meta("e0")) * 0.8; o.light_color = Color(1.0, 0.16, 0.1)
	if light_mode == 2: _bark("orin", "Red alert? Is there something you're not telling me, Captain?")

# ================================================================== the relay: people
func _station_npcs() -> void:
	var P := Station.PAD3
	# Dock Chief Vasquez beside pad 3
	_npc("vasquez", {"top": Color(0.85, 0.5, 0.12), "pants": Color(0.2, 0.2, 0.22), "female": true, "hair": "bun", "hair_col": Color(0.12, 0.1, 0.09), "height": 1.68, "skin": Color(0.55, 0.4, 0.3)},
		S(P + Vector3(-34.0, 0.2, -4.0)), S(P), "idle")
	_talkable("vasquez", "vasquez", _talk_vasquez)
	# mechanics working the parked couriers, dock hands walking between the doors and the pads
	_npc("mech1", {"top": Color(0.85, 0.55, 0.12), "pants": Color(0.25, 0.25, 0.27), "hair": "short", "height": 1.8, "skin": Color(0.72, 0.55, 0.45)}, S(Vector3(-62.0, -204.8, 520.0)), S(Vector3(-88.0, -200.0, 530.0)), "crouch")
	npcs.mech1.bark = ["Don't touch the thruster bell. It's still hot enough to brand you.", "Courier engines. All shine, no torque."]
	npcs.mech1.spk = "mech"
	_npc("mech2", {"top": Color(0.85, 0.55, 0.12), "pants": Color(0.25, 0.25, 0.27), "hair": "ponytail", "female": true, "hair_col": Color(0.5, 0.2, 0.1), "height": 1.7}, S(Vector3(-110.0, -204.8, 300.0)), S(Vector3(-88.0, -204.8, 290.0)), "idle")
	npcs.mech2.bark = ["Saw something blinking blue by the crates over there. Not mine. Not touching it.", "Pad five's been cursed since I started. Ships come in heavy, leave light."]
	npcs.mech2.spk = "mech"
	var routes := [[Vector3(-6, -204.8, 226), Vector3(-40, -204.8, 330), Vector3(-60, -204.8, 470), Vector3(-30, -204.8, 600), Vector3(10, -204.8, 470), Vector3(6, -204.8, 300)],
		[Vector3(8, -204.8, 228), Vector3(60, -204.8, 300), Vector3(62, -204.8, 470), Vector3(40, -204.8, 560), Vector3(-10, -204.8, 420)],
		[Vector3(-120, -204.8, 250), Vector3(-120, -204.8, 600), Vector3(120, -204.8, 600), Vector3(120, -204.8, 250)]]
	for i in routes.size():
		var id := "hand%d" % i
		var pts: Array = []
		for r in routes[i]: pts.append(S(r))
		_npc(id, {"top": Color(0.3, 0.35, 0.42) if i != 1 else Color(0.85, 0.55, 0.12), "pants": Color(0.18, 0.18, 0.2), "hair": ["short", "bun", "short"][i], "female": i == 1, "height": 1.72 + i * 0.04}, pts[0], pts[1], "walk")
		npcs[id].route = pts; npcs[id].spd = 1.4 + i * 0.15
		npcs[id].bark = [["Morning, Captain. Or evening. Who can tell in here.", "Mind the lane markings."], ["You're the Kestrel? Heard the Commander chewing out dock control about your slot.", "Pad three's the good one. Best floodlights."], ["Four hundred movements a day and I walk every one of them.", "Lovely day for it. It's always a lovely day for it."]][i]
		npcs[id].spk = "mech"
	# concourse: customs, the cantina, the market, a kid who loves ships
	_npc("customs", {"top": Color(0.12, 0.16, 0.24), "pants": Color(0.1, 0.12, 0.16), "hair": "short", "hair_col": Color(0.1, 0.1, 0.1), "height": 1.82, "skin": Color(0.4, 0.3, 0.24), "coat": true},
		S(ri.pt.customs + Vector3(0.0, 0.0, 1.6)), S(ri.pt.arch_z + Vector3(0, 0, 3.0)), "idle")
	_talkable("customs", "customs", _talk_customs)
	_npc("juno", {"top": Color(0.45, 0.12, 0.16), "pants": Color(0.12, 0.1, 0.1), "female": true, "hair": "long", "hair_col": Color(0.85, 0.75, 0.6), "height": 1.66, "skin": Color(0.78, 0.6, 0.5)},
		S(ri.pt.bartender), S(ri.pt.bar_front), "idle")
	_talkable("juno", "juno", _talk_juno, 3.6)
	npcs.juno.it.pos = S(ri.pt.bar_front + Vector3(-0.6, 1.2, 0))
	var pat := [["seat_0_1", "sit", ["They say the Tessaly run hasn't come back in two years.", "Another round. For the ones still out there."]], ["seat_3_-1", "sit", ["My daughter's older than me now. Ship time. Don't do the maths, it ruins the drink."]],
		["stool_2", "sit", ["Courier? You've got the look. Like someone already missing you."]], ["stool_5", "sit", ["Juno pours the only honest coffee on the relay."]]]
	for i in pat.size():
		var id := "patron%d" % i
		var sp: Vector3 = ri.pt[pat[i][0]]
		var on_stool := str(pat[i][0]).begins_with("stool")
		var seat_id := str(pat[i][0]).get_slice("_", 1)
		var look := S(Vector3(ri.pt.bartender.x, sp.y, sp.z)) if on_stool else S(ri.pt["table_" + seat_id])
		# Seat the thighs on the upholstery, facing this booth's own table.
		var seat_height := .80 if on_stool else .515
		sp.y += seat_height + .145 - (.98 * (1.7 + i * .03) / 1.75 - .47)
		_npc(id, {"top": [Color(0.3, 0.3, 0.32), Color(0.2, 0.3, 0.22), Color(0.4, 0.3, 0.2), Color(0.25, 0.22, 0.3)][i], "pants": Color(0.15, 0.15, 0.16), "hair": ["short", "long", "short", "bun"][i], "female": i % 2 == 1, "height": 1.7 + i * 0.03}, S(sp), look, "sit")
		npcs[id].bark = pat[i][2]; npcs[id].spk = "patron"
	_npc("gido", {"top": Color(0.7, 0.45, 0.15), "pants": Color(0.3, 0.2, 0.12), "hair": "short", "hair_col": Color(0.6, 0.6, 0.6), "height": 1.62, "coat": true}, S(ri.pt.stall_0), S(ri.pt.stall_front_0), "idle")
	_talkable("gido", "vendor", _talk_gido)
	_npc("cook", {"top": Color(0.9, 0.9, 0.88), "pants": Color(0.2, 0.2, 0.2), "hair": "short", "height": 1.75}, S(ri.pt.stall_1), S(ri.pt.stall_front_1), "idle")
	_talkable("cook", "cook", _talk_cook)
	var kid_pts: Array = []
	for a in 6:
		var ang := a * TAU / 6.0
		kid_pts.append(S(Vector3(cos(ang) * 11.0, -205.0, 158.0 + sin(ang) * 11.0)))
	_npc("kid", {"top": Color(0.2, 0.55, 0.85), "pants": Color(0.2, 0.2, 0.3), "hair": "short", "height": 1.25}, kid_pts[0], kid_pts[1], "walk")
	npcs.kid.route = kid_pts; npcs.kid.spd = 2.6
	_talkable("kid", "kid", _talk_kid, 2.6)
	# dock control and the observation deck
	_npc("asan", {"top": Color(0.2, 0.24, 0.3), "pants": Color(0.12, 0.12, 0.14), "hair": "short", "hair_col": Color(0.15, 0.12, 0.1), "height": 1.76, "skin": Color(0.5, 0.36, 0.28)},
		S(ri.pt.controller), S(ri.pt.controller + Vector3(0, 0, 10)), "idle")
	_talkable("asan", "ctrl", _talk_asan)
	_npc("bram", {"top": Color(0.35, 0.28, 0.22), "pants": Color(0.2, 0.18, 0.16), "hair": "white_long", "hair_col": Color(0.85, 0.85, 0.85), "height": 1.72, "coat": true, "skin": Color(0.68, 0.52, 0.44)},
		S(cy.pt.bench_view + Vector3(0, 0.0, 0.0)), S(cy.pt.bench_view + Vector3(0, 0, 8.0)), "sit")
	_talkable("bram", "bram", _talk_bram)
	_city_npcs()

# ---------------------------------------------------------------- conversations
func _talk_vasquez() -> void:
	if flags.has("manifest_found") and not jobs.manifest.done:
		_say([{"s": "vasquez", "k": "That blinking thing in your hand. Tell me that's my manifest."},
			{"choice": ["Here. On the house.", "That'll be 150 credits.", "I read it first. Forty tonnes of grain, 'hold indefinitely'?"], "then": [
				[{"s": "vasquez", "k": "Huh. Couriers don't usually do favours. I'll move you up the departure queue, Captain."}, {"call": func(): flags["vas_friend"] = true; _manifest_done()}],
				[{"s": "vasquez", "k": "Fair's fair. One fifty."}, {"call": func(): _earn(150); _manifest_done()}],
				[{"s": "vasquez", "k": "Grain for Tessaly. The colony stopped answering freight calls. Nobody ships to a silence, so it sits here."}, {"s": "vasquez", "k": "Keep that between us. Give it here."}, {"call": func(): flags["lore_grain"] = true; _manifest_done()}]]}])
		return
	if jobs.has("manifest"):
		_say([{"s": "vasquez", "k": "Jobs done or not, pad three's yours." if jobs.manifest.done else "Pad five. Blue blink. Your eyes are younger than mine, Captain."}])
		return
	_say([{"s": "vasquez", "k": "Captain. Pad three's yours for as long as Hale says it is. Docking's paid, fuel's topped."},
		{"choice": ["Anything I can help with?", "Just having a look around.", "Big hangar."], "then": [
			[{"s": "vasquez", "k": "Funny you ask. A manifest pad walked off my belt this morning. Somewhere by pad five, I'd bet my pension on it. It blinks blue when it's lonely."}, {"call": func(): _job("manifest", "Dock Chief: find the lost manifest near pad 5")}],
			[{"s": "vasquez", "k": "Mind the tug lanes. They don't brake for captains."}],
			[{"s": "vasquez", "k": "Two hundred years old, this deck. Older than the Council's charter. They repaint it every time someone important visits. So, never."}]]}])

func _manifest_done() -> void:
	flags["manifest_given"] = true
	_job_done("manifest", "Dock Chief: manifest returned")

func _talk_customs() -> void:
	if not flags.has("customs"):
		_customs_stop(); return
	var l := "Clean arches, clean conscience." if not flags.has("customs_rude") else "Still flagged, Captain. Still smiling."
	_say([{"s": "customs", "k": l}])

func _customs_stop() -> void:
	flags["customs"] = true
	_face(npcs.customs.a, _player().global_position)
	_say([{"s": "customs", "k": "Hold there. Captain of the Kestrel, pad three. Anything to declare?"},
		{"choice": ["Nothing. Just passing through.", "One sealed Council message.", "Mind your own business."], "then": [
			[{"s": "customs", "k": "Arches say you're clean. Enjoy the relay."}],
			[{"s": "customs", "k": "...Council seal. That's above my clearance and well above my pay. On you go, Captain."}, {"call": func(): flags["customs_honest"] = true}],
			[{"s": "customs", "k": "Noted. And flagged. Enjoy the relay, Captain."}, {"call": func(): flags["customs_rude"] = true}]]}])

func _talk_juno() -> void:
	if carry_kind == "tea":
		_deliver_tea(); return
	var free:=flags.has("juno_friend")
	var opts := ["Coffee. On the house." if free else "Coffee. The real kind. (6 cr)", "What's the word on the relay?", "Need a hand with anything?" if not jobs.has("tea") else "About your tea...", "Just passing through."]
	var intro:="Welcome to the Last Light. Last place on the relay that still pours real coffee and fake whisky." if not flags.has("juno_met") else "Captain. What'll it be?"
	if residents.wins.has("teahand"):intro="Yun says you've got a steady hand. There's a shift here if you ever quit flying."
	_say([{"s": "juno", "k": intro},
		{"call": func(): flags["juno_met"] = true},
		{"choice": opts, "then": [
			[{"call": func(): if free or _pay(6): game.sfx.play("hiss", -12.0, 1.6)}, {"s": "juno", "k": "Don't tell anyone it's real. They'll all want some."}],
			[{"s": "juno", "k": "Same word as last year. Another colony gone quiet. Tessaly, this time."}, {"s": "juno", "k": "Nobody says it out loud, but every courier who goes out comes back with fewer stars on the map."}],
			_tea_branch(),
			[{"s": "juno", "k": "Everyone is, Captain. That's the job of a relay."}]]}])

func _tea_branch() -> Array:
	if not jobs.has("tea"):
		return [{"s": "juno", "k": "My tea came in on the courier at pad one, and their crew left the crate sitting on the deck. Kessari leaf. If it's still out there in an hour, the dock chief impounds it."},
			{"call": func(): _job("tea", "Juno: bring her tea crate from pad 1 to the Last Light"); _spawn_tea()}]
	if jobs.tea.done: return [{"s": "juno", "k": "Best pot I've brewed in a year. Thanks to you."}]
	return [{"s": "juno", "k": "Pad one. Big red crate, says KESSARI on it. Mind your back."}]

func _deliver_tea() -> void:
	_drop(true)
	_say([{"s": "juno", "k": "You actually carried it. All the way from pad one. Couriers."},
		{"choice": ["On the house.", "Fifty credits covers the walk.", "Trade me a story instead."], "then": [
			[{"s": "juno", "k": "Then your coffee's on me. Every coffee, every time you come back. However long that takes."}, {"call": func(): flags["juno_friend"] = true}],
			[{"s": "juno", "k": "Fifty it is. Worth every one."}, {"call": func(): _earn(50)}],
			[{"s": "juno", "k": "Your Commander. Hale. She came through here eleven years ago with a different ship and a different captain."}, {"s": "juno", "k": "She sat right where you're standing and asked me one thing: to stop leaving the lamp lit for him. He never came back."}, {"call": func(): flags["lore_hale"] = true}]]},
		{"call": func(): _job_done("tea", "Juno: tea delivered")}])

func _talk_gido() -> void:
	var intro:="Still snowing in there? Give it another shake." if flags.has("globe") else "Curios, trinkets, genuine fakes! For you, Captain, honest prices. Mostly."
	_say([{"s": "vendor", "k": intro},
		{"choice": ["About that snow globe..." if flags.has("globe") else "A relay snow globe (40 cr)", "Where's the next terminal?" if flags.has("chart") else "An archive chart: marks the terminals (25 cr)", "Just browsing."], "then": [
			[{"call": func():
				if not flags.has("globe") and _pay(40): flags["globe"] = true}, {"s": "vendor", "k": "It snows on the relay twice a year. Inside the globe, anyway."}],
			[{"call": func():
				if flags.has("chart") or _pay(25):
					flags["chart"] = true; _mark_next_log()}, {"s": "vendor", "k": "Six archive terminals, all marked. The history society will love you."}],
			[{"s": "vendor", "k": "Browsing is free. Breathing is extra."}]]}])

func _talk_cook() -> void:
	_say([{"s": "cook", "k": "Another bowl? I'll put a little extra broth in this time." if flags.has("noodles") else "Noodles. Twelve credits, three minutes, no questions."},
		{"choice": ["One bowl, please. (12 cr)", "Not now."], "then": [
			[{"call": func(): if _pay(12): flags["noodles"] = true}, {"s": "cook", "k": "Eat it hot. Things go cold fast out here."}],
			[{"s": "cook", "k": "Your loss, Captain."}]]}])

func _talk_kid() -> void:
	npcs.kid.wait = 6.0
	if residents.club.followups.has("kid"):
		_say([{"s":"kid","k":residents.club.reaction("kid")},
			{"choice":["I'll show you how.","Orla taught me."],"then":[
				[{"s":"kid","k":"Wait! I'll get my model."},{"call":func():flags.perry_wings=true}],
				[{"s":"kid","k":"I'm going to ask her for a lesson tomorrow."},{"call":func():flags.perry_wings=true}]]}])
		return
	if flags.has("perry_wings"):
		var greeting:="I've decided. I'm going to fly couriers too." if flags.perry_wings else "I've drawn your ship from memory. I made the wings a bit bigger."
		_say([{"s":"kid","k":greeting},{"choice":["Ask the flight instructor upstairs.","Can you keep an eye on my ship?"],"then":[
			[{"s":"kid","k":"Orla? She says I have to see over the panel first."}],
			[{"s":"kid","k":"Both eyes. Right up until you leave."}]]}])
		return
	_say([{"s": "kid", "k": "Is that your ship? On pad three? The one where the wings turn into a ring?"},
		{"choice": ["It is.", "Want to be a pilot?"], "then": [
			[{"s": "kid", "k": "Whoa. When I grow up I'm getting one with bigger wings."},{"call":func():flags.perry_wings=false}],
			[{"s": "kid", "k": "Mum says pilots never come home. I said that's okay, I'll bring home with me."},{"call":func():flags.perry_wings=true}]]}])

func _talk_asan() -> void:
	_say([{"s": "ctrl", "k": "Sena sent the buoy coordinates. We can open the night lane again. Good work." if residents.wins.has("sena") else "Dock control. You're the Kestrel. Nice landing. The flare out of the tunnel was a touch showy."},
		{"choice": ["How busy is the relay these days?", "Any trouble lately?", "I'll let you work."], "then": [
			[{"s": "ctrl", "k": "Nine hundred movements a day, once. Four hundred now. Ships go out to the colonies and the schedules come back empty."}],
			[{"s": "ctrl", "k": "Officially, no. Unofficially, two couriers overdue from the Tessaly run. Your Commander's been in this room a lot this week."}, {"call": func(): flags["lore_tessaly"] = true}],
			[{"s": "ctrl", "k": "Appreciated, Captain. Clear skies."}]]}])

func _talk_bram() -> void:
	if jobs.has("chapel") and flags.has("chapel_seen") and not jobs.chapel.done:
		_say([{"s": "bram", "k": "Well? Are the lights still on?"},
			{"choice": ["Still lit. Every window.", "You should go and see it yourself."], "then": [
				[{"s": "bram", "k": "Good. Somebody's still keeping it."}],
				[{"s": "bram", "k": "Ha. Maybe. Seven kilometres straight up, or twelve round the ring. Takes a long time at my age. Takes longer to want to."}]]},
			{"s": "bram", "k": "Here. My old flight patch. Pin it somewhere on your bridge. It's said more goodbyes than you have."},
			{"call": func(): flags["patch"] = true; _job_done("chapel", "Bram: the chapel's lights are still on")}])
		return
	_say([{"s": "bram", "k": "Sit, if you like. Best view on the relay: the whole ring over your head. Most people never look up. Too busy leaving."},
		{"choice": ["How long have you been here?", "What's that light on the far side?", "I should go."], "then": [
			[{"s": "bram", "k": "Flew couriers thirty years, ship time. A hundred and forty, station time. Everyone I flew for is a name on a wall now."}, {"s": "bram", "k": "So I sit up here and watch the new ones go."}],
			[{"s": "bram", "k": "The old chapel, straight up, on the far side. They built it facing the hollow before the ring was finished. Use the telescope and tell me if the lights are still on."}, {"call": func(): if not jobs.has("chapel"): _job("chapel", "Bram: find the far-side chapel through the terrace telescope")}],
			[{"s": "bram", "k": "They always should."}]]}])


# ================================================================== the ring city: trade canyon and terrace
func _lift_pt(id: String) -> Vector3:
	match id:
		"conc": return ri.pt.lift_conc
		"gal": return ri.pt.lift_gal
		"trade": return cy.pt.canyon_lift
		_: return cy.pt.terrace_lift

## 'Up' for someone standing at station-local p: toward the ring's axis (it's +y near the bottom).
func _up(p: Vector3) -> Vector3:
	var u := Vector3(0, Station.AY - p.y, 0) - Vector3(p.x, 0, 0)
	return (st.global_transform.basis * u.normalized()).normalized()

## A prop node placed in the ring frame (angle phi, height h above floor radius rf, axial z); children use its local axes.
func _ring_node(phi: float, rf: float, h: float, z: float) -> Node3D:
	var n := Node3D.new(); add_child(n)
	n.global_transform = st.global_transform * RingCity.Tf(phi, rf - h, z)
	return n

const Vendors=preload("res://scripts/shore_vendors.gd")

func _city_dressing(loading) -> void:
	var floor_r:=RingCity.TF-RingCity.PAVING
	_seed_stall = Vendors.seeds(_ring_node(4., RingCity.deck_r(4.,floor_r), 0., 455.))
	if loading: await loading.step()
	Vendors.skewers(_ring_node(-3.,RingCity.deck_r(-3.,floor_r),0.,405.))
	if loading: await loading.step()
	Vendors.flowers(_ring_node(3.5,RingCity.LF,0.,442.))
	var bench:=Vendors.bench()
	var finish:=Mats.sm("relay_prop",{"wear":.44})
	for b in [[-2.6,412.],[2.2,470.],[-4.4,452.]]:
		var bn:=_ring_node(b[0],RingCity.LF,0.,b[1])
		Kit.col_box(bn,Vector3(2.4,.12,.6),Vector3(0,.45,0))
		Kit.mi(bn,bench,finish).visibility_range_end=103.
	# the far-side chapel, built on the inner face facing the hollow: tiny from here, clear in the telescope
	var CH := Mats.solid(Color(0.85, 0.82, 0.76), 0.6, 0.0)
	var WIN := Mats.std(Color(0.5, 0.35, 0.15), 0.3, 0.0, Color(1.0, 0.76, 0.42), 4.0)
	var cn := Node3D.new(); add_child(cn)
	cn.global_transform = st.global_transform * Transform3D(Station.ring_basis(PI), Station.ring_at(PI, Station.R_IN - 2.0, 270.0))
	Kit.box(cn, Vector3(46.0, 16.0, 26.0), CH, Vector3(0, 8.0, 0), Vector3.ZERO, 0.3)
	Kit.box(cn, Vector3(46.0, 4.0, 18.0), CH, Vector3(0, 18.0, 0), Vector3.ZERO, 0.3)
	# Only the exposed belfry rises above the 20 m nave. The west wall
	# used to have two layers all the way down to the foundation.
	Kit.box(cn, Vector3(12.0, 14.0, 12.0), CH, Vector3(-17.0, 27.0, 0), Vector3.ZERO, 0.3)
	Kit.cyl(cn, 6.0, 30.0, CH, Vector3(-17.0, 49.0, 0), Vector3.ZERO, 8, 0.4)
	for k in 6:
		Kit.box(cn, Vector3(3.0, 8.0, 0.4), WIN, Vector3(-8.0 + k * 5.6, 8.0, 13.1), Vector3.ZERO, 0.0, false)
		Kit.box(cn, Vector3(3.0, 8.0, 0.4), WIN, Vector3(-8.0 + k * 5.6, 8.0, -13.1), Vector3.ZERO, 0.0, false)
	Kit.box(cn, Vector3(4.0, 10.0, 0.4), WIN, Vector3(-17.0, 26.0, 6.1), Vector3.ZERO, 0.0, false)
	Kit.mi(cn, Geo.sphere(1.6, 8), Mats.glow(Color(1.0, 0.8, 0.5), 8.0, 2), Vector3(-17.0, 65.0, 0))
	for k in 6:
		Kit.box(cn, Vector3(0.6, 3.0, 0.6), WIN, Vector3(-30.0 + k * 12.0, 1.5, 22.0), Vector3.ZERO, 0.0, false)
	cy.pt["chapel"] = Station.ring_at(PI, Station.R_IN - 30.0, 270.0)

func _city_npcs() -> void:
	var TF := RingCity.TF - RingCity.PAVING; var LF := RingCity.LF
	var A := func(phi: float, rf: float, z: float) -> Vector3: return S(RingCity.A(phi, RingCity.deck_r(phi, rf), z))
	# --- trade canyon
	_npc("pell", {"top": Color(0.35, 0.45, 0.25), "pants": Color(0.3, 0.25, 0.2), "hair": "short", "hair_col": Color(0.5, 0.35, 0.2), "height": 1.7, "coat": true, "skin": Color(0.6, 0.45, 0.35)},
		A.call(4.0, TF, 456.6), A.call(4.0, TF, 450.0), "idle")
	_talkable("pell", "pell", _talk_pell, 3.4)
	npcs.pell.it.pos = A.call(4.0, TF - 1.2, 453.6)
	_npc("hawker", {"top": Color(0.85, 0.85, 0.8), "pants": Color(0.2, 0.2, 0.22), "hair": "bun", "female": true, "hair_col": Color(0.1, 0.08, 0.06), "height": 1.62, "skin": Color(0.72, 0.55, 0.42)},
		A.call(-3.0, TF, 403.4), A.call(-3.0, TF, 410.0), "idle")
	_talkable("hawker", "hawker", _talk_hawker, 3.4)
	npcs.hawker.it.pos = A.call(-3.0, TF - 1.2, 406.4)
	npcs.hawker.bark = ["Skewers! Vat-lamb, real pepper! Eight credits!", "Hot off the grill, Captain. Well. Warm."]; npcs.hawker.spk = "hawker"
	var cloth := [Color(0.3, 0.32, 0.45), Color(0.6, 0.3, 0.2), Color(0.25, 0.4, 0.3), Color(0.55, 0.5, 0.42), Color(0.45, 0.18, 0.25), Color(0.2, 0.22, 0.25)]
	var groups := [[1.5, 362.0, 3, ["Line 3's running late again.", "My brother's ship got in. He's twenty-two. I'm forty. We had lunch."]],
		[-2.2, 498.0, 2, ["They've raised the dock fees. Again.", "Did you see the far-side sprinklers this morning? Silver curtains, the whole way up."]],
		[6.0, 380.0, 2, ["Courier! Any news from the outer colonies?", "Don't ask the courier. Couriers never know anything. They're always late."]],
		[-6.5, 470.0, 3, ["I sold my sister's letters to the archive. She'll read them in fifty years.", "Tram or lift? Tram. Always the tram. You see the whole street."]]]
	for gi in groups.size():
		var g: Array = groups[gi]
		var c: Vector3 = A.call(float(g[0]), TF, float(g[1]))
		for k in int(g[2]):
			var ang := k * TAU / float(g[2])
			# laid out on the slope of the deck segment they stand on
			var slope := Station.ring_basis(deg_to_rad(RingCity.STEP * roundf(float(g[0]) / RingCity.STEP)))
			var off := st.global_transform.basis * (slope * Vector3(cos(ang) * 0.9, 0, sin(ang) * 0.9))
			var id := "grp%d_%d" % [gi, k]
			_npc(id, {"top": cloth[(gi * 3 + k) % cloth.size()], "pants": Color(0.18, 0.18, 0.2), "hair": ["short", "bun", "long", "ponytail"][(gi + k) % 4], "female": (gi + k) % 2 == 1, "height": 1.62 + ((gi + k) % 4) * 0.06}, c + off, c, "talk" if k == 0 else "idle")
		npcs["grp%d_0" % gi].bark = g[3]; npcs["grp%d_0" % gi].spk = "local"
	# the tea house by the lift: one behind the counter, one at the cart, a few people between trams
	var tea := st.global_transform * preload("res://scripts/relay_market.gd").shop_frame()
	for g in [["teahand", Vector3(-1.2, 0.15, -0.75), Vector3(-1.4, 0, -6.0), "idle", {"top": Color(0.42, 0.1, 0.07), "pants": Color(0.16, 0.14, 0.13), "hair": "bun", "female": true, "hair_col": Color(0.2, 0.13, 0.08), "height": 1.66}],
			["teaporter", Vector3(-0.75, 0, 5.3), Vector3(-2.7, 0, 6.2), "idle", {"top": Color(0.62, 0.4, 0.12), "pants": Color(0.2, 0.2, 0.22), "hair": "short", "height": 1.78}],
			["teaguest0", Vector3(-3.3, 0, -3.15), Vector3(-1.3, 0, -1.0), "talk", {"top": cloth[3], "pants": Color(0.16, 0.17, 0.2), "hair": "short", "height": 1.76, "coat": true}],
			["teaguest1", Vector3(-4.55, 0, -7.0), Vector3(-3.2, 0, -6.1), "talk", {"top": cloth[0], "pants": Color(0.18, 0.18, 0.2), "hair": "long", "female": true, "height": 1.67}],
			["teaguest2", Vector3(-3.15, 0, -6.15), Vector3(-4.6, 0, -7.0), "idle", {"top": cloth[2], "pants": Color(0.22, 0.2, 0.18), "hair": "short", "height": 1.8, "backpack": true}],
			["teaguest3", Vector3(3.75, 0, -7.0), Vector3(3.1, 0, -5.6), "idle", {"top": cloth[4], "pants": Color(0.17, 0.17, 0.19), "hair": "ponytail", "female": true, "height": 1.7, "coat": true}]]:
		_npc(g[0], g[4], tea * g[1], tea * g[2], g[3])
		for part in npcs[g[0]].a.find_children("*", "GeometryInstance3D", true, false): (part as GeometryInstance3D).visibility_range_end = 110.0
	for wi in 6:
		var id2 := "walker%d" % wi
		var z: float = [350.0, 353.5, 492.0, 512.0, 416.0, 441.5][wi]
		var pts: Array = []
		for k in 5: pts.append(A.call(-9.0 + k * 4.5, TF, z + (k % 2) * 3.0))
		if wi % 2 == 1: pts.reverse()
		_npc(id2, {"top": cloth[wi % cloth.size()], "pants": Color(0.2, 0.2, 0.22), "hair": ["short", "long", "bun"][wi % 3], "female": wi % 2 == 0, "height": 1.65 + (wi % 3) * 0.06}, pts[0], pts[1], "walk")
		npcs[id2].route = pts; npcs[id2].spd = 1.25 + wi * 0.08
		npcs[id2].floor_r = TF
	# --- terrace
	_npc("ines", {"top": Color(0.85, 0.6, 0.65), "pants": Color(0.3, 0.35, 0.25), "female": true, "hair": "ponytail", "hair_col": Color(0.55, 0.25, 0.12), "height": 1.64, "skin": Color(0.78, 0.6, 0.5)},
		A.call(3.5, LF, 443.6), A.call(3.5, LF, 436.0), "idle")
	_talkable("ines", "ines", _talk_ines, 3.4)
	npcs.ines.it.pos = A.call(3.5, LF - 1.2, 440.4)
	_npc("tamsin", {"top": Color(0.25, 0.25, 0.28), "pants": Color(0.2, 0.2, 0.2), "female": true, "hair": "bun", "hair_col": Color(0.12, 0.1, 0.08), "height": 1.7, "skin": Color(0.45, 0.32, 0.25)},
		S(cy.pt.cafe) + _up(cy.pt.cafe) * 0.0, S(cy.pt.cafe + Vector3(0, 0, 6.0)), "idle")
	_talkable("tamsin", "tamsin", _talk_tamsin, 3.4)
	for b in [[-2.6, 412.0, "seat_a"], [-2.6, 412.0, "seat_b"], [2.2, 470.0, "seat_c"]]:
		var dx := -0.5 if str(b[2]) == "seat_a" else 0.5
		var bp: Vector3 = st.global_transform.basis * (RingCity.Tf(float(b[0]), LF, float(b[1])).basis * Vector3(dx, 0, 0))
		_npc(str(b[2]), {"top": cloth[str(b[2]).length() % 6], "pants": Color(0.2, 0.2, 0.25), "hair": "short" if str(b[2]) != "seat_b" else "long", "female": str(b[2]) == "seat_b", "height": 1.7}, A.call(float(b[0]), LF, float(b[1]) - 0.1) + bp, A.call(float(b[0]), LF, float(b[1]) - 6.0) + bp, "sit")
		npcs[str(b[2])].bark = ["We moved up from the docks when the twins were born. You can see the sky from here. Sort of.", "Every evening the far side lights up. Like living under a city of stars."]; npcs[str(b[2])].spk = "local"
	for ki in 2:
		var kp: Array = []
		for a in 6:
			var ang2 := a * TAU / 6.0 + ki * 0.5
			kp.append(A.call(-1.0 + cos(ang2) * 0.35, LF-.04, 455.0 + sin(ang2) * 9.0))
		_npc("tkid%d" % ki, {"top": [Color(0.9, 0.4, 0.2), Color(0.3, 0.7, 0.4)][ki], "pants": Color(0.2, 0.2, 0.3), "hair": "short", "height": 1.2}, kp[0], kp[1], "walk")
		npcs["tkid%d" % ki].route = kp; npcs["tkid%d" % ki].spd = 2.8
		npcs["tkid%d" % ki].floor_r = LF-.04
	var jp: Array = []
	for k in 5: jp.append(A.call(-5.5 + k * 2.75, LF, 427.5 + (k % 2) * 5.0))
	_npc("jogger", {"top": Color(0.2, 0.5, 0.8), "pants": Color(0.1, 0.1, 0.12), "hair": "ponytail", "female": true, "height": 1.68}, jp[0], jp[1], "walk")
	npcs.jogger.route = jp; npcs.jogger.spd = 3.2
	npcs.jogger.floor_r = LF-.1

func _talk_pell() -> void:
	if jobs.has("seeds") and not flags.has("seeds_got"):
		_say([{"s": "pell", "k": "Ines sent you? Her order's been sitting here a week. She paid half. Other half's thirty."},
			{"choice": ["Here's thirty.", "Ines says you still owe her for the tomato cuttings.", "Put it on the High Council's tab."], "then": [
				[{"call": func(): if _pay(30): _got_seeds()}, {"s": "pell", "k": "Pleasure. Tell her the moonbeans want shade."}],
				[{"s": "pell", "k": "...She remembered that? Fine. Fine! Take them. Tell her we're square."}, {"call": func(): _got_seeds()}],
				[{"s": "pell", "k": "Ha! The Council's never paid a seed bill in its life. Go on, take them. Mention me if they ever sprout something useful."}, {"call": func(): _got_seeds()}]]}])
		return
	_say([{"s": "pell", "k": "Seeds, cuttings, soil from six worlds. Seeds are the only cargo that arrives younger than it left."},
		{"choice": ["How's business?", "Just looking."], "then": [
			[{"s": "pell", "k": "Up on the terrace everyone wants a garden. Down here everyone wants to sell them one. The ring turns."}],
			[{"s": "pell", "k": "Look all you like. The moonbeans won't mind."}]]}])

func _got_seeds() -> void:
	flags["seeds_got"] = true
	jobs.seeds.text = "Ines: bring her seeds up to the terrace"; _refresh_side()
	game.sfx.play("select", -4.0, 1.3)

func _talk_hawker() -> void:
	_say([{"s": "hawker", "k": "Back for another? I've got a hot one this time." if flags.has("skewer") else "Skewer, Captain? Vat-lamb with real pepper. Eight credits."},
		{"choice": ["One, please. (8 cr)", "What's real pepper doing out here?", "No thanks."], "then": [
			[{"call": func(): if _pay(8): flags["skewer"] = true}, {"s": "hawker", "k": "Mind the drip."}],
			[{"s": "hawker", "k": "A courier brought a sack of it forty years ago. My grandmother planted every grain on the terrace. We're still eating that sack."}],
			[{"s": "hawker", "k": "Your nose disagrees, Captain."}]]}])

func _talk_ines() -> void:
	if flags.has("seeds_got") and not jobs.seeds.done:
		_say([{"s": "ines", "k": "You found Pell! And my moonbeans. Oh, they'll love the light by the east pond."},
			{"choice": ["Glad to help.", "Could I take a cutting for my ship?", "Forty credits for the trip would be nice."], "then": [
				[{"s": "ines", "k": "Then come back in a season and see them. Well. A season for me. Ten years for you, probably."}],
				[{"s": "ines", "k": "A courier with a garden! Here: a little ring-fern. It likes the dark and it doesn't mind waiting. Like you."}, {"call": func(): flags["plant"] = true}],
				[{"s": "ines", "k": "Fair's fair. Forty."}, {"call": func(): _earn(40)}]]},
			{"call": func(): _job_done("seeds", "Ines: seeds delivered to the terrace")}])
		return
	if jobs.has("seeds"):
		if jobs.seeds.done:
			_say([{"s":"ines","k":"Your moonbeans have their first leaves. I put them by the pond where the shade lasts longest."}])
			return
		_say([{"s": "ines", "k": "Pell's stall, in the canyon market. Green awning. He'll grumble. Let him."}])
		return
	_say([{"s": "ines", "k": "Careful of the borders, Captain, they've just come up. Are you new to the terrace?"},
		{"choice": ["Do you need a hand with anything?", "What's it like, living up here?", "Lovely flowers."], "then": [
			[{"s": "ines", "k": "Would you? My seed order's stuck at Pell's stall down in the trade canyon. Take the lift down; it's the green awning."}, {"call": func(): _job("seeds", "Ines: collect her seed order from Pell (trade canyon)")}],
			[{"s": "ines", "k": "You get used to it. Up is the far side. Down is the docks. The sun comes round every ninety minutes through the glass."}, {"s": "ines", "k": "And everybody you love is either here, or decades away."}],
			[{"s": "ines", "k": "They grow quicker under spin-light. Everything does, except people."}]]}])

func _talk_tamsin() -> void:
	_say([{"s": "tamsin", "k": "Rhea says you beat her on Cherry Walk. I haven't seen her run that hard in years." if residents.wins.has("jogger") else "Coffee? Best view on the inner ring, worst prices on the outer."},
		{"choice": ["A coffee. (5 cr)", "Is it always this busy?", "Just admiring the view."], "then": [
			[{"call": func(): if _pay(5): game.sfx.play("hiss", -12.0, 1.5)}, {"s": "tamsin", "k": "Sit by the glass. When a shuttle goes over, make a wish. Everyone does."}],
			[{"s": "tamsin", "k": "Shift change at the docks. Two thousand people come up the lifts at once and all of them want oat milk."}],
			[{"s": "tamsin", "k": "Look straight up and wave. Somebody on the far side's probably waving back."}]]}])

# ================================================================== the relay: things
func _station_interactables() -> void:
	# lifts: concourse, control gallery, trade canyon, residential terrace
	for lid in Lift.IDS:
		var lp: Vector3 = lift.call_point(lid)
		lift.call_buttons.append(ch.add_use(S(lp) + _up(lp) * 1.2, func(): return "Call the lift", func(): _lift(lid), 3.2))
	# relay directory in the concourse
	ch.add_use(S(ri.pt.info + Vector3(0, 1.4, 0)), func(): return "Relay directory (set a waypoint)", _directory, 2.4)
	# jobs board
	ch.add_use(S(ri.pt.jobs + Vector3(0, 1.6, 0)), func(): return "Read the jobs board", func():
		_say([{"s": "", "k": "Jobs board: a lost manifest near pad 5 (ask the Dock Chief), a stranded tea crate on pad 1 (the Last Light), an old pilot seeking a listener (residential terrace), a florist's seed order stuck in the canyon market (Ines, terrace), six archive terminals (history society)."}]), 3.0)
	# archive terminals
	var hp := Vector3(-34.0, -205.0, 222.5)
	ri._terminal(hp + Vector3(0, 0, -1.2), 0.0)
	ri.pt["arch_hangar"] = hp
	ri.pt["arch_obs"] = RingCity.A(-1.4, RingCity.LF, RingCity.PZ0 + 2.0)
	ri._terminal(ri.pt["arch_obs"] + Vector3(0, 0, -1.0), 0.0)
	for lid in [["hangar", "arch_hangar"], ["conc", "arch_conc"], ["bar", "arch_bar"], ["gal", "arch_gal"], ["obs", "arch_obs"]]:
		var id: String = lid[0]
		ch.add_use(S(ri.pt[lid[1]] + Vector3(0, 1.3, 0)), func(): return "Read archive terminal" + (" (read)" if logs.has(id) else ""), func():
			if not logs.has(id): _read_log(id, true)
			else: _say([{"s": "log", "k": LOG_TEXT[id][0]}, {"s": "log", "k": LOG_TEXT[id][1]}]), 2.2)
	# telescope
	ch.add_use(S(cy.pt.telescope + Vector3(0, 1.4, 0)), func(): return "Look through the telescope", _telescope, 2.4)
	# Vasquez's manifest, blinking by pad 5's crates
	var mp := S(Vector3(-118.0, -204.75, 268.0))
	var pad := Kit.box(self, Vector3(0.3, 0.04, 0.22), Mats.solid(Color(0.1, 0.1, 0.12), 0.4, 0.4), Vector3.ZERO, Vector3.ZERO, 0.01)
	pad.global_position = mp
	var blink:=Hardware.manifest(pad)
	var bl := OmniLight3D.new(); bl.light_color = Color(0.35, 0.8, 1.0); bl.light_energy = 0.8; bl.omni_range = 2.5; bl.light_cull_mask = 0xFFFFF & ~4; pad.add_child(bl)
	pad.set_meta("blink", [blink, bl])
	flags["manifest_node"] = pad
	ch.add_use(mp + Vector3(0, 0.4, 0), func(): return "Pick up the blinking datapad" if not flags.has("manifest_found") else "", func():
		if flags.has("manifest_found"): return
		flags["manifest_found"] = true
		pad.visible = false
		game.sfx.play("select", -4.0, 1.3)
		if not jobs.has("manifest"): _job("manifest", "Return the datapad to Dock Chief Vasquez")
		else: jobs.manifest.text = "Dock Chief: return the manifest to Vasquez"; _refresh_side()
		_bark("cap", "A cargo manifest. Pad 3's Dock Chief will want this."), 2.0)

func _read_log(id: String, show := true) -> void:
	logs[id] = true
	game.sfx.play("scan", -8.0, 1.2)
	var n := logs.size()
	jobs.archive.text = "Relay archive: %d / 6 terminals read" % n
	if n >= 6: _job_done("archive", "Relay archive: all 6 read")
	_refresh_side()
	if show:
		var seq := [{"s": "log", "k": LOG_TEXT[id][0]}, {"s": "log", "k": LOG_TEXT[id][1]}]
		if n >= 6: seq.append({"s": "orin", "k": "That's all six. The history society will want your autograph, Captain. They'll have to wait a few decades."})
		_say(seq)
	if flags.has("chart"): _mark_next_log()

func _mark_next_log() -> void:
	var best = null; var bd := 1e12
	var pp: Vector3 = _player().global_position if _player() else S(Station.PAD3)
	for lid in [["hangar", "arch_hangar"], ["conc", "arch_conc"], ["bar", "arch_bar"], ["gal", "arch_gal"], ["obs", "arch_obs"]]:
		if logs.has(lid[0]) or not ri.pt.has(lid[1]): continue
		var wp := S(ri.pt[lid[1]])
		if wp.distance_to(pp) < bd: bd = wp.distance_to(pp); best = wp
	if best == null and not logs.has("cap"): best = V(4.4, 16.0, 5.0)
	if best != null and ch.step >= 3: hud.marker = {"pos": best + Vector3(0, 2.0, 0), "label": "Archive", "dist": true}

func _directory() -> void:
	var dests := [["Dock Chief Vasquez (hangar)", S(Station.PAD3 + Vector3(-34.0, 2.5, -4.0))], ["Concourse & customs", S(ri.pt.door_conc + Vector3(0, 2.5, 0))],
		["The Last Light (cantina)", S(ri.pt.cantina + Vector3(0, 2.5, 0))], ["Market row", S(ri.pt.stall_front_0 + Vector3(0, 2.5, 0))],
		["Lifts: gallery, trade canyon, terrace", S(ri.pt.lift_conc + Vector3(0, 2.5, 0))], ["Your ship's ramp", vessel.to_global(vessel.spawn_ramp) + Vector3(0, 2.0, 0)]]
	var names := []; var branches := []
	for d in dests:
		names.append(d[0])
		var dp: Vector3 = d[1]; var dn: String = d[0]
		branches.append([{"call": func(): hud.marker = {"pos": dp, "label": dn, "dist": true}; game.sfx.play("select", -6.0, 1.2)}])
	names.append("Station rooms  /  D0 + D1")
	branches.append([ri.wing.directory()])
	_say([{"s": "orin", "k": "Relay directory. Where to?"}, {"choice": names, "then": branches}])

func _lift(from: String) -> void:
	if lift_busy: return
	var selection := [""]
	var names := []; var branches := []
	var all := []
	for i in Lift.IDS.size():all.append([Lift.IDS[i],Lift.L.label(i)])
	for d in all:
		if d[0] == from: continue
		names.append(d[1])
		var to: String = d[0]
		branches.append([{"call": func(): selection[0]=to}])
	names.append("Stay here"); branches.append([])
	_say([{"choice": names, "then": branches}],func():
		if selection[0]!="": lift.start(from,selection[0]))

func _telescope() -> void:
	if tele_t >= 0.0: return
	tele_cam = Camera3D.new(); add_child(tele_cam)
	tele_cam.global_position = S(cy.pt.telescope + Vector3(0, 1.9, 0.0))
	tele_cam.fov = 6.0; tele_cam.far = 200000.0
	tele_cam.look_at(S(cy.pt.chapel), st.global_transform.basis * Vector3.FORWARD)
	tele_cam.current = true
	hud.letterbox_target = 1.0
	tele_t = 0.0
	game.sfx.play("servo", -10.0, 1.4)

# ================================================================== carrying things
func _spawn_tea() -> void:
	if flags.has("tea_node"): return
	var c := Node3D.new(); add_child(c)
	c.global_position = S(Vector3(-66.0, -204.8, 552.0))
	Hardware.tea_case(c)
	flags["tea_node"] = c
	var it = ch.add_use(c.global_position + Vector3(0, 0.6, 0), func(): return "Pick up the tea crate" if carry == null else "", func():
		if carry != null: return
		_pick_up(c, "tea"), 2.0)
	c.set_meta("it", it)

func _pick_up(n: Node3D, kind: String) -> void:
	var p := _player() as PlayerTP
	if p == null: return
	if lift_busy: return
	carry = n; carry_kind = kind
	var it = n.get_meta("it", null)
	if it: it.on = false
	for sb in n.find_children("*", "StaticBody3D", true, false): (sb as StaticBody3D).collision_layer = 0
	n.reparent(p.actor)
	n.position = Vector3(0, 0.55, 0.55); n.rotation = Vector3.ZERO
	p.set_meta("run0", p.run); p.run = p.jog * 0.8; p.jog = p.jog * 0.8
	game.sfx.play("step_metal", -2.0, 0.7)
	drop_it = ch.add_use(p.global_position, func(): return "Put the crate down", func(): _drop(false), 1.0)
	_bark("cap", "Heavier than it looks.")

## A crate must have a level support under all four corners and an empty
## footprint. Do this before detaching it, so a rejected drop keeps the
## player's carry state and the F prompt intact.
func _crate_placement(p:PlayerTP) -> Variant:
	if not p.is_on_floor() or p.mantle_t>=0. or lift_busy:return null
	var space:=p.get_world_3d().direct_space_state
	var turn:=Basis(Vector3.UP,p.actor.global_rotation.y)
	var base:=p.global_position+turn.z*1.04
	var local:=st.to_local(base)
	if st.service.on_track(local):return null
	for pad in ops.PADS:
		if local.distance_to(pad)<4.65:return null
	for stop in lift.stops:
		if local.distance_to(stop)<4.2:return null
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.52,base+Vector3.UP*.52,1,[p.get_rid()])
	if not space.intersect_ray(ray).is_empty():return null
	var height:float=-INF
	var low:float=INF
	for corner in [Vector3.ZERO,Vector3(.46,0,.32),Vector3(-.46,0,.32),Vector3(.46,0,-.32),Vector3(-.46,0,-.32)]:
		ray.from=base+turn*corner+Vector3.UP*.27
		ray.to=ray.from-Vector3.UP*.58
		var hit:=space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y<.99 or hit.collider is AnimatableBody3D:return null
		height=maxf(height,hit.position.y)
		low=minf(low,hit.position.y)
	if height-low>.059:return null
	base.y=height+.006
	var query:=PhysicsShapeQueryParameters3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(1.04,.7,.74)
	query.shape=box
	query.transform=Transform3D(turn,base+Vector3.UP*.36)
	if not space.intersect_shape(query,1).is_empty():return null
	return Transform3D(turn,base)

func _drop(delivered: bool) -> void:
	var p := _player() as PlayerTP
	if carry == null: return
	var placement:Variant=null
	if not delivered:
		if not p:return
		placement=_crate_placement(p)
		if placement==null:
			hud.show_hint("Find a clear, level spot for the crate.",2.)
			return
	if drop_it: drop_it.on = false; drop_it = null
	if p:
		p.jog = 4.6; p.run = float(p.get_meta("run0", 7.8))
	var n := carry
	carry = null
	var kind := carry_kind; carry_kind = ""
	if delivered:
		n.reparent(self)
		n.global_position = S(ri.pt.bar_front + Vector3(-1.9, 1.2, 1.5))
		return
	n.reparent(self)
	n.global_transform = placement
	for sb in n.find_children("*", "StaticBody3D", true, false): (sb as StaticBody3D).collision_layer = 1
	var it = n.get_meta("it", null)
	if it:
		it.pos = n.global_position + Vector3(0, 0.6, 0); it.on = true
	game.sfx.play("thud", -8.0, 1.4)

# ================================================================== per frame
func tick(delta: float) -> void:
	if ops.phase not in ["idle","recall"]:
		game.sfx.station(self, ch.pl, Vector3.ZERO)
		ops.tick(delta)
		return
	talk_cd = maxf(0.0, talk_cd - delta)
	arch_cd = maxf(0.0, arch_cd - delta)
	var p := _player()
	var lp := st.to_local(p.global_position) if p else Vector3(0, -9999, 0)
	if p:
		explore.tick(delta,p,lp)
		cy.blocks.tick(delta,p,lp)
		traffic.tick(delta,p,lp)
		game.sfx.station(self,p,lp)
		cy.routes.tick(delta,p,lp)
		cy.districts.tick(delta,p,lp)
		if not explore.line.ride.is_empty():return
	ri.tick(delta, lp, p != null)
	_ship_doors(delta, p)
	_npcs(delta, p)
	if p:residents.tick(delta,p,lp)
	# blinking manifest
	var mn = flags.get("manifest_node", null)
	if mn and is_instance_valid(mn) and (mn as Node3D).visible:
		var on := fmod(ch.t * 1.4, 1.0) < 0.35
		var bb: Array = (mn as Node).get_meta("blink")
		(bb[0] as Node3D).visible = on; (bb[1] as Light3D).visible = on
	if p == null: return
	if drop_it: drop_it.pos = p.global_position + Vector3(0, 0.9, 0)
	if lift_busy: return
	lift.update_calls(lp)
	# carrying the tea into the Last Light hands it over
	if carry_kind == "tea" and lp.distance_to(ri.pt.bar_front) < 3.2 and not ch.busy and not hud.dialogue_active():
		_deliver_tea()
	# customs arches: walking through one runs a scan; the first time the officer stops you
	if arch_cd <= 0.0:
		for a in ri.arches:
			var ap: Vector3 = a.at
			if absf(lp.z - ap.z) < 0.5 and absf(lp.x - ap.x) < 2.0 and absf(lp.y - ap.y) < 2.0:
				a.t = 1.0; arch_cd = 1.5
				game.sfx.play("scan", -6.0, 1.0)
				if not flags.has("customs") and not ch.busy: _customs_stop()
	_areas(lp, p)
	ops.nearby(lp)
	# ORIN's coolant job: offered the first time you walk into engineering
	var vl := vessel.to_local(p.global_position)
	if not jobs.has("coolant") and vl.y < 3.0 and vl.y > -0.5 and vl.z > -1.0 and vl.z < 16.0 and absf(vl.x) < 4.6 and not ch.busy:
		_job("coolant", "ORIN: reseat the two coolant valves in engineering")
		_say([{"s": "orin", "k": "While you're down here, Captain: coolant loop B is drifting. Two valves, either side of engineering. Give each a good hold for me?"}])
	# telescope view
	if tele_t >= 0.0:
		tele_t += delta
		if tele_cam:
			tele_cam.fov = lerpf(6.0, 1.4, clampf(tele_t / 6.0, 0.0, 1.0))
		if tele_t > 6.5:
			tele_t = -1.0
			if tele_cam: tele_cam.queue_free(); tele_cam = null
			var pc := p as PlayerTP
			if pc: pc.cam.current = true
			hud.letterbox_target = 0.0
			flags["chapel_seen"] = true
			if jobs.has("chapel") and not jobs.chapel.done: _bark("cap", "The chapel windows are lit. Bram will want to hear.")
			else: _bark("cap", "A tiny lit chapel at the hub of the wheel, three kilometres away.")

func _ship_doors(delta: float, p: Node3D) -> void:
	var pl_local := vessel.model.to_local(p.global_position) if p else Vector3(0, -999, 0)
	for d in ship_doors:
		# Allow a sprinting capsule time to clear the moving leaf. Keep the
		# sensor on this deck and leave a dead band for threshold turns.
		var offset: Vector3 = pl_local - d.at
		var reach := 3.5 if d.k > 0.0 else 2.95
		var near := absf(offset.y) < 1.95 and Vector2(offset.x,offset.z).length() < reach
		var want := 1.0 if near and d.locked == "" else 0.0
		var k: float = move_toward(d.k, want, delta * 3.2)
		if k != d.k:
			if want > 0.5 and d.k == 0.0: game.sfx.play("door", -9., 1.28)
			elif want < 0.5 and d.k == 1.0: game.sfx.play("hiss", -12., 1.2)
			d.k = k
			var e := k * k * (3.0 - 2.0 * k)
			for lf in d.leaves: (lf[0] as Node3D).position = (lf[1] as Vector3).lerp(lf[2], e)
		if d.stripe and d.locked == "":
			(d.stripe as StandardMaterial3D).emission = Color(0.4, 1.0, 0.55) if d.k > 0.5 else Color(0.4, 0.9, 1.0)
	var view := get_viewport().get_camera_3d()
	if view and vessel.living: vessel.living.view(vessel.model.to_local(view.global_position), ship_doors)

func _npcs(delta: float, p: Node3D) -> void:
	for id in npcs:
		var n: Dictionary = npcs[id]
		var a: Actor = n.a
		if not is_instance_valid(a): continue
		if a.incapacitated() or a.stagger>0. or residents.occupied(id):continue
		# walkers follow their routes, pausing now and then, and stop to face you when you're close
		if not n.route.is_empty():
			var close := p != null and p.global_position.distance_to(a.global_position) < 2.2
			if n.wait > 0.0 or close:
				n.wait = maxf(0.0, float(n.wait) - delta)
				a.state = "idle"; a.speed = 0.0
				if close: _face(a, p.global_position)
			else:
				var tgt: Vector3 = n.route[n.i]
				var to := tgt - a.global_position; to.y = 0.0
				if to.length() < 0.6:
					n.i = (int(n.i) + 1) % n.route.size()
					if id in ["rook","nima","cass","jogger"]:n.wait=randf_range(4.,7.)
					elif randf() < 0.3: n.wait = randf_range(1.5, 4.0)
				else:
					a.state = "walk"; a.speed = n.spd
					a.global_position += to.normalized() * float(n.spd) * delta
					# the street curves: a route laid along the ring climbs 47 m by nine degrees, so stay on its floor
					if float(n.floor_r) > 0.0:
						var ap := st.to_local(a.global_position)
						var phi := atan2(ap.x, Station.AY - ap.y)
						ap.y = Station.AY - RingCity.deck_r(rad_to_deg(phi), float(n.floor_r)) * cos(phi)
						a.global_position = S(ap)
					var want := atan2(-to.x, -to.z)
					a.global_rotation.y = lerp_angle(a.global_rotation.y, want, clampf(delta * 6.0, 0.0, 1.0))
			if n.it: n.it.pos = a.global_position + Vector3(0, 1.2, 0)
		# a passing remark when you walk by someone with something to say
		if not n.bark.is_empty() and p and not ch.busy and not residents.racing():
			n.bark_t = maxf(0.0, float(n.bark_t) - delta)
			if n.bark_t <= 0.0 and p.global_position.distance_to(a.global_position) < 3.5 and not hud.dialogue_active():
				var lines: Array = n.bark
				if residents.bark(id,n,lines): n.bark_t = 45.0

func _areas(lp: Vector3, p: Node3D) -> void:
	var here := ""
	if cy.zone_of(lp)=="transfer":return
	if absf(lp.x) < RelayInteriors.CX and lp.z > RelayInteriors.CZ0 and lp.z < RelayInteriors.CZ1 and lp.y < -180.0 and lp.y > -207.0:
		here = "cantina" if lp.x < -28.0 and lp.z > 136.0 and lp.z < 188.0 else ("market" if lp.x > 30.0 else "concourse")
	elif lp.y > Station.GAL_Y - 1.0 and lp.y < RelayInteriors.GY1 and lp.z > RelayInteriors.GZ0 and lp.z < Station.HALL_Z0:
		here = "gallery"
	elif cy.zone_of(lp) == "canyon":
		here = "canyon"
	elif cy.zone_of(lp) == "terrace":
		var deck:=cy.residential_deck(lp)
		if deck>3:
			var id:String=Lift.IDS[deck]
			if not areas.has(id):
				areas[id]=true
				var district=cy.districts
				hud.show_hint(Lift.L.label(deck)+"    ·    "+district.SITES[deck-4][0]+"    /    "+district.GAMES[deck-4]+"    [N]  Map",4.5)
			return
		here="terrace"
	elif absf(lp.x) < Station.HALL_X and lp.z > Station.HALL_Z0 and lp.z < Station.HALL_Z1 and lp.y < -150.0 and vessel.to_local(p.global_position).length() > 40.0:
		here = "hangar"
	if here == "" or areas.has(here): return
	areas[here] = true
	var names := {"hangar": "DOCK 3 HANGAR  ·  six pads, cranes and the dock crew", "concourse": "THE CONCOURSE  ·  customs, market, lifts", "cantina": "THE LAST LIGHT  ·  cantina",
		"market": "MARKET ROW  ·  curios, noodles, parts, charts", "gallery": "DOCK CONTROL GALLERY",
		"canyon": "THE TRADE CANYON  ·  middle ring  ·  markets, trams, sky traffic", "terrace": "R3  CEDAR RISE  ·  inner ring  ·  homes and park under the glass; the far side overhead"}
	hud.show_hint("◆  " + str(names[here])+"    [N]  Map + people", 5.0)
	game.sfx.play("select", -10.0, 0.8)

## Lines ORIN adds on the way out, depending on what happened ashore.
func departure_lines() -> Array:
	var out := []
	if residents and residents.mail==4:
		out.append({"s":"orin","k":"Ada just sent over a sketch of the old pier. I know that coastline." if residents.shared else "One last receipt from Nell. Delivered by hand. No copy retained."})
	if flags.has("customs_rude"):
		out.append({"s": "orin", "k": "Customs filed a courtesy complaint. Twenty credits. I paid it. You're welcome."})
		credits -= 20
	if flags.has("patch"): out.append({"s": "orin", "k": "Bram's patch is pinned above the console. It suits the place."})
	if flags.has("plant"): out.append({"s": "orin", "k": "I've moved Ines's fern under the nav table lamp. It's the first thing aboard that's younger than me."})
	if flags.has("globe"): out.append({"s": "orin", "k": "And the snow globe is on the dash. If it falls during the jump, that's on you."})
	if flags.has("lore_hale"): out.append({"s": "cap", "k": "Hale asked them to stop lighting the lamp for her last captain. I wonder if anyone will light one for me."})
	return out

# ================================================================== test hook (test=... sltest=all)
func test_lift(to: String) -> void:
	var from := lift.nearest(_player().global_position)
	if from==to: from="conc" if to!="conc" else "gal"
	await _go(S(lift.call_point(from)+Vector3(0,.07,1.65)))
	lift.start(from,to)
	await _idle()

func _idle() -> void:
	var n := 0
	while (ch.busy or hud.dialogue_active() or lift_busy or tele_t >= 0.0) and n < 600:
		await get_tree().create_timer(0.25).timeout; n += 1

func _go(p: Vector3) -> void:
	var pl := _player()
	if pl: pl.global_position = p; (pl as CharacterBody3D).velocity = Vector3.ZERO
	await get_tree().create_timer(0.6).timeout

func selftest(what: String) -> void:
	await get_tree().create_timer(1.0).timeout
	if what == "tlights":
		await test_lift("home"); await get_tree().create_timer(2.0).timeout
		var cam := get_viewport().get_camera_3d()
		print("TL zone=", cy.zone, " cam_local=", st.to_local(cam.global_position), " tsun=", cy.terrace_sun.light_energy, " vis=", cy.terrace_sun.is_visible_in_tree(), " tfill=", cy.terrace_fill.light_energy)
		var n := 0
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			n += 1; print("  DL ", l.get_path(), " e=", (l as Light3D).light_energy, " vis=", (l as Node3D).is_visible_in_tree())
		get_tree().quit(); return
	if what == "sun":
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			var dl := l as DirectionalLight3D
			if not dl.is_visible_in_tree(): continue
			var to_sun := -dl.global_transform.basis.z
			print("SUN ", dl.name, " e=", dl.light_energy, " to_sun(station local)=", (st.global_transform.basis.orthonormalized().inverse() * to_sun).snapped(Vector3.ONE * 0.001))
		get_tree().quit(); return
	if what == "npcs":
		for id in npcs:
			var a: Actor = npcs[id].a
			print("NPC ", id, " in_tree=", a.is_inside_tree(), " vis=", a.is_visible_in_tree(), " st=", st.to_local(a.global_position).snapped(Vector3.ONE * 0.1), " kids=", a.get_child_count(), " meshes=", a.find_children("*", "MeshInstance3D", true, false).size())
		var ja: Actor = npcs.juno.a
		for m in ja.find_children("*", "MeshInstance3D", true, false).slice(0, 4):
			var mm := m as MeshInstance3D
			print("  juno mesh ", mm.name, " gpos=", st.to_local(mm.global_position).snapped(Vector3.ONE * 0.01), " scale=", mm.global_transform.basis.get_scale(), " layers=", mm.layers, " vr=", mm.visibility_range_end, " aabb=", mm.get_aabb().size)
		print("  juno basis scale ", ja.global_transform.basis.get_scale(), " body ", ja.body.position, ja.body.scale)
		print("SHORE vis=", is_visible_in_tree(), " parent=", get_parent().name, " ", get_parent().get_class())
		get_tree().quit(); return
	var errs := []
	var chk := func(cond: bool, msg: String): if not cond: errs.append(msg)
	# ship: doors open when walked up to, armory stays shut
	await _go(V(0.0, -9.5, 4.1))
	await get_tree().create_timer(1.0).timeout
	var opened := 0
	for d in ship_doors: if d.k > 0.9: opened += 1
	chk.call(opened == 1, "corridor at medbay/armory: expected exactly 1 open door (armory locked), got %d" % opened)
	_cycle_lights(); _cycle_lights(); _cycle_lights()
	chk.call(light_mode == 0, "light cycle")
	# coolant job
	await _go(V(0.0, -8.0, 0.1)); await _idle()
	chk.call(jobs.has("coolant"), "coolant job offered in engineering")
	flags["valve_-1"] = true; flags["valve_1"] = true; _job_done("coolant")
	# station people & choices (test mode auto-picks the first option)
	await _go(S(Station.PAD3 + Vector3(-31.0, 0.3, -4.0)))
	_talk_vasquez(); await _idle()
	chk.call(jobs.has("manifest"), "Vasquez offers the manifest job")
	await _go(S(Vector3(-118.0, -204.5, 270.0)))
	for it in ch.interactables:
		if it.has("label_fn") and str((it.label_fn as Callable).call()).begins_with("Pick up the blinking"): it.cb.call()
	chk.call(flags.has("manifest_found"), "manifest pickup")
	await _go(S(Station.PAD3 + Vector3(-31.0, 0.3, -4.0)))
	_talk_vasquez(); await _idle()
	chk.call(jobs.manifest.done and flags.has("vas_friend"), "manifest returned (free)")
	# walk through the concourse door and a customs arch
	await _go(S(Vector3(0.0, -204.5, 220.0)))
	await get_tree().create_timer(1.5).timeout
	chk.call(ri.doors.size() > 0 and float(ri.doors[0].get("k", 1.0)) > 0.5, "hall door opens for the player")
	await _go(S(Vector3(0.0, -204.5, 196.0)))
	await get_tree().create_timer(0.5).timeout; await _idle()
	chk.call(flags.has("customs"), "customs stop at the arch")
	# cantina: Juno, the tea job, carrying
	await _go(S(ri.pt.bar_front + Vector3(1.0, 0.3, 0)))
	_talk_juno(); await _idle()
	_talk_juno(); await _idle()   # first option = coffee
	var c0 := credits
	flags.erase("juno_met")
	_say([{"choice": ["x"], "then": [_tea_branch()]}]); await _idle()
	chk.call(jobs.has("tea") and flags.has("tea_node"), "tea job + crate spawned")
	await _go((flags.tea_node as Node3D).global_position + Vector3(1.0, 0.3, 0))
	_pick_up(flags.tea_node, "tea")
	chk.call(carry_kind == "tea", "carrying tea")
	await _go(S(ri.pt.bar_front + Vector3(1.0, 0.3, 0)))
	await get_tree().create_timer(0.6).timeout; await _idle()
	chk.call(jobs.tea.done and carry == null and flags.has("juno_friend"), "tea delivered")
	# market and archive
	await _go(S(ri.pt.stall_front_0 + Vector3(-1.0, 0.3, 0)))
	_talk_gido(); await _idle()
	chk.call(flags.has("globe") and credits == c0 - 40, "bought globe (%d -> %d)" % [c0, credits])
	for id in ["hangar", "conc", "bar"]: _read_log(id, false)
	# lifts: up to the gallery, then the observation deck
	await test_lift("gal"); await get_tree().create_timer(0.8).timeout
	var lp := st.to_local(_player().global_position)
	chk.call(absf(lp.y - Station.GAL_Y) < 1.5, "lift to gallery (y %.1f)" % lp.y)
	_talk_asan(); await _idle()
	_read_log("gal", false)
	# up to the residential terrace: Ines asks for seeds (test mode picks the first option)
	await test_lift("home"); await get_tree().create_timer(0.8).timeout
	lp = st.to_local(_player().global_position)
	chk.call(cy.zone_of(lp) == "terrace", "lift to terrace (y %.1f, zone %s)" % [lp.y, cy.zone_of(lp)])
	var y1 := _player().global_position.y
	await get_tree().create_timer(1.5).timeout
	chk.call(absf(_player().global_position.y - y1) < 0.6, "terrace floor holds the player (dy %.2f)" % (_player().global_position.y - y1))
	_talk_ines(); await _idle()
	chk.call(jobs.has("seeds"), "Ines offers the seeds job")
	_read_log("obs", false)
	# down to the canyon market: Pell, then back up
	await test_lift("trade"); await get_tree().create_timer(0.8).timeout
	lp = st.to_local(_player().global_position)
	chk.call(cy.zone_of(lp) == "canyon", "lift to canyon (y %.1f, zone %s)" % [lp.y, cy.zone_of(lp)])
	var y2 := _player().global_position.y
	await get_tree().create_timer(1.5).timeout
	chk.call(absf(_player().global_position.y - y2) < 0.6, "canyon floor holds the player (dy %.2f)" % (_player().global_position.y - y2))
	# walk the street a little: a few metres along the curve must stay on the floor
	var pl0 := _player() as PlayerTP
	await _go(S(RingCity.A(6.0, RingCity.TF - 0.3, 440.0)))
	await get_tree().create_timer(1.2).timeout
	var lp6 := st.to_local(_player().global_position)
	chk.call(cy.zone_of(lp6) == "canyon" and Vector2(lp6.x, lp6.y - Station.AY).length() < RingCity.TF + 0.5, "canyon floor at 6 deg holds")
	var c1 := credits
	_talk_pell(); await _idle()
	chk.call(flags.has("seeds_got") and credits == c1 - 30, "Pell hands over the seeds")
	_talk_hawker(); await _idle()
	await test_lift("home"); await get_tree().create_timer(0.8).timeout
	_talk_ines(); await _idle()
	chk.call(jobs.seeds.done, "seeds delivered")
	flags.erase("chapel_seen")
	_say([{"choice": ["x"], "then": [[{"call": func(): _job("chapel", "Bram: find the far-side chapel through the terrace telescope")}]]}]); await _idle()
	_telescope(); await _idle()
	_talk_bram(); await _idle()
	chk.call(jobs.chapel.done and flags.has("patch"), "Bram's chapel job")
	_talk_tamsin(); await _idle()
	_read_log("cap", false)
	chk.call(jobs.archive.done, "all 6 archive logs")
	await test_lift("conc"); await get_tree().create_timer(0.8).timeout
	lp = st.to_local(_player().global_position)
	chk.call(lp.y < -195.0, "lift back to the concourse")
	print("SHORE jobs=", jobs.keys(), " credits=", credits, " flags=", flags.keys().filter(func(k): return not str(k).ends_with("node")))
	print("SHORE OK" if errs.is_empty() else "SHORE FAIL " + str(errs))
	if DisplayServer.get_name() == "headless":
		# Release the active audio players before the headless audio driver shuts down.
		var tree := get_tree()
		for player in game.sfx.get_children():
			if player is AudioStreamPlayer:
				player.stop()
				player.stream = null
		tree.create_timer(.5).timeout.connect(tree.quit.bind(0 if errs.is_empty() else 1))
		game.queue_free()
