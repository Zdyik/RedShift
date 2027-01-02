extends SceneTree
## --headless --path game --script res://tests/pavement_drying.gd
const Forecast=preload("res://scripts/planet_forecast.gd")
const History=preload("pond_history.gd")
var failures:=0

func check(ok:bool,message:String)->void:
	if not ok:
		printerr("FAIL ",message)
		failures+=1

func liquid(water:Vector4)->float:
	# Z measures transport strength, not a separate reservoir.
	return water.x+water.y+water.w

func budget(f:Forecast)->void:
	var valid:=true
	var largest_excess:=0.
	var seam:=0.
	for i in f._forcing.size():
		var before:=f._ground[i]
		var supplied:=f._forcing[i]
		var after:=f._advance_water(before,supplied,1.)
		var sealed:=f._advance_water(before,Vector3(supplied.x,0.,0.),1.)
		var spent:=liquid(sealed)-liquid(after)
		var excess:=liquid(sealed)-liquid(before)-supplied.x
		largest_excess=maxf(largest_excess,maxf(excess,spent-supplied.z))
		if after[after.min_axis_index()]<0. or spent<-.000001 or not after.is_finite():valid=false
		seam=maxf(seam,after.distance_to(f._ground[i+1]))
	check(valid and largest_excess<.000001,"no added liquid or duplicate evaporation")
	check(seam<.000002,"same one-second update at end of cycle")
	f.sample(15.)
	check(f.front.y<.001 and f.runoff.x<.001,"no deposition before first rain")

func _initialize()->void:
	var wet:={}
	for region:int in [Forecast.Climate.JING,Forecast.Climate.BRUMERE,Forecast.Climate.VESPER]:
		var f:=History.storm(region)
		budget(f)
		f.sample(185.)
		var first:=f.front.y
		var monotonic:=true
		for t in range(186,306):
			var previous:=f.front.y
			f.sample(t)
			if f.front.y>previous+.00001:monotonic=false
		wet[region]=f.front.y
		check(monotonic and first>.95 and f.front.y<first,"no spontaneous re-wetting in a dry spell")
		check(f.runoff.x<.01 and f.runoff.w>.24 and f.front.y>.33,"drained road with retained moisture")
		print("DRYING ",region," overcast, 120 s after rain: wetness ",f.front.y," retained ",f.runoff.w)
	check(wet[3]>wet[1] and wet[1]>wet[0],"regional cooling and substrate response")
	var day:=History.storm(Forecast.Climate.JING)
	var night:=History.storm(Forecast.Climate.JING)
	var coarse:=History.storm(Forecast.Climate.JING)
	for f:Forecast in [day,night,coarse]:
		f.sample(211.43)
		var prior:=f.front.y
		if f!=day:f.sun_factor=0.
		f.sample(211.43)
		check(is_equal_approx(prior,f.front.y),"sunset does not restore previously evaporated water")
	day.sample(332.)
	coarse.sample(332.)
	for i in range(21144,33201):night.sample(i*.01)
	check(night.front.y>day.front.y+.10,"reduced evaporation at night")
	check(night.front.y==coarse.front.y and night.runoff==coarse.runoff,"equal budget for a seek and small steps")
	var still:=day._evaporation(.4,0.,0.,0.,.5)
	var windy:=day._evaporation(.4,0.,0.,5.,.5)
	var sunny:=day._evaporation(.12,0.,0.,2.,1.)
	var cloudy:=day._evaporation(.83,0.,0.,2.,1.)
	var fog:=day._evaporation(.83,1.,0.,2.,1.)
	check(windy>still and still>.0,"wind accelerates evaporation in unsaturated air")
	check(sunny>cloudy and cloudy>fog and fog>=0.,"radiation and vapour deficit")
	check(day._evaporation(.8,1.,0.,0.,0.)==0.,"no solar or aerodynamic demand in still night fog")
	var rain:=Vector3(1.5*Forecast.WATER_HOURS,0.,0.)
	var after:=day._advance_water(Vector4.ZERO,rain,1.)
	check(after.x+after.y+after.w<=rain.x+.000001,"rain split between reservoirs, not duplicated")
	var thin:=Vector4(.012,0.,0.,0.)
	var thick:=Vector4(.1,0.,0.,0.)
	var demand:=Vector3(0.,0.,sunny*Forecast.WATER_HOURS)
	for i in 15:
		thin=day._advance_water(thin,demand,1.)
		thick=day._advance_water(thick,demand,1.)
	check(thin.x==0. and thick.x>.05,"a thin film dries through before a thick film")
	print("PAVEMENT DRYING ",failures," failures")
	quit(int(failures>0))
