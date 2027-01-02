extends Node
## Weather evolves on the scene clock even at a fixed camera pose.
## The render origin, streamed volume pool and four lighting presets may
## change independently without restarting a passing bank.
const Forecast=preload("planet_forecast.gd")
const Climate=Forecast.Climate
const LENGTH:=[40.,49.,48.,37.]
const CHANNEL:=&"air_weather"
const JING_SUN:=[1.,.24,.0,.13]
const NEUTRAL:=Vector4(-1.,0.,1.,1.)
static var owner_id:=0
var climate:int
var elapsed:=0.
var weather:=NEUTRAL
var _env:Environment
var _column:=0.
var _height:=0.
var _mist:=0.
var _shelter:=0.
var front:=Vector4.ZERO
var wind:=Vector4.ZERO
var awning:=0.
var high_ground:=0.
var forecast:Forecast
var _sound:Node
var _field:Node3D
var _live:=false
static var _seed:=int(Time.get_unix_time_from_system())
static var _clocks:={}

static func install(host:Node,env:Environment,profile:Forecast.Climate):
	var node:=new()
	node.name="AirCycle"
	node._env=env
	node.climate=profile
	node._column=env.fog_density
	node._height=env.fog_height_density
	node._mist=env.volumetric_fog_density
	if profile!=Climate.STATION:
		node._live=host.get_parent() is Node3D and "sfx" in host.get_parent() and DisplayServer.get_name()!="headless"
		node.forecast=Forecast.new(profile,_seed if node._live else 103)
		if node._live:
			node.elapsed=_clocks.get(profile,0.)
	host.add_child(node)
	if node._live:
		node._sound=load("res://scripts/weather_sound.gd").new()
		node.add_child(node._sound)
		if profile!=Climate.VESPER:
			node._field=load("res://scripts/precipitation.gd").new()
			node._field.configure(host,profile==Climate.BRUMERE)
			node.add_child(node._field)
	return node

func _enter_tree()->void:
	if forecast:process_priority=-10
	owner_id=get_instance_id()
	seek(elapsed)

func _exit_tree()->void:
	if _live:_clocks[climate]=elapsed
	if owner_id==get_instance_id():
		owner_id=0
		RenderingServer.global_shader_parameter_set(CHANNEL,NEUTRAL)
		_publish(Vector4.ZERO,Vector4.ZERO)

func _publish(surface:Vector4,air:Vector4,water:=Vector4.ZERO)->void:
	RenderingServer.global_shader_parameter_set(&"planet_weather",surface)
	RenderingServer.global_shader_parameter_set(&"planet_wind",air)
	RenderingServer.global_shader_parameter_set(&"planet_runoff",water)

static func conditions(seconds:float,profile:int)->Vector4:
	# Unequal spacing and strength. The phase always moves forward.
	var skew:=float(profile)*1.91
	var wind_time:=seconds+2.54*(sin(.087*seconds+skew)-sin(skew))+2.86*sin(.039*seconds)
	var phase:=fposmod(wind_time/LENGTH[profile]+.104,1.)
	var peak:=.82+.135*cos(.057*seconds+skew)+.045*cos(.125*seconds-skew)
	# The wider column behind the front clears more slowly than the
	# small banks. This layer carries depth cues even in dry intervals.
	var lag:=fposmod(phase-.076,1.)
	var distant:=peak*smoothstep(.0,.405,lag)*(1.-smoothstep(.468,.91,lag))
	return Vector4(seconds,phase,peak,distant)

func baseline(column:float,mist:float,height:float=0.,shelter:float=0.)->void:
	_column=column
	_height=height
	_mist=mist
	_shelter=shelter
	_apply()

func _apply()->void:
	if not _env or climate==Climate.STATION:return
	var humidity:=weather.w
	var far_scale:=lerpf(.52,.91,humidity)
	var low_scale:=lerpf(.025,.75,humidity)
	if climate==Climate.BRUMERE:
		far_scale=lerpf(.63,.93,humidity)
		low_scale=lerpf(.09,.83,humidity)
	elif climate==Climate.VESPER:
		# Leave the air inside a shop alone.
		far_scale=lerpf(lerpf(.77,.96,humidity),1.,_shelter)
		low_scale=lerpf(lerpf(.19,.84,humidity),1.,_shelter)
	var exposure:=1.-_shelter
	var haze:=forecast.mist
	var veil:=front.x*front.x+.84*wind.z
	# Rain obscures the far skyline, mist settles nearer the camera.
	# The moving small banks remain independent of the larger system.
	var scatter:=.0024 if climate==Climate.JING else (.0017 if climate==Climate.BRUMERE else .00094)
	# Keep peaks legible above the damp valley layer.
	_env.fog_density=_column*far_scale+exposure*(veil*scatter*(1.-.47*high_ground)+haze*.0042*(1.-.63*high_ground))
	_env.volumetric_fog_density=_mist*low_scale+exposure*(veil*.00026+haze*.00069)
	if _height>0.:_env.fog_height_density=_height*lerpf(.26,.83,humidity)

func seek(seconds:float)->void:
	elapsed=seconds
	weather=conditions(seconds,climate)
	if forecast:
		if climate==Climate.JING and get_parent() and "period" in get_parent():
			forecast.sun_factor=JING_SUN[get_parent().period]
		forecast.sample(seconds)
		front=forecast.front
		wind=forecast.wind
	if owner_id==get_instance_id():
		RenderingServer.global_shader_parameter_set(CHANNEL,weather)
		if forecast or seconds==0.:_publish(front,wind,forecast.runoff if forecast else Vector4.ZERO)
	_apply()

func _process(dt:float)->void:
	if dt<=0.:return
	seek(elapsed+dt)
	if _field:_field.update(dt,front,wind)
	if _sound:_sound.update(dt,elapsed,forecast,_field.roof if _field else maxf(_shelter,awning))
