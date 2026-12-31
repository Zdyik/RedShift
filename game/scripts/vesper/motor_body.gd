extends RefCounted
## Vesper road fleet. The ground plane bisects each flattened tread.
## Negative Z is forward. The seven dies share a panel builder so the
## commuter mesh, close mesh, sockets and wheel motion agree in metres.
const F = preload("res://scripts/relay_forge.gd")
const Wheels = preload("res://scripts/vesper/motor_wheels.gd")
const Trim = preload("res://scripts/vesper/motor_trim.gd")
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
const NAMES := ["MICA / TAXI","LANCET / GT","PACKET / CARGO","KARST / 4X4",
	"VIGIL / EXECUTIVE","PEBBLE / CITY","TRESTLE / UTILITY"]
const LIVERIES := [
	["ecae34","d98429","ffc661","ffb62a","d8b85a","ffd65d"],
	["e73816","ebebdf","1d5895","f5871a","673286","06afb3"],
	["d6d7c6","83b8b8","b95c38","736850","315266","9aafbb"],
	["956432","444e38","ad5129","60757e","c0b390","455261"],
	["234c62","66495b","24504c","d6cbb5","842e46","202433"],
	["4eb5a0","cf7e90","ece2be","dd6330","6981ae","ebbd49"],
	["a45532","b7aa85","36656b","354555","909789","994537"]]
# Size includes mirrors, roof equipment and bumper ends. Pressings stop
# 105 mm from the bumper plane. Height of the painted roof can be lower.
const BOUNDS := [
	Vector3(2.19,1.73,4.60),Vector3(2.25,1.24,4.55),Vector3(2.32,2.32,5.34),
	Vector3(2.28,2.17,4.86),Vector3(2.21,1.43,5.16),Vector3(1.99,1.49,3.79),
	Vector3(2.34,1.86,5.54)]
const AXLES := [
	Vector4(-1.385,1.368,.328,.801),Vector4(-1.426,1.321,.342,.844),
	Vector4(-1.692,1.538,.369,.861),Vector4(-1.452,1.423,.413,.841),
	Vector4(-1.619,1.536,.354,.819),Vector4(-1.13,1.14,.298,.714),
	Vector4(-1.731,1.624,.403,.863)]
const TYRES := [.212,.267,.226,.277,.241,.189,.266]
# Sidewall half-width, sill, shoulder height, roof apex.
const DIE := [
	Vector4(.944,.165,.906,1.506),Vector4(1.021,.108,.781,1.228),
	Vector4(1.02,.237,1.064,2.11),Vector4(1.003,.299,1.102,1.895),
	Vector4(.978,.143,.906,1.418),Vector4(.855,.171,.815,1.49),
	Vector4(1.032,.292,1.117,1.815)]
# Windscreen foot, roof header, backlight header, backlight foot (Z).
const CAB := [
	Vector4(-1.369,-.553,.913,1.618),Vector4(-1.278,-.318,.576,1.587),
	Vector4(-2.096,-1.535,-.195,-.071),Vector4(-1.031,-.7,1.861,2.074),
	Vector4(-1.424,-.429,.845,1.886),Vector4(-1.196,-.546,.904,1.526),
	Vector4(-1.153,-.742,.575,.693)]
const ROOF_W := [.682,.582,.837,.781,.669,.641,.799]
const NOSE := [.677,.489,.871,.958,.695,.559,.992]
const TAIL := [.865,.861,1.064,1.068,.872,.79,1.047]
const RAKE := [.041,.083,.012,.007,.048,.049,.012]
const WAIST := [.039,.108,.018,.029,.056,.042,.042]
const CAMBER := [.044,.057,.039,.045,.042,.053,.054]
const BOW := [.092,.079,.068,.073,.109,.143,.089]
const PROW := [.129,.231,.103,.083,.19,.162,.115]
const STERN := [.095,.151,.031,.044,.122,.081,.047]
const PILLAR := [.48,.754,.80,.427,.493,.626,.558]

