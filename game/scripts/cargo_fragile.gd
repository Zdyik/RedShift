extends Node3D
## Fragile cargo belongs to the current hold. Static stock stays instanced.
## Only small chips shed by a surviving pane use individual rigid bodies.
const C=preload("res://scripts/cargo_list.gd")
const Fracture=preload("res://scripts/fracture.gd")
const Fall=preload("res://scripts/glass_fall.gd")
const MAX_CHIPS:=8
var falls:Array[Fall]=[]
const TARGET_LAYER:=1<<11
const TRACE_MASK:=1|TARGET_LAYER
const MAX_BURSTS:=4
const MAX_THROWS:=4
const PORCELAIN:=[C.TEA,C.PLATE,C.JAR,C.VASE]
var bag
var flying:Array[Dictionary]=[]
var bursts:Array[Dictionary]=[]
var shapes:Dictionary={}
var shard:Mesh
var porcelain:Mesh
var rng:=RandomNumberGenerator.new()

func _ready():
	name="Breakables"
	set_physics_process(false)

static func can_break(id:int)->bool:
	return id in PORCELAIN or id in [C.TONIC,C.BOTTLE] or (id>=C.COFFEE and id<=C.BREW)

# One query-only area per shelf or room, with a stable owner per item. A
# compacted MultiMesh index must never redirect a shot to another bottle.
func mount(host:Node3D,key:String,slots:Array,models):
	var body:Area3D
	for slot in slots:
		var id:int=slot.id
		if not can_break(id):continue
		if not body:
			body=Area3D.new()
			body.name="FragileStock"
			body.monitoring=false
			body.monitorable=false
			body.collision_layer=0
			body.collision_mask=0
			body.set_meta("fragile_stock",key)
			host.add_child(body)
			body.visibility_changed.connect(_sync_layer.bind(body))
			_sync_layer(body)
		if not shapes.has(id):
			var size:Vector3=models.get_mesh(id).get_aabb().size
			var shape:=CylinderShape3D.new()
			shape.height=size.y
			shape.radius=minf(size.x,size.z)*.5
			shapes[id]=shape
		var owner_id:=body.create_shape_owner(body)
		body.shape_owner_add_shape(owner_id,shapes[id])
		body.shape_owner_set_transform(owner_id,Transform3D(slot.tr.basis,slot.pt))
		slot.fragile_body=body
		slot.fragile_owner=owner_id

func _sync_layer(body:Area3D):
	body.collision_layer=TARGET_LAYER if body.is_visible_in_tree() else 0

# Called only on damaging contact, never by reticle, AI or camera queries.
const BREAK_CHANCE:={C.PISTOL:.35,C.SMG:.23,C.RIFLE:.45,C.BURST:.40,C.LMG:.52,C.REVOLVER:.74,C.MARKSMAN:.9}

func impact(hit:Dictionary,direction:Vector3,weapon:=-1)->bool:
	var body:=hit.get("collider") as CollisionObject3D
	if not is_instance_valid(body) or not body.is_visible_in_tree():return false
	if body.has_meta("break_pane"):
		var open:Callable=body.get_meta("break_pane")
		if not open.is_valid():return false
		var chance:float=BREAK_CHANCE.get(weapon,1.)
		var result:int=open.call(hit.position,chance,rng.randf(),rng.randi())
		if result==Fracture.Hit.BLOCKED:return false
		if result==Fracture.Hit.WEB:
			# The window has already released its loose cells. Add fine grit.
			var fx=bag.combat.fx
			fx.spray(fx.SPLINTER,hit.position,hit.normal,5,1.42,.65,.004,.19,Color(.71,.86,.91),7.,1.4)
			bag.combat.voice.at_any("ward",3,hit.position,-10.,1.77)
			return true
		_window(body,hit.position,direction)
		return true
	if not body.has_meta("fragile_stock"):return false
	var group:Dictionary=bag.groups.get(body.get_meta("fragile_stock"),{})
	if group.is_empty():return false
	var owner_id:=body.shape_find_owner(hit.shape)
	for item in group.slots:
		if item.get("fragile_owner",-1)!=owner_id or item.fragile_body!=body:continue
		var center:=body.to_global(item.pt)
		bag.take_from_world(item)
		_scatter(center,direction,item.id)
		return true
	return false

