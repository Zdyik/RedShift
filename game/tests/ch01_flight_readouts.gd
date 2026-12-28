extends SceneTree
## Run with --fixed-fps 60 --script res://tests/ch01_flight_readouts.gd
## This test needs the renderer. It checks texture changes separately from
## canvas redraws so a moving shader cannot accidentally become a still image.

const Displays = preload("res://scripts/flight_displays.gd")
var screens := {}
var draws := {}
var data := {"speed": 0.0, "throttle": 0.0, "power": [0.5, 0.5, 0.2, 0.1]}
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failed = true

func panel(kind: String, px: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = px
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var m: Mfd = Mfd.new() if kind in ["power", "comms"] else Displays.new()
	m.kind = kind
	m.size = Vector2(px)
	m.font = Ui.body
	m.data = data
	draws[kind] = 0
	m.draw.connect(func(): draws[kind] += 1)
	vp.add_child(m)
	screens[kind] = vp

func pixels(kind: String) -> PackedByteArray:
	return screens[kind].get_texture().get_image().get_data()

func frames(count: int) -> void:
	for i in count: await RenderingServer.frame_post_draw

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Flight readouts require a rendering device")
		quit(1)
		return
	Ui.init()
	panel("main", Vector2i(1600, 466))
	panel("graph", Vector2i(700, 400))
	panel("planet", Vector2i(700, 400))
	panel("comms", Vector2i(400, 240))
	panel("power", Vector2i(400, 240))
	await frames(5)
	var idle := draws.duplicate()
	var power := pixels("power")
	await frames(9)
	for id in ["main", "graph", "power", "comms"]:
		check(draws[id] == idle[id], id + " unchanged canvas")
	check(draws.planet > idle.planet, "navigation pulse")
	data.power[2] = 0.95
	await frames(2)
	check(power != pixels("power"), "in-place power change")
	data.channel = "CH 3"
	data.speed = 195.0
	data.throttle = 0.58
	await frames(4)
	check(draws.comms > idle.comms, "channel update")
	var cruise := pixels("main")
	var count: int = draws.main
	await frames(11)
	check(draws.main == count and cruise != pixels("main"), "moving glass under retained scale")
	var cruise_draws := draws.duplicate()
	data.bank = 0.35
	data.pitch = -0.19
	data.repair = 0.55
	data.hull = 0.7
	data.speaker = "CONTROL"
	count = draws.comms
	await frames(7)
	check(draws.comms >= count + 6, "live transmission")
	check(draws.main > cruise_draws.main and draws.graph > cruise_draws.graph, "attitude and damage")
	var previous := pixels("main")
	for vp in screens.values():
		vp.get_child(0).refresh = false
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	data.speed = 0.0
	data.throttle = 0.0
	await frames(4)
	check(previous == pixels("main"), "hidden panel")
	for vp in screens.values():
		vp.get_child(0).refresh = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await frames(4)
	check(previous != pixels("main"), "readout after wake")
	for vp in screens.values(): vp.queue_free()
	await frames(3)
	print("READOUTS FAIL" if failed else "READOUTS OK")
	quit(1 if failed else 0)
