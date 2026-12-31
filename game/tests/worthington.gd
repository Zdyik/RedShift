extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 600 --disable-vsync -s res://tests/worthington.gd -- review before|after|preview|benchmark
# Fixed lens on cells (9,34) and (11,35) from rain_event. No injected contact.
const SHOTS := {
	"jet":[254,Vector3(5.14543,.285,24.15775),Vector3(6.43543,.014,23.00775),3.8],
	"gutter":[511,Vector3(6.96688,.75,24.786),Vector3(7.80688,.009,23.446),5.1]
}
var failed:=false
var lens:=Camera3D.new()

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="review" or args[1] not in ["before","after","preview","benchmark"]:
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
	city.arrive(Plan.STOPS[0])
	await _settle()
	_key(KEY_H)
	_look(Vector3(6.76,.01,23.55),-6.,-13.)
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
	if Engine.get_frames_drawn()>=cue or (slot!="benchmark" and DirAccess.make_dir_recursive_absolute(folder)!=OK):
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
		if not lens.current or not city.weather.rain.visible or Engine.get_frames_drawn()!=cue+frame+1:
			printerr("FAIL water or timing ",id)
			failed=true
			return
		if slot=="benchmark":
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			continue
		if slot=="preview" and frame%10!=0:continue
		var img:=root.get_texture().get_image()
		if img.get_size()!=Vector2i(1600,900) or img.save_jpg(folder+str(frame)+".jpg",.96)!=OK:
			printerr("FAIL ",id," frame ",frame)
			failed=true
			return
	print(id," end ",Engine.get_frames_drawn())
	if slot=="benchmark":
		times.sort()
		print(id," GPU ms p50/p90 ",times[59]," / ",times[107])
