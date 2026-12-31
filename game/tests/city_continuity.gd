extends SceneTree
## --headless --path game --script res://tests/city_continuity.gd
const Horizon=preload("res://scripts/city_horizon.gd")
const Grid=preload("res://scripts/relay_detail_grid.gd")
const Canopy=preload("res://scripts/relay_canopy.gd")
const Flow=preload("res://scripts/traffic_flow.gd")
const Metropolis=preload("res://scripts/relay_metropolis.gd")
const Car=Flow.Car
var failures:=0
var checks:=0

func check(ok:bool,reason:String):
	checks+=1
	if not ok:
		if failures<8:printerr("FAIL ",reason)
		failures+=1

func _initialize():
	call_deferred("run")

func pool(n:int)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=BoxMesh.new()
	mm.use_colors=true
	mm.instance_count=n
	return mm

func sweep():
	var data:=PackedFloat32Array()
	for i in 257:
		data.append_array(PackedFloat32Array([.16,0.,0.,i*.7,0.,1.,0.,i%13,0.,0.,.16,14.,.2,.1,.1,0. if i else .125]))
	var page:=Horizon.new()
	page.upload(pool(257),data)
	var profile:=page.cuts.duplicate()
	check(page.ends[0]==1,"marker lost")
	var peak:=0
	var previous:=1
	for step in 3001:
		var focal:=step*.001
		page.project(focal)
		var count:=page.pool.visible_instance_count
		check(count>=previous,"zoom reversal")
		peak=maxi(peak,count-previous)
		previous=count
		page.project(focal*.995)
		check(count==page.pool.visible_instance_count,"lens chatter")
	print("Vesper 256 same-width attachments, peak arrivals per 0.001 px/m ",peak)
	check(peak<=8 and previous==257,"abrupt cutoff or lost geometry")
	page.upload(pool(257),data)
	check(profile==page.cuts and page.ends.size()==257,"reload changed profile")
	page.project(INF)
	check(page.pool.visible_instance_count==257,"lens fallback")

func mounts():
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.far=3000.
	var host:=Node3D.new()
	root.add_child(host)
	var mesh:=Metropolis.new()._compressor()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shaders/relay_clad.gdshader")
	var placements:=[Transform3D(Basis.IDENTITY,Vector3(-50.,0.,-114.)),Transform3D(Basis.IDENTITY,Vector3(50.,0.,-114.))]
	Grid.many(host,"Test",mesh,material,placements,[],104.,true,0.,124.,.34,true)
	var grid:Grid=host.get_node("TestProjection")
	for fov in [75.,30.,10.,30.,75.]:
		cam.fov=fov
		grid._process(0.)
		var row:MultiMeshInstance3D=grid.get_child(0).get_child(0)
		var inv:float=row.material_override.get_shader_parameter(&"mount_inverse_range")
		check(is_equal_approx(inv*grid._reach,1.),"mount focal length")
		check(row.visibility_range_end-row.visibility_range_end_margin>=grid._reach+50.,"early cell retirement")
	host.free()
	cam.free()

func pairs():
	var host:=Node3D.new()
	var spots:=[]
	for i in 27:spots.append(Transform3D(Basis.IDENTITY,Vector3(i*9.,i*.45,16.)))
	var mat:=StandardMaterial3D.new()
	Canopy.paired(host,spots,"Stem","Flower",BoxMesh.new(),SphereMesh.new(),mat,mat,1060.,86.)
	check(host.get_child_count()>=6,"test needs several cells")
	for i in range(0,host.get_child_count(),2):
		var trunk:MultiMeshInstance3D=host.get_child(i)
		var crown:MultiMeshInstance3D=host.get_child(i+1)
		check(trunk.custom_aabb==crown.custom_aabb and trunk.custom_aabb.has_volume(),"detached crown")
		check(trunk.multimesh.instance_count==crown.multimesh.instance_count,"cell mismatch")
		check(trunk.visibility_range_end==crown.visibility_range_end and trunk.visibility_range_end_margin==crown.visibility_range_end_margin,"different culling")
	host.free()

func traffic():
	var batch:={"mm":pool(24),"poses":{},"turns":{},"order":PackedInt64Array(),"count":0}
	var car:=Car.new()
	car.add_child(car.lid)
	car.batch=batch
	for step in 300:
		var ids:={}
		var old:PackedInt64Array=batch.order.duplicate()
		for j in 12:
			var k:=1+posmod(step+5*j,19)
			if (k+step)%7==1:continue
			ids[1+k*3]=true
			car.driver_id=k
			Flow._submit(car,Transform3D.IDENTITY,0)
		Flow._commit(batch)
		check(batch.count==ids.size() and batch.count==batch.mm.visible_instance_count,"vehicle count")
		for i in batch.count:
			if i<old.size() and ids.has(old[i]):check(batch.order[i]==old[i],"unnecessary slot change")
			check(ids.has(batch.order[i]),"lost car")
	Flow._commit(batch)
	check(batch.count==0,"unoccupied batch")
	var flow:=Flow.new()
	root.add_child(flow)
	flow.add_child(car)
	flow.deck=3
	flow._air_reach=710.
	car.visible=false
	car.clearance=17.
	car.lane={"group":2,"size":500.,"speed":24.,"z":853.}
	var eye:=Flow.Q.frame(3,0.,853.).origin
	for direction:float in [-1.,1.]:
		car.facing=direction
		car.speed=24.
		car.run=249.5*direction
		car.distant_pose=flow._lane_pose(car)
		flow._drive_route(car,0.,eye,0.,false)
		var before:Dictionary=batch.poses.duplicate()
		Flow._commit(batch)
		flow._drive_route(car,.05,eye,0.,false)
		check(before.size()==2 and batch.poses.size()==2,"missing adjacent flight")
		for id in before:
			check(batch.poses.has(id) and batch.poses[id].origin.distance_to(before[id].origin)<1.5,"flight snapped at wrap")
		Flow._commit(batch)
	flow.free()

func run():
	sweep()
	mounts()
	pairs()
	traffic()
	print("CITY CONTINUITY ",checks," checks ",failures," failures")
	quit(1 if failures else 0)
