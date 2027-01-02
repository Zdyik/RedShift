extends RefCounted
## Wenjian: swords, altar and their cast fittings share the cliff's opaque batch.
const Forge=preload("res://scripts/relay_forge.gd")
const MOULD=preload("materials/bronze_relief.res")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BRASS:=Color("be914f")
const LIP:=Color("e3ba78")
const BRONZE:=Color("89684b")
const PATINA:=Color("41635c")
const INK:=Color("413731")
const STONE:=Color("9a9486")
const JADE:=Color("acd2c4")
const BLADE:=11
const FORGED:=12
const ASHLAR:=16
const RELIEF:=17
const NEPHRITE:=18
const CHISEL:=19
const GUARD_JADE:=20
const WRAP:=21
const BACKING:=Color("433e39")
const SEAL_RADIUS:=10.05
const SEAL_CORNER:=.41421356 # tan(pi/8)
var f:Forge
var fine:bool
var stamp:Image

func _init(target:Forge,photo:bool):
	f=target
	fine=photo
	# Use the same carved mould and gilded high points as the ritual vessels.
	stamp=Image.create_from_data(64,32,false,Image.FORMAT_RGBA8,
		MOULD.get_data().slice(MOULD.get_mipmap_offset(4),MOULD.get_mipmap_offset(5)))

func _cast(c:Color=BRONZE,r:=.46,m:=.59)->void:
	f.paint(c,r,m,0.,FORGED)

func _jade(intensity:=.46)->void:
	f.paint(JADE,.26,.19,intensity,NEPHRITE)

func build(base:Vector3)->void:
	var saved:=f.at
	f.at=Transform3D(Basis.IDENTITY,base)
	_seal()
	_blade()
	_guard(Y*88.)
	_halo(Y*60.-Z*5.)
	_attendants()
	f.at=saved

# Chunky cast relief visible obliquely, with the full-resolution impression
# placed over the low-frequency height samples. Keep the border bedded.
func _relief(c:Vector3,turn:Basis,w:float,h:float,depth:float)->void:
	var cols:=40 if fine else 16
	var rows:=18 if fine else 8
	var first:=f._pos.size()
	f.paint(BRONZE,.53,.56,0.,RELIEF)
	for j in rows+1:
		var v:=float(j)/rows
		for i in cols+1:
			var u:=float(i)/cols
			var high:=stamp.get_pixel(roundi(u*63.),roundi(v*31.)).a
			var edge:=minf(minf(i,cols-i),minf(j,rows-j))
			var pt:=Vector3((u-.5)*w,(.5-v)*h,minf(1.,edge)*depth*high)
			f._v(c+turn*pt,turn.z,Vector2(u,v),Vector2.ZERO)
			if i and j:
				var k:=f._pos.size()-1
				var a:=k-cols-2
				f._idx.append_array(PackedInt32Array([a,a+1,k-1,k-1,a+1,k]))
	for j in rows+1:
		for i in cols+1:
			var k:=first+j*(cols+1)+i
			var across:=f._pos[k+int(i<cols)]-f._pos[k-int(i>0)]
			var up:=f._pos[k-int(j>0)*(cols+1)]-f._pos[k+int(j<rows)*(cols+1)]
			f._nor[k]=across.cross(up).normalized()

# Sweep a tapered casting along an ink stroke. XY and the half width are
# interpolated together so curled tips retain a fine edge in silhouette.
func _stroke(c:Vector3,plane:Basis,points:Array,depth:=1.,steps:=4,sides:=7)->void:
	var path:=PackedVector3Array()
	for i in points.size()-1:
		var p:Vector3=points[i]
		for j in steps:
			path.append(p.cubic_interpolate(points[i+1],points[maxi(i-1,0)],points[mini(i+2,points.size()-1)],float(j)/steps))
	path.append(points[-1])
	var arc:=0.
	for i in path.size():
		var a:=path[maxi(0,i-1)]
		var b:=path[mini(i+1,path.size()-1)]
		var t:=plane.x*(b.x-a.x)+plane.y*(b.y-a.y)
		var slope:=(b.z-a.z)/maxf(t.length(),.001)
		t=t.normalized()
		var u:=plane.z.cross(t)
		var v:=path[i]
		var p:=c+plane.x*v.x+plane.y*v.y
		var radius:=maxf(.009,v.z)
		var k:=f._pos.size()
		if i:arc+=v.distance_to(a)
		for j in sides:
			var angle:=j*TAU/sides
			var r:=u*cos(angle)+plane.z*depth*sin(angle)
			var n:=u*cos(angle)+plane.z*sin(angle)/depth-t*slope
			f._v(p+r*radius,n.normalized(),Vector2(arc,angle*radius),Vector2.ZERO)
			if i:
				var x:=k+j
				var y:=k+(j+1)%sides
				f._idx.append_array(PackedInt32Array([x-sides,x,y-sides,y-sides,x,y]))
		# Exposed ends (engraved curls, gold wire) need a finished end face.
		if i==0 or i==path.size()-1:
			var hub:=f._pos.size()
			f._v(p,t*(-1. if i==0 else 1.),Vector2(arc,0.),Vector2.ZERO)
			for j in sides:
				var x:=k+j
				var y:=k+(j+1)%sides
				f._idx.append_array(PackedInt32Array([hub,x,y] if i==0 else [hub,y,x]))

