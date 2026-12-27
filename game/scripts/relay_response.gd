extends RefCounted
## Finite reflectors for a streamed unit. The volume bake contains the fixed
## architecture. These patches account for objects that can leave the room.
const C=preload("res://scripts/cargo_list.gd")
const COUNT:=6
const PILLOW_Y:=.621
const PAD:=Vector2(.51,-1.771)
var shell:MeshInstance3D
var trim:MeshInstance3D
var fabric:ShaderMaterial
var decor:ShaderMaterial
var wash:SpotLight3D
var bedroom:bool
var kind:int
const Foam=preload("res://scripts/soft_feedback.gd")
var foam:Foam
var pressure:=Vector2.ZERO
var occupied:=Vector2.ZERO
var recovery:Tween
var drying:Tween
var packets:=PackedVector4Array()
var previous:=[]
var initialized:=false

func _init(clad:MeshInstance3D,props:MeshInstance3D,lamp:SpotLight3D,sleep:bool):
	shell=clad
	trim=props
	wash=lamp
	bedroom=sleep
	kind=int(shell.get_active_material(0).get_shader_parameter("suite_type"))
	if bedroom or kind==2:
		foam=Foam.new()
		if kind==2:foam.sofa=shell.get_parent().get_node_or_null("SoftSeat")

static func rest(side:float)->Transform3D:
	return Transform3D(Basis(Vector3.UP,.027-.087*side),Vector3(side*PAD.x,PILLOW_Y,PAD.y+.016*side))

# The same shaders are used by thousands of unrelated station meshes.
# Only make a local copy for a receiver that actually needs a return.
# Shallow material copies retain the shared texture and shader resources.
func _local_shell()->ShaderMaterial:
	if not fabric:
		fabric=shell.get_active_material(0).duplicate()
		shell.material_override=fabric
	return fabric

# Water left by the ceramic foot spreads and evaporates. Keep a faint
# mineral edge on the stone for the rest of this chapter session.
const DRY_SECONDS:=42.
func leave_ring(at:Vector3,elapsed:float):
	if drying and drying.is_valid():drying.kill()
	var wet:=clampf(1.-elapsed/DRY_SECONDS,0.,1.)
	var set_wet:=func(w:float):
		_local_shell().set_shader_parameter(&"cup_ring",Vector4(at.x,at.z,.054,w))
	set_wet.call(wet)
	if wet>0.:
		drying=shell.create_tween()
		drying.tween_method(set_wet,wet,0.,wet*DRY_SECONDS)

func _press(value:Vector2):
	pressure=value
	_local_shell().set_shader_parameter(&"pillow_load",Vector4(value.x,value.y,occupied.x,occupied.y))

func _set_load(next:Vector2):
	if initialized and occupied==next:return
	occupied=next
	if recovery and recovery.is_valid():recovery.kill()
	if not initialized or next==pressure:
		_press(next)
		return
	# Uncover the fabric immediately. Foam takes longer to spring back.
	_press(pressure)
	var seconds:=.19 if pressure.length_squared()<next.length_squared() else 1.24
	recovery=shell.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	recovery.tween_method(_press,pressure,next,seconds)

# Distinct, linear diffuse reflectances for the large surfaces where the
# beam can land. The collision geometry does not provide texture UVs.
func reflectance(p:Vector3,n:Vector3)->Color:
	if n.y>.65 and p.y<.12:return Color(.13,.073,.054) if kind==2 else Color(.075,.095,.109)
	if kind==0 and absf(p.x)<1.17 and p.y>.54:return Color(.56,.52,.44)
	if kind==2:
		if p.z<-.23 and absf(p.x)<1.18 and p.y<1.08:return Color(.42,.352,.285)
		if p.z>.15 and p.y<.5:return Color(.51,.414,.307)
	if absf(n.y)<.85:return Color(.20,.106,.062)
	return Color(.29,.19,.112)

func _incident(l:SpotLight3D,ray:Vector3)->float:
	var d:=maxf(ray.length(),.06)
	if d>=l.spot_range:return 0.
	var edge:=cos(deg_to_rad(l.spot_angle))
	var cone:=clampf((-ray.z/d-edge)/maxf(.001,1.-edge),0.,1.)
	return pow(cone,l.spot_angle_attenuation)*pow(1.-pow(d/l.spot_range,4.),2.)/pow(d,l.spot_attenuation)

var beam:SpotLight3D
var beam_frame:Transform3D
var wash_frame:Transform3D
var query:PhysicsRayQueryParameters3D
var secondary:=0.
var queries:=0

func _sample(s:Dictionary,tr:Transform3D,models,incident:Color,candidates:Array):
	var aabb:AABB=tr*models.get_mesh(s.id).get_aabb()
	var point:=aabb.get_center()
	var hue:Color=models.bases.get(s.id,{}).get("diffuse",Color(.19,.14,.09))
	var size:=aabb.size
	var r:=clampf(.53*sqrt(maxf(.0001,size.x*size.z)),.018,.32)
	var side:=clampf(size.y/(r*1.4),.32,1.)
	var outflow:=Color.BLACK
	if incident!=Color.BLACK and wash:
		outflow=incident*minf(_incident(wash,wash_frame*point)*side,1.25)
	if beam:
		var added:=_incident(beam,beam_frame*point)
		if added>.0001 and queries<8:
			query.to=shell.to_global(point).move_toward(query.from,r*.62)
			queries+=1
			var hit:=beam.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty() or hit.collider==s.get("solid"):
				outflow+=beam.light_color.srgb_to_linear()*minf(2.7,beam.light_energy*added*side)
	outflow*=hue
	if outflow.get_luminance()<.00001:return
	candidates.append([r*r*outflow.get_luminance(),Vector4(point.x,point.y,point.z,r),
		Vector4(outflow.r,outflow.g,outflow.b,aabb.position.y),hue])

