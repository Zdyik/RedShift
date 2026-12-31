extends Node
## Weather evolves on the scene clock even at a fixed camera pose.
## The render origin, streamed volume pool and four lighting presets may
## change independently without restarting a passing bank.
enum Climate { JING, BRUMERE, STATION, VESPER }
const LENGTH:=[40.,49.,48.,37.]
const CHANNEL:=&"air_weather"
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

static func install(host:Node,env:Environment,profile:Climate):
	var node:=new()
	node.name="AirCycle"
	node._env=env
	node.climate=profile
	node._column=env.fog_density
	node._height=env.fog_height_density
	node._mist=env.volumetric_fog_density
	host.add_child(node)
	return node

func _enter_tree()->void:
	owner_id=get_instance_id()
	seek(elapsed)

func _exit_tree()->void:
	if owner_id==get_instance_id():
		owner_id=0
		RenderingServer.global_shader_parameter_set(CHANNEL,NEUTRAL)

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
		# Rain persists. Leave the air inside a shop alone.
		far_scale=lerpf(lerpf(.77,.96,humidity),1.,_shelter)
		low_scale=lerpf(lerpf(.19,.84,humidity),1.,_shelter)
	_env.fog_density=_column*far_scale
	_env.volumetric_fog_density=_mist*low_scale
	if _height>0.:_env.fog_height_density=_height*lerpf(.26,.83,humidity)

func seek(seconds:float)->void:
	elapsed=seconds
	weather=conditions(seconds,climate)
	if owner_id==get_instance_id():
		RenderingServer.global_shader_parameter_set(CHANNEL,weather)
	_apply()

func _process(dt:float)->void:
	if dt>0.:seek(elapsed+dt)