# Each line is an apothem and height. Flat-sided steps have their own
# chamfers and throats; no smoothed cylinder normals on straight wall faces.
func _course(profile:Array,col:Color,metal:=false)->void:
	if metal:_cast(col)
	else:f.paint(col,.78,.01,0.,ASHLAR)
	for i in 8:
		var b:=Basis(Y,TAU*i/8.)
		for j in profile.size()-1:
			var p:Vector2=profile[j]
			var q:Vector2=profile[j+1]
			var n:=(b.z*(q.y-p.y)+Y*(p.x-q.x)).normalized()
			var k:=f._pos.size()
			for pair:Vector2 in [p,q]:
				for side:float in [-1,1]:
					var u:=pair.x*SEAL_CORNER*side
					f._v(b*Vector3(u,pair.y,pair.x),n,Vector2(u,pair.y),Vector2.ZERO)
			f._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))

func _seal()->void:
	_course([Vector2(SEAL_RADIUS,-.04),Vector2(SEAL_RADIUS,.22),Vector2(9.98,.29),
		Vector2(9.79,.29),Vector2(9.79,.48),Vector2(9.74,.53),Vector2(9.48,.53),
		Vector2(9.4,.61),Vector2(9.4,.84),Vector2(9.26,.91),Vector2(8.83,.91)],STONE)
	_course([Vector2(8.83,.91),Vector2(8.83,3.12)],Color("67645e"))
	_course([Vector2(8.83,3.12),Vector2(9.33,3.26),Vector2(9.46,3.42),Vector2(9.46,3.64),
		Vector2(9.39,3.71),Vector2(9.04,3.71),Vector2(9.04,3.82),Vector2(8.95,3.93),
		Vector2(8.62,3.93),Vector2(8.53,4.02),Vector2(8.53,4.34),Vector2(8.47,4.4),
		Vector2(.04,4.4)],STONE)
	for h:float in [.74,3.52,4.18]:
		var r:=9.45 if h<3.6 else 8.59
		_course([Vector2(r-.12,h-.096),Vector2(r,h-.066),Vector2(r,h+.056),Vector2(r-.12,h+.09)],BRONZE,true)
	for i in 8:
		var b:=Basis(Y,TAU*i/8.)
		var panel:=b.z*8.91+Y*2.03
		_cast(INK)
		f.bevel(panel,Vector3(5.91,2.14,.28),b,.084)
		_relief(panel+b.z*.146,b,5.72,1.95,.071)
		for signum:float in [-1,1]:
			var p:=panel+b.z*.17+Y*signum*.99
			_cast(BRASS)
			f.rod(p-b.x*2.94,p+b.x*2.94,.059,.059,8)
			if fine:
				for j in 13:
					var bolt:=p+b.x*(j-6)*.448
					f.rod(bolt,bolt+b.z*.119,.072,.049,8)
		var corner:=Basis(Y,(i+.5)*TAU/8.)
		var flank:=corner.z*9.68
		f.paint(STONE,.77,.0,0.,ASHLAR)
		f.bevel(flank+Y*2.,Vector3(1.37,2.16,.68),corner,.113)
		for h:float in [1.12,2.96]:
			f.bevel(flank+Y*h,Vector3(1.65,.37,.84),corner,.053)
		_cast(PATINA)
		f.bevel(flank+Y*2.+corner.z*.352,Vector3(.83,1.56,.219),corner,.099)
		_cast(BRASS)
		f.ring(flank+Y*1.91+corner.z*.593,corner.z,.42,.077,24,7)
		f.rod(flank+Y*2.34+corner.z*.45,flank+Y*2.34+corner.z*.73,.219,.147,8)
		# A ring of upward-turning bronze petals cradles the blade socket.
		var axis:=Basis(b.x,Y,b.z)
		_cast(BRONZE)
		_stroke(Y*4.17+b.z*4.48,axis,[Vector3(-2.08,.0,.47),Vector3(-1.,.61,.47),
			Vector3(0.,1.11,.86),Vector3(1.,.61,.47),Vector3(2.08,.0,.47)],1.24)
		_cast(BRASS)
		_stroke(Y*4.78+b.z*4.53,axis,[Vector3(-1.94,-.08,.05),Vector3(-1.,.45,.119),
			Vector3(.0,1.29,.13),Vector3(1.,.45,.119),Vector3(1.94,-.08,.05)],1.45)
	_cast(INK)
	f.rod(Y*4.36,Y*5.46,4.94,4.24,16)
	_cast(BRASS)
	f.ring(Y*5.46,Y,4.11,.19,48,8)

