extends Node3D
## Physical frames for the four historical elevations. X is measured in
## window bays, Y and depth in metres. All inserts share their parent lot's
## local coordinates, and only start above the shops on the 4 m datum.
const Forge := preload("res://scripts/relay_forge.gd")
const TRIM := preload("bay_relief.gdshader")
const RANGE := 46.
const CORNER := 4 # One shared stack of quoins per storey, across all four editions.
const DRESSED := 13. # Exposed limestone, recessed beds and milled staff beads.
const BED := 14.
const BEAD := 15.
const Z := Vector3.BACK
const Y := Vector3.UP
const X := Vector3.RIGHT
static var _meshes:Dictionary[int,ArrayMesh]={}
static var _material:ShaderMaterial
var _sides:Array[Wall]=[]
var _galleries:Dictionary[Vector3i,bool]={}
var _draws:Dictionary[int,MultiMeshInstance3D]={}
var _last_eye:=Vector3.INF

class Wall:
	var buried:=false
	var quoin:=true
	var frame:Transform3D
	var edition:int
	var width:float
	var floors:int
	var columns:int
	var packed:PackedFloat32Array

# Same ordering as the array and edition selection in facade.gdshader.
static func edition_for(style:int,lot:float) -> int:
	match style:
		1:return 2 if lot<.83 else 0
		2:return 1 if lot<.84 else 3
		3:return 3 if lot<.84 else 1
		4:return 2 if lot<.47 else (0 if lot<.74 else 1)
	return 1 if lot<.38 else 0

# Follow pack.cjs' 4 x 4 registration and flattened segmental / pointed
# arches. The outer edge is rectangular and is joined to the next bay.
static func _rim(edition:int,r:float,y:float,z:float,foot:float,outer:=false) -> PackedVector3Array:
	var n:=24 if edition==3 else 12
	var path:=PackedVector3Array([Vector3(-r,foot,z),Vector3(r,foot,z)])
	for i in n+1:
		var s:=1.-2.*float(i)/n
		var fall:=.872*(1.-sqrt(maxf(0.,1.-pow(absf(s),1.43)))) if edition==3 else .18*s*s
		path.append(Vector3(r*s,y if outer else y-fall,z))
	return path

static func _join(f,a:PackedVector3Array,b:PackedVector3Array,part:float,marks:=PackedFloat32Array(),open_arch:=false) -> void:
	for i in range(2 if open_arch else 0,a.size()-int(open_arch)):
		var j:=(i+1)%a.size()
		var normal:=(a[j]-a[i]).cross(b[i]-a[i]).normalized()
		var k:int=f._pos.size()
		for p:Vector3 in [a[i],a[j],b[i],b[j]]:
			f._pos.append(p)
			f._nor.append(normal)
			f._uv.append(Vector2(.5+p.x,1.-p.y*.25))
			var index:int=i if (f._pos.size()-k)%2 else j
			f._uv2.append(Vector2(part,0. if marks.is_empty() else marks[index]))
		f._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))

# Close the ends of a convex moulding. Duplicate the cap vertices so that
# the long flat face keeps its normal right up to the last tool cut.
static func _cap(f,ring:PackedVector3Array,part:float,axis:Vector3,start:bool,marks:=PackedFloat32Array()) -> void:
	var first:int=f._pos.size()
	for i in ring.size():
		f._pos.append(ring[i])
		f._nor.append(-axis if start else axis)
		f._uv.append(Vector2.ZERO)
		f._uv2.append(Vector2(part,0. if marks.is_empty() else marks[i]))
	for i in range(1,ring.size()-1):
		var k:=first+i
		f._idx.append_array(PackedInt32Array([first,k,k+1] if start else [first,k+1,k]))

# Sweep a convex profile along the lintel (YZ) or jamb (ZX). The bevel
# facets keep a hard break at the ploughed groove in a wooden sash.
static func _run(f,centre:Vector3,length:float,section:PackedVector2Array,part:float,upright:=false) -> void:
	var axis:=Y if upright else X
	var a:=PackedVector3Array()
	var b:=PackedVector3Array()
	for uv in section:
		var origin:=centre+(Vector3(uv.y,0.,uv.x) if upright else Vector3(0.,uv.x,uv.y))
		a.append(origin-axis*(length*.5))
		b.append(origin+axis*(length*.5))
	_cap(f,a,part,axis,true)
	_join(f,a,b,part)
	_cap(f,b,part,axis,false)

# The two vulnerable arrises of the drip have separate damage masks. Leave
# the rear bed straight where it keys into the wall. X is in bay widths.
static func _drip(f,width:float,depth:float,y:float,h:float,tilt:float) -> void:
	var last:=PackedVector3Array()
	var marks:=PackedFloat32Array([0.,.25,.82,1.,-1.,-.85,-.22,0.])
	var cuts:=PackedFloat32Array([0.,.007,.074,.111,.132,.24,.375,.4,.425,.526,.648,.703,.727,.749,.865,.981,.993,1.])
	var turn:=Basis(X,tilt)
	for u in cuts:
		var x:float=width*(u-.5)
		var end:=h*.115 if u==0. or u==1. else .0
		var top:=h*.5-end
		# One broken corner, a tapered shoulder and a convex wash which
		# throws the runoff clear of the dark throat underneath the sill.
		var bite:=maxf(.0,1.-absf(u-(.727 if depth>.6 else .132))/.032)
		var reach:=depth-end*1.8-h*.135*bite
		var radius:=h*(.248+.042*sin(47.*u+y))
		var ring:=PackedVector3Array()
		for yz:Vector2 in [Vector2(top,-.015),Vector2(top,reach-radius*1.72),
				Vector2(top-radius*.38,reach-radius*.43),Vector2(top-radius,reach),
				Vector2(radius-top,reach),Vector2(radius*.23-top,reach-radius*.36),
				Vector2(-top,reach-radius*1.12),Vector2(-top,-.015)]:
			ring.append(Vector3(x,y,depth*.48)+turn*Vector3(0.,yz.x,yz.y-depth*.48))
		if last.is_empty():_cap(f,ring,2.,X,true,marks)
		else:_join(f,last,ring,2.,marks)
		last=ring
	_cap(f,last,2.,X,false,marks)

