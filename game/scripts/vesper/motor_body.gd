extends RefCounted
## Vesper road fleet. The ground plane bisects each flattened tread.
## Negative Z is forward. The dies share a panel builder so the
## commuter mesh, close mesh, sockets and wheel motion agree in metres.
const F = preload("res://scripts/relay_forge.gd")
const Wheels = preload("res://scripts/vesper/motor_wheels.gd")
const Trim = preload("res://scripts/vesper/motor_trim.gd")
const Coachwork = preload("res://scripts/vesper/motor_coachwork.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := Color("101820")
const RUBBER := Color("0a1117")
const STEEL := Color("84939e")
const EDGE := Color("d0d1ca")
const AMBER := Color("ff9e36")
const TAXI:=0
const GT:=1
const VAN:=2
const TRAIL:=3
const SALOON:=4
const CITY:=5
const TRUCK:=6
const PAINT:=8
const CARBON:=16
const SECONDARY:=22
const ESTATE:=7
const MICROVAN:=8
const MUSCLE:=9
const HYPER:=10
const CROSS:=11
const SHUTTLE:=12
const CHILLER:=13
const SERVICE:=14
const RALLY:=15
const LWB:=16
const DUO:=17
const NAMES := ["MICA / TAXI","LANCET / GT","PACKET / CARGO","KARST / 4X4",
	"VIGIL / EXECUTIVE","PEBBLE / CITY","TRESTLE / UTILITY",
	"ARDEN / ESTATE","NEST / MICROVAN","HATCHET / MUSCLE",
	"CIRRUS / R","BRANT / CROSS","ORIEL / SHUTTLE",
	"RIME / CHILLER","GANTRY / SERVICE","FEN / RALLY",
	"REGENT / LWB","PIP / DUO"]
const LIVERIES := [
	["ecae34","d98429","ffc661","ffb62a","d8b85a","ffd65d"],
	["e73816","ebebdf","1d5895","f5871a","673286","06afb3"],
	["d6d7c6","83b8b8","b95c38","736850","315266","9aafbb"],
	["956432","444e38","ad5129","60757e","c0b390","455261"],
	["234c62","66495b","24504c","d6cbb5","842e46","202433"],
	["4eb5a0","cf7e90","ece2be","dd6330","6981ae","ebbd49"],
	["a45532","b7aa85","36656b","354555","909789","994537"],
	["28534f","e1dbcf","993735","243243","72818b","85786b"],
	["f3e8cf","397677","97a7a5","e8bc55","8c4433","324759"],
	["a43723","172535","694d36","788c63","ddb56c","52475d"],
	["89afa8","dddde9","c65116","362943","233338","c1d435"],
	["4d6064","933147","d1cfc3","20242a","7c807e","326598"],
	["283644","303235","ccced0","495555","613748","877872"],
	["c8d5db","487b90","e1d6c1","c5663b","206660","4c5d70"],
	["e59f3e","be4b29","e0dfc8","737b64","3e687e","c68241"],
	["e6dbce","245792","cc432b","86a59e","414854","efb630"],
	["282833","364243","161a21","643942","cfc0a3","444965"],
	["ebb959","e0d7ce","468583","b7654f","455a72","98ac86"]]
# Size includes mirrors, roof equipment and bumper ends. Pressings stop
# 105 mm from the bumper plane. Height of the painted roof can be lower.
const BOUNDS := [
	Vector3(2.19,1.73,4.60),Vector3(2.25,1.24,4.55),Vector3(2.32,2.32,5.34),
	Vector3(2.28,2.17,4.86),Vector3(2.21,1.43,5.16),Vector3(1.99,1.49,3.79),
	Vector3(2.34,1.86,5.54),
	Vector3(2.16,1.69,4.94),Vector3(1.91,1.98,3.67),
	Vector3(2.22,1.38,4.98),Vector3(2.26,1.178,4.74),
	Vector3(2.22,1.725,4.56),Vector3(2.25,2.045,5.36),
	Vector3(2.34,2.774,5.55),Vector3(2.34,2.50,5.44),
	Vector3(2.062,1.572,4.036),Vector3(2.246,1.555,5.53),
	Vector3(1.832,1.612,3.065)]
const AXLES := [
	Vector4(-1.385,1.368,.328,.801),Vector4(-1.426,1.321,.342,.844),
	Vector4(-1.692,1.538,.369,.861),Vector4(-1.452,1.423,.413,.841),
	Vector4(-1.619,1.536,.354,.819),Vector4(-1.13,1.14,.298,.714),
	Vector4(-1.731,1.624,.403,.863),
	Vector4(-1.50,1.46,.344,.80),Vector4(-1.21,1.16,.288,.680),
	Vector4(-1.499,1.37,.36,.843),Vector4(-1.445,1.39,.347,.862),
	Vector4(-1.373,1.342,.385,.819),Vector4(-1.672,1.62,.355,.834),
	Vector4(-1.724,1.67,.383,.878),Vector4(-1.646,1.59,.401,.857),
	Vector4(-1.209,1.222,.333,.774),Vector4(-1.702,1.665,.373,.832),
	Vector4(-.91,.96,.273,.66)]
const TYRES := [.212,.267,.226,.277,.241,.189,.266,
	.222,.174,.269,.29,.247,.229,.238,.27,.217,.246,.169]
# Sidewall half-width, sill, shoulder height, roof apex.
const DIE := [
	Vector4(.944,.165,.906,1.506),Vector4(1.021,.108,.781,1.228),
	Vector4(1.02,.237,1.064,2.11),Vector4(1.003,.299,1.102,1.895),
	Vector4(.978,.143,.906,1.418),Vector4(.855,.171,.815,1.49),
	Vector4(1.032,.292,1.117,1.815),
	Vector4(.945,.173,.921,1.502),Vector4(.829,.181,.966,1.966),
	Vector4(1.006,.162,.927,1.369),Vector4(1.045,.113,.754,1.165),
	Vector4(.976,.226,1.003,1.669),Vector4(.991,.186,1.04,1.949),
	Vector4(1.045,.271,1.142,2.136),Vector4(1.033,.301,1.129,1.917),
	Vector4(.893,.16,.875,1.445),Vector4(.993,.158,.969,1.535),
	Vector4(.79,.156,.818,1.597)]
# Windscreen foot, roof header, backlight header, backlight foot (Z).
const CAB := [
	Vector4(-1.369,-.553,.913,1.618),Vector4(-1.278,-.318,.576,1.587),
	Vector4(-2.096,-1.535,-.195,-.071),Vector4(-1.031,-.7,1.861,2.074),
	Vector4(-1.424,-.429,.845,1.886),Vector4(-1.196,-.546,.904,1.526),
	Vector4(-1.153,-.742,.575,.693),
	Vector4(-1.263,-.555,1.762,2.155),Vector4(-1.432,-1.18,1.341,1.601),
	Vector4(-1.047,-.337,.698,1.736),Vector4(-1.45,-.564,.25,1.236),
	Vector4(-1.289,-.591,1.003,1.854),Vector4(-2.055,-1.237,1.951,2.415),
	Vector4(-2.26,-1.924,-.843,-.67),Vector4(-1.364,-.891,-.206,-.043),
	Vector4(-1.094,-.47,.904,1.641),Vector4(-1.337,-.608,1.319,2.018),
	Vector4(-.975,-.478,.561,1.114)]
const ROOF_W := [.682,.582,.837,.781,.669,.641,.799,
	.709,.718,.69,.551,.712,.812,.846,.818,.665,.737,.589]
const NOSE := [.677,.489,.871,.958,.695,.559,.992,
	.682,.798,.762,.414,.796,.781,.943,.984,.604,.854,.481]
const TAIL := [.865,.861,1.064,1.068,.872,.79,1.047,
	.898,.949,.93,.825,.985,1.032,1.119,1.108,.848,.918,.743]
const RAKE := [.041,.083,.012,.007,.048,.049,.012,
	.029,.006,.055,.115,.077,.018,.009,.018,.062,.024,.048]
const WAIST := [.039,.108,.018,.029,.056,.042,.042,
	.037,.009,.061,.141,.044,.028,.012,.027,.053,.03,.022]
const CAMBER := [.044,.057,.039,.045,.042,.053,.054,
	.044,.024,.071,.067,.052,.037,.034,.063,.058,.043,.04]
const BOW := [.092,.079,.068,.073,.109,.143,.089,
	.056,.028,.058,.054,.082,.043,.029,.046,.097,.058,.166]
const PROW := [.129,.231,.103,.083,.19,.162,.115,
	.127,.074,.087,.243,.153,.149,.077,.105,.102,.12,.104]
const STERN := [.095,.151,.031,.044,.122,.081,.047,
	.063,.021,.048,.103,.106,.048,.021,.039,.064,.088,.066]
const PILLAR := [.48,.754,.80,.427,.493,.626,.558,
	.416,.388,.665,.80,.492,.327,.816,.761,.679,.417,.731]
# Lateral and vertical centres of the optical groups, front then rear.
# The lens flare follows the actual emitter, including a cab-over's
# low bumper lamps and the high stop lights on the estate.
const LAMPS := [
	Vector4(.569,.526,.605,.737),Vector4(.641,.434,.657,.748),
	Vector4(.676,.716,.86,.882),Vector4(.687,.793,.845,.886),
	Vector4(.627,.584,.66,.758),Vector4(.564,.477,.545,.65),
	Vector4(.723,.737,.874,.865),Vector4(.668,.568,.653,.806),
	Vector4(.523,.643,.664,.75),Vector4(.602,.622,.527,.741),
	Vector4(.617,.371,.717,.699),Vector4(.73,.488,.69,.866),
	Vector4(.702,.673,.745,.847),Vector4(.752,.631,.771,.722),
	Vector4(.722,.73,.811,.793),Vector4(.644,.509,.683,.765),
	Vector4(.627,.668,.664,.8),Vector4(.526,.409,.526,.632)]

static func size(kind:int)->Vector3: return BOUNDS[kind]
static func running_gear(kind:int)->Vector4: return AXLES[kind]
static func tyre_width(kind:int)->float: return TYRES[kind]
static func livery(kind:int,variant:int)->Color: return Color(LIVERIES[kind][posmod(variant,LIVERIES[kind].size())])

# Half-width, top and fore/aft limits of an independent load box.
static func freight(kind:int)->Vector4:
	match kind:
		VAN:return Vector4(.99,2.314,-.14,2.56)
		CHILLER:return Vector4(1.031,2.765,-.52,2.65)
		SERVICE:return Vector4(1.006,1.436,.074,2.49)
	return Vector4.ZERO

# The two parking systems use cardinal bays. Resolve the occupied
# bonnet and cab separately so even the small two-seater has a real roof.
static func parked_body(batch,pose:Transform3D,kind:int):
	var die:Vector4=DIE[kind]
	var cab:Vector4=CAB[kind]
	var box:=freight(kind)
	batch.solid(pose*(Y*die.z*.5),(pose.basis*Vector3(2.*die.x,die.z,BOUNDS[kind].z-.055)).abs())
	batch.solid(pose*Vector3(0,(die.z+die.w)*.5,(cab.x+cab.w)*.5),
		(pose.basis*Vector3(2.*die.x-.26,die.w-die.z,cab.w-cab.x)).abs())
	if box!=Vector4.ZERO:
		batch.solid(pose*Vector3(0,(die.z+box.y)*.5,(box.z+box.w)*.5),
			(pose.basis*Vector3(2.*box.x,box.y-die.z,box.w-box.z)).abs())

static func socket(kind:int)->Vector3:
	var port:=Vector3(.458,DIE[kind].z*.57,BOUNDS[kind].z*.5-.025)
	port.z-=STERN[kind]*pow(.458/DIE[kind].x,2.42)
	return port

var _mesh_cache:Dictionary
var k:int
var h:float
var w:float
var sill:float
var belt:float
var apex:float
var c:Vector4
var g:Vector4
var corner:float
var trim:bool
var low:bool
var f:F
var glass:F
var colour:Color

func build(kind:int, variant:int, distant:=false)->Array:
	var slot:=Vector2i(kind,int(distant))
	if _mesh_cache.has(slot):return _mesh_cache[slot]
	k=kind
	h=BOUNDS[k].z*.5-.105
	var die:Vector4=DIE[k]
	w=die.x
	sill=die.y
	belt=die.z
	apex=die.w
	c=CAB[k]
	g=AXLES[k]
	corner=.087 if workhorse() or k in [LWB,MUSCLE] else (.165 if k in [GT,HYPER,DUO] else .132)
	trim=k in [CITY,VAN,TRAIL,TRUCK,CROSS,SERVICE,CHILLER,RALLY,MICROVAN,DUO]
	colour=livery(k,variant)
	low=distant
	f=F.new()
	glass=F.new()
	_shell()
	_cabin()
	var port:=Vector3(.458,belt*.57,h+.08)
	var lens_start:=glass._pos.size()
	var body_trim:Trim=Trim.new() if k<ESTATE else Coachwork.new()
	body_trim.lenses=glass
	body_trim.set_profile(_press)
	if k<ESTATE:body_trim.fit(f,k,low,h,w,sill,belt,apex,c,colour,port)
	else:(body_trim as Coachwork).fit_new(f,k,low,h,w,sill,belt,apex,c,colour,port,NOSE[k],TAIL[k])
	preload("res://scripts/vesper/motor_undercarriage.gd").fit(f,k,low,h,w,sill,g,TYRES[k])
	_curve_ends(f)
	_curve_ends(glass,lens_start)
	Wheels.add(f,glass,k,g.x,g.y,g.w,g.z,TYRES[k],low,size(k).z,LAMPS[k])
	var pair:=[f.mesh(),null if low else glass.mesh()]
	f=null
	glass=null
	_mesh_cache[slot]=pair
	return pair

func _paint():
	f.paint(colour,.246,.43,0.,PAINT)

# An open loft with smoothed normals. UV stores physical metres and UV2
# normalised patch coordinates. Opposite flanks use opposite winding.
static func _skin(target:F,rows:Array,hand:float)->void:
	var first:=target._pos.size()
	var count:int=rows[0].size()
	var last:=rows.size()-1
	for i in rows.size():
		var current:PackedVector3Array=rows[i]
		var prior:PackedVector3Array=rows[maxi(i-1,0)]
		var follow:PackedVector3Array=rows[mini(i+1,last)]
		for j in count:
			var u:Vector3=current[mini(j+1,count-1)]-current[maxi(j-1,0)]
			var v:Vector3=follow[j]-prior[j]
			var n:=u.cross(v).normalized()*hand
			var point:=current[j]
			target._v(point,n,Vector2(point.x+point.z,point.y),Vector2(float(j)/(count-1),float(i)/last))
			if j==0 or i==0:continue
			var d:=first+i*count+j
			var a:=d-count-1
			if hand>0.:target._idx.append_array(PackedInt32Array([a,d-1,d,a,d,a+1]))
			else:target._idx.append_array(PackedInt32Array([a,d,d-1,a,a+1,d]))

# A single plan-view curvature wraps the nose, valance and lenses around
# each fender. Keep the wheel wells circular and transform the normals by
# the inverse transpose of the local shear, including the changing depth.
func _curve_ends(target:F,first:=0):
	var start_f:float=absf(g.x)+_lip()+.016
	var start_r:float=g.y+_lip()+.016
	for i in range(first,target._pos.size()):
		var v:=target._pos[i]
		var front:=v.z<0.
		var start:=start_f if front else start_r
		if absf(v.z)<=start or absf(v.x)<.0001:continue
		var span:=h-start
		var t:=minf(1.,(absf(v.z)-start)/span)
		var radius:float=PROW[k] if front else STERN[k]
		var shift:=radius*pow(absf(v.x)/w,2.42)
		var side:=-1. if front else 1.
		var n:=target._nor[i]
		if t<1.:n.z/=maxf(.23,1.-shift/span)
		n.x+=n.z*side*2.42*shift*t/v.x
		target._nor[i]=n.normalized()
		v.z-=side*shift*t
		target._pos[i]=v

func _bulge(z:float)->float:
	# Add the two broad wheel shoulders instead of swapping profiles
	# at the middle of the door. Even a small step there splits reflections.
	var a:=(z-g.x)/.523
	var b:=(z-g.y)/.596
	return minf(1.,exp(-a*a)+exp(-b*b))

func _half(z:float)->float:
	var span:=.312 if k in [MICROVAN,DUO] else (.367 if k in [LWB,MUSCLE,TRUCK,CHILLER] else .482)
	var delta:=clampf((absf(z)-h+span)/span,0.,1.)
	var hip:=_bulge(z)
	var inset:float=WAIST[k]*(1.-hip)*(1.-smoothstep(h-.895,h-.222,absf(z)))
	return w-corner*delta*delta-inset

func _deck(z:float)->float:
	var y:=belt+float(RAKE[k])*z/h
	var upsweep:=.071 if k in [CROSS,RALLY,HYPER] else .0
	if z<c.x:
		var t:=clampf((c.x-z)/(h+c.x),0.,1.)
		var exponent:=1.24 if k in [GT,HYPER] else (3.28 if k in [LWB,MUSCLE,MICROVAN] else 2.28)
		return lerpf(belt+float(RAKE[k])*c.x/h,NOSE[k],pow(t,exponent))
	if z>c.w:
		var t:=clampf((z-c.w)/(h-c.w),0.,1.)
		# Both sides of the rear window must start at the same height.
		return lerpf(belt+float(RAKE[k])*c.w/h+upsweep,TAIL[k],smoothstep(.0,1.,t))
	y+=upsweep*smoothstep(c.y+.48,c.w-.179,z)
	return y+(.019 if k in [GT,SALOON,LWB] else .005)*sin(PI*inverse_lerp(c.x,c.w,z))

func _lip()->float: return g.z+(.072 if k in [TRAIL,TRUCK,SERVICE,CHILLER,CROSS] else .042)

func _arch(z:float)->float:
	var delta:=minf(absf(z-g.x),absf(z-g.y))
	var lip:=_lip()
	# Below the axle the opening curves into the rolled sill. Keep the
	# same parametric return as the liner, including its vertical tangent.
	if delta>=lip+.033:return sill
	if delta>lip:return lerpf(g.z,sill,sqrt((delta-lip)/.033))
	return g.z+sqrt(maxf(.0,lip*lip-delta*delta))

func _square()->bool:
	return k in [MICROVAN,MUSCLE,LWB,SERVICE,CHILLER,TRAIL,TRUCK,VAN]

func _row(z:float,s:float)->PackedVector3Array:
	var lower:=_arch(z)
	var upper:=_deck(z)
	var deep:=_half(z)
	var muscle:=_bulge(z)
	var crown:float=CAMBER[k]*muscle
	# The bonnet falls between the fenders while the outboard shoulders
	# rise over each tyre. At the rear the belt runs into a rounded hip.
	# The wheel cut removes part of a continuous press. Its top edge is
	# independent of the circular cut, so a grazing highlight runs from
	# the door to the nose without wrapping around the wheel as a hoop.
	var dz:=minf(absf(g.x-z),absf(g.y-z))
	var limit:=g.z+_lip()+.068-dz*dz*1.18
	var d:=upper+crown-limit
	var rise:=maxf(upper+crown,limit)+.036*pow(maxf(0.,1.-absf(d)/.144),2.)
	var x:=s*deep
	var gap:=rise-lower
	var wall:=1.-muscle
	var scoop:float=WAIST[k]*wall
	var square:=_square()
	var regular:=smoothstep(.12,.46,gap)
	var fold:=smoothstep(_lip()+.023,_lip()+.237,dz)
	var lo:=Vector3(x-s*(.009+regular*fold*(.014+.027*wall)),lower,z)
	var b:=Vector3(x,rise-minf(.102 if square else .127,gap*.39),z)
	var shoulder:=Vector3(x*(.889 if square else .842),rise,z)
	var middle:=Vector3(0,upper+.024,z)
	if low:return PackedVector3Array([lo,b,shoulder,Vector3(x*.56,upper+.038,z),middle])
	# A reverse curve below the character line separates the rolled
	# shoulder from the lower pressing. The sill sweeps up on the coupes.
	var swept:=k in [GT,HYPER,RALLY,CROSS]
	var climb:=smoothstep(g.x,g.y,z)
	var crease:=.155+(.154 if swept else .067)*climb
	var pinch:=Vector3(x-s*regular*(.006+fold*(.008+.01*wall)),lower+crease*gap,z)
	var relief:=(.018 if square else .032)+.22*scoop
	if z<g.x or z>g.y:relief*=.14
	var hollow:=Vector3(pinch.x-s*regular*fold*relief,pinch.y+gap*.051,z)
	var swage:=Vector3(x-s*regular*(.006+.043*scoop),lower+gap*(.49+.037*climb),z)
	var lip:=Vector3(lerpf(lo.x,pinch.x,.35),lower+gap*.077,z)
	var trough:=Vector3(x*.601,upper+.025+.141*crown,z)
	var crest:=Vector3(x*.46,upper+.032+.27*crown,z)
	if k in [GT,SALOON,TRUCK,HYPER,MUSCLE,LWB,RALLY,SERVICE] and z<c.x:
		# Hood power ribs run out into the A posts.
		var strength:=sin(PI*clampf((z+h)/(c.x+h),0.,1.))
		crest.y+=strength*(.054 if k in [TRUCK,MUSCLE,SERVICE] else .033)
		crest.x+=strength*s*.077
		trough.y-=strength*.019
	return PackedVector3Array([lo,lip,
		pinch,hollow,swage,b,
		Vector3(x*.991,rise-minf(.074,.23*gap),z),
		Vector3(x*(.962 if square else .949),rise-minf(.029,.089*gap),z),
		shoulder,Vector3(x*.756,rise-.259*(rise-upper),z),
		trough,crest,Vector3(x*.34,upper+.031+.041*crown,z),
		Vector3(x*.17,upper+.026,z),middle])

# Add short, softened returns at the two sheet-metal breaks. A longer
# reverse arc runs into the shoulders so convex and concave surfaces
# carry distinct strips of reflected sky. The end-cap profile stays at
# its original indices for the light fittings and window rebates.
func _press(z:float,s:float)->PackedVector3Array:
	var row:=_row(z,s)
	if low:return row
	var depth:=row[5].y-row[0].y
	var strength:=smoothstep(.09,.51,depth)
	var sharp:=strength*(.003 if workhorse() else .008)
	var rib:=row[4].lerp(row[5],.63)+X*s*sharp
	var roll:=row[4].lerp(row[5],.91)+X*s*(sharp*1.13)
	row.insert(5,roll)
	row.insert(5,rib)
	row.insert(4,row[3].lerp(row[4],.3)-X*s*sharp*.26)
	row.insert(3,row[2].lerp(row[3],.17)+X*s*sharp*.16)
	return row

func _joints()->Array[float]:
	var leave:=.118 if k in [HYPER,GT] else .086
	var cuts:Array[float]=[maxf(c.x+.047,g.x+_lip()+leave),minf(c.w,g.y-_lip()-leave)]
	if four_doors():cuts.append(lerpf(c.x,c.w,PILLAR[k]))
	return cuts

func _shell():
	var stops:Array[float]=[-h,h,c.x,c.w,0.]
	for d:float in [-1.,1.]:
		stops.append(d*(h-.16))
		if not low:
			stops.append(d*(h-.071))
			stops.append(d*(h-.332))
			stops.append(d*.58)
	var lip:=_lip()
	if not low:
		for i in range(1,45):
			var z:=h*(i/22.5-1.)
			if minf(absf(z-g.x),absf(z-g.y))>lip+.044:stops.append(z)
	for axle:float in [g.x,g.y]:
		var steps:=6 if low else 30
		for j in steps+1:stops.append(axle-lip*cos(j*PI/steps))
		for d:float in [-1.,1.]:
			stops.append(axle+d*(lip+.033))
			if not low:
				stops.append(axle+d*(lip+.033*.35*.35))
				stops.append(axle+d*(lip+.033*.7*.7))
				stops.append(axle+d*(lip+.086))
	if not low:
		for seam:float in _joints():
			stops.append(seam)
			stops.append(seam-.041)
			stops.append(seam+.041)
	stops.sort()
	for s:float in [-1.,1.]:
		var rows:=[]
		var prev:=-100.
		for z:float in stops:
			if z-prev<.0005:continue
			rows.append(_press(z,s))
			prev=z
		_paint()
		_skin(f,rows,s)
		# The front and rear fascia close the open rings using this same die.
		if not low:_side(s)
	f.paint(INK,.49,.24)
	f.box(Y*(sill+.02),Vector3(w*1.35,.078,h*1.89))
	f.box(Y*(sill+.028),Vector3(w*1.81,.072,g.y-g.x-2.*lip)) # rocker floor

# Real wheel openings have a narrow hem and then blend into a much
# broader wing. Continue the hem into the rocker at both trailing ends.
func _flare()->float:
	if k in [TRAIL,TRUCK,CHILLER,SERVICE,RALLY]:return .036
	if k in [GT,HYPER,CROSS]:return .022
	return .016 if trim else .009

func _wheel_return(s:float,axle:float):
	var r:=_lip()
	var skin:=[]
	var liner:=[]
	var fasteners:=[]
	var breadth:=.055 if trim else (.033 if k in [GT,HYPER,MUSCLE] else .025)
	for j in range(-3,34):
		var angle:=clampi(j,0,30)*PI/30.
		var t:float=[.0,.35,.7,1.][maxi(0,maxi(-j,j-30))]
		var radial:=Vector3(0,sin(angle),-cos(angle))
		var z:=axle+radial.z*(r+.033*t*t)
		var y:=g.z+radial.y*r-(g.z-sill)*t
		var width:=breadth*(1.-.65*t*t)
		var flare:=_flare()*(1.-.23*sin(angle))*(1.-t*t*.34)
		var b:=Vector3(s*(_half(z)+flare),y,z)
		var toe:=b-radial*.006-X*s*.014
		liner.append(PackedVector3Array([toe-X*s*.391-radial*.01,toe-X*s*.183,
			toe-X*s*.054,toe+radial*.012]))
		var outer:=b+radial*width
		var hidden:=X*s*(flare+.062)
		skin.append(PackedVector3Array([
			b-X*s*.073+radial*.002,b-X*s*.012,b-X*s*.004+radial*.002,
			b+radial*.005,b+radial*(width*.58)-X*s*.0008,
			outer-X*s*(.011 if trim else .004),
			outer+radial*(.011 if trim else .018)-hidden
		]))
		if j in [1,7,15,23,29]:fasteners.append(b+radial*(width*.48))
	f.paint(Color("0b1014"),.693,.107)
	_skin(f,liner,s)
	if trim:f.paint(Color("1b2229"),.387,.219)
	else:_paint()
	_skin(f,skin,s)
	if k in [TRUCK,TRAIL,SERVICE,RALLY]:
		for bolt:Vector3 in fasteners:
			f.paint(STEEL,.285,.72)
			f.rod(bolt-X*s*.01,bolt+X*s*.004,.009,.009,7)
	f.paint(INK,.64,.15)
	f.rod(Vector3(s*(g.w-.173),g.z,axle),Vector3(s*(g.w-.129),g.z,axle),g.z-.017,g.z-.017,22)

func _side(s:float):
	var lip:=_lip()
	for axle:float in [g.x,g.y]:_wheel_return(s,axle)
	var a:=g.x+lip
	var b:=g.y-lip
	# The outer edge is flush with the rolled wheel return. A separate
	# alloy cap catches a slender line of light along the top of the step.
	var sill_rows:=[]
	var gleam:=[]
	var aero:=k in [GT,HYPER]
	var work:=k in [TRAIL,TRUCK,CHILLER,SERVICE]
	var drop:=.023 if aero else (.038 if work else .01)
	for i in 25:
		var t:=float(i)/24.
		var z:=lerpf(a+.025,b-.025,t)
		var up:=pow(t,4.)*(.157 if aero else (.047 if k in [CROSS,RALLY] else .004))
		var easing:=smoothstep(.0,.15,minf(t,1.-t))
		var flare:=lerpf(_flare(),.047 if aero else (.044 if work else .003),easing)
		var p:=Vector3(s*(_half(z)+flare),sill-drop,z)
		var crest:=p+Y*(drop+.049+up*.33)
		sill_rows.append(PackedVector3Array([p-X*s*.169,p-X*s*.017,p+Y*.011,
			p+Y*(drop+.022+up*.084),crest-X*s*.006,
			crest-X*s*.029+Y*(.007+up*.56),crest-X*s*.147-Y*.005]))
		gleam.append(PackedVector3Array([crest-X*s*.005-Y*.009,crest-X*s*.003-Y*.006,
			crest-X*s*.004+Y*.004,crest-X*s*.037+Y*.011]))
	f.paint(Color("1f272d"),.33,.449,.0,CARBON)
	_skin(f,sill_rows,s)
	if k in [SALOON,TAXI,TRUCK,TRAIL,LWB,MUSCLE,ESTATE,SHUTTLE]:f.paint(STEEL,.242,.75)
	else:_paint()
	_skin(f,gleam,s)
	if k==GT:_side_intake(s,a,b)
	if k==HYPER:_side_tunnel(s,b)
	if k in [VAN,CHILLER,SERVICE]:_side_locker(s,b)
	for d:float in [-1.,1.]:_returns(s,d)
	# Door seams follow the local curvature all the way from the glass
	# rebate to the rocker. Round the two lower outer corners separately.
	var cuts:=_joints()
	for i in cuts.size():
		_shutline(s,cuts[i],i)
	var sliding:=k in [MICROVAN,SHUTTLE]
	var split:=lerpf(c.x,c.w,PILLAR[k])
	_handle(s,split+.179 if sliding else cuts[1]-.164)
	if four_doors():_handle(s,split-.163)
	if k in [TRAIL,VAN,TRUCK,CHILLER,SERVICE,MICROVAN,CROSS]:
		_rubbing_strip(s,a+.105,b-.105)
	if k in [MICROVAN,SHUTTLE]:
		var channel:=[]
		for i in 19:
			var z:=lerpf(split+.32,c.w-.147,i/18.)
			var row:=_row(z,s)
			channel.append(row[5].lerp(row[6],.59)+X*s*.008)
		f.paint(INK,.401,.32)
		_line(f,channel,.014)
		f.paint(STEEL,.322,.7)
		for i in channel.size():channel[i]+=Y*.009+X*s*.006
		_line(f,channel,.006)

func _shutline(s:float,z:float,which:int):
	var edge:=[]
	var corner:=.05 if which==0 else (-.11 if which==1 else .0)
	var aft:=.0 if which!=1 else (.031 if k in [VAN,CHILLER,SERVICE] else .077)
	for i in 7:
		var arc:=i*PI/12.
		var row:=_press(z+corner*(1.-sin(arc)),s)
		var foot:=row[0].lerp(row[1],minf(1.,.042/(row[1].y-sill)))
		var p:=foot.lerp(row[2],1.-cos(arc))+X*s*.004
		var across:=Vector3(.0,-signf(corner)*cos(arc),sin(arc)).normalized() if which<2 else Z
		edge.append(PackedVector3Array([p-across*.003,p+across*.003]))
	for j in range(3,13):
		# Keep the middle stile vertical and draw the aft shutline out
		# over the rear wheel as it approaches the quarter light.
		var t:=(j-1.)/11.
		var at:=z+aft*smoothstep(.45,1.,t)
		var row:=_press(at,s)
		var p:=row[j]+s*X*.0032
		if j>9:p+=Y*.002
		edge.append(PackedVector3Array([p-Z*.003,p+Z*.003]))
	f.paint(Color("15191b"),.519,.147)
	_skin(f,edge,-s)

func _handle(s:float,z:float):
	# Align the recess and its grip with the door rather than the XZ grid.
	# A double-ended pull has two curved stems and a narrow polished top.
	var p:Vector3=_row(z,s)[5]
	var along:=(_row(z+.046,s)[5]-_row(z-.046,s)[5]).normalized()
	var outward:=Y.cross(along).normalized()
	var frame:=Basis(outward,along.cross(outward),along)
	var ax:=outward*s
	if k in [GT,HYPER,CROSS,LWB,SHUTTLE]:
		f.paint(INK,.285,.44)
		f.bevel(p,Vector3(.022,.032,.182),frame,.009)
		if k in [GT,HYPER,CROSS]:_paint()
		else:f.paint(STEEL,.249,.75)
		f.bevel(p+ax*.011,Vector3(.012,.021,.168),frame,.005)
		return
	# An undercut cup with a rolled lip catches a local crescent of light.
	var cup:=[]
	var lip:=[]
	var depth:=.004
	for i in 25:
		var a:=i*TAU/24.
		var offset:=along*(.082*cos(a))+frame.y*(.034*sin(a))
		var edge:=p+ax*.011+offset*.824
		cup.append(PackedVector3Array([p+ax*depth+offset*.12,
			p+ax*.005+offset*.64,edge]))
		lip.append(PackedVector3Array([edge,p+ax*.012+offset*.89,
			p+ax*.008+offset,p-ax*.016+offset*1.18]))
	f.paint(Color("4f4035") if k in [TAXI,MUSCLE] else Color("30373b"),.415,.29)
	_skin(f,cup,-s)
	_paint()
	_skin(f,lip,-s)
	var bar:=[]
	for i in 15:
		var t:=i/7.-1.
		var turn:=pow(absf(t),6.)
		var pos:=p+along*(t*.102)+ax*(.034-.028*turn)+Y*.003
		var r:=.013-.002*turn
		bar.append(PackedVector3Array([pos-ax*r-Y*r,pos+ax*(.69*r)-Y*r,
			pos+ax*r-Y*.006,pos+ax*r+Y*.004,pos+ax*(.71*r)+Y*r,
			pos-ax*r+Y*r,pos-ax*r-Y*r]))
	f.paint(EDGE if k in [TAXI,SALOON,ESTATE] else Color("343b41"),.19,.72)
	_skin(f,bar,s)
	for end:float in [-1.,1.]:
		f.paint(INK,.374,.32)
		f.bevel(p+along*end*.093,Vector3(.029,.021,.029),frame,.006)

func _rubbing_strip(s:float,a:float,b:float):
	var edge:=[]
	for i in 23:
		var t:=i/22.
		var profile:=_row(lerpf(a,b,t),s)
		var tip:=smoothstep(.0,.086,minf(t,1.-t))
		var foot:=profile[2]+X*s*(.017*tip-.007)
		var radius:=.008+.017*tip
		edge.append(PackedVector3Array([foot-X*s*.061-Y*radius,
			foot-Y*radius,foot+X*s*.004-Y*.006,foot+X*s*.004+Y*.008,
			foot+Y*radius,foot-X*s*.049+Y*radius]))
	f.paint(Color("272e35"),.367,.227)
	_skin(f,edge,s)

# Rolled corners turn each lower valance into the wheel opening. They
# remain part of the same swept-end transform as the lamps and grille.
func _returns(s:float,d:float):
	var start:float=(g.y if d>0. else absf(g.x))+_lip()+.025
	var rim:=[]
	var inlay:=[]
	var depth:=.112 if workhorse() or k==CROSS else .08
	for i in 15:
		var t:=i/14.
		var z:=lerpf(start,h,t)*d
		var x:=s*(_half(z)+lerpf(_flare(),.003,smoothstep(.0,.74,t)))
		var p:=Vector3(x,sill-.006,z)
		var crest:=p+Y*lerpf(.064,depth,smoothstep(.0,1.,t))
		rim.append(PackedVector3Array([p-X*s*.145,p-X*s*.009,p+Y*.008,
			crest-Y*.011,crest-X*s*.008,crest-X*s*.105]))
		inlay.append(crest+X*s*.002-Y*.015)
	f.paint(Color("1d252c"),.313,.473,0.,CARBON)
	_skin(f,rim,s*d)
	if k in [TAXI,SALOON]:
		f.paint(STEEL,.248,.718)
		_line(f,inlay,.004)
	_wing_seam(s,d)
	# A shutline at the return of the hood and luggage lid.
	if d>0. and k in [VAN,TRUCK,TRAIL,CHILLER,SERVICE,MICROVAN]:return
	var seam:=[]
	var from_z:float=c.x if d<0. else c.w
	if d<0. and k==TRUCK:from_z+=.018
	for i in 19:
		var z:=lerpf(from_z,d*h,float(i)/18.)
		var section:=_row(z,s)
		seam.append(section[10].lerp(section[9],.202)+Y*.002)
	f.paint(Color("152029"),.403,.247)
	_line(f,seam,.0027)

# The bumper cover comes off at the wheel opening. Sample the flank
# at the lamp height, aiming the split into the return of the lens.
func _wing_seam(s:float,d:float):
	var lamp:Vector4=LAMPS[k]
	var front:=d<0.
	var wheel:=absf(g.x) if front else g.y
	var height:=clampf((lamp.y if front else lamp.w)-.041,g.z+.043,g.z+_lip()*.74)
	var start:=wheel+sqrt(_lip()*_lip()-pow(height-g.z,2.))
	var end_y:=minf(height+.019,_press(h*d,s)[9].y-.016)
	var joint:=[]
	for j in 19:
		var t:=float(j)/18.
		var z:=lerpf(start,h,t)*d
		var row:=_press(z,s)
		var y:=minf(lerpf(height,end_y,smoothstep(.0,1.,t)),row[9].y-.006)
		for i in range(1,10):
			if row[i].y<y:continue
			var a:=row[i-1]
			var b:=row[i]
			var split:=a.lerp(b,clampf(inverse_lerp(a.y,b.y,y),.0,1.))+X*s*.003
			joint.append(PackedVector3Array([split-Y*.00195,split+Y*.00195]))
			break
	f.paint(Color("282727"),.452,.211)
	_skin(f,joint,s*d)

# Battery access below the insulated load floor. A narrow step, separate
# hinge leaves and a cam latch keep the long cab-over flank readable.
func _side_locker(s:float,b:float):
	var length:=b-c.w-.247
	var p:=Vector3(s*(w-float(WAIST[k])+.009),sill+.41,c.w+.106+length*.5)
	f.paint(RUBBER,.476,.08)
	f.bevel(p,Vector3(.047,.331,length),Basis.IDENTITY,.023)
	_paint()
	f.bevel(p+X*s*.019,Vector3(.031,.311,length-.023),Basis.IDENTITY,.014)
	for end:float in [-1.,1.]:
		var q:=p+X*s*.037+Y*.141+Z*length*.319*end
		f.paint(STEEL,.341,.651)
		f.rod(q-Z*.048,q+Z*.048,.011,.011,7)
		f.box(q-Y*.018,Vector3(.008,.036,.083))
	f.paint(INK,.413,.217)
	f.bevel(p+X*s*.036-Y*.08,Vector3(.011,.081,.141),Basis.IDENTITY,.005)
	f.paint(STEEL,.272,.619)
	f.bevel(p+X*s*.045-Y*.066,Vector3(.016,.021,.094),Basis.IDENTITY,.005)
	for j in 4:
		var q:=p+Vector3(s*.038,.076-j*.036,length*.267)
		f.paint(INK,.422,.234)
		f.box(q,Vector3(.005,.013,length*.235))
		f.paint(STEEL,.357,.68)
		f.box(q+X*s*.004+Y*.008,Vector3(.011,.009,length*.236),Basis(Z,-s*.27))

# Cirrus uses a large side tunnel with a flying buttress. The dark throat
# and the bright return lip follow different paths over the rear haunch.
func _side_tunnel(s:float,b:float):
	var duct:=[]
	var bridge:=[]
	var edge:=[]
	for j in 21:
		var t:=float(j)/20.
		var z:=lerpf(-.403,b-.036,t)
		var x:=_half(z)
		var sill_p:=Vector3(s*(x+.036),sill+.078+.076*t*t,z)
		var shoulder:=Vector3(s*(x+.009),sill+.092+.471*pow(t,1.64),z)
		var throat:=shoulder-X*s*.074+Y*.037*t
		duct.append(PackedVector3Array([sill_p-X*s*.091,sill_p,shoulder,throat]))
		var blade:=shoulder+Vector3(s*.044,.021,.0)
		bridge.append(PackedVector3Array([blade-X*s*.096-Y*.016,blade-Y*.024,
			blade+X*s*.01,blade+Y*.017,blade-X*s*.113+Y*.007]))
		edge.append(blade)
	f.paint(Color("080f14"),.356,.159,.0,CARBON)
	_skin(f,duct,s)
	_paint()
	_skin(f,bridge,s)
	f.paint(Color("202b32"),.29,.694)
	_line(f,edge,.008)
	for j in 5:
		var t:=.638+.067*j
		var z:=lerpf(-.403,b-.036,t)
		var x:=_half(z)
		var foot:=Vector3(s*(x+.039),sill+.085+.076*t*t,z)
		f.rod(foot,foot+Vector3(-s*.022,.398*t*t,.029),.012,.006,6)

func _side_intake(s:float,a:float,b:float):
	var inlet:=[]
	var contour:=[]
	for i in 12:
		var t:=i/11.
		var z:=lerpf(lerpf(a,b,.496),b-.03,t)
		var span:=(.351 if k==HYPER else .288)*pow(t,1.42)+.007
		var foot:=sill+.123+(.034 if k==HYPER else .081)*pow(t,2.7)
		var face:=Vector3((_half(z)+.015+.04*t)*s,foot,z)
		var peak:=face+Y*span+Z*(.041*t*(1.-t))
		inlet.append(PackedVector3Array([face-X*s*.171,face,peak,peak-X*s*.156]))
		contour.append(peak+X*s*.006)
	f.paint(Color("101820"),.32,.28,0.,CARBON)
	_skin(f,inlet,s)
	_paint()
	_line(f,contour,.024,8)
	for j in 3:
		var z:=b-.197+j*.059
		var v:=Vector3(s*(_half(z)+.056),.323,z)
		f.paint(Color("3e4852"),.271,.581)
		f.rod(v,v+Y*(.157+.041*j)+Z*.048,.012,.01,7)

func workhorse()->bool:return k in [TRAIL,VAN,TRUCK,CHILLER,SERVICE,MICROVAN,SHUTTLE]
func four_doors()->bool:return k in [TAXI,TRAIL,SALOON,TRUCK,ESTATE,MICROVAN,CROSS,SHUTTLE,LWB]

# A bowed roof, rising daylight opening and compound curved glass. Both
# panes terminate at exactly the same point on each swept pillar.
func _window(s:float,u:float,t:float)->Vector3:
	var foot:=lerpf(c.x,c.w,u)
	var head:=lerpf(c.y,c.z,u)
	var upright:=workhorse() or k in [LWB,ESTATE,MUSCLE]
	var arch:=1.-pow(absf(2.*u-1.),3.55 if upright else 2.2)
	var upper:=apex-.073-float(BOW[k])*(1.-arch)
	var taper:float=.042 if upright else (.142 if k in [GT,HYPER] else .095)
	var top_w:float=ROOF_W[k]-taper*(1.-arch)
	var base:=_half(foot)*(.811 if k in [GT,HYPER] else (.895 if upright else .867))-.032*(1.-arch)
	# Window regulators guide glass along a gently bowed channel. Do not
	# carry the compound fender bulges into the side glass.
	if not workhorse():
		var full:=w*(.802 if k in [GT,HYPER] else (.883 if upright else .849))
		base=lerpf(base,full-.039*(1.-arch),.89)
	var width:=lerpf(base,top_w,t)+(.046 if upright else .133)*t*(1.-t)
	var foot_y:float=_deck(foot)+.011+CAMBER[k]*_bulge(foot)*.679
	var y:=lerpf(foot_y,upper,t)
	var rake:float=.036 if upright else (.195 if k in [DUO,CITY] else .116)
	var z:=lerpf(foot,head,t)+rake*(u*2.-1.)*t*(1.-t)
	return Vector3(s*width,y,z)

func _screen(d:float,x:float,t:float)->Vector3:
	var corner_point:=_window(x,1. if d>0 else .0,t)
	var curve:=1.-x*x
	corner_point.z+=curve*d*((.084 if workhorse() else .142)+.176*t*(1.-t))
	corner_point.y+=curve*.067*t
	# Sample the actual bonnet and deck elevations under the curved glass.
	# The centre of the cowl sits further out along Z than the two posts.
	if not low and t<.48:
		var foot:=_window(x,1. if d>0 else .0,.0)
		foot.z+=curve*d*(.084 if workhorse() else .142)
		var section:=_row(foot.z,1.)
		for j in range(6,section.size()-1):
			if section[j+1].x>absf(foot.x):continue
			var along:=inverse_lerp(section[j].x,section[j+1].x,absf(foot.x))
			var surface:=lerpf(section[j].y,section[j+1].y,along)
			corner_point.y+=(surface-foot.y+.002)*(1.-smoothstep(.0,.48,t))
			break
	return corner_point

func _roof(u:float,x:float)->Vector3:
	var p:=_window(x,u,1.)
	p.y+=(1.-x*x)*.067+.006
	p.z+=(1.-x*x)*(.084 if workhorse() else .142)*(u*2.-1.)
	return p

static func _line(target:F,points:Array,r:float,segments:=5):
	for j in range(1,points.size()):
		target.rod(points[j-1],points[j],r,r,segments,false)

func _cabin():
	var target:=f if low else glass
	target.paint(Color("1a3345"),.177,.29)
	var lateral:=4 if low else 16
	var runs:=5 if low else 17
	var levels:=2 if low else 8
	for d:float in [-1.,1.]:
		var pane:=[]
		var foot:=[]
		var brow:=[]
		for i in levels+1:
			var line:=PackedVector3Array()
			for j in lateral+1:
				var p:=_screen(d,j*2./lateral-1.,float(i)/levels)
				line.append(p)
				if i==0:foot.append(p)
				if i==levels:brow.append(p)
			pane.append(line)
		target.paint(Color("0c151a"),.18,.285)
		_skin(target,pane,d)
		if not low:
			f.paint(RUBBER,.39,.17)
			_line(f,foot,.012)
			_line(f,brow,.022)
			if d<0.:
				f.paint(INK,.32,.56)
				for arm:float in [-.86,.051]:
					# Follow compound curvature, including the corner
					# where the windscreen turns away from the hood.
					var blade:=[]
					for i in 9:
						var t:=i/8.
						var x:=arm+.014+.721*t
						blade.append(_screen(-1.,x,.085+.023*t)-Z*.009+Y*.004)
					var hinge:=_screen(-1.,arm,.021)-Z*.014+Y*.006
					var elbow:=_screen(-1.,arm+.179,.054)-Z*.021+Y*.013
					f.rod(hinge,elbow,.009,.008,6)
					f.rod(elbow,blade[4],.008,.007,6)
					_line(f,blade,.007)
	for s:float in [-1.,1.]:
		var side:=[]
		var lower:=[]
		var upper:=[]
		for i in runs+1:
			var line:=PackedVector3Array()
			for j in levels+1:
				line.append(_window(s,float(i)/runs,float(j)/levels))
			side.append(line)
			lower.append(line[0])
			upper.append(line[-1])
		target.paint(Color("0a1014"),.18,.28)
		_skin(target,side,s)
		# Sculpted sail, vertical division and a slimmer A-post.
		for p:int in 3:
			var value:float=[.0,PILLAR[k],1.][p]
			var tail_width:=.211 if k in [HYPER,MUSCLE,RALLY] else (.125 if k in [CITY,GT,TRAIL,DUO,CROSS,TAXI] else .069)
			var span:float=[.023,.016,tail_width][p]
			var pillar:=[]
			var strips:=3 if p==2 and not low else 1
			for i in strips+1:
				var line:=PackedVector3Array()
				for j in levels+1:
					var t:=float(j)/levels
					var across:=float(i)/strips
					var u:=clampf(value+span*(2.*across-1.)*(1.+.11*t),0.,1.)
					if p==2:u=1.-(1.-across)*(span*(1.+.15*t)+.078*(1.-t)*(1.-t))
					line.append(_window(s,u,t)+X*s*(.014 if p==1 else .019))
				pillar.append(line)
			if p==1 or (k in [GT,HYPER,CROSS,SHUTTLE,DUO] and p!=2):f.paint(INK,.22,.45)
			else:_paint()
			_skin(f,pillar,s)
			if p!=1 and not low:
				var frame:=[]
				for j in levels+1:frame.append(_window(s,value,float(j)/levels))
				_line(f,frame,.038 if workhorse() else .026,7)
		if not low:
			_window_channels(s,runs,levels)
			f.paint(STEEL if k in [TAXI,SALOON,LWB,MUSCLE,ESTATE] else INK,.263,.56)
			_line(f,lower,.017)
			# Return the glass into the shoulder panel instead of floating
			# above the wheel crown as the glazing changes width.
			var rebate:=[]
			for i in runs+1:
				var v:Vector3=lower[i]
				rebate.append(PackedVector3Array([v-X*s*.062-Y*.141,v+X*s*.009]))
			_paint()
			_skin(f,rebate,s)
			var coaming:=[]
			for i in runs+1:
				var u:=float(i)/runs
				var sample:=PackedVector3Array()
				for t:float in [.0,.047]:
					sample.append(_window(s,u,t)+X*s*.008)
				coaming.append(sample)
			f.paint(INK,.399,.33)
			_skin(f,coaming,s)
			_paint()
			_line(f,upper,.033 if workhorse() else .023,7)
			if k in [TRAIL,VAN,TRUCK,CHILLER,SERVICE,MICROVAN]:
				var rim:=[]
				for i in runs+1:
					var u:=float(i)/runs
					rim.append(PackedVector3Array([_window(s,u,.865)+X*s*.019,_window(s,u,1.)+X*s*.023]))
				_skin(f,rim,s)
			if k in [TRAIL,ESTATE,SHUTTLE,MICROVAN,CROSS,LWB]:
				var post:=[]
				for i in levels+1:
					var t:=float(i)/levels
					var u:=.66 if k in [SHUTTLE,MICROVAN] else .733
					post.append(_window(s,u+.041*t,t)+X*s*.012)
				f.paint(INK,.244,.31)
				_line(f,post,.028,7)
			_mirror(s)
	var roof:=[]
	for i in runs+1:
		var row:=PackedVector3Array()
		for j in lateral+1:row.append(_roof(float(i)/runs,j*2./lateral-1.))
		roof.append(row)
	if k in [GT,CITY,TAXI,SALOON,CROSS,HYPER,SHUTTLE,DUO]:f.paint(Color("17242c"),.198,.571,0.,SECONDARY)
	else:_paint()
	_skin(f,roof,-1.)
	# Dark headliner under the painted skin, visible through the glass.
	if not low:
		f.paint(INK,.62,.13)
		_skin(f,roof,1.)
		# The pressed outer hood ends at the windscreen. Cover its inside
		# with a low-reflectance cowl and fabric parcel shelf.
		var lining:=[]
		for i in 9:
			var z:=lerpf(c.x,c.w,i*.125)
			var half:=_half(z)*.887
			var y:=_deck(z)
			lining.append(PackedVector3Array([Vector3(-half,y+.034,z),Vector3(0,y+.04,z),Vector3(half,y+.034,z)]))
		_skin(f,lining,-1.)
		_cockpit()

func _window_channels(s:float,runs:int,levels:int):
	# Inner rubber lip and a separate outer brightwork return. These rails
	# follow the original glazing surface right into the A-post.
	var brow:=[]
	var bright:=[]
	var a_post:=[]
	for i in runs+1:
		var u:=float(i)/runs
		brow.append(_window(s,u,.948)+X*s*.011)
		bright.append(_window(s,u,.976)+X*s*.021)
	for j in levels+1:
		a_post.append(_window(s,.029,float(j)/levels)+X*s*.016)
	f.paint(RUBBER,.41,.09)
	_line(f,brow,.013)
	_line(f,a_post,.012)
	if k in [TAXI,LWB,MUSCLE,ESTATE,SALOON]:
		f.paint(STEEL,.23,.82)
		_line(f,bright,.005)
	for edge:float in [-1.,1.]:
		var lip:=[]
		for j in levels+1:
			var t:=float(j)/levels
			lip.append(_window(s,PILLAR[k]+edge*.016*(1.+.11*t),t)+X*s*.017)
		f.paint(RUBBER,.35,.21)
		_line(f,lip,.009)
	# Fixed quarter glass behind the descending side window.
	if k in [TAXI,SALOON]:
		var divider:=[]
		for j in levels+1:
			var t:=float(j)/levels
			var u:=lerpf(.665,.805,t)
			divider.append(_window(s,u,t)+X*s*.014)
		f.paint(INK,.305,.38)
		_line(f,divider,.016,6)

func _mirror(s:float):
	var foot:=_window(s,.127,.094)
	if k in [VAN,CHILLER,SERVICE,MICROVAN]:
		# A split convex towing mirror, anchored above and below so the
		# driver can see the kerb past the projecting refrigeration box.
		var body:=Vector3(s*(BOUNDS[k].x*.5-.081),foot.y+.119,foot.z-.041)
		var turn:=Basis(Y,-s*.18)
		f.paint(INK,.339,.241)
		for t:float in [.069,.334]:
			var anchor:=_window(s,.021,t)
			var tip:=body+Y*(.088 if t>.12 else -.091)
			f.rod(anchor-X*s*.019,tip,.016,.018,7)
			f.rod(anchor-X*s*.021,anchor+X*s*.056,.043,.032,9)
		f.bevel(body,Vector3(.149,.272,.089),turn,.031)
		f.paint(EDGE,.15,.87)
		for item in [Vector2(.043,.156),Vector2(-.083,.075)]:
			f.bevel(body+Y*item.x+turn.z*.045,Vector3(.128,item.y,.018),turn,.007)
		f.paint(AMBER,.24,.16,.49)
		f.bevel(body-turn.z*.042,Vector3(.121,.016,.012),turn,.005)
		return
	var bulb:=Vector3(s*(BOUNDS[k].x*.5-.099),foot.y+.033,foot.z+.019)
	f.paint(INK,.316,.32)
	f.rod(foot-X*s*.034,bulb,.024,.029,8)
	_mirror_shell(bulb,Vector3(.099,.049,.066))
	if k in [TAXI,SALOON,VAN,TRUCK]:_paint()
	_mirror_shell(bulb+Y*.016-Z*.01,Vector3(.097,.042,.061))
	f.paint(EDGE,.127,.90)
	_mirror_shell(bulb+Z*.051,Vector3(.079,.038,.013))
	f.paint(AMBER,.25,.23,.69)
	f.box(bulb-Z*.069,Vector3(.112,.011,.006))

func _mirror_shell(center:Vector3,radius:Vector3):
	# Omit zero-area triangles at the two poles of the moulding.
	var first:=f._idx.size()
	f.ball(center,radius,12,6)
	var out:=first
	for i in range(first,f._idx.size(),3):
		var a:=f._pos[f._idx[i]]
		var b:=f._pos[f._idx[i+1]]
		var c0:=f._pos[f._idx[i+2]]
		if (b-a).cross(c0-a).length_squared()<1e-18:continue
		for j in 3:f._idx[out+j]=f._idx[i+j]
		out+=3
	f._idx.resize(out)

func _cockpit():
	var base:=_deck(c.x)+.028
	var q:=c.y+.212
	var axis:=Vector3(-.344,base+.044,q-.041)
	var fabric:=Color("855c41") if k in [GT,SALOON,HYPER,LWB,MUSCLE,ESTATE] else Color("28313b")
	var lift:=apex-belt
	f.paint(INK,.464,.16)
	f.bevel(Vector3(0,base-.029,c.x+.18),Vector3(w*1.55,.091,.34),Basis.IDENTITY,.03)
	if k in [VAN,SERVICE,CHILLER]:
		# Opaque cab lining in front of the bright load box, with a
		# padded, corrugated upper bulkhead behind the two headrests.
		var wall:=Vector3(0.,belt+lift*.426,c.z+.013)
		f.bevel(wall,Vector3(w*1.5,lift*.85,.067),Basis.IDENTITY,.023)
		f.paint(Color("323d40"),.57,.18)
		for j in 9:
			f.bevel(wall+Vector3((j-4)*.155,.0,-.038),Vector3(.035,lift*.757,.032),Basis.IDENTITY,.013)
	if k in [SHUTTLE,MICROVAN]:
		for s:float in [-1.,1.]:
			var bench:=Vector3(.383*s,belt+lift*.207,c.z*.362)
			f.paint(fabric,.56,.08)
			f.bevel(bench,Vector3(.425,.35,.159),Basis(X,.122),.047)
			f.bevel(bench+Vector3(.0,.242,.042),Vector3(.253,.152,.116),Basis(X,.122),.041)
	f.rod(axis,axis-Z*.191-Y*.057,.038,.047,8)
	f.ring(axis,Vector3(0,.41,1).normalized(),.141,.014,18,6)
	f.paint(Color("88dcea"),.28,.23,.57)
	f.box(Vector3(.044,base+.042,c.x+.302),Vector3(.244,.052,.012),Basis(X,-.15))
	for s:float in [-1.,1.]:
		var p:=Vector3(s*.367,base+.169*lift,minf(q+.49,c.z-.104))
		f.paint(fabric,.532,.066)
		f.bevel(p,Vector3(.398,lift*.422,.124),Basis(X,.16),.043)
		f.paint(INK,.483,.18)
		f.bevel(p+Vector3(.0,lift*.313,.048),Vector3(.263,lift*.246,.111),Basis(X,.125),.036)
		f.paint(STEEL,.31,.68)
		for x:float in [-.061,.061]:
			f.rod(p+Vector3(x,lift*.187,.025),p+Vector3(x,lift*.285,.039),.009,.009,6)
			if k in [GT,HYPER,RALLY]:
				f.paint(INK,.425,.09)
				f.bevel(p+Vector3(x*2.84,-.013,-.037),Vector3(.08,lift*.371,.142),Basis(X,.173),.029)
		if four_doors() and c.z>q+.87:
			f.paint(fabric,.51,.09)
			f.bevel(Vector3(s*.395,base+lift*.233,c.z-.098),Vector3(.297,.151,.145),Basis.IDENTITY,.039)
		if s<0.:_driver(p,axis,lift)

func _driver(p:Vector3,wheel:Vector3,lift:float):
	# Moving cab occupants share the body draw. The shader collapses this
	# material when an unoccupied car is coupled to a road-side charger.
	var head:=p+Vector3(0,minf(lift*.37,.295),-.162)
	var torso:=Vector3(p.x,head.y-.218,head.z-.029)
	var coat:=Color("324040") if k in [TAXI,VAN] else Color("17212e")
	f.paint(coat,.641,.066,0.,20)
	_mirror_shell(torso,Vector3(.22,.215,.119))
	var face:=Color("92563e") if k%3 else Color("b77b5d")
	f.paint(face,.616,.023,0.,20)
	_mirror_shell(head,Vector3(.094,.127,.099))
	_mirror_shell(head-Z*.079-Y*.018,Vector3(.042,.038,.043))
	f.paint(Color("211d21"),.588,.034,0.,20)
	_mirror_shell(head+Y*.047+Z*.006,Vector3(.104,.097,.108))
	if k in [VAN,TRUCK,TAXI]:
		f.paint(coat,.47,.05,0.,20)
		_mirror_shell(head+Y*.071-Z*.087,Vector3(.112,.014,.079))
	for d:float in [-1.,1.]:
		var arm:=torso+Vector3(d*.166,.065,-.031)
		var hand:=wheel+Vector3(d*.123,.067,-.02)
		var elbow:=Vector3(arm.x+d*.02,arm.y-.101,lerpf(arm.z,hand.z,.46))
		f.paint(coat,.65,.035,0.,20)
		f.rod(arm,elbow,.065,.05,8)
		f.rod(elbow,hand,.051,.03,8)
		f.paint(face,.575,.02,0.,20)
		_mirror_shell(hand,Vector3(.036,.044,.048))