func blast(at:Vector3,normal:Vector3,direct:Dictionary,radius:float):
	if direct:impact(direct,-normal)
	var sphere:=SphereShape3D.new()
	sphere.radius=radius
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=sphere
	query.transform.origin=at
	query.collision_mask=TRACE_MASK
	query.collide_with_areas=true
	var space:=get_world_3d().direct_space_state
	var origin:=at+normal*.065
	for hit in space.intersect_shape(query,64):
		var body:=hit.collider as CollisionObject3D
		if not body or not (body.has_meta("fragile_stock") or body.has_meta("break_pane")):continue
		# The first surface between blast and centre must be this very
		# item. A thin wall or a closed door still shields the next room.
		var owner_id:=body.shape_find_owner(hit.shape)
		var center:=body.to_global(body.shape_owner_get_transform(owner_id).origin)
		var ray:=PhysicsRayQueryParameters3D.create(origin,center,TRACE_MASK)
		ray.collide_with_areas=true
		var first:=space.intersect_ray(ray)
		if first and first.collider==body and first.shape==hit.shape:
			impact(first,origin.direction_to(center))

func launch(id:int)->bool:
	if flying.size()>=MAX_THROWS or not can_break(id):return false
	var hand:=bag.held as MeshInstance3D
	if not is_instance_valid(hand) or not hand.is_visible_in_tree():return false
	var p:=bag.p as CharacterBody3D
	var cam:Camera3D=bag.p.cam
	var box:=hand.mesh.get_aabb()
	var at:=hand.to_global(box.get_center())
	var up:=p.up_direction
	var forward:=-cam.global_basis.z
	var eye:=p.global_position+up*1.38
	var space:=get_world_3d().direct_space_state
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,at,1,[p.get_rid()])):return false
	var goal:=cam.global_position+forward*22.
	var sight:=PhysicsRayQueryParameters3D.create(cam.global_position,goal,TRACE_MASK,[p.get_rid()])
	sight.collide_with_areas=true
	goal=space.intersect_ray(sight).get("position",goal)
	var dir:=at.direction_to(goal)
	if dir.dot(forward)<.1:dir=forward
	# Sweep the full distance every tick, even across the thin pane at
	# low frame rates. Launch from the actual hand rather than the camera.
	var ball:=SphereShape3D.new()
	ball.radius=clampf(minf(box.size.x,box.size.z)*.5,.032,.115)
	var cast:=ShapeCast3D.new()
	cast.shape=ball
	cast.enabled=false
	cast.collision_mask=TRACE_MASK
	cast.collide_with_areas=true
	cast.max_results=1
	cast.add_exception(p)
	add_child(cast)
	cast.global_position=at
	var prop:=MeshInstance3D.new()
	prop.mesh=hand.mesh
	prop.material_override=hand.material_override
	prop.layers=hand.layers
	cast.add_child(prop)
	prop.global_transform=hand.global_transform
	flying.append({"id":id,"cast":cast,"mesh":prop,"center":box.get_center(),
		"v":dir*11.8+up*.86+p.velocity.limit_length(3.),"up":up,
		"axis":cam.global_basis.x,"life":3.})
	bag.combat.voice.at_any("on_soft",3,at,-13.,1.55)
	set_physics_process(true)
	return true

func _flight(q:Dictionary,dt:float)->bool:
	q.life-=dt
	if q.life<0.:return false
	var cast:ShapeCast3D=q.cast
	var prop:MeshInstance3D=q.mesh
	q.v-=q.up*9.8*dt
	cast.target_position=q.v*dt
	cast.force_shapecast_update()
	if cast.is_colliding():
		var at:=cast.get_collision_point(0)
		var dir:Vector3=q.v.normalized()
		var hit:Dictionary=cast.collision_result[0]
		hit.position=at
		impact(hit,dir)
		_scatter(at,-dir,q.id)
		return false
	cast.position+=cast.target_position
	prop.basis=Basis(q.axis,-dt*11.)*prop.basis
	prop.position=-(prop.basis*q.center)
	return true

