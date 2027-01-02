extends SceneTree
# Headless geometry and continuity checks for the sword, procession and bindings.
const Cliff=preload("res://worlds/jing/precipice.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const Sword=preload("res://worlds/jing/sword_forge.gd")
var errors:=0

func _check(ok:bool,label:String)->void:
	if not ok:
		push_error(label)
		errors+=1

func _initialize()->void:
	call_deferred("_run")

# Shoot short rays through the real triangles. A texture painted on a flat
# guard would close both windows. Stop before reaching the ring at z = -5.
func _inspect_guard(body:Forge)->void:
	var probes:=[Vector2(7.94,-2.12),Vector2(16.,.69),Vector2(16.,3.),Vector2(0.,0.)]
	var hits:=[false,false,false,false]
	var centre:=Cliff.HEART+Vector3.UP*88.
	for i in range(0,body._idx.size(),3):
		var a:=body._pos[body._idx[i]]-centre
		var b:=body._pos[body._idx[i+1]]-centre
		var c:=body._pos[body._idx[i+2]]-centre
		if maxf(a.y,maxf(b.y,c.y)) < -2.2 or minf(a.y,minf(b.y,c.y)) > 3.1:continue
		for j in probes.size():
			if hits[j]:continue
			var p:=Vector3(probes[j].x,probes[j].y,0.)
			hits[j]=Geometry3D.segment_intersects_triangle(p+Vector3.BACK*5.5,p-Vector3.BACK*3.9,a,b,c)!=null
	_check(hits==[false,false,true,true],"pierced guard and raised central seal")

func _inspect_blades(body:Forge)->void:
	var tips:={}
	var ridge:=0.
	var trough:=0.
	var edge:=0.
	var flat:=0.
	for i in body._pos.size():
		if roundi(body._pay[4*i+3]*32./255.)!=Sword.BLADE:continue
		var p:=body._pos[i]-Cliff.HEART
		if absf(p.x)>39.:
			if body._uv[i].y<.01:tips[roundi(p.x)]=p.y
			continue
		if absf(p.y-54.)>.01:continue
		var width:=absf(body._uv[i].x)
		ridge=maxf(ridge,p.z)
		if width<.001:trough=maxf(trough,p.z)
		if width>.99:edge=maxf(edge,body._col[i].get_luminance())
		if width>.6 and width<.75:flat=maxf(flat,body._col[i].get_luminance())
	_check(tips.size()==4,"two pairs of sentinels")
	var positions:=tips.keys()
	positions.sort()
	if positions.size()==4:
		for i in 2:
			var outer:float=tips[positions[3*i]]
			var inner:float=tips[positions[i+1]]
			_check(outer-inner>15.,"outer sentinels elevated above the inner rank")
	_check(trough>0. and ridge>trough+.12,"central groove below the steel ridge")
	_check(flat>0. and edge>flat*2.,"bright honed edge distinct from blue steel")

func _run()->void:
	for photo:bool in [false,true]:
		var cliff:=Cliff.new()
		root.add_child(cliff)
		cliff._photo=photo
		cliff._finish.shader=preload("res://worlds/jing/precipice_finish.gdshader")
		cliff._sword(Cliff.HEART)
		var body:=cliff._geo
		var count:=body._pos.size()
		var normal_ok:=true
		var kinds:={}
		for i in count:
			if not body._pos[i].is_finite() or not body._nor[i].is_normalized() or not body._uv[i].is_finite():normal_ok=false
			var kind:=roundi(body._pay[4*i+3]*32./255.)
			kinds[kind]=kinds.get(kind,0)+1
		_check(normal_ok,"invalid sword vertex")
		_check(count<100000,"sword vertex budget")
		_inspect_guard(body)
		_inspect_blades(body)
		for kind in [11,12,16,17,18,19,20,Sword.WRAP]:_check(kinds.has(kind),"missing finish %s"%kind)
		_check(body.at==Transform3D.IDENTITY,"sword altered next prop transform")
		cliff._shackle(Vector3(623,119,287),-1.,30.)
		cliff._banner(Vector3(729,84,272),23.,4.2)
		cliff._deck(Vector3(714,84,241),73.,82.)
		_check(cliff._collision.size()%3==0,"incomplete collider triangles")
		var shape:=ConcavePolygonShape3D.new()
		shape.set_faces(cliff._collision)
		_check(shape.get_faces().size()==cliff._collision.size(),"lost stone steps")
		cliff._flush()
		_check(cliff.get_child_count()==1,"sword draw count")
		var mesh:Mesh=cliff.get_child(0).mesh
		var bounds:=mesh.get_aabb()
		_check(mesh.get_surface_count()==1 and bounds.end.y>216.,"hilt and chain bounds")
		var stone:=StaticBody3D.new()
		var collider:=CollisionShape3D.new()
		collider.shape=shape
		shape.backface_collision=true
		stone.add_child(collider)
		cliff.add_child(stone)
		await physics_frame
		await physics_frame
		var state:=root.world_3d.direct_space_state
		for z in range(238,282):
			var p:=Vector3(714.,84.,z)
			var floor_hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP))
			_check(not floor_hit.is_empty() and absf(floor_hit.position.y-84.)<.001,"altar approach at z=%s"%z)
		for i in 8:
			var ray:=Vector3.BACK.rotated(Vector3.UP,TAU*i/8.)
			var aim:=Cliff.HEART+Vector3.UP*1.63
			var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(aim+ray*14.,aim))
			_check(not hit.is_empty() and hit.position.distance_to(aim)>9.,"seal side %s"%i)
		print("WENJIAN photo=",photo," vertices=",count," kinds=",kinds," collider=",cliff._collision.size()/3)
		cliff.free()
	print("WENJIAN ",errors," failures")
	quit(int(errors>0))
