extends SceneTree
## Verify centreline continuity on both offset rails, including the
## coast approaches, and sample truck centres inside each reverse bend.
const Rail=preload("res://scripts/vesper/skyrail.gd")
const Plan=Rail.Plan
const Span=Rail.Viaduct
const Link=preload("res://scripts/vesper/motor_link.gd")
var errors:={}
var checked:=0

func demand(ok:bool,name:String):
	checked+=1
	if ok:return
	if not errors.has(name):printerr("FAIL ",name)
	errors[name]=errors.get(name,0)+1

func _initialize():
	var totals:=[0,0,0,0]
	var corridors:=0
	for row in range(-Rail.L,Rail.L):
		if not Plan.express_z(row):continue
		corridors+=1
		var path:=Rail.line(row)
		for i in 2*Rail.L:
			var k:=path.kind[i]
			totals[k]+=1
			var cell:=Vector2i(i-Rail.L,row)
			if k==Rail.INBOUND:demand(Plan.exchange(cell),"interchange reserved")
			if k==Rail.OUTBOUND:demand(Plan.feeder(cell)==3,"return reserved")
			if i==0 or i==Rail.L*2-1:demand(k==Rail.MAIN,"terminal")
			if i==0:continue
			var length:=path.chain[i]-path.chain[i-1]
			for side:float in [-Rail.GAUGE,Rail.GAUGE]:
				var prev:=Rail.frame(path.kind[i-1],length,side)
				var next:=Rail.frame(k,0.,side)
				demand((prev.origin-next.origin-Vector3.RIGHT*Rail.B).length()<.001,"seam")
				demand(prev.basis.x.dot(next.basis.x)>.99999,"tangent")
	for stop:Vector2i in Plan.STOPS:
		var hub:=stop+Vector2i.ONE
		demand(Rail.line(hub.y).kind[hub.x+Rail.L]==Rail.INBOUND,"district diagonal")
	var radius:=INF
	var clear:=INF
	var max_step_error:=0.
	var max_drift:=0.
	for k:int in [Rail.INBOUND,Rail.OUTBOUND]:
		for i in 1400:
			var s:=Rail.TURN*i/1400.
			var center:=Rail.frame(k,s)
			if k==Rail.INBOUND:radius=minf(radius,Vector2(center.origin.x,center.origin.z).distance_to(Vector2(55.,55.)))
			for side:float in [-Rail.GAUGE,Rail.GAUGE]:
				var a:=Rail.frame(k,s,side)
				var b:=Rail.frame(k,s+.05,side)
				max_step_error=maxf(max_step_error,absf(.05-a.origin.distance_to(b.origin)))
				demand(a.basis.x.dot(b.basis.x)>.99999,"bogie angle")
				if s<5. or s>Rail.TURN-5.:continue
				var front:=Rail.frame(k,s+4.9,side)
				var rear:=Rail.frame(k,s-4.9,side)
				var drift:=absf(front.origin.distance_to(rear.origin)-9.8)*.5
				max_drift=maxf(max_drift,drift)
		var feet:=Span.STATION_FEET if k==Rail.INBOUND else Span.RETURN_FEET
		for style in ([0,1,2] if k==Rail.INBOUND else [3]):
			var link:Link=Link.path(style)
			for p:Vector3 in link.points:
				for foot:Vector3 in feet:
					var delta:=(p-foot).abs()
					var gap:=Vector2(maxf(0.,delta.x-2.79),maxf(0.,delta.z-2.79)).length()-Link.LIP
					clear=minf(clear,gap)
					demand(gap>.12,"viaduct pier vs ramp")
	demand(max_step_error<.0001 and max_drift<.01,"axle fit")
	demand(radius>49.,"stays")
	print("Rows ",corridors," | types ",totals," | centreline to tower ",radius," | minimum pier gap ",clear)
	print("Max distance error in 50 mm ",max_step_error," | truck chord drift ",max_drift)
	print("Checks ",checked," issues ",errors)
	quit(int(not errors.is_empty()))