# The axial recess, ridgeline and both honing angles each have a separate
# normal. Width/depth change together to keep a keen edge near the seal.
func _facet(a:Vector3,b:Vector3,c:Vector3,d:Vector3,outward:Vector3,lo:=Vector2.ZERO,hi:=Vector2.ONE)->void:
	var k:=f._pos.size()
	var n:=(c-a).cross(d-b).normalized()
	var flip:=n.dot(outward)<0.
	if flip:n=-n
	f._v(a,n,lo,Vector2.ZERO)
	f._v(b,n,Vector2(hi.x,lo.y),Vector2.ZERO)
	f._v(c,n,hi,Vector2.ZERO)
	f._v(d,n,Vector2(lo.x,hi.y),Vector2.ZERO)
	if flip:f._idx.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))
	else:f._idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))

func _blade(satellite:=false)->void:
	const SECTION:=[Vector2(0.,.862),Vector2(.024,.862),Vector2(.049,.985),Vector2(.071,1.),
		Vector2(.218,.824),Vector2(.692,.573),Vector2(.806,.465),Vector2(.85,.405),
		Vector2(.96,.136),Vector2(1.,0.)]
	const TONES:=[Color("121c26"),Color("697a89"),Color("b7c8d4"),Color("556880"),
		Color("2d3b4d"),Color("435465"),Color("192937"),Color("aebdca"),Color("e2e6e4")]
	# Stations are half-width, elevation, half-thickness. The main sword is
	# set in stone, while the lesser swords need a complete point in the air.
	var stations:=[Vector3(4.31,0.,1.49),Vector3(5.68,54.,2.07),
		Vector3(6.09,76.,2.22),Vector3(6.68,82.,2.48),Vector3(6.68,87.,2.48)]
	var profile:=SECTION
	if satellite:
		stations=[Vector3(.055,0.,.025),Vector3(3.81,15.,1.48),Vector3(6.68,87.,2.48)]
		profile=[SECTION[0],SECTION[3],SECTION[4],SECTION[7],SECTION[9]]
	for s:float in [-1.,1.]:
		for face:float in [-1.,1.]:
			for j in profile.size()-1:
				var u:Vector2=profile[j]
				var v:Vector2=profile[j+1]
				var tone:int=[2,3,4,8][j] if satellite else j
				f.paint(TONES[tone],.31,.79,0.,BLADE)
				var a:=Vector3(u.x*s,1.,u.y*face)
				var b:=Vector3(v.x*s,1.,v.y*face)
				for row in stations.size()-1:
					var p:Vector3=stations[row]
					var q:Vector3=stations[row+1]
					_facet(a*p,b*p,b*q,a*q,face*Z,Vector2(a.x,p.y),Vector2(b.x,q.y))

