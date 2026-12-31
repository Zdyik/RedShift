extends RefCounted
## Kerbside distribution and subscriber drops. A street owns its west and
## north runs. Their cross-street tails land on the neighbouring shop wall.
## Persistent block IDs select a kit, never rebased camera coordinates.
const Plan=preload("res://scripts/vesper/plan.gd")
const Bridge=preload("res://scripts/vesper/motor_bridge.gd")
const Gear=preload("res://scripts/vesper/pole_gear.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const HEIGHT:=12.25
# The lamp-to-lamp service carriers reach 9.205 m; the closest walkers
# are at 10.32 m. Leave the pole and its conduit between those lanes.
const SETBACK:=9.48
const FRONT:=14.
const TOWER:=Color("8f938e")
const OXIDE:=Color("a45636")
const ZINC:=Color("829399")
const SLATE:=Color("3d494c")
const RUBBER:=Color("212128")
const BRONZE:=Color("af8756")
const BOOT:=Color("21333c")
const INSULATOR:=Color("9daa9e")
const SHEATH:=[Color("383c42"),Color("282c33"),Color("4c514f"),Color("23202b"),Color("44302a"),Color("27282e"),Color("292c2d"),Color("17222b"),Color("41332f"),Color("191c21"),Color("424b48")]
const RADIUS:=[.022,.021,.024,.029,.024,.043,.033,.026,.028,.021,.028]
# Attachment points avoid shop doors, the lamp bases and the two rear alleys.
# The short kit starts beyond the landing arch at 34 m.
const BAYS:=[
	[57.5,86.,125.,162.5],
	[28.,62.,87.,114.,156.],
	[30.,66.,105.,129.,161.],
]
const RATES:=[74,96,34,70,43,99]
const MAIN:=[1,2,0,1,0,3]
const AXES:=[Basis(Z,Y,-X),Basis(-X,Y,-Z)]
const ORIGIN:=[Vector3(SETBACK,.12,0.),Vector3(192.,.12,SETBACK)]
const NEIGHBOUR:=[Vector2i.LEFT,Vector2i.UP]
static var _runs:Dictionary={}
static var _tails:Dictionary={}
static var _service:Dictionary={}

static func _available(cell:Vector2i,axis:int)->bool:
	# Longitudinal wires cannot share the footprint of the bearing frames.
	# The lower transit line has outriggers right over both pavements.
	if axis==0:return not Plan.express_x(cell.x)
	return not (Plan.express_z(cell.y) or cell.y%4==0 or Bridge.crossing(cell) or Bridge.crossing(cell+Vector2i.RIGHT))

static func _layout(cell:Vector2i,district:int,axis:int)->Vector3i:
	if not _available(cell,axis):return Vector3i(-1,0,0)
	var across:Vector2i=cell+NEIGHBOUR[axis]
	var landing:bool=Plan.STOPS[district]==cell and axis==0
	var key:=hash(Vector3i(cell.x,axis+349,cell.y))
	if not landing and (key%100)>=RATES[district]:return Vector3i(-1,0,0)
	var gate:bool=landing or (axis==0 and hash(Vector2i(cell.y,cell.x))%11==6)
	var model:=0 if gate else 1+((key>>9)&1)
	var kind:int=MAIN[district]
	if not landing:
		kind=clampi(kind+int(((key>>14)%5)==0)-int(((key>>21)%4)==1),0,3)
	var crossing:bool=Plan.valid(across) and not Plan.square(across) and (landing or kind>=2 or (key&4)!=0)
	return Vector3i(kind,model,int(crossing))

static func _prepare(kit:Vector3i)->Vector2i:
	var key:=Vector2i(kit.x,kit.y)
	if not _runs.has(key):_runs[key]=_feeder(kit.x,kit.y)
	if kit.z and not _tails.has(key):_tails[key]=_subscribers(kit.x,kit.y)
	return key

# Cache only the shared pieces. Nothing enters the scene or the physics world.
static func warm(cell:Vector2i,district:int)->void:
	for axis in 2:
		var kit:=_layout(cell,district,axis)
		if kit.x<0:continue
		_prepare(kit)
		for i in BAYS[kit.y].size():Gear.detail(HEIGHT,kit.x,(i+kit.y*2)%7)

static func build(b:Batch,cell:Vector2i,district:int)->void:
	for axis in 2:
		var kit:=_layout(cell,district,axis)
		if kit.x<0:continue
		var frame:=Transform3D(AXES[axis],ORIGIN[axis])
		var key:=_prepare(kit)
		_mount(b,frame,_runs[key],"Local distribution")
		if kit.z:
			_mount(b,frame,_tails[key],"Subscriber drops")
		var stations:Array=BAYS[kit.y]
		for i in stations.size():
			var d:float=stations[i]
			b.solid(frame*Vector3(d,HEIGHT*.5,0.),Vector3(.42,HEIGHT,.42))
			# Cull per post. At eye height the cabinet will be much nearer
			# than the centre of the feeder mesh (up to half a block away).
			var close:=Kit.mi(b.root,Gear.detail(HEIGHT,kit.x,(i+kit.y*2)%7),Gear.material())
			close.name="Pole fasteners and terminations"
			close.transform=frame*Transform3D(Basis.IDENTITY,X*d)
			close.visibility_range_end=29.
			close.visibility_range_end_margin=3.
			close.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _mount(b:Batch,frame:Transform3D,mesh:ArrayMesh,label:String):
	var item:=Kit.mi(b.root,mesh,Gear.material())
	item.name=label
	item.transform=frame
	item.visibility_range_end=285.
	item.visibility_range_end_margin=18.
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _pole(f:F,kind:int,spec:int):
	var old:=kind>=2
	f.paint(TOWER.darkened(.067*(spec%3)),.79,.04,0.,10 if old else 3)
	f.rod(Vector3.ZERO,Y*HEIGHT,.17,.116,14)
	# Grouted pedestal, steel shoe, split collar and anchor heads. A drip
	# edge keeps the join visibly separate from the vertical concrete.
	f.paint(Color("646459"),.74,.076,0.,3)
	f.rod(-Y*.014,Y*.13,.35,.31,14)
	f.paint(SLATE,.5,.46,0.,5)
	f.rod(Y*.118,Y*.175,.299,.298,14)
	f.rod(Y*.167,Y*.416,.221,.193,14)
	f.paint(ZINC,.41,.59,0.,5)
	f.rod(Y*.405,Y*.447,.209,.208,14)
	for i in 6:
		var stud:=Y*.172+X.rotated(Y,TAU*i/6.)*.256
		f.rod(stud,stud+Y*.037,.028,.027,6)
	f.paint(Color("bc8541"),.54,.22,0.,11)
	f.rod(Y*.757,Y*1.077,.182,.181,16,false)
	f.paint(BOOT,.47,.35,0.,5)
	for h:float in [.742,1.076,1.822]:
		f.rod(Y*h,Y*(h+.021),.186,.186,12)
	# Continuous pull tube up to the junction box on the upper assembly.
	var conduit:=Vector3(-.158,0.,.092)
	f.paint(ZINC,.43,.6,0.,5)
	f.rod(conduit+Y*.286,conduit+Y*2.70,.031,.031,8,false)
	for h:float in [.493,1.811]:
		f.paint(BRONZE,.52,.52,0.,5)
		f.rod(conduit+Y*h,conduit+Y*(h+.071),.044,.044,8)
	Gear.fit(f,HEIGHT,kind,0,spec)

static func _feeder(kind:int,model:int)->ArrayMesh:
	var f:=F.new()
	var anchors:=Gear.sockets(HEIGHT,kind)
	var plan:Array=BAYS[model]
	for i in plan.size():
		var station:=X*float(plan[i])
		f.at=Transform3D(Basis.IDENTITY,station)
		_pole(f,kind,(i+model*2)%7)
		f.at=Transform3D.IDENTITY
		if i>0:_span(f,X*float(plan[i-1]),station,anchors,kind,model*7+i)
		if i==0 or i==plan.size()-1:
			# At the last pole the primary phases leave the street run and
			# enter a weatherhead mounted to the concrete shop parapet.
			_weatherhead(f,station,anchors,i==0)
		if kind>=1 and (i==1 or (i>1 and kind>=2)):
			_drop(f,station,anchors,kind,i,false)
	return Batch.near_mesh(f)

static func _subscribers(kind:int,model:int)->ArrayMesh:
	var f:=F.new()
	var anchors:=Gear.sockets(HEIGHT,kind)
	var plan:Array=BAYS[model]
	for i in range(mini(plan.size(),[1,2,3,4][kind])):
		_drop(f,X*float(plan[i]),anchors,kind,i,true)
	return Batch.near_mesh(f)

# Sweep shared rings along a smooth cable. Endpoint tangents come from
# the same sag and crosswind functions as the wire centres. Longitudinal
# texture coordinates use integrated arc length, including slack.
# Fourth-order catenary approximation. The correction matters most on
# short, slack service returns. The specified sag stays exact at mid-span.
static func _curvature(delta:Vector3,sag:float)->float:
	return minf(.117,1.33333*sag*sag/maxf(.01,delta.x*delta.x+delta.z*delta.z))

static func _bend(t:float,k:float)->float:
	var u:=2.*t-1.
	return (1.-u*u)*(1.+k*u*u)

static func _slope(t:float,k:float)->float:
	var u:=2.*t-1.
	return -4.*u*(1.-k+2.*k*u*u)

static func _point(a:Vector3,b:Vector3,sag:float,wind:float,t:float)->Vector3:
	var lateral:=(b-a).cross(Y).normalized()
	return a.lerp(b,t)+(lateral*wind-Y*sag)*_bend(t,_curvature(b-a,sag))

static func _axis(a:Vector3,b:Vector3,sag:float,wind:float,t:float)->Vector3:
	var lateral:=(b-a).cross(Y).normalized()
	return (b-a+(lateral*wind-Y*sag)*_slope(t,_curvature(b-a,sag))).normalized()

static func _wire(f:F,a:Vector3,b:Vector3,r:float,sag:float,wind:float,steps:int,facets:int=5):
	var offset:=(b-a).cross(Y).normalized()
	var bend:=offset*wind-Y*sag
	var curvature:=_curvature(b-a,sag)
	var k:=f._pos.size()
	var metres:=.0
	var prev:=a
	var circle:=PackedVector2Array()
	var stride:=facets+1
	for j in stride:
		var angle:=TAU*j/facets
		circle.append(Vector2(cos(angle),sin(angle)))
	for i in steps+1:
		var t:=float(i)/steps
		var point:=a.lerp(b,t)+bend*_bend(t,curvature)
		var tangent:=(b-a+bend*_slope(t,curvature)).normalized()
		var side:=tangent.cross(Y).normalized()
		var down:=tangent.cross(side)
		metres+=prev.distance_to(point)
		prev=point
		for j in stride:
			var normal:=side*circle[j].x+down*circle[j].y
			f._v(point+normal*r,normal,Vector2(TAU*j*r/facets,metres),Vector2(1.e3,r))
		if i>0:
			for j in facets:
				var q:=k+j
				f._idx.append_array([q,q+stride,q+1,q+1,q+stride,q+stride+1])
			k+=stride

static func _sag(j:int,seed:int,length:float)->float:
	var scale:=clampf(length/34.,.72,1.26)
	var spans:=[.59,.53,.57,.94,1.38,1.42,.76,.778,1.726,.474,.402]
	var wobble:=sin(float(seed*79+j*37))*.11
	# Lower telecom lines pass the 7.08 m lamp arms on the road side.
	if j in [7,9,10]:return float(spans[j])+wobble*.52
	return scale*(spans[j]+wobble)

static func _span(f:F,base:Vector3,end:Vector3,anchors:PackedVector3Array,kind:int,seed:int):
	for j in anchors.size():
		var a:=base+anchors[j]
		var b:=end+anchors[j]
		var sag:=_sag(j,seed,end.x-base.x)
		var wind:=(.044 if j<5 else .093)*sin(seed*13.+j*2.7)
		var radius:float=RADIUS[j]
		f.paint(SHEATH[j],.46 if j<3 else .62,.11,0.,4)
		_wire(f,a,b,radius,sag,wind,14 if j<5 else 18)
		if j==5:
			# A second figure-eight carrier clipped below the loaded cable.
			f.paint(Color("343439"),.48,.17,0.,4)
			_wire(f,a-Y*.071,b-Y*.071,.021,sag,wind,18)
			f.paint(Color("7b7773"),.42,.56,0.,5)
			for i in range(1,9):
				var t:=i/9.
				var point:=_point(a,b,sag,wind,t)-Y*.028
				var axis:=_axis(a,b,sag,wind,t)
				f.rod(point-axis*.036,point+axis*.036,.076,.076,7,false)
				var eye:=point-Y*.062
				f.rod(eye-axis*.018,eye+axis*.018,.032,.032,5)
			_retrofit(f,a,b,sag,wind,seed,kind)
		if kind==3 and j==8:
			var t:=.27 if seed%2 else .73
			var at:=_point(a,b,sag,wind,t)
			var axis:=_axis(a,b,sag,wind,t)
			f.paint(BOOT,.54,.21,0.,Gear.BAKELITE)
			f.rod(at-axis*.308,at+axis*.308,.094,.094,10)
			for d:float in [-1.,1.]:
				f.paint(ZINC,.43,.59,0.,5)
				var centre:=at+axis*(d*.24)
				f.rod(centre-axis*.023,centre+axis*.023,.101,.101,8)
				f.paint(RUBBER,.49,.11,0.,Gear.GASKET)
				f.rod(at+axis*(d*.295),at+axis*(d*.438),.089,.037,8,false)

# A late subscriber line hangs below the shared messenger in the old
# industrial wards. Keep the slack loop on the building side, away from
# the road lamps. Walk the live slope at the splice so both straps seat.
static func _retrofit(f:F,a:Vector3,b:Vector3,sag:float,wind:float,seed:int,kind:int):
	var first:=seed%3!=0
	var distance:=2.76+.416*(seed%4)
	var t:=distance/(b.x-a.x)
	if not first:t=1.-t
	var pin:=_point(a,b,sag,wind,t)
	var axis:=_axis(a,b,sag,wind,t)
	var up:=Z.cross(axis).normalized()
	var joint:=pin-up*.284
	f.paint(SLATE,.53,.23,0.,Gear.BAKELITE)
	f.rod(joint-axis*.513,joint+axis*.512,.154,.139,14)
	f.paint(RUBBER,.54,.15,0.,Gear.GASKET)
	f.rod(joint-axis*.027,joint+axis*.027,.155,.155,14)
	for s:float in [-1.,1.]:
		var end:=joint+axis*(s*.51)
		f.paint(RUBBER,.52,.12,0.,Gear.GASKET)
		f.rod(end,end+axis*(s*.167),.133,.061,12)
		for i in 3:
			var neck:=end+axis*(s*(.041+i*.042))
			f.rod(neck-axis*.011,neck+axis*.011,.135-.019*i,.135-.019*i,12,false)
		f.paint(Color("7c6350"),.39,.54,0.,5)
		var strap:=joint+axis*(s*.329)
		f.rod(strap-axis*.032,strap+axis*.032,.165,.165,14,false)
		f.rod(strap+up*.128,strap+up*.299,.039,.039,5,false)
		var clamp_at:=_point(a,b,sag,wind,t+axis.x*s*.329/(b.x-a.x))-up*.035
		f.rod(clamp_at-axis*.041,clamp_at+axis*.041,.093,.092,12)
		# Rolled band ends fold back to lock against a side-mounted screw.
		var normal:=axis.cross(up)
		var tab:=strap+normal*.161
		f.paint(SLATE,.52,.47,0.,5)
		f.box(tab,Vector3(.071,.098,.043),Basis(axis,up,normal))
		f.paint(ZINC,.37,.58,0.,5)
		f.rod(tab+normal*.017,tab+normal*.044,.024,.023,6)
	var left:=joint-axis*.653
	var right:=joint+axis*.653
	var loose:=1.982+.186*(seed%4)
	f.paint(Color("252831"),.41,.12,0.,4)
	_wire(f,a-Y*.073,left,.037,(.337 if first else loose),-.165,14 if first else 19)
	_wire(f,right,b-Y*.073,.037,(loose if first else .404),-.154,19 if first else 14)
	if kind==2 and not first:return
	# Slack for repairing a splice. This loop rests in its two retaining
	# clips and is suspended from the closure above, with an uneven return.
	var radius:=.336+.038*(seed%3)
	var hub:=joint-up*(radius+.198)
	var tilted:=(Z+up*(.091-.067*(seed%3))).normalized()
	var tangent:=tilted.cross(axis).normalized()
	f.paint(Color("1d2126"),.51,.09,0.,4)
	f.ring(hub,tilted,radius,.033,24,5)
	f.ring(hub+Z*.046-up*.021,tilted,radius+.027,.018,23,4)
	for s:float in [-1.,1.]:
		var seat:=hub+axis*(s*radius)
		var boot:=joint+axis*(s*.603)-up*.049
		# Two tails run into the rubber end boots, while stainless
		# binding clips carry the loop's weight at its upper quadrants.
		f.paint(RUBBER,.49,.12,0.,4)
		Gear._jumper(f,seat,seat+tangent*.34,boot-up*.209,boot,.022,7)
		f.paint(OXIDE if first else ZINC,.51,.49,0.,5)
		var mount:=hub+(axis*(s*.61)+tangent*.793)*radius+Z*.022
		var along:=(axis*.793-tangent*(s*.61)).normalized()
		f.rod(mount-along*.023,mount+along*.023,.067,.067,7)
		f.rod(mount,joint+axis*(s*.324)-up*.099,.018,.017,5,false)
		var wrap:=seat+Z*.021
		f.rod(wrap-tangent*.021,wrap+tangent*.021,.063,.059,7)

static func _weatherhead(f:F,station:Vector3,anchors:PackedVector3Array,starts:bool):
	var turn:=1. if starts else -1.
	# At the market gate the first pole stands beside the projecting
	# billboard. Drop below its metal sill before turning into the wall.
	var by_board:=starts and station.x>50.
	var wall:=station+X*(turn*(8.52 if by_board else 3.17))+Y*9.-Z*(FRONT-SETBACK)
	f.paint(SLATE,.52,.41,0.,5)
	f.bevel(wall+Z*.083,Vector3(1.99,.496,.194),Basis.IDENTITY,.044)
	f.paint(TOWER,.37,.58,0.,5)
	f.box(wall+Z*.235,Vector3(1.874,.112,.23))
	for j in 3:
		var p:=wall+X*(turn*.636*(j-1))
		f.paint(INSULATOR,.31,.21,0.,7)
		f.rod(p+Z*.233,p+Z*.507,.074,.056,9)
		f.paint(BRONZE,.46,.51,0.,8)
		f.rod(p+Z*.372,p+Z*.414,.091,.094,8)
		f.paint(SHEATH[j],.43,.13,0.,4)
		var slack:float=[3.11,1.96,1.63][j] if by_board else .51+.093*j
		_wire(f,station+anchors[j],p+Z*.465,.023,slack,.044,18 if by_board else 12)
		# Curved weather sheds project clear of the wet backplate.
		f.paint(INSULATOR,.31,.11,0.,Gear.CHINA)
		f.rod(p+Z*.262,p+Z*.298,.089,.062,9,false)
		f.paint(BOOT,.47,.11,0.,Gear.GASKET)
		f.rod(p+Z*.49,p+Z*.54,.061,.041,8)
	f.paint(BOOT,.48,.09,0.,4)
	f.rod(wall-Y*1.39+Z*.092,wall+Z*.092,.075,.075,8)
	f.paint(SLATE,.47,.51,0.,5)
	f.bevel(wall-Y*1.38+Z*.13,Vector3(.566,.734,.327),Basis.IDENTITY,.048)
	f.paint(ZINC,.49,.43,0.,Gear.HATCH)
	f.panel(wall-Y*1.38+Z*.296,Vector2(.489,.618))
	f.paint(TOWER,.41,.56,0.,5)
	f.box(wall-Y*.998+Z*.149,Vector3(.601,.042,.357))
	for y:float in [-.298,-.884]:
		f.rod(wall+Y*y+Z*.092,wall+Y*(y+.044)+Z*.092,.087,.087,8)

static func _drop(f:F,station:Vector3,anchors:PackedVector3Array,kind:int,index:int,across:bool):
	# Each drop seats on a cleat on a real facade, with room for the sign
	# blade and the alley cut between the two lots. The tall wall fitting
	# is above the roller doors but below the first elevated billboard.
	var outward:=1. if across else -1.
	var face:=-Z*outward
	var x:float=clampf(station.x+([4.6,-5.1,6.2,-4.5,4.2][index] if across else 2.6),26.,166.)
	if x>85. and x<107.:x=83. if x<96. else 109.
	if x>132. and x<147.:x=128.
	if x>46. and x<59.:x=63.
	var wall:=X*x+Z*(SETBACK+outward*FRONT)+Y*(7.835+.353*sin(index*7.))
	var axis:=Basis(Y.cross(face),Y,face)
	f.paint(SLATE,.51,.42,0.,5)
	f.bevel(wall+face*.067,Vector3(.491,.842,.186),axis,.038)
	f.paint(TOWER,.49,.52,0.,5)
	f.box(wall+face*.152-Y*.074,Vector3(.394,.576,.065),axis)
	f.rod(wall+face*.25,wall-Y*1.162+face*.25,.043,.043,7)
	f.paint(BRONZE,.42,.59,0.,8)
	for h:float in [-.954,-.432]:
		f.box(wall+Y*h+face*.14,Vector3(.121,.054,.312),axis)
	var feed:=2 if across else 0
	if kind==1:feed=4 if across else 3
	if kind>=2:feed=7 if across else 5
	var count:=1+(1 if kind>=2 else 0)+(1 if kind==3 else 0)
	for i in count:
		var at:=wall+Y*(.266-i*.197)+face*.338
		f.paint(INSULATOR,.34,.13,0.,7)
		f.rod(at-face*.208,at,.061,.05,7)
		f.paint(BRONZE,.42,.54,0.,Gear.COPPER)
		f.rod(at-face*.091,at-face*.063,.067,.069,8)
		var pin:=feed
		if kind==3 and i>0:pin=10 if across else 8
		var rise:=Y*(i*.045)
		var a:=station+anchors[pin]-rise
		var end:=at-face*.044
		var droop:=(.888+.271*i if across else .538+.136*i)+.126*sin(9.*index+3.*i)
		f.paint(SHEATH[pin],.53,.06,0.,4)
		_wire(f,a,end,.027 if i==0 else .018,droop,.118*sin((i+1.)*4.27),15 if across else 9)

# Each loading bay already has a cable hook. Match the coordinates on
# both walls and assemble all spans of one design in a single draw.
static func alley(b:Batch,poses:Dictionary,district:int):
	var tier:int=MAIN[district]
	for variant in poses:
		var key:=Vector2i(tier,variant)
		if not _service.has(key):_service[key]=_alley_kit(tier,variant)
		# Straight runs and fixed street furniture use this material too.
		# Only these suspended spans have a positive catenary in CUSTOM.r.
		var curves:=[]
		curves.resize(poses[variant].size())
		curves.fill(Color(_alley_sag(tier,variant),0.,0.,0.))
		F.many(b.root,"Back lane connections",_service[key],Gear.material(),poses[variant],curves,174.,false,6.,500.)

static func _alley_sag(kind:int,variant:int)->float:
	return 1.38+variant*.24+kind*.067

static func _alley_kit(kind:int,variant:int)->ArrayMesh:
	var f:=F.new()
	var a:=Vector3(0.,7.92,-4.66)
	var b:=Vector3(2.4,7.92,4.66)
	var lit:=variant==0
	var sag:=_alley_sag(kind,variant)
	var wind:=.112-.077*variant
	for s:float in [-1.,1.]:
		var face:=-Z*s
		var point:=(a if s<0. else b)-face*.324
		f.paint(SLATE,.48,.59,0.,5)
		f.bevel(point,Vector3(.54,.727,.172),Basis.IDENTITY,.033)
		f.paint(OXIDE if kind>=2 else ZINC,.43,.57,0.,5)
		f.box(point+face*.124,Vector3(.227,.683,.164))
		for h:float in [-.21,0.,.21]:
			var peg:=point+Y*h+face*.134
			f.paint(INSULATOR,.38,.16,0.,7)
			f.rod(peg,peg+face*.223,.057,.052,7)
			f.paint(BOOT,.47,.21,0.,4)
			f.rod(peg+face*.132,peg+face*.174,.069,.069,7)
	# Mark fixed brackets, whole wire rings, and whole rigid lanterns.
	# The UV channels remain available for the material on every part.
	for k in f._col.size():f._col[k].a=0.
	for j in 2+int(kind>0)+int(kind>=2):
		var offset:=Y*float([0.,.21,-.21,-.21][j])
		var loose:float=[sag,.62,sag+.036,sag+.43][j]
		var slide:float=[wind,.035,.047,.221][j]
		f.paint(SHEATH[j],.51,.12,0.,4)
		var first:=f._pos.size()
		_wire(f,a+offset,b+offset,.031 if j==0 else .018,loose,slide,18,5)
		for ring in 19:
			for k in 6:f._col[first+ring*6+k].a=(1+j*20+ring)/255.
	if lit:
		for i in range(1,6):
			var first:=f._pos.size()
			var t:=i/6.
			var pick:=_point(a,b,sag,wind,t)
			var lens:=pick-Y*.223
			f.paint(BOOT,.47,.42,0.,5)
			f.rod(pick+Y*.039,lens+Y*.067,.046,.058,8)
			f.paint(ZINC,.42,.53,0.,5)
			f.rod(lens+Y*.083,lens+Y*.139,.133,.062,10)
			f.rod(lens-Y*.118,lens-Y*.079,.067,.097,10)
			f.paint(Color("ffd195") if i%2 else Color("f39f70"),.3,.08,1.21)
			f.rod(lens-Y*.091,lens+Y*.09,.071,.076,12,false)
			f.paint(SLATE,.38,.46,0.,5)
			for k in 4:
				var guard:=lens+Z.rotated(Y,k*PI*.5)*.086
				f.rod(guard-Y*.087,guard+Y*.093,.009,.009,4,false)
			for k in range(first,f._pos.size()):f._col[k].a=(100+i)/255.
	return Batch.near_mesh(f)
