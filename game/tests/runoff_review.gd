extends RefCounted
## --fixed-fps 30 -- review climate downpour impacts runoff [movie] pick ...
## The movie covers one second of weather per frame plus 4 s in real time.
const Cycle=preload("res://scripts/air_cycle.gd")
const History=preload("pond_history.gd")
const DIR:="res://../qa/evidence/downpour/runoff/"
const MOVIES:=["jing_setts","vesper_gutter","brumere_stone","brumere_drain"]
const STAGES:={"dry":8.,"drizzle":42.,"rain":69.,"heavy":96.,"storm":137.,"stop":185.,"later":214.,"damp":303.}

static func capture(view:Window,lens:Camera3D,key:String,cycle:Cycle)->int:
	var args:=OS.get_cmdline_user_args()
	var movie:="movie" in args and key in MOVIES
	var folder:=ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(folder)
	var rid:=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var old:=cycle.forecast
	var original:=cycle.elapsed
	cycle.forecast=History.storm(cycle.climate)
	var failures:=0
	var covered:=key in ["brumere_shed","jing_arch"]
	var output:=folder+key
	for stage:String in STAGES:
		if not key in MOVIES and stage not in ["storm","later"]:continue
		cycle.seek(STAGES[stage])
		var timings:=[]
		var steps:=59 if stage in ["dry","storm"] else 26
		for i in steps:
			await RenderingServer.frame_post_draw
			if i>=steps-12:timings.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		timings.sort()
		var roof:float=cycle._field.roof if cycle._field else cycle._shelter
		if covered and roof<.99:
			printerr("FAIL shelter ",key)
			failures+=1
		if cycle._field and stage in ["stop","later"] and (cycle._field._drops.visible or not cycle._field._active):
			printerr("FAIL dry shelter map ",key)
			failures+=1
		if key in ["brumere_stone","brumere_drain"] and not cycle._field._square_bound:
			printerr("FAIL missing rain receiver on terminal square")
			failures+=1
		if view.get_texture().get_image().save_jpg(output+"_"+stage+".jpg",.98)!=OK:failures+=1
		if view.get_camera_3d()!=lens:failures+=1
		print("RUNOFF ",key," ",stage," pond ",snappedf(cycle.forecast.runoff.x,.01)," flow ",snappedf(cycle.forecast.runoff.y,.01)," cover ",roof," gpu ",snappedf(timings[6],.01))
	if movie:
		for shot:String in ["cycle","impact"]:
			var shots:=output+"_"+shot+"/"
			DirAccess.make_dir_recursive_absolute(shots)
			var quick:=shot=="cycle"
			cycle.seek(5. if quick else 131.)
			for i in 58:await RenderingServer.frame_post_draw
			for i in (300 if quick else 120):
				if quick:cycle.seek(7.+i)
				await RenderingServer.frame_post_draw
				if view.get_texture().get_image().save_jpg(shots+"%03d.jpg"%i,.965)!=OK:failures+=1
			print("RECORDED ",key," ",shot)
	cycle.forecast=old
	cycle.seek(original)
	return failures