# Alternating cut stones on the sides of the opening. Terminate each run on
# a projecting impost instead of carrying a straight extrusion to the crown.
static func _jambs(f,edition:int,r:float,spring:float,d:float) -> void:
	var stone:=edition==1 or edition==3
	var stock:=.073 if stone else .036
	var n:=4 if edition==3 else 5
	var step:float=(spring-.81)/n
	for side:float in [-1.,1.]:
		var x:=side*(r+stock*.5)
		for i in n:
			var wide:float=stock+(.027 if stone and i%2 else .0)
			var reach:=.114+.021*sin(3.51*i+1.72*side) if stone else .046+.009*cos(i*2.7)
			var front:=d+reach
			var centre:=Vector3(side*(r+wide*.5),.81+step*(i+.5),0.)
			var half:=wide*.5
			_run(f,centre,step-.012,PackedVector2Array([
				Vector2(d-.035,-half),Vector2(front-.023,-half),Vector2(front,-half+.006),
				Vector2(front,half-.005),Vector2(front-.018,half),Vector2(d-.035,half)
			]),DRESSED if stone else BED,true)
		# A half-round reed breaks the direct transition to the reveal.
		var z:=d+(.15 if stone else .055)
		_run(f,Vector3(side*(r+.009),(.79+spring)*.5,z),spring-.79,
			PackedVector2Array([Vector2(-.062,-.009),Vector2(.0,-.009),
				Vector2(.029,-.006),Vector2(.038,.0),Vector2(.029,.006),
				Vector2(.0,.009),Vector2(-.062,.009)]),DRESSED,true)
		if stone:
			# A second raised fillet protects the outer edge. The recessed
			# channel between the two carries through the alternating bond.
			_run(f,Vector3(side*(r+.055),(.79+spring)*.5,d),spring-.79,
				PackedVector2Array([Vector2(.052,-.009),Vector2(.141,-.009),
					Vector2(.172,-.005),Vector2(.172,.005),Vector2(.141,.009),
					Vector2(.052,.009)]),DRESSED,true)
		var push:=.075 if stone else .0
		f.pivot=Vector2(BED,0.)
		f.box(Vector3(x,spring-.091,d+.041+push),Vector3(stock+.015,.055,.166))
		f.pivot=Vector2(DRESSED,0.)
		f.bevel(Vector3(x,spring-.022,d+.062+push*.5),Vector3(stock+.02,.096,.174+push),Basis.IDENTITY,.009)
		f.bevel(Vector3(x,.857,d+.041+push*.5),Vector3(stock+.011,.151,.157+push),Basis.IDENTITY,.01)

# A separate hood does not flatten the arch's projecting wedge stones.
# Follow the exact segmental or pointed curve, with a deep step below the
# weathering and a round nosing to catch a second band of skylight.
static func _hood(f,edition:int,r:float,crown:float,d:float) -> void:
	var last:=_rim(edition,r,crown,d-.016,.79)
	var step:=0
	for profile:Vector3 in [Vector3(.0,.0,.148),Vector3(.003,.021,.176),
			Vector3(.01,.063,.169),Vector3(.016,.087,.123),Vector3(.016,.087,-.014)]:
		var ring:=_rim(edition,r+profile.x,crown+profile.y,d+profile.z,.79)
		# The outline runs right to left. Wind the underside down and the
		# moulded face towards the street, opposite to an inward reveal.
		_join(f,ring,last,BED if step==0 else DRESSED,PackedFloat32Array(),true)
		last=ring
		step+=1
	# Square returns close the ends of the projecting hood on the imposts.
	f.pivot=Vector2(DRESSED,0.)
	for s:float in [-1.,1.]:
		f.bevel(Vector3((r+.001)*s,last[2].y-.072,d+.069),Vector3(.044,.138,.221),Basis.IDENTITY,.009)

