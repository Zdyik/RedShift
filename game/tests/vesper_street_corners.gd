extends SceneTree
## At a map corner the two approaches must turn. Follow each lead car
## into a real successor and check the release of each crossing ticket.
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Cars=preload("res://scripts/vesper/motor_body.gd")
const EDGE:=Flow.Plan.LIMIT-1
var failures:=0

func _initialize():
	for x in [-EDGE,EDGE]:
		for z in [-EDGE,EDGE]:
			_corner(Vector2i(x,z))
	quit(int(failures>0))

func _corner(cell:Vector2i):
	var flow:=Flow.new(Cars)
	var observer:=Flow.Plan.offset(cell)+Vector3.UP*80.
	flow.update(observer,0.)
	var first:Dictionary={}
	var inputs:Array[Flow.Lane]=[]
	var outputs:Array[Flow.Lane]=[]
	for lane:Flow.Lane in flow.lanes.values():
		if lane.end==cell:
			inputs.append(lane)
			first[lane.cars[0]]=true
		if lane.cell==cell:outputs.append(lane)
	var trips:=0
	var worst:=0.
	var entering:Dictionary={}
	var complete:Dictionary={}
	var passed:Dictionary={}
	for step in 3600:
		for lane:Flow.Lane in inputs:
			if lane.cars.is_empty():continue
			var car:=lane.cars[0]
			if car.s<Flow.B-Flow.CORNER-1.:continue
			entering[car]=[lane,Flow.planar(lane,car,car.s).origin]
		flow.update(observer,Flow.STEP)
		for lane:Flow.Lane in outputs:
			for car in lane.cars:
				if car.s>24. and complete.has(car):
					complete.erase(car)
					first.erase(car)
					trips+=1
				if not entering.has(car):continue
				var from:Flow.Lane=entering[car][0]
				var prev:Vector3=entering[car][1]
				if ((from.direction+car.prior_turn)&3)!=lane.direction or car.prior_turn==0:failures+=1
				worst=maxf(worst,prev.distance_to(Flow.planar(lane,car,car.s).origin))
				passed[from]=true
				complete[car]=true
				entering.erase(car)
		if flow.holds.get(cell,[]).size()>1:failures+=1
	if not first.is_empty() or inputs.is_empty() or passed.size()!=inputs.size() or worst>.8:failures+=1
	print("Corner ",cell," serviced ",passed.size(),"/",inputs.size()," trips ",trips," initial unserved ",first.size()," max step ",worst," errors ",failures)
