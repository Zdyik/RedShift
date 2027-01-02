extends RefCounted
## Independently seeded weather sequences. Rendering, audio and photo reviews
## all sample the same clock. No draws from the game's world-generation RNG.
enum Climate { JING, BRUMERE, STATION, VESPER }
enum { SUN, CLOUD, FOG, LOW, DRIZZLE, RAIN, HEAVY, STORM, FLURRY }
# Cloud fraction, rain in mm/h, sustained wind in m/s, snow intensity.
const STATES := [
	Vector4(.12,0.,2.4,0.), Vector4(.47,0.,4.3,0.),
	Vector4(.74,0.,1.1,0.), Vector4(.83,0.,4.6,0.),
	Vector4(.84,1.1,3.5,0.), Vector4(.9,5.2,5.6,0.),
	Vector4(.95,13.,8.4,0.), Vector4(1.,32.,12.8,0.),
	Vector4(.86,0.,3.2,.81)]
# Each row returns to its starting climate. Shuffle whole fronts, never
# individual presets: snowfall cannot jump straight into a thunder cell.
const SYSTEMS := [
	[[SUN,CLOUD,DRIZZLE,RAIN,HEAVY,STORM,RAIN,LOW,CLOUD],
	 [SUN,SUN,CLOUD,FOG,LOW,DRIZZLE,CLOUD],
	 [SUN,CLOUD,LOW,RAIN,HEAVY,DRIZZLE,CLOUD],
	 [SUN,CLOUD,LOW,FLURRY,FOG,CLOUD],
	 [SUN,SUN,CLOUD,DRIZZLE,LOW,CLOUD]],
	[[LOW,DRIZZLE,RAIN,HEAVY,STORM,HEAVY,DRIZZLE],
	 [LOW,FOG,DRIZZLE,RAIN,DRIZZLE],
	 [LOW,RAIN,HEAVY,RAIN,DRIZZLE,FOG],
	 [LOW,DRIZZLE,LOW,FOG,RAIN,HEAVY,RAIN]],
	[],
	[[RAIN,HEAVY,STORM,RAIN,DRIZZLE,LOW,DRIZZLE],
	 [RAIN,DRIZZLE,RAIN,HEAVY,RAIN],
	 [RAIN,HEAVY,DRIZZLE,LOW,CLOUD,DRIZZLE],
	 [RAIN,DRIZZLE,HEAVY,STORM,HEAVY,RAIN]]]
const BEARING := [.46,.61,0.,.39]
var region:int
var front:=Vector4.ZERO
var runoff:=Vector4.ZERO
var wind:=Vector4.ZERO
var mist:=0.
var mm_hour:=0.
var strike_distance:=0.
var strike_at:=-1.
var _stops:=PackedFloat64Array()
var _values:=PackedVector4Array()
var _fog:=PackedFloat32Array()
# Liquid depths in mm. One second advances ten seconds on the existing
# compressed storm clock. The film is much thinner than a street puddle.
const WATER_HOURS:=10./3600.
const FILM_MM:=.112
const BED_LOSS:=[.11,.074,0.,.042] # mm/h into joints at saturation
const BASE_TEMP:=[21.,11.,0.,19.]
const BASE_RH:=[.45,.58,0.,.68]
const WARMUP:=2700
var sun_factor:=1.
var _forcing:=PackedVector3Array()
var _ground:=PackedVector4Array()
var _distance:=PackedFloat64Array()
var _solar_override:=false
var _tick:= -WARMUP-1
var _previous_water:=Vector4.ZERO
var _next_water:=Vector4.ZERO
var _travel:=0.
var _frequencies:=Vector2.ZERO
var _phase:=0.
var _wind_rates:=PackedFloat64Array()

func _init(profile:int,run_seed:int)->void:
	region=profile
	if region==Climate.STATION:return
	var rng:=RandomNumberGenerator.new()
	rng.seed=run_seed+region*6151
	# Keep the existing rainfall/timing stream independent of wind.
	var breeze:=RandomNumberGenerator.new()
	breeze.seed=run_seed+region*7919+811
	_phase=rng.randf_range(0.,TAU)
	var pool:Array=SYSTEMS[region]
	var order:=range(pool.size())
	var t:=0.
	for deck in 5:
		# Keep the first arrival representative, then vary the order,
		# including on the first visit to each world.
		var fixed:=1 if deck==0 else 0
		for i in range(order.size()-1,fixed,-1):
			var j:=rng.randi_range(fixed,i)
			var other:int=order[j]
			order[j]=order[i]
			order[i]=other
		for index:int in order:
			for state:int in pool[index]:
				var v:Vector4=STATES[state]
				v.y*=rng.randf_range(.84,1.14)
				v.z*=rng.randf_range(.89,1.09)
				if v.y>0.:
					# A slow-moving rain cell can be almost still. Squalls
					# have a larger possible gust, not a minimum crosswind.
					var strength:=breeze.randf()
					var typical:=lerpf(3.4,6.4,smoothstep(1.,22.,v.y))
					v.z=lerpf(.0,typical,smoothstep(.09,.81,strength))
					v.z=lerpf(v.z,maxf(v.z,STATES[state].z),smoothstep(.80,.99,strength))
				if region==Climate.BRUMERE:v.x=maxf(v.x,.84)
				var fog:=1. if state==FOG else 0.
				if t>0.:t+=rng.randf_range(12.,22.)
				_key(t,v,fog)
				t+=rng.randf_range(21.,44.)*(1.45 if state==SUN else 1.)
				_key(t,v,fog)
	_key(ceilf(t+20.),_values[0],_fog[0])
	_bake_water()

