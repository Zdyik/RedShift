extends SceneTree
## Deterministic traffic regression, no renderer or physics server required.
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Models=preload("res://scripts/vesper/motor_body.gd")
const B:=Flow.B
var flow:=Flow.new(Models)
var issues:Dictionary={}
var types:Dictionary={}
var through:=[0,0,0]
var contacts:=0
var upper:=0
var lower:=0
var red:=0
var resumed:=false
var stopped:Flow.Driver
var pairs:=0
var worst:=0.
var entries:=0

func check(ok:bool,label:String):
	if ok:return
	if not issues.has(label):printerr("FAIL ",label," at ",flow.clock)
	issues[label]=issues.get(label,0)+1

# Separating axes for the actual yaw and envelope including both mirrors.
func overlap(a:Transform3D,u:Vector3,b:Transform3D,v:Vector3)->bool:
	var delta:=a.origin-b.origin
	if delta.length_squared()>40. or absf(delta.y)>2.5:return false
	for axis:Vector3 in [a.basis.x,a.basis.z,b.basis.x,b.basis.z]:
		var x:=absf(axis.dot(a.basis.x))*u.x+absf(axis.dot(a.basis.z))*u.z
		var y:=absf(axis.dot(b.basis.x))*v.x+absf(axis.dot(b.basis.z))*v.z
		if absf(delta.dot(axis))*2.>=x+y:return false
	return true

func audit(step:int):
	var poses:Array[Transform3D]=[]
	var spans:Array[Vector3]=[]
	for lane:Flow.Lane in flow.lanes.values():
		var lead:Flow.Driver
		for car:Flow.Driver in lane.cars:
			types[car.kind]=true
			check(car.tick==flow.ticks or car.s==0.,"exact step")
			if lead:
				check(lead.s-car.s>lead.length_half+car.length_half+.99,"queue gap")
			lead=car
			var stop:=B-Flow.LINE-car.length_half
			if car.s>stop+.001 and not lane.split:
				check(car.ticket==lane.end,"unreserved stop line")
			if car.s<stop+.01 and car.s>stop-.1 and car.speed<.05 and car.brake:red+=1
			if car.s>=Flow.CORNER and car.s-car.last_move<Flow.CORNER:
				through[car.prior_turn+1]+=1
				if lane.cell==Vector2i.ZERO:entries+=1
			if lane.cell==Vector2i(0,1) and lane.direction==3 and step<350 and absf(car.s+car.length_half+1.52-127.)<.02 and car.speed<.05:
				stopped=car
			if step>350 and car==stopped and car.speed>5.:resumed=true
			if step%5:continue
			var pose:=flow.pose(lane,car)
			var p:=pose.origin
			check(p.is_finite() and absf(pose.basis.determinant()-1.)<.0001,"frame")
			if absf(p.x-B)<10. and absf(p.z-B)<10.:
				if lane.grade:upper+=1
				else:lower+=1
			if lane.grade:
				var wheels:=Models.running_gear(car.kind)
				for z:float in [wheels.x,wheels.y]:
					var tyre:=pose*Vector3(0,0,z)
					var dy:=absf(tyre.y-Flow.Bridge.height(tyre.x,lane.cell.y))
					worst=maxf(worst,dy)
					contacts+=1
					check(dy<.002,"deck wheel contact")
			else:check(absf(p.y)<.0001,"ground contact")
			if absf(p.x-roundf(p.x/B)*B)>21. or absf(p.z-roundf(p.z/B)*B)>21.:continue
			if maxf(absf(p.x),absf(p.z))>B+22.:continue
			var span:=Models.size(car.kind)
			for j in poses.size():
				pairs+=1
				check(not overlap(pose,span,poses[j],spans[j]),"junction overlap")
			poses.append(pose)
			spans.append(span)

func fleet_cases():
	# Same origin and serial must produce the same paint and vehicle.
	# Check evening demand at each district, separate from later merges.
	var all:Dictionary={}
	var total:=0
	for district in Flow.Plan.NAMES.size():
		var counts:=PackedInt32Array()
		counts.resize(Models.NAMES.size())
		for route in Flow.Route.values():
			var queue:Array[Flow.Driver]=[]
			for i in 256:
				var id:=hash(Vector3i(district,route,i))
				var car:=Flow.dispatch(id,district,route,queue)
				var again:=Flow.dispatch(id,district,route,queue)
				check(car.kind==again.kind and car.paint==again.paint,"repeatable dispatch")
				if not queue.is_empty():check(car.kind!=queue[-1].kind,"repeated body")
				if queue.size()>1:
					check(car.kind!=queue[-2].kind or car.paint!=queue[-2].paint,"identical model and trim")
				queue.append(car)
				counts[car.kind]+=1
				all[Vector2i(car.kind,car.paint)]=true
				total+=1
		if district==1:check(counts[Models.CHILLER]>counts[Models.LWB],"port cold chain")
		if district==2:check(counts[Models.LWB]>counts[Models.CHILLER],"uptown limousines")
		print(Flow.Plan.NAMES[district]," ",counts)
	var finishes:=0
	for paints:Array in Models.LIVERIES:finishes+=paints.size()
	check(all.size()==finishes,"fleet liveries")
	print("Fleet draws ",total," model and paint combinations ",all.size())

func _initialize():
	fleet_cases()
	for step in 3600:
		flow.update(Vector3(2.75 if step<350 else 6.2,.01,65.),Flow.STEP)
		audit(step)
		if step%1200==1199:print("t=",step/20+1," central exits=",entries," junction exits=",through)
	check(stopped!=null and resumed,"pedestrian yield and restart")
	check(types.size()==Models.NAMES.size() and through.min()>10 and red>0,"population")
	check(upper>10 and lower>10 and contacts>500,"grade separation")
	check(entries>18,"central throughput")
	var lane:Flow.Lane=flow.lanes[Vector3i(0,0,0)]
	flow.update(Vector3(97.,0.,0.),0.)
	check(flow.lanes[Vector3i(0,0,0)]==lane,"rebase")
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var edge:=Vector3(x,0.,z)*(Flow.Plan.HALF-10.)
			for i in 150:flow.update(edge,Flow.STEP)
			for link:Flow.Lane in flow.lanes.values():
				for car in link.cars:
					var p:=flow.pose(link,car).origin.abs()
					check(maxf(p.x,p.z)<Flow.Plan.HALF,"coast")
	print("cars=",types.size()," upper/lower=",upper,"/",lower," tyre samples=",contacts," max mm=",worst*1000.," pairs=",pairs," red samples=",red," issues=",issues)
	quit(int(not issues.is_empty()))
