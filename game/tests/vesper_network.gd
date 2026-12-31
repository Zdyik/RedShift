extends SceneTree
## Exhaustive topology pass using exactly the production lane enumeration.
## The dynamic collision tests are in vesper_motorways and vesper_quay_flow.
const Express=preload("res://scripts/vesper/motor_express.gd")
const Plan=Express.Plan
const Flow=Express.Flow
const Gear=preload("res://scripts/vesper/motor_body.gd")
const LIMIT:=Plan.LIMIT
var incoming:Dictionary={}
var errors:Dictionary={}
var turns:=0
var grades:=0
var shore:=0
var connections:=0
var worst:=0.
var gear:=Gear.running_gear(6)

func check(ok:bool,label:String,key:Vector3i):
	if ok:return
	if errors.get(label,0)<4:printerr(label," ",key)
	errors[label]=errors.get(label,0)+1

func edge(lane:Express.Road,next:Vector3i):
	check(incoming.has(next),"off graph",lane.key)
	if not incoming.has(next):return
	incoming[next]+=1
	var after:=Express.layout(Vector2i(next.x,next.y),next.z)
	var a:=Express.pose(lane,lane.length,gear)
	var b:=Express.pose(after,0.,gear)
	var gap:=a.origin.distance_to(b.origin)
	worst=maxf(worst,gap)
	check(gap<.035 and a.basis.z.dot(b.basis.z)>.9997,"broken seam",lane.key)
	connections+=1

func _initialize():
	var street:=0
	var lane:=Flow.Lane.new()
	for z in range(-LIMIT,LIMIT):
		for x in range(-LIMIT,LIMIT):
			var cell:=Vector2i(x,z)
			for d in Express.lanes_at(cell):incoming[Vector3i(x,z,d)]=0
			if not Flow.inside(cell):continue
			# At an interior junction all three destinations exist. At
			# the seawall test each lane's right/left/through choices.
			for heading in 4:
				var target:Vector2i=cell+Flow.DIR[heading]
				if not Flow.inside(target):continue
				var dual:=Plan.arterial(cell,heading)
				street+=2 if dual else 1
				if maxi(absi(target.x),absi(target.y))<LIMIT-1:continue
				lane.direction=heading
				lane.cell=cell
				lane.end=target
				lane.split=Flow.Bridge.crossing(target)
				for k in (2 if dual else 1):
					lane.outer=k==1
					lane.lateral=(Flow.OUTER if k else Flow.INNER) if dual else Flow.OFFSET
					for pick in [0,24,28,47]:
						var turn:=Flow._choose(lane,pick)
						var out:=int((heading+turn)&3)
						check(Flow.inside(target+Flow.DIR[out]),"invalid street exit",Vector3i(x,z,heading))
	for key:Vector3i in incoming:
		var c:=Vector2i(key.x,key.y)
		var road:=Express.layout(c,key.z)
		if key.z>=21:shore+=1
		if key.z in [19,20]:grades+=1
		if road.ramp and road.ramp.style==3:
			check(Flow.inside(c+Vector2i.DOWN) and Plan.arterial(c+Vector2i.DOWN,3),"street start",key)
			incoming[key]+=1
		if road.ramp and road.ramp.style==4:
			check(Flow.inside(c+Vector2i.ONE) and Plan.arterial(c+Vector2i.RIGHT,1),"street end",key)
		else:edge(road,road.target)
		if road.fork.z>=4:
			turns+=1
			edge(road,road.fork)
		if road.merge:
			check(incoming.has(road.twin),"absent twin",key)
			var peer:=Express.layout(Vector2i(road.twin.x,road.twin.y),road.twin.z)
			check(peer.merge and peer.twin==key and peer.target==road.target,"unpaired merge",key)
	for key:Vector3i in incoming:
		check(incoming[key]>0,"unreachable lane",key)
		check(incoming[key]<=2,"uncontrolled merge",key)
	print("Ground lanes ",street," express lanes ",incoming.size()," seams ",connections," forks ",turns," high links ",grades," coastal lanes ",shore," max gap ",worst," failures ",errors)
	quit(int(not errors.is_empty()))
