extends SceneTree
## Run at 1600x900, --fixed-fps 30 --disable-vsync --script res://tests/vesper_optics.gd -- review patina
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
	for i in 500:
		if not city.loading and city.jobs.is_empty(): break
		await process_frame
	if city.loading or not city.jobs.is_empty():
		printerr("Vesper capture timed out while waiting for the streets.")
		quit(1)
		return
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
	var result := root.get_texture().get_image().save_jpg(output+id+".jpg",.965)
	if result != OK:
		printerr("Cannot save ",output,id,".jpg: ",error_string(result))
		quit(1)
		return
	print("VIEW ",id,"   ",snappedf(timing[10],.01)," ms   ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," calls   ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," primitives")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	slot = "after" if args.is_empty() else args[-1]
	# Archived shots remain immutable across later review runs.
	var photo := slot in ["lens_before","lens_after","emit_before","emit_after","patina","patina_close","proof","press","medium","low","details","sample","probe"]
	if not photo and slot not in ["before","after","preview"]:
		printerr("Unrecognised capture folder.")
		quit(1)
		return
	output = ProjectSettings.globalize_path("res://../qa/vesper/photo/" if photo else "res://../qa/vesper/optics/")+slot+"/"
	DirAccess.make_dir_recursive_absolute(output)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	var start := Time.get_ticks_msec()
	city = load("res://scenes/vesper.tscn").instantiate()
	if photo: city.review_quality = {"medium":1,"low":0}.get(slot,2)
	root.add_child(city)
	p = city.player
	await _settle()
	print("Ready ",Time.get_ticks_msec()-start," ms")
	_key(KEY_H)
	if slot in ["patina_close","lens_before","lens_after"]:
		if slot == "patina_close": await _facades()
		else: await _lenses()
		city.queue_free()
		for i in 12: await process_frame
		quit()
		return
	if slot in ["press","details","sample","probe"]:
		if slot=="press": await _advertising()
		elif slot=="details": await _details()
		elif slot=="sample": await _workshop()
		else:
			_look(Vector3(11.,.14,92.),-31.,4.)
			await _snap("alley")
			_look(Vector3(97.72,.14,66.62),-73.,-14.)
			await _settle()
			await _snap("substation")
			_look(Vector3(6.2,.003,65.),9.,8.)
			await _settle()
			await _snap("gate")
			_look(Vector3(4.,.01,43.),-11.,40.)
			await _snap("towers")
		city.queue_free()
		for i in 12: await process_frame
		quit()
		return
	await _snap("arrival")
	if photo:
		_look(Vector3(6.2,.003,65.),9.,8.)
		await _snap("gate")
		_look(Vector3(7.3,.01,24.),-28.,-44.)
		await _snap("curb")
		_look(Vector3(11.,.14,92.),-31.,4.)
		await _snap("alley")
		_look(Vector3(1.2,.01,17.),-112.,-4.)
		await _snap("crossing")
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
	if slot in ["proof","patina","emit_before","emit_after"]:
		city.arrive(Plan.STOPS[0])
		await _settle()
		await _details()
		await _workshop()
	city.queue_free()
	for i in 12: await process_frame
	quit()

func _lenses() -> void:
	_look(Vector3(10.48,.14,21.25),53.,-27.)
	await _settle()
	await _snap("standard")
	var lens := Camera3D.new()
	city.add_child(lens)
	lens.current = true
	lens.fov = 45.
	lens.look_at_from_position(Vector3(9.62,1.12,20.43),Vector3(9.,.94,20.))
	await _snap("collar")
	lens.look_at_from_position(Vector3(7.8,5.79,21.49),Vector3(7.09,6.97,20.))
	await _snap("canopy")
	lens.look_at_from_position(Vector3(6.09,6.58,35.91),Vector3(7.63,7.1,34.))
	await _snap("lantern")
	lens.look_at_from_position(Vector3(-4.69,1.03,40.59),Vector3(-6.56,.85,39.))
	await _snap("headlight")
	p.cam.make_current()
	lens.queue_free()
	_look(Vector3(6.2,.003,65.),9.,8.)
	await _snap("gate")
	_look(Vector3(11.,.14,92.),-31.,4.)
	await _snap("alley")
	_look(Vector3(10.61,.14,52.5),-90.,5.,0.)
	await _snap("door")
	_key(KEY_F)
	for i in 23: await process_frame
	_look(Vector3(16.4,.14,52.5),-90.,10.)
	await _snap("atrium")
	_look(Vector3(25.,.14,64.5),-180.,22.)
	await _snap("arcade")

