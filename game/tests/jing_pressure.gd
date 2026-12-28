extends "res://tests/jinglan_photo.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/jing_pressure.gd
## Add -- tag=live to preserve the historical response/ captures.
## The camera stays put while the real collision body crosses each surface.
const OUT := "res://../qa/evidence/response/jing_"
const PATHS := [
	["mud",0,Vector3(.42,.98,820.16),Vector3(.83,.03,821.03),52.,0],
	["edge",0,Vector3(1.96,.95,853.45),Vector3(2.54,.02,854.16),50.,0],
	["crossing",0,Vector3(-1.29,1.85,831.18),Vector3(.06,.02,832.04),55.,0]
]
var center: Vector2
var field

func _check(ok: bool, message: String) -> void:
	if ok: return
	faults += 1
	printerr("FAIL ",message)

func _shot(tag: String, row: Array) -> Image:
	await shoot(tag,row)
	var image := root.get_texture().get_image()
	var live := "tag=live" in OS.get_cmdline_user_args()
	var folder := ProjectSettings.globalize_path("res://../qa/evidence/live/pressure/" if live else OUT+tag+"/")
	var file: String = row[0]+("_"+tag if live else "")+".jpg"
	DirAccess.make_dir_recursive_absolute(folder)
	var result := image.save_jpg(folder+file,.97)
	_check(result==OK,"Writing "+tag+"/"+row[0])
	print("PHOTO ",row[0]," ",tag," ",error_string(result)," draws ",
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" tris ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	return image

func _walk(start: Vector2, direction: Vector2) -> void:
	var walker: CharacterBody3D = world.walker
	var ground = world.ground
	field.lift()
	walker.process_mode = Node.PROCESS_MODE_INHERIT
	walker.set_physics_process(false)
	walker.set_process(false)
	var local: Vector2 = start-world.offset
	walker.position = Vector3(local.x,ground.height(start)+.011,local.y)
	await physics_frame
	var last_count: int = field.count
	for i in 79:
		await physics_frame
		walker.velocity = Vector3(direction.x*3.6,-1.,direction.y*3.6)
		walker.move_and_slide()
		world._physics_process(1./60.)
	_check(field.count>=last_count+4,"walking left too few prints at "+str(start))
	_check(world.at().distance_to(start)>4.,"walk stalled")
	walker.process_mode = Node.PROCESS_MODE_DISABLED

func _response(before: Image, after: Image) -> float:
	# Check actual screen colours over the projected soles, independently
	# of the frame counters. Moving vegetation elsewhere cannot pass this.
	var total := 0.
	var pixels := 0
	for i in field.count:
		var step_at: Vector4 = field.poses[i]
		var p := Vector2(step_at.x,step_at.y)
		var relative: Vector2 = p-world.offset
		var position := Vector3(relative.x,world.ground.height(p),relative.y)
		if not camera.is_position_in_frustum(position): continue
		var pixel := Vector2i(camera.unproject_position(position))
		for x in range(pixel.x-8,pixel.x+9,2):
			for y in range(pixel.y-8,pixel.y+9,2):
				if x<0 or y<0 or x>=before.get_width() or y>=before.get_height(): continue
				var delta := before.get_pixel(x,y)-after.get_pixel(x,y)
				total += absf(delta.r)+absf(delta.g)+absf(delta.b)
				pixels += 1
	return total*255./maxi(1,pixels*3)

func _checks() -> void:
	var ground = world.ground
	var hard := center+Vector2(0.,409.)
	var mud := center+Vector2(.81,820.)
	var h: float = ground.height(mud)
	var z := Vector2(0.,1.)
	field.clear()
	_check(not field.step_on(ground,hard,ground.height(hard),z,1.),"paved avenue accepted pressure")
	_check(not field.step_on(ground,mud,h+.34,z,1.),"elevated deck accepted pressure")
	field.advance(.1,ground,mud,h,true)
	field.advance(.1,ground,mud+z,h,false)
	field.advance(.1,ground,mud+z*2.,h,true)
	field.advance(.1,ground,mud+z*22.,h,true)
	_check(field.count==0,"airborne step or teleport left a streak")
	for i in field.LIMIT+3:
		_check(field.step_on(ground,mud,h,z,1.),"soft soil rejected footfall")
	_check(field.count==field.LIMIT and field.next==3,"unbounded footprint pool")
	var cell := Vector2i(((mud-field.corner)/field.CELL).floor())
	var ids: Color = field._lookup.get_pixelv(cell)
	_check(roundi(ids.r*255.)==3 and roundi(ids.a*255.)==field.LIMIT,"overlap lost earlier pressure")
	var prior: Vector2 = world.offset
	ground.rebase(prior+Vector2(512.,-512.))
	var pos: Vector4 = field.poses[2]
	_check(Vector2(pos.x,pos.y).is_equal_approx(mud),"rebase moved a footprint")
	var mat: ShaderMaterial = ground.groundcover.tuft.surface_get_material(0)
	_check(mat.get_shader_parameter("print_origin")==ground.offset,"grass rebase mismatch")
	ground.rebase(prior)
	field.advance(0.,ground,mud,h,false)
	_check(field.now==0.,"pause advanced recovery")
	field.advance(field.LIFE*.5,ground,mud,h,false)
	_check(field.count>0,"footprints erased early")
	field.advance(field.LIFE*.51,ground,mud,h,false)
	_check(field.count==0 and field._lookup.get_pixelv(cell).r==0.,"marks survived recovery")

func _setup_soil() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .08
	timing = true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless = true
	world.photo = true
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	world.set_process(false)
	camera.current = true
	center = world.atlas.sites[Atlas.CITIES[0]].pos
	field = world.ground.pressure

func run() -> void:
	_setup_soil()
	for row in PATHS:
		field.clear()
		var before := await _shot("before",row)
		var view := camera.global_transform
		var target: Vector3 = row[3]
		var path := center+Vector2(target.x,target.z)
		var dir := Vector2(.12,1.).normalized()
		if row[0]=="edge": dir = Vector2(.22,.98).normalized()
		if row[0]=="crossing": dir = Vector2(.51,.86).normalized()
		await _walk(path-dir*2.42,dir)
		if field.count>=2:
			_check(field.times[0].y*field.times[1].y<0.,"feet did not alternate")
		if row[0]=="crossing":
			await _walk(path-dir*2.42,dir)
			await _walk(path-Vector2(2.42,0.),Vector2.RIGHT)
		var after := await _shot("after",row)
		_check(view.is_equal_approx(camera.global_transform),"camera drift")
		var change := _response(before,after)
		_check(change>2.,"no visible deformation at "+row[0])
		# Advance only the soil clock. The contact should visibly relax
		# on the GPU, even before any records reach their expiry date.
		field.lift()
		field.advance(field.LIFE*.78,world.ground,path,world.ground.height(path),false)
		for i in 16: await RenderingServer.frame_post_draw
		var faded := _response(before,root.get_texture().get_image())
		print("SOIL ",row[0]," marks ",field.count," mean channel change ",snappedf(change,.01),
			" relaxing to ",snappedf(faded,.01))
		_check(field.count>0 and faded<change*.85,"no visible recovery at "+row[0])
	_checks()
	world.queue_free()
	await process_frame
	await process_frame
	print("Soil checks ",faults," failures")
	quit(1 if faults else 0)
