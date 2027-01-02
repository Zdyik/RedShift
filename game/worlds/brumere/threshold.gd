extends Node3D
## Each doorway lives under its own streamed block. Hinge transforms are
## local to that block, with +Z towards the street. Open doors retain their
## state in this world's palette when the block is rebuilt or rebased.
const Batch:=preload("batch.gd")
const Leaves:=preload("threshold_leaves.gd")
const GROUP:=&"brumere_thresholds"
const Y:=Vector3.UP
const SWING:=1.56556
var cathedral:=false
var half:=1.
var thickness:=.074
var height:=2.65
var target:=false
var blocked:=false
var fraction:=0.:
	set(value):
		fraction=clampf(value,0.,1.)
		if not leaves.is_empty():_place()
var leaves:Array[AnimatableBody3D]=[]
var _panels:Array[MeshInstance3D]=[]
var _walker:Node3D
var _states:Dictionary
var _key:Vector4i
var _speed:=0.
var _delay:=0.
var _unlatched:=0.
var _sfx:Sfx
var _groan:AudioStreamPlayer3D
var _spill:SpotLight3D
var _skylight:SpotLight3D
var _receivers:Array[GeometryInstance3D]=[]
var _shadows:=false

static func install(b:Batch,at:Vector3,out:Vector3,width:float,h:float,minster:=false)->Node3D:
	var door:=new()
	door.name="GreatDoors" if minster else "StreetDoors"
	door.cathedral=minster
	door.half=width*.5
	door.height=h
	door.thickness=.212 if minster else .074
	door.transform=Transform3D(Basis(Y.cross(out),Y,out),at+b.shift)
	door._walker=b.palette.get("threshold_walker")
	door._sfx=b.palette.get("threshold_sfx")
	door._shadows=b.palette.get("gas_shadows",false)
	if not b.palette.has("open_thresholds"):b.palette.open_thresholds={}
	door._states=b.palette.open_thresholds
	door._key=Vector4i(b.district_key,roundi(at.x*100.),roundi(at.z*100.),roundi(h*100.))
	door.target=door._states.has(door._key)
	var box:=BoxShape3D.new()
	box.size=Vector3(door.half,h,door.thickness)
	for s:float in [-1.,1.]:
		var leaf:=AnimatableBody3D.new()
		leaf.sync_to_physics=false
		leaf.position=Vector3(s*door.half,0.,-door.thickness*.5)
		if b.collision:
			var body:=CollisionShape3D.new()
			body.position=Vector3(-s*door.half*.5,h*.5,door.thickness*.5)
			body.shape=box
			leaf.add_child(body)
		var carving:=Leaves.make(b,door.half,h,door.thickness,s,minster)
		# Keep the exterior light layer as well as the room's private
		# one; a closed door is visible from either side.
		carving.layers|=preload("sanctuary.gd").LAYER if minster else preload("interiors.gd").ROOM_LAYER
		leaf.add_child(carving)
		door._panels.append(carving)
		door.leaves.append(leaf)
		door.add_child(leaf)
	if minster:
		var anchor:=Leaves.sockets(b,door.half,h,door.thickness)
		anchor.layers=door._panels[0].layers
		door.add_child(anchor)
	door.fraction=1. if door.target else 0.
	door.add_to_group(GROUP)
	door.set_physics_process(false)
	b.root.add_child(door)
	return door

func prompt()->String:
	if blocked:return "Stand back from the doors"
	if _delay>0. or _speed!=0.:return "E   Reverse doors"
	var what:="minster doors" if cathedral else ("shop doors" if get_meta("use","")=="shop" else "house doors")
	return ("E   Close " if target else "E   Open ")+what

# Check the walker, not the third-person camera. A distant entrance cannot
# be operated through an adjoining room or from the overhead survey.
static func nearby(player:PlayerTP):
	var best=null
	var distance:=INF
	var direction:=Vector3.FORWARD.rotated(Y,deg_to_rad(player.yaw))
	for door in player.get_tree().get_nodes_in_group(GROUP):
		if door.is_queued_for_deletion() or not door.is_visible_in_tree():continue
		if door._walker!=null and door._walker!=player:continue
		var v:Vector3=door.global_position-player.global_position
		var d:=v.length_squared()
		if d>=distance or d>(14.8 if door.cathedral else 7.6) or absf(v.y)>.85:continue
		if absf(v.dot(door.global_basis.x))>door.half+.26:continue
		v.y=0.
		if d>.49 and v.normalized().dot(direction)<.42:continue
		best=door
		distance=d
	return best

