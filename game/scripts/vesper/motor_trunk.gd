extends RefCounted
## The elevated pairs flank a narrow open median. Coordinates run with
## traffic. Both the tessellator and the car axles read the same stations.
const B:=192.
const HIGH:=46.65
const LOW:=29.45
# All dimensions are from the road centre datum. The lane stripe is
# measured from the car path; widening a deck never stretches the lanes.
const Link=preload("res://scripts/vesper/motor_link.gd")
const LINE_OFFSET:=1.69
const LINE_HALF:=.075
const MEDIAN:=.12
const N_INNER:=2.72
const E_INNER:=2.72
const N_PITCH:=3.51
const E_PITCH:=3.40
const LIP:=2.60
const N_WIDTH:=12.62
const E_WIDTH:=8.91
const STEPS:=144
const RUNOUT:=36.
const TRANSITION:=11.
const CROSS_LIP:=2.60
const CROSS_TANGENT:=15.45
const CROSS_TOP:=54.45
const BAY_EXTRA:=2.78
const BAY_TAPER:=72.
static var _paths:Dictionary={}
var points:=PackedVector3Array()
var rights:=PackedVector3Array()
var arc:=PackedFloat32Array()
var length:=0.
var style:int

static func dir(d:int)->int:
	if d<4:return d
	if d<=8:return 0 if d<7 else 2
	return 1 if d<12 else 3

static func offset(d:int)->float:
	if d<=8:return E_INNER+E_PITCH*((d-5)%2)
	return N_INNER+N_PITCH*((d-9)%3)

static func half_deck(ns:bool)->float:
	return ((N_WIDTH if ns else E_WIDTH)-MEDIAN)*.5

static func middle_lane(ns:bool)->float:
	return N_INNER+N_PITCH if ns else E_INNER+E_PITCH*.5

static func deck_shift(ns:bool)->float:
	return MEDIAN+half_deck(ns)-middle_lane(ns)

static func bay_width(s:float)->float:
	return BAY_EXTRA*smoothstep(.0,BAY_TAPER,minf(s,B-s))

# Measure the return of the inside rail along the parent road, rather
# than rounding to the next complete segment of the through deck.
func throat(begin:bool)->float:
	var first:=0 if begin else points.size()-1
	var forward:=rights[first].cross(Vector3.UP)
	var half:=CROSS_LIP if style>=19 else LIP
	for step in points.size():
		var i:=step if begin else first-step
		if inside(i)>-half+.001:continue
		var nose:=points[i]-rights[i]*(half-.143)
		return absf(forward.dot(nose-points[first]))
	return .0

static func path(d:int):
	if not _paths.has(d):
		var curve=new()
		curve._construct(d)
		_paths[d]=curve
	return _paths[d]

func _construct(d:int):
	style=d
	if d>=21:
		_quay(d-21)
		return
	if d>=19:
		_crossing()
		return
	if d>=17:
		_transfer()
		return
	var a:=Vector3(B,0.,B-offset(8))
	var b:=Vector3(offset(14),0.,0.)
	var dist:=PackedFloat32Array([0.])
	for i in STEPS+1:
		var p:=a.bezier_interpolate(a-Vector3.RIGHT*68.,b+Vector3.BACK*68.,b,float(i)/STEPS)
		if d==16:p=Vector3(B,0.,B)-p
		if i:dist.append(dist[-1]+p.distance_to(points[-1]))
		points.append(p)
	# Use horizontal distance for grade and true 3D arc length for speed.
	for i in STEPS+1:
		var s:=maxf(0.,minf(dist[i],dist[-1]-dist[i])-RUNOUT)
		var travel:=s*s/(2.*TRANSITION) if s<TRANSITION else s-TRANSITION*.5
		var u:=travel/(dist[-1]-2.*RUNOUT-TRANSITION)
		points[i].y=lerpf(LOW,HIGH,u if i<=STEPS/2 else 1.-u)
		if i:length+=points[i].distance_to(points[i-1])
		arc.append(length)
		var tangent:=points[mini(i+1,STEPS)]-points[maxi(i-1,0)]
		rights.append(Vector3(-tangent.z,0.,tangent.x).normalized())
	rights[0]=Vector3.FORWARD if d==15 else Vector3.BACK
	rights[-1]=Vector3.RIGHT if d==15 else Vector3.LEFT

# At the high point the counterflow bridge clears both north/south
# carriageways. By the rail crossing it has dropped below the train slab.
# Use a parabolic vertical transition, matching zero pitch at both ends.
static func _rise(s:float,run:float,blend:float)->float:
	var t:=clampf(s,0.,run)
	var e:=minf(t,run-t)
	var u:=(e*e/(2.*blend) if e<blend else e-blend*.5)/(run-blend)
	return u if t<run*.5 else 1.-u