# Reserve the budget before cutting a cell out of the retained mesh.
# At distance or under sustained fire, keep the remaining pieces bonded.
func chip_budget(at:Vector3) -> int:
	if not is_instance_valid(bag.p):return 0
	var d:float=bag.p.global_position.distance_squared_to(at)
	if d>24.*24.:return 0
	var near:=d<=9.*9.
	var high:bool=bag.game.quality>=2
	var left:=MAX_CHIPS if high else MAX_CHIPS/2
	for batch in falls:left-=batch.bodies.size()
	return clampi(left,0,(Fall.MAX_PIECES if high else 2) if near else 1)

func shed_glass(sheet:MeshInstance3D,scar:Dictionary,parts:Array[PackedVector2Array]):
	var batch:=Fall.new()
	add_child(batch)
	batch.launch(sheet,scar,parts,bag.p)
	falls.append(batch)
	set_physics_process(true)

func chip_sound(at:Vector3):
	if is_instance_valid(bag.p) and bag.p==bag.ch.pl and not bag.game.transitioning:
		bag.combat.voice.at_any("case",4,at,-16.,1.86)

func clear():
	for batch in falls:batch.queue_free()
	falls.clear()
	for q in flying:q.cast.queue_free()
	for q in bursts:q.node.queue_free()
	flying.clear()
	bursts.clear()
	set_physics_process(false)

# Small pottery and curved bottle wall fragments, with a cut rim.
func _shard_mesh(china:bool)->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:=[Vector3(-.50,-.25,-.066),Vector3(.22,-.59,0),Vector3(.45,.31,-.05),Vector3(-.18,.45,0)]
	for i in ring.size():
		var a:Vector3=ring[i]
		var b:Vector3=ring[(i+1)%ring.size()]
		var inner:=Vector3.FORWARD*.075
		st.set_normal(a.cross(b).normalized())
		st.set_uv(Vector2(0.,.04))
		st.add_vertex(Vector3.ZERO)
		st.set_uv(Vector2(.05,.002))
		st.add_vertex(a)
		st.add_vertex(b)
		st.set_normal((a+b+Vector3.BACK*.27).normalized())
		st.set_uv(Vector2(1.,.0))
		for v:Vector3 in [a,b,b+inner,a,b+inner,a+inner]:st.add_vertex(v)
	if china:
		var mat:=StandardMaterial3D.new()
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_color=Color(.87,.8,.69)
		mat.roughness=.43
		st.set_material(mat)
	else:
		var mat:=Fracture.finish()
		mat.set_shader_parameter("tint",Color(.23,.84,.65))
		st.set_material(mat)
	return st.commit()

func _reserve():
	if bursts.size()>=MAX_BURSTS:
		var oldest:Dictionary=bursts.pop_front()
		oldest.node.hide()
		oldest.node.queue_free()

func _window(body:Node3D,at:Vector3,dir:Vector3):
	_reserve()
	var surface:=body.get_node("GlassSheet") as MeshInstance3D
	var optical:=Fracture.finish(surface.material_override as ShaderMaterial,true)
	var sheet:=MeshInstance3D.new()
	var contact:=body.to_local(at)
	optical.set_shader_parameter("strike",Vector2(contact.x,contact.y))
	var old_hits:=PackedVector2Array()
	for scar:MeshInstance3D in surface.get_children():
		old_hits.append(Vector2(scar.position.x,scar.position.y))
		scar.queue_free()
	sheet.mesh=Fracture.new().pane(contact,body.global_basis.inverse()*dir,rng.randi(),bag.game.quality>=2,old_hits)
	sheet.material_override=optical
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	sheet.global_transform=body.global_transform
	bursts.append({"node":sheet,"glass":optical,"t":0.,"clink":0})
	_sound(at,dir,true,false)

