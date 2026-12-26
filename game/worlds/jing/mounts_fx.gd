extends Node3D
## One jian and one translucent ribbon mesh. Sword trails follow the actual
## flight path including turns. A boat wake widens from the hull on the water.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("e6b866")
const JADE := Color("247673")
const BRIGHT := Color("8bfff2")
var _sfx: Sfx
var _sword := MeshInstance3D.new()
var _drift := MeshInstance3D.new()
var _glow := OmniLight3D.new()
var _ribbon := ImmediateMesh.new()
var _trail: Array[Transform3D] = []
var _f := Forge.new()
var _rng := RandomNumberGenerator.new()
var _foamy := false

func setup(sfx: Node) -> void:
	_sfx = sfx
	_rng.seed = 58219
	_sfx.streams["jing_hoof"] = _sound(false)
	_sfx.streams["jing_splash"] = _sound(true)
	_build_sword()
	add_child(_sword)
	_glow.light_color = BRIGHT
	_glow.omni_range = 2.9
	_glow.light_energy = .72
	_glow.position = Y*.16
	_sword.add_child(_glow)
	var paint := ShaderMaterial.new()
	paint.shader = preload("mounts_trail.gdshader")
	_drift.material_override = paint
	_drift.mesh = _ribbon
	_drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drift)

func _blade(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var i := _f._pos.size()
	var n := (b-a).cross(d-a).normalized()
	for p: Vector3 in [a,b,c,d]:
		_f._v(p,n,Vector2(p.x,p.z),Vector2.ONE)
	_f._idx.append_array(PackedInt32Array([i,i+2,i+1,i,i+3,i+2]))

func _build_sword() -> void:
	# A shallow, diamond-section blade with a luminous fuller, double quillon,
	# jade disc pommel and bound grip. Local -Z points toward the tip.
	for side: float in [-1.,1.]:
		for face: float in [-1.,1.]:
			var spine := Vector3(0,.075*face,0)
			var a := Vector3(.23*side,0,.94)
			var b := Vector3(.165*side,0,-1.638)
			var c := Vector3(0,0,-2.49)
			_f.paint(Color("b4dae0"),.24,.71,.41)
			if face*side>0.0:
				_blade(a,b,spine-Z*1.638,spine+Z*.94)
				_blade(b,c,Z*(-2.46)+spine*.012,spine-Z*1.638)
			else:
				_blade(spine+Z*.94,spine-Z*1.638,b,a)
				_blade(spine-Z*1.638,Z*(-2.46)+spine*.012,c,b)
		_f.paint(BRIGHT,.17,.36,3.1)
		_f.rod(Vector3(side*.23,0,.94),Vector3(side*.165,0,-1.64),.018,.015)
		_f.rod(Vector3(side*.165,0,-1.64),-Z*2.49,.015,.005)
		_f.paint(GOLD,.29,.81)
		_f.pipe([Z*1.03,Vector3(side*.24,0,.96),Vector3(side*.354,0,.83),Vector3(side*.438,0,.804)],.059)
		_f.rod(Vector3(side*.438,0,.804),Vector3(side*.474,0,.596),.058,.003)
		_f.paint(JADE,.21,.39)
		_f.rod(Z*.908,Vector3(side*.312,0,.81),.073,.029)
		for i in 7:
			var z := -.64-i*.111
			_f.paint(GOLD,.39,.68)
			_f.rod(Vector3(0,.081,z),Vector3(side*.104,.045,z-.118),.011)
	_f.paint(GOLD,.29,.72)
	_f.rod(Z*.94,Z*1.79,.09,.072)
	_f.ring(Z*1.91,Y,.138,.039,28,8)
	_f.paint(JADE,.29,.14)
	_f.ball(Z*.957,Vector3(.193,.105,.19))
	for i in 12:
		_f.ring(Z*(1.152+i*.052),Z,.073,.022,16,5)
	_f.paint(BRIGHT,.16,.41,3.5)
	_f.ball(Vector3(0,.092,.967),Vector3(.078,.036,.072))
	_f.ball(Z*1.91,Vector3.ONE*.077)
	_sword.mesh = _f.mesh()
	var finish := ShaderMaterial.new()
	finish.shader = preload("mounts_finish.gdshader")
	_sword.material_override = finish
	_f = null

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
	_ribbon.clear_surfaces()

func splash(strength: float) -> void:
	_sfx.play("jing_splash",-6.+6.*strength,_rng.randf_range(.8,1.14))

func _pair(p: Vector3,arm: Vector3,u: float,opacity: float) -> void:
	_ribbon.surface_set_color(Color(.49,.82,.88,opacity) if _foamy else Color(.13,1.,.91,opacity))
	_ribbon.surface_set_uv(Vector2(u,0.0))
	_ribbon.surface_add_vertex(p-arm)
	_ribbon.surface_set_uv(Vector2(u,1.0))
	_ribbon.surface_add_vertex(p+arm)

func flight(frame: Transform3D,speed: float,time: float,dt: float) -> void:
	_sword.show()
	_sword.transform = frame.translated_local(-Y*.072)
	_foamy = false
	if not _trail.is_empty():
		var jump := frame.origin-_trail[0].origin
		if jump.length_squared()>10000.:
			var shift := (jump/512.).round()*512.
			for i in _trail.size():
				_trail[i].origin += shift
	if _trail.is_empty() or (dt>0.0 and frame.origin.distance_to(_trail[0].origin)>.19):
		_trail.push_front(frame)
		if _trail.size()>38: _trail.pop_back()
	_drift.show()
	_ribbon.clear_surfaces()
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 53:
		var a := i*TAU/52.0
		var d := Vector3(cos(a),.0,sin(a))
		_pair(frame*(d*.62-Y*.185),frame.basis*d*.096,a,.65+.16*sin(8.*a-3.*time))
	_ribbon.surface_end()
	if _trail.size()<2 or speed<.9: return
	for strand in 3:
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in _trail.size():
			var u := float(i)/(_trail.size()-1)
			var angle := TAU*strand/3.0+u*5.1-time*2.65
			var axis := Vector3(cos(angle),sin(angle),0.)
			var pose := _trail[i]
			var p := pose*(Z*.85+axis*(.19+u*.91)-Y*.21)
			var arm := pose.basis*axis*(.21-.126*u)
			_pair(p,arm,u,(1.-u)*minf(1.0,speed*.099))
		_ribbon.surface_end()

func wake(frame: Transform3D,speed: float,time: float) -> void:
	_foamy = true
	_drift.visible = absf(speed)>.2
	if not _drift.visible: return
	_ribbon.clear_surfaces()
	var across := frame.basis.x
	for side: float in [-1.,1.]:
		for band in 2:
			_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in 24:
				var u := i/23.
				var distance := u*(7.2+absf(speed)*.79)
				var foam := sin(distance*3.9-time*4.7+band)
				var w := .68+distance*(.27+.083*band)+.16*foam
				var p := frame*(Z*signf(speed)*(distance-2.86)+X*w*side)
				p.y = .037+.016*foam
				_pair(p,across*(.162+u*.61),u,(1.0-u)*minf(.53,absf(speed)*.09)*(.73+.27*foam))
			_ribbon.surface_end()
