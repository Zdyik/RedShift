extends RefCounted
## Two scales of light from one fixture. The frosted glass lights the
## upper storeys and long wet reflections. The mouth of the shade lights
## the ground through the actual fence, furniture and foliage.
const Batch = preload("batch.gd")
const GROUP:=&"brumere_gas"
const LINES:=256

# One signal per service line, evaluated once for all the lights and
# all the glass. Never restart an oscillator on stream-in or a rebase.
class Burner extends OmniLight3D:
	var line:int
	var nominal:float
	var shade:SpotLight3D
	var down:float
	var tint:Color
	var reach2:float

	func apply(delta:float)->void:
		var flow:=1.+delta
		var chill:=maxf(-delta,0.)
		var hue:=Color(tint.r,tint.g*(1.-.14*chill),tint.b*(1.-.29*chill))
		light_energy=nominal*flow
		light_color=hue
		if shade:
			shade.light_energy=down*flow
			shade.light_color=hue

var clock:=0.
var until_refresh:=0.
var last_eye:=Vector3.INF
var active:Array[Burner]=[]
var supply:=PackedFloat32Array()

func _init()->void:
	supply.resize(LINES)

static func pressure(i:int,t:float)->float:
	# Slow variations in supply, the flutter of the mantle in a draught
	# and a rarer loss of pressure with a slow, uneven recovery.
	var phase:=float((i*173+47)%256)/256.
	var rate:=float((i*67+9)%251)/251.
	var x:=t*(.883+.247*rate)+phase*27.57
	var flow:=.072*sin(2.73*x)+.047*sin(6.23*x+.41)+.033*sin(13.4*x+i)+.017*sin(23.72*x)
	var interval:=5.4+5.23*rate
	var elapsed:=fposmod(t+phase*interval+.31*sin(.817*x),interval)
	if elapsed<1.48:
		var dip:=smoothstep(.0,.19,elapsed)*(1.-smoothstep(.286,.895,elapsed))
		var catch:=smoothstep(.64,.811,elapsed)*(1.-smoothstep(.88,1.318,elapsed))
		var depth:=.429+.178*sin(.41*t+float(i))+.113*rate
		flow-=depth*(dip+.44*catch)
	return clampf(flow,-.794,.18)

func advance(world:Node,cam:Camera3D,glass:ShaderMaterial,dt:float)->void:
	clock+=dt
	for i in LINES:supply[i]=pressure(i,clock)
	glass.set_shader_parameter("supply",supply)
	until_refresh-=dt
	var eye:=cam.global_position
	if until_refresh<=0. or eye.distance_squared_to(last_eye)>16.:
		until_refresh=.19
		last_eye=eye
		active.clear()
		for lamp:Burner in world.get_tree().get_nodes_in_group(GROUP):
			if eye.distance_squared_to(lamp.global_position)<lamp.reach2 and world.is_ancestor_of(lamp):
				active.append(lamp)
	for lamp in active:
		if is_instance_valid(lamp):lamp.apply(supply[lamp.line])

static func install(b:Batch,lamp:Burner,line:int,shade:SpotLight3D=null)->void:
	lamp.line=line
	lamp.nominal=lamp.light_energy
	lamp.tint=lamp.light_color
	lamp.reach2=pow(lamp.distance_fade_begin+lamp.distance_fade_length+9.,2.)
	lamp.shade=shade
	if shade:lamp.down=shade.light_energy
	lamp.add_to_group(GROUP)
	b.root.add_child(lamp)

static func downlight(b:Batch,mouth:Vector3,hue:Color,watts:float,wall:=false)->SpotLight3D:
	if not b.palette.get("gas_shadows",false): return null
	var pool := SpotLight3D.new()
	pool.name = "Shade"
	pool.transform = Transform3D(Basis.looking_at(Vector3.DOWN,Vector3.BACK),mouth+b.shift)
	pool.light_color = hue
	pool.light_energy = watts
	# The fixed, high shade covers a small depth range below its
	# reflector. A filtered shadow edge suffices across this footprint.
	pool.light_size = 0.
	pool.light_specular = .38
	pool.light_volumetric_fog_energy = .08
	pool.spot_range = 4.9 if wall else 10.65
	pool.spot_angle = 71. if wall else 65.
	pool.spot_angle_attenuation = .84
	pool.spot_attenuation = 1.24
	pool.shadow_enabled = true
	pool.shadow_bias = .012
	pool.shadow_normal_bias = .19
	pool.shadow_blur = 1.43
	# Keep the shadow and light on the same fade. Short shadows at a
	# service entrance use only a spot, never six omni shadow faces.
	pool.distance_fade_enabled = true
	pool.distance_fade_begin = 5. if wall else 8.
	pool.distance_fade_shadow = pool.distance_fade_begin
	pool.distance_fade_length = 4. if wall else 7.
	b.root.add_child(pool)
	return pool

static func sconce(b: Batch, globe: Vector3, address: int,wall:=false) -> void:
	var wick := float((address>>5)&31)/31.
	var lamp := Burner.new()
	lamp.name = "Sconce"
	lamp.position = b.shift+globe
	lamp.light_color = Color("ffb471").lerp(Color("ffe2a8"),wick*.69)
	lamp.light_size = .124
	lamp.light_energy = (.72+.83*wick)*(.83 if wall else 1.)
	lamp.light_specular = .46
	lamp.light_volumetric_fog_energy = .38
	lamp.omni_range = 6.9+wick*1.6
	lamp.omni_attenuation = 1.21
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 35.
	lamp.distance_fade_length = 29.
	var shade:SpotLight3D
	if wall:shade=downlight(b,globe-Vector3.UP*.31,lamp.light_color,1.69+wick*.75,true)
	install(b,lamp,b.gas_line(globe),shade)
