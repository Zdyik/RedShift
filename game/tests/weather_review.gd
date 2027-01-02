extends RefCounted
## Reuse the air_jing / air_brumere / air_vesper fixtures with -- review
## climate pick <pose>. Advance the actual scene clock, not shader overrides.
const Cycle=preload("res://scripts/air_cycle.gd")
const Forecast=preload("res://scripts/planet_forecast.gd")
const DIR:="res://../qa/evidence/weather/"

static func times(system:Forecast)->Dictionary:
	var times:={}
	for i in 2400:
		var t:=float(i)
		system.sample(t)
		var f:=system.front
		if f.x==0. and system.wind.z==0. and system.mist==0.:
			if system.region==Forecast.Climate.JING and f.z<.17 and f.y<.27:times.get_or_add("sun",t)
			if system.region!=Forecast.Climate.JING and f.z<.86 and system.runoff.y<.08:times.get_or_add("break",t)
		if system.wind.z>.74:times.get_or_add("snow",t)
		if system.mist>.95:times.get_or_add("mist",t)
		if f.x>.17 and f.x<.205 and f.y>.54:times.get_or_add("drizzle",t)
		if f.x>.61 and f.x<.68 and f.y>.79:times.get_or_add("heavy",t)
		if f.x>.95 and f.w<.002:times.get_or_add("storm",t)
		if system.strike_at>0. and system.strike_distance<1550.:times.get_or_add("flash",system.strike_at+.047)
	return times

static func capture(view:Window,lens:Camera3D,key:String)->int:
	var folder:=ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(folder)
	var cycle:=view.find_child("AirCycle",true,false) as Cycle
	if not cycle or view.get_camera_3d()!=lens or not cycle._sound:
		printerr("FAIL missing active weather or camera ",key)
		return 1
	if "wind_review" in OS.get_cmdline_user_args():
		return await preload("rain_wind_review.gd").capture(view,lens,key,cycle)
	if "runoff" in OS.get_cmdline_user_args():
		return await preload("runoff_review.gd").capture(view,lens,key,cycle)
	if "downpour" in OS.get_cmdline_user_args():
		return await preload("rain_review.gd").capture(view,lens,key,cycle)
	var original:=cycle.elapsed
	var shots:=times(Forecast.new(cycle.climate,Cycle._seed))
	var failures:=0
	for required in ["sun" if cycle.climate==Forecast.Climate.JING else "break","drizzle","heavy","storm","flash"]:
		if not shots.has(required):
			printerr("FAIL missing weather interval ",key," ",required)
			failures+=1
	var rid:=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	for pose in ["sun","break","mist","snow","drizzle","heavy","storm","flash"]:
		if not shots.has(pose):continue
		if key=="brumere_shed" and pose not in ["break","storm"]:continue
		if key=="jing_arch" and pose not in ["sun","storm"]:continue
		var stamp:float=shots[pose]
		cycle.seek(stamp)
		var gpu:=[]
		for frame in 66:
			if pose=="flash":cycle.seek(stamp-1./60.)
			await RenderingServer.frame_post_draw
			if frame>=50:gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		gpu.sort()
		var photo:=view.get_texture().get_image()
		if photo.save_jpg(folder+key+"_"+pose+".jpg",.96)!=OK:failures+=1
		var roof:float=cycle._field.roof if cycle._field else cycle._shelter
		if key in ["brumere_shed","jing_arch"] and pose=="storm" and roof!=1.:
			printerr("FAIL roof not shielding camera ",key)
			failures+=1
		print("PHOTO ",key," ",pose," ",snappedf(stamp,.1)," front ",cycle.front," wind ",cycle.wind," cover ",roof," GPU ",gpu[8])
		if cycle._field and cycle._field._drops.visible!=(maxf(cycle.front.x,cycle.wind.z)>.001):
			printerr("FAIL wrong precipitation visibility ",key," ",pose)
			failures+=1
	cycle.seek(original)
	return failures
