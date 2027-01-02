extends "res://tests/vesper_blocks.gd"
## --resolution 1280x720 --fixed-fps 24 --disable-vsync --script res://tests/vesper_air.gd -- review [pilot|motion]
const REELS := {"hero0":12., "hero3":13., "hero2":11., "hero1":9., "rise0":6.}
var failures:=0
const Media = preload("res://scripts/vesper/sky_media.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Lantern = preload("res://scripts/vesper/expo_lantern.gd")
const Scatter = preload("res://scripts/vesper/expo_scatter.gd")

func _emitter(group: Node3D) -> void:
	var head:=group.get_node_or_null("Lantern") as MeshInstance3D
	var beam:=group.get_node_or_null("Scatter") as MeshInstance3D
	var hero:=group.get_node_or_null("Hologram") as MeshInstance3D
	var cloud:=group.get_node_or_null("Afterglow") as MeshInstance3D
	if not (head and hero and cloud and beam):return # Covered by the part count.
	var swivel:=head.position+Vector3.UP*Lantern.PIVOT
	var axis:=swivel.direction_to(hero.position)
	var lens:=swivel+axis*Lantern.FOCUS
	if not beam.mesh is BoxMesh or not beam.mesh.size.is_equal_approx(Vector3.ONE):failures+=1
	if lens.distance_to(beam.position-beam.basis.y*.5)>.0001:failures+=1
	if hero.position.distance_to(beam.position+beam.basis.y*.5)>.0001:failures+=1
	if not head.get_node_or_null("Spill") is OmniLight3D:failures+=1
	if not hero.transform.is_equal_approx(cloud.transform):failures+=1
	if cloud.mesh.surface_get_array_len(0)!=3*Scatter.COUNT:failures+=1
	for node in [cloud,beam,group.get_node("Signature")]:
		if node.get_instance_shader_parameter(&"delay")!=hero.get_instance_shader_parameter(&"delay"):failures+=1

# --headless --script res://tests/vesper_air.gd -- review layout
# Keep the twelve original commissions facing the concourses at both LODs.
# Measure the actual installed cabinets after the glass overlay was removed.
func _layout() -> void:
	var towers:=Architecture.new()
	var shows:=Media.new()
	var palette:={"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}}
	var panels:=0
	var objects:=0
	var exhibits:={}
	for district in 6:
		var plaza:Vector2i=Plan.STOPS[district]+Vector2i.UP
		var space:=Node3D.new()
		shows.plaza(space,plaza,district)
		objects+=space.get_child_count()
		for group:Node3D in space.get_children():
			if group.get_meta("channel",-1)!=district: failures+=1
			for part in ["Hologram","Afterglow","Signature","Scatter","Lantern"]:
				var instance:=group.get_node_or_null(part) as MeshInstance3D
				if not instance or not instance.mesh or instance.mesh.get_surface_count()!=1:
					failures+=1
					continue
				if part=="Hologram":
					exhibits[instance.mesh]=true
					# Bound the rotating parts by their actual distance from
					# the spindle. The corners of a cylinder's box are empty.
					var radius:=0.
					for vertex:Vector3 in instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
						radius=maxf(radius,vertex.length())
					# Add the vertical bob and the perfume cap's opening stroke.
					radius+=.018+(.097 if district==4 else 0.)
					var high:=instance.position.y+radius*instance.basis.x.length()
					var floor_m:float=city_floor(district)
					print("Exhibit ",district," swept top ",high," dirigible floor ",floor_m)
					if radius>.94 or high>=floor_m:failures+=1
					if instance.mesh.surface_get_array_len(0)<1000: failures+=1
				if part=="Signature" and not instance.mesh is TextMesh:failures+=1
			_emitter(group)
		space.free()
		for side in 4:
			var cell:Vector2i=plaza+Media.STREETS[side]
			var expected:={}
			for k in 2:
				var corner:int=Media.ADDRESSES[side][k]
				var ad:int=Media.PROGRAMMES[district][2*side+k]
				if ad==0:continue
				expected[corner]=true
				panels+=1
			for lod in 2:
				var batch:=Batch.new(palette)
				towers.build(batch,cell,district,lod)
				var found:={}
				for item in batch.root.get_children():
					if not item is MeshInstance3D or not item.mesh is QuadMesh:continue
					if item.mesh.material not in towers.displays.reels.values():continue
					var dir:Vector2i=-Media.STREETS[side]
					if item.basis.z.normalized().dot(Vector3(dir.x,0.,dir.y))<.99:continue
					var lot:=int(item.position.x>Plan.MID)+2*int(item.position.z>Plan.MID)
					if expected.has(lot):found[lot]=true
				if found!=expected:
					printerr("AIR mismatch ",district," ",cell," ",lod," ",expected," ",found)
					failures+=1
				batch.root.free()
	if panels!=12 or objects!=6 or exhibits.size()!=6:failures+=1
	print("AIR layout ",panels," facades, ",objects," projections, two LODs, failures ",failures)
	quit(int(failures>0))

func city_floor(district:int)->float:
	var Route=preload("res://scripts/vesper/airways.gd")
	var orbit=Route.circuit(Plan.STOPS[district]+Vector2i.UP,district)
	# Account for the gondola, pitch, roll, and both altitude cycles.
	return orbit.altitude-12.-2.9-3.5

func _record(id:String,lens:Camera3D)->void:
	lens.reset_physics_interpolation()
	for i in 18:await RenderingServer.frame_post_draw
	var moving:=OS.get_cmdline_user_args().has("motion") and REELS.has(id)
	var count:=144 if moving else 1
	var start:=lens.global_transform
	var costs:Array[float]=[]
	for i in count:
		if moving:
			var s:=smoothstep(0.,1.,i/143.)
			lens.global_position=start.origin+start.basis.x*float(REELS[id])*s
		await RenderingServer.frame_post_draw
		costs.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		var key:=id if i==0 else "%s_%03d"%[id,i]
		if root.get_camera_3d()!=lens or root.get_texture().get_image().save_jpg(output+key+".jpg",.97)!=OK:
			failures+=1
	costs.sort()
	print("AIR ",id," frames ",count," gpu_ms ",snappedf(costs[count>>1],.01)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func _run() -> void:
	seed(83041)
	Engine.max_fps=0
	var args:=OS.get_cmdline_user_args()
	if args.has("layout"):
		_layout()
		return
	var folder:="air_pilot/" if "pilot" in args else "air/"
	output=ProjectSettings.globalize_path("res://../qa/evidence/lighting/"+folder)
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	for zone in [0,3,2,1,4,5]:
		await _district(zone)
		await _view("vista"+str(zone),Vector3(0.,186.,0.),Vector3(250.,55.,-381.),42.)
		await _view("rise"+str(zone),Vector3(0.,69.,0.),Vector3(72.,119.,-98.),67.)
		await _view("walk"+str(zone),Vector3(4.,1.76,43.),Vector3(16.,51.,-36.),66.)
		match zone:
			0: await _view("hero0",Vector3(14.,60.,-14.),Vector3(111.,105.,-126.),43.)
			1: await _view("hero1",Vector3(32.,65.,-123.),Vector3(56.,88.,-217.),48.)
			2: await _view("hero2",Vector3(24.,124.,-75.),Vector3(103.,137.,-165.),57.)
			3: await _view("hero3",Vector3(82.,67.,-32.),Vector3(111.,85.,-183.),48.)
			4: await _view("hero4",Vector3(24.,40.,-32.),Vector3(92.,78.,-166.),50.)
			5: await _view("hero5",Vector3(12.,24.,-48.),Vector3(90.,78.,-143.),47.)
	await process_frame
	RenderingServer.viewport_set_measure_render_time(vp,false)
	city.queue_free()
	city=null
	p=null
	for i in 8:await process_frame
	print("AIR failures ",failures)
	quit(int(failures>0))