# Extrude a closed silhouette with a real burnished bevel on both faces.
# The wing plates overlap only at their tenons. The sky and the halo remain
# visible through the two open mortises from either side of the cliff.
func _plate(c:Vector3,outline:Array,depth:float,lip:float,colour:Color,trim:Color=LIP)->void:
	var path:=PackedVector2Array(outline)
	if Geometry2D.is_polygon_clockwise(path):path.reverse()
	var edge:=PackedVector3Array()
	var face:=PackedVector3Array()
	var inset:=PackedVector2Array()
	var count:=path.size()
	for i in count:
		var a:=path[i]-path[i-1]
		var b:=path[(i+1)%count]-path[i]
		var mitre:=(a.normalized()+b.normalized()).orthogonal()
		mitre=(mitre*lip/maxf(.05,1.+a.normalized().dot(b.normalized()))).limit_length(.44*minf(a.length(),b.length()))
		edge.append(c+Vector3(path[i].x,path[i].y,0.))
		inset.append(path[i]-mitre)
		face.append(edge[i]-Vector3(mitre.x,mitre.y,0.))
	var tris:=Geometry2D.triangulate_polygon(inset)
	assert(not tris.is_empty(),"Invalid sword plate")
	var wall:=Z*(depth-lip)
	_cast(colour,.44,.58)
	for i in count:
		var outward:=(edge[i]-edge[i-1]).cross(Z)
		_facet(edge[i-1]-wall,edge[i]-wall,edge[i]+wall,edge[i-1]+wall,outward)
	for side:float in [-1.,1.]:
		var front:=Z*side
		var origin:=f._pos.size()
		f.paint(colour,.39,.67,0.,CHISEL)
		for i in count:
			f._v(face[i]+front*depth,front,inset[i],Vector2.ZERO)
		for i in range(0,tris.size(),3):
			var x:=origin+tris[i]
			var y:=origin+tris[i+1]
			var z:=origin+tris[i+2]
			f._idx.append_array(PackedInt32Array([x,z,y] if side>0. else [x,y,z]))
		_cast(trim,.28,.74)
		for i in count:
			_facet(edge[i-1]+wall*side,edge[i]+wall*side,face[i]+front*depth,face[i-1]+front*depth,front)

# Broken square spirals are separately cast lines, standing just proud
# of the field. Reverse the plate as well as the wire at the back.
func _wire(c:Vector3,path:Array,r:=.107)->void:
	var ink:=[]
	for p:Vector2 in path:
		ink.append(Vector3(p.x,p.y,r))
	_cast(Color("d5ad6b"),.29,.76)
	for side:float in [-1.,1.]:
		_stroke(Vector3(c.x,c.y,side*c.z),Basis.IDENTITY,ink,.68,1,6)

func _wing(c:Vector3,satellite:bool)->void:
	const BACK:=Color("403c38")
	const RIM:=Color("c69b60")
	# Twin swept tips with an undercut step at the root and two bridging
	# posts. Stagger the casting depths so the tenons read at a low angle.
	_plate(c,[Vector2(2.,-1.3),Vector2(2.,1.83),Vector2(8.05,1.83),
		Vector2(8.64,2.23),Vector2(9.08,4.29),Vector2(13.4,4.31),Vector2(17.72,4.69),
		Vector2(20.55,5.18),Vector2(23.06,6.04),Vector2(25.56,7.42),Vector2(28.62,10.5),
		Vector2(27.55,7.92),Vector2(25.73,5.5),Vector2(23.42,3.57),Vector2(20.91,2.32),
		Vector2(17.93,1.53),Vector2(14.,1.14),Vector2(12.94,.85),Vector2(12.51,.38),
		Vector2(12.04,-1.3)],1.98,.3,BACK,RIM)
	_plate(c,[Vector2(4.8,-5.39),Vector2(5.36,-3.45),Vector2(9.06,-3.39),Vector2(9.35,-2.02),
		Vector2(13.74,-2.02),Vector2(14.43,-.16),Vector2(18.17,-.05),Vector2(20.88,.41),
		Vector2(23.69,1.67),Vector2(26.16,3.71),Vector2(24.44,1.1),Vector2(22.35,-.85),
		Vector2(19.73,-2.26),Vector2(16.68,-2.89),Vector2(16.05,-4.33),Vector2(13.38,-4.33),
		Vector2(12.72,-5.28),Vector2(9.11,-5.28),Vector2(8.07,-5.58),Vector2(6.64,-7.47)],
		1.61,.21,BACK,RIM)
	_plate(c,[Vector2(10.32,-2.36),Vector2(10.45,-.79),Vector2(11.91,-.79),
		Vector2(11.77,-2.36)],1.52,.14,BACK,RIM)
	_plate(c,[Vector2(17.71,-.36),Vector2(18.24,1.96),Vector2(19.48,2.26),
		Vector2(18.91,-.05)],1.48,.16,BACK,RIM)
	if satellite:return
	_wire(c+1.99*Z,[Vector2(4.11,-.66),Vector2(8.11,-.66),Vector2(8.11,.96),
		Vector2(9.26,.96),Vector2(9.26,.26),Vector2(8.75,.26)])
	_wire(c+1.99*Z,[Vector2(6.33,1.06),Vector2(7.23,1.06),Vector2(7.23,.09),Vector2(6.33,.09)])
	_wire(c+1.99*Z,[Vector2(9.26,.96),Vector2(9.94,3.56),Vector2(14.17,3.56),
		Vector2(14.17,2.17),Vector2(12.11,2.17),Vector2(12.11,2.91),Vector2(13.4,2.91)])
	_wire(c+1.99*Z,[Vector2(10.36,-.18),Vector2(10.93,2.81),Vector2(11.48,2.81)])
	_wire(c+1.99*Z,[Vector2(14.16,3.56),Vector2(19.73,4.17),Vector2(22.42,4.94),
		Vector2(24.16,5.76)],.088)
	_wire(c+1.99*Z,[Vector2(15.,3.66),Vector2(15.,2.15),Vector2(17.35,2.41),
		Vector2(17.35,3.1),Vector2(15.89,2.95)])
	_wire(c+1.62*Z,[Vector2(6.8,-4.49),Vector2(12.22,-4.49),Vector2(12.22,-2.82),
		Vector2(10.32,-2.82),Vector2(10.32,-3.59),Vector2(11.4,-3.59)],.098)
	_wire(c+1.62*Z,[Vector2(12.22,-4.49),Vector2(13.93,-3.11),Vector2(15.11,-3.11),
		Vector2(15.05,-1.05),Vector2(18.28,-.89),Vector2(18.29,-1.64),Vector2(16.31,-1.75)],.094)

