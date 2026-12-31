extends SceneTree
## Time, not movement or streaming, should carry each front past a
## stationary lens. These are the same clocks the four scenes instantiate.
const Cycle=preload("res://scripts/air_cycle.gd")
var failures:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(valid:bool,subject:String)->void:
	checks+=1
	if valid:return
	printerr("FAIL ",subject)
	failures+=1

func run()->void:
	for region in 4:
		var env:=Environment.new()
		env.fog_density=.002
		env.fog_height_density=.001
		env.volumetric_fog_density=.0003
		var cycle:Cycle=Cycle.install(root,env,region)
		var crossings:=0
		var clear:=0
		var dark:=0
		var errors:=0
		var max_step:=0.
		var heights:Array[float]=[]
		var last:=cycle.weather
		var peak:=0.
		for i in range(1,60*300+1):
			var w:=Cycle.conditions(i/60.,region)
			if not w.is_finite() or w.w<0. or w.w>1.:errors+=1
			if w.y<last.y:
				heights.append(peak)
				peak=0.
				crossings+=1
			if fposmod(w.y-last.y,1.)>.001:errors+=1
			max_step=maxf(max_step,absf(w.w-last.w))
			if w.w<.05:clear+=1
			if w.w>.6:dark+=1
			peak=maxf(peak,w.w)
			last=w
		check(errors==0,"continuous advancing phase")
		check(crossings>=5 and heights.max()-heights.min()>.095,"distinct fronts")
		check(clear>1800 and dark>1700,"sustained clear and wet intervals")
		check(max_step<.0024,"no haze jumps")
		cycle.seek(11.)
		var first:=cycle.weather
		var far:=env.fog_density
		for i in 40:cycle.baseline(.002,.0003,.001)
		check(is_equal_approx(env.fog_density,far) and cycle.weather==first,"repeated baseline must not compound")
		cycle._process(0.)
		check(cycle.weather==first,"frozen weather")
		cycle.seek(0.)
		for i in 660:cycle._process(1./60.)
		check(cycle.weather.is_equal_approx(first),"60 Hz integration")
		cycle.seek(0.)
		for i in 330:cycle._process(1./30.)
		check(cycle.weather.is_equal_approx(first),"30 Hz integration")
		cycle.seek(0.)
		if region==Cycle.Climate.STATION:
			check(is_equal_approx(env.fog_density,.002) and is_equal_approx(env.volumetric_fog_density,.0003),"station leaves environment alone")
		else:
			check(env.fog_density<far,"visibility improves at rest")
		if region==Cycle.Climate.VESPER:
			cycle.baseline(.002,.0001,0.,1.)
			cycle.seek(45.)
			check(is_equal_approx(env.fog_density,.002) and is_equal_approx(env.volumetric_fog_density,.0001),"interior is sheltered")
		print("WEATHER region ",region," fronts ",crossings," dry seconds ",clear/60.," damp seconds ",dark/60.," max change per frame ",max_step)
		cycle.free()
		check(Cycle.owner_id==0,"clock released on exit")
	print("WEATHER ",checks," checks ",failures," failures")
	quit(int(failures>0))
