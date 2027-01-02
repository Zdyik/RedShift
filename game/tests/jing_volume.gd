extends "res://tests/jing_breakup.gd"
## --resolution 1600x900 --disable-vsync --fixed-fps 60 -s res://tests/jing_volume.gd
## -- before | after  rock wake  [bench | scout]
const VOLUME_VIEWS := [
	["rock", Vector3(-130.3,SKY_DECK+2.8,333.9), Vector3(-1.31,1.14,-5.97), 43.],
	["wake", Vector3(85,-4,656), Vector3.ZERO, 44.]]

func _closed(bands:int,sides:int,bead:bool) -> bool:
	var points:=PackedVector3Array()
	var labels:=PackedVector2Array()
	var indices:=PackedInt32Array()
	const Jets=preload("res://worlds/jing/breaking_water.gd")
	Jets.append_volume(points,labels,indices,Vector2(5,8),bands,sides,bead)
	if points.size()!=2+(bands-1)*sides or points.size()!=labels.size():return false
	var edges:={}
	for face in range(0,indices.size(),3):
		var a:=points[indices[face]]
		var b:=points[indices[face+1]]
		var c:=points[indices[face+2]]
		var normal:=(b-a).cross(c-a)
		if normal.length_squared()<1.e-9:return false
		# Godot uses clockwise front faces. The jet chart swaps the
		# tangent and binormal when transforming from XZ to world space.
		if bead and normal.dot(a+b+c)>=0.:return false
		if not bead and normal.dot(a+b+c-Vector3.UP*1.5)<=0.:return false
		for i in 3:
			var e:=Vector2i(indices[face+i],indices[face+(i+1)%3])
			if edges.has(e):return false
			edges[e]=true
	for e:Vector2i in edges:
		if not edges.has(Vector2i(e.y,e.x)):return false
	return points.size()*2-edges.size()+indices.size()/3*2==4

func _view(shot: String, location: Transform3D, eye: Vector3, t: float) -> void:
	if shot=="wake":
		_follow()
		var dir: Vector3=world.mounts.boat.basis.z
		dir=Vector3(dir.x,0.,dir.z).normalized()
		camera.position=world.walker.position-dir*(5.99+1.42*t)+Vector3.UP.cross(dir)*(3.29-1.39*t)+Vector3.UP*(.64+.21*t)
		camera.look_at(world.walker.position-dir*(3.9+1.31*t)+Vector3.UP*.13)
	else:
		var shift:=Vector3(.35,-.18,.21)*t
		camera.position=location*(eye+shift)
		camera.look_at(location*(Vector3(-.064,.355,-5.63)+shift*.21))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "verify" in args:
		camera.free()
		for shape in [[12,8,false],[9,8,false],[3,6,true]]:
			if not _closed(shape[0],shape[1],shape[2]):
				printerr("FAIL open volume ",shape)
				quit(1)
				return
			print("PASS closed volume ",shape)
		quit()
		return
	if args.is_empty() or args[0] not in ["before","after"]:
		quit(2)
		return
	var revision:=args[0]
	if "check" in args or "scout" in args: revision += "_check"
	var folder := ProjectSettings.globalize_path("res://../qa/liquids13/jing/"+revision+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far=5100.
	camera.near=.036
	for row in VOLUME_VIEWS:
		if row[0] not in args: continue
		await _shoot(row,folder,args)
		if is_instance_valid(world):world.queue_free()
		for i in 6:await process_frame
	quit(faults)