# A raised four-sided jade seal. Give each inclined facet its own reflection
# and a narrow secondary burnish inside the outer frame.
func _seal_gem(c:Vector3,w:float,h:float,d:float)->void:
	_plate(c,[Vector2(0.,h),Vector2(-w,0.),Vector2(0.,-h),Vector2(w,0.)],d,w*.096,Color("372f2a"))
	var axis:=[Y*h,-X*w,-Y*h,X*w]
	for side:float in [-1.,1.]:
		var z:=Z*side
		var p:=c+z*d
		for i in 4:
			var a:Vector3=axis[i]
			var b:Vector3=axis[(i+1)%4]
			_cast(BRASS,.29,.74)
			_facet(p+a*.81,p+b*.81,p+b*.72+z*w*.121,p+a*.72+z*w*.121,z)
			f.paint(Color("43726b"),.24,.12,.16,GUARD_JADE)
			_facet(p+a*.72+z*w*.115,p+b*.72+z*w*.115,
				p+b*.53+z*w*.225,p+a*.53+z*w*.225,z)
		f.paint(Color("456d62"),.24,.1,.18,GUARD_JADE)
		p+=z*w*.225
		_facet(p+axis[0]*.53,p+axis[1]*.53,p+axis[2]*.53,p+axis[3]*.53,z)

func _scroll(c:Vector3,b:Basis,r:float)->void:
	var spiral:=[]
	for j in 13:
		var t:=j/12.
		var p:=Vector2.from_angle(t*TAU*1.26-3.04)*r*(1.49-1.37*t)
		spiral.append(Vector3(p.x,p.y,r*(.222-.157*t)*(.23 if j==0 else 1.)))
	_stroke(c,b,spiral,.79,2,6)

