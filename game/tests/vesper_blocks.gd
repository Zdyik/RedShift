extends "res://tests/vesper_panorama.gd"
## Same addresses before and after a change of use. Do not search by the new facade.
const Audit = preload("res://tests/skyline_audit.gd")
const PARCELS := [
	Vector3i(191,193,1),Vector3i(191,192,0),Vector3i(75,273,0),
	Vector3i(249,74,2),Vector3i(249,74,1),Vector3i(309,252,2),
	Vector3i(307,250,3),Vector3i(84,96,0),Vector3i(83,96,1),
]
var lens_block: Camera3D

func _district(index:int) -> void:
	if city.origin!=Plan.STOPS[index]:
		city.arrive(Plan.STOPS[index])
		await _settle()
	city._aerial(true)
	lens_block=city.overlook

func _view(key:String,pos:Vector3,aim:Vector3,fov:float,motion:=false) -> void:
	lens_block.fov=fov
	lens_block.look_at_from_position(pos,aim)
	if motion:
		await Audit.take(root,lens_block,"blocks",key,true)
		var folder:=ProjectSettings.globalize_path("res://../qa/evidence/skyline/blocks_"+slot+"/")
		if DirAccess.copy_absolute(folder+key+".png",output+key+".png")!=OK:
			push_error("Missing "+key)
	else:
		await _record(key,lens_block)

func _showcase() -> void:
	# In addition to the fixed parcels, sample actual surviving curtain
	# walls and amenity floors at their new, much rarer addresses.
	for shot in VIEWS:
		var lot:=_locate(shot[0],shot[2])
		if lot.is_empty():
			push_error("No address for "+shot[1])
			quit(1)
			return
		if city.origin!=lot[0]:
			city.arrive(lot[0])
			await _settle()
		city._aerial(true)
		lens_block=city.overlook
		if shot[0] in [1,4]:
			await _inspect(shot,lot)
			continue
		var cell:Vector2i=lot[1]
		var corner:int=lot[2]
		var normal:=Vector3.RIGHT if corner&1 else Vector3.LEFT
		var aim:=Plan.offset(cell-city.origin)+Access.centre(corner)+normal*(Architecture.PODIUM*.5)
		aim.y=19. if shot[0]<5 else 21.
		if shot[0]==5:
			var age:float=Architecture.EXPOSURE[Plan.district(cell)]+.42*float(hash(Vector3i(cell.x,cell.y,231+corner)) & 255)/255.
			aim.y=13.+8.*posmod(-floori(roundf(age*511.)/511.*123.),2)
		await _view(shot[1],aim+normal*18.+normal.cross(Vector3.UP)*7.+Vector3.UP*1.6,aim,50.)

func _frame_views() -> void:
	for shot in [[5,"arch",2.8,-5.8,.3],[2,"jamb",2.55,-5.2,.4],[4,"ledge",3.9,4.8,1.9],[3,"soffit",3.3,2.65,-3.3]]:
		await _district([0,1,1,3,3,3][shot[0]])
		var wall:=_wall(shot[0])
		if wall.is_empty():
			push_error("Missing frame view "+shot[1])
			quit(1)
			return
		var normal:Vector3=wall[1]
		var aim:Vector3=wall[0]
		var eye:Vector3=aim+normal*shot[2]+normal.cross(Vector3.UP)*shot[3]+Vector3.UP*shot[4]
		await _view(shot[1],eye,aim,62.)
		if "bc" in OS.get_cmdline_user_args() and shot[1]=="jamb":
			for offset:float in [-2.,0.,2.]:
				await _view("jamb_shift"+str(int(offset)),aim+normal*3.8+normal.cross(Vector3.UP)*offset+Vector3.UP*.4,aim,62.)
		if "motion" in OS.get_cmdline_user_args() and shot[0] in [5,2]:
			var axis:=normal.cross(Vector3.UP)
			for frame in range(-24,90):
				var t:=.5-.5*cos(PI*maxi(0,frame)/89.)
				var centre:=aim+axis*lerpf(-2.,2.,t)
				var delta:=normal*lerpf(3.1,4.5,t)+axis*lerpf(-5.9,3.4,t)+Vector3.UP*lerpf(.94,-.44,t)
				lens_block.look_at_from_position(centre+delta,centre)
				await RenderingServer.frame_post_draw
				if frame<0:continue
				if root.get_texture().get_image().save_png(output+"%s_%03d.png"%[shot[1],frame])!=OK:
					push_error("Window movement capture failed")
					quit(1)
					return
	var lot:=_locate(1,0)
	if lot.is_empty():
		quit(1)
		return
	if city.origin!=lot[0]:
		city.arrive(lot[0])
		await _settle()
	await _inspect([1,"mullion",0,4.2,-7.5,.9,59.],lot)

func _run() -> void:
	seed(83041)
	Engine.max_fps=0
	var args:=OS.get_cmdline_user_args()
	slot="before" if "tag=before" in args else "after"
	if "features" in args:slot="features"
	if "frames" in args:slot="frames_"+slot
	output=ProjectSettings.globalize_path("res://../qa/evidence/vesper_blocks/"+slot+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	if "frames" in args:
		await _frame_views()
	elif "features" in args:
		await _showcase()
	else:
		await _parcels()
	RenderingServer.viewport_set_measure_render_time(vp,false)
	city.queue_free()
	for i in 12: await process_frame
	print("VESPER BLOCKS OK")
	quit()

func _parcels() -> void:
	await _district(0)
	await _view("street",Vector3(4.,1.76,43.),Vector3(16.,70.,-36.),63.)
	await _view("district",Vector3(0.,218.,0.),Vector3(224.,35.,-319.),63.,true)
	await _view("avenue",Vector3(0.,162.,0.),Vector3(86.,83.,-647.),44.,true)
	await _view("coast",Vector3(0.,385.,0.),Vector3(410.,127.,-519.),63.)
	for kind in WALLS.size():
		var wall:=_wall(kind)
		if wall.is_empty():
			await _district(kind)
			wall=_wall(kind)
		if wall.is_empty():
			push_error("Missing "+WALLS[kind][0])
			quit(1)
			return
		var aim:Vector3=wall[0]
		var normal:Vector3=wall[1]
		var shot:Array=WALLS[kind]
		await _view(shot[0],aim+normal*shot[1]+normal.cross(Vector3.UP)*shot[2]+Vector3.UP*1.3,aim,shot[4])
	for i in Plan.STOPS.size():
		await _district(i)
		var h:float=[175.,107.,220.,145.,126.,96.][i]
		await _view("cluster"+str(i),Vector3(0.,h,0.),Vector3(100.,h*.80,-330.),67.)
		if i==2:
			await _view("zenith",Vector3(0.,244.,0.),Vector3(308.,101.,-714.),49.,true)
			await _view("glazing",Vector3(0.,108.,0.),Vector3(-455.,109.,-134.),59.)
		for j in VIEWS.size():
			if VIEWS[j][2]!=i:continue
			var lot:Vector3i=PARCELS[j]
			var cell:=Vector2i(lot.x-Plan.LIMIT,lot.y-Plan.LIMIT)
			var plot=city.street.towers._design(cell,Plan.district(cell),lot.z)
			await _inspect(VIEWS[j],[city.origin,cell,lot.z,plot])