func _angle(t:float,index:int)->float:
	# The meeting stile lifts clear before the other leaf starts to swing.
	# On return the rebated leaf arrives last and the crossbolt can seat.
	var lag:=.082 if cathedral else .031
	var u:=clampf((t-index*lag)/(1.-lag),0.,1.)
	# Heavy leaves carry a little speed into their stops. Independently
	# phased leaves seat in reverse order when the player turns them back.
	return SWING*lerpf(u*u*(3.-2.*u),u,.135 if cathedral else .047)

func opening_clear()->bool:
	var gap:=0.
	for i in 2:
		var a:=_angle(fraction,i)
		gap+=half*(1.-cos(a))-thickness*sin(a)
	return gap>2.*PlayerTP.RADIUS+.16

func _bolt(amount:float)->void:
	if _unlatched==amount:return
	_unlatched=amount
	_panels[0].set_instance_shader_parameter("unlatched",smoothstep(.0,1.,amount))

func _place()->void:
	if fraction>0.:_bolt(1.)
	elif _speed==0. and _delay==0.:_bolt(0.)
	for i in leaves.size():
		var angle:=_angle(fraction,i)
		leaves[i].rotation.y=angle*(1. if i==0 else -1.)
		# A little play in the knocker as the leaf picks up speed and
		# comes to rest. The opposite side of the pin stays in its socket.
		var a:=PI*angle/SWING
		var sway:=sin(a)*(.074+.112*sin(a*(6.7 if cathedral else 2.8)+i*.83))
		_panels[i].set_instance_shader_parameter("sway",sway)
	_aperture()

func bind_floor(surface:GeometryInstance3D)->void:
	_receivers.append(surface)
	_aperture()

func _borrow(day:bool)->SpotLight3D:
	var cone:=SpotLight3D.new()
	cone.name="SkyThroughOpening" if day else "HallThroughOpening"
	# The interior source is beyond the arc of the leaves, otherwise
	# the door itself swings over the light before the passage clears.
	var run:=half*1.31+.38
	cone.position=Vector3(0.,height*(.92 if day else .71),run if day else -run)
	cone.rotation=Vector3(-.65 if day else -.59,0. if day else PI,0.)
	cone.light_color=Color("b7d6fc") if day else Color("ffc184")
	cone.spot_range=run+(9.7 if cathedral else 5.4)
	cone.spot_attenuation=1.34
	cone.spot_angle=43. if cathedral else 37.
	cone.light_size=.243 if day else .16
	cone.light_specular=.344 if day else .256
	cone.light_volumetric_fog_energy=.27 if day else .114
	# The floor and leaves receive outside light, the street receives
	# inside light. Prevent illumination through adjacent shop fronts.
	cone.light_cull_mask=(preload("sanctuary.gd").LAYER if cathedral else preload("interiors.gd").ROOM_LAYER) if day else 1
	cone.shadow_enabled=_shadows
	cone.shadow_bias=.029
	cone.shadow_normal_bias=.55
	cone.distance_fade_enabled=true
	cone.distance_fade_begin=17.
	cone.distance_fade_shadow=15.
	cone.distance_fade_length=6.
	add_child(cone)
	return cone

func _aperture()->void:
	var edges:=Vector4.ZERO
	for i in 2:
		var a:=_angle(fraction,i)
		var lip:=thickness*.79/half
		edges[i*2]=maxf(0.,1.-cos(a)-lip*sin(a))
		edges[i*2+1]=sin(a)+lip*(1.-cos(a))
	for surface in _receivers:
		surface.set_instance_shader_parameter("leaf_edges",edges)
	var gap:=(edges.x+edges.z)*.5
	if gap>.001 and not _spill:
		_spill=_borrow(false)
		_skylight=_borrow(true)
	if not _spill:return
	var lit:=gap>.001
	_spill.visible=lit
	_skylight.visible=lit
	var flux:=smoothstep(.001,.28,gap)*(.47+.53*gap)
	_skylight.light_energy=flux*(25. if cathedral else 6.8)
	_spill.light_energy=flux*(12. if cathedral else 4.6)
	if not _shadows:
		# Restrict unshadowed illumination to the visible opening.
		_spill.spot_angle=lerpf(3.,27.,gap)
		_skylight.spot_angle=lerpf(4.,30.,gap)