# Two counter-wound strips cross at the sides of the grip. The
# edges tuck below the centre strip, leaving a physical seam in silhouette.
func _grip(c:Vector3)->void:
	const STRIP:=[Vector2(-1.39,-.11),Vector2(-1.21,.13),Vector2(-1.11,.23),Vector2(-.99,.185),
		Vector2(0.,.27),Vector2(1.,.2),Vector2(1.11,.23),Vector2(1.21,.13),Vector2(1.39,-.11)]
	var turns:=5
	var segments:=turns*(32 if fine else 20)
	var start:=c+Y*5.82
	_cast(Color("151317"),.61,.07)
	f.rod(c+Y*4.,c+Y*32.,2.79,2.31,32)
	for hand:float in [-1.,1.]:
		f.paint(Color("27262a") if hand>0. else Color("201e22"),.62,.04,0.,WRAP)
		for j in segments+1:
			var t:=float(j)/segments
			var angle:=TAU*turns*t
			var n:=Z.rotated(Y,angle*hand+PI*.5)
			var lift:=.205*hand*cos(angle)
			for i in STRIP.size():
				var v:Vector2=STRIP[i]
				var p:Vector3=start+Y*(24.6*t+v.x)+n*(2.78-.42*t+v.y+lift)
				var tangent:Vector2=STRIP[mini(i+1,STRIP.size()-1)]-STRIP[maxi(0,i-1)]
				var normal:=(n*tangent.x-Y*tangent.y).normalized()
				var k:=f._pos.size()
				f._v(p,normal,Vector2(angle*2.59,v.x),Vector2.ZERO)
				if i and j:
					var a:=k-STRIP.size()
					if hand>0.:f._idx.append_array(PackedInt32Array([a-1,a,k-1,a,k,k-1]))
					else:f._idx.append_array(PackedInt32Array([a-1,k-1,a,a,k-1,k]))
	for h:float in [5.31,30.44]:
		var seat:=c+Y*h
		var r:=3.21 if h<20. else 2.8
		_cast(BACKING,.42,.68)
		f.turned(seat,[Vector2(r+.44,-2.),Vector2(r+.57,-1.72),Vector2(r+.43,-1.43),
			Vector2(r,-.97),Vector2(r,1.21),Vector2(r+.21,1.5),Vector2(r+.14,1.78),
			Vector2(r-.79,1.91)],32)
		for y:float in [-1.32,-.86,.85,1.49]:
			_cast(BRASS,.31,.73)
			f.ring(seat+Y*y,Y,r+(.22 if absf(y)>1. else 0.),.132,32,6)
		_cast(PATINA,.39,.43)
		f.rod(seat-Y*.67,seat+Y*.67,r+.06,r+.06,32,false)
		for i in 12:
			var b:=Basis(Y,i*TAU/12.)
			_cast(LIP,.3,.72)
			f.bevel(seat+b.z*(r+.08),Vector3(.64,.64,.14),b*Basis(Z,PI*.25),.053)

func _guard(c:Vector3,satellite:=false)->void:
	var saved:=f.at
	f.at=saved*Transform3D(Basis.IDENTITY,c)
	if satellite:
		f.paint(Color("242328"),.54,.08,0.,WRAP)
		f.rod(Y*3.,Y*32.,3.21,2.63,12)
		_cast(BRASS,.32,.7)
		f.rod(Y*4.,Y*7.,3.89,3.31,12)
		f.rod(Y*29.,Y*32.6,3.35,3.62,12)
	else:_grip(Vector3.ZERO)
	_plate(Vector3.ZERO,[Vector2(-6.92,-6.63),Vector2(-3.41,-6.63),Vector2(-3.21,-7.45),
		Vector2(-2.51,-7.45),Vector2(0.,-10.36),Vector2(2.51,-7.45),Vector2(3.21,-7.45),
		Vector2(3.41,-6.63),Vector2(6.92,-6.63),Vector2(6.92,-2.36),Vector2(4.36,-.43),
		Vector2(-4.36,-.43),Vector2(-6.92,-2.36)],2.8,.21,BACKING)
	_plate(Vector3.ZERO,[Vector2(-3.47,5.63),Vector2(3.47,5.63),Vector2(3.47,4.16),
		Vector2(5.78,4.16),Vector2(5.24,2.39),Vector2(4.13,2.39),Vector2(3.82,.98),
		Vector2(3.82,-1.31),Vector2(5.46,-1.81),Vector2(6.04,-4.1),Vector2(3.61,-3.64),
		Vector2(2.53,-3.84),Vector2(0.,-7.97),Vector2(-2.53,-3.84),Vector2(-3.61,-3.64),
		Vector2(-6.04,-4.1),Vector2(-5.46,-1.81),Vector2(-3.82,-1.31),Vector2(-3.82,.98),
		Vector2(-4.13,2.39),Vector2(-5.24,2.39),Vector2(-5.78,4.16),Vector2(-3.47,4.16)],3.58,.24,BACKING)
	for s:float in [-1.,1.]:
		f.at=saved*Transform3D(Basis(s*X,Y,s*Z),c)
		_wing(Vector3.ZERO,satellite)
		if satellite:continue
		_wire(2.81*Z,[Vector2(.0,-9.39),Vector2(2.1,-6.66),Vector2(2.56,-6.66),
			Vector2(2.81,-5.86),Vector2(6.14,-5.86),Vector2(6.14,-4.52),Vector2(4.31,-4.52),
			Vector2(4.31,-5.17),Vector2(5.32,-5.17)])
		_wire(3.59*Z,[Vector2(4.48,3.),Vector2(4.65,3.54),Vector2(2.42,3.54),
			Vector2(2.42,2.3),Vector2(3.16,2.3),Vector2(3.16,2.92)])
		_wire(3.59*Z,[Vector2(4.82,-2.79),Vector2(4.69,-2.21),Vector2(3.27,-2.21),
			Vector2(3.27,-3.03),Vector2(2.14,-3.03),Vector2(0.,-6.79)])
		# The cap is an open lozenge around a jade bead on a gold pin.
		_plate(Y*31.,[Vector2(.0,1.),Vector2(1.22,1.),Vector2(2.02,2.84),
			Vector2(4.85,6.11),Vector2(2.94,8.51),Vector2(0.,14.47),
			Vector2(.0,10.21),Vector2(.23,9.74),Vector2(2.72,6.11),
			Vector2(.82,4.29),Vector2(0.,3.56)],1.22,.22,BACKING)
		_wire(Y*31.+Z*1.23,[Vector2(.86,2.34),Vector2(1.31,3.42),
			Vector2(3.75,6.11),Vector2(2.29,8.1),Vector2(.23,12.48)],.101)
	f.at=saved*Transform3D(Basis.IDENTITY,c)
	if satellite:
		_plate(Y*36.,[Vector2(0.,-5.),Vector2(3.96,0.),Vector2(0.,8.4),Vector2(-3.96,0.)],
			2.51,.56,BACKING)
		_seal_gem(-Y*.19,3.74,6.77,4.13)
		f.at=saved
		return
	_cast(BRASS)
	f.rod(Y*34.,Y*41.,.182,.182,10)
	for y:float in [36.19,38.57]:f.ring(Y*y,Y,.46,.162,14,6)
	f.paint(Color("427769"),.24,.13,.16,GUARD_JADE)
	f.ball(Y*37.39,Vector3(1.12,1.34,1.12),24,14)
	_seal_gem(-Y*.19,3.74,6.77,4.13)
	f.at=saved

