extends "res://tests/jing_orders.gd"
## Sweep flight paths in both active neighbourhoods. Capture the transforms
## before renderer submission so this also works with the headless driver.
class Witness extends "res://worlds/jing/mountain_flight.gd":
	var centers:Dictionary={}
	func pose(k:int,i:int,center:Vector3,direction:Vector3,bank:float,size:float,data:Color)->void:
		super.pose(k,i,center,direction,bank,size,data)
		centers[Vector2i(k,i)]=Transform3D(Basis.looking_at(direction,Vector3.UP),center-Vector3(world.offset.x,0.,world.offset.y))

func _circuit(i:int,upper:bool)->void:
	var sky:Witness=world.auspices
	sky.set_process(false)
	var site:Dictionary=world.atlas.sites[Atlas.CITIES[i]]
	var focus:=Vector3(site.pos.x,world.atlas.site_y(site),site.pos.y)
	if upper:focus+=Peaks.THRONES[i]
	var space:PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
	var ray:=PhysicsRayQueryParameters3D.new()
	ray.hit_back_faces=true
	for k in 3:
		var count:int=sky.batches[k].instance_count
		for j in range(count>>1 if upper else 0,count if upper else count>>1):
			var previous:=Vector3.INF
			var slot:=Vector2i(k,j)
			for frame in 811:
				sky.clock=frame*.1
				sky._track(k,j,focus,upper,i,1.)
				var pose:Transform3D=sky.centers[slot]
				var p:=pose.origin
				_expect(p.is_finite() and pose.basis.is_finite(),"non-finite flight pose")
				if frame>0:
					_expect(previous.distance_to(p)<3.1,"jump in trajectory")
					ray.from=previous
					ray.to=p
					var hit:=space.intersect_ray(ray)
					if not hit.is_empty():
						_expect(false,"city %d upper %s slot %s position %s collider %s"%[i,upper,slot,p,hit.collider.get_path()])
						break
					samples+=1
				previous=p

# Sampling the actual baked triangles near the surface catches encroachment
# by a shifted ridge even if the site's own centre is well clear of the road.
func _road_margin(i:int)->void:
	var atlas=world.atlas
	var city:Dictionary=atlas.sites[Atlas.CITIES[i]]
	var peak:Vector3=Peaks.THRONES[i]
	var mesh:ArrayMesh=load("res://worlds/jing/materials/sect%d.res"%i)
	var path:=170.
	for v:Vector3 in mesh.get_meta("collision"):
		var point:Vector3=peak+v
		if point.y< -atlas.site_y(city)-12.:continue
		var xy:Vector2=city.pos+Vector2(point.x,point.z)
		path=minf(path,atlas.road_distance(xy))
	print("Ridge road margin ",Peaks.NAMES[i]," ",snappedf(path,.1))
	_expect(path>12.,"foothills intrude on the road")

func _run()->void:
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.auspices.free()
	world.auspices=Witness.new()
	world.headless=true
	world.photo="photo" in OS.get_cmdline_user_args()
	root.add_child(world)
	for i in 3:
		if i>0:world.visit(Atlas.CITIES[i])
		await _settle()
		_circuit(i,false)
		world.visit(Atlas.CITIES[i],false,false,11+i)
		await _settle()
		_circuit(i,true)
		_road_margin(i)
		print(Peaks.NAMES[i]," airborne segments ",samples)
	world.queue_free()
	for i in 4:await process_frame
	print("PATROLS ",samples," sweeps, ",errors," failures")
	quit(int(errors>0))
