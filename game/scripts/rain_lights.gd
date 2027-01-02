extends RefCounted
## Sample the actual positional lights in this surface's rain volume.
## Install before the surface creates its first lamps. Only IDs survive
## between updates, so streamed blocks and their materials can be freed.
const LIMIT:=8
const REACH:=18.
var _world_id:int
var _lamps:Dictionary={}
var _wanted:Array[int]=[]
var _active:Array[int]=[]
var _blend:Dictionary={}
var _delay:=0.
var _eye:=Vector3.INF
var _frame:=-2
var _material_id:=0
var _source:=PackedVector4Array()
var _light:=PackedVector4Array()
var _cone:=PackedVector4Array()

func _init(world:Node)->void:
	_source.resize(LIMIT)
	_light.resize(LIMIT)
	_cone.resize(LIMIT)
	if not world or not world.is_inside_tree():return
	_world_id=world.get_instance_id()
	world.get_tree().node_added.connect(_register)
	world.tree_exiting.connect(_close,CONNECT_ONE_SHOT)

func _register(node:Node)->void:
	if not (node is OmniLight3D or node is SpotLight3D):return
	var world:=instance_from_id(_world_id) as Node
	if not world or not world.is_ancestor_of(node):return
	var id:=node.get_instance_id()
	_lamps[id]=true
	node.tree_exiting.connect(_forget.bind(id),CONNECT_ONE_SHOT)

func _forget(id:int)->void:
	_lamps.erase(id)
	if id in _wanted:_delay=0.

func _close()->void:
	var world:=instance_from_id(_world_id) as Node
	if world:world.get_tree().node_added.disconnect(_register)
	_lamps.clear()
	_wanted.clear()
	_active.clear()
	_blend.clear()

static func _power(lamp:Light3D,dist:float)->float:
	# Ignore character-only keys, cabin fixtures and subtractive lights.
	if lamp.light_negative or (lamp.light_cull_mask & 1)==0 or not lamp.is_visible_in_tree():return 0.
	var power:=lamp.light_energy
	if lamp.distance_fade_enabled:
		var start:=lamp.distance_fade_begin
		power*=1.-smoothstep(start,start+maxf(lamp.distance_fade_length,.001),dist)
	return power

static func _reach(lamp:Light3D)->float:
	return lamp.spot_range if lamp is SpotLight3D else lamp.omni_range

func _choose(back:Vector3)->void:
	var scores:Array[float]=[]
	_wanted.clear()
	for id:int in _lamps:
		var lamp:=instance_from_id(id) as Light3D
		if not lamp or not lamp.visible:continue
		var delta:=lamp.global_position-_eye
		var radius:=_reach(lamp)
		var distance:=delta.length()
		if distance>=radius+REACH:continue
		var power:=_power(lamp,distance)
		if power<=.001:continue
		# Prefer sources in front, but allow a light behind the lens to
		# illuminate rain ahead. Strong narrow beams may reach from afar.
		var behind:=maxf(.0,back.dot(delta))
		var score:=power*minf(1.,radius*.27)/(5.+delta.length_squared()+3.*behind*behind)
		if lamp is SpotLight3D:
			var toward:=delta.dot(lamp.global_basis.z.normalized())
			var edge:=cos(deg_to_rad(lamp.spot_angle))*distance
			score*=smoothstep(edge-REACH,edge,toward)
		if id in _active:score*=1.28
		if score<=.0001:continue
		var index:=0
		while index<scores.size() and scores[index]>=score:index+=1
		if index>=LIMIT:continue
		_wanted.insert(index,id)
		scores.insert(index,score)
		if scores.size()>LIMIT:
			_wanted.pop_back()
			scores.pop_back()

func update(dt:float,lens:Camera3D,material:ShaderMaterial)->void:
	var frame:=Engine.get_process_frames()
	var cut:=frame>_frame+1 or lens.global_position.distance_squared_to(_eye)>25. or _material_id!=material.get_instance_id()
	_frame=frame
	_eye=lens.global_position
	_material_id=material.get_instance_id()
	_delay-=dt
	# Vesper reuses a pool of nodes at different addresses. Never drag
	# a retiring street lamp through the intervening blocks.
	if not cut:
		for i in _active.size():
			var lamp:=instance_from_id(_active[i]) as Light3D
			var old:=_source[i]
			if lamp and lamp.global_position.distance_squared_to(Vector3(old.x,old.y,old.z))>16.:
				cut=true
				break
	if cut:
		_active.clear()
		_blend.clear()
	if cut or _delay<=0.:
		_choose(lens.global_basis.z)
		_delay=.143
	var count:=_active.size()
	# Fade displaced sources out before reusing their slots. The selected
	# lights themselves (e.g. a moving train) follow the scene every frame.
	for i in range(count-1,-1,-1):
		var id:=_active[i]
		var level:=move_toward(_blend[id],float(id in _wanted),dt*8.)
		if level<=.0 or not _lamps.has(id):
			_active.remove_at(i)
			_blend.erase(id)
		else:_blend[id]=level
	for id in _wanted:
		if _active.size()>=LIMIT:break
		if id in _active:continue
		_active.append(id)
		_blend[id]=1. if cut else minf(1.,dt*8.)
	var dirty:=cut or count!=_active.size()
	for i in _active.size():
		var id:=_active[i]
		var lamp:=instance_from_id(id) as Light3D
		var p:=lamp.global_position
		var src:=Vector4(p.x,p.y,p.z,_reach(lamp))
		var rgb:=lamp.light_color.srgb_to_linear()*(_power(lamp,p.distance_to(_eye))*float(_blend[id]))
		var tint:=Vector4(rgb.r,rgb.g,rgb.b,float(lamp is SpotLight3D))
		var beam:=Vector4.ZERO
		if lamp is SpotLight3D:
			var axis:=-lamp.global_basis.z.normalized()
			beam=Vector4(axis.x,axis.y,axis.z,cos(deg_to_rad(lamp.spot_angle)))
		if _source[i]==src and _light[i]==tint and _cone[i]==beam:continue
		dirty=true
		_source[i]=src
		_light[i]=tint
		_cone[i]=beam
	if not dirty:return
	material.set_shader_parameter(&"rain_count",_active.size())
	if _active.is_empty():return
	material.set_shader_parameter(&"rain_source",_source)
	material.set_shader_parameter(&"rain_light",_light)
	material.set_shader_parameter(&"rain_cone",_cone)