func toggle()->void:
	if blocked:_speed=0.
	target=not target
	blocked=false
	if target:_states[_key]=true
	else:_states.erase(_key)
	# Stop the bolt only at the jamb. Mid-swing reversals should keep
	# carrying momentum without retriggering the lock or cutting the creak.
	_delay=0.
	if fraction==0.:
		_delay=(1.-_unlatched)*(.283 if cathedral else .074) if target else _unlatched*(.176 if cathedral else .072)
		if target and _sfx:
			_sfx.play_at("clunk",global_position+Y*(2.15 if cathedral else 1.5),self,-8. if cathedral else -18.,.694 if cathedral else 1.24)
	set_physics_process(true)

func _start_sound()->void:
	if not _sfx:return
	if not _groan:
		_groan=AudioStreamPlayer3D.new()
		_groan.stream=_sfx.stream("door")
		_groan.bus=Sfx.FX
		_groan.position=Y*1.14
		_groan.unit_size=4.
		_groan.max_distance=19.
		_groan.volume_db=-7. if cathedral else -17.
		_groan.pitch_scale=.488 if cathedral else 1.32
		add_child(_groan)
	_groan.play()

# Sweep each leaf against the character's horizontal capsule. Keep the
# collision active throughout the swing. Only motion away from an occupant
# is permitted inside the safety margin, preventing a closing pair of
# doors from pinning someone to the stone jamb.
func _distance(p:Vector3,i:int,t:float)->float:
	var s:=1. if i==0 else -1.
	var local:=(p-leaves[i].position).rotated(Y,-s*_angle(t,i))
	var dx:=maxf(0.,absf(local.x*s-half*.5)-half*.5)
	var dz:=maxf(0.,absf(local.z-thickness*.5)-thickness*.5)
	return dx*dx+dz*dz

func _obstructed(next:float)->bool:
	if not is_instance_valid(_walker) or not _walker.is_inside_tree():return false
	var p:=to_local(_walker.global_position)
	if p.y>height or p.y< -PlayerTP.HEIGHT or absf(p.z)>half+1.:return false
	const SAFE:=PlayerTP.RADIUS+.093
	for i in 2:
		var d:=_distance(p,i,next)
		if d<SAFE*SAFE and d<_distance(p,i,fraction)-.0000001:return true
	return false

func _physics_process(dt:float)->void:
	if _delay>0.:
		_delay=maxf(0.,_delay-dt)
		if target:
			_bolt(1.-_delay/(.283 if cathedral else .074))
		else:
			_bolt(_delay/(.176 if cathedral else .072))
			if _delay==0.:
				if _sfx:_sfx.play_at("clunk",global_position+Y*(2.15 if cathedral else 1.5),self,-8. if cathedral else -17.,.831 if cathedral else 1.31)
				set_physics_process(false)
		return
	if fraction==0. and not target and _speed==0.:
		set_physics_process(false)
		return
	var duration:=3.341 if cathedral else .884
	if _speed==0. and (not _groan or not _groan.playing):_start_sound()
	_speed=move_toward(_speed,1. if target else -1.,dt*(3.55 if cathedral else 11.))
	var next:=clampf(fraction+_speed*dt/duration,0.,1.)
	if _obstructed(next):
		if not target:
			toggle()
			_speed=.01
		else:blocked=true
		if _groan:_groan.stream_paused=true
		return
	if _groan:_groan.stream_paused=false
	blocked=false
	if _sfx and cathedral:
		if target and fraction<.918 and next>=.918:
			_sfx.play_at("thud",leaves[0].global_position+Y*.7,self,-13.,.71)
		elif not target and fraction>.082 and next<=.082:
			_sfx.play_at("thud",global_position+Y*.7,self,-10.,.677)
	fraction=next
	if fraction!=(1. if target else .0):return
	_speed=0.
	if _groan:_groan.stop()
	if _sfx:
		_sfx.play_at("thud" if cathedral else "clunk",global_position+Y*.62,self,
			(-9. if target else -5.) if cathedral else -15.,.596 if cathedral else 1.17)
	if not target:
		_delay=.176 if cathedral else .072
	else:set_physics_process(false)
