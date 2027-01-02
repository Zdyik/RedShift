extends SceneTree
## Geometry and traffic consistency across the three express transfer types.
const Express=preload("res://scripts/vesper/motor_express.gd")
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Cars=preload("res://scripts/vesper/motor_body.gd")
const Link=Express.Link
const Plan=Flow.Plan
var errors:Dictionary={}
var samples:=0
var clearance:=INF
var movement:=0.
var merges:=0

func check(ok:bool,issue:String):
	if ok:return
	if not errors.has(issue):printerr("FAIL ",issue)
	errors[issue]=errors.get(issue,0)+1

func _initialize():
	var totals:=[0,0,0]
	var feeders:=[0,0]
	for z in range(-Plan.LIMIT,Plan.LIMIT):
		for x in range(-Plan.LIMIT,Plan.LIMIT):
			if Plan.exchange(Vector2i(x,z)):totals[Link.variant(Vector2i(x,z))]+=1
			var style:=Plan.feeder(Vector2i(x,z))
			if style>=3:feeders[style-3]+=1
	check(feeders[0]==feeders[1] and feeders[0]>0,"street connections")
	print("Network ",totals," feeders ",feeders)
	for district in 3:
		var at:Vector2i=Plan.STOPS[district]+Vector2i.ONE
		var link:Link=Link.path(Link.variant(at))
		check(Plan.exchange(at) and Plan.square(at),"reservation")
		check(link.points[0]==Vector3(Link.DRIVE,Link.HIGH,192.) and link.points[-1]==Vector3(192.,Link.LOW,Link.DRIVE),"ends")
		var max_grade:=0.
		for j in range(1,link.points.size()):
			var delta:=link.points[j]-link.points[j-1]
			max_grade=maxf(max_grade,absf(delta.y)/Vector2(delta.x,delta.z).length())
			if j>151 and link.turns>0 and j<=(link.points.size()-1-ceili((192.-Link.CORE)/2.)) and j>=152+ceili((192.-Link.CORE)/2.):
				var gap:=link.points[j-152].y-link.points[j].y-1.298
				clearance=minf(clearance,gap)
				check(gap>4.8,"loop headroom")
			check(absf(link.rights[j].length()-1.)<.0001,"tangent")
		check(max_grade<.104,"grade")
		var sim:=Express.new()
		var flow:=Flow.new(Cars)
		flow.center=at
		var last:Dictionary={}
		var min_gap:=INF
		for step in 3000:
			flow.ticks+=1
			sim.update(flow)
			var now:Dictionary={}
			var centres:=PackedVector3Array()
			for road:Express.Road in sim.roads.values():
				# Through lanes and their directional ramps are sampled in vesper_motorways.gd.
				if road.key.z>Express.RAMP:continue
				if (road.cell-at).length_squared()>2:continue
				for car in road.traffic:
					var t:=Express.pose(road,car.s,flow.axles[car.kind])
					check(absf(t.basis.determinant()-1.)<.0001,"frame")
					if last.has(car):
						var ds:=t.origin.distance_to(last[car])
						movement=maxf(ds,movement)
						check(ds<1.25,"handoff")
					now[car]=t.origin
					if step%4:continue
					var p:=t.origin-Plan.offset(at)
					if p.x< -8. or p.x>200. or p.z< -8. or p.z>200.:continue
					samples+=1
					for prior in centres:
						var diff:=p-prior
						if absf(diff.y)>3.:continue
						min_gap=minf(min_gap,diff.length())
						check(diff.length()>4.2,"fork or merge spacing")
					centres.append(p)
			last=now
		merges+=sim.joined
		print("District ",district," length ",link.length," max grade ",max_grade," closest ",min_gap," entries ",sim.entered," exits ",sim.joined)
		check(sim.entered>=6 and sim.joined>=6,"transfer traffic")
		var route=sim.roads[Vector3i(at.x,at.y,4)]
		sim.focus(at+Vector2i.ONE)
		check(sim.roads[route.key]==route,"retained ramp")
	print("Samples ",samples," merges ",merges," max step ",movement," min headroom ",clearance," issues ",errors)
	var connection:=Express.new()
	var ground:=Flow.new(Cars)
	var view:=Vector3(-4.*Plan.BLOCK,1.,Plan.BLOCK+52.)
	var ramp_up:Link=Link.path(3)
	var ramp_down:Link=Link.path(4)
	check(ramp_up.points[0].distance_to(Vector3(5.55,0.,157.))<.02,"access start")
	check(ramp_down.points[-1].distance_to(Vector3(186.45,0.,157.))<.02,"access end")
	for i in 3600:
		ground.update(view,Flow.STEP,connection)
		var lane:Flow.Lane=ground.lanes[Vector3i(-3,1,5)]
		for j in range(1,lane.cars.size()):
			# The shortest city cars queue closer centre to centre. Measure
			# the actual bumper clearance for each pair, including trucks.
			var lead:=lane.cars[j-1]
			var next:=lane.cars[j]
			check(lead.s-next.s-lead.length_half-next.length_half>=Flow.GAP-.001,"exit spacing")
	print("Surface to express ",connection.climbed," express to surface ",connection.descended," issues ",errors)
	check(connection.climbed>1 and connection.descended>2,"surface transition")
	quit(int(not errors.is_empty()))
