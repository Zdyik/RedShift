extends SceneTree
## Deterministic geometry checks; no GPU readback required.
const Horizon=preload("res://scripts/city_horizon.gd")
const Grid=preload("res://scripts/relay_detail_grid.gd")
const Architecture=preload("res://scripts/vesper/architecture.gd")
const Street=preload("res://scripts/vesper/streetscape.gd")
const Rail=preload("res://scripts/vesper/skyrail.gd")
const Plan=Rail.Plan
var failures:=0
var checks:=0

func require(ok:bool,why:String):
	checks+=1
	if not ok:
		if failures<8:printerr("FAIL ",why)
		failures+=1

func _initialize():
	call_deferred("run")

func projection():
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.far=3000.
	cam.fov=63.
	var wide:=Horizon.focal(cam)
	var host:=Node3D.new()
	root.add_child(host)
	var stock:=[Transform3D(Basis.IDENTITY,Vector3(0,0,-680))]
	Grid.many(host,"Test",BoxMesh.new(),StandardMaterial3D.new(),stock,[],240.,false,0.,120.,.47)
	var grid:Grid=host.get_node("TestProjection")
	grid._process(0.)
	var near_range:=grid._reach
	cam.fov=12.
	var narrow:=Horizon.focal(cam)
	grid._process(0.)
	print("Focal ",wide," -> ",narrow," facade range ",near_range," -> ",grid._reach)
	require(is_equal_approx(narrow/wide,tan(deg_to_rad(31.5))/tan(deg_to_rad(6.))),"stationary focus")
	require(grid._reach>near_range and grid.get_child_count()==1,"telephoto page missing")
	cam.set_meta(&"lift_arrival",Vector3.ZERO)
	Grid._frame=Engine.get_process_frames()
	Grid._remaining=0
	cam.fov=24.
	grid._process(0.)
	Grid._remaining=1500
	grid._process(0.)
	for piece:GeometryInstance3D in grid.get_child(0).get_children():
		require(is_equal_approx(piece.visibility_range_end,grid._reach),"deferred zoom refresh")
	cam.remove_meta(&"lift_arrival")
	cam.fov=63.
	grid._process(0.)
	require(grid._reach==near_range,"range not restored")
	host.free()
	cam.free()

func towers():
	var street:=Street.new()
	var tower:=street.towers
	var initial:=0
	var narrow:=0
	var permanent:=0
	var lamps:=0
	var full:=0
	var roofs:=0
	for stop:Vector2i in Plan.STOPS:
		for off in [Vector2i(0,-2),Vector2i(5,3),Vector2i(-6,2),Vector2i(1,-7),Vector2i(7,5),Vector2i(-5,-5)]:
			var cell:Vector2i=stop+off
			if Plan.square(cell) or Plan.exchange(cell):continue
			var b:=street._base(cell,Plan.district(cell),2)
			var previous:=street._base(cell,Plan.district(cell),1)
			var stock:PackedFloat32Array=b.buffers[tower._surface]
			require(stock==previous.buffers[tower._surface],"different solid envelopes across rings")
			require(b.buffers.get(street.poster)==previous.buffers.get(street.poster),"different signs across rings")
			require(b.root.get_child_count()==previous.root.get_child_count(),"missing landmark crown")
			previous.root.free()
			var pinned:=0
			for i in range(0,stock.size(),16):
				var kind:=roundi(stock[i+15]*32.)
				if kind!=Architecture.SHELL:pinned+=1
				if kind==Architecture.BEACON:lamps+=1
			var node:=b.finish(false)
			for mesh in node.get_children():
				if mesh is MeshInstance3D:roofs+=1
			var page:Horizon=node.get_meta(&"horizon")
			require(page.ends[-1]==stock.size()>>4,"component loss")
			require(page.ends[0]>=pinned,"beacons or room shells culled")
			full+=page.ends[-1]
			permanent+=page.ends[0]
			var prev:=0
			for p in [.12,.45,.75,1.,1.3,1.8,2.4,3.6,5.,9.,18.]:
				page.project(p)
				var amount:=page.ends[page.active]
				require(amount>=prev,"visibility inversion")
				if p==.75:initial+=amount
				if p==5.:narrow+=amount
				prev=amount
			require(prev==page.ends[-1],"failed to restore all fittings")
			node.free()
	print("Vesper solids at .75 and 5 px/m ",initial," -> ",narrow," of ",full,", anchors ",permanent,", beacons ",lamps,", crowns ",roofs)
	require(lamps>0 and roofs>=6 and permanent>0 and narrow>initial,"ineffective projection")

func group(_label:String,geometry:Mesh,_material:Material,count:int)->MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=geometry
	mm.instance_count=count
	return mm

func timetable():
	var line:=Rail.new()
	var coach:=BoxMesh.new()
	line.prepare(group,coach,coach,ShaderMaterial.new(),coach,coach)
	var peak:=0
	for z in range(-Plan.LIMIT,Plan.LIMIT):
		var rows:=0
		for i in range(z-7,z+8):
			if Plan.express_z(i):rows+=1
		require(rows<=4,"express row budget")
		var cell:=Vector2i(z-1,z)
		var origin:=Plan.offset(cell)
		line.update(origin+Vector3(44.,4.,118.),origin,417.+float(z))
		var n:=line.cars.visible_instance_count+line.close_cars.visible_instance_count
		var tips:=line.caps.visible_instance_count+line.close_caps.visible_instance_count
		peak=maxi(n,peak)
		require(n>=0 and n<=line.cars.instance_count and tips<=line.caps.instance_count,"traffic overflow")
		if absi(z)<Plan.LIMIT-9:
			require(n%Rail.COUNT==0 and tips*Rail.COUNT==2*n,"partial train")
	print("Meridian maximum sampled coaches ",peak," / ",line.cars.instance_count)
	require(peak>0,"no trains")

func run():
	projection()
	towers()
	timetable()
	print("CITY HORIZON ",checks," checks ",failures," failures")
	quit(int(failures>0))