static func _sill(f,edition:int,r:float,d:float) -> void:
	var classic:=edition==1
	var stone:=classic or edition==3
	var span:=r*2.+(.206 if stone else .146)
	var ledge:float=[.535,.725,.473,.561][edition]
	_drip(f,span,ledge,.698,.181,.052)
	f.pivot=Vector2(BED,0.)
	f.box(Vector3(0.,.59,ledge*.5-.078),Vector3(span-.035,.077,ledge-.126))
	# Leave a 36 mm open drip groove between the two raised profiles.
	# The outer roll beds into the underside even at the broken corner.
	_run(f,Vector3(0.,.59,ledge-.071),span-.018,PackedVector2Array([
		Vector2(.03,-.018),Vector2(.03,.018),Vector2(-.012,.018),
		Vector2(-.027,.007),Vector2(-.027,-.007),Vector2(-.012,-.018)]),DRESSED)
	_run(f,Vector3(0.,.554,ledge-.194),span-.028,PackedVector2Array([
		Vector2(.032,-.27),Vector2(.032,.036),Vector2(.013,.069),Vector2(-.02,.065),
		Vector2(-.066,-.021),Vector2(-.066,-.27)]),DRESSED)
	# Curved corbels support the projecting ends clear of the stringcourse.
	for s:float in [-1.,1.]:
		var reach:=ledge-.178-d
		var x:=s*(r+(.036 if stone else .006))
		var y:=.245 if stone else .175
		var width:=.089 if stone else .059
		_run(f,Vector3(x,0.,d),width,PackedVector2Array([
			Vector2(.503,-.034),Vector2(.503,reach),Vector2(.452,reach),
			Vector2(.425,reach*.93),Vector2(.393,reach*.78),
			Vector2(.363,reach*.54),Vector2(.322,reach*.39),
			Vector2(y+.024,reach*.31),Vector2(y,-.034)]),DRESSED)
		f.pivot=Vector2(BED,0.)
		f.box(Vector3(x,.487,d+reach*.49),Vector3(width+.012,.046,reach+.055))
		f.pivot=Vector2(DRESSED,0.)
		f.bevel(Vector3(x,y+.012,d+.038),Vector3(width+.01,.088,.163),Basis.IDENTITY,.009)
	if not (classic or edition==3):return
	# Recessed stone below the projecting weather course. Leave clear gaps
	# between the dentils so that light can reach the backs of the sockets.
	f.pivot=Vector2(BED,0.)
	f.box(Vector3(0.,.086,.217),Vector3(.999,.168,.127))
	f.pivot=Vector2(DRESSED,0.)
	for i in 9:
		var x:float=(i-4)*.111
		var depth:=.105+.013*sin(i*4.85)
		f.box(Vector3(x,.101,.271+depth*.5),Vector3(.067,.136,depth))
	_drip(f,.999,.424,.201,.093,0.)

# A frame built up from a dark rebated rail and a narrow, polished raised
# bead. The front face stands clear of the pane and has its own highlight.
static func _sash(f,edition:int,r:float) -> void:
	var gothic:=edition==3
	var width:=.009 if edition==2 else .013
	var end:=3.15 if gothic else 3.345
	for x:float in ([-.077,.077] if gothic else [.0]):
		_run(f,Vector3(x,(end+.786)*.5,0.),end-.786,PackedVector2Array([
			Vector2(-.009,-width),Vector2(.074,-width),Vector2(.098,-width*.55),
			Vector2(.098,width*.55),Vector2(.074,width),Vector2(-.009,width)]),3.,true)
		f.pivot=Vector2(BEAD,0.)
		f.bevel(Vector3(x,(end+.786)*.5,.106),Vector3(width*.88,end-.786,.032),Basis.IDENTITY,.003)
	if gothic:return
	var height:=2.449 if edition==1 else 2.256
	_run(f,Vector3(0.,height,0.),r*2.,PackedVector2Array([
		Vector2(.046,-.011),Vector2(.046,.077),Vector2(.019,.119),
		Vector2(-.023,.119),Vector2(-.049,.089),Vector2(-.049,-.011)]),3.)
	f.pivot=Vector2(BEAD,0.)
	f.bevel(Vector3(0.,height+.013,.121),Vector3(r*2.-.005,.022,.034),Basis.IDENTITY,.004)

# The relief walls stop at the two original, perpendicular lot planes.
# Bond the missing corner with alternating returns. The broad diagonal
# chamfer clears the 178 mm rainwater pipe between the projecting faces.
static func _quoins(f) -> void:
	f.pivot=Vector2(12.,0.)
	# Recess the mortar core behind the deepest cut, including at the
	# horizontal joints. It must not protrude into the pipe clearance.
	f.bevel(Vector3(-.035,2.,.035),Vector3(.277,4.,.277),Basis.IDENTITY,.058)
	for j in 8:
		var foot:=j*.5
		var a:=.411 if j%2 else .233
		var b:=.233 if j%2 else .411
		var last:=PackedVector3Array()
		for y:float in [.004,.025,.472,.496]:
			var taper:=.017 if y<.01 or y>.49 else .0
			var r:=.249-taper+.005*sin(j*4.7+3.*y)
			var dx:=a-taper
			var dz:=b-taper
			var clip:=.154-.48*taper+.012*sin(j*2.74+7.*y)
			var ring:=PackedVector3Array()
			for p:Vector2 in [Vector2(dx-.02,dz),Vector2(-r+.022,dz),
					Vector2(-r,dz-.022),Vector2(-r,-r+clip),Vector2(-r+clip,-r),
					Vector2(dx-.022,-r),Vector2(dx,-r+.022),Vector2(dx,dz-.02)]:
				ring.append(Vector3(p.x,foot+y,-p.y))
			if last.is_empty():_cap(f,ring,12.,Y,true)
			else:_join(f,last,ring,12.)
			last=ring
		_cap(f,last,12.,Y,false)

