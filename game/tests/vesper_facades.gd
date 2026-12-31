extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_facades.gd -- review tag=after
const Access = preload("res://scripts/vesper/access.gd")
# Index by Plot.kind. Distances are measured from the outer wall in metres.
#              name         stand-off  lateral  height above deck  vertical FOV
const WALLS := [
	["exchange",  22.,   8., 14., 52.],
	["refinery",  10., -10., 14., 54.],
	["office",    21.,  -5., 22., 49.],
	["hotel",     18.,  13., 14., 55.],
	["housing",   23.,   8., 14., 53.],
	["terraces",   8.,  -9.,  6., 51.],
]

func _record(id: String,lens: Camera3D) -> void:
	lens.reset_physics_interpolation()
	var timing: Array[float] = []
	for i in 46:
		await RenderingServer.frame_post_draw
		if i>=22: timing.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	timing.sort()
	if root.get_camera_3d()!=lens or root.get_texture().get_image().save_png(output+id+".png")!=OK:
		push_error("Cannot capture "+id)
		quit(1)
		return
	print("WALL ",id," ",snappedf(timing[12],.01)," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," ",lens.global_position)
	await process_frame

# Search by stable plot addresses, independent of the material or batching.
# Exclude open buildings and curved, linked or twisting replacement shapes.
func _wall(kind: int) -> Array:
	for radius in 3:
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius: continue
				var cell: Vector2i = city.origin+Vector2i(x,z)
				if Plan.square(cell): continue
				for corner in 4:
					if Access.is_open(cell,corner): continue
					if cell==Vector2i.ZERO and corner==1: continue
					var plot = city.street.towers._design(cell,Plan.district(cell),corner)
					if plot.kind!=kind or plot.shape!=0: continue
					if plot.stories>=10 and posmod(hash(Vector3i(cell.y,436+corner,cell.x)),17)<8: continue
					var normal := Vector3.RIGHT if corner&1 else Vector3.LEFT
					if kind==4: normal = Vector3.BACK if corner&2 else Vector3.FORWARD
					var half_span: float = .5*(plot.depth if kind==4 else plot.width)
					var target := Plan.offset(cell-city.origin)+Access.centre(corner)+normal*half_span
					target.y = plot.deck+WALLS[kind][3]
					print("PRIVATE ",WALLS[kind][0]," ",Access.address(cell,corner)," ",target)
					return [target,normal]
	return []

func _run() -> void:
	seed(83041)
	Engine.max_fps = 0
	slot = "before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	output = ProjectSettings.globalize_path("res://../qa/evidence/vesper_facades/"+slot+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city = load("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	p = city.player
	await _settle()
	_key(KEY_H)
	_look(Vector3(4.,.01,43.),-11.,40.)
	await _record("street",p.cam)
	_look(Vector3(6.5,.01,52.5),-90.,6.)
	await _record("entrance",p.cam)
	_look(Vector3(10.65,.14,140.),-84.,1.)
	await _record("shop",p.cam)
	for kind in WALLS.size():
		var wall := _wall(kind)
		if wall.is_empty():
			city.arrive(Plan.STOPS[kind])
			await _settle()
			wall = _wall(kind)
		if wall.is_empty():
			push_error("No private wall for "+WALLS[kind][0])
			quit(1)
			return
		city._aerial(true)
		var lens: Camera3D = city.overlook
		var aim: Vector3 = wall[0]
		var normal: Vector3 = wall[1]
		var shot: Array = WALLS[kind]
		lens.fov = shot[4]
		lens.look_at_from_position(aim+normal*shot[1]+normal.cross(Vector3.UP)*shot[2]+Vector3.UP*1.3,aim)
		await _record(shot[0],lens)
	RenderingServer.viewport_set_measure_render_time(vp,false)
	city.queue_free()
	for i in 12: await process_frame
	print("VESPER FACADES OK")
	quit()
