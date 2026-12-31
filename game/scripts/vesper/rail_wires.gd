extends RefCounted
## The two lines use different traction. The old induction guideway has
## a parallel feeder loom, Meridian carries a staggered overhead contact.
const F=preload("res://scripts/relay_forge.gd")
const Plan=preload("res://scripts/vesper/plan.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDE:=[-1.,1.]
const STEEL:=Color("657885")
const IRON:=Color("2c383f")
const ZINC:=Color("a6b0aa")
const COPPER:=Color("af7047")
const GLASS:=Color("82b8af")
const RUST:=Color("9b5838")
const RUBBER:=Color("262931")
const FEED:=Color("515657")
const CONTACT:=5.71
const WIRE:=.026
const CENTRE:=2.96
const MAST:=2.62
const POSTS:=[.0,16.,48.,80.,112.,144.,176.,192.]
const TRUNK:=[Vector2(-1.19,19.35),Vector2(.25,19.35),Vector2(1.65,19.35)]
static var _coating:ShaderMaterial
static var _stock:={}
static func _mount(parent:Node3D,key:Vector3i,name:String,limit:float):
	if not _coating:
		_coating=ShaderMaterial.new()
		_coating.shader=preload("res://shaders/vesper/rail_wires.gdshader")
		_coating.set_shader_parameter("scale",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
		_coating.set_shader_parameter("rolled",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		_coating.set_shader_parameter("steel",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	var group:=Kit.mi(parent,_stock[key],_coating)
	group.name=name
	group.visibility_range_end=limit
	group.visibility_range_end_margin=12.
	group.extra_cull_margin=.04
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func local_line(parent:Node3D,cell:Vector2i):
	var aged:=Plan.district(cell) in [1,5]
	var variant:=posmod(hash(cell),3)
	var key:=Vector3i(-1,int(aged),variant)
	if not _stock.has(key):
		var f:=F.new()
		_induction(f,aged,variant)
		_stock[key]=Batch.near_mesh(f)
	_mount(parent,key,"Line 03 supply",296.)

static func meridian(parent:Node3D,k:int,lod:int,sample:Callable,length:float):
	if lod>1:return
	var key:=Vector3i(k,lod,0)
	if not _stock.has(key):
		var f:=F.new()
		_overhead(f,k,lod,sample,length)
		_stock[key]=Batch.near_mesh(f)
	_mount(parent,key,"Meridian contact",0.)

# Circular sweep with shared rings, including at the bottom of each sag.
# The guide is independent of the changing tangent, so turns never invert.
static func _cable(f:F,path:PackedVector3Array,r:float,guide:=Y,sides:=6,overhead:=false):
	var u:=.0
	for j in path.size():
		var p:=path[j]
		var tangent:=(path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		var a:=tangent.cross(guide).normalized()
		var b:=tangent.cross(a)
		if j>0:u+=p.distance_to(path[j-1])
		var start:=f._pos.size()
		for i in sides:
			var phi:=TAU*i/sides
			var n:=a*cos(phi)+b*sin(phi)
			f._v(p+n*r,n,Vector2(u,r*phi),Vector2(-1.,r) if overhead else Vector2.ZERO)
			if j==0:continue
			var first:=start+i
			var next:=start+(i+1)%sides
			f._idx.append_array([first-sides,first,next-sides,next-sides,first,next])

static func _span(f:F,a:Vector3,b:Vector3,r:float,sag:float,steps:int,slip:=.0):
	var path:=PackedVector3Array()
	for j in steps+1:
		var t:=float(j)/steps
		path.append(a.lerp(b,t)+4.*t*(1.-t)*(Z*slip-Y*sag))
	_cable(f,path,r,Y,5,true)

# Turned porcelain skirts, recessed neck, compression bolt and tie seat.
static func _pin(f:F,root:Vector3,height:float,inverted:=false):
	var turn:=Basis(X,PI) if inverted else Basis.IDENTITY
	var y:=turn.y*height
	f.paint(IRON,.42,.6)
	f.rod(root,root+y,.059,.051,7,false)
	f.paint(GLASS,.24,.17,0.,2)
	var profile:=[Vector2(.054,.05)]
	for i in 3:
		var h:=height*(.22+i*.218)
		profile.append_array([Vector2(.127,h),Vector2(.117,h+.032),Vector2(.062,h+.069)])
	f.turned(root,profile,8,turn)
	f.paint(ZINC,.35,.58)
	f.rod(root+y*.86,root+y*1.048,.088,.066,8,false)
	f.paint(IRON,.44,.53)
	f.rod(root+y-X*.159,root+y+X*.159,.062,.061,8,false)

static func _induction(f:F,aged:bool,variant:int):
	for j in POSTS.size()-1:
		var a:=Vector3(POSTS[j],0.,0.)
		var b:=Vector3(POSTS[j+1],0.,0.)
		var wear:=fposmod(variant*.492+j*.395,1.)
		var short:=float(b.x-a.x)/32.
		var paired:=j%3==0 or (aged and j==5)
		_pole(f,a,aged,paired,wear)
		for i in TRUNK.size():
			var p:=Vector3(0.,TRUNK[i].y,TRUNK[i].x)
			f.paint(COPPER if i==1 else FEED,.36,.53,0.,3)
			_span(f,a+p,b+p,.038,(.75+.136*i+.275*wear)*short*short,10,.018*(i+1))
		# Offset low-voltage lines run below the insulators and terminate
		# on the same brackets across the streaming boundary.
		for i in (5 if aged else 2):
			if i>=2 and (j==0 or j==6):continue
			var point:=_bundle(i)
			var loose:=sin(1.67*j+2.21*i+variant)*.231
			f.paint(RUBBER if i!=1 else FEED,.53,.13,0.,1)
			_span(f,a+point,b+point,.055 if i==0 else .032,(.61+i*.21+loose)*short*short,12,.047*i)
		if j==2 or (aged and j in [1,4,5]):
			_drop(f,a,wear,aged)

static func _bundle(i:int)->Vector3:
	return Vector3(.0,16.71-.26*(i/2),3.016+.437*(i%2))

static func _pole(f:F,p:Vector3,aged:bool,paired:bool,wear:float):
	for s:float in SIDE:
		if s<0. and not paired:continue
		var foot:=p+Vector3(0.,11.92,MAST*s)
		f.paint(IRON,.54,.58)
		f.bevel(foot-Z*s*.555,Vector3(.497,.344,1.81),Basis.IDENTITY,.046)
		f.paint(RUST if aged else STEEL,.51,.47)
		f.rod(foot-Y*.102,foot-Z*1.206*s-Y*.634,.095,.079,7)
		f.paint(ZINC,.38,.62)
		f.bevel(foot+Y*.218,Vector3(.512,.109,.567),Basis.IDENTITY,.025)
		f.paint(STEEL.lerp(Color("947057"),wear*.76 if aged else .18),.53,.46)
		f.rod(foot+Y*.24,foot+Y*7.418,.178,.126,10)
		f.paint(IRON,.48,.51)
		f.rod(foot+Y*.246,foot+Y*.724,.216,.199,9)
		f.rod(foot+Y*7.366,foot+Y*7.481,.151,.132,9)
		for side:float in SIDE:
			var stud:=foot+X*side*.188+Y*.258
			f.rod(stud,stud+Y*.081,.044,.041,6)
		f.paint(ZINC,.42,.54)
		for h:float in [.743,4.6,5.83,6.921]:
			f.rod(foot+Y*h,foot+Y*(h+.085),.19,.19,9,false)
		f.paint(IRON,.51,.6)
		f.rod(foot+Y*5.816,foot+Y*6.907-Z*1.747*s,.061,.048,7,false)
	# Forked crossarm keeps the pin line clear of the passing train.
	var crown:=p+Y*18.826
	var start:=-2.838 if paired else -1.707
	var width:=2.874-start
	var centre:=crown+Z*(start+.5*width)
	f.paint(RUST if aged else STEEL,.52,.48)
	f.box(centre,Vector3(.158,.179,width))
	for h:float in [-.085,.085]:
		f.paint(ZINC,.41,.53)
		f.box(centre+Y*h,Vector3(.236,.035,width+.024))
	for uv:Vector2 in TRUNK:_pin(f,crown+Z*uv.x+Y*.088,.436)
	# Two independent jaws over the arm and a pair of retaining studs.
	var jaw:=crown+Z*MAST
	f.paint(IRON,.53,.47)
	f.bevel(jaw+X*.133,Vector3(.08,.312,.53),Basis.IDENTITY,.022)
	f.paint(ZINC,.32,.61)
	for s:float in SIDE:
		var head:=jaw+Z*s*.197
		f.rod(head-X*.152,head+X*.212,.048,.048,6)
		f.rod(head+X*.172,head+X*.21,.068,.064,6)
	for i in (3 if aged else 1):
		var rack:=p+Vector3(.0,16.612-.26*i,3.067)
		f.paint(IRON,.53,.47)
		f.box(rack,Vector3(.146,.088,1.074))
		for k in (1 if i==2 else 2):
			var clip:=p+_bundle(2*i+k)
			f.paint(ZINC,.43,.58)
			f.rod(clip-X*.095,clip+X*.095,.081,.081,7)
	var stay:=p+Vector3(.0,16.571,3.536)
	f.paint(ZINC,.41,.56)
	f.rod(stay-X*.071,stay+X*.076,.083,.083,7)
	f.paint(RUST if aged else STEEL,.58,.51)
	f.rod(stay,stay-Y*1.157-Z*.916,.045,.046,7,false)

static func _drop(f:F,p:Vector3,wear:float,aged:bool):
	var box:=p+Vector3(0.,14.966,MAST+.312)
	f.paint(STEEL.lerp(RUST,wear*.71),.58,.44)
	f.bevel(box,Vector3(.717,1.178,.412),Basis.IDENTITY,.059)
	f.paint(IRON,.46,.51)
	f.box(box+Z*.216,Vector3(.686,1.003,.052))
	f.paint(ZINC,.44,.47)
	f.box(box+Z*.24,Vector3(.615,.948,.032))
	f.bevel(box+Y*.583+Z*.043,Vector3(.794,.096,.537),Basis(X,.067),.027)
	for i in 5:
		f.box(box+Z*.268+Y*(.297-.073*i),Vector3(.424,.031,.055),Basis(X,.32))
	for s:float in SIDE:
		f.paint(IRON,.52,.47)
		f.box(box+X*.339+Y*.315*s+Z*.19,Vector3(.076,.132,.113))
		var gland:=box+X*s*.19+Y*.629
		f.rod(gland,gland+Y*.092,.078,.064,8)
		f.paint(COPPER,.41,.55)
		f.rod(gland+Y*.078,gland+Y*.109,.071,.069,7)
		var arm:=box+Y*.422*s
		f.paint(STEEL,.54,.38)
		f.rod(arm-Z*.301,arm-Z*.301+Y*.094,.194,.193,9,false)
	f.paint(IRON,.48,.41)
	f.box(box+Z*.275-Y*.285,Vector3(.397,.133,.047))
	f.paint(COPPER,.41,.44)
	f.box(box+Z*.3-Y*.295,Vector3(.326,.081,.019))
	f.paint(Color("e0bc72"),.32,.16,.64)
	f.box(box+Z*.312-Y*.295+X*.074,Vector3(.118,.037,.01))
	# Stress-relief bends and the loop of spare communications cable.
	f.paint(RUBBER,.51,.13,0.,1)
	for s:float in SIDE:
		var a:=box+X*s*.19
		_cable(f,[a+Y*.56,a+Y*.81,a+Y*1.062+X*s*.122,a+Y*1.342+X*s*.177,
			a+Y*1.744+X*s*.177+Z*.08],.037,Z)
		_cable(f,[a-Y*.512,a-Y*.911,a-Y*1.317+Z*.047,a-Y*2.217-Z*.143,
			a-Y*2.674-Z*.233,a-Y*2.871-Z*.541,a-Y*2.943-Z*1.438],.041,X)
	if aged:
		var ring:=box-X*.573+Z*.059
		f.ring(ring,Z,.357,.038,20,5)
		f.ring(ring+Z*.092,Z,.332,.031,20,5)
		_cable(f,[ring-X*.346,ring-X*.251+Y*.46,ring-X*.108+Y*.94,ring+Y*1.744+Z*.022],.035,Z)
		f.paint(ZINC,.47,.58)
		f.box(ring+X*.319+Z*.03,Vector3(.093,.158,.217))

# Meridian. The tensioned lower wire spans straight from registration arm
# to registration arm. Shorter chords hold the wire over the collector on
# the 70 m curves. All the dropper ends coincide with messenger rings.
static func _anchor(t:Transform3D,side:float,j:int)->Vector3:
	return t*Vector3(0.,CONTACT,side*CENTRE+(.121 if j%2==0 else -.121))

static func _overhead(f:F,k:int,lod:int,sample:Callable,length:float):
	var bays:=24 if k>=2 else 8
	var interval:=length/bays
	var every:=4 if k>=2 else 2
	var rise:=.48
	var sag:=.144 if k>=2 else .273
	for j in bays:
		var t:Transform3D=sample.call(k,interval*j)
		var u:Transform3D=sample.call(k,interval*(j+1))
		for s:float in SIDE:
			var from:=_anchor(t,s,j)
			var to:=_anchor(u,s,j+1)
			var post:=t*Vector3(0.,0.,s*5.798)
			var lateral:=t.basis.z*s
			var gantry:=j%every==0
			var stand:=post+Y*6.334
			if not gantry:
				f.paint(STEEL,.46,.56)
				f.rod(post-Y*.11,stand+Y*.496,.154,.103,8)
				f.paint(IRON,.45,.52)
				f.box(post+Y*.084,Vector3(.407,.399,.416),t.basis)
				f.rod(post+Y*4.875,stand-lateral*1.791,.069,.058,7,false)
				if lod==0:
					f.paint(ZINC,.38,.57)
					for h:float in [.27,4.815,6.322]:
						f.rod(post+Y*h,post+Y*(h+.11),.173,.159,7,false)
					f.paint(RUST,.48,.44)
					f.rod(stand+Y*.371,stand+Y*.501,.118,.118,8)
			else:
				stand+=Y*.445
			var pin:=from+Y*rise
			var socket:=pin+lateral*.558+Y*.087
			f.paint(ZINC,.39,.53)
			f.rod(stand,socket,.082,.062,7)
			if lod==0:
				f.paint(IRON,.44,.58)
				f.rod(socket,pin,.059,.05,7)
				f.rod(socket,from+lateral*.134+Y*.094,.052,.041,7)
				f.paint(GLASS,.25,.19,0.,2)
				for i in 4:
					var c:=socket.lerp(stand,.153+.052*i)
					f.rod(c,c+lateral*.054,.138,.091,8)
				f.paint(ZINC,.39,.64)
				f.rod(pin-t.basis.x*.127,pin+t.basis.x*.127,.066,.066,7)
				f.rod(from+Y*.019,from+lateral*.183+Y*.125,.043,.036,7,false)
			else:
				f.rod(socket,from+Y*.019,.052,.041,6,false)
			f.paint(COPPER,.29,.68,0.,3)
			# The lower cardinal vertex sits on the shoe for every heading.
			var start:=f._uv2.size()
			f.rod(from,to,WIRE,WIRE,8,false)
			for v in range(start,f._uv2.size()):f._uv2[v]=Vector2(-1.,WIRE)
			f.paint(FEED,.33,.52,0.,3)
			_span(f,pin,to+Y*rise,.035,sag,8 if lod==0 else 4)
			if lod==0:
				for q:float in [.25,.5,.75]:
					var a:=from.lerp(to,q)
					var b:=a+Y*(rise-4.*sag*q*(1.-q))
					f.paint(ZINC,.38,.52)
					f.rod(a,b,.016,.016,5,false)
					var axis:=(to-from).normalized()
					f.paint(IRON,.42,.61)
					f.rod(b-axis*.076,b+axis*.076,.05,.046,6,false)
		# Isolated auxiliary feed stays on the inside of the bow truss.
		var arm:=t*Vector3(.0,4.511,-6.246)
		var next:=u*Vector3(.0,4.511,-6.246)
		f.paint(ZINC,.41,.44)
		f.rod(arm,arm+t.basis.z*.579,.065,.055,7)
		f.paint(RUBBER,.51,.15,0.,1)
		_span(f,arm,next,.049,.31 if k>=2 else .591,6)

# The vehicle batches use 1.16x vertical scale and a 1.29 m bogie datum.
# Keep the collector shoe on the underside of the tensioned wire.
static func collector(f:F):
	var top:=(CONTACT-WIRE-1.29)/1.16
	var elbow:=Vector3(.678,top-.368,0.)
	var crown:=Y*(top-.133)
	f.paint(IRON,.43,.57)
	f.bevel(Y*3.046,Vector3(1.153,.159,.9),Basis.IDENTITY,.038)
	for s:float in SIDE:
		var base:=Vector3(-.357,3.231,.304*s)
		f.paint(GLASS,.28,.27)
		f.rod(base-Y*.132,base,.096,.069,7)
		f.paint(ZINC,.38,.64)
		f.rod(base,elbow+Z*.249*s,.055,.047,7)
		f.paint(IRON,.35,.58)
		f.rod(elbow+Z*.249*s,crown+Z*.411*s,.041,.036,6)
		f.rod(crown+Z*.411*s,crown+Z*.411*s+Y*.083,.052,.052,6)
		f.rod(crown+Z*.836*s+Y*.067,crown+Z*1.021*s-Y*.035,.041,.027,6)
	f.paint(STEEL,.39,.51)
	f.rod(elbow-Z*.322,elbow+Z*.322,.082,.082,8)
	f.box(crown+Y*.069,Vector3(.207,.061,1.747))
	f.paint(COPPER,.34,.64)
	f.box(crown+Y*.112,Vector3(.151,.042,1.689))
