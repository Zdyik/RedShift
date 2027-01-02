extends SceneTree
## --headless --path game --audio-driver Dummy --script res://tests/planet_weather.gd
const Forecast=preload("res://scripts/planet_forecast.gd")
const Sound=preload("res://scripts/weather_sound.gd")
const Cycle=preload("res://scripts/air_cycle.gd")
var failures:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failures+=1
	printerr("FAIL ",what)

func climate(region:int)->void:
	var weather:=Forecast.new(region,103)
	var wet:=0
	var still_rain:=0
	var wind_driven:=0
	var snow:=0
	var fog:=0
	var light:=0
	var normal:=0
	var heavy:=0
	var storm:=0
	var strikes:=0
	var last:=-1.
	var delayed:=0
	var minimum_cloud:=1.
	var largest_step:=0.
	var bad:=0
	var first:=Vector4.ZERO
	var previous:=Vector4.ZERO
	const LENGTH:=7200
	for i in (4*LENGTH):
		var t:=i*.25
		weather.sample(t)
		var f:=weather.front
		var w:=weather.wind
		if i==0:first=f
		else:
			largest_step=maxf(largest_step,absf(f.x-previous.x))
			largest_step=maxf(largest_step,absf(f.y-previous.y))
		if not f.is_finite() or not w.is_finite() or f[f.min_axis_index()]<0. or f[f.max_axis_index()]>1. or w.w>1. or (f.x>0. and w.z>0.):bad+=1
		previous=f
		minimum_cloud=minf(minimum_cloud,f.z)
		if f.x>.02:
			wet+=1
			var speed:=Vector2(w.x,w.y).length()
			if speed<.4:still_rain+=1
			if speed>4.5:wind_driven+=1
			if weather.mm_hour<2.5:light+=1
			elif weather.mm_hour<7.6:normal+=1
			elif weather.mm_hour<21.:heavy+=1
			else:storm+=1
		if w.z>.2:snow+=1
		if weather.mist>.5:fog+=1
		if weather.strike_at>=0. and weather.strike_at!=last:
			last=weather.strike_at
			strikes+=1
			var distance:=weather.strike_distance
			weather.sample(last+.05)
			if weather.front.w<.35 or weather.mm_hour<15.:bad+=1
			weather.sample(last+distance/343.)
			if weather.strike_at!=last:bad+=1
		if f.x==0. and f.y>.48:delayed+=1
	weather.sample(0.)
	check(weather.front==first,"seeking reproduces water film")
	check(largest_step<.049 and bad==0,"continuous bounded forecast, thunder and precipitation")
	check(light>0 and normal>0 and heavy>0 and storm>0 and strikes>0,"all rain bands and thunderstorms")
	check(delayed>24,"film remains after rain stops")
	check(still_rain>24 and wind_driven>24,"both calm and windy rain occur naturally")
	check(weather._wind_at(6.,Vector4(.9,10.,0.,0.))==Vector4.ZERO,"calm rain has no artificial drift")
	var end:float=weather._stops[-1]
	weather.sample(end-.001)
	var previous_wind:=weather.wind
	weather.sample(end+.001)
	check((weather.wind-previous_wind).length()<.02,"wind continuous through forecast loop")
	print("WIND STATS region ",region," calm % ",snappedf(100.*still_rain/wet,.1)," driven % ",snappedf(100.*wind_driven/wet,.1))
	var rainy:=float(wet)/(4.*LENGTH)
	print("CLIMATE ",region," rainy % ",snappedf(rainy*100.,.1)," light/medium/heavy/storm seconds ",Vector4(light,normal,heavy,storm)*.25," fog ",fog*.25," snow ",snow*.25," flashes ",strikes," max step ",largest_step)
	match region:
		Forecast.Climate.JING:
			check(snow>120 and fog>120 and minimum_cloud<.2 and rainy<.5,"Jinglan variety")
		Forecast.Climate.BRUMERE:
			check(minimum_cloud>.8 and snow==0 and fog>120 and rainy>.60,"Brumere low stratus")
		Forecast.Climate.VESPER:
			check(rainy>.80 and rainy<.98 and snow==0,"Vesper short rain breaks")

func run()->void:
	for region in [0,1,3]:climate(region)
	var station:Cycle=Cycle.install(root,Environment.new(),Forecast.Climate.STATION)
	station.seek(1400.)
	check(not station.forecast and not station._field and not station._sound and station.front==Vector4.ZERO and station.wind==Vector4.ZERO,"no planetary effects in station")
	station.free()
	var mix:=Sfx.new()
	root.add_child(mix)
	var sound:=Sound.new()
	root.add_child(sound)
	for player in [sound.gust,sound.drops,sound.sheets,sound.paving,sound.film,sound.canopy]:
		check(player.bus==Sfx.AMBIENCE and player.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"looped weather on ambience bus")
	var event:=Forecast.new(3,19)
	event.strike_at=1.
	event.strike_distance=1029.
	event.front=Vector4(.96,.89,.95,.0)
	event.runoff=Vector4(.82,.81,12.,.56)
	event.wind=Vector4(12.,0.,0.,.75)
	sound.update(.2,3.99,event,0.)
	var bus:=AudioServer.get_bus_index(Sfx.AMBIENCE)
	var peak:=-200.
	var until:=Time.get_ticks_msec()+500
	while Time.get_ticks_msec()<until:
		await process_frame
		peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(bus,0))
	print("SURFACE AMBIENCE ",peak," dB")
	check(peak > -62. and peak < 0.,"weather audio reaches Environment bus")
	check(sound._last_strike<0.,"sound cannot precede acoustic travel delay")
	sound.update(.02,4.01,event,0.)
	await create_timer(.12).timeout
	check(sound._last_strike==1. and sound.thunder.stream==preload("res://audio/weather_close.wav"),"near thunder delayed 3 s")
	var outside:=sound.drops.volume_linear
	var slap:=sound.paving.volume_linear
	var pool:=sound.film.volume_linear
	check(slap>.05 and pool>.1,"hard impacts and splashing in exposed rain")
	sound.update(2.,6.01,event,1.)
	check(sound.drops.volume_linear<.25*outside,"roof shields close drops")
	check(sound.paving.volume_linear<.1*slap and sound.film.volume_linear<.1*pool and sound.canopy.volume_linear>.08,"roof redirects impact bed")
	event.strike_at=9.
	event.strike_distance=2058.
	sound.update(.1,15.02,event,0.)
	await create_timer(.12).timeout
	check(sound._last_strike==9. and sound.thunder.stream==preload("res://audio/weather_distant.wav"),"distant thunder delayed 6 s")
	for player:AudioStreamPlayer in sound.get_children():player.stop()
	await create_timer(.15).timeout
	sound.free()
	mix.free()
	# Let the audio thread release playback buffers before quitting.
	await create_timer(.18).timeout
	print("PLANET WEATHER ",checks," checks ",failures," failures")
	quit(int(failures>0))
