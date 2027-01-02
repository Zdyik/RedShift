extends RefCounted
## Shared rain field optics. Only the motion of the camera is relative.
## Streak centres, drift, light positions and shelter all live in world space.
const Lights=preload("rain_lights.gd")
const TILE:=256
const CONTACT_CELLS:=48*48+3*16*16
const SPRAY_COUNT:=3*CONTACT_CELLS
var spray_count:=0
static var _atlas:ImageTexture
var _lights:Lights
var _receivers:=preload("rain_receivers.gd").new()
var _lens_id:=0
var _eye:=Vector3.ZERO
var _speed:=Vector3.ZERO
var _drift:=Vector2.ZERO

func _init(world:Node,material:ShaderMaterial)->void:
	_lights=Lights.new(world)
	if not _atlas:_atlas=_build_atlas()
	material.set_shader_parameter("rain_grains",_atlas)

func spray(mat:ShaderMaterial,rate:float,high:=true)->int:
	var next:=(SPRAY_COUNT if high else CONTACT_CELLS) if rate>.26 else 0
	if next!=spray_count:
		spray_count=next
		mat.set_shader_parameter("spray_count",next)
	return next

# 16 independent realizations of a small airborne packet. R contains
# short exposures, G a looser set of scattered beads used in ground spray.
# Transparent gutters and filtered mip levels keep subpixel drops stable.
static func _build_atlas()->ImageTexture:
	var rng:=RandomNumberGenerator.new()
	rng.seed=70367
	var side:=TILE*4
	var data:=PackedByteArray()
	data.resize(side*side*2)
	for layer in 16:
		var corner:=TILE*((layer%4)+floori(layer/4.)*side)
		for channel in 2:
			for i in (185 if channel==0 else 73):
				var x:=rng.randi_range(8,TILE-9)
				var y:=rng.randi_range(15,TILE-16)
				var length:=rng.randi_range(4,12) if channel==0 else rng.randi_range(2,6)
				var gain:=rng.randf_range(.32,1.)*smoothstep(0.,38.,minf(x,TILE-x))
				var glint:=rng.randf_range(-.75,.75)
				for j in range(-length,length+1):
					var t:=float(j)/length
					var value:=gain*(1.-t*t)*(.59+.41*exp(-33.*(t-glint)*(t-glint)))
					var k:=2*(corner+x+(y+j)*side)+channel
					var edge:=roundi(value*(48. if channel==0 else 118.))
					data[k-2]=maxi(data[k-2],edge)
					data[k]=maxi(data[k],roundi(value*255.))
					data[k+2]=maxi(data[k+2],edge)
	var field:=Image.create_from_data(side,side,false,Image.FORMAT_RG8,data)
	field.generate_mipmaps()
	return ImageTexture.create_from_image(field)

func update(dt:float,lens:Camera3D,mat:ShaderMaterial,wind:Vector2,active:bool)->void:
	if not lens:return
	var shift:=lens.global_position-_eye
	if _lens_id!=lens.get_instance_id() or shift.length_squared()>16. or dt<=0.:
		_speed=Vector3.ZERO
	else:
		_speed=_speed.lerp((shift/dt).limit_length(26.),1.-exp(-dt*21.))
	_eye=lens.global_position
	_lens_id=lens.get_instance_id()
	_drift=(_drift+wind*dt).posmod(48.)
	if not active:return
	mat.set_shader_parameter("rain_drift",_drift)
	mat.set_shader_parameter("rain_carrier",wind)
	mat.set_shader_parameter("rain_eye_velocity",_speed)
	_lights.update(dt,lens,mat)
	_receivers.update(dt,lens,mat)