# A second, bounded diffuse exchange between neighbours on the same
# support. Read only first-pass energy. There is no frame feedback loop.
func _exchange(items:Array,i:int,count:int)->Vector4:
	var receiver:Vector4=items[i][1]
	var result:Vector4=items[i][2]
	var colour:Color=items[i][3]
	for j in count:
		if i==j:continue
		var src:Vector4=items[j][1]
		var flux:Vector4=items[j][2]
		if absf(flux.w-result.w)>.025:continue
		var v:=Vector3(src.x-receiver.x,src.y-receiver.y,src.z-receiver.z)
		var dist2:=v.length_squared()
		if dist2>.64:continue
		var weight:=minf(.22,src.w*src.w/(src.w*src.w+dist2))*(1.-smoothstep(.19,.64,dist2))
		var gain:=Vector3(flux.x*colour.r,flux.y*colour.g,flux.z*colour.b)*weight
		secondary+=gain.length()
		result+=Vector4(gain.x,gain.y,gain.z,0.)
	return result

func _send(name:StringName,value:Vector4):
	if not decor:
		decor=trim.get_active_material(0).duplicate()
		trim.material_override=decor
	_local_shell().set_shader_parameter(name,value)
	decor.set_shader_parameter(name,value)

func update(group:Dictionary,drops:Dictionary,models,quality:int,eye:Vector3,revision:int,hand:SpotLight3D=null,player:CollisionObject3D=null):
	var host:Node3D=group.node
	var intensity:=0.
	if quality>=2 and is_instance_valid(wash) and wash.is_visible_in_tree():
		intensity=wash.light_energy
		if wash.distance_fade_enabled:
			var t:=wash.distance_fade_begin
			intensity*=1.-smoothstep(t,t+wash.distance_fade_length,eye.distance_to(wash.global_position))
	beam=null
	if quality>=2 and is_instance_valid(hand) and hand.is_visible_in_tree() and hand.light_energy>.001 and is_instance_valid(player):
		var foot:=host.to_local(player.global_position)
		if absf(foot.x)<3.42 and absf(foot.z)<2.72 and foot.y>-.1 and foot.y<3.51:
			beam=hand
	var live:=intensity>.001
	var key:=[revision,group.slots.size(),live]
	if live:key.append_array([wash.transform,wash.light_color,intensity,wash.spot_angle,wash.spot_range,wash.spot_attenuation,wash.spot_angle_attenuation])
	if beam:
		beam_frame=beam.global_transform.affine_inverse()*host.global_transform
		key.append_array([beam_frame,beam.light_color,beam.light_energy,beam.spot_angle,beam.spot_range,beam.spot_attenuation,beam.spot_angle_attenuation])
	if previous==key:return
	queries=0
	secondary=0.
	if beam:
		if not query:query=PhysicsRayQueryParameters3D.new()
		query.exclude=[player.get_rid()]
		query.collision_mask=1
		query.from=beam.global_position
	if live:wash_frame=wash.transform.affine_inverse()
	previous=key
	var candidates:=[]
	var incident:Color=wash.light_color.srgb_to_linear()*intensity if live else Color.BLACK
	var next:=Vector2.ZERO
	for s in group.slots:
		if bedroom and s.id==C.PILLOW:next[int(s.pt.x>0.)]=1.
		if live or beam:_sample(s,s.tr,models,incident,candidates)
	for obj:Dictionary in drops.values():
		if not is_instance_valid(obj.node) or obj.node.global_position.distance_squared_to(host.global_position)>28.:continue
		var tr:Transform3D=host.global_transform.affine_inverse()*obj.node.global_transform
		var p:=tr.origin
		if absf(p.x)>3.38 or absf(p.z)>2.64 or p.y<0. or p.y>3.5:continue
		var s:Dictionary=obj.slots[0]
		if bedroom and s.id==C.PILLOW and p.distance_to(rest(signf(p.x)).origin)<.05:next[int(p.x>0.)]=1.
		if live or beam:_sample(s,tr*s.tr,models,incident,candidates)
	if bedroom:_set_load(next)
	initialized=true
	candidates.sort_custom(func(a,b):return a[0]>b[0])
	var count:=mini(candidates.size(),COUNT)
	var data:=PackedVector4Array()
	for i in count:
		data.append(candidates[i][1])
		data.append(_exchange(candidates,i,count))
	var source:=wash.position if count>0 and wash else Vector3.ZERO
	if count>0 and beam:source=host.to_local(beam.global_position)
	var header:=Vector4(source.x,source.y,source.z,count)
	data.append(header)
	if packets==data or (count==0 and packets.is_empty()):return
	_send(&"return_key",header)
	for i in count:
		_send("patch_%d"%i,data[2*i])
		_send("flux_%d"%i,data[2*i+1])
	packets=data