func _scatter(at:Vector3,dir:Vector3,id:int):
	_reserve()
	var china:=id in PORCELAIN
	var up:Vector3=bag.p.up_direction
	var count:=15 if china else 25
	if china and not porcelain:porcelain=_shard_mesh(true)
	if not china and not shard:shard=_shard_mesh(false)
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=porcelain if china else shard
	batch.instance_count=count
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.layers=4 if bag._aboard() else 1
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position=at
	var parts:=[]
	for i in count:
		var axis:=Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		var pos:=Vector3.ZERO
		var turn:=Basis(axis,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.017,.085))
		var pose:=Transform3D(turn,pos)
		var v:=axis*rng.randf_range(.44,2.37)+dir*rng.randf_range(.61,2.3)+up*1.55
		batch.set_instance_color(i,Color.WHITE)
		batch.set_instance_transform(i,pose)
		parts.append({"pose":pose,"v":v,"spin":axis*rng.randf_range(7.,17.),"bounce":0})
	bursts.append({"node":node,"batch":batch,"parts":parts,"up":up,"t":0.,"clink":0,"china":china})
	_sound(at,dir,false,china)

func _sound(at:Vector3,dir:Vector3,glass:bool,china:bool):
	# The existing capped weapon pool carries tiny splinters directly from
	# the contact, separate from the heavier tumbling sections of the pane.
	if not china:
		var fx=bag.combat.fx
		fx.spray(fx.SPLINTER,at,dir,16 if glass else 7,4.75,1.6,.016,.43,Color(1.34,1.71,1.93),8.3,2.2)
	bag.combat.voice.at_any("on_stone",4,at,-6. if glass else -11.,1.45 if china else 1.86)
	if not china:bag.combat.voice.at_any("ward",3,at,-6. if glass else -13.,1.4)
	set_physics_process(true)

func _debris(q:Dictionary,dt:float):
	var at:Vector3=q.node.global_position
	var up:Vector3=q.up
	var k:=1.-smoothstep(1.14,1.62,q.t)
	var trace:=PhysicsRayQueryParameters3D.create(at,at,1,[bag.p.get_rid()])
	var space:=get_world_3d().direct_space_state
	for i in q.parts.size():
		var item:Dictionary=q.parts[i]
		if item.bounce>=2 and k==1.:continue
		var pose:Transform3D=item.pose
		if item.bounce<2:
			item.v-=up*9.8*dt
			trace.from=at+pose.origin
			trace.to=trace.from+item.v*dt
			var h:=space.intersect_ray(trace)
			if h:
				pose.origin=h.position-at+h.normal*.013
				item.v=item.v.bounce(h.normal)*.28
				item.bounce+=1
				if q.t>.12 and q.clink<3 and item.bounce==1:
					bag.combat.voice.at_any("case",4,h.position,-14.-q.clink*2.,rng.randf_range(1.3,1.95))
					q.clink+=1
				if item.bounce==2:
					# Settle flat without reusing a non-orthogonal basis as a rotation.
					var normal:=pose.basis.x.cross(pose.basis.y).normalized()
					pose.basis=Basis(Quaternion(normal,h.normal))*pose.basis
			else:
				pose.origin=trace.to-at
				pose.basis=Basis(item.spin.normalized(),item.spin.length()*dt)*pose.basis
			item.pose=pose
		pose.basis=pose.basis.scaled(Vector3.ONE*k)
		q.batch.set_instance_transform(i,pose)

func _physics_process(dt:float):
	if not is_instance_valid(bag.p) or bag.p!=bag.ch.pl or bag.game.transitioning:
		clear()
		return
	for i in range(flying.size()-1,-1,-1):
		if not _flight(flying[i],dt):
			flying[i].cast.queue_free()
			flying.remove_at(i)
	for i in range(bursts.size()-1,-1,-1):
		var q:Dictionary=bursts[i]
		q.t+=dt
		if q.t>=1.62:
			q.node.queue_free()
			bursts.remove_at(i)
		elif q.has("glass"):
			q.glass.set_shader_parameter("age",q.t)
			if q.clink<3 and q.t>.32+q.clink*.178:
				bag.combat.voice.at_any("case",4,q.node.to_global(Vector3(0,-1.6,0)),-12.-q.clink*2.,rng.randf_range(1.38,1.82))
				q.clink+=1
		else:_debris(q,dt)
	for i in range(falls.size()-1,-1,-1):
		if not falls[i].advance(dt):
			falls[i].queue_free()
			falls.remove_at(i)
	if bursts.is_empty() and flying.is_empty() and falls.is_empty():set_physics_process(false)