func _rain(rate:float,t:float)->float:
	return rate*(1.+.11*sin(_frequencies.x*t+2.34*_phase)+.08*cos(_frequencies.y*t+6.57*_phase))

# FAO-56 hourly Penman-Monteith, eq. 53, as an atmospheric demand proxy.
# https://www.fao.org/4/X0490E/x0490e08.htm
# Temperature (C), humidity and available energy (MJ/m²/h) are estimated
# from the local climate and sky preset. These are not live weather data.
func _evaporation(cloud:float,haze:float,rain:float,speed:float,sun:float)->float:
	var temp:float=BASE_TEMP[region]+(7. if region==Climate.JING else 3.)*sun-2.*cloud
	var rh:float=BASE_RH[region]+(.216 if region==Climate.VESPER else .41)*cloud
	rh=minf(1.,rh+.08*(1.-sun)+.24*haze+.1*minf(1.,rain*.5))
	var saturated:=.6108*exp(17.27*temp/(temp+237.3))
	var slope:=4098.*saturated/((temp+237.3)*(temp+237.3))
	var net:=2.03*sun*pow(1.-.92*cloud,1.44)*(1.-.92*haze)
	var u:=.72*speed
	var air:=.066*37./(temp+273.)*u*saturated*(1.-rh)
	return (.408*slope*net+air)/(slope+.066*(1.+.34*u))

# Film, connected water, runoff strength, trapped water. Evaporation
# removes a finite depth. Gravity can still drain a saturated street on
# a windless, foggy night. Water in isolated hollows leaks away slowly.
func _advance_water(old:Vector4,input:Vector3,sun:float)->Vector4:
	var loss:=lerpf(input.y,input.z,clampf(sun,0.,1.))
	var caught:=minf(maxf(0.,FILM_MM-old.x),.68*input.x)
	var supply:=input.x-caught
	var soaked:=old.x+caught
	var seep:float=WATER_HOURS*BED_LOSS[region]*(soaked/FILM_MM)
	var outflow:=(.038+.044*old.y)*old.y
	var level:=old.y+supply-outflow
	var spill:=maxf(0.,level-1.)
	level-=spill
	# The rest of the discharge and any excess over the depression
	# capacity leave the catchment through grates and cracks.
	var leakage:=(.0019+.017*old.w*old.w)*old.w
	var trapped:=minf(1.,old.w+.20*outflow+.12*spill-leakage)
	# Share ONE atmospheric demand across the exposed areas. Hollows
	# occupy up to 32% of the catchment. On the remaining pavement
	# the submerged fraction shields the underlying porous film.
	var basin_loss:=minf(trapped,.32*sqrt(trapped)*loss)
	loss-=basin_loss
	var surface_loss:=minf(level,sqrt(level)*loss)
	var film:=maxf(0.,soaked-seep-(loss-surface_loss))
	var flux:=minf(1.,(.72*outflow+.28*supply+spill)/.077)
	return Vector4(film,level-surface_loss,lerpf(old.z,flux,.32),trapped-basin_loss)

# Integrate once per front sequence, not per rendered frame. Sample the
# centre of each interval so a seek never deposits next second's rain.
func _bake_water()->void:
	var n:=int(_stops[-1])
	_wind_rates.clear()
	for hz:float in [.42,.87,1.68,.022,.116,.006]:
		_wind_rates.append(maxf(1.,roundf(hz*n/TAU))*TAU/n)
	var step:=TAU/n
	_frequencies=Vector2(roundf(.26/step)*step,roundf(.73/step)*step)
	_forcing.resize(n)
	_ground.resize(n+1)
	_distance.resize(n+1)
	for i in n:
		var second:=i+.5
		var k:=_next(second)
		var blend:=_blend(second,k)
		var state:=_values[k-1].lerp(_values[k],blend)
		var haze:=lerpf(_fog[k-1],_fog[k],blend)
		var rain:=_rain(state.y,second)
		var speed:=_wind_at(second,state).w*16.
		var day:=_evaporation(state.x,haze,rain,speed,0. if region==Climate.VESPER else 1.)
		var night:=_evaporation(state.x,haze,rain,speed,0.) if region==Climate.JING else day
		_forcing[i]=WATER_HOURS*Vector3(rain+.48*state.w,night,day)
	var water:=Vector4.ZERO
	for i in range(-WARMUP,0):
		water=_advance_water(water,_forcing[posmod(i,n)],1.)
	_distance[0]=0.
	# Usually one pass is enough. If a long, cold, still interval spans
	# the seam, carry its remaining liquid around the loop to equilibrium
	# rather than losing it at the change of forecast.
	for _pass in (1+ceili(15000./n)):
		for i in n:
			_ground[i]=water
			water=_advance_water(water,_forcing[i],1.)
			_distance[i+1]=_distance[i]+.39*water.z
		if water.distance_squared_to(_ground[0])<1e-12:break
	_ground[n]=_ground[0]
	_distance[n]=_distance[n-1]+.39*_ground[0].z
	_solar_override=false
	_tick= -WARMUP-1

