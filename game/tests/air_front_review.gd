extends RefCounted
## Exercise the production weather clock independently from moving props.
## One frame per half-second. Eight intermediate updates per sample keep
## volumetric history and temporal jitter consistent between samples.
const Cycle=preload("res://scripts/air_cycle.gd")
const DIR:="res://../qa/evidence/air/front/"
const COUNT:=89

static func capture(view:Window,lens:Camera3D,key:String)->int:
	var folder:=ProjectSettings.globalize_path(DIR+key+"/")
	DirAccess.make_dir_recursive_absolute(folder)
	var cycle:=view.find_child("AirCycle",true,false) as Cycle
	if not cycle or view.get_camera_3d()!=lens:
		printerr("FAIL missing camera or cycle ",key)
		return 1
	var before:=cycle.elapsed
	for i in 64:await RenderingServer.frame_post_draw
	if cycle.elapsed<=before:
		printerr("FAIL weather clock stopped at fixed viewpoint ",key)
		return 1
	var start:=cycle.elapsed
	var saved_speed:=Engine.time_scale
	var suspended:=view.get_tree().paused
	view.get_tree().paused=true
	Engine.time_scale=0.
	var failures:=0
	var log:=FileAccess.open(folder+"readings.csv",FileAccess.WRITE)
	log.store_line("t,phase,moisture,distance,volume,abs_delta,contrast")
	var first:Image
	var crest:=-1.
	var peak_time:=0.
	var low:=1.e5
	var dry_time:=0.
	var samples:=0
	for k in COUNT:
		var t:=k*.5
		if k==0:
			cycle.seek(0.)
			for i in 48:await RenderingServer.frame_post_draw
		else:
			for sub in range(1,9):
				cycle.seek(t-.5+sub*.0625)
				await RenderingServer.frame_post_draw
		var frame:=view.get_texture().get_image()
		if not first:first=frame
		if frame.save_jpg(folder+"%03d.jpg"%k,.94)!=OK:failures+=1
		var count:=0
		var diff:=0.
		var total:=0.
		var sq:=0.
		for y in range(8,frame.get_height()-8,6):
			for x in range(8,frame.get_width()-8,6):
				var v:=frame.get_pixel(x,y).get_luminance()*255.
				diff+=absf(first.get_pixel(x,y).get_luminance()*255.-v)
				total+=v
				sq+=v*v
				count+=1
		diff/=count
		var sigma:=sqrt(maxf(0.,sq/count-pow(total/count,2.)))
		var w:=cycle.weather
		var env:=cycle._env
		log.store_line("%.1f,%.5f,%.5f,%.8f,%.8f,%.4f,%.4f"%[t,w.y,w.w,env.fog_density,env.volumetric_fog_density,diff,sigma])
		if w.y>.27 and w.y<.68 and diff>crest:
			crest=diff
			peak_time=t
		if w.y>.93 and w.y<.985 and diff<low:
			low=diff
			dry_time=t
		samples+=1
	log.close()
	cycle.seek(start)
	Engine.time_scale=saved_speed
	view.get_tree().paused=suspended
	print("FRONT ",key," samples ",samples," peak ",snappedf(crest,.001)," at ",peak_time," dry ",snappedf(low,.001)," at ",dry_time)
	if crest<.25 or low>maxf(.23,.35*crest):
		printerr("FAIL weak passage or no return to clear ",key)
		failures+=1
	return failures
