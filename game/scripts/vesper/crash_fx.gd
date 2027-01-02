extends Node3D
## Short-lived consequences only. No physics bodies or additional impulses.
## Positions share the city's rebased coordinates, including sounds in flight.
const BANK=preload("res://audio/arsenal.res")
const PANEL=preload("res://audio/mix/thud.ogg")
const CRUSH=preload("res://audio/mix/impact.ogg")
const CAP:=72
const VOICES:=12
enum {CHIP, STEEL, WATER}
var wetness:=1.

class Piece:
	var pos:Vector3
	var speed:Vector3
	var age:=0.
	var life:float
	var phase:float
	var kind:int
	var spin:Basis
	var bounces:=0

var _pieces:Array[Piece]=[]
var _voices:Array[AudioStreamPlayer3D]=[]
var _waiting:=PackedFloat32Array()
var _rng:=RandomNumberGenerator.new()
var _chips:MultiMesh
var _glints:MultiMesh
var _silence:=0.
var _ray:=PhysicsRayQueryParameters3D.new()

func _ready()->void:
	_rng.seed=0x256abc
	_ray.collision_mask=1
	# Bent trim with a pale sheared edge. Lighting follows the actual spin.
	var die:=SurfaceTool.new()
	die.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a:=Vector3(-.49,0.,-.31)
	var b:=Vector3(-.27,.08,.24)
	var c:=Vector3(.53,-.06,.19)
	var d:=Vector3(.27,.04,-.18)
	for p:Vector3 in [a,b,c,c,d,a,d,c,c+Vector3.DOWN*.08,c+Vector3.DOWN*.08,d+Vector3.DOWN*.08,d]:
		die.add_vertex(p)
	die.generate_normals()
	var trim:=StandardMaterial3D.new()
	trim.cull_mode=BaseMaterial3D.CULL_DISABLED
	trim.metallic=.56
	trim.roughness=.29
	trim.vertex_color_use_as_albedo=true
	_chips=_batch(die.commit(),trim)
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	var mist:=ShaderMaterial.new()
	mist.shader=preload("res://shaders/vesper/crash_glints.gdshader")
	_glints=_batch(quad,mist)
	set_physics_process(false)

func _batch(geometry:Mesh,material:Material)->MultiMesh:
	var pool:=MultiMesh.new()
	pool.transform_format=MultiMesh.TRANSFORM_3D
	pool.use_colors=true
	pool.use_custom_data=true
	pool.mesh=geometry
	pool.instance_count=CAP
	pool.visible_instance_count=0
	var node:=MultiMeshInstance3D.new()
	node.multimesh=pool
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return pool

func clear()->void:
	for voice in _voices:voice.stop()
	_waiting.fill(0.)
	_pieces.clear()
	_silence=0.
	if _chips:_chips.visible_instance_count=0
	if _glints:_glints.visible_instance_count=0
	set_physics_process(false)

func shift_origin(delta:Vector3)->void:
	for voice in _voices:voice.position+=delta
	for p in _pieces:p.pos+=delta
	if not _pieces.is_empty():_draw()

func _sound(at:Vector3,stream:AudioStream,db:float,pitch:float,delay:=0.)->void:
	var eye:=get_viewport().get_camera_3d()
	var dist:=eye.global_position.distance_to(at) if eye else 0.
	if dist>=83.:return
	var index:=0
	while index<_voices.size() and (_waiting[index]>0. or _voices[index].playing):index+=1
	if index==VOICES:return
	if index==_voices.size():
		var voice:=AudioStreamPlayer3D.new()
		voice.bus=Sfx.FX
		voice.unit_size=5.
		voice.max_distance=83.
		voice.max_db=-3.
		voice.attenuation_filter_db=-15.
		add_child(voice)
		_voices.append(voice)
		_waiting.append(0.)
	var player:=_voices[index]
	player.position=at
	player.volume_db=db
	player.stream=stream
	player.pitch_scale=pitch*_rng.randf_range(.936,1.062)
	_waiting[index]=maxf(.0001,delay+dist/343.)

func _cue(key:String,count:int)->AudioStream:
	return BANK.get_meta("sounds")["%s_%d"%[key,_rng.randi_range(0,count-1)]]