func _crossing():
	var a:=Vector3(-CROSS_TANGENT,0.,-125.)
	var b:=Vector3(133.,0.,5.24)
	var horizontal:=PackedFloat32Array([0.])
	for i in 37:
		var s:=67.*i/36.
		points.append(Vector3(-lerpf(offset(11),CROSS_TANGENT,smoothstep(3.,30.,s)),0.,s-B))
	for i in range(1,121):
		points.append(a.bezier_interpolate(Vector3(-CROSS_TANGENT,0.,-59.),Vector3(69.,0.,b.z),b,i/120.))
	for i in range(1,133):
		var x:=133.+251.*i/132.
		var z:=lerpf(b.z,12.27,smoothstep(159.,218.,x))
		points.append(Vector3(x,0.,lerpf(z,offset(6),smoothstep(343.,381.,x))))
	if style==20:
		for i in points.size():points[i]=-points[i]
	for i in range(1,points.size()):
		horizontal.append(horizontal[-1]+points[i].distance_to(points[i-1]))
	for i in points.size():
		var u:=horizontal[i]
		# Bring the crest forward 6 m so the inside girder clears a
		# laden chiller on lane 11/14 below. Keep the fork level until
		# the decks separate and match the descending grade (~9.6%).
		var h:=lerpf(HIGH,CROSS_TOP,_rise(u-31.,96.,15.))
		if u>137.:
			# Leave the rail envelope quickly, then ease into the long descent.
			var s:=minf(u-137.,102.)
			h=CROSS_TOP-.096*(s*s/20. if s<10. else s-5.)
			if u>239.:
				var run:=horizontal[-1]-239.-43.
				var e:=clampf(u-239.,0.,run)
				var rate:=(h-LOW)/(run-12.)
				h-=rate*(e if e<=run-24. else run-12.-(run-e)*(run-e)/48.)
		points[i].y=h
		if i:length+=points[i].distance_to(points[i-1])
		arc.append(length)
		var f:=points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		rights.append(Vector3(-f.z,0.,f.x).normalized())
	rights[0]=Vector3.LEFT if style==19 else Vector3.RIGHT
	rights[-1]=Vector3.BACK if style==19 else Vector3.FORWARD

static func opposite(d:int)->int:
	if d<4:return (d+2)&3
	if d<9:return d+2 if d<7 else d-2
	return d+3 if d<12 else d-3

static func quay_center(d:int)->float:
	return Link.DRIVE if d<4 else middle_lane(d>=9)

# At a sea wall, both decks flare out into a stacked turnaround. The
# displacement of each axle path from its parent deck is normal to the
# curve, not a constant world-space offset. This preserves lane width.
func _quay(d:int):
	var heading:=dir(d)
	var out:Vector3=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD][heading]
	var side:=out.cross(Vector3.UP)
	var datum:=out*B if heading<2 else Vector3.ZERO
	datum.y=(22.6 if d%2==0 else 36.6) if d<4 else (LOW if d<9 else HIGH)
	var center:=quay_center(d)
	var shift:=(offset(d)-center) if d>=5 else 0.
	var radius:=30.+center
	for i in 161:
		var p:Vector3
		var r:Vector3
		if i<=48 or i>=112:
			var signum:=1. if i<=48 else -1.
			var t:=float(mini(i,160-i))/48.
			var u:=clampf((t-.05)/.95,0.,1.)
			var slope:=180.*u*(1.-u)/(92.*.95)
			r=(side*signum-out*slope).normalized()
			p=datum+out*(92.*t)+side*(signum*(center+30.*smoothstep(0.,1.,u)))
		else:
			var theta:=PI*(i-48.)/64.
			r=side*cos(theta)+out*sin(theta)
			p=datum+out*92.+r*radius
		points.append(p+r*shift)
		rights.append(r)
		if i:length+=points[i-1].distance_to(points[i])
		arc.append(length)

func _transfer():
	# Both noses lie outside the portal frames at x=46 ... 146 m.
	# Climb only while fully separated from the straight carriageways.
	var down:=style==17
	for i in STEPS+1:
		var x:=B*i/STEPS
		var z:=lerpf(offset(6) if down else Link.DRIVE,13.15,smoothstep(2.67,42.,x))
		z=lerpf(z,Link.DRIVE if down else offset(6),smoothstep(B-42.,B-2.67,x))
		var s:=maxf(0.,minf(x,B-x)-36.)
		var up:=(s*s/32. if s<16. else s-8.)/(B-88.)
		var y:=lerpf(22.6,LOW,up if (x<B*.5)!=down else 1.-up)
		points.append(Vector3(x,y,z))
		if i:length+=points[i].distance_to(points[i-1])
		arc.append(length)
	for i in STEPS+1:
		var forward:=points[mini(i+1,STEPS)]-points[maxi(i-1,0)]
		rights.append(Vector3(-forward.z,0.,forward.x).normalized())
	rights[0]=Vector3.BACK
	rights[-1]=Vector3.BACK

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

# Match the parent's outer kerb at the nose. Only the paved section
# flares here; the centreline and the wheel positions do not move.
func flare(i:int)->float:
	var begin:=arc[i]<length*.5
	var reach:=arc[i] if begin else length-arc[i]
	if reach>=16.:return .0
	var parent:=E_WIDTH-offset(6)
	if style>=19:
		if begin:parent=N_WIDTH-offset(11)
	elif style>=17:
		if begin!=(style==17):parent=Link.LIP
	elif not begin:parent=N_WIDTH-offset(11)
	return (parent-(CROSS_LIP if style>=19 else LIP))*(1.-smoothstep(3.,16.,reach))

func inside(i:int)->float:
	var p:=points[i]
	var extra:=flare(i)
	if style>=19:
		if arc[i]<35.:return clampf((N_WIDTH-absf(p.x))/absf(rights[i].x),-CROSS_LIP,CROSS_LIP+extra)
		if length-arc[i]<45.:return clampf((E_WIDTH-absf(p.z))/absf(rights[i].z),-CROSS_LIP,CROSS_LIP+extra)
		return -CROSS_LIP
	if style>=17:
		var edge:=E_WIDTH if (i<STEPS/2)==(style==17) else Link.WIDTH
		return clampf((edge-p.z)/rights[i].z,-LIP,LIP+extra)
	if style==16:p=Vector3(B,0.,B)-p
	var q:=(E_WIDTH-B+p.z)/absf(rights[i].z) if i<STEPS/2 else (N_WIDTH-p.x)/absf(rights[i].x)
	return clampf(q,-LIP,LIP+extra)
