extends SceneTree
## --headless --script res://tests/vesper_flights.gd
const Route = preload("res://scripts/vesper/airways.gd")
const Traffic = preload("res://scripts/vesper/air_traffic.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Arch = preload("res://scripts/vesper/architecture.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
var errors := 0
var min_gap := INF
var checks := 0

func check(ok: bool, context: String) -> void:
	if ok: return
	if errors<10: printerr(context)
	errors+=1

func _initialize() -> void:
	_run.call_deferred()

func _orbit(cell:Vector2i, district:int) -> void:
	var route:Route=Route.circuit(cell,district)
	var low := 0. if district>=0 else -192.
	# Include the full driven propeller envelope, not just the gondola.
	var body := AABB(Vector3(-11.8,-12.,-44.),Vector3(23.6,23.,88.))
	for i in 720:
		var t:=TAU*i/(720.*absf(route.speed))
		var pose:=route.pose(t,cell,Vector3.ZERO)
		var bounds:=pose*body
		check(bounds.position.x>low and bounds.end.x<192. and bounds.position.z>0. and bounds.end.z<192.,"Orbit outside open blocks")
		check(bounds.position.y>184.,"Dirigible below reserved level")
		var ahead:=route.pose(t+.02,cell,Vector3.ZERO)
		check((ahead.origin-pose.origin).normalized().dot(-pose.basis.z)>.97,"Flight heading")
		checks+=1

func _facades() -> void:
	var arch:=Arch.new()
	var palette:={"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}}
	var count:=0
	for stop:Vector2i in Plan.STOPS:
		for j in range(-4,5):
			for i in range(-4,5):
				var cell:=stop+Vector2i(i,j)
				if Plan.square(cell):continue
				var edges: Array[int]=[]
				if Route.lane(Route.NS,cell.x):edges.append(0)
				if Route.lane(Route.NS,cell.x+1):edges.append(1)
				if Route.lane(Route.EW,cell.y):edges.append(2)
				if Route.lane(Route.EW,cell.y+1):edges.append(3)
				if edges.is_empty():continue
				var batch:=Batch.new(palette)
				arch.build(batch,cell,Plan.district(cell),0)
				for edge in edges:
					var row:=0 if edge<2 else 8
					var plane:=174. if edge<2 else 143.
					var margin:=INF
					for rows:PackedFloat32Array in batch.buffers.values():
						for k in range(0,rows.size(),16):
							var h:=.5*(absf(rows[k+4])+absf(rows[k+5])+absf(rows[k+6]))
							if absf(rows[k+7]-plane)>h+14.:continue
							var r:=k+row
							var width:float=.5*(absf(rows[r])+absf(rows[r+1])+absf(rows[r+2]))
							var gap:float=rows[r+3] if not edge%2 else 192.-rows[r+3]
							margin=minf(margin,gap-width)
					for node in batch.root.get_children():
						if not node is MeshInstance3D: continue
						var box:AABB=node.transform*(node.custom_aabb if node.custom_aabb.has_volume() else node.mesh.get_aabb())
						if box.end.y<plane-14. or box.position.y>plane+14.:continue
						var axis:=0 if edge<2 else 2
						# A rotated culling box includes the empty space in front
						# of both ends of an arc. Measure the rendered LED vertices.
						if node.mesh is QuadMesh and node.custom_aabb.has_volume():
							var radius:=float(node.get_instance_shader_parameter(&"radius"))
							if radius>0.:
								for step in 61:
									var angle:float=(step/60.-.5)*node.mesh.size.x/radius
									var p:Vector3=node.transform*(Vector3(sin(angle),0.,cos(angle)-1.)*radius)
									margin=minf(margin,p[axis] if not edge%2 else 192.-p[axis])
								continue
						margin=minf(margin,box.position[axis] if not edge%2 else 192.-box.end[axis])
					min_gap=minf(min_gap,margin)
					check(margin>7.4,"Rotor conflict %s / %d gap %.2f"%[cell,edge,margin])
					count+=1
				batch.root.free()
	print("Building edges ",count," nearest surface to centreline ",min_gap," m")

func _run() -> void:
	var lines:=0
	for axis in 2:
		for i in range(-Plan.LIMIT,Plan.LIMIT+1):
			if not Route.lane(axis,i):continue
			lines+=1
			var route:Route=Route.corridor(axis,i)
			for j in 101:
				var t:=j*1.31
				var eye:=Vector3(575.,127.,180.)
				var a:=route.pose(t,route.address,eye)
				var shift:=Vector2i(6,-7)
				var b:=route.pose(t,route.address+shift,eye-Plan.offset(shift))
				check((b.origin+Plan.offset(shift)).distance_to(a.origin)<.002,"Unexpected rebase motion")
				check(a.basis.determinant()>.999 and a.basis.z.dot(b.basis.z)>.999,"Unstable bank")
				var y:=a.origin.y
				check((y>137. and y<152.) if axis==0 else (y>168. and y<183.),"Lane altitude")
				checks+=1
	for zone in 6:
		_orbit(Plan.STOPS[zone]+Vector2i.UP,zone)
	for cell in [Vector2i(9,9),Vector2i(-15,9),Vector2i(33,17),Vector2i(-55,-31)]:
		check(Plan.exchange(cell) and Plan.square(cell+Vector2i.LEFT),"Missing open approach")
		_orbit(cell,-1)
	for audio: AudioStreamWAV in Traffic.AUDIO:
		check(audio.loop_mode==AudioStreamWAV.LOOP_FORWARD and audio.loop_end>200000,"Bad loop "+str([audio.loop_mode,audio.loop_end]))
	var fleet:=Traffic.new()
	root.add_child(fleet)
	fleet.sound=true
	for i in 4: fleet.warm_next()
	for stop:Vector2i in Plan.STOPS:
		fleet.update_view(Vector3(100.,150.,-112.),stop,.1,false)
		var count:=0
		for f in fleet.flights.values():
			if not f.visible:continue
			if f.route.station>=0:count+=1
			check(f.model.get_child_count()>=2,"Incomplete model")
		check(count>=3,"Missing local traffic")
		await process_frame
	fleet.free()
	_facades()
	print("AIRWAYS ",lines," lanes, ",checks," pose checks, ",errors," errors")
	quit(int(errors!=0))
