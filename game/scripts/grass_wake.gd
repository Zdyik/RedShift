extends RefCounted
## The player capsule sweeps through live blades. Keep this separate
## from the footprint solver, which records lasting changes to the soil.
const STEP:=.108
const NAMES:=[&"air_track_0",&"air_track_1",&"air_track_2",&"air_track_3",&"air_track_4",&"air_track_5",&"air_track_6"]
static var owner_id:=0
var path:=PackedVector3Array()
var force:=PackedFloat32Array()
var values:=PackedVector4Array()
var clock:=0.
var last:=Vector3.INF
var strength:=0.
var grounded:=false
var awake:=false

func _init()->void:
	path.resize(6)
	force.resize(6)
	values.resize(7)

func shift(delta:Vector3)->void:
	if not last.is_finite():return
	last+=delta
	for i in path.size():path[i]+=delta

static func recovery(age:float)->float:
	# A stem goes through neutral, overshoots and returns at rest.
	var t:=maxf(.0,age-.052)
	return exp(-5.1*t)*cos(12.6*t)*(1.-smoothstep(.38,.54,age))

func sample(pos:Vector3,dt:float,touch:bool)->void:
	# Continue releasing the last footprint instead of dragging the blades
	# along with the airborne capsule. Landing starts a separate stroke.
	if not touch and last.is_finite():
		pos=last
	if not last.is_finite() or dt>.24 or pos.distance_squared_to(last)>4.:
		path.fill(pos)
		force.fill(0.)
		last=pos
		clock=0.
		strength=0.
		grounded=touch
	var speed:=pos.distance_to(last)/maxf(.001,dt)
	var target:=(.20+.80*smoothstep(.16,4.9,speed)) if touch else .0
	var old:=strength
	strength=lerpf(strength,target,1.-exp(-dt*(27. if target>strength else 13.)))
	var base:=last
	# Avoid writing a trail across flight paths, lifts and teleports.
	if not grounded and touch:
		last=pos
		path.fill(pos)
		force.fill(.0)
		strength=0.
		old=0.
		base=pos
	clock+=dt
	while clock>=STEP:
		clock-=STEP
		for i in range(5,0,-1):
			path[i]=path[i-1]
			force[i]=force[i-1]
		var f:=clampf(1.-clock/maxf(dt,.0001),.0,1.)
		path[0]=base.lerp(pos,f)
		force[0]=lerpf(old,strength,f)
	last=pos
	grounded=touch
	values[0]=Vector4(pos.x,pos.y,pos.z,strength)
	awake=strength>.001
	for i in path.size():
		var d:=path[i]
		var amount:=force[i]*recovery(clock+i*STEP)
		values[i+1]=Vector4(d.x,d.y,d.z,amount)
		awake=awake or absf(amount)>.001
	if not awake:values.fill(Vector4.ZERO)

func follow(pos:Vector3,dt:float,touch:bool)->void:
	if dt<=.0:return
	sample(pos,dt,touch)
	if not awake:
		clear()
		return
	owner_id=get_instance_id()
	for i in NAMES.size():RenderingServer.global_shader_parameter_set(NAMES[i],values[i])

func clear()->void:
	last=Vector3.INF
	if owner_id!=get_instance_id():return
	owner_id=0
	for name in NAMES:RenderingServer.global_shader_parameter_set(name,Vector4.ZERO)
