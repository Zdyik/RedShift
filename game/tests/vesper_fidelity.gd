extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 60 --disable-vsync -s res://tests/vesper_fidelity.gd -- review before|after [bench]
## Bench runs never read an image. Only the surface mesh and its submerged
## view are toggled. The moving rail, rain, street lights and spray stay live.
## -- review paired bench alternates the old and current surface material
## in the same process. Both use the same rain and spray for this check.
const SHOTS := {
	"harbor":[Vector3(199.42,-1.03,8.16),Vector3(191.84,-2.08,1.19),59.],
	"wall":[Vector3(195.87,-.74,13.42),Vector3(192.29,-2.61,10.37),56.]
}
const START := 188
const FRAMES := 120
const WARMUP := 36
var lens:=Camera3D.new()
var failed:=false
var bench:=false
var results:={}
var current:ShaderMaterial
var original:ShaderMaterial
const PAIRS:=["original","updated","hidden","updated_repeat","original_repeat"]

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="review" or args[1] not in ["before","after","preview","paired"]:
		lens.free()
		quit(2)
		return
	bench="bench" in args
	slot=args[1]
	output=ProjectSettings.globalize_path("res://../qa/liquids7/vesper/")
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	city.arrive(Vector2i(Plan.LIMIT-1,4))
	await _settle()
	_key(KEY_H)
	_look(Vector3(189.2,.01,12.),90.,-18.)
	await _settle()
	city.add_child(lens)
	lens.far=1500.
	lens.near=.032
	lens.current=true
	if slot=="paired":
		bench=true
		current=city.weather.water.material_override
		original=ShaderMaterial.new()
		var archived:=Shader.new()
		archived.code=FileAccess.get_file_as_string(output+"original/sea.gdshader")
		original.shader=archived
		original.render_priority=current.render_priority
		for key in ["rain_detail","origin_m","boundary_m","dive_profile"]:
			original.set_shader_parameter(key,current.get_shader_parameter(key))
	print("SLOT ",slot," bench ",bench," origin ",city.origin," player ",p.position," ready ",Engine.get_frames_drawn())
	if not city.weather.water.visible or Engine.get_frames_drawn()>=START:
		printerr("FAIL Vesper harbour was not ready on time")
		failed=true
	else:
		while Engine.get_frames_drawn()<START: await RenderingServer.frame_post_draw
		for pass_id in (PAIRS.size() if slot=="paired" else (3 if bench else 1)):
			for id:String in SHOTS:
				await _shot(id,pass_id)
				if failed:break
			if failed:break
		if slot=="preview" and not bench:
			# Guard the opposite face and far fog when the camera dives.
			for upward in [true,false]:
				lens.look_at_from_position(Vector3(198.,-5.75,4.7),Vector3(193.1,2.5 if upward else -5.71,-.3))
				lens.reset_physics_interpolation()
				for i in 18:await RenderingServer.frame_post_draw
				var name:="up.jpg" if upward else "submerged.jpg"
				if root.get_texture().get_image().save_jpg(output+"preview/"+name,.96)!=OK:failed=true
	if bench and not failed:
		var file:=FileAccess.open(output+slot+"_benchmark.json",FileAccess.WRITE)
		if file:file.store_string(JSON.stringify(results,"  "))
		else:failed=true
	city.queue_free()
	for i in 12:await process_frame
	quit(int(failed))

func _shot(id:String,pass_id:int) -> void:
	var row:Array=SHOTS[id]
	var dir:=output+slot+"/"+id+"/"
	if not bench and DirAccess.make_dir_recursive_absolute(dir)!=OK:
		failed=true
		return
	var enabled:=pass_id!=1
	var key:String=id+["_full","_hidden","_repeat"][mini(2,pass_id)]
	if slot=="paired":
		enabled=PAIRS[pass_id]!="hidden"
		city.weather.water.material_override=original if PAIRS[pass_id].begins_with("original") else current
		key=id+"_"+PAIRS[pass_id]
	city.weather.water.visible=enabled
	lens.fov=row[2]
	lens.look_at_from_position(row[0],row[1])
	lens.reset_physics_interpolation()
	for i in WARMUP:await RenderingServer.frame_post_draw
	var times:=PackedFloat32Array()
	var walls:=PackedFloat32Array()
	var tick:=Time.get_ticks_usec()
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		if not lens.current or city.weather.water.visible!=enabled:
			failed=true
			printerr("FAIL camera or surface visibility changed")
			return
		if bench:
			var now:=Time.get_ticks_usec()
			walls.append(float(now-tick)*.001)
			tick=now
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			continue
		if slot=="preview" and i%10!=0:continue
		var img:=root.get_texture().get_image()
		if img.get_size()!=Vector2i(1600,900) or img.save_jpg(dir+str(i)+".jpg",.96)!=OK:
			printerr("FAIL ",id," frame ",i)
			failed=true
			return
	print("SHOT ",id," end frame ",Engine.get_frames_drawn())
	if not bench:return
	var sorted:=times.duplicate()
	sorted.sort()
	walls.sort()
	results[key]={"p50_ms":sorted[59],"p90_ms":sorted[107],"samples_ms":times,
		"wall_p50_ms":walls[59],"wall_p90_ms":walls[107],
		"draws":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"triangles":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)}
	print(key," p50 / p90 GPU ms ",sorted[59]," / ",sorted[107]," wall ms ",walls[59]," / ",walls[107])
	if sorted[59]<=0.:failed=true
