extends Node3D
## The boat's wake lives in the water material. The jian's two wakes begin
## at the raised tips of the guard and follow its actual banked flight path.
const Jian = preload("rider_sword.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const WAKE_TIME := .315
var _sfx: Sfx
var _sword := MeshInstance3D.new()
var _drift := MeshInstance3D.new()
var _ribbon := ImmediateMesh.new()
var _trail: Array[Transform3D] = []
var _born: Array[float] = []
var _rng := RandomNumberGenerator.new()

func setup(sfx: Node) -> void:
	_sfx = sfx
	_rng.seed = 58219
	_sfx.streams["jing_hoof"] = _sound(false)
	_sfx.streams["jing_splash"] = _sound(true)
	_sword.mesh = Jian.new().build()
	add_child(_sword)
	var paint := ShaderMaterial.new()
	paint.shader = preload("mounts_trail.gdshader")
	_drift.material_override = paint
	_drift.mesh = _ribbon
	_drift.extra_cull_margin = .1
	_drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drift)

# Noise through a short resonator for a hoof striking stone, or a soft
# scattering of droplets. Both use the existing effects bus and player pool.
func _sound(water: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := int((.52 if water else .19)*rate)
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	var low := 0.0
	var high := 0.0
	for i in count:
		var t := float(i)/rate
		var noise := _rng.randf_range(-1.0,1.0)
		low = lerpf(low,noise,.094)
		high = lerpf(high,noise,.47)
		var sample := 0.0
		if water:
			var bubbles := maxf(0.0,sin(t*138.0+sin(39.0*t)*3.6))
			sample = (low*.91+high*(.16+.33*bubbles))*sin(t/.52*PI)*exp(-t*2.1)
		else:
			var hit := sin(TAU*t*(183.-124.*t))+sin(TAU*t*(322.-216.*t))*.43
			sample = .44*hit*exp(-32.*t)+high*.64*exp(-97.*t)+low*.61*exp(-22.*t)
			if t>.039:
				sample += (high*.46+sin(t*1460.)*.16)*exp(-83.*(t-.039))
		bytes.encode_s16(2*i,int(clampf(sample,-.98,.98)*32767))
	var sound := AudioStreamWAV.new()
	sound.mix_rate = rate
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.data = bytes
	return sound

func hoof(i: int,pace: float) -> void:
	_sfx.play("jing_hoof",-12.+minf(6.,pace*.37),_rng.randf_range(.92,1.07)-.052*(i>>1))

func reset() -> void:
	_sword.hide()
	_drift.hide()
	_trail.clear()
	_born.clear()
	_ribbon.clear_surfaces()

func splash(strength: float) -> void:
	_sfx.play("jing_splash",-6.+6.*strength,_rng.randf_range(.8,1.14))

func _record(frame: Transform3D, speed: float, time: float, dt: float) -> void:
	if not _trail.is_empty():
		var jump := frame.origin-_trail[0].origin
		# An origin rebase moves previous samples too. A teleport starts a
		# new trail instead of leaving a bright line across the map.
		var shift := (jump/512.).round()*512.
		if (jump-shift).length() > maxf(3.,speed*dt*1.6) or time < _born[0]:
			_trail.clear()
			_born.clear()
		elif shift != Vector3.ZERO:
			for i in _trail.size():
				_trail[i].origin += shift
	while not _born.is_empty() and time-_born[-1] > WAKE_TIME:
		_born.pop_back()
		_trail.pop_back()
	if not _born.is_empty() and time <= _born[0]:
		_trail[0] = frame
		return
	if _born.size() > 1 and time-_born[1] < .016:
		_born[0] = time
		_trail[0] = frame
	else:
		_born.push_front(time)
		_trail.push_front(frame)

func flight(frame: Transform3D,speed: float,time: float,dt: float) -> void:
	_sword.show()
	_sword.transform = frame.translated_local(-Y*.072)
	var rush := smoothstep(1.6,31.,speed)
	_sword.set_instance_shader_parameter("flight",Vector2(rush,time))
	_ribbon.clear_surfaces()
	_drift.hide()
	if rush <= 0.:
		_trail.clear()
		_born.clear()
		return
	_record(_sword.transform,speed,time,dt)
	if _trail.size() < 2: return
	_drift.show()
	for side: float in [-1.,1.]:
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in _trail.size():
			var u := (time-_born[i])/WAKE_TIME
			var offset := Jian.WING_TIP
			offset.x = side*(offset.x+u*.17)
			offset.y += u*(.061*sin(8.*u+side*2.+time*3.)-.1)
			var p := _trail[i]*offset
			var before := _trail[maxi(0,i-1)].origin
			var after := _trail[mini(_trail.size()-1,i+1)].origin
			var axis := (after-before).normalized()
			_ribbon.surface_set_normal(axis if axis != Vector3.ZERO else _trail[i].basis.z)
			_ribbon.surface_set_color(Color(.71,.83,1.,rush))
			_ribbon.surface_set_uv(Vector2(u,0.))
			_ribbon.surface_add_vertex(p)
			_ribbon.surface_set_uv(Vector2(u,1.))
			_ribbon.surface_add_vertex(p)
		_ribbon.surface_end()
