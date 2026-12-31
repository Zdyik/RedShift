extends RefCounted
## Cross-city high line. One timetable and one distance coordinate per
## track, even where two reverse bends cut across an interchange.
const Plan=preload("res://scripts/vesper/plan.gd")
const Viaduct=preload("res://scripts/vesper/skyrail_span.gd")
const B:=float(Plan.BLOCK)
const R:=B*(sqrt(3.)-1.)*.5
const CURVE:=PI/3.
const RUN:=2.*R
const TURN:=2.*(R*CURVE)+RUN
const HEIGHT:=58.
const GAUGE:=2.96
const PITCH:=14.4
const COUNT:=10
const HEADWAY:=487.
const SIGHT:=960.
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const L:=Plan.LIMIT
const STEEL:=Color("ecfcff")
const RED:=Color("ff351d")
enum { MAIN, SOUTH, OUTBOUND, INBOUND }
static var _lines:Dictionary={}
var cars:MultiMesh
var close_cars:MultiMesh
var close_caps:MultiMesh
var caps:MultiMesh

class Line:
	var kind:=PackedInt32Array()
	var chain:=PackedFloat64Array([0.])
	func _init(row:int):
		kind.resize(2*L)
		# In the short blocks around the central business district there can
		# be multiple interchanges per return curve. Prefer the signed hub.
		var branch:=-1
		for i in 2*L:
			var c:=Vector2i(i-L,row)
			if Plan.feeder(c)==3:branch=i
			if branch<0 or not Plan.exchange(c):continue
			if c.x==1 and row==Plan.STOPS[5].y+1:continue
			kind[branch]=OUTBOUND
			for j in range(branch+1,i):kind[j]=SOUTH
			kind[i]=INBOUND
			branch=-1
		for k in kind:chain.append(chain[-1]+(TURN if k>=OUTBOUND else B))

static func line(row:int)->Line:
	if not _lines.has(row):_lines[row]=Line.new(row)
	return _lines[row]

# Positive offset is to the right looking east. On the inner rail the
# bogies travel a shorter arc, and the difference cancels on the way out.
static func frame(k:int,s:float,offset:=0.)->Transform3D:
	var shift:=B if k==SOUTH or k==INBOUND else 0.
	var p:=Vector3(.0,HEIGHT,shift+offset)
	if k<OUTBOUND:return Transform3D(Basis.IDENTITY,p+X*s)
	var sign_z:=1. if k==OUTBOUND else -1.
	var r1:=R-offset*sign_z
	var r2:=R+offset*sign_z
	var a:=clampf(s/r1,0.,CURVE)
	p+=Vector3(sin(a),0.,sign_z*(1.-cos(a)))*r1
	var d:=s-r1*CURVE
	if d>0.:
		p+=Vector3(cos(CURVE),0.,sign_z*sin(CURVE))*minf(d,RUN)
		if d>RUN:
			a=clampf(CURVE-(d-RUN)/r2,0.,CURVE)
			p+=Vector3(sin(CURVE)-sin(a),0.,sign_z*(cos(a)-cos(CURVE)))*r2
	return Transform3D(Basis(Y,-sign_z*a),p)

static func pose(path:Line,s:float,offset:float)->Transform3D:
	var i:=clampi(path.chain.bsearch(s)-1,0,2*L-1)
	var t:=frame(path.kind[i],s-path.chain[i],offset)
	t.origin.x+=(i-L)*B
	return t

static func build(batch,cell:Vector2i,lod:int):
	if not Plan.express_z(cell.y):return
	var k:=line(cell.y).kind[cell.x+L]
	# The service deck, paired rails, portal knees and bow ribs remain
	# part of the skyline even in the last streamed band.
	Viaduct.build(batch,k,mini(lod,1),frame,TURN,k==MAIN and Plan.exchange(cell))
	if absi(cell.x*2+1)==2*L-1:Viaduct.end_shed(batch,cell.x<0,mini(lod,1))

func prepare(group:Callable,coach:Mesh,cab:Mesh,mat:ShaderMaterial,detail:Mesh,nose:Mesh):
	# Four possible rows in the +/-7 block window, seven candidate
	# trains on each track. Reserve once even for the coast and turns.
	cars=group.call("Meridian coaches",coach,mat,COUNT*56)
	caps=group.call("Meridian driving ends",cab,mat,112)
	close_cars=group.call("Meridian near coaches",detail,null,COUNT*56)
	close_caps=group.call("Meridian near ends",nose,mat,112)

func update(observer:Vector3,origin:Vector3,time:float,frustum:Array[Plane]=[]):
	var n:=0
	var m:=0
	var near_n:=0
	var near_m:=0
	var center:=floori(observer.z/B)
	for row in range(center-7,center+8):
		if not Plan.express_z(row):continue
		var path:=line(row)
		var ix:=clampi(floori(observer.x/B)+L,0,2*L-1)
		var near_s:=path.chain[ix]+(observer.x-(ix-L)*B)
		var base:=Z*(row*B)-origin
		var local:=observer-origin
		for side:float in [1.,-1.]:
			var off:=GAUGE*side
			var timing:=side*time*(16.8 if side>0 else 17.65)+row*153.23+side*174.8
			var closest:=roundi((near_s-timing)/HEADWAY)
			for h in range(closest-3,closest+4):
				var mid:=timing+h*HEADWAY
				var here:=pose(path,mid,off).origin+base
				if here.distance_squared_to(local)>pow(SIGHT+COUNT*PITCH*.5,2.):continue
				# Cull a complete articulated train, never its individual cars.
				var outside:=false
				for plane in frustum:
					if plane.distance_to(here)>COUNT*PITCH*.5+6.:
						outside=true
						break
				if outside:continue
				for j in COUNT:
					var s:=mid+(j-4.5)*PITCH
					if s<12. or s>path.chain[-1]-12.:continue
					var front:=pose(path,s+4.9,off)
					var rear:=pose(path,s-4.9,off)
					var axis:=(front.origin-rear.origin).normalized()
					var basis:=Basis(axis,Y*1.16,axis.cross(Y)*1.16)
					var center_p:=(front.origin+rear.origin)*.5+base+Y*1.29
					var close:=center_p.distance_squared_to(local)<106.*106.
					var fleet:=close_cars if close else cars
					var idx:=near_n if close else n
					fleet.set_instance_transform(idx,Transform3D(basis,center_p))
					fleet.set_instance_custom_data(idx,Color(1.,1.,1.,2.+fposmod(h*.147+j*.381,1.)))
					if close:near_n+=1
					else:n+=1
					if j==0 or j==COUNT-1:
						var sign_x:=1. if j else -1.
						var turn:=basis if j else basis*Basis(Y,PI)
						var cap:=close_caps if close else caps
						var cap_idx:=near_m if close else m
						var lens:=STEEL if side==sign_x else RED
						lens.a=2.
						cap.set_instance_transform(cap_idx,Transform3D(turn,center_p+axis*(sign_x*7.04)))
						cap.set_instance_custom_data(cap_idx,lens)
						if close:near_m+=1
						else:m+=1
	cars.visible_instance_count=n
	caps.visible_instance_count=m
	close_cars.visible_instance_count=near_n
	close_caps.visible_instance_count=near_m