static func size(kind:int)->Vector3: return BOUNDS[kind]
static func running_gear(kind:int)->Vector4: return AXLES[kind]
static func tyre_width(kind:int)->float: return TYRES[kind]
static func livery(kind:int,variant:int)->Color: return Color(LIVERIES[kind][posmod(variant,LIVERIES[kind].size())])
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
	corner=.104 if k in [VAN,TRAIL,TRUCK] else (.153 if k==GT else .137)
	trim=k in [CITY,VAN,TRAIL,TRUCK]
	colour=livery(k,variant)
	low=distant
	f=F.new()
	glass=F.new()
	_shell()
	_cabin()
	Trim.new().fit(f,k,low,h,w,sill,belt,apex,c,colour,Vector3(.458,belt*.57,h+.08))
	preload("res://scripts/vesper/motor_undercarriage.gd").fit(f,k,low,h,w,sill,g,TYRES[k])
	_curve_ends()
	Wheels.add(f,glass,k,g.x,g.y,g.w,g.z,TYRES[k],low,size(k).z)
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
func _curve_ends():
	var start_f:float=absf(g.x)+_lip()+.016
	var start_r:float=g.y+_lip()+.016
	for i in f._pos.size():
		var v:=f._pos[i]
		var front:=v.z<0.
		var start:=start_f if front else start_r
		if absf(v.z)<=start or absf(v.x)<.0001:continue
		var span:=h-start
		var t:=minf(1.,(absf(v.z)-start)/span)
		var radius:float=PROW[k] if front else STERN[k]
		var shift:=radius*pow(absf(v.x)/w,2.42)
		var side:=-1. if front else 1.
		var n:=f._nor[i]
		if t<1.:n.z/=maxf(.23,1.-shift/span)
		n.x+=n.z*side*2.42*shift*t/v.x
		f._nor[i]=n.normalized()
		v.z-=side*shift*t
		f._pos[i]=v

func _bulge(z:float)->float:
	var aft:=z>.0
	var offset:=z-(g.y if aft else g.x)
	var spread:=.587 if aft else .518
	return exp(-pow(offset/spread,2.))

func _half(z:float)->float:
	var delta:=clampf((absf(z)-h+.482)/.482,0.,1.)
	var hip:=_bulge(z)
	var inset:float=WAIST[k]*(1.-hip)*(1.-smoothstep(h-.895,h-.222,absf(z)))
	return w-corner*delta*delta-inset

func _deck(z:float)->float:
	var y:=belt+float(RAKE[k])*z/h
	if z<c.x:
		var t:=clampf((c.x-z)/(h+c.x),0.,1.)
		return lerpf(belt+float(RAKE[k])*c.x/h,NOSE[k],pow(t,1.35 if k==GT else 2.28))
	if z>c.w:
		var t:=clampf((z-c.w)/(h-c.w),0.,1.)
		return lerpf(belt+float(RAKE[k])*c.w/h,TAIL[k],pow(t,2.1))
	return y+(.028 if k in [GT,SALOON] else .005)*sin(PI*inverse_lerp(c.x,c.w,z))

func _lip()->float: return g.z+(.072 if k in [TRAIL,TRUCK] else .042)

func _arch(z:float)->float:
	var delta:=minf(absf(z-g.x),absf(z-g.y))
	var lip:=_lip()
	if delta>lip+.009:return sill
	if delta>lip:return maxf(sill,lerpf(g.z,sill,(delta-lip)/.009))
	return g.z+sqrt(maxf(.0,lip*lip-delta*delta))

