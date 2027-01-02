extends RefCounted
## Rain camera review. Use --fixed-fps 30 -- review climate downpour movie
## with air_jing, air_brumere or air_vesper. Wait for both height rings and
## the renderer's temporal history. The weather advances during recording.
const Cycle=preload("res://scripts/air_cycle.gd")
const Forecast=preload("res://scripts/planet_forecast.gd")
const DIR:="res://../qa/evidence/downpour/"

static func _sample(system:Forecast,target:float)->float:
	var start:=-1.
	for i in 2100:
		system.sample(i)
		var ok:=absf(system.front.x-target)<.076 and system.front.w<.001 and system.strike_at<0.
		if not ok:start=-1.
		elif start<0.:start=float(i)
		elif i-start>=7.:return start
	return -1.

static func capture(view:Window,lens:Camera3D,key:String,cycle:Cycle)->int:
	var args:=OS.get_cmdline_user_args()
	var movie:="movie" in args and key in ["jing_street","vesper_street","brumere_arrival","vesper_kerb"]
	var folder:=ProjectSettings.globalize_path(DIR)
	if "impacts" in args:
		folder+="impacts/"+("before/" if "baseline" in args else "after/")
		movie="movie" in args and not key in ["brumere_shed","jing_arch"]
	DirAccess.make_dir_recursive_absolute(folder)
	var shots:=folder+key+"/"
	if movie:DirAccess.make_dir_recursive_absolute(shots)
	var rid:=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var old:=cycle.forecast
	var original:=cycle.elapsed
	cycle.forecast=Forecast.new(cycle.climate,103)
	var failures:=0
	var covered:=key in ["brumere_shed","jing_arch"]
	for state in ["drizzle","heavy","storm"]:
		if (covered or "quick" in args) and state!="storm":continue
		var stamp:=_sample(cycle.forecast,{"drizzle":.18,"heavy":.63,"storm":.98}[state])
		if stamp<0.:
			printerr("FAIL no stable ",state," interval ",key)
			failures+=1
			continue
		cycle.seek(stamp)
		var timings:=[]
		for i in 70:
			await RenderingServer.frame_post_draw
			if i>=50:timings.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		timings.sort()
		var material:ShaderMaterial
		if cycle._field:material=cycle._field._mat
		else:material=cycle.get_parent().rain.material_override
		var roof:float=cycle._field.roof if cycle._field else cycle._shelter
		if "impacts" in args and state=="storm":
			var voices:Dictionary={}
			var sound=cycle._sound
			for part:String in ["drops","sheets","gust","paving","film","canopy"]:
				var voice:AudioStreamPlayer=sound.get(part)
				voices[part]=[voice.volume_linear,voice.pitch_scale]
			var audio:=FileAccess.open(folder+key+".json",FileAccess.WRITE)
			audio.store_string(JSON.stringify(voices))
			audio.close()
		if "impacts" in args and cycle._field and state=="storm":
			var field=cycle._field
			var point:=lens.global_position-lens.global_basis.z*2.3
			var area:=Vector2i((Vector2(point.x,point.z)+field._map.offset).floor())
			print("HIT ",key," camera ",lens.global_position," land at 2m ",field._tiles.get_pixel(posmod(area.x,24),posmod(area.y,24)).r)
		if material.get_shader_parameter("rain_eye_velocity").length()>.01:
			printerr("FAIL stationary camera registers movement ",key)
			failures+=1
		if "impacts" in args and state=="storm" and not material.get_shader_parameter("spray_count"):
			printerr("FAIL inactive rain impacts ",key)
			failures+=1
		if key=="brumere_bench" and state=="storm" and int(material.get_shader_parameter("receiver_count"))<4:
			printerr("FAIL no exposed slats on bench")
			failures+=1
		if covered and roof<.99:
			printerr("FAIL shelter ",key)
			failures+=1
		print("RAIN ",key," ",state," mm/h ",snappedf(cycle.forecast.mm_hour,.1)," wind ",cycle.wind," sources ",material.get_shader_parameter("rain_count")," cover ",roof," gpu ",snappedf(timings[10],.01))
		if view.get_texture().get_image().save_jpg(folder+key+"_"+state+".jpg",.98)!=OK:failures+=1
		if movie and state=="storm":
			for i in 120:
				await RenderingServer.frame_post_draw
				if view.get_texture().get_image().save_jpg(shots+"%03d.jpg"%i,.96)!=OK:failures+=1
		if view.get_camera_3d()!=lens:failures+=1
	cycle.forecast=old
	cycle.seek(original)
	return failures