func _facades() -> void:
	# The inspection lens can see upper-storey plant from the street side
	# without moving the character or modifying the building assemblies.
	var lens := Camera3D.new()
	city.add_child(lens)
	lens.current = true
	lens.fov = 45.
	for district: int in [0,1,4]:
		city.arrive(Plan.STOPS[district])
		await _settle()
		lens.current = true
		var block: Node3D = city.blocks[Plan.STOPS[district]]
		var seen := {}
		for node in block.get_children():
			if not (node is MultiMeshInstance3D) or not (node.material_override is ShaderMaterial): continue
			var mat: ShaderMaterial = node.material_override
			var shader := mat.shader.resource_path.get_file()
			if shader not in ["tower.gdshader","sky_garden.gdshader","shop_window.gdshader"]: continue
			var mm: MultiMesh = node.multimesh
			for i in mm.instance_count:
				var t: Transform3D = node.global_transform*mm.get_instance_transform(i)
				var c := t.origin
				var tag := mm.get_instance_color(i).a
				var kind := roundi(tag*32.)
				var name_id := ""
				var dist := 3.4
				var normal := Vector3.LEFT
				if shader=="shop_window.gdshader":
					if tag<.995 or t.basis.x.length()<7. or t.basis.y.length()<2.: continue
					name_id = "shutter"
					normal = t.basis.z.normalized()
					dist = 5.2
				elif shader=="tower.gdshader":
					if kind not in [26,27] or c.y>10. or c.x>22.: continue
					if t.basis.z.length()<t.basis.x.length(): continue
					name_id = "fan" if kind==27 else "mezzanine"
				elif c.y<5. or max(t.basis.z.length(),t.basis.x.length())<4.: continue
				else:
					name_id = "vine"
					dist = 4.8
				if seen.has(name_id): continue
				seen[name_id] = true
				if name_id=="vine":
					if t.basis.x.length()>t.basis.z.length():
						normal = Vector3.FORWARD if c.z<96. else Vector3.BACK
						c += normal*t.basis.z.length()*.5
					else:
						normal = Vector3.LEFT if c.x<96. else Vector3.RIGHT
						c += normal*t.basis.x.length()*.5
				lens.global_position = c+normal*dist+normal.cross(Vector3.UP)*.64+Vector3.UP*.29
				lens.look_at(c)
				await _snap(name_id+str(district))
	p.cam.make_current()
	lens.free()
	print("FACADE CAMERAS COMPLETE")

func _advertising() -> void:
	_look(Vector3(4.,.01,70.),-79.,17.)
	await _settle()
	await _snap("undertow")
	_look(Vector3(97.8,.14,58.3),-91.,-3.)
	await _settle()
	await _snap("posters")
	for i in 6:
		city.arrive(Plan.STOPS[i])
		await _settle()
		_look(Vector3(4.,.01,38.),20.,36.)
		await _snap("screen%d"%i)
		if i==2:
			_look(Vector3(105.2,.15,-55.6),7.,0.)
			await _settle()
			await _snap("terminal")

func _details() -> void:
	_look(Vector3(10.65,.14,140.),-86.,-23.)
	await _snap("delivery")
	_look(Vector3(7.38,.02,21.9),-31.,-28.)
	await _snap("drain")
	_look(Vector3(10.76,.14,63.),0.,-5.)
	await _settle()
	# Aim ahead of a live commuter so that the walk cycle continues during sampling.
	for slot_id: int in city.crowd.paths.values():
		var a: Actor = city.crowd.actors[slot_id]
		if not city.crowd.umbrellas.has(slot_id) or absf(a.position.x-11.)>1. or a.position.z<23. or a.position.z>85.: continue
		var front := -a.global_basis.z
		var pos := a.position+front*(1.65+1.2*a.speed)+Vector3.LEFT*.58
		var gaze := a.position+front*1.2*a.speed-pos
		_look(pos,rad_to_deg(atan2(-gaze.x,-gaze.z)),-9.)
		await _snap("commuter")
		break
	_look(Vector3(90.2,.15,-57.),20.,-3.)
	await _settle()
	await _snap("vendor")

func _workshop() -> void:
	_look(Vector3(10.48,.14,21.25),53.,-27.)
	await _settle()
	await _snap("standard")
	_look(Vector3(10.16,.14,26.8),56.,-29.)
	await _snap("railing")
	_look(Vector3(7.07,.01,20.38),-52.,-52.)
	await _snap("kerbstone")
	_look(Vector3(11.22,.14,139.44),-107.,-19.)
	await _snap("worktop")
	# Second service group on the west return, measured along the alley.
	var key := hash(Vector2i(hash(Vector3i(0,0,6)),73))
	var shutter := 7.5+key%23
	var rack := Plan.LOT*.5-6. if shutter<Plan.LOT*.25 else 6.
	var along := 14.+Plan.LOT*.5+(shutter+rack)*.5
	print("Service return ",along," ",key%3)
	_look(Vector3(97.72,.14,along+.87),-73.,-14.)
	await _settle()
	await _snap("substation")