func _sample_water(seconds:float,t:float)->float:
	var n:=_forcing.size()
	var i:=int(t)
	var tick:=floori(seconds)
	# A lighting change affects future evaporation only. Continue the
	# current water budget across a day/night toggle without re-wetting
	# the street or recalculating a full cycle on the render thread.
	if region==Climate.JING and sun_factor<1.:_solar_override=true
	if not _solar_override:
		_tick=tick
		_previous_water=_ground[i]
		_next_water=_ground[i+1]
		_travel=_distance[i]+floorf(seconds/n)*_distance[n]
	else:
		if tick<_tick or tick>_tick+WARMUP:
			# An independent photo seek has no recorded lighting history.
			_tick=tick-WARMUP
			var start:=posmod(_tick,n)
			_previous_water=_ground[start]
			_next_water=_advance_water(_previous_water,_forcing[start],sun_factor)
			_travel=_distance[start]+floorf(float(_tick)/n)*_distance[n]
		while _tick<tick:
			_tick+=1
			_travel+=.39*_next_water.z
			_previous_water=_next_water
			_next_water=_advance_water(_previous_water,_forcing[posmod(_tick,n)],sun_factor)
	var fraction:=t-i
	var water:=_previous_water.lerp(_next_water,fraction)
	var travel:=fposmod(_travel+.39*fraction*_next_water.z,128.)
	runoff=Vector4(water.y,water.z,travel,water.w)
	# A partial film still darkens porous paving. Free water disappears
	# before this last moisture in the pores.
	return 1.-pow(maxf(0.,1.-water.x/FILM_MM),1.8)

func _key(t:float,v:Vector4,fog:float)->void:
	_stops.append(t)
	_values.append(v)
	_fog.append(fog)

func _next(t:float)->int:
	return maxi(1,_stops.bsearch(t))

func _blend(t:float,k:int)->float:
	return smoothstep(_stops[k-1],_stops[k],t)

func _wind_at(t:float,v:Vector4)->Vector4:
	var a:=t+_phase*9.
	var gust:=.16*sin(_wind_rates[0]*a)+.105*cos(_wind_rates[1]*a)+.069*sin(_wind_rates[2]*a)
	var bearing:float=BEARING[region]+.51*sin(_wind_rates[3]*a)+.24*cos(_wind_rates[4]*a)+.11*gust
	bearing+=1.62*sin(_wind_rates[5]*t+_phase)
	var speed:=clampf(v.z*(1.+gust),.0,16.)
	return Vector4(speed*cos(bearing),speed*sin(bearing),v.w,speed/16.)

func sample(seconds:float)->void:
	if region==Climate.STATION:return
	var t:=fposmod(seconds,_stops[-1])
	var k:=_next(t)
	var f:=_blend(t,k)
	var v:=_values[k-1].lerp(_values[k],f)
	mist=lerpf(_fog[k-1],_fog[k],f)
	var wet:=_sample_water(seconds,t)
	# Long shifts in direction, with shorter gusts ahead of each squall.
	var a:=seconds+_phase*9.
	wind=_wind_at(t,v)
	mm_hour=_rain(v.y,t)
	# Compress the physical range. Drizzle remains visible at game scale.
	var rain:=minf(1.,sqrt(mm_hour/32.))
	var cloud:=clampf(v.x+.023*sin(.055*a),0.,1.)
	# An isolated, irregular intracloud pulse. Evaluate the storm at strike
	# time, so a dissipating cell cannot cancel its own delayed thunder.
	var slot:=floorf(seconds/19.)
	var offset:=.5+.5*sin(slot*134.7+_phase)
	# Leave at least 8.4 s before the next slot for even the farthest roll.
	var strike:=slot*19.+1.2+offset*9.4
	var age:=seconds-strike
	strike_at=-1.
	var flash:=0.
	if age>=0. and age<10.:
		var event_time:=fposmod(strike,_stops[-1])
		var j:=_next(event_time)
		if lerpf(_values[j-1].y,_values[j].y,_blend(event_time,j))>21.:
			strike_at=strike
			strike_distance=440.+2270.*(.5+.5*cos(slot*47.91+_phase))
			flash=smoothstep(0.,.046,age)*exp(-maxf(0.,age-.046)*8.5)
			flash*=1.-.56*smoothstep(450.,2700.,strike_distance)
	front=Vector4(rain,wet,cloud,flash)
