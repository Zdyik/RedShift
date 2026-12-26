extends SceneTree
## Run at 1600x900, --fixed-fps 30 --disable-vsync --script res://tests/vesper_optics.gd -- review after
const Plan = preload("res://scripts/vesper/plan.gd")
var city
var p: PlayerTP
var slot: String
var vp: RID
var output: String

func _initialize() -> void: _run.call_deferred()

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	city._input(event)

func _settle() -> void:
	while city.loading or not city.jobs.is_empty(): await process_frame
	for i in 12: await process_frame

func _look(pos: Vector3,yaw: float,pitch: float,fp:=1.) -> void:
	p.position = pos
	p.face(yaw)
	p.pitch = pitch
	p.velocity = Vector3.DOWN*.5
	p.first_person = fp
	p._reset_after_warp()

func _snap(id: String) -> void:
	for i in 16: await process_frame
	var timing: Array[float] = []
	for i in 20:
		await process_frame
		timing.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	timing.sort()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(output+id+".jpg",.965)
	print("VIEW ",id,"   ",snappedf(timing[10],.01)," ms   ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," calls   ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," primitives")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	slot = "after" if args.is_empty() else args[-1]
	if slot not in ["before","after","preview"]:
		printerr("Choose before, after or preview for the optics capture.")
		quit(1)
		return
	output = ProjectSettings.globalize_path("res://../qa/vesper/optics/")+slot+"/"
	DirAccess.make_dir_recursive_absolute(output)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	var start := Time.get_ticks_msec()
	city = load("res://scenes/vesper.tscn").instantiate()
	root.add_child(city)
	p = city.player
	await _settle()
	print("Ready ",Time.get_ticks_msec()-start," ms")
	_key(KEY_H)
	await _snap("arrival")
	_look(Vector3(10.65,.14,140.),-84.,1.)
	await _snap("counter")
	_look(Vector3(10.65,.14,68.),-15.,-2.)
	await _snap("sidewalk")
	_look(Vector3(-3.,.01,41.6),38.,-12.)
	await _snap("car")
	_look(Vector3(-4.6,.01,30.),-6.,-13.)
	await _snap("rain")
	_look(Vector3(2.,.01,13.),-31.,14.)
	await _snap("rail")
	_look(Vector3(4.,.01,43.),-11.,40.)
	await _snap("towers")
	city._aerial(true)
	await _snap("skyline")
	city._aerial(false)
	_look(Vector3(10.61,.14,52.5),-90.,5.,0.)
	await _snap("door")
	_key(KEY_F)
	for i in 23: await process_frame
	_look(Vector3(16.4,.14,52.5),-90.,3.)
	await _snap("atrium")
	_look(Vector3(25.,.14,64.5),-180.,1.)
	await _snap("arcade")
	_look(Vector3(22.,.14,68.),90.,-7.)
	await _snap("library")
	_look(Vector3(33.8,.14,52.5),-90.,0.)
	for i in 10: await process_frame
	_key(KEY_F)
	_key(KEY_END)
	_key(KEY_ENTER)
	for i in 40: await process_frame
	await _snap("gallery")
	_look(city.visits.storey.to_global(Vector3(14,.02,-45)),-124.,-5.)
	await _snap("view")
	for i in 6:
		city.arrive(Plan.STOPS[i])
		await _settle()
		_look(Vector3(96,.15,-40.),0.,14.)
		await _snap("square%d"%i)
		if i==0:
			_look(Vector3(96,.15,-58.),1.,-2.,0.)
			await _snap("walk")
		if i in [1,2,4]:
			_look(Vector3(1.,.01,62.),5.,11.)
			await _snap("street%d"%i)
	city.queue_free()
	for i in 12: await process_frame
	quit()
