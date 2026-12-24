extends RefCounted
## Local origin at the drive core. Bow points down -Z. All variants share
## the same 4.44 m parking envelope and retractable forward hatch.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BLACK:=Color("151d25")
const SILVER:=Color("939fa5")
const COOL:=Color("8bdcff")
const RED:=Color("ff4528")
const HONEY:=Color("ffc369")
const NAMES:=["LYNX  /  GT","WREN  /  TRANSIT","KEEL  /  CARGO","SWIFT  /  PATROL","ATLAS  /  SEDAN","RAIL  /  VAN"]
const COLORS:=[Color("a53724"),Color("d89729"),Color("677372"),Color("31526c"),Color("aaa99d"),Color("284942")]
var models:={}
var bridge:=gangway()
var material:=Mats.sm("relay_prop")
var finishes:={}
func finish(deck:int)->Array:
	if not finishes.has(deck):
		const Coat=preload("res://scripts/relay_finish.gd")
		finishes[deck]=[Coat.material("traffic_body",deck),Coat.material("traffic_glass",deck)]
	return finishes[deck]

# Successive horizontal sections describe the sill, fenders, hood, cabin
# and roof. Tangents on shared rings keep highlights continuous in motion.
func _coach(f:F,sections:Array,paint:Color,top:bool,bottom:bool):
	var points:=[]
	var count:=24
	for s in sections:
		var ring:=PackedVector3Array()
		# s is height, half-width, front and rear plane in local metres.
		var centre:float=(s[2]+s[3])*.5
		var half:float=(s[3]-s[2])*.5
		for j in count:
			var a:=TAU*j/count
			var x:=sin(a)
			var z:=-cos(a)
			var width:float=s[1]*(1.-.032*maxf(0.,-z))
			ring.append(Vector3(width*signf(x)*pow(absf(x),.406),s[0],centre+half*signf(z)*pow(absf(z),.358)))
		points.append(ring)
	f.paint(paint,.24,.52)
	var first:=f._pos.size()
	for i in sections.size():
		var loop:PackedVector3Array=points[i]
		for j in count:
			var v:Vector3=points[mini(i+1,points.size()-1)][j]-points[maxi(0,i-1)][j]
			var u:=loop[(j+1)%count]-loop[posmod(j-1,count)]
			var n:=v.cross(u).normalized()
			if i==points.size()-1 and top:n=n.lerp(Y,.86).normalized()
			if i==0 and bottom:n=n.lerp(-Y,.85).normalized()
			f._v(loop[j],n,Vector2(loop[j].x,loop[j].z),Vector2(8.,8.))
			if i==0:continue
			var k:=first+i*count
			var a:=k+j
			var b:=k+(j+1)%count
			f._idx.append_array(PackedInt32Array([a-count,b-count,b,a-count,b,a]))
	for i in [0,points.size()-1]:
		if (i==0 and not bottom) or (i>0 and not top):continue
		var a:int=first+i*count
		for j in range(1,count-1):
			f._idx.append_array(PackedInt32Array([a,a+j,a+j+1] if i>0 else [a,a+j+1,a+j]))

