extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync -s res://tests/vesper_wet.gd -- review before|after|preview|benchmark
## Follow the live street, parked taxi and lift. No extra light, set
## dressing, weather override or screen-space lens is used for these shots.
var lens:=Camera3D.new()
var failed:=false
const FRAMES:=90
const ACCESS=preload("res://scripts/vesper/access.gd")

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="review" or args[1] not in ["before","after","preview","benchmark"]:
		lens.free()
		quit(2)
		return
	slot=args[1]
	output=ProjectSettings.globalize_path("res://../qa/liquids8/vesper/"+slot+"/")
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	city.add_child(lens)
	lens.far=1500.
	lens.near=.029
	_look(Vector3(-4.68,.01,38.7),44.,-21.)
	await _settle()
	print("READY ",Engine.get_frames_drawn())
	if not city.transit._stands.any(func(parked:Transform3D):return parked.origin.distance_to(Vector3(-6.7,.74,37.))<.01):
		printerr("FAIL Taxi absent from the charging bay")
		failed=true
	await _record("taxi",140,Vector3(-5.26,1.34,38.75),Vector3(-6.34,1.01,37.66),47.)
	_look(Vector3(7.12,.01,17.23),-14.,-23.)
	await _settle()
	await _record("kerb",280,Vector3(7.45,.39,21.58),Vector3(7.99,.078,21.03),49.)
	_look(Vector3(10.61,.14,52.5),-90.,5.)
	for i in 19:await process_frame
	_key(KEY_F)
	for i in 23:await process_frame
	_look(Vector3(33.8,.14,52.5),-90.,0.)
	for i in 10:await process_frame
	_key(KEY_F)
	_key(KEY_END)
	_key(KEY_ENTER)
	for i in 40:await process_frame
	if city.visits.level<=1 or not city.visits.inside:
		printerr("FAIL Lift did not open on upper floor")
		failed=true
	else:
		var room:Node3D=city.visits.storey
		var glass:=Vector3(18.82,1.72,-ACCESS.DEPTH-6.1)
		_look(room.to_global(glass+Vector3(-1.31,-1.7,0.)),-124.,-5.)
		await _record("pane",515,room.to_global(glass+Vector3(-.62,.03,.24)),room.to_global(glass+Vector3(.23,-.09,-.17)),52.)
	city.queue_free()
	for i in 12:await process_frame
	quit(int(failed))

func _record(id:String,start:int,at:Vector3,towards:Vector3,fov:float) -> void:
	var folder:=output+id+"/"
	if DirAccess.make_dir_recursive_absolute(folder)!=OK or Engine.get_frames_drawn()>=start:
		printerr("FAIL ",id," missed cue ",start)
		failed=true
		return
	lens.current=true
	lens.fov=fov
	lens.look_at_from_position(at,towards)
	lens.reset_physics_interpolation()
	while Engine.get_frames_drawn()<start:await RenderingServer.frame_post_draw
	print("SHOT ",id," ",at," -> ",towards," actor ",p.global_position)
	var times:=PackedFloat32Array()
	for frame in FRAMES:
		await RenderingServer.frame_post_draw
		if not lens.current or Engine.get_frames_drawn()!=start+frame+1:
			failed=true
			printerr("FAIL camera discontinuity ",id)
			return
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		if slot=="benchmark" or (slot=="preview" and frame%30!=0):continue
		var img:=root.get_texture().get_image()
		if img.get_size()!=Vector2i(1600,900) or img.save_jpg(folder+str(frame)+".jpg",.96)!=OK:
			printerr("FAIL ",id," frame ",frame)
			failed=true
			return
	times.sort()
	print(id," end ",Engine.get_frames_drawn()," capture GPU ms p50/p90 ",times[44]," / ",times[80])
