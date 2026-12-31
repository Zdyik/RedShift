extends Node3D
## A failed starter is silent outside the immediate shop. One short shared,
## band-limited mechanical buzz, with no player allocated on distant signs.
static var _sound: AudioStreamWAV
var _source: AudioStreamPlayer3D
var _target: GeometryInstance3D
var _wait:=0.
var _pulse:=0.
var _noise:=RandomNumberGenerator.new()

static func mount(parent:Node3D,point:Vector3,seed_id:int,target:GeometryInstance3D=null)->void:
	if DisplayServer.get_name()=="headless":return
	var unit:=new()
	unit.name="Starter"
	unit.position=point
	unit._noise.seed=seed_id
	unit._target=target
	unit._wait=unit._noise.randf_range(.4,2.5)
	parent.add_child(unit)

static func _crackle()->AudioStreamWAV:
	if _sound:return _sound
	var pcm:=PackedByteArray()
	const RATE:=22050
	var rng:=RandomNumberGenerator.new()
	rng.seed=956
	var n:=int(.34*RATE)
	pcm.resize(n*2)
	var hiss:=0.
	for i in n:
		var t:=i/float(RATE)
		var a:=TAU*t*100.
		var onset:=smoothstep(.0,.009,t)*(1.-smoothstep(.172,.34,t))
		var hum:=.19*sin(a)+.11*sin(2.*a)+.062*sin(7.*a)
		hiss=lerpf(hiss,rng.randf_range(-1.,1.),.42)
		var arc:=maxf(0.,sin(a+.47*sin(26.*t)))
		var wave:=(hum+.49*arc*arc*hiss)*onset*(.58+.34*sin(65.*t)+.08*sin(113.*t))
		pcm.encode_s16(2*i,roundi(32767.*wave))
	_sound=AudioStreamWAV.new()
	_sound.format=AudioStreamWAV.FORMAT_16_BITS
	_sound.mix_rate=RATE
	_sound.data=pcm
	return _sound

func _process(delta:float)->void:
	if _pulse>0.:
		_pulse=maxf(.0,_pulse-delta)
		if is_instance_valid(_target):
			var t:=.34-_pulse
			var envelope:=smoothstep(.0,.012,t)*(1.-smoothstep(.172,.34,t))
			_target.set_instance_shader_parameter("arc_fault",envelope*(.54+.36*sin(65.*t)+.1*sin(113.*t)))
		return
	_wait-=delta
	if _wait>0.:return
	_wait=.49
	var camera:=get_viewport().get_camera_3d()
	if not camera or not is_visible_in_tree() or global_position.distance_squared_to(camera.global_position)>58.:return
	if not _source:
		_source=AudioStreamPlayer3D.new()
		_source.stream=_crackle()
		_source.bus=Sfx.AMBIENCE
		_source.max_distance=8.
		_source.unit_size=2.2
		_source.volume_db=-18.
		add_child(_source)
	_source.play()
	_pulse=.34
	_wait=_noise.randf_range(5.7,14.2)
