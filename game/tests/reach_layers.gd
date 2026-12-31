extends "res://tests/brumere_forest_review.gd"
## Isolate the actual instance next to the railway, including its scale,
## rotation, root grade, material and weather. No other tree casts onto it.
const MARK:=Vector2(2207.117,9.375337)
const ARCH:="res://../qa/evidence/reach/"
var focus_tree:=MultiMeshInstance3D.new()
var args:=OS.get_cmdline_user_args()

func isolate()->bool:
	var nearest:=.2
	var src:MultiMeshInstance3D
	var index:=-1
	for tile in world.ground.tiles.values():
		for draw in tile.get_children():
			if not draw is MultiMeshInstance3D:continue
			var m:MultiMesh=draw.multimesh
			if not m.mesh.resource_name.begins_with("birch_"):continue
			for j in m.instance_count:
				var t:Transform3D=draw.global_transform*m.get_instance_transform(j)
				var d:=MARK.distance_to(Vector2(t.origin.x,t.origin.z)+world.offset)
				if d<nearest:
					nearest=d
					src=draw
					index=j
	if not src:return false
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=src.multimesh.use_custom_data
	mm.mesh=src.multimesh.mesh
	mm.instance_count=1
	mm.set_instance_transform(0,src.multimesh.get_instance_transform(index))
	if mm.use_custom_data:mm.set_instance_custom_data(0,src.multimesh.get_instance_custom_data(index))
	focus_tree.multimesh=mm
	focus_tree.transform=src.global_transform
	focus_tree.lod_bias=src.lod_bias
	focus_tree.set_instance_shader_parameter("rooted_patch",true)
	print("ISOLATED ",mm.mesh.resource_name," ground error (m) ",nearest," scale ",mm.get_instance_transform(0).basis.get_scale())
	root.add_child(focus_tree)
	for child in world.get_children():
		if child is Node3D and child!=world.sky and child!=world.sky.key:child.hide()
	return true

func snap(key:String,group:String)->Image:
	var target:=ProjectSettings.globalize_path(ARCH+group+"/")
	DirAccess.make_dir_recursive_absolute(target)
	for j in 36:await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic.save_jpg(target+key+".jpg",.977)!=OK:push_error("Cannot save "+key)
	return pic

func run()->void:
	lens.near=.06
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(6)
	if not valid_site() or not isolate():
		printerr("FAIL no birch")
		quit(1)
		return
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	lens.current=true
	var sun:DirectionalLight3D=world.sky.key
	var leaves:ShaderMaterial=world.ground.flora.materials
	var eye:=ground_point(MARK+Vector2(-3.,-4.),4.)
	var aim:=ground_point(MARK,5.8)
	lens.position=eye
	lens.look_at(aim)
	lens.fov=43.
	for i in 20:await RenderingServer.frame_post_draw
	Engine.time_scale=0.
	var motion:="wind" in args
	print("DIRECT ",sun.shadow_enabled," ",sun.light_energy," ",sun.light_angular_distance," ",sun.directional_shadow_max_distance)
	if "slope" in args:
		for power in [0.,.5,1.,2.]:
			leaves.set_shader_parameter("leaf_depth_scale",power)
			await snap("slant"+str(int(power*10.)),"bias")
		leaves.set_shader_parameter("leaf_depth_scale",1.)
	sun.shadow_enabled=false
	await snap("overlap","disabled")
	sun.shadow_enabled=true
	await snap("overlap","enabled")
	leaves.set_shader_parameter("canopy_skylight",false)
	await snap("sky","disabled")
	leaves.set_shader_parameter("canopy_skylight",true)
	await snap("sky","enabled")
	var dir:=(eye-aim).normalized()
	for meters in [6.,16.,32.,60.]:
		lens.position=aim+dir*meters
		lens.look_at(aim)
		lens.fov=rad_to_deg(2.*atan(2.45/meters))
		world.sky.track(world.offset,world.atlas,lens)
		print("RANGE ",meters," fov ",lens.fov," split 3 ",sun.directional_shadow_split_3*sun.directional_shadow_max_distance)
		var key:="view"+str(int(meters))
		sun.shadow_enabled=false
		await snap(key,"disabled")
		sun.shadow_enabled=true
		await snap(key,"enabled")
	Engine.time_scale=1.
	if motion:
		lens.position=eye
		lens.look_at(aim)
		lens.fov=43.
		var probe:=preload("micro_probe.gd").new()
		var effects:Array[CompositorEffect]=world.sky.compositor.compositor_effects
		effects.append(probe)
		world.sky.compositor.compositor_effects=effects
		var clips:=ProjectSettings.globalize_path(ARCH+"wind/")
		DirAccess.make_dir_recursive_absolute(clips)
		for i in 28:await RenderingServer.frame_post_draw
		for i in 120:
			await RenderingServer.frame_post_draw
			var frame:=root.get_texture().get_image().get_region(Rect2i(924,96,960,672))
			if frame.save_jpg(clips+"%03d.jpg"%i,.962)!=OK:push_error("Cannot save wind")
		if probe.displaced==0:push_error("Missing leaf velocity")
	print("LAYER STUDY COMPLETE")
	focus_tree.queue_free()
	world.queue_free()
	lens.queue_free()
	for i in 6:await process_frame
	quit()