# Bend a round bar against an elliptical die. Derive its frame in metres,
# then precompensate for the bay scale along X used by the instance.
static func _oval(f,x:float,reach:float) -> void:
	var first:int=f._pos.size()
	const STEPS:=20
	const SIDES:=6
	for i in STEPS:
		var a:=TAU*i/STEPS
		var centre:=Vector3(x+.029*cos(a),1.147+.229*sin(a),reach)
		var radial:=Vector3(cos(a)/.116,sin(a)/.229,0.).normalized()
		for j in SIDES:
			var t:=TAU*j/SIDES
			var normal:=radial*cos(t)+Z*sin(t)
			f._nor.append((normal*Vector3(4.,1.,1.)).normalized())
			f._pos.append(centre+.011*normal*Vector3(.25,1.,1.))
			f._uv.append(Vector2.ZERO)
			f._uv2.append(Vector2(4.,0.))
			var k:=first+i*SIDES
			var h:=first+(i+1)%STEPS*SIDES
			var q:=(j+1)%SIDES
			f._idx.append_array(PackedInt32Array([k+j,k+q,h+j,k+q,h+q,h+j]))

# Small wrought-iron collars and a pierced row of oval rings. Returns
# take the handrail back to the masonry rather than floating in space.
static func _guard(f) -> void:
	var reach:=.573
	var leg:=.263
	f.pivot=Vector2(4.,0.)
	for y:float in [.862,1.424]:
		f.box(Vector3(0.,y,reach),Vector3(.542,.037,.037))
		for sign_x:float in [-1.,1.]:
			f.box(Vector3(leg*sign_x,y,.386),Vector3(.01,.037,.401))
	for j in 9:
		var x:float=(j-4)*leg*.25
		var thick:=j%4==0
		f.box(Vector3(x,1.107,reach),Vector3(.011 if thick else .0067,.741,.033))
		if thick:
			f.box(Vector3(x,.84,reach),Vector3(.022,.107,.075))
			f.box(Vector3(x,1.389,reach),Vector3(.018,.077,.057))
		else:
			f.box(Vector3(x,1.16,reach),Vector3(.011,.072,.044))
	for j in 8:
		_oval(f,(j-3.5)*leg*.25,reach)
	for sign_x:float in [-1.,1.]:
		f.box(Vector3(leg*sign_x,1.147,.384),Vector3(.008,.566,.029))
	# Keep the mounting flat but roll the entire brass crown. The two
	# vertices on each side of a facet share the same highlight normal.
	var profile:=PackedVector2Array()
	for i in 11:
		var t:=PI*(i*.1-.5)
		profile.append(Vector2(.049*cos(t),.049*sin(t)))
	profile.append_array(PackedVector2Array([Vector2(-.019,.049),Vector2(-.039,.036),
		Vector2(-.039,-.036),Vector2(-.019,-.049)]))
	var first:int=f._pos.size()+profile.size()
	_run(f,Vector3(0.,1.477,reach),.578,profile,5.)
	for i in range(first,first+40):
		var point:Vector3=f._pos[i]
		f._nor[i]=Vector3(0.,point.y-1.477,point.z-reach).normalized()
	f.pivot=Vector2(5.,0.)
	for s:float in [-1.,0.,1.]:
		var x:=s*leg
		f.box(Vector3(x,1.36,reach),Vector3(.027,.044,.085))
		f.box(Vector3(x,.894,reach),Vector3(.027,.045,.086))
		if s==0.:continue
		# Return the same rolled section into each jamb. Stop just inside
		# the front rail, keeping the joint clear of its level top face.
		var wall:=PackedVector3Array()
		var elbow:=PackedVector3Array()
		for yz in profile:
			wall.append(Vector3(x-yz.y*.273,1.475+yz.x,.193))
			elbow.append(Vector3(x-yz.y*.273,1.475+yz.x,reach-.026))
		_join(f,wall,elbow,5.)
		var last:=PackedVector3Array()
		for yr:Vector2 in [Vector2(1.491,.047),Vector2(1.542,.044),
				Vector2(1.582,.062),Vector2(1.624,.042),Vector2(1.642,.017)]:
			var ring:=PackedVector3Array()
			for j in 8:
				var a:=TAU*j/8.
				ring.append(Vector3(x+cos(a)*yr.y*.273,yr.x,reach-sin(a)*yr.y))
			if not last.is_empty():_join(f,last,ring,5.)
			last=ring
		_cap(f,last,5.,Y,false)