func _body(f:F,panes:F,tone:Color,top:float,end:float,freight:bool):
	_coach(f,[[-.588,.693,-1.764,1.804],[-.558,.845,-1.966,1.951],[-.438,.953,-2.063,2.068],[-.346,.959,-2.121,2.102]],BLACK,false,true)
	_coach(f,[[-.35,.956,-2.124,2.108],[-.29,.985,-2.159,2.13],[-.124,1.001,-2.192,2.151],[-.018,.996,-2.149,2.122],[.061,.921,-1.956,2.039],[.102,.786,-1.54,1.55]],tone,false,false)
	f.paint(tone,.255,.54)
	for side in [-1.,1.]:
		var p:float=side
		f.bevel(Vector3(.824*p,.079,-.011),Vector3(.162,.074,3.24),Basis.IDENTITY,.027)
	f.bevel(Vector3(0.,.062,-1.679),Vector3(1.55,.073,.423),Basis.IDENTITY,.03)
	f.bevel(Vector3(0.,.062,1.517),Vector3(1.53,.076,.662),Basis.IDENTITY,.03)
	_coach(panes,[[.064,.913,-1.664,end+.196],[.169,.898,-1.493,end+.128],[top-.083,.79,-1.011,end*.721],[top,.768,-.903,end*.655]],BLACK,false,false)
	_coach(f,[[top-.024,.786,-.936,end*.7],[top+.022,.779,-.89,end*.662],[top+.064,.69,-.788,end*.561],[top+.081,.57,-.635,end*.489]],tone,true,true)
	for side in [-1.,1.]:
		var s:float=side
		f.paint(BLACK,.24,.38)
		f.rod(Vector3(.772*s,.078,-1.445),Vector3(.691*s,top,-.786),.039,.053,8)
		f.rod(Vector3(.82*s,.084,end*.911),Vector3(.682*s,top,end*.594),.078,.101,8)
		f.rod(Vector3(.905*s,.076,.029),Vector3(.768*s,top,.091),.047,.056,8)
		f.paint(SILVER,.2,.84)
		f.rod(Vector3(.923*s,.067,-.982),Vector3(.926*s,.067,.81),.017,-1.,6)
		f.paint(BLACK,.35,.16)
		var seat:=Vector3(s*.336,-.104,.297)
		f.bevel(seat+Y*.203,Vector3(.439,.593,.124),Basis(X,.163),.049)
		f.bevel(seat+Vector3(0,-.155,-.217),Vector3(.472,.114,.476),Basis.IDENTITY,.043)
		f.bevel(seat+Vector3(0,.543,.066),Vector3(.298,.145,.129),Basis(X,.057),.047)
		f.paint(Color("3e434b"),.68,.085)
		for n in [-1.,1.]:
			f.bevel(seat+Vector3(.185*n,.167,-.059),Vector3(.092,.546,.121),Basis(X,.161),.038)
		for j in 6:
			f.bevel(seat+Vector3(0.,-.042+j*.077,-.104+j*.013),Vector3(.286,.074,.079),Basis(X,.163),.021)
		f.bevel(Vector3(s*.983,.082,-.816),Vector3(.182,.094,.181),Basis(Y,.41*s),.04)
		f.paint(tone,.26,.61)
		f.bevel(Vector3(s*1.046,.137,-.832),Vector3(.14,.101,.212),Basis(Y,.41*s),.04)
		var lens:=Vector3(s*.367,-.123,-2.119)
		f.paint(BLACK,.29,.66)
		f.bevel(lens,Vector3(.673,.152,.146),Basis(Y,-s*.061),.043)
		for k in 4:
			f.paint(Color("e1faff"),.17,.25,1.47)
			f.bevel(lens+Vector3((k-1.5)*.135*s,.014,-.084+.009*k),Vector3(.121,.041,.024))
		f.paint(COOL,.24,.3,.62)
		f.box(Vector3(.41*s,-.28,-2.13),Vector3(.57,.013,.019),Basis(Y,-s*.095))
		if not freight:
			f.paint(BLACK,.38,.64)
			for j in 4:
				f.box(Vector3(.422*s,.092-j*.008,1.586+j*.089),Vector3(.351,.019,.058),Basis(X,.146))
	for j in 3:
		f.paint(BLACK,.38,.6)
		f.bevel(Vector3(0,-.38-j*.049,-2.097+j*.03),Vector3(1.29-.063*j,.033,.086))

# Polygonal beltline with a taper at the front and the rear.
func _shell(f:F,low:float,high:float,r:float,a:float,b:float,slope:float,paint:Color):
	var outline:=[Vector2(-r*.68,a),Vector2(r*.68,a),Vector2(r,a+.49),Vector2(r,b-.38),Vector2(.75*r,b),Vector2(-.75*r,b),Vector2(-r,b-.38),Vector2(-r,a+.49)]
	f.paint(paint,.27,.48)
	for i in 8:
		var p:Vector2=outline[i]
		var q:Vector2=outline[(i+1)%8]
		var pt:=Vector3(p.x,low,p.y)
		var end:=Vector3(q.x,low,q.y)
		var top:=Vector3(p.x*.92,high,p.y*slope)
		var tip:=Vector3(q.x*.92,high,q.y*slope)
		_face(f,[pt,top,tip,end])
		_face(f,[Vector3(0,high,0),tip,top])
		_face(f,[Vector3(0,low,0),pt,end])

