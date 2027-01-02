extends RefCounted
## --fixed-fps 30 -- review climate wind_review impacts pick street setts
## Hold the rain rate, camera and illumination fixed. Change only the
## reference wind, leaving the production gust and occlusion shaders on.
const Cycle=preload("res://scripts/air_cycle.gd")
const Forecast=preload("res://scripts/planet_forecast.gd")
const Motion=preload("rain_motion.gd")
const DIR:="res://../qa/evidence/downpour/wind/"
const NEAR:=["jing_setts","brumere_drain","vesper_gutter"]

class Front extends Forecast:
	var crosswind:=Vector2.ZERO
	var controlled:=false

	func _wind_at(t:float,v:Vector4)->Vector4:
		if not controlled:return super._wind_at(t,v)
		return Vector4(crosswind.x,crosswind.y,.0,crosswind.length()/16.)

	func _rain(amount:float,t:float)->float:
		return amount if controlled else super._rain(amount,t)

	func sequence()->void:
		_stops.clear()
		_values.clear()
		_fog.clear()
		var cloud:=.12 if region==Climate.JING else .83
		var calm:=Vector4(cloud,0.,2.,0.)
		var wet:=Vector4(.95,19.,4.,0.)
		_key(0.,calm,.0)
		_key(15.,wet,.0)
		_key(100.,wet,.0)
		_key(110.,calm,.0)
		_key(1510.,calm,.0)
		_bake_water()

static func capture(view:Window,lens:Camera3D,key:String,cycle:Cycle)->int:
	var base:=ProjectSettings.globalize_path(DIR+key)
	DirAccess.make_dir_recursive_absolute(base)
	var old:=cycle.forecast
	var original:=cycle.elapsed
	var pose:=lens.global_transform
	var f:=Front.new(cycle.climate,103)
	f.sequence()
	cycle.forecast=f
	var failures:=0
	if key in NEAR:
		for sec in [82,110,170,290,710,1310]:
			cycle.seek(sec)
			for step in (68 if sec==82 else 25):await RenderingServer.frame_post_draw
			if view.get_texture().get_image().save_jpg(base+"/%04d.jpg"%sec,.98)!=OK:failures+=1
			print("DRY ",key," after_stop=",sec-110," film=",snappedf(f.front.y,.001)," water=",f.runoff)
	else:
		# A level stationary camera removes the perspective fan and
		# translational parallax from the image-space angle measurement.
		lens.rotation.x=0.
		var right:=Vector2(lens.global_basis.x.x,lens.global_basis.x.z).normalized()
		f.controlled=true
		for speed:float in [0.,.35,8.,-8.]:
			var label:String={0.:"still",.35:"light",8.:"east",-8.:"west"}[speed]
			var folder:=base+"/"+label+"/"
			DirAccess.make_dir_recursive_absolute(folder)
			f.crosswind=right*speed
			cycle.seek(76.)
			for step in (66 if speed==0. else 25):await RenderingServer.frame_post_draw
			var angles:=[]
			var previous:=PackedByteArray()
			for i in (30 if label=="light" else 75):
				await RenderingServer.frame_post_draw
				var frame:=view.get_texture().get_image()
				if frame.save_jpg(folder+"%03d.jpg"%i,.96)!=OK:failures+=1
				if i%4<2 and frame.get_size()==Vector2i(1600,900):
					frame.convert(Image.FORMAT_L8)
					frame.shrink_x2()
					if i%4==0:previous=frame.get_data()
					else:angles.append(Motion.tilt(previous,frame.get_data()))
			angles.sort()
			if angles.is_empty():
				failures+=1
				continue
			var median:float=angles[angles.size()/2]
			print("WIND ",key," ",label," ref=",speed," mm/h=",f.mm_hour," median_deg=",snappedf(median,.1)," extrema=",snappedf(angles[0],.1)," ",snappedf(angles[-1],.1))
			if absf(speed)<.4 and absf(median)>3.:
				printerr("FAIL persistent lean in calm air ",key)
				failures+=1
			if absf(speed)>1. and (median*signf(speed)<3. or absf(median)>50.):
				printerr("FAIL wind and rain disagree ",key)
				failures+=1
			if view.get_camera_3d()!=lens or f.mm_hour!=19.:failures+=1
	lens.global_transform=pose
	cycle.forecast=old
	cycle.seek(original)
	return failures