func _row(z:float,s:float)->PackedVector3Array:
	var lower:=_arch(z)
	var upper:=_deck(z)
	var deep:=_half(z)
	var muscle:=_bulge(z)
	var crown:float=CAMBER[k]*muscle
	# The bonnet falls between the fenders while the outboard shoulders
	# rise over each tyre. At the rear the belt runs into a rounded hip.
	var rise:=maxf(upper+crown,lower+.083)
	var x:=s*deep
	var gap:=rise-lower
	var lip:=minf(1.,gap/.355)
	var wall:=1.-muscle
	var scoop:float=WAIST[k]*wall
	var lo:=Vector3(x-s*(.017+.032*lip*smoothstep(.53,.86,wall)),lower,z)
	var b:=Vector3(x,rise-minf(.139,gap*.39),z)
	var shoulder:=Vector3(x*.842,rise,z)
	var middle:=Vector3(0,upper+.024,z)
	if low:return PackedVector3Array([lo,b,shoulder,Vector3(x*.56,upper+.038,z),middle])
	var lower_fold:=.217+.094*smoothstep(g.x,g.y,z)
	var pinch:=Vector3(x-s*(.018+.412*scoop)*lip,lower+lower_fold*gap,z)
	var trough:=Vector3(x*.601,upper+.025+.141*crown,z)
	var crest:=Vector3(x*.46,upper+.032+.27*crown,z)
	if k in [GT,SALOON,TRUCK] and z<c.x:
		# Hood power ribs run out into the A posts.
		var strength:=sin(PI*clampf((z+h)/(c.x+h),0.,1.))
		crest.y+=strength*(.054 if k==TRUCK else .033)
		crest.x+=strength*s*.077
		trough.y-=strength*.019
	return PackedVector3Array([lo,Vector3(x-s*.016,lower+.082*gap,z),
		pinch,Vector3(x-s*(.021+.245*scoop)*lip,lower+.456*gap,z),
		Vector3(x-s*.008*lip,rise-minf(.198,.47*gap),z),b,
		Vector3(x*.98,rise-minf(.064,.23*gap),z),
		Vector3(x*.935,rise-minf(.021,.089*gap),z),
		shoulder,Vector3(x*.756,rise-.259*(rise-upper),z),
		trough,crest,Vector3(x*.34,upper+.031+.041*crown,z),
		Vector3(x*.17,upper+.026,z),middle])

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
		var steps:=6 if low else 20
		for j in steps+1:stops.append(axle-lip*cos(j*PI/steps))
		for d:float in [-1.,1.]:stops.append(axle+d*(lip+.012))
	stops.sort()
	for s:float in [-1.,1.]:
		var rows:=[]
		var prev:=-100.
		for z:float in stops:
			if z-prev<.0005:continue
			rows.append(_row(z,s))
			prev=z
		_paint()
		_skin(f,rows,s)
		# Fan from the middle of each press to seal each end. Separate
		# normals here leave a clear edge for the recessed fascia.
		for d:float in [-1.,1.]:
			var face:PackedVector3Array=rows[0 if d<0 else -1].duplicate()
			face.insert(0,Vector3(0,sill,d*h))
			var first:=f._pos.size()
			f._v(Vector3(0,(sill+_deck(d*h))*.5,d*h),Z*d,Vector2.ZERO,Vector2(w,belt))
			for v in face:f._v(v,Z*d,Vector2(v.x,v.y),Vector2(w,belt))
			for j in range(1,face.size()):
				var i:=first+j
				if s*d>0.:f._idx.append_array(PackedInt32Array([first,i+1,i]))
				else:f._idx.append_array(PackedInt32Array([first,i,i+1]))
		if not low:_side(s)
	f.paint(INK,.49,.24)
	f.box(Y*(sill+.02),Vector3(w*1.35,.078,h*1.89))
	f.box(Y*(sill+.028),Vector3(w*1.81,.072,g.y-g.x-2.*lip)) # rocker floor

