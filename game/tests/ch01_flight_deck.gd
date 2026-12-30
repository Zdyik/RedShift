extends "res://tests/ch01_flight.gd"
## Short rendered deck checks before the full dock / flight / restart test.
func _initialize():
	capture_path = "qa/evidence/avionics/"
	super()

func record_frame():
	if movie and ch.t >= 1.75:
		movie.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.95))
		frame_count += 1

func run():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	if game.targs.has("reel"):
		movie=FileAccess.open(game.targs.reel,FileAccess.WRITE)
		if not movie: return fail("open movie")
		RenderingServer.frame_post_draw.connect(record_frame)
	await create_timer(3.8).timeout
	var deck=ch.pit.projections
	if not deck.is_visible_in_tree() or ch.pit.panels.size()!=5: return fail("projector handoff")
	var displays := {}
	for vp in ch.pit.panels:
		var display = vp.get_child(0)
		if display.optics: displays[display.kind] = display
	for screen in ["main","planet","graph"]:
		if not displays.has(screen) or not displays[screen].refresh: return fail("instrument missing " + screen)
	save_image("deck")
	var start_speed: float = ch.pit.data.speed
	var start_thrust: float = ch.pit.data.throttle
	Input.action_press("f")
	await create_timer(.89).timeout
	Input.action_release("f")
	if ch.pit.data.speed <= start_speed or ch.pit.data.throttle <= start_thrust: return fail("accelerate")
	var peak: Vector2 = displays.main.optics.get_shader_parameter("load_level")
	if peak.y <= start_thrust or peak.x >= peak.y: return fail("velocity lag")
	save_image("climb")
	await key(KEY_1)
	Input.action_press("b")
	await create_timer(.55).timeout
	Input.action_release("b")
	var coast: Vector2 = displays.main.optics.get_shader_parameter("load_level")
	if coast.y >= peak.y or coast.x <= peak.x: return fail("coast")
	if deck.focus!=1 or deck.zoom.x<1.3: return fail("relay focus")
	save_image("relay")
	await key(KEY_2)
	# Bleed speed before the turn to stay outside automatic lane capture.
	Input.action_press("b")
	Input.action_press("l")
	await create_timer(.67).timeout
	Input.action_release("l")
	if deck.focus!=2 or deck.zoom.y<1.3 or absf(ch.pit.data.bank)<.1: return fail("bank or focus")
	if absf(displays.main.optics.get_shader_parameter("bank"))<.1: return fail("director bank")
	save_image("bank")
	await key(KEY_V)
	await create_timer(.55).timeout
	Input.action_release("b")
	if deck.visible or not ch.chase_on:return fail("chase")
	save_image("outside")
	await key(KEY_T)
	await create_timer(1.9).timeout
	if ch.vessel.sweep_travel!=-1. or not game.hud.fly.combat: return fail("combat lock")
	save_image("combat")
	await key(KEY_T)
	await create_timer(.44).timeout
	if ch.vessel.sweep_travel>=0. or ch.vessel.sweep_travel<=-1.: return fail("profile reversal")
	await key(KEY_T)
	await create_timer(.81).timeout
	await key(KEY_V)
	await create_timer(.42).timeout
	if not deck.rails[0].is_visible_in_tree() or displays.graph.optics.get_shader_parameter("sweep")!=-1.:
		return fail("combat display")
	save_image("tactical")
	await key(KEY_F)
	await key(KEY_T)
	await create_timer(1.7).timeout
	if not deck.visible or deck.focus!=0 or ch.dock_state!="approach":return fail("approach")
	if ch.vessel.sweep_travel!=0. or deck.rails[0].visible: return fail("docking interlock")
	save_image("lock")
	if movie:
		RenderingServer.frame_post_draw.disconnect(record_frame)
		movie.close()
		print("MOVIE frames ",frame_count)
	print("FLIGHT DECK OK")
	game.queue_free()
	for i in 8: await process_frame
	quit()
