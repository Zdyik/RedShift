extends RefCounted
## Local pools of shadowed light. Fixtures live in the frame of a table,
## vessel or shop. Only a few go into the positional atlas at a time.
const LIMIT:=4
const GROUP:=&"task_light"

class Fixture extends SpotLight3D:
	var receiver:ShaderMaterial
	var tint:Color
	var watts:float
	var throw_m:float
	var back:Color
	var plane:Vector3
	var extent:float
	var area:float
	var cabin:bool
	var blend:=0.
	var desired:=0.
	var rank:=0.

static func mount(parent:Node3D,mat:ShaderMaterial,source:Vector3,target:Vector3,
		colour:Color,energy:float,reach:float,angle:float,radius:float,
		bounce:Color,extent:float,plane:=Vector3.UP,cabin:=false)->Fixture:
	var light:=Fixture.new()
	light.name="TaskKey"
	light.visible=false
	light.receiver=mat
	light.tint=colour
	light.watts=energy
	light.throw_m=source.distance_to(target)
	light.back=bounce.srgb_to_linear()
	light.extent=extent
	light.area=radius
	light.cabin=cabin
	var axis:=(target-source).normalized()
	light.transform=Transform3D(Basis.looking_at(axis,Vector3.UP if absf(axis.y)<.96 else Vector3.BACK),source)
	light.plane=light.basis.inverse()*plane.normalized()
	light.light_color=colour
	light.light_energy=0.
	light.light_volumetric_fog_energy=0.
	light.light_indirect_energy=0.
	light.light_specular=.31
	light.spot_range=reach
	light.spot_angle=angle
	light.spot_angle_attenuation=.78
	light.spot_attenuation=1.27
	light.shadow_bias=.014
	light.shadow_normal_bias=.34
	light.shadow_blur=1.12
	light.light_cull_mask=4 if cabin else (0xfffff & ~4)
	light.shadow_caster_mask=light.light_cull_mask
	parent.add_child(light)
	light.add_to_group(GROUP)
	return light

var active:Array[Fixture]=[]
var previous:={}
var last_eye:=Vector3.INF
var last_quality:=-1
var last_mode:=-1
var delay:=0.

func _choose(ch,cam:Camera3D,budget:int):
	var choices:Array[Fixture]=[]
	var eye:=cam.global_position
	for light in active:
		if is_instance_valid(light):light.desired=0.
	if budget==0:return
	for light:Fixture in ch.get_tree().get_nodes_in_group(GROUP):
		if not light.get_parent().is_visible_in_tree() or not ch.is_ancestor_of(light):continue
		var to:=light.global_position-eye
		if to.length_squared()>144.:continue
		var delta:=to-light.global_basis.z*light.throw_m
		var far:=clampf(3.6+light.extent*2.7,4.25,8.5)
		var dist:=delta.length()
		if dist>=far:continue
		var behind:=maxf(0.,cam.global_basis.z.dot(delta)-.4*light.extent)
		light.rank=(dist+behind*1.15)*(.84 if light.visible else 1.)
		light.desired=1.-smoothstep(far*.59,far,dist)
		choices.append(light)
	choices.sort_custom(func(a:Fixture,b:Fixture):return a.rank<b.rank)
	for i in choices.size():
		var light:=choices[i]
		if i>=budget:light.desired=0.
		elif not active.has(light):active.append(light)

# The same kit may be instanced in many rooms. Send the real beams in
# world space, so the cheap far-field lighting stays intact in other copies.
func _apply():
	var packets:={}
	for light in active:
		if not is_instance_valid(light) or not light.visible:continue
		var mat:=light.receiver
		if mat and not packets.has(mat):packets[mat]=PackedVector4Array()
		var src:=light.global_position
		var axis:=-light.global_basis.z
		var n:=(light.global_basis*light.plane).normalized()
		var gain:=light.light_energy/maxf(.13,pow(light.throw_m,1.27))
		var spill:=light.light_color.srgb_to_linear()*light.back*minf(gain,3.5)
		var data:=PackedVector4Array([
			Vector4(src.x,src.y,src.z,light.blend),
			Vector4(axis.x,axis.y,axis.z,cos(deg_to_rad(light.spot_angle))),
			Vector4(n.x,n.y,n.z,light.throw_m),
			Vector4(spill.r,spill.g,spill.b,light.extent)])
		if mat:packets[mat].append_array(data)
		if cargo:
			if not packets.has(cargo):packets[cargo]=PackedVector4Array()
			packets[cargo].append_array(data)
	for mat:ShaderMaterial in previous:
		if not packets.has(mat):mat.set_shader_parameter("beam_count",0)
	for mat:ShaderMaterial in packets:
		var data:PackedVector4Array=packets[mat]
		var count:=data.size()/4
		data.resize(LIMIT*4)
		if previous.get(mat)==data:continue
		mat.set_shader_parameter("beam_data",data)
		mat.set_shader_parameter("beam_count",count)
	previous=packets

var cargo:ShaderMaterial

func tick(ch,cam:Camera3D,delta:float):
	if not cam:return
	var q:int=0 if ch.game.targs.has("noshadow") else ch.game.quality
	var mode:int=ch.shore.light_mode if ch.shore else 0
	tick_scene(ch,cam,delta,q,mode,ch.shore.cargo.material if ch.shore and ch.shore.cargo else null)

# A standalone surface scene can share the same shadow budget and reflector
# packets without creating chapter, station or inventory objects.
func tick_scene(ch:Node,cam:Camera3D,delta:float,q:int,mode:=0,items:ShaderMaterial=null):
	if not cam:return
	cargo=items
	var budget:=LIMIT if q>=2 else (2 if q==1 else 0)
	var cut:=cam.global_position.distance_squared_to(last_eye)>16. or q!=last_quality
	last_eye=cam.global_position
	delay-=delta
	if delay<=0. or cut:
		delay=.081
		_choose(ch,cam,budget)
	var used:=0
	var changed:=cut or mode!=last_mode
	# Retire a displaced light before lending its slot to the next.
	for i in range(active.size()-1,-1,-1):
		var light:=active[i]
		if not is_instance_valid(light):
			active.remove_at(i)
			changed=true
			continue
		if light.desired<=0.:
			light.blend=0. if cut else move_toward(light.blend,0.,delta*9.)
			changed=true
			if light.blend==0.:
				light.visible=false
				light.shadow_enabled=false
				active.remove_at(i)
				continue
		if light.visible:used+=1
	for light in active:
		if not light.visible:
			if used>=budget:continue
			light.visible=true
			used+=1
			changed=true
		if light.desired>0. and light.blend!=light.desired:
			light.blend=light.desired if cut else move_toward(light.blend,light.desired,delta*8.)
			changed=true
		if not light.shadow_enabled or last_quality!=q:
			light.shadow_enabled=true
			light.light_cull_mask=light.shadow_caster_mask
			light.light_size=light.area if q>=2 else 0.
			light.shadow_blur=1.12 if q>=2 else 1.67
		var setting:=mode if light.cabin else 0
		var level:=.32 if setting==1 else (.8 if setting==2 else 1.)
		var energy:=light.watts*light.blend*level
		if light.light_energy!=energy:light.light_energy=energy
		var hue:=light.tint if setting==0 else (Color("ffb980") if setting==1 else Color("ff3020"))
		if light.light_color!=hue:light.light_color=hue
		# The ship can turn under an active key. Its deck normal must
		# rotate with it, including during docking.
		if light.cabin:changed=true
	if changed:_apply()
	last_quality=q
	last_mode=mode