# Hanging boxes share the same three addresses as the original flowers.
# The two hooks fold over the cap and turn back under the earthenware.
static func _window_box(f) -> void:
	f.pivot=Vector2(8.,0.)
	f.bevel(Vector3(0.,1.038,.76),Vector3(.246,.236,.29),Basis.IDENTITY,.012)
	f.box(Vector3(0.,1.158,.76),Vector3(.263,.059,.314))
	f.pivot=Vector2(9.,0.)
	for sign_x:float in [-1.,1.]:
		var x:=sign_x*.087
		f.box(Vector3(x,1.2,.618),Vector3(.009,.619,.029))
		f.box(Vector3(x,.91,.76),Vector3(.009,.034,.33))
		f.box(Vector3(x,.975,.918),Vector3(.009,.149,.022))
		f.box(Vector3(x,1.506,.586),Vector3(.009,.026,.094))
		f.box(Vector3(x,1.462,.531),Vector3(.009,.107,.022))
	# Folded leaves and small, rounded clusters of petals. The variations
	# are stable across changes of camera and cell regeneration.
	for j in 9:
		var x:=(j-4)*.027
		var root:=Vector3(x,1.183,.77+.083*cos(j*4.))
		for i in 10:
			var t:=i*2.4+j*.69
			var dir:=Vector3(.022*cos(t),0.,.093*sin(t))
			var mid:=root+dir*.93+Y*(.094+.064*sin(1.47*t))
			_floret(f,mid,(mid-root).normalized(),.057+.014*cos(t),10.)
		# A few stems spill across the rim.
		if j%3==1:
			var trail:=Vector3(x,1.239,.921)
			for k in 6:
				trail+=Vector3(.006*cos(2.6*k+j),-.027,.009)
				_floret(f,trail,Vector3(cos(2.8*k+j),.13,1.).normalized(),.047-.003*k,10.)
		if j%2==1 or j==4:
			var tip:=root+Y*(.222+.085*cos(j*1.7))
			var side:=X*.0015
			var k:int=f._pos.size()
			for p:Vector3 in [root-side,root+side,tip-side,tip+side]:
				f._pos.append(p)
				f._nor.append(Z)
				f._uv.append(Vector2.ZERO)
				f._uv2.append(Vector2(10.,0.))
			f._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
			for i in 14:
				var t:=i*2.4+j
				var dir:=Vector3(cos(t),.92-.109*i,sin(t)).normalized()
				var centre:=tip+Vector3(.016,.053,.057)*dir
				_floret(f,centre,dir,.027+.006*cos(t*.55),11.)

# Cupped blossoms and lobed leaves, with the upper surfaces facing outward.
static func _floret(f,centre:Vector3,n:Vector3,r:float,part:float) -> void:
	var k:int=f._pos.size()
	var width:=Vector3(-n.z,0.,n.x).normalized()
	var height:=n.cross(width)
	var wobble:=.07*sin(712.*centre.x+119.*centre.y)
	var stretch:=Vector3(.258,1.,1.)
	for i in 9:
		var t:=i*PI*.25
		var ray:=width*cos(t)+height*sin(t)
		var petal:=(.91+wobble-.094*cos(3.*t))*ray+.22*cos(4.*t)*n
		f._pos.append(centre+r*stretch*(petal if i<8 else -.37*n))
		# A cupped rim slopes back towards its centre. Transform the
		# normal by the inverse stretch used to fit it in bay coordinates.
		f._nor.append(((n-ray*(.43 if i<8 else .0))/stretch).normalized())
		f._uv.append(Vector2(float(i<8),cos(2.*t)))
		f._uv2.append(Vector2(part,0.))
		if i<8:f._idx.append_array(PackedInt32Array([k+8,k+(i+1)%8,k+i]))

# A fluted relief with the original crest registered over the carved face.
# Sink its perimeter into the lintel, including the sides of the fan.
static func _scallop(f,depth:float) -> void:
	var first:int=f._pos.size()
	var grid:=PackedVector3Array()
	var steps:=36
	var profile:=[Vector3(3.44,.035,-.014),Vector3(3.493,.033,.095),
		Vector3(3.58,.035,.121),Vector3(3.703,.056,.14),
		Vector3(3.794,.066,.172),Vector3(3.87,.064,.158),Vector3(3.916,.063,-.015)]
	for j in profile.size():
		var p:Vector3=profile[j]
		for i in steps+1:
			var u:=float(i)/steps
			var s:=u*2.-1.
			var groove:=sin(u*PI*9.)
			var edge:=.0 if i==0 or i==steps else 1.
			var lift:=smoothstep(1.,5.,j)
			var drop:=lift*(.13*s*s+.017*groove*groove)
			var relief:=lerpf(-.018,p.z+(.009+.018*lift)*groove*groove,edge)
			grid.append(Vector3(s*p.y,p.x-drop,depth+relief))
	var stride:=steps+1
	for j in profile.size():
		for i in stride:
			var k:=i+stride*j
			var p:=grid[k]
			var run:=grid[k+int(i<steps)]-grid[k-int(i>0)]
			var rise:=grid[k+stride*int(j<profile.size()-1)]-grid[k-stride*int(j>0)]
			f._pos.append(p)
			f._nor.append(run.cross(rise).normalized())
			f._uv.append(Vector2(.5+p.x,1.-p.y*.25))
			f._uv2.append(Vector2.ZERO)
			if i<steps and j<profile.size()-1:
				var a:=first+k
				f._idx.append_array(PackedInt32Array([a,a+stride,a+1,a+1,a+stride,a+stride+1]))

# Five of the sixteen brick bays have folding shutters. Only those addresses
# expose this geometry. The paint stays in register through the LOD change.
static func _shutters(f,depth:float) -> void:
	for side:float in [-1.,1.]:
		f.pivot=Vector2(6.,0.)
		f.bevel(Vector3(side*.337,2.052,depth+.123),Vector3(.167,2.524,.103),Basis.IDENTITY,.009)
		for offset:float in [-.067,.067]:
			f.bevel(Vector3((.337+offset)*side,2.052,depth+.177),Vector3(.023,2.459,.034),Basis.IDENTITY,.004)
		f.pivot=Vector2(7.,0.)
		for y:float in [1.23,2.875]:
			f.box(Vector3(.324*side,y,depth+.194),Vector3(.157,.062,.031))
			f.box(Vector3(.396*side,y,depth+.217),Vector3(.016,.046,.025))