# Two pairs of standing sentinels outside the instrument, stepped back
# beyond its outer ring so that the processional vista keeps a clear axis.
func _attendants()->void:
	var saved:=f.at
	for side:float in [-1.,1.]:
		for station in 2:
			var size:=.234 if station==0 else .171
			var p:=Vector3(side*(46.8+17.4*station),48.5+17.*station,-13.-12.5*station)
			var facing:=Basis(Y,-side*(.19+.12*station))
			f.at=saved*Transform3D(facing.scaled(Vector3.ONE*size),p)
			_blade(true)
			_guard(Y*88.,true)
	f.at=saved

# Broad annular bars have flat chased faces and narrow burnished shoulders.
func _orbit(c:Vector3,r:float,w:float,thick:float)->void:
	_cast(Color("574b41"))
	var t:=Basis(X,PI*.5)
	f.turned(c,[Vector2(r+w,-thick),Vector2(r+w,thick),Vector2(r+w-.11,thick+.084),
		Vector2(r-w+.11,thick+.084),Vector2(r-w,thick),Vector2(r-w,-thick+.003)],112,t)
	_cast(BRASS)
	for s:float in [-1.,1.]:
		f.ring(c+Z*thick,Z,r+w*s,.12,112,5)
	_cast(INK)
	f.turned(c,[Vector2(r-w,-thick),Vector2(r+w,-thick+.001)],112,t)

