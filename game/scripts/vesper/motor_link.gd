extends RefCounted
## A single metric centreline for the cut through the interchange block.
## The ramps fork from northbound traffic and join the eastbound express.
const Plan=preload("res://scripts/vesper/plan.gd")
const LOW:=22.6
const HIGH:=36.6
const WIDTH:=4.82
const DRIVE:=2.20
const LIP:=WIDTH-DRIVE
const EDGE:=12.5
const B:=float(Plan.BLOCK)
const RADIUS:=42.5
const CORE:=RADIUS+EDGE
static var _paths:Dictionary={}
var points:=PackedVector3Array()
var arc:=PackedFloat32Array()
var rights:=PackedVector3Array()
var length:=0.
var turns:int
var style:int

static func variant(at:Vector2i)->int:
	var district:=Plan.STOPS.find(at-Vector2i.ONE)
	if district>=0:return [0,1,2,1,2,0][district]
	return posmod(hash(at),3)

static func path(id:int):
	if not _paths.has(id):_paths[id]=new(id)
	return _paths[id]

func _init(id:int):
	style=id
	turns=[1,0,2,1,1][style]
	var start:=CORE if turns>0 else 119.
	var lead:=B-start
	# The floor is level along the fork and the two tangent curves at the
	# joins. The spiral loses a constant height per revolution.
	var n:=ceili(lead/2.)
	for i in n:
		var u:=float(i)/n
		points.append(Vector3(lerpf(DRIVE,EDGE,smoothstep(.0,1.,u)),HIGH,B-lead*u))
	if style>=3:
		points.clear()
		# Leave the right lane at z=157. Clear the kerb before climbing.
		for i in 51:
			var d:=i*2.
			var x:=lerpf(5.55,EDGE,smoothstep(.0,64.,d))
			var h:=.014+.122*smoothstep(1.,18.,d)+4.5*pow(maxf(.0,(d-21.)/81.),1.25)
			points.append(Vector3(x,h,157.-d))
	var count:=int((.25+turns)*152) if turns else 96
	for i in count+1:
		var u:=float(i)/count
		var angle:=(.25+turns)*TAU*u
		var p:=Vector3(CORE-cos(angle)*RADIUS,lerpf(HIGH,LOW,u),CORE-sin(angle)*RADIUS)
		if turns==0:
			var k:=Vector3(EDGE,HIGH,start).bezier_interpolate(Vector3(EDGE,HIGH-4.67,31.),
				Vector3(31.,LOW+4.67,EDGE),Vector3(start,LOW,EDGE),u)
			p=k
		elif style>=3:p.y=lerpf(4.636,LOW,u)
		points.append(p)
	if turns==0:
		# Spread the descent over physical arc length instead of Bezier t.
		var s:=PackedFloat32Array([0.])
		for j in range(1,count+1):
			var diff:=points[n+j]-points[n+j-1]
			s.append(s[-1]+Vector2(diff.x,diff.z).length())
		for j in count+1:
			var edge:=minf(s[j],s[-1]-s[j])
			var travelled:=edge*edge/24. if edge<12. else edge-6.
			var u:=travelled/(s[-1]-12.)
			points[n+j].y=lerpf(HIGH,LOW,u if j<count/2 else 1.-u)
	for i in range(1,n+1):
		var u:=float(i)/n
		points.append(Vector3(start+lead*u,LOW,lerpf(EDGE,DRIVE,smoothstep(.0,1.,u))))
	if style==4:
		points.reverse()
		for i in points.size():points[i].x=B-points[i].x
	for i in points.size():
		if i>0:length+=points[i-1].distance_to(points[i])
		arc.append(length)
		var tangent:=points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]
		rights.append(Vector3(-tangent.z,0.,tangent.x).normalized())
	rights[0]=Vector3.BACK if style==4 else Vector3.RIGHT
	rights[-1]=Vector3.LEFT if style==4 else Vector3.BACK

func sample(s:float)->Vector3:
	if s<0.:return points[0]+rights[0].cross(Vector3.UP)*-s
	if s>length:return points[-1]+rights[-1].cross(Vector3.UP)*(length-s)
	var i:=clampi(arc.bsearch(s),1,arc.size()-1)
	return points[i-1].lerp(points[i],(s-arc[i-1])/(arc[i]-arc[i-1]))

func pose(s:float,axle:Vector4)->Transform3D:
	var front:=sample(s-axle.x)
	var rear:=sample(s-axle.y)
	var f:=(front-rear).normalized()
	var r:=Vector3(-f.z,0.,f.x).normalized()
	return Transform3D(Basis(r,r.cross(f),-f),rear+f*axle.y)

func inside(i:int)->float:
	# Only build the part beyond the edge of the through lane while the
	# two pavements are still sharing a taper.
	if minf(arc[i],length-arc[i])>90.:return -LIP
	var p:=points[i]
	if style==4:p.x=B-p.x
	if style>=3 and p.z>60.:
		return lerpf((7.88-p.x)/absf(rights[i].x),-LIP,smoothstep(.0,10.,157.-p.z))
	var side:=maxf(absf(rights[i].x),absf(rights[i].z))
	return maxf(-LIP,(WIDTH-minf(p.x,p.z))/side)