func _side(s:float):
	var lip:=_lip()
	for axle:float in [g.x,g.y]:
		var lip_rows:=[]
		var liner:=[]
		for j in range(-1,22):
			var a:=clampi(j,0,20)*PI/20.
			var z:=axle-cos(a)*lip
			var y:=g.z+sin(a)*lip
			if j in [-1,21]:y=sill-.006
			var outer:=_half(z)+(.054 if trim else (.031 if k==GT else .014))
			var b:=Vector3(s*outer,y,z)
			var radial:=Vector3(0,sin(a),-cos(a))
			var waist:=.087 if trim else (.083 if k==GT else .049)
			var seat:=b-radial*.016-X*s*.014
			liner.append(PackedVector3Array([seat-X*s*.331,seat,seat+radial*.021+X*s*.008]))
			lip_rows.append(PackedVector3Array([b-X*s*.214,b-X*s*.012,b+radial*.009,
				b+radial*(waist*.48)-X*s*.004,b+radial*waist-X*s*.023,b+radial*(waist+.019)-X*s*.102]))
		f.paint(RUBBER,.693,.107)
		_skin(f,liner,s)
		if trim:f.paint(Color("172028"),.341,.34,0.,SECONDARY)
		else:_paint()
		_skin(f,lip_rows,s)
		if k in [TRUCK,TRAIL]:
			for i in [1,5,10,15,19]:
				var bolt:Vector3=lip_rows[i+1][3]
				f.paint(STEEL,.285,.72)
				f.rod(bolt-X*s*.01,bolt+X*s*.007,.012,.011,6)
		f.paint(INK,.64,.15)
		f.rod(Vector3(s*(g.w-.173),g.z,axle),Vector3(s*(g.w-.129),g.z,axle),g.z-.017,g.z-.017,22)
	var a:=g.x+lip
	var b:=g.y-lip
	# The sill curls up into the rear intake on the coupé. The outer edge
	# flares at each end, staying connected to the recessed door skin.
	var sill_rows:=[]
	var gleam:=[]
	for i in 16:
		var t:=float(i)/15.
		var z:=lerpf(a,b,t)
		var kick:=pow(t,3.)*(.184 if k==GT else .032)
		var blade:=Vector3(s*(_half(z)+.016+(.041 if k==GT else .0)),sill+.026,z)
		gleam.append(blade+X*s*.004+Y*(.009+kick*.21))
		sill_rows.append(PackedVector3Array([blade-X*s*.179-Y*.039,blade-Y*.027,
			blade+Y*(.034+kick*.48),blade-X*s*.067+Y*(.066+kick),blade-X*s*.185+Y*.051]))
	f.paint(INK,.267,.45,0.,CARBON)
	_skin(f,sill_rows,s)
	if k in [SALOON,TRUCK,TRAIL]:f.paint(STEEL,.196,.75)
	else:_paint()
	_line(f,gleam,.009)
	if k==GT:_side_intake(s,a,b)
	for d:float in [-1.,1.]:_returns(s,d)
	# Follow the skin at the front and back of each door, including
	# the crease. Raised pull handles sit below the shoulder.
	var split:=lerpf(c.x,c.w,PILLAR[k])
	var right:=minf(c.w,b-.038)
	var left:=maxf(c.x+.047,a+.03)
	var cuts:=[left,right]
	if k in [TAXI,TRAIL,SALOON,TRUCK]:cuts.append(split)
	for z:float in cuts:
		var row:=_row(z,s)
		f.paint(RUBBER,.58,.13)
		for j in range(1,8):
			f.rod(row[j]+X*s*.002,row[j+1]+X*s*.002,.004,.004,5,false)
	for z:float in [right,split]:
		if z==split and cuts.size()==2:continue
		var p:=Vector3(s*(_half(z-.156)-.01),_deck(z)-.136,z-.156)
		f.paint(INK,.38,.28)
		f.bevel(p,Vector3(.032,.04,.187),Basis.IDENTITY,.009)
		f.paint(STEEL,.29,.76)
		f.bevel(p+X*s*.016+Y*.004,Vector3(.017,.018,.136),Basis.IDENTITY,.005)
	if k==TAXI:
		f.paint(INK,.27,.33,0.,17)
		f.box(Vector3(s*(w-.056),.658,0),Vector3(.018,.091,1.64))
	if k in [TAXI,TRAIL,VAN,TRUCK,CITY]:
		var span:=b-a-.082
		var guard:=Vector3(s*(w-float(WAIST[k])-.028),sill+.168,(a+b)*.5)
		f.paint(Color("252d35"),.36,.27)
		f.bevel(guard,Vector3(.049,.079 if workhorse() else .039,span),Basis.IDENTITY,.012)
		f.paint(STEEL,.279,.65)
		f.box(guard+X*s*.026,Vector3(.008,.013,span-.088))
	if k in [SALOON,TAXI]:
		# A swage highlights the pressed edge running out of the front wing.
		f.paint(STEEL if k==SALOON else INK,.27,.57)
		var edge:=[]
		for i in 19:
			var z:=lerpf(g.x-.267,g.y+.307,float(i)/18.)
			edge.append(_row(z,s)[6]+X*s*.004)
		_line(f,edge,.006)

# Rolled corners turn each lower valance into the wheel opening. They
# remain part of the same swept-end transform as the lamps and grille.
func _returns(s:float,d:float):
	var start:float=(g.y if d>0. else absf(g.x))+_lip()+.014
	var rim:=[]
	var inlay:=[]
	for i in 12:
		var t:=float(i)/11.
		var z:=lerpf(start,h+.017,t)*d
		var x:=s*(_half(z)+.007)
		var y:=sill+.049+.036*t
		var delta:float=.086 if workhorse() else (.058 if d>0. else .035)
		var p:=Vector3(x,y,z)
		rim.append(PackedVector3Array([p-X*s*.134-Y*(y-sill),p-X*s*.012-Y*(y-sill-.006),
			p+X*s*.006-Y*.018,p+Y*(.008+delta*t),p-X*s*.084+Y*(.013+delta*t)]))
		inlay.append(p+X*s*.005+Y*(delta*t-.006))
	f.paint(Color("1d252c"),.313,.473,0.,CARBON)
	_skin(f,rim,s*d)
	if k in [TAXI,SALOON]:
		f.paint(STEEL,.248,.718)
		_line(f,inlay,.006)
	# A shutline at the return of the hood and luggage lid.
	if d>0. and k in [VAN,TRUCK,TRAIL]:return
	var seam:=[]
	var from_z:float=c.x if d<0. else c.w
	if d<0. and k==TRUCK:from_z+=.018
	for i in 19:
		var z:=lerpf(from_z,d*h,float(i)/18.)
		var section:=_row(z,s)
		seam.append(section[10].lerp(section[9],.202)+Y*.0035)
	f.paint(Color("152029"),.403,.247)
	_line(f,seam,.0045)