func _halo(c:Vector3)->void:
	_orbit(c,32.,1.18,.55)
	_orbit(c,28.,.73,.34)
	_cast(BRONZE)
	f.ring(c,Z,36.81,.31,112,7)
	_cast(LIP)
	f.ring(c+.23*Z,Z,36.91,.089,112,5)
	for i in 48:
		var b:=Basis(Z,TAU*i/48.)
		var ray:=b.y
		var seat:=c+ray*32.
		if i%3:
			if fine:
				_cast(BRASS)
				for j in 3:
					var p:=seat+Z*.63+b.x*(j-1)*.42
					f.rod(p-ray*.48,p+ray*(.48 if j==1 else .18),.072,.072,5)
			continue
		_cast(BRONZE)
		var wide:=i%6==0
		f.rod(c+ray*27.4,c+ray*37.,.47 if wide else .23,.19,8)
		for r:float in [28.,30.,32.,36.72]:
			_cast(BRASS)
			var p:=c+ray*r
			f.bevel(p,Vector3(1.23 if wide else .74,.89,1.64),b,.116)
			_cast(INK)
			f.rod(p+Z*.81,p+Z*.97,.28,.2,8)
		if wide:
			var h:=c+ray*37.+Z*.25
			_cast(BRONZE)
			f.ring(h,Z,2.81,.29,28,7)
			_cast(LIP)
			f.ring(h+Z*.23,Z,2.92,.095,28,5)
			for j in 4:
				var t:=b*Basis(Z,PI*.5*j)
				_scroll(h+t.y*1.96+Z*.19,t,.78)
			_cast(BRASS)
			f.ring(h+Z*.39,Z,1.21,.21,20,6)
			_jade(.49)
			f.ball(h+Z*.48,Vector3(1.14,1.14,.81),14,9)
		elif ray.y>.25:
			var h:=c+ray*23.58
			_cast(BRASS)
			f.rod(h,c+ray*28.,.098,.111,6)
			for j in 8:
				var q:=X.rotated(Z,PI*.25*j)
				f.rod(h,h+q*(1.97 if j%2==0 else 1.14),.44,.013,5)

func pier(post:Vector3,b:Basis)->void:
	# The bridge looks along the side of the shackle, across these two
	# carved cheeks. The central iron socket faces the chain instead.
	for side:float in [-1.,1.]:
		var turn:=b*Basis(Y,side*PI*.5)
		for h:float in [-.05,-5.38]:
			var centre:=post+turn.z*2.31+Y*h
			_cast(INK)
			f.bevel(centre,Vector3(3.9,3.72,.25),turn,.12)
			_relief(centre+turn.z*.128,turn,3.51,3.23,.083)
			_cast(BRONZE)
			for edge:float in [-1.,1.]:
				var trim:=centre+turn.z*.19+turn.x*edge*1.72
				f.rod(trim-Y*1.68,trim+Y*1.68,.12,.12,8)
		var cap:=post+turn.z*2.678+Y*2.39
		_cast(BRONZE)
		f.bevel(cap,Vector3(4.93,.58,.17),turn,.08)
		for i in 5:
			var bolt:=cap+turn.x*(i-2)
			_cast(BRASS)
			f.rod(bolt,bolt+turn.z*.21,.19,.12,7)

func lock_band(c:Vector3)->void:
	_cast(INK)
	f.bevel(c,Vector3(12.46,4.32,3.02),Basis.IDENTITY,.36)
	for face:float in [-1.,1.]:
		var b:=Basis(Y,0. if face>0. else PI)
		for side:float in [-1.,1.]:
			var shoulder:=c+b.x*side*5.99+b.z*1.44
			var inside:=c+b.z*2.86
			var axis:=(shoulder-inside).normalized()*side
			var t:=Basis(axis,Y,axis.cross(Y))
			var p:=(inside+shoulder)*.5
			_cast(Color("4e4134"))
			f.bevel(p,Vector3(6.41,4.13,.83),t,.19)
			_relief(p+t.z*.422+t.x*.72*side,t,4.06,2.92,.117)
			for signum:float in [-1.,1.]:
				_cast(BRASS)
				var strip:=Y*signum*1.91+t.z*.41
				f.rod(inside+strip,shoulder+strip,.138,.158,10)
				if signum>0.:
					var strap:=p+t.x*side*2.88+t.z*.47
					f.rod(strap-Y*2.,strap+Y*2.,.224,.224,8)
				for i in 5:
					var rivet:=p+t.x*side*(.99*i-1.)+Y*signum*1.61+t.z*.4
					f.rod(rivet,rivet+t.z*.122,.119,.088,7)
		var centre:=c+b.z*3.42
		_cast(BRONZE)
		f.rod(centre-b.z*.45,centre+b.z*.23,2.51,2.31,24)
		_cast(BRASS)
		f.ring(centre+b.z*.23,Z,2.21,.179,36,7)
		f.ring(centre+b.z*.29,Z,1.96,.078,36,6)
		_cast(Color("64513d"))
		f.ball(centre+b.z*.18,Vector3(1.92,1.92,.68),20,12)
		_cast(LIP)
		for i in 3:
			var t:=b*Basis(Z,TAU*i/3.)
			_scroll(centre+t.y*.935+b.z*.757,t,.81)