static func _die(edition:int) -> ArrayMesh:
	if _meshes.has(edition):return _meshes[edition]
	var f:=Forge.new()
	if edition==CORNER:
		_quoins(f)
		return _seal(f,edition)
	var mill:=edition==2
	var gothic:=edition==3
	var classical:=edition==1
	var r:=.325 if mill else .249
	var crown:=3.672 if gothic else 3.372
	var depth:=.148 if mill else .209
	var face:=_rim(edition,.49985,3.999,depth,.001,true)
	var boundary:=_rim(edition,r+.037,crown+.124,depth,.72)
	var edge:=_rim(edition,r+.03,crown+.102,depth+.039,.743)
	var lip:=_rim(edition,r+.008,crown+.038,depth+.039,.764)
	var throat:=_rim(edition,r,crown,depth+.011,.79)
	var back:=_rim(edition,r,crown,.062,.79)
	var bead:=_rim(edition,r-.013,crown-.048,.05,.813)
	_join(f,_rim(edition,.49985,3.999,-.013,.001,true),face,1.)
	_join(f,face,boundary,0.)
	_join(f,boundary,edge,2.)
	_join(f,edge,lip,0.)
	_join(f,lip,throat,2.)
	_join(f,throat,back,1.)
	_join(f,back,bead,3.)
	_join(f,bead,_rim(edition,r-.013,crown-.048,-.012,.813),3.)
	# Stepped voussoirs and proud keystone on top of each archivolt.
	var rise:=.195 if gothic else (.394 if edition==0 else .296)
	var head:=_rim(edition,r+.058,crown+rise,depth+.092,.79)
	var lower:=_rim(edition,r+.027,crown+.077,depth+.092,.79)
	_jambs(f,edition,r,crown-(.872 if gothic else .18),depth)
	_hood(f,edition,r+.057,crown+rise-.018,depth)
	for i in range(2,head.size()-1):
		var push:=Z*(.017*sin(i*2.24+edition)+.012*cos(i*3.7))
		var p:Vector3=head[i].lerp(head[i+1],.028)+push
		var q:Vector3=head[i].lerp(head[i+1],.972)+push
		var a:Vector3=lower[i].lerp(lower[i+1],.028)+push
		var b:Vector3=lower[i].lerp(lower[i+1],.972)+push
		# Taper each projecting stone towards the face. Vary the cut
		# within a course while holding the photographed arch in register.
		var rim:=PackedVector3Array([b,a,p,q])
		var front:=PackedVector3Array()
		var rear:=PackedVector3Array()
		var centre:Vector3=(b+a+p+q)*.25
		for pt in rim:
			rear.append(pt-Z*.132)
			front.append(pt.lerp(centre,.155+.068*sin(i*5.4+pt.x*57.))+Z*.021)
		_join(f,rear,rim,BED)
		_join(f,rim,front,DRESSED)
		# Sample the photographed masonry on the actual stone face.
		var k:int=f._pos.size()
		for pt in front:
			f._pos.append(pt)
			f._nor.append(Z)
			f._uv.append(Vector2(.5+pt.x,1.-pt.y*.25))
			f._uv2.append(Vector2(0.,0.))
		f._idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))
	f.pivot=Vector2(DRESSED,0.)
	if edition==0:
		f.bevel(Vector3(0.,crown+.295,depth+.103),Vector3(.072,.474,.21),Basis.IDENTITY,.016)
	elif gothic:
		f.bevel(Vector3(0.,crown+.121,depth+.092),Vector3(.069,.306,.231),Basis.IDENTITY,.014)
	_sill(f,edition,r,depth)
	_sash(f,edition,r)
	if edition==0:_shutters(f,depth)
	if classical:
		_scallop(f,depth+.034)
		_guard(f)
		_window_box(f)
	return _seal(f,edition)

# The projecting oriels use metres on both axes. Compress only the outer
# courses approaching the stringcourse, keeping the glass a true semicircle.
static func _arc(r:float,a:float,offset:float,z:float) -> Vector3:
	var rise:=maxf(.39,minf(1.,(1.317-r)/.36))
	var outer:=offset*lerpf(1.,rise,cos(a)*cos(a)) if offset>.0 else offset
	return Vector3((r+offset)*sin(a),2.59+(r+outer)*cos(a),z)

static func _roll(f,r:float,section:PackedVector2Array) -> void:
	var last:=PackedVector3Array()
	for uv in section:
		var ring:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO])
		for i in 31:
			ring.append(_arc(r,PI*(i/30.-.5),uv.x,uv.y))
		if not last.is_empty():
			_join(f,last,ring,.68 if is_equal_approx(uv.x,section[0].x) else 1.14,PackedFloat32Array(),true)
		last=ring

