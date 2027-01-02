extends RefCounted
## Street-level additions are independent of the upper masonry and roof.
## Local +Z faces the street. Use the same dressed stone and castings as
## the gables and keep the free walking surface clear between supports.
const Batch:=preload("batch.gd")
const Forge:=preload("res://scripts/relay_forge.gd")
const Gothic:=preload("gothic_fronts.gd")
const Relief:=preload("street_elevations.gd")
const Shops:=preload("shopfronts.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const METAL:=Vector2(8.,0.)
const OAK:=Vector2(9.,0.)
const LIMESTONE:=Vector2(2.,1.)
const BOTH:=[-1.,1.]

# Recess the corners and cut the top arris into the stone itself. Keep the
# buried perimeter straight so the contact still fits the paving joint.
static func _course(f:Forge,foot:Vector3,size:Vector2,lo:float,hi:float,cut:float,tread:=false,corner:=0.)->void:
	var half:=Vector3(size.x,0.,size.y)*.5
	var rim:=PackedVector3Array()
	var shoulder:=PackedVector3Array()
	var lip:=PackedVector3Array()
	var seed:=size.x*37.+hi*61.+foot.x
	for j in 4:
		var normal:=Z.rotated(Y,j*PI*.5)
		var along:=Y.cross(normal)
		var edge:=normal*absf(normal.dot(half))
		var span:=absf(along.dot(half))
		var l:=-span+corner+cut*(1.67+.64*sin(seed+j*4.))
		var r:=span-corner-cut*(1.72+.48*cos(seed+j*3.))
		var stops:=[l,r]
		var chip:=minf(cut,.012)
		var damaged:=size.x>.45 and (j==0 or j==1)
		var notch:=lerpf(l+chip*3.,r-chip*3.,.5+.34*sin(seed*3.1+4.*j))
		if damaged:
			# A broken edge loses small flakes of different depths.
			# Vary the loss on the riser independently of the wear on top.
			for d:float in [-2.43,-1.45,-.73,-.39,.11,.45,1.18,1.93]:
				stops.append(notch+chip*d)
		if tread and j==0:stops.append_array([-.47,-.32,-.114,.07,.216,.45])
		stops.sort()
		for t:float in stops:
			var pt:=edge+along*t
			var loss:=1.-smoothstep(.28,1.98,absf(t-notch)/chip) if damaged else 0.
			var grain:=sin(seed+317.*t+j)
			var roundover:=cut*(1.+.11*sin(seed+19.*t+j)+.074*grain)
			var rise:=hi-.0013*(1.+grain)
			if tread and j==0:rise-=.009*(1.-smoothstep(.05,.5,absf(t)))
			rim.append(foot+pt+Y*lo)
			var drop:=loss*chip*(.75+.43*grain)
			var inset:=loss*chip*(.43+.23*cos(t*431.))
			shoulder.append(foot+pt-normal*inset*.46+Y*(rise-roundover-drop))
			lip.append(foot+pt-normal*(roundover*.81+inset)+Y*(rise-.33*drop))
	for j in rim.size():
		var k:=(j+1)%rim.size()
		var out:=Y.cross(rim[j]-rim[k]).normalized()
		Gothic._face(f,rim[j],rim[k],shoulder[k],shoulder[j],out)
		Gothic._face(f,shoulder[j],shoulder[k],lip[k],lip[j],out+Y)
		if not tread:Gothic._tri(f,foot+Y*hi,lip[j],lip[k],Y)
		if lo>.12:Gothic._tri(f,foot+Y*lo,rim[k],rim[j],-Y)
	if tread:
		# A long tread is concave across the chipped nose. A fan from
		# its centre would overlap at the narrow returns of the break.
		var outline:=PackedVector2Array()
		for v in lip:outline.append(Vector2(v.x,v.z))
		var top:=Geometry2D.triangulate_polygon(outline)
		for i in range(0,top.size(),3):
			Gothic._tri(f,lip[top[i]],lip[top[i+1]],lip[top[i+2]],Y)

# The bed projects just beyond the rising courses. Its measured perimeter
# drives both the plinth mesh and the ground receiver.
static func _shoe(f:Forge,foot:Vector3,size:Vector2,top:float)->void:
	var cut:=clampf(size.x*.024,.007,.016)
	f.pivot=LIMESTONE
	_course(f,foot,size,.106,.184,cut*.68)
	f.pivot=Gothic.SHADE
	var seam:=size-Vector2.ONE*cut*4.95
	f.box(foot+Y*.188,Vector3(seam.x,.017,seam.y))
	f.pivot=LIMESTONE
	_course(f,foot,size-Vector2.ONE*cut*2.6,.192,top,cut)

static func shoe(b:Batch,key:String,p:Vector3,frame:Basis,size:Vector2,top:float)->void:
	if not b.palette.meshes.has(key):
		Gothic._material(b)
		var f:=Forge.new()
		_shoe(f,Vector3.ZERO,size,top)
		var full:=f._idx
		f._idx=PackedInt32Array()
		f.pivot=Gothic.ASHLAR
		f.box(Y*(top+.106)*.5,Vector3(size.x,top-.106,size.y))
		var middle:=f._idx
		f._idx=full
		b.palette.meshes[key]=Relief._seal(f,{.035:middle})
	b.part(key,p,Vector3.ONE,Color.WHITE,"coped",frame)
	b.footprint(p+Y*.12,size.x+.44,size.y+.44,.67,.12,atan2(frame.z.x,frame.z.z),size)

# Use a complete fillet below each shaft. A bare open cone cuts holes
# into the rim when viewed looking down or up from street level.
static func _stone_base(f:Forge,width:float,height:float)->void:
	var pad:=Vector2.ONE*width
	f.pivot=LIMESTONE
	_course(f,Vector3.ZERO,pad,.106,.217,.011)
	_course(f,Vector3.ZERO,pad-Vector2.ONE*.043,.212,height,.029,false,width*.176)
	var scale:=width/.681
	f.pivot=Vector2(2.,2.)
	f.at=Transform3D(Basis.from_scale(Vector3(scale,1.,scale)),Y*height)
	f.turned(Vector3.ZERO,[Vector2(.282,-.003),Vector2(.287,.013),Vector2(.283,.02),
		Vector2(.307,.028),Vector2(.315,.044),Vector2(.314,.061),Vector2(.306,.073),
		Vector2(.281,.083),Vector2(.274,.096),Vector2(.158,.096)],20)
	f.at=Transform3D.IDENTITY

static func _shaft_bundle(f:Forge,radius:float,start:float,end:float)->void:
	for j in 8:
		f.pivot=Vector2(2.,3.+j)
		var at:=Z.rotated(Y,TAU*j/8.)*radius
		f.turned(at,[Vector2(.064,start-.036),Vector2(.091,start-.014),Vector2(.087,start+.005),
			Vector2(.072,start+.016),Vector2(.076,start+.042),
			Vector2(.083,start+.05),Vector2(.08,start+.066),
			Vector2(.068,start+.073),Vector2(.066,end-.055),Vector2(.084,end+.006)],8)

static func _iron_base(f:Forge)->void:
	_shoe(f,Vector3.ZERO,Vector2.ONE*.681,.393)
	f.pivot=Gothic.LEAD
	f.rod(Y*.389,Y*.402,.285,.284,20)
	f.pivot=METAL
	f.turned(Vector3.ZERO,[Vector2(.27,.399),Vector2(.292,.401),Vector2(.293,.411),Vector2(.29,.443),
		Vector2(.283,.45),Vector2(.219,.45),Vector2(.21,.459),Vector2(.206,.497),
		Vector2(.198,.519),Vector2(.151,.553),Vector2(.146,.589),Vector2(.134,.644),Vector2(.122,.648)],20)
	for j in 6:
		var out:=Z.rotated(Y,TAU*j/6.)
		var stud:=out*.249
		var rib:=out.rotated(Y,PI/6.)
		f.pivot=Gothic.LEAD
		f.rod(stud+Y*.448,stud+Y*.457,.031,.03,10)
		f.pivot=METAL
		f.rod(stud+Y*.456,stud+Y*.479,.021,.02,6)
		f.rod(stud+Y*.478,stud+Y*.486,.011,.01,7)
		f.rod(rib*.258+Y*.437,rib*.138+Y*.576,.021,.012,6)
	f.pivot=Gothic.BRONZE
	f.turned(Vector3.ZERO,[Vector2(.141,.565),Vector2(.16,.571),Vector2(.161,.586),
		Vector2(.133,.598)],16)

static func quoin(b:Batch,p:Vector3,lod:int)->void:
	Gothic._material(b)
	if not b.palette.meshes.has("porch_respond"):b.palette.meshes.porch_respond=_column(true,true)
	b.part("porch_respond",p,Vector3.ONE,Color.WHITE,"coped")
	b.solid(p+Y*1.913,Vector3(.64,3.62,.64))
	if lod==0:b.footprint(p+Y*.12,1.43,1.43,.81,.09,0.,Vector2.ONE*.786)

static func portico(b:Batch,p:Vector3,frame:Basis,length:float,inset:float,lod:int,seed:int)->void:
	var span:=length-.22
	var count:=maxi(3,roundi(span/(4.88 if seed&16 else 6.12)))
	var pitch:=span/count
	var stone:=(seed>>6)%3==0
	var start:=p-frame.x*span*.5-frame.z*.11
	# From across the district retain the shadow line and rhythm of the
	# posts in the existing cornice batch. Castings are subpixel here.
	if lod>=2:
		for i in count+1:
			var width:=.64 if stone or i==0 or i==count else .29
			b.box(start+frame.x*pitch*i+Y*1.94,Vector3(width,3.73,width),Color("584d42"),"stone")
		b.part("box",p+Y*3.52-frame.z*.11,Vector3(length,.62,.48),Color("514538"),"stone",frame)
		return
	Gothic._material(b)
	var name:=("stone_loggia" if stone else "iron_loggia")+str(lod)
	if not b.palette.meshes.has(name):
		b.palette.meshes[name]=_arch(stone,lod)
	for i in count:
		var at:=start+frame.x*pitch*i
		b.part(name,at+frame.x*pitch*.5,Vector3(pitch/5.,1.,1.),Color.WHITE,"coped",frame)
		if i==0:continue
		var r:=.306 if stone else .163
		var pier:="ashlar_pier" if stone else "iron_pier"
		if not b.palette.meshes.has(pier):b.palette.meshes[pier]=_column(stone)
		b.part(pier,at,Vector3.ONE,Color.WHITE,"coped",frame)
		b.solid(at+Y*1.91,Vector3(r*2.,3.64,r*2.))
		if lod>0:continue
		b.footprint(at+Y*.12,1.28,1.28,.77,.09,atan2(frame.z.x,frame.z.z),Vector2.ONE*.681)
		b.part("box",at+Y*3.64-frame.z*inset*.5,Vector3(.223,.36,inset),Color("483a32"),"wood",frame)
		b.part("box",at+Y*3.45-frame.z*inset*.5,Vector3(.267,.086,inset),Color("453d36"),"iron",frame)

static func _column(stone:bool,respond:=false)->ArrayMesh:
	var f:=Forge.new()
	_column_detail(f,stone,respond,true)
	var full:=f._idx
	f._idx=PackedInt32Array()
	_column_detail(f,stone,respond,false)
	var middle:=f._idx
	f._idx=full
	return Relief._seal(f,{.043:middle})

static func _column_detail(f:Forge,stone:bool,respond:bool,fine:bool)->void:
	var width:=.786 if respond else .681
	var top:=.454 if respond else .393
	var spring:=2.813 if respond else 2.221
	var r:=.263 if respond else .218
	if not fine:
		f.pivot=Gothic.TRIM
		f.box(Y*(top+.106)*.5,Vector3(width,top-.106,width))
	elif stone:
		_stone_base(f,width,top)
		_shaft_bundle(f,r,top+.092,spring)
	else:_iron_base(f)
	# The enclosed core rises into the capital. The fine shafts meet the
	# lower torus and the cap, so the underside of each moulding is solid.
	f.pivot=Gothic.ASHLAR if stone else METAL
	var neck:=(r+.018 if fine else r+.062) if stone else .131
	if not fine:f.rod(Y*(top-.004),Y*.539,.314,neck+.031,10)
	f.turned(Vector3.ZERO,[Vector2(neck,top),Vector2(neck,spring-.038),
		Vector2(.369 if respond else .298,spring+.126),
		Vector2(.378 if respond else .307,3.624 if respond else 2.482)],12)
	f.pivot=Gothic.TRIM if stone else Gothic.BRONZE
	var edge:=.383 if respond else (.316 if stone else .204)
	f.rod(Y*(spring-.008),Y*(spring+.072),edge,edge+.011,12)
	if not stone:
		f.turned(Vector3.ZERO,[Vector2(.127,.778),Vector2(.156,.79),
			Vector2(.16,.813),Vector2(.146,.824),Vector2(.127,.827)],16)
	f.pivot=Gothic.TRIM
	if respond:
		f.rod(Y*3.526,Y*3.612,.388,.401,12)
		f.box(Y*3.711,Vector3(.924,.214,.924))
	else:f.box(Y*2.53,Vector3(.774,.143,.76))

static func _arch(stone:bool,tier:int)->ArrayMesh:
	var f:=Forge.new()
	if tier>0:
		_arch_detail(f,stone,false)
		return Relief._seal(f)
	_arch_detail(f,stone,true)
	var full:=f._idx
	f._idx=PackedInt32Array()
	_arch_detail(f,stone,false)
	var middle:=f._idx
	f._idx=full
	return Relief._seal(f,{.044:middle})

static func _arch_detail(f:Forge,stone:bool,fine:bool)->void:
	f.pivot=Gothic.DARK if stone else METAL
	f.box(Y*3.64,Vector3(5.,.337,.647))
	var count:=12 if fine else 7
	for s:float in BOTH:
		var pi:=X*(s*2.5)
		var previous:=pi+Y*2.51
		for j in range(1,count+1):
			var t:=j*PI/(2.*count)
			var lip:=pi*cos(t)+Y*(2.51+.895*sin(t)+.096*pow(1.-cos(t),6.))
			var outer:=lip+Y*(.181+.115*cos(t))
			var heel:=previous+Y*(.181+.115*cos(t-PI/(2.*count)))
			f.pivot=Gothic.ASHLAR if stone else METAL
			var front:=Z*.271
			Gothic._band(f,previous+front,lip+front,outer+front,heel+front,.55)
			if stone:
				f.pivot=Gothic.DARK
				Gothic._band(f,heel,outer,X*lip.x+Y*3.65,X*previous.x+Y*3.65,.235)
			elif fine:
				f.pivot=Gothic.BRONZE
				f.rod(previous+front,lip+front,.027,.025,5,false)
			previous=lip
		if fine and not stone:
			for j in range(3):
				var r:=.274-.084*j
				var point:=pi-X*s*float([.303,.796,1.156][j])+Y*(3.493-r)
				f.pivot=METAL
				f.ring(point,Z,r,.045,14,4)
				f.pivot=Gothic.BRONZE
				f.ring(point+Z*.035,Z,r*.64,.019,12,4)
				f.rod(point-Y*r,point+Y*r,.019,.019,5,false)
		f.pivot=Gothic.TRIM if stone else METAL
		f.box(pi-X*s*.086+Y*3.094,Vector3(.176,1.15,.391))
	f.pivot=Gothic.TRIM if stone else Gothic.BRONZE
	f.box(Y*3.543+Z*.282,Vector3(.261,.379,.191))

# The end display faces have independent tangents so reflections slide
# around the bow as the player passes the shop on an oblique line.
static func _outline(curved:bool)->PackedVector3Array:
	if not curved:
		return PackedVector3Array([Vector3(-1.357,0,.096),Vector3(-.873,0,1.076),
			Vector3(.873,0,1.076),Vector3(1.357,0,.096)])
	var points:=PackedVector3Array()
	for i in 7:
		var a:=(i-3)*PI/6.
		points.append(Vector3(1.372*sin(a),0,.096+1.172*cos(a)))
	return points

static func _bay(curved:bool,fine:bool)->ArrayMesh:
	var f:=Forge.new()
	_bay_detail(f,curved,fine)
	if not fine:return Relief._seal(f)
	# At an oblique distance keep the canted silhouette and rain cap,
	# shedding the cast beads and mortises without a second draw call.
	var full:=f._idx
	f._idx=PackedInt32Array()
	_bay_detail(f,curved,false)
	var middle:=f._idx
	f._idx=full
	return Relief._seal(f,{.057:middle})

# Offset the outline at each joint along the angle bisector. The full
# depth of each return then meets its neighbour without a wedge of air.
static func _mitre(outline:PackedVector3Array,i:int)->Vector3:
	var end:=outline.size()-1
	var a:=maxi(0,i-1)
	var b:=mini(i,end-1)
	var first:=outline[a].direction_to(outline[a+1]).cross(Y)
	var second:=outline[b].direction_to(outline[b+1]).cross(Y)
	return (first+second)/(1.+first.dot(second))

const BED_FRONT:=.074
const BED_BACK:=-.164
static func _bay_bed(f:Forge,outline:PackedVector3Array)->void:
	var profile:=[Vector2(BED_FRONT,.106),Vector2(BED_FRONT,.175),Vector2(.066,.184),
		Vector2(.049,.184),Vector2(.049,.193),Vector2(.057,.193),Vector2(.057,.306),
		Vector2(.046,.329),Vector2(BED_BACK,.329),Vector2(BED_BACK,.106)]
	for i in outline.size()-1:
		var a:=outline[i]
		var b:=outline[i+1]
		var left:=_mitre(outline,i)
		var right:=_mitre(outline,i+1)
		var out:=a.direction_to(b).cross(Y)
		for j in profile.size()-1:
			var u:Vector2=profile[j]
			var v:Vector2=profile[j+1]
			var normal:=out*(v.y-u.y)+Y*(u.x-v.x)
			f.pivot=Gothic.SHADE if j==3 else LIMESTONE
			Gothic._face(f,a+left*u.x+Y*u.y,b+right*u.x+Y*u.y,
				b+right*v.x+Y*v.y,a+left*v.x+Y*v.y,normal)

static func _bay_detail(f:Forge,curved:bool,fine:bool)->void:
	var outline:=_outline(curved)
	if fine:_bay_bed(f,outline)
	for j in outline.size()-1:
		var a:=outline[j]
		var b:=outline[j+1]
		var centre:=(a+b)*.5
		var along:=a.direction_to(b)
		var out:=along.cross(Y)
		var frame:=Basis(along,Y,out)
		var width:=a.distance_to(b)
		# The masonry plinth, recessed field and sill follow the real
		# polygon footprint, including both sloping shop returns.
		if not fine:
			f.pivot=Gothic.ASHLAR
			f.box(centre+Y*.222-out*.056,Vector3(width+.023,.218,.219),frame)
		f.pivot=OAK
		f.box(centre+Y*.516-out*.067,Vector3(width+.055,.41,.138),frame)
		f.pivot=Gothic.TRIM
		f.box(centre+Y*.741,Vector3(width+.083,.132,.211),frame)
		f.pivot=METAL
		f.box(centre+Y*.835,Vector3(width+.033,.09,.114),frame)
		f.box(centre+Y*2.868,Vector3(width+.039,.151,.153),frame)
		f.pivot=Gothic.COPPER
		var e1:=Vector3(a.x*1.049,2.887,a.z*1.134)
		var e2:=Vector3(b.x*1.049,2.887,b.z*1.134)
		var cap1:=Vector3(a.x*.94,3.252,.073)
		var cap2:=Vector3(b.x*.94,3.252,.073)
		Gothic._face(f,e1,e2,cap2,cap1,Y)
		f.pivot=Gothic.SHADE
		Gothic._face(f,e1,e2,cap2,cap1,-Y)
		Gothic._tri(f,Y*.774+Z*.079,a+Y*.774,b+Y*.774,Y)
		f.pivot=Gothic.LEAD
		f.rod(e1,e2,.052,.052,6,false)
		if not fine:continue
		f.rod(e1,cap1,.032,.036,6,false)
		f.pivot=METAL
		var pieces:=maxi(1,roundi(width/.62))
		for i in pieces:
			var mid:=a.lerp(b,(i+.5)/pieces)
			var rail:=width/pieces
			f.box(mid+out*.013+Y*.506,Vector3(rail-.094,.307,.052),frame)
			f.pivot=OAK
			f.box(mid+out*.04+Y*.511,Vector3(rail-.174,.225,.031),frame)
			f.pivot=METAL
			if i>0:
				var base:=a.lerp(b,float(i)/pieces)
				f.box(base+Y*1.85,Vector3(.038,2.07,.063),frame)
		for y:float in [1.671,2.524]:
			f.box(centre+Y*y,Vector3(width+.042,.059,.072),frame)
			f.pivot=Gothic.BRONZE
			f.box(centre+Y*(y+.021)+out*.043,Vector3(width,.019,.026),frame)
			f.pivot=METAL
		if j==0 or j==outline.size()-2:
			var wall:=a if j==0 else b
			var lip:=e2 if j==0 else e1
			var last:=wall+Y*2.13
			for k in range(1,8):
				var t:=PI*k/14.
				var pt:=wall.lerp(lip-Y*lip.y,1.-cos(t))+Y*(2.13+.75*sin(t))
				f.rod(last,pt,.04,.04,6,false)
				last=pt
	for p in outline:
		f.pivot=METAL
		f.rod(p+Y*.735,p+Y*2.925,.059,.048,7,false)
		f.pivot=Gothic.ASHLAR
		f.rod(p+Y*.296,p+Y*.721,.086,.105,7,false)
		if not fine:continue
		f.pivot=Gothic.BRONZE
		for y:float in [.883,2.654,2.753]:
			f.rod(p+Y*y,p+Y*(y+.061),.078,.071,7,false)
		f.pivot=Gothic.TRIM
		f.turned(p,[Vector2(.076,.412),Vector2(.114,.517),Vector2(.098,.552),
			Vector2(.127,.585),Vector2(.152,.637),Vector2(.138,.703)],8)

static func _rounded(seed:int,slot:int)->bool:
	return ((seed>>9)%2==0)==(slot==0)

static func display(b:Batch,p:Vector3,frame:Basis,bay:float,seed:int,slot:int,lod:int)->void:
	Gothic._material(b)
	var curved:=_rounded(seed,slot)
	var key:=("bow_display" if curved else "canted_display")+str(lod)
	if not b.palette.meshes.has(key):b.palette.meshes[key]=_bay(curved,lod==0)
	b.part(key,p,Vector3(bay/3.25,1.,1.),Color.WHITE,"coped",frame)
	if lod!=0:return
	var depth:=1.268 if curved else 1.076
	b.solid_basis(p+Y*1.49+frame.z*depth*.5,Vector3(bay*.684,2.81,depth),frame)
	# Each sloping facet has its own normal after the bay has stretched.
	# Use the perpendicular depth of the transformed bed at that face.
	var outline:=_outline(curved)
	var scale:=Vector3(bay/3.25,1.,1.)
	for j in outline.size()-1:
		var a:=frame*(outline[j]*scale)
		var c:=frame*(outline[j+1]*scale)
		var out:=a.direction_to(c).cross(Y)
		var span:=a.distance_to(c)
		var stretch:=scale.x*outline[j].distance_to(outline[j+1])/span
		var seat:=p+(a+c)*.5+out*((BED_FRONT+BED_BACK)*.5*stretch)
		var support:=Vector2(span,(BED_FRONT-BED_BACK)*stretch)
		b.footprint(seat+Y*.12,span+.57,support.y+.55,.61,.09,atan2(out.x,out.z),support)

static func stock(b:Batch,shops:Shops,p:Vector3,frame:Basis,bay:float,seed:int,slot:int)->void:
	var curved:=_rounded(seed,slot)
	var outline:=_outline(curved)
	for j in outline.size()-1:
		var a:=p+frame*Vector3(outline[j].x*bay/3.25,0.,outline[j].z)
		var c:=p+frame*Vector3(outline[j+1].x*bay/3.25,0.,outline[j+1].z)
		var along:=a.direction_to(c)
		var out:=along.cross(Y)
		b.part("pane",(a+c)*.5+Y*1.827-out*.021,Vector3(a.distance_to(c),2.012,1.),Color.WHITE,"watchglass",Basis(along,Y,out))
	# Real trade inventory with a separate layer of reflected glass.
	var trade:int=Shops.TRADES[seed%Shops.TRADES.size()]
	var shelf:=p+frame.z*(.392 if curved else .443)
	shops._reserve(b,shelf+Y*.821,frame,bay*.804,trade,seed+slot,1.,false)
	shops._reserve(b,shelf+Y*1.66,frame,bay*.804,trade,seed+slot+1,1.,false,true)
	var lamp:=shelf+frame.z*.24+Y*2.651
	b.part("box",lamp,Vector3(bay*.5,.041,.129),Color("eca256"),"glow",frame)
	b.part("box",lamp+Y*.09,Vector3(bay*.55,.161,.237),Color("57473c"),"brass",frame)

# Narrow utility doors sit on the service windows' own grid. The tread
# is shallow enough to leave two-way clearance through the smallest lane.
static func service(street,b:Batch,p:Vector3,frame:Basis,width:float,seed:int,street_end:float)->void:
	Gothic._material(b)
	if not b.palette.meshes.has("postern"):b.palette.meshes.postern=_postern()
	var cell:=maxi(roundi(width/4.16),3)
	var gap:=width/cell
	var offset:=1 if (seed>>12)%3 else 2
	var door:=p-frame.x*street_end*(width*.5-gap*(offset+.5))
	preload("foundation.gd").bed(b,p,frame,width,(door-p).dot(frame.x))
	b.part("postern",door,Vector3.ONE,Color.WHITE,"coped",frame)
	b.solid_basis(door+Y*.288+frame.z*.199,Vector3(1.94,.354,.439),frame)
	var yaw:=atan2(frame.z.x,frame.z.z)
	b.footprint(door+Y*.12+frame.z*.256,2.78,1.21,.76,.055,yaw,Vector2(1.991,.593))
	for i in cell:
		var seat:=p+frame.x*gap*(i+.5-cell*.5)
		if seat.distance_squared_to(door)<.5:continue
		if (seed+i)%3!=1:
			b.part("box",seat+Y*1.147+frame.z*.044,Vector3(1.717,.119,.242),Color("6a6152"),"stone",frame)
		if i%3:continue
		var grate:=seat+Y*.771+frame.z*.04
		b.part("formed",grate,Vector3(.932,.417,.096),Color("272321"),"iron",frame)
		for j in 4:
			b.part("box",grate+frame.z*.054+Y*(j-1.5)*.077,Vector3(.814,.041,.041),Color("645347"),"iron",frame)
	if (seed%3==0 and street_end>0.) or (seed%3==1 and street_end<0.):return
	var socket:=door+Y*3.516
	var lamp:=socket+frame.z*.692-Y*.736
	if not b.palette.meshes.has("postern_hook"):
		var f:=Forge.new()
		f.pivot=METAL
		f.box(Z*.044-Y*.107,Vector3(.217,.51,.107))
		f.box(Z*.394,Vector3(.062,.064,.693))
		f.rod(Z*.692,Z*.692-Y*.478,.024,.039,8)
		var last:=Vector3(0,-.332,.078)
		for j in range(1,10):
			var t:=j*PI/18.
			var v:=Vector3(0,-.332+.309*sin(t),.078+.588*(1.-cos(t)))
			f.rod(last,v,.024,.024,6,false)
			last=v
		f.pivot=Gothic.BRONZE
		for s:float in BOTH:
			for k:float in BOTH:
				var pin:=Vector3(s*.069,k*.199-.107,.093)
				f.rod(pin,pin+Z*.027,.023,.017,6)
		f.ring(Vector3(0,-.117,.202),X,.098,.014,14,5)
		for y:float in [.021,-.091,-.377,-.437]:
			f.rod(Z*.692+Y*y,Z*.692+Y*(y+.029),.051,.046,8)
		b.palette.meshes.postern_hook=Relief._seal(f)
	b.part("postern_hook",socket,Vector3.ONE,Color.WHITE,"coped",frame)
	street._lantern(b,lamp,.579)
	preload("gas_pool.gd").sconce(b,lamp,seed,true)

static func pier_lamp(street,b:Batch,base:Vector3,out:Vector3,lod:int)->void:
	const Gas=preload("gas_pool.gd")
	var frame:=Basis(Y.cross(out),Y,out)
	var post:=base+Y*1.741
	var lamp:=post+Y*1.496+out*.84
	if lod>0:
		b.rod(post,post+Y*1.042,.074,Color("393432"),"iron")
		b.rod(post+Y*.961,lamp-Y*.331,.047,Color("393432"),"iron")
		b.globe(lamp,Vector3(.423,.647,.423),street.AMBER,b.gas_line(lamp))
		b.part("lamp_hood",lamp+Y*.359,Vector3(.611,.286,.611),street.IRON,"iron")
		return
	Gothic._material(b)
	if not b.palette.meshes.has("lantern_brace"):
		var f:=Forge.new()
		f.pivot=METAL
		f.box(Y*.019,Vector3(.325,.067,.325))
		f.turned(Vector3.ZERO,[Vector2(.152,.038),Vector2(.147,.107),Vector2(.107,.135),
			Vector2(.074,.219),Vector2(.067,.857),Vector2(.099,.933),
			Vector2(.093,1.042),Vector2(.049,1.072),Vector2(.087,1.144),
			Vector2(.054,1.215),Vector2(.007,1.289)],10)
		f.box(Vector3(0,.981,.415),Vector3(.079,.072,.918))
		f.rod(Vector3(0,1.,.84),Vector3(0,1.204,.84),.049,.075,10,false)
		f.pivot=Gothic.BRONZE
		for y:float in [.163,.292,.802,1.046]:
			f.rod(Y*y,Y*(y+.029),.102,.099,10,false)
		for x:float in BOTH:
			for z:float in BOTH:
				var pin:=Vector3(x*.126,.047,z*.126)
				f.rod(pin,pin+Y*.052,.021,.017,6)
		f.rod(Y*1.088+Z*.84,Y*1.136+Z*.84,.111,.111,12)
		# Leaf scroll and rolled eyes are on the back of the bracket, clear
		# of the light cone. The last upright supports the burner collar.
		f.pivot=METAL
		var last:=Vector3(0,.28,.054)
		for i in range(1,13):
			var t:=i*PI/24.
			var p:=Vector3(0,.28+.678*sin(t),.054+.783*(1.-cos(t)))
			f.rod(last,p,.028,.028,6,false)
			last=p
		for i in 3:
			var r:=float([.145,.072,.043][i])
			var p:=Vector3(0,.946-r,float([.211,.443,.59][i]))
			f.ring(p,X,r,.019,16,5)
			f.pivot=Gothic.BRONZE
			f.rod(p-X*.047,p+X*.047,.033,.031,8)
			f.pivot=METAL
			f.rod(p+Y*r,p-Y*r,.012,.012,5,false)
		b.palette.meshes.lantern_brace=Relief._seal(f)
	b.part("lantern_brace",post,Vector3.ONE,Color.WHITE,"coped",frame)
	street._lantern(b,lamp,.768)
	var light:=Gas.Burner.new()
	light.position=lamp+b.shift
	light.light_color=Color("ffbd7d")
	light.light_energy=1.69 if b.palette.get("gas_shadows",false) else 3.25
	light.light_specular=.81
	light.light_size=.089
	light.light_volumetric_fog_energy=.96
	light.omni_range=10.8
	light.omni_attenuation=1.26
	light.distance_fade_enabled=true
	light.distance_fade_begin=36.
	light.distance_fade_length=22.
	var mouth:=lamp-Y*.412+out*.112
	var shade:=Gas.downlight(b,mouth,light.light_color,8.47)
	if shade:
		shade.spot_range=6.84
		shade.shadow_blur=1.19
		shade.shadow_normal_bias=.102
	Gas.install(b,light,b.gas_line(lamp),shade)

static func _postern()->ArrayMesh:
	var f:=Forge.new()
	f.pivot=Gothic.DARK
	f.box(Y*1.672+Z*.039,Vector3(1.904,2.683,.112))
	# The threshold carries both jambs. A worn tread outside the door
	# falls a little towards its nose and meets the thinner upper step.
	f.pivot=LIMESTONE
	_course(f,Z*.256,Vector2(1.991,.593),.106,.281,.016,true)
	f.pivot=Gothic.SHADE
	f.box(Y*.28+Z*.137,Vector3(1.908,.017,.346))
	f.pivot=LIMESTONE
	_course(f,Z*.139,Vector2(1.967,.356),.285,.433,.011,true)
	f.pivot=Gothic.ASHLAR
	f.box(Y*2.962+Z*.119,Vector3(2.119,.182,.384))
	f.pivot=Gothic.LEAD
	f.box(Y*3.068+Z*.121,Vector3(2.171,.055,.445))
	for side:float in BOTH:
		f.pivot=Gothic.ASHLAR
		f.box(X*side*.841+Y*1.651+Z*.112,Vector3(.236,2.449,.201))
		for j in 7:
			f.box(X*side*.841+Y*(.597+.349*j)+Z*.11,Vector3(.251,.338,.224))
		var panel:=X*side*.356+Z*.117
		f.pivot=OAK
		for j in 6:
			f.box(panel+X*(j-2.5)*.117+Y*1.641,Vector3(.112,2.456,.073))
		f.pivot=Gothic.BRONZE
		f.bevel(panel+Y*.466+Z*.041,Vector3(.691,.058,.014),Basis.IDENTITY,.002)
		f.pivot=METAL
		for i in 3:
			var pin:=panel+Y*.466+X*(i-1)*.291
			f.rod(pin+Z*.046,pin+Z*.054,.008,.006,7)
		for y:float in [.554,1.29,2.598]:
			f.box(panel+Y*y+Z*.044,Vector3(.698,.103,.066))
			for k in [-1.,1.]:
				f.rod(panel+X*k*.259+Y*y+Z*.072,panel+X*k*.259+Y*y+Z*.104,.035,.028,6)
		f.pivot=Gothic.BRONZE
		f.ring(X*.119*side+Y*1.462+Z*.214,Z,.078,.016,10,4)
		f.rod(X*.119*side+Y*1.534+Z*.138,X*.119*side+Y*1.534+Z*.223,.029,.028,7)
	return Relief._seal(f)
