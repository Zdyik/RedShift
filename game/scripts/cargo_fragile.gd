extends Node3D
## Fragile cargo belongs to the current hold. Static stock stays instanced.
## Only a throw or an impact needs a simulation, with no per-shard bodies.
const C=preload("res://scripts/cargo_list.gd")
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
func impact(hit:Dictionary,direction:Vector3)->bool:
	var body:=hit.get("collider") as CollisionObject3D
	if not is_instance_valid(body) or not body.is_visible_in_tree():return false
	if body.has_meta("break_pane"):
		var open:Callable=body.get_meta("break_pane")
		if not open.is_valid() or not open.call(hit.position):return false
		_scatter(hit.position,direction,-1,body.global_transform)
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

func clear():
	for q in flying:q.cast.queue_free()
	for q in bursts:q.node.queue_free()
	flying.clear()
	bursts.clear()
	set_physics_process(false)

# Unit triangle centred at its centroid. Mapping its two axes to a pair
# of fracture edges lets one MultiMesh tile the entire pane exactly.
func _shard_mesh(china:bool)->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a:=Vector3(-1.,-1.,0.)/3.
	var b:=a+Vector3.RIGHT
	var c:=a+Vector3.UP
	var points:=[a,b,c]
	# The clear face and the freshly exposed bevel have very different
	# transmission. A narrow cut catches the lamps even when seen edge-on.
	var inset:=.91 if china else .963
	st.set_normal(Vector3.BACK)
	st.set_color(Color(.89,.88,.8) if china else Color(.38,.48,.53,.22))
	for v:Vector3 in points:st.add_vertex(v*inset)
	for i in 3:
		var p:Vector3=points[i]
		var q:Vector3=points[(i+1)%3]
		var outer:=Vector3.FORWARD*(.045 if china else .003)
		var x:=p+outer
		var y:=q+outer
		st.set_normal((Vector3.BACK+(p+q).normalized()*.8).normalized())
		st.set_color(Color.WHITE)
		for v:Vector3 in [p*inset,x,y,p*inset,y,q*inset]:st.add_vertex(v)
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.36 if china else .088
	if not china:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.metallic=.09
		mat.rim_enabled=true
		mat.rim=.74
		mat.rim_tint=.22
		mat.emission_enabled=true
		mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission=Color(.72,.84,.96)
		mat.emission_energy_multiplier=.76
	st.set_material(mat)
	return st.commit()

func _glint(tint:Color,normal:Vector3,view:Vector3)->Color:
	# The two-sided shards share a material. Reflect more of the environment
	# at grazing angles without making the entire sheet opaque.
	var facing:=clampf(absf(view.dot(normal)),0.,1.)
	tint.a=.52+.46*pow(1.-facing,3.)
	return tint

func _scatter(at:Vector3,dir:Vector3,id:int,pane:=Transform3D.IDENTITY):
	var glass:=id<0
	var china:=id in PORCELAIN
	var up:Vector3=bag.p.up_direction
	var count:=15 if china else 21
	var cols:=5 if bag.game.quality>=2 else 4
	var rows:=cols+1
	if glass:count=2*cols*rows
	if bursts.size()>=MAX_BURSTS:
		var oldest:Dictionary=bursts.pop_front()
		oldest.node.hide()
		oldest.node.queue_free()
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
	var pieces:=[]
	if glass:
		var grid:=PackedVector3Array()
		for y in rows+1:
			for x in cols+1:
				var u:=x+rng.randf_range(-.31,.31) if x>0 and x<cols else float(x)
				var v:=y+rng.randf_range(-.31,.31) if y>0 and y<rows else float(y)
				var pt:=Vector3((u/cols-.5)*1.97,(v/rows-.5)*2.62,0.)
				grid.append(pane*pt-at)
				if x==0 or y==0:continue
				var i:=grid.size()-1
				var a:=grid[i-cols-2]
				var b:=grid[i-cols-1]
				var c:=grid[i-1]
				var d:=grid[i]
				if (x+y)%2==0:pieces.append_array([[a,b,c],[b,d,c]])
				else:pieces.append_array([[a,b,d],[a,d,c]])
	var parts:=[]
	var view:=at.direction_to(bag.p.cam.global_position)
	for i in count:
		var axis:=Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		var pos:=Vector3.ZERO
		var turn:=Basis(axis,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.017,.085))
		if glass:
			var tri:Array=pieces[i]
			pos=(tri[0]+tri[1]+tri[2])/3.
			turn=Basis(tri[1]-tri[0],tri[2]-tri[0],pane.basis.z)
		var pose:=Transform3D(turn,pos)
		var v:=axis*rng.randf_range(.44,2.37)+dir*rng.randf_range(.61,2.3)/(1.+pos.length())
		v+=up*(.21 if glass else 1.55)
		var tint:=Color("dceff1") if glass else (Color("ffe4b8") if china else Color("a1e6d4"))
		tint=tint.lightened(rng.randf()*.52)
		batch.set_instance_color(i,tint if china else _glint(tint,turn.z.normalized(),view))
		batch.set_instance_transform(i,pose)
		parts.append({"pose":pose,"v":v,"spin":axis*rng.randf_range(7.,17.),"bounce":0,"tint":tint})
	bursts.append({"node":node,"batch":batch,"parts":parts,"up":up,"t":0.,"clink":0,"china":china})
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
	var view:=at.direction_to(bag.p.cam.global_position)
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
		if not q.china:q.batch.set_instance_color(i,_glint(item.tint,pose.basis.z.normalized(),view))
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
		else:_debris(q,dt)
	if bursts.is_empty() and flying.is_empty():set_physics_process(false)