static func oriel(r:float) -> ArrayMesh:
	var f:=Forge.new()
	# The lower fillet runs inside each wedge. A broader drip mould
	# turns over the head and dies into the projecting spring blocks.
	_roll(f,r,PackedVector2Array([Vector2(.0,-.015),Vector2(.0,.128),
		Vector2(.022,.184),Vector2(.059,.181),Vector2(.076,.117)]))
	_roll(f,r,PackedVector2Array([Vector2(.243,-.012),Vector2(.243,.263),
		Vector2(.267,.303),Vector2(.315,.289),Vector2(.339,.217),Vector2(.339,-.012)]))
	# Fifteen tapering voussoirs with open mortar joints. A drop key
	# passes in front of both rolls and bonds into the upper course.
	for j in 15:
		var a:=PI*((j+.032)/15.-.5)
		var b:=PI*((j+.968)/15.-.5)
		var key:=j==7
		var accent:=j==3 or j==11
		var reach:=.388 if key else (.273 if accent else .201+.021*cos(2.36*j+7.*r))
		var inner:=-.083 if key else .049
		var outer:=.365 if key else .258
		var cut:=.024 if key else .0
		var rim:=PackedVector3Array([_arc(r,a+cut,inner,reach),_arc(r,b-cut,inner,reach),
			_arc(r,b+cut,outer,reach),_arc(r,a-cut,outer,reach)])
		var centre:=(rim[0]+rim[1]+rim[2]+rim[3])*.25
		var bed:=PackedVector3Array()
		var face:=PackedVector3Array()
		for p in rim:
			bed.append(Vector3(p.x,p.y,-.016))
			face.append(p.lerp(centre,.214+.048*sin(p.x*17.+j))+Z*(.041 if key else .023))
		_join(f,bed,rim,.65)
		_join(f,rim,face,1.24)
		_cap(f,face,1.29 if key else .89+.15*cos(3.45*j),Z,false)
	# One returned drip with a dark throat, on paired ogee brackets.
	var span:=2.*r+.86
	_drip(f,span,.548,.691,.207,.055)
	_run(f,Vector3(0.,.554,0.),span-.13,PackedVector2Array([
		Vector2(.056,-.018),Vector2(.056,.434),Vector2(.007,.41),
		Vector2(-.057,.329),Vector2(-.057,-.018)]),.72)
	for s:float in [-1.,1.]:
		var x:=s*(r+.146)
		_run(f,Vector3(x,0.,0.),.251,PackedVector2Array([
			Vector2(.512,-.026),Vector2(.512,.377),Vector2(.446,.377),
			Vector2(.403,.331),Vector2(.364,.235),Vector2(.319,.181),
			Vector2(.207,.152),Vector2(.207,-.026)]),.91)
		f.pivot=Vector2(1.09,0.)
		f.bevel(Vector3(x,.474,.213),Vector3(.339,.117,.449),Basis.IDENTITY,.024)
		f.bevel(Vector3(x,.223,.097),Vector3(.29,.12,.229),Basis.IDENTITY,.017)
		# The jamb has through stones alternating with shorter stretchers,
		# and an unbroken rounded bead on the inside of the opening.
		for i in 5:
			var width:=.308 if i%2 else .232
			var reach:=.187+.025*sin(r*18.+i*2.72+s)
			var half:=width*.5
			_run(f,Vector3(s*(r+half+.023),.955+i*.34,0.),.321,PackedVector2Array([
				Vector2(-.019,-half),Vector2(reach-.03,-half),Vector2(reach,-half+.025),
				Vector2(reach,half-.025),Vector2(reach-.03,half),Vector2(-.019,half)
			]),.84 if i%2 else 1.03,true)
		_run(f,Vector3(s*(r+.031),1.65,0.),1.764,PackedVector2Array([
			Vector2(-.013,-.033),Vector2(.192,-.033),Vector2(.229,-.018),
			Vector2(.238,.0),Vector2(.229,.018),Vector2(.192,.033),Vector2(-.013,.033)
		]),1.09,true)
		f.pivot=Vector2(.69,0.)
		f.bevel(Vector3(x,2.425,.105),Vector3(.338,.115,.254),Basis.IDENTITY,.02)
		f.pivot=Vector2(1.15,0.)
		f.bevel(Vector3(x,2.537,.158),Vector3(.425,.153,.356),Basis.IDENTITY,.025)
		f.bevel(Vector3(x,.874,.123),Vector3(.369,.18,.28),Basis.IDENTITY,.028)
	return _seal(f,-1)

static func _seal(f,edition:int) -> ArrayMesh:
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=f._pos
	arr[Mesh.ARRAY_NORMAL]=f._nor
	arr[Mesh.ARRAY_TEX_UV]=f._uv
	arr[Mesh.ARRAY_TEX_UV2]=f._uv2
	arr[Mesh.ARRAY_INDEX]=f._idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	if edition>=0:_meshes[edition]=mesh
	return mesh


