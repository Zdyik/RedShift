extends "res://tests/jinglan_photo.gd"

func run()->void:
	seed(80641)
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.headless=true
	world.photo="base" not in OS.get_cmdline_user_args()
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.overlay.hide()
	world.set_process(false)
	root.add_child(camera)
	camera.far=5100.
	camera.near=.06
	camera.current=true
	timing=true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/basins/contacts/")
	DirAccess.make_dir_recursive_absolute(d)
	for item in [
		["shore",0,Vector3(29,1.5,628),Vector3(26,-2.1,614.),55.,0],
		["pool",0,Vector3(24.,5.13,519.),Vector3(20,.1,506.),56.,0],
		["ding",0,Vector3(11.75,1.56,487.12),Vector3(8.6,1.3,481.94),53.,0]]:
		var id:String=item[0]
		await shoot("contacts",item)
		if id=="shore":frame_stones()
		var tint:=StandardMaterial3D.new()
		tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.albedo_color=Color(.15,1.,.81,.47)
		tint.no_depth_test=true
		tint.render_priority=126
		var review:=Node3D.new()
		review.visible=false
		root.add_child(review)
		for tile:Node3D in world.district.active.values():
			for body:StaticBody3D in tile.find_children("*","StaticBody3D",true,false):
				if id=="shore" and body.name!="ShoreStones":continue
				outline(body,review,tint,id)
		if id=="ding":
			for body:StaticBody3D in world.realm.find_children("*","StaticBody3D",true,false):
				outline(body,review,tint,id)
		print("CONTACT ",id," shapes ",review.get_child_count())
		if review.get_child_count()==0:faults+=1
		for n in 25:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+id+".png")!=OK:faults+=1
		review.visible=true
		for n in 5:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+id+"_physics.png")!=OK:faults+=1
		review.queue_free()
		await process_frame
	world.queue_free()
	for i in 8:await process_frame
	print("CONTACT VIEWS ",faults," failures")
	quit(int(faults>0))

func frame_stones():
	var best:=-INF
	var focus:=Vector3.ZERO
	for tile:Node3D in world.district.active.values():
		var body:=tile.get_node_or_null("ShoreStones") as StaticBody3D
		if not body:continue
		for owner in body.get_shape_owners():
			var part:=body.shape_owner_get_shape(owner,0) as ConcavePolygonShape3D
			var t:=body.global_transform*body.shape_owner_get_transform(owner)
			var p:=t*part.get_debug_mesh().get_aabb().get_center()
			var at:Vector2=Vector2(p.x,p.z)+world.offset
			if absf(at.x)<16. or absf(at.x)>57. or absf(at.y-617.)>18.:continue
			var exposed:float=p.y-world.ground.height(at)
			if p.y<.08 or exposed<.025 or p.y>2.2:continue
			var score:=exposed-.032*absf(p.y-.49)-.003*absf(at.x-27.)
			if score>best:best=score;focus=p
	if not is_finite(best):
		faults+=1
		return
	print("STONE focus ",focus," offset ",world.offset)
	camera.position=focus+Vector3(-1.32,1.49,2.35)
	camera.look_at(focus)
	camera.reset_physics_interpolation()

func outline(body:StaticBody3D,review:Node3D,tint:StandardMaterial3D,id:String):
	for owner in body.get_shape_owners():
		if body.is_shape_owner_disabled(owner):continue
		var t:=body.global_transform*body.shape_owner_get_transform(owner)
		if id=="pool":
			var p:Vector2=Vector2(t.origin.x,t.origin.z)+world.offset-Vector2(20,506)
			if absf(p.x)>6.05 or absf(p.y)>10.05:continue
		if id=="ding":
			var p:Vector2=Vector2(t.origin.x,t.origin.z)+world.offset-Vector2(8,482)
			if absf(p.x)>3. or absf(p.y)>4.:continue
		if id=="shore" and t.origin.distance_to(camera.position)>6.:continue
		var part:=body.shape_owner_get_shape(owner,0)
		var draw:=MeshInstance3D.new()
		var geometry:=part.get_debug_mesh()
		var faces:=geometry.get_faces()
		if faces.is_empty():draw.mesh=geometry
		else:
			var lines:=PackedVector3Array()
			for j in range(0,faces.size(),3):
				lines.append_array(PackedVector3Array([faces[j],faces[j+1],faces[j+1],faces[j+2],faces[j+2],faces[j]]))
			var wire:=ArrayMesh.new()
			var arrays:=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=lines
			wire.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
			draw.mesh=wire
		draw.material_override=tint
		draw.transform=t
		draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		review.add_child(draw)
