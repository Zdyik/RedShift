extends "res://tests/jing_pressure.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/jing_impact.gd
## Real capsule landings. Freeze only the test clock between render samples.
const LIVE := "res://../qa/evidence/live/jing/"
const PROBES := [
	["pool",0,Vector3(.32,.69,832.82),Vector3(.96,.01,833.38),43.,0],
	["clay",0,Vector3(.35,.64,820.62),Vector3(.83,.01,821.03),41.,0],
	["grass",0,Vector3(-.25,1.11,-.28),Vector3(12.,.065,842.),45.,0]
]

func _frame_grass(row: Array) -> void:
	# Frame a real tall blade under the right heel. Use the shared tuft
	# mesh's root UVs and the same 512 m tile hash as groundcover.gdshader.
	var target: Vector3 = row[3]
	var cell := Vector2(target.x,target.z)
	var q := cell.posmod(512.)
	var seed := Vector2(q.dot(Vector2(.3397,.7121)),q.dot(Vector2(.5831,.3767)))
	var arrays: Array = world.ground.groundcover.tuft.surface_get_arrays(0)
	var roots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var blades: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var best := Vector2.INF
	for i in roots.size():
		if blades[i].y<.32: continue
		var shoot_at := (roots[i]+seed).posmod(1.)*2.
		if shoot_at.distance_squared_to(Vector2.ONE)<best.distance_squared_to(Vector2.ONE):
			best = shoot_at
	_check(best.is_finite(),"no tall grass roots")
	if not best.is_finite(): return
	var stance := cell+best-Vector2(.113,-.027)
	var shift: float = world.ground.height(stance)-world.atlas.site_y(world.atlas.sites[Atlas.CITIES[0]])
	row[3] = Vector3(stance.x,target.y+shift,stance.y)
	row[2] = row[2]+Vector3(stance.x,shift,stance.y)
	print("GRASS root ",cell+best," stance ",stance)

func _capture(id: String) -> Image:
	var times := PackedFloat64Array()
	for i in 20:
		await RenderingServer.frame_post_draw
		if i>=5:
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	times.sort()
	var frame := root.get_texture().get_image()
	var result := frame.save_jpg(ProjectSettings.globalize_path(LIVE+id+".jpg"),.98)
	_check(result==OK,"saving "+id)
	print(id," gpu_ms ",snappedf(times[7],.01))
	print("PHOTO ",id," ",error_string(result)," draws ",
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" tris ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	return frame

func _drop(p: Vector2) -> void:
	var body: CharacterBody3D = world.walker
	var rel: Vector2 = p-world.offset
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.set_physics_process(false)
	body.set_process(false)
	body.position = Vector3(rel.x,world.ground.height(p)+.79,rel.y)
	body.floor_snap_length = 0.
	await physics_frame
	for i in 20:
		await physics_frame
		body.velocity = Vector3.DOWN*(6.5+i*.3)
		body.move_and_slide()
		world._physics_process(1./60.)
		if body.is_on_floor(): break
		_check(field.count==0,"mid-air pressure")
	_check(body.is_on_floor() and field.count==2,"stationary landing requires two contacts")
	_check(field.times[0].z>.7 and field.times[0].w<0.,"missed impulse before floor snap")
	for i in 11:
		await physics_frame
		world._physics_process(1./60.)
	_check(field.count==2 and field.times[0].w<0.,"idle feet stamped repeatedly or released")
	body.process_mode = Node.PROCESS_MODE_DISABLED

func _speed_checks() -> void:
	var p := center+Vector2(.81,820.)
	var ground = world.ground
	var previous := Vector2.ZERO
	for speed in [1.5,4.,7.8]:
		field.clear()
		for i in range(1+ceili(52./speed)):
			var pos := p+Vector2(0.,speed*i/60.)
			field.advance(1./60.,ground,pos,ground.height(pos),true)
		_check(field.count==1,"stride calibration")
		var record: Vector4 = field.times[0]
		_check(record.y>previous.x and record.z>previous.y,"speed did not change compression")
		previous = Vector2(record.y,record.z)
	field.clear()
	field.advance(.02,ground,p,ground.height(p)+.1,false,-8.)
	var teleported := p+Vector2(0.,11.)
	field.advance(.02,ground,teleported,ground.height(teleported),true)
	_check(field.count==0,"teleport retained landing impulse")
	field.advance(.02,ground,p,ground.height(p)+.6,false,-8.)
	field.advance(.02,ground,p,ground.height(p)+.43,true)
	_check(field.count==0,"raised deck hit the soil")
	field.clear()
	var h: float = ground.height(p)
	field.advance(.02,ground,p,h+.09,false,-5.)
	field.advance(.02,ground,p,h,true)
	field.advance(field.LIFE+1.,ground,p,h,true)
	_check(field.count==2 and field.times[0].w<0.,"stationary stance expired")
	var away := p+Vector2(.0,.36)
	field.advance(.08,ground,away,ground.height(away),true)
	_check(field.times[0].w>field.LIFE,"stride did not release the planted feet")
	field.advance(field.LIFE+.1,ground,away,ground.height(away),true)
	_check(field.count==0,"marks remained after lift and recovery")

func _wave_check(active: Image) -> void:
	# Disable only the wave normals, keeping poses and camera fixed. This
	# isolates reflection changes from the boot outline and compressed clay.
	var mat: ShaderMaterial = world.ground.surface
	var value: Vector2i = mat.get_shader_parameter("print_waves")
	mat.set_shader_parameter("print_waves",Vector2i.ZERO)
	for i in 12: await RenderingServer.frame_post_draw
	var flat := root.get_texture().get_image()
	mat.set_shader_parameter("print_waves",value)
	var hits := 0
	for y in range(0,flat.get_height(),4):
		for x in range(0,flat.get_width(),4):
			var delta := active.get_pixel(x,y)-flat.get_pixel(x,y)
			if absf(delta.r)+absf(delta.g)+absf(delta.b)>.094: hits += 1
	print("PUDDLE reflection sample changes ",hits)
	_check(hits>100,"unresponsive water")

func run() -> void:
	_setup_soil()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LIVE))
	for entry in PROBES:
		var row: Array = entry.duplicate()
		field.clear()
		var id: String = row[0]
		if id=="grass": _frame_grass(row)
		await shoot("live",row)
		var view := camera.global_transform
		var focus: Vector3 = row[3]
		var p := center+Vector2(focus.x,focus.z)
		var before := await _capture(id+"_idle")
		await _drop(p)
		var impact := await _capture(id+"_impact")
		if id=="pool": await _wave_check(impact)
		var amount := _response(before,impact)
		_check(amount>1.,"no impact in "+id)
		field.lift()
		field.advance(.18,world.ground,p,world.ground.height(p),false)
		var release := await _capture(id+"_lift")
		_check(field.times[0].w>0. and field.times[1].w>0.,"no release")
		field.advance(1.42,world.ground,p,world.ground.height(p),false)
		var settle := await _capture(id+"_settle")
		var waves: Vector2i = world.ground.surface.get_shader_parameter("print_waves")
		_check(waves.y==0 and field.count==2,"wave lifetime or persistent marks")
		_check(camera.global_transform.is_equal_approx(view),"camera changed")
		print("IMPACT ",id," contact ",snappedf(amount,.01)," release ",
			snappedf(_response(impact,release),.01)," settled ",snappedf(_response(impact,settle),.01))
	_speed_checks()
	_checks()
	world.queue_free()
	await process_frame
	await process_frame
	print("Impact checks ",faults," failures")
	quit(1 if faults else 0)