# The batch contains both roof boxes and annexes. Only the original house
# walls have the four-metre town atlas and unrotated local axes.
func install(batch,pitch:Array) -> void:
	# Reserve the full-depth balcony doors before placing the smaller
	# French guards. Both streams are in the same block-local coordinates.
	var rails:PackedFloat32Array=batch.buffers.get("promenade/street_orders",PackedFloat32Array())
	for i in range(0,rails.size(),20):
		var seat:=Vector3(rails[i+3],rails[i+7],rails[i+11])
		_galleries[Vector3i((seat*8.).round())]=true
	var data:PackedFloat32Array=batch.buffers.get("box/facade",PackedFloat32Array())
	for i in range(0,data.size(),20):
		var tag:=roundi(data[i+15]*256.)
		if tag>=128 or (tag&8)!=0:continue
		var w:=data[i]
		var h:=data[i+5]
		var d:=data[i+10]
		var start:=Vector3(data[i+3],data[i+7]-.5*h,data[i+11])
		var lot:=data[i+18]
		var edition:=edition_for(tag>>4,lot)
		var mask:=roundi(data[i+19])
		for side in 4:
			var normal:Vector3=[Z,X,-Z,-X][side]
			var run:=d if side%2==0 else w
			var span:=w if side%2==0 else d
			var right:=Y.cross(normal)
			var wall:=Wall.new()
			wall.buried=(mask&(1<<side))!=0
			wall.quoin=(mask&(1<<((side+3)%4)))==0
			wall.frame=Transform3D(Basis(right,Y,normal),start+normal*run*.5-right*span*.5)
			wall.width=span
			wall.columns=maxi(2,roundi(span/pitch[tag%8]))
			wall.floors=roundi(h*.25)
			wall.edition=edition
			wall.packed=PackedFloat32Array([data[i+12],data[i+13],data[i+14],h,w,d,lot,side*2048+edition*512])
			_sides.append(wall)
	if _sides.is_empty():
		free()
		return
	if not _material:
		_material=ShaderMaterial.new()
		_material.shader=TRIM
		for key in ["town_fronts","town_relief","grime","ashlar","ashlar_n","brick","brick_n","brick_r"]:
			_material.set_shader_parameter(key,batch.palette["facade"].get_shader_parameter(key))
	name="BayRelief"
	batch.root.add_child(self)

func _process(_delta:float) -> void:
	var camera:=get_viewport().get_camera_3d()
	if not camera or not is_visible_in_tree():return
	var eye:=to_local(camera.global_position)
	if eye.distance_squared_to(_last_eye)<9.:return
	_last_eye=eye
	if maxf(absf(eye.x),absf(eye.z))>RANGE+32.:
		for node in _draws.values():node.hide()
		return
	var groups:={}
	for wall in _sides:
		if wall.buried:continue
		var q:=wall.frame.affine_inverse()*eye
		var d:=wall.packed
		# Every wall owns only its left corner. Cull independently because
		# the masonry can still be visible from the street around the bend.
		var radial_sq:=RANGE*RANGE-q.x*q.x-q.z*q.z
		if wall.quoin and radial_sq>0. and (q.x<3. or q.z> -3.):
			var reach:=sqrt(radial_sq)
			if not groups.has(CORNER):groups[CORNER]=PackedFloat32Array()
			var blocks:PackedFloat32Array=groups[CORNER]
			var x:=wall.frame.basis.x
			var z:=wall.frame.basis.z
			for row in range(maxi(1,floori((q.y-reach)*.25)),mini(wall.floors,ceili((q.y+reach)*.25))):
				var p:=wall.frame.origin+Y*row*4.
				blocks.append_array(PackedFloat32Array([x.x,0.,z.x,p.x,0.,1.,0.,p.y,
					x.z,0.,z.z,p.z,d[0],d[1],d[2],d[3],d[4],d[5],d[6],d[7]+row*32]))
		if q.z< -3. or q.z>RANGE or q.x< -RANGE or q.x>wall.width+RANGE:continue
		var radius:=sqrt(maxf(0.,RANGE*RANGE-q.z*q.z))
		var width:=wall.width/wall.columns
		var right:=wall.frame.basis.x*width
		var normal:=wall.frame.basis.z
		for row in range(maxi(1,floori((q.y-radius)*.25)),mini(wall.floors,ceili((q.y+radius)*.25))):
			var dy:=row*4.+2.-q.y
			var half_span:=sqrt(maxf(.0,radius*radius-dy*dy))
			var first:=maxi(0,floori((q.x-half_span)/width))
			var end:=mini(wall.columns,ceili((q.x+half_span)/width))
			if first>=end:continue
			if not groups.has(wall.edition):groups[wall.edition]=PackedFloat32Array()
			var out:PackedFloat32Array=groups[wall.edition]
			var origin:=wall.frame.origin+Y*row*4.
			for col in range(first,end):
				var at:=origin+right*(col+.5)
				var lot:=d[6]
				if wall.edition==1 and _galleries.has(Vector3i((at*8.).round())): lot+=2.
				out.append_array(PackedFloat32Array([right.x,0.,normal.x,at.x,0.,1.,0.,at.y,
					right.z,0.,normal.z,at.z,d[0],d[1],d[2],d[3],d[4],d[5],lot,d[7]+row*32+col]))
	for key in _draws:
		if not groups.has(key):_draws[key].hide()
	for key in groups:
		if groups[key].is_empty():
			if _draws.has(key):_draws[key].hide()
			continue
		if not _draws.has(key):
			var node:=MultiMeshInstance3D.new()
			node.name="Casements"+str(key)
			var mesh:=MultiMesh.new()
			mesh.transform_format=MultiMesh.TRANSFORM_3D
			mesh.use_colors=true
			mesh.use_custom_data=true
			mesh.mesh=_die(key)
			node.multimesh=mesh
			node.material_override=_material
			_draws[key]=node
			add_child(node)
		var draw:=_draws[key]
		var buffer:PackedFloat32Array=groups[key]
		var count:=int(buffer.size()/20.)
		if draw.multimesh.instance_count!=count:draw.multimesh.instance_count=count
		draw.multimesh.buffer=buffer
		draw.show()
