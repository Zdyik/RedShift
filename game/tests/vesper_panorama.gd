extends "res://tests/vesper_facades.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_panorama.gd -- review
const Architecture = preload("res://scripts/vesper/architecture.gd")
# Family, name, preferred district, wall distance, lateral move, eye lift, FOV.
const VIEWS := [
	[1,"ocean",0,17.,-12.,2.5,52.],
	[5,"atrium",0,14.,10.,-1.8,54.],
	[6,"reactor",1,13.,-11.,2.4,53.],
	[4,"polar",2,19.,8.,-1.2,52.],
	[9,"datavault",2,12.,-13.,1.8,51.],
	[2,"orchid",3,16.,12.,-2.3,53.],
	[7,"arcade",3,13.,-10.,1.9,56.],
	[3,"glasshouse",4,18.,11.,1.5,53.],
	[8,"capsule",4,12.,-9.,-1.1,50.],
]

# Locate an actual private tower, without substituting a material or a mesh.
# Prefer plots already loaded at street LOD in the intended district.
func _locate(family: int,preferred: int) -> Array:
	for offset in Plan.STOPS.size():
		var start: Vector2i = Plan.STOPS[(preferred+offset)%Plan.STOPS.size()]
		for radius in 9:
			for x in range(-radius,radius+1):
				for z in range(-radius,radius+1):
					if maxi(absi(x),absi(z))!=radius: continue
					var cell := start+Vector2i(x,z)
					if Plan.square(cell): continue
					var district := Plan.district(cell)
					for corner in 4:
						if Access.is_open(cell,corner) or (cell==Vector2i.ZERO and corner==1): continue
						var plot: Architecture.Plot = city.street.towers._design(cell,district,corner)
						if plot.shape!=0: continue
						if plot.stories>=10 and posmod(hash(Vector3i(cell.y,436+corner,cell.x)),17)<8: continue
						if Architecture.facade_for(cell,corner,district,plot.kind)!=family: continue
						return [start if radius<=2 else cell,cell,corner,plot]
	return []

func _inspect(shot: Array,lot: Array) -> void:
	var cell: Vector2i = lot[1]
	var corner: int = lot[2]
	var plot: Architecture.Plot = lot[3]
	var aim := Plan.offset(cell-city.origin)+Access.centre(corner)
	# Look at the outer wing of paired hotels. The offices have a wider
	# unobstructed run on the Z face, between the two porcelain fins.
	var normal := Vector3.RIGHT if corner&1 else Vector3.LEFT
	var half_width := plot.width*.5
	var height := 14.
	if plot.kind==2:
		normal = Vector3.BACK if corner&2 else Vector3.FORWARD
		half_width = plot.depth*.5
		height = 19.
	elif plot.kind==4:
		# First terrace slab. Follow its lateral offset and stay clear of
		# the winter garden on the opposite face.
		var style := floori(plot.width*23.)%3
		var facing := signf(plot.side.x+plot.side.z)
		half_width -= 1. if style==0 else 3.5
		if style==1: aim.x += facing*3.7
		if style==2:
			aim += Vector3(2.9,0.,4.1)*facing
			normal = Vector3.RIGHT*facing
		var steps := mini(6,2+floori(plot.stories*.11))
		height = minf(14.,2.*floorf(float(plot.stories)/steps))
	elif plot.kind==5:
		height = minf(14.,2.*floorf(plot.stories*.5))
	# Centre the room rather than the office directly above it.
	if shot[0]==5:
		var weather:float=Architecture.EXPOSURE[Plan.district(cell)]+.42*float(hash(Vector3i(cell.x,cell.y,231+corner)) & 255)/255.
		height=4.+8.*posmod(-floori(weather*123.),4)
	var tangent := normal.cross(Vector3.UP)
	aim += normal*half_width+Vector3.UP*(plot.deck+height)
	if plot.kind!=2: aim -= tangent*signf(shot[4])*5.5
	var eye: Vector3 = aim+normal*shot[3]+tangent*shot[4]+Vector3.UP*shot[5]
	city._aerial(true)
	var lens: Camera3D = city.overlook
	lens.fov = shot[6]
	lens.look_at_from_position(eye,aim)
	print("PRIVATE ",shot[1]," ",Access.address(cell,corner)," kind=",plot.kind," aim=",aim)
	await _record(shot[1],lens)

func _run() -> void:
	seed(83041)
	Engine.max_fps = 0
	output = ProjectSettings.globalize_path("res://../qa/evidence/vesper_facades/after/")
	DirAccess.make_dir_recursive_absolute(output)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city = load("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	p = city.player
	await _settle()
	_key(KEY_H)
	for shot in VIEWS:
		var lot := _locate(shot[0],shot[2])
		if lot.is_empty():
			push_error("Missing private tower for "+shot[1])
			quit(1)
			return
		if city.origin!=lot[0]:
			city.arrive(lot[0])
			await _settle()
		await _inspect(shot,lot)
	RenderingServer.viewport_set_measure_render_time(vp,false)
	city.queue_free()
	for i in 12: await process_frame
	print("VESPER PANORAMA OK")
	quit()
