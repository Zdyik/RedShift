extends RefCounted
## One independent foam response per nearby sofa or quilt. All positions
## are relative to the streamed unit. No per-frame mesh uploads.
var sofa:MeshInstance3D
var target:Node3D
var side:=0.
var load_now:=0.
var speed:=0.
var bed_left:=Vector2.ZERO
var bed_right:=Vector2.ZERO
var fall:=0.
var in_contact:=false
var previous:=Vector3.INF

func _spring(wanted:float,dt:float):
	# Analytic critically damped step. Use the same relaxation at low and
	# high render rates. Compress faster than the foam recovers.
	var w:=27. if wanted>load_now else 8.
	var old:=load_now-wanted
	var e:=exp(-w*dt)
	var c:=speed+w*old
	load_now=wanted+(old+c*dt)*e
	speed=(speed-w*c*dt)*e
	if absf(load_now-wanted)<.0004 and absf(speed)<.004:
		load_now=wanted
		speed=0.

# The table blocks a full standing capsule in front of the left cushion.
# Approach through the open side and look across the seat to select it.
func _side(unit:Node3D,p:PlayerTP)->float:
	var pos:=unit.to_local(p.global_position)
	var view:=unit.global_basis.inverse()*(-p.cam.global_basis.z)
	if view.z<-.32 and pos.z<.34 and absf(pos.x)<.61:
		var aim:=pos.x+view.x*(pos.z+.509)/(-view.z)
		if absf(aim)<1.05 and absf(aim)>.065:return signf(aim)
	return 1. if pos.x>=0. else -1.

func can_sit(unit:Node3D,p:PlayerTP)->bool:
	if not is_instance_valid(sofa) or not p.is_on_floor() or p.velocity.length_squared()>.16:return false
	var pos:=unit.to_local(p.global_position)
	if absf(pos.y)>.13 or absf(pos.x)>.735 or pos.z<.025 or pos.z>.57:return false
	# The coffee table leaves only a narrow passage on the left side.
	if pos.x<0. and pos.z>.23:return false
	return load_now<.04 or _side(unit,p)==side

func sit(unit:Node3D,p:PlayerTP)->bool:
	if not can_sit(unit,p):return false
	side=_side(unit,p)
	if not target:
		target=Node3D.new()
		target.name="SeatAnchor"
		unit.add_child(target)
		target.rotation.y=PI
	target.position=Vector3(.326*side,.162,-.509)
	p.rest_target=target
	return true

func _sofa(room,p:PlayerTP,dt:float):
	var seated:=is_instance_valid(target) and is_instance_valid(p) and p.rest_target==target
	if not seated and load_now==0.:return
	var was:=load_now
	_spring(smoothstep(.24,.86,p.rest_blend) if seated else 0.,dt)
	if load_now==was:return
	var value:=clampf(load_now,0.,1.)
	sofa.set_blend_shape_value(0,value if side<0. else 0.)
	sofa.set_blend_shape_value(1,value if side>0. else 0.)
	room._local_shell().set_shader_parameter(&"seat_force",side*value)
	target.position.y=.162-.074*value

func _quilt(room,unit:Node3D,p:PlayerTP,dt:float):
	var touch:=false
	var local:=Vector3.INF
	if is_instance_valid(p) and not p.passenger:
		local=unit.to_local(p.global_position)
		touch=p.is_on_floor() and absf(local.x)<1.065 and local.z> -1.39 and local.z<.344 and absf(local.y-.76)<.059
		if not touch and local.y>.77 and previous.is_finite() and previous.distance_squared_to(local)<1.:
			fall=clampf((previous.y-local.y)/maxf(dt,.001),0.,7.)
	previous=local
	if touch:
		# The ankles already follow the walking cycle. Only sample the
		# horizontal projection. The collision capsule supplies the height.
		var a:=unit.to_local(p.actor.J.an_l.global_position)
		var b:=unit.to_local(p.actor.J.an_r.global_position)
		bed_left=Vector2(a.x,a.z)
		bed_right=Vector2(b.x,b.z)
		if not in_contact:
			speed=minf(36.,fall*5.)
			fall=0.
	elif load_now==0.:
		in_contact=false
		return
	in_contact=touch
	var was:=load_now
	_spring(1. if touch else 0.,dt)
	if not touch and was==load_now:return
	var mat:ShaderMaterial=room._local_shell()
	var depth:=minf(1.24,load_now)
	mat.set_shader_parameter(&"foot_load",depth)
	mat.set_shader_parameter(&"feet_xz",Vector4(bed_left.x,bed_left.y,bed_right.x,bed_right.y))
	if touch:p.soft_depth=.049*depth

func advance(room,unit:Node3D,p:PlayerTP,dt:float):
	if is_instance_valid(sofa):_sofa(room,p,dt)
	elif room.bedroom:_quilt(room,unit,p,dt)

func reset(room):
	if load_now==0.:return
	load_now=0.
	speed=0.
	in_contact=false
	if is_instance_valid(sofa):
		for j in 2:sofa.set_blend_shape_value(j,0.)
		room._local_shell().set_shader_parameter(&"seat_force",0.)
	elif room.bedroom:
		room._local_shell().set_shader_parameter(&"foot_load",0.)
