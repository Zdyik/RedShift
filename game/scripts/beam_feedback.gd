extends RefCounted
## Five samples across the actual handheld beam. A nearby diffuse patch
## sends light back into the facing hemisphere. Independent of the screen,
## including during a cut to an external camera.
const OFFSETS:=[Vector2.ZERO,Vector2(-.46,.12),Vector2(.46,-.12),Vector2(.12,.46),Vector2(-.12,-.46)]
const MAX_D:=6.25
var pool:Array[SpotLight3D]=[]
var query:=PhysicsRayQueryParameters3D.new()
var active:=0
var adaptive:=true
var emitter:SpotLight3D
var requested:=0.
var applied:=-1.
var ratio:=1.
var queries:=0
var last_hits:=PackedVector3Array()

func _allocate(parent:Node):
	for i in OFFSETS.size():
		var l:=SpotLight3D.new()
		l.name="DiffusePatch%d"%i
		l.light_specular=0.
		l.light_indirect_energy=0.
		l.light_volumetric_fog_energy=0.
		l.shadow_enabled=false
		l.spot_angle=82.
		l.spot_angle_attenuation=.52
		l.spot_attenuation=.74
		l.visible=false
		parent.add_child(l)
		pool.append(l)
		last_hits.append(Vector3.INF)

func clear():
	if is_instance_valid(emitter) and is_equal_approx(emitter.light_energy,applied):emitter.light_energy=requested
	emitter=null
	applied=-1.
	ratio=1.
	queries=0
	if active==0:return
	for i in pool.size():
		pool[i].visible=false
		last_hits[i]=Vector3.INF
	active=0

func tick(bag,dt:float,high:bool):
	var lamp:SpotLight3D=bag.lamp
	if not high or not is_instance_valid(lamp) or not lamp.is_visible_in_tree() or lamp.light_energy<=0. or not is_instance_valid(bag.p):
		clear()
		return
	if pool.is_empty():_allocate(bag)
	var space:PhysicsDirectSpaceState3D=lamp.get_world_3d().direct_space_state
	var mask:=4 if bag._aboard() else 1
	var lens:=lamp.global_transform
	var cone:=tan(deg_to_rad(minf(79.,lamp.spot_angle)))
	var source:=lamp.light_color.srgb_to_linear()
	var distance:=minf(MAX_D,lamp.spot_range)
	var blend:=1.-exp(-dt*32.)
	query.collision_mask=1
	query.exclude=[bag.p.get_rid()]
	query.from=lens.origin
	active=0
	queries=0
	var samples:Array[Dictionary]=[]
	var loss:=0.
	for i in pool.size():
		var v:Vector2=OFFSETS[i]*cone
		var fwd:Vector3=lens.basis*Vector3(v.x,v.y,-1.).normalized()
		query.to=query.from+fwd*distance
		var hit:=space.intersect_ray(query)
		queries+=1
		samples.append(hit)
		if hit.is_empty():continue
		var near:=1.-smoothstep(.32,3.1,query.from.distance_to(hit.position))
		loss+=near*(.44 if i==0 else .14)
	# Close-range dimmer. The same hit samples control the outgoing beam
	# and the reflected energy. Preserve power changes made by gameplay.
	var first:=emitter!=lamp
	if first or not is_equal_approx(lamp.light_energy,applied):
		requested=lamp.light_energy
		emitter=lamp
	var desired:=1.-.82*loss if adaptive else 1.
	var rate:=26. if desired<ratio else 8.5
	ratio=desired if first else lerpf(ratio,desired,1.-exp(-rate*dt))
	if absf(ratio-desired)<.0005:ratio=desired
	applied=ratio*requested
	if not is_equal_approx(lamp.light_energy,applied):lamp.light_energy=applied
	for i in samples.size():
		var hit:=samples[i]
		var l:=pool[i]
		if hit.is_empty():
			l.visible=false
			last_hits[i]=Vector3.INF
			continue
		var n:Vector3=hit.normal
		var at:Vector3=hit.position
		var depth:=query.from.distance_to(at)
		var cosine:=maxf(0.,query.from.direction_to(at).dot(-n))
		if depth<.17 or cosine<.045:
			l.visible=false
			last_hits[i]=Vector3.INF
			continue
		var albedo:=Color(.21,.22,.24)
		var obstacle:Node3D=hit.collider
		var group:Dictionary=bag.groups.get(str(obstacle.name),{})
		if group.has("response") and group.node==obstacle:
			albedo=group.response.reflectance(obstacle.to_local(at),obstacle.global_basis.inverse()*n)
		elif obstacle.has_meta("loose_case"):
			albedo=Color(.215,.149,.084)
		var pigment:=source*albedo
		var gain:=maxf(.0001,maxf(pigment.r,maxf(pigment.g,pigment.b)))
		var hue:=Color(pigment.r/gain,pigment.g/gain,pigment.b/gain).linear_to_srgb()
		var area:=minf(.40,pow(cone*depth,2.)*.20)
		var energy:=lamp.light_energy*area*gain*cosine/maxf(.11,pow(depth,lamp.spot_attenuation))
		energy*=1.-smoothstep(.68*distance,distance,depth)
		energy*=1. if i==0 else .69
		var size:=clampf(.34+sqrt(area)*1.49,.41,1.25)
		# Smooth motion across one face only. Crossing a silhouette or
		# leaving a surface must never drag the old patch through the wall.
		var same:=l.visible and last_hits[i].distance_squared_to(at)<.028 and -l.global_basis.z.dot(n)>.955
		var weight:=blend if same else 1.
		var front:=at+n*.021
		if same:front+=(l.global_position-front).slide(n)*(1.-weight)
		l.global_transform=Transform3D(Basis.looking_at(n,Vector3.UP if absf(n.y)<.98 else Vector3.BACK),front)
		l.light_color=l.light_color.lerp(hue,weight)
		l.light_energy=lerpf(l.light_energy,clampf(energy,0.,.31),weight)
		l.spot_range=size
		l.light_cull_mask=mask
		l.visible=l.light_energy>.00005
		last_hits[i]=at
		if l.visible:active+=1