func _face(f:F,points:Array):
	var n:Vector3=(points[1]-points[0]).cross(points[2]-points[0]).normalized()
	var k:=f._pos.size()
	for pt in points:f._v(pt,n,Vector2.ZERO,Vector2(1,1))
	f._idx.append_array(PackedInt32Array([k,k+2,k+1]))
	if points.size()==4:f._idx.append_array(PackedInt32Array([k,k+3,k+2]))

func build(kind:int,variant:int,distant:=false)->Array:
	var key:=kind+variant*10+(100 if distant else 0)
	if models.has(key):return models[key]
	var f:=F.new()
	var panes:=F.new()
	var wings:=kind<4
	var freight:=kind in [2,5]
	var tone:Color=COLORS[kind].lerp([Color("ccd0c4"),Color("182433"),Color("81402b"),COLORS[kind]][variant],.52)
	var top:=.577 if kind==0 else .683
	var end:=.62 if freight else 1.36
	if distant:
		_shell(f,-.588,-.337,.928,-2.079,2.012,.96,BLACK)
		_shell(f,-.406,.019,1.,-2.197,2.163,.94,tone)
		_shell(f,.016,.083,.943,-2.071,2.024,.98,SILVER)
		_shell(f,.083,top,.868,-1.433,end,.623,Color("334959"))
		_shell(f,top,top+.077,.81,-.908,end*.64,.92,tone)
	else:_body(f,panes,tone,top,end,freight)
	f.paint(BLACK)
	f.box(Vector3(0,-.111,.696),Vector3(1.29,.777,.142))
	f.box(Vector3(0,.045,-.948),Vector3(1.56,.138,.391))
	if freight:
		f.paint(tone,.29,.45)
		if distant:f.box(Vector3(0,.306,1.34),Vector3(1.652,.908,1.36))
		else:f.bevel(Vector3(0,.306,1.34),Vector3(1.652,.908,1.36),Basis.IDENTITY,.069)
		for i in 5:
			f.paint(BLACK)
			f.box(Vector3(0,.777,.86+i*.247),Vector3(1.614,.056,.069))
			f.box(Vector3(0,.046+i*.144,2.03),Vector3(1.643,.033,.035))
	if kind==1 or kind==3:
		f.paint(BLACK)
		f.box(Vector3(0,top+.113,0),Vector3(1.01,.149,.27))
		f.paint(COOL if kind==3 else HONEY,.17,.12,1.9)
		f.box(Vector3(0,top+.13,0),Vector3(.966,.103,.294))
	for side in [-1.,1.]:
		var x:float=side
		if distant:
			# Keep the silhouette and running lights, including the pods
			# seen from below, in one opaque draw per vehicle finish.
			for dir in [-1.,1.]:
				f.paint(RED if dir>0 else Color("cff3ff"),.21,.2,2.9)
				f.box(Vector3(x*.414,-.112,dir*2.15),Vector3(.61,.084,.103))
				var pod:=Vector3(x*1.025,-.47,dir*1.36)
				f.paint(BLACK)
				if wings:
					f.rod(pod-Y*.11,pod+Y*.31,.372,.329,8)
					f.paint(COOL if kind!=2 else HONEY,.22,.35,2.4)
					f.rod(pod-Y*.19,pod-Y*.096,.265,-1.,8)
				else:f.rod(pod-X*.13,pod+X*.13,.397,-1.,8)
			continue
		f.paint(BLACK)
		f.bevel(Vector3(x*.985,-.284,.013),Vector3(.064,.225,1.73))
		f.paint(SILVER,.22,.61)
		f.box(Vector3(x*1.019,-.173,.059),Vector3(.034,.036,1.642))
		# Recessed latches and sill cooling slots share the paint batch.
		f.paint(BLACK,.23,.48)
		f.bevel(Vector3(x*.993,-.063,-.128),Vector3(.031,.069,.237))
		f.paint(SILVER,.2,.81)
		f.box(Vector3(x*1.009,-.06,-.129),Vector3(.008,.018,.184))
		for i in 5:
			f.box(Vector3(x*1.019,-.277,-.69+.085*i),Vector3(.01,.135,.019),Basis(X,.29))
		for z in [-1.362,1.382]:
			f.paint(BLACK,.41,.31)
			if wings:
				var hub:=Vector3(x*1.025,-.301,z)
				f.rod(hub-Y*.25,hub+Y*.153,.386,.328,12)
				f.paint(tone,.28,.43)
				f.ring(hub+Y*.137,Y,.347,.057,12,5)
				f.paint(COOL if kind!=2 else HONEY,.21,.37,2.4)
				f.rod(hub-Y*.279,hub-Y*.21,.292,-1.,12)
				f.paint(COOL if kind!=2 else HONEY,.19,.36,1.01)
				f.ring(hub,Y,.372,.014,18,4)
				f.paint(SILVER,.25,.74)
				f.ring(hub-Y*.182,Y,.374,.019,16,4)
				for rib in 9:
					var turn:=Basis(Y,TAU*rib/9.)
					f.box(hub+turn*Vector3(.376,-.093,0.),Vector3(.025,.142,.046),turn*Basis(X,.27))
			else:
				var hub:=Vector3(x*.965,-.483,z)
				f.rod(hub-X*x*.147,hub+X*x*.119,.397,-1.,16)
				f.paint(SILVER,.22,.61)
				f.rod(hub+X*x*.118,hub+X*x*.128,.272,-1.,16)
				f.paint(BLACK)
				f.rod(hub+X*x*.128,hub+X*x*.133,.196,-1.,12)
				f.paint(HONEY,.31,.57,.89)
				f.ring(hub+X*x*.14,X,.154,.019,12,4)
				f.paint(SILVER,.26,.8)
				f.rod(hub+X*x*.132,hub+X*x*.166,.069,.051,10)
				for spoke in 7:
					var turn:=Basis(X,TAU*spoke/7.)
					f.box(hub+turn*Vector3(x*.143,.129,0),Vector3(.018,.171,.034),turn*Basis(X,.19))
		for z in [1.]:
			f.paint(BLACK,.28,.39)
			var mid:=Vector3(x*.414,-.112,z*2.088)
			f.bevel(mid,Vector3(.64,.178,.127))
			f.paint(RED if z>0. else Color("cff3ff"),.21,.2,2.9)
			f.bevel(mid+Z*z*.069,Vector3(.582,.055,.039))
			if wings and z>0.:
				f.paint(BLACK)
				f.rod(mid-Y*.284,mid-Y*.284+Z*.124,.127,-1.,10)
				f.paint(COOL,.16,.33,2.8)
				f.rod(mid-Y*.284+Z*.125,mid-Y*.284+Z*.149,.084,-1.,10)
	f.paint(Color("ede2c4"),.32,.34,.58)
	f.box(Vector3(0,-.321,2.153),Vector3(.382,.125,.039))
	models[key]=[f.mesh(),null if distant else panes.mesh()]
	return models[key]

func gangway()->Mesh:
	var f:=F.new()
	f.paint(BLACK)
	f.box(Vector3.ZERO,Vector3(1.47,.12,1.))
	for j in 8:
		f.paint(SILVER,.35,.46)
		f.box(Vector3(0,.071,-.436+.125*j),Vector3(1.28,.036,.092))
	for x in [-.694,.694]:
		f.paint(COOL,.22,.19,1.11)
		f.box(Vector3(x,.092,0),Vector3(.057,.035,.996))
		f.paint(SILVER)
		f.box(Vector3(x,.191,.438),Vector3(.122,.33,.11))
	return f.mesh()