func _side_intake(s:float,a:float,b:float):
	var inlet:=[]
	var contour:=[]
	for i in 12:
		var t:=i/11.
		var z:=lerpf(lerpf(a,b,.496),b-.03,t)
		var span:=.288*pow(t,1.42)+.007
		var foot:=sill+.123+.081*pow(t,2.7)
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

func workhorse()->bool:return k in [TRAIL,VAN,TRUCK]

# A bowed roof, rising daylight opening and compound curved glass. Both
# panes terminate at exactly the same point on each swept pillar.
func _window(s:float,u:float,t:float)->Vector3:
	var foot:=lerpf(c.x,c.w,u)
	var head:=lerpf(c.y,c.z,u)
	var arch:=4.*u*(1.-u)
	var upper:=apex-.073-float(BOW[k])*(1.-arch)
	var taper:float=.079 if workhorse() else (.14 if k==GT else .118)
	var top_w:float=ROOF_W[k]-taper*(1.-arch)
	var base:=_half(foot)*(.806 if k==GT else .864)-.039*(1.-arch)
	var width:=lerpf(base,top_w,t)+(.161 if workhorse() else .251)*t*(1.-t)
	var foot_y:float=_deck(foot)+.011+CAMBER[k]*_bulge(foot)*.679
	var y:=lerpf(foot_y,upper,t)
	var rake:float=.168 if workhorse() else .437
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
		target.paint(Color("142839"),.18,.285)
		_skin(target,pane,d)
		if not low:
			f.paint(RUBBER,.39,.17)
			_line(f,foot,.012)
			_line(f,brow,.022)
			if d<0.:
				f.paint(INK,.32,.56)
				for arm:float in [-.86,.051]:
					var start:=_screen(-1.,arm,.024)-Z*.018
					var middle:=_screen(-1.,arm+.38,.092)-Z*.017
					f.rod(start,middle,.009,.007,6)
					f.rod(_screen(-1.,arm+.014,.089)-Z*.018,
						_screen(-1.,arm+.717,.099)-Z*.018,.007,.007,6)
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
		target.paint(Color("102535"),.18,.28)
		_skin(target,side,s)
		# Sculpted sail, vertical division and a slimmer A-post.
		for p:int in 3:
			var value:float=[.0,PILLAR[k],1.][p]
			var span:float=[.028,.018,.14 if k in [CITY,GT,TRAIL] else .084][p]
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
			if p==1 or (k==GT and p!=2):f.paint(INK,.22,.45)
			else:_paint()
			_skin(f,pillar,s)
			if p!=1 and not low:
				var frame:=[]
				for j in levels+1:frame.append(_window(s,value,float(j)/levels))
				_line(f,frame,.038 if workhorse() else .026,7)
		if not low:
			f.paint(STEEL if k in [TAXI,SALOON] else INK,.263,.56)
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
			if k in [TRAIL,VAN,TRUCK,CITY]:
				var rim:=[]
				for i in runs+1:
					var u:=float(i)/runs
					rim.append(PackedVector3Array([_window(s,u,.865)+X*s*.019,_window(s,u,1.)+X*s*.023]))
				_skin(f,rim,s)
			if k==TRAIL:
				var post:=[]
				for i in levels+1:
					var t:=float(i)/levels
					post.append(_window(s,.705,t)+X*s*.009)
				_line(f,post,.027,7)
			_mirror(s)
	var roof:=[]
	for i in runs+1:
		var row:=PackedVector3Array()
		for j in lateral+1:row.append(_roof(float(i)/runs,j*2./lateral-1.))
		roof.append(row)
	if k in [GT,CITY,TAXI,SALOON]:f.paint(Color("17242c"),.198,.571,0.,SECONDARY)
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

func _mirror(s:float):
	var foot:=_window(s,.127,.094)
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
	var fabric:=Color("76513a") if k in [GT,SALOON] else Color("28313b")
	var lift:=apex-belt
	f.paint(INK,.464,.16)
	f.bevel(Vector3(0,base-.029,c.x+.18),Vector3(w*1.55,.091,.34),Basis.IDENTITY,.03)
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
			if k==GT:
				f.paint(INK,.425,.09)
				f.bevel(p+Vector3(x*2.84,-.013,-.037),Vector3(.08,lift*.371,.142),Basis(X,.173),.029)
		if k in [TAXI,SALOON,TRAIL]:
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