func burst(at:Vector3,normal:Vector3,closing:float,energy:float,pedestrian:bool)->void:
	if closing<.75 or energy<14. or not is_inside_tree():return
	var eye:=get_viewport().get_camera_3d()
	var d2:=eye.global_position.distance_squared_to(at) if eye else 0.
	if d2>=83.*83.:return
	set_physics_process(true)
	# Log-compressed range. Yield of bodywork, a soft impact and loose trim
	# are separate layers so a glancing touch cannot sound like a pileup.
	var reference:=6500. if pedestrian else 44000.
	var force:=clampf(1.+.178*log(energy/reference),0.,1.)
	var db:=-25.+21.*force
	if pedestrian:
		_sound(at,_cue("body",3),db,1.13-.42*force)
		if closing>3.:_sound(at,PANEL,db-6.,1.25-.41*force,.036)
	else:
		_sound(at,PANEL,db-1.,1.34-.6*force)
		if energy>2300.:_sound(at,CRUSH,db-3.,1.15-.36*force,.042)
		if energy>9300.:_sound(at,_cue("on_metal",4),db-8.,.62,.088)
	if d2>40.*40. or closing<2.8:return
	var forward:=Vector3(normal.x,0.,normal.z).normalized()
	if forward.is_zero_approx():forward=Vector3.FORWARD
	var side:=forward.cross(Vector3.UP)
	var fracture:=not pedestrian and energy>6800. and closing>4.
	var chips:=roundi(3.+13.*force) if fracture else 0
	var sparks:=_rng.randi_range(3,7) if fracture and energy>27000. and _rng.randf()<.54 else 0
	var count:=mini(CAP-_pieces.size(),chips+sparks+roundi((5.+16.*force)*wetness))
	for i in count:
		var p:=Piece.new()
		p.kind=CHIP if i<chips else (STEEL if i<chips+sparks else WATER)
		p.phase=_rng.randf()
		p.life=_rng.randf_range(1.6,2.4) if p.kind==CHIP else _rng.randf_range(.095,.27)
		p.pos=at+side*_rng.randf_range(-.18,.18)+Vector3.UP*_rng.randf_range(.0,.17)
		var tangent:=_rng.randf_range(-1.,1.)
		var scatter:=forward*_rng.randf_range(-.33,.8)+side*tangent+Vector3.UP*_rng.randf_range(.14,.77)
		p.speed=scatter*minf(7.8,.43*closing)*(1.7 if p.kind==STEEL else 1.)
		p.spin=Basis.from_euler(Vector3(tangent,1.,p.phase)*TAU)
		_pieces.append(p)

func _physics_process(dt:float)->void:
	var pending:=false
	for i in _voices.size():
		if _waiting[i]<=0.:continue
		_waiting[i]-=dt
		if _waiting[i]<=0.:_voices[i].play()
		else:pending=true
	if _pieces.is_empty():
		if not pending:set_physics_process(false)
		return
	_silence=maxf(0.,_silence-dt)
	var exclude:Array[RID]=[]
	for car in get_tree().get_nodes_in_group(&"vesper_vehicles"):
		if car is CollisionObject3D:exclude.append(car.get_rid())
	_ray.exclude=exclude
	var world:=get_world_3d().direct_space_state
	for i in range(_pieces.size()-1,-1,-1):
		var p:=_pieces[i]
		p.age+=dt
		if p.age>=p.life:
			_pieces.remove_at(i)
			continue
		if p.bounces>=2:continue
		p.speed.y-=9.81*dt
		p.speed*=exp(-dt*(.49 if p.kind==CHIP else 3.4))
		_ray.from=p.pos
		_ray.to=p.pos+p.speed*dt
		var hit:=world.intersect_ray(_ray)
		if hit.is_empty():
			p.pos=_ray.to
			continue
		if p.kind!=CHIP:
			_pieces.remove_at(i)
			continue
		var n:Vector3=hit.normal
		p.pos=hit.position+n*.006
		if _silence<=0. and p.speed.length_squared()>6.:
			_sound(p.pos,_cue("case",4),-18.,.85+.77*p.phase)
			_silence=.091
		p.speed=p.speed.slide(n)*.51-n*p.speed.dot(n)*.24
		p.bounces+=1
		if n.y<.55:p.bounces=mini(p.bounces,1)
		if p.bounces>=2:p.spin=Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,TAU*p.phase)
	_draw()

func _draw()->void:
	var chips:=0
	var glints:=0
	for p in _pieces:
		var t:=p.age/p.life
		if p.kind==CHIP:
			var spin:=p.spin
			if p.bounces<2:spin=spin.rotated(Vector3.RIGHT,p.age*(11.+24.*p.phase))
			var scale:=(.027+.083*p.phase)*(1.-smoothstep(.78,1.,t))
			var tint:=Color("273441").lerp(Color("b6c9d2"),p.phase)
			_chips.set_instance_transform(chips,Transform3D(spin.scaled(Vector3.ONE*scale),p.pos))
			_chips.set_instance_color(chips,tint)
			chips+=1
		else:
			_glints.set_instance_transform(glints,Transform3D(Basis.IDENTITY,p.pos))
			_glints.set_instance_color(glints,Color(float(p.kind==STEEL),p.phase,0.))
			_glints.set_instance_custom_data(glints,Color(p.speed.x,p.speed.y,p.speed.z,t))
			glints+=1
	_chips.visible_instance_count=chips
	_glints.visible_instance_count=glints
