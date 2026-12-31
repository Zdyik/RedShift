extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 60 --disable-vsync -s res://tests/vesper_breakup.gd -- review before|after|probe|base|cost
const SHOTS := {
	"breaker":[319,Vector3(194.78,-.87,11.87),Vector3(192.31,-1.77,9.73),51.],
	"crest":[625,Vector3(198.13,-1.87,4.3),Vector3(200.55,-3.18,11.8),50.]
}
var failed:=false
var lens:=Camera3D.new()

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="review" or args[1] not in ["before","after","probe","base","cost"]:
		lens.free()
		quit(2)
		return
	slot=args[1]
	output=ProjectSettings.globalize_path("res://../qa/liquids11/vesper/"+slot+"/")
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	city.arrive(Vector2i(Plan.LIMIT-1,4))
	await _settle()
	_key(KEY_H)
	_look(Vector3(189.2,.01,9.),90.,-18.)
	await _settle()
	city.add_child(lens)
	lens.far=1500.
	lens.near=.032
	lens.current=true
	for id:String in SHOTS:
		await _record(id,SHOTS[id])
		if failed:break
	city.queue_free()
	for i in 12:await process_frame
	quit(int(failed))

func _record(id:String,shot:Array) -> void:
	var folder:=output+id+"/"
	var cue:int=shot[0]
	if Engine.get_frames_drawn()>=cue or (slot not in ["base","cost"] and DirAccess.make_dir_recursive_absolute(folder)!=OK):
		failed=true
		return
	lens.fov=shot[3]
	lens.look_at_from_position(shot[1],shot[2])
	lens.reset_physics_interpolation()
	while Engine.get_frames_drawn()<cue:await RenderingServer.frame_post_draw
	print("SHOT ",id," ",shot," origin ",city.origin," player ",p.position)
	var times:=PackedFloat32Array()
	for frame in 120:
		await RenderingServer.frame_post_draw
		if not lens.current or not city.weather.water.visible or not city.weather.breakers[0].visible or Engine.get_frames_drawn()!=cue+frame+1:
			printerr("FAIL water or timing ",id)
			failed=true
			return
		if slot in ["base","cost"]:
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			continue
		if slot=="probe" and frame%10!=0:continue
		var img:=root.get_texture().get_image()
		if img.get_size()!=Vector2i(1600,900) or img.save_jpg(folder+str(frame)+".jpg",.96)!=OK:
			printerr("FAIL ",id," frame ",frame)
			failed=true
			return
	print(id," end ",Engine.get_frames_drawn())
	if slot in ["base","cost"]:
		times.sort()
		print(id," GPU ms p50/p90 ",times[59]," / ",times[107])
