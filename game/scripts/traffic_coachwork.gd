extends RefCounted
## Coachbuilder. Units in metres, front is -Z. Each section is sampled
## twice: the detailed body and the traffic mesh share these stations.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("101721")
const EDGE:=Color("b7c2ca")
const BRASS:=Color("cf8750")
const LED:=Color("daefff")
const PAINT:=8
const CARBON:=13
const HEADROOM:=[.577,.706,.742,.621,.632,.772,.529,.688,.725,.541]
# nose half width, rear window foot, roof front and rear, crown width,
# cross-section exponent, shoulder rise and tail width for each die.
const DIES:=[
	[.568,1.641,-.722,.674,.692,.57,.052,.73], # GT
	[.721,1.747,-.905,1.243,.759,.39,.074,.802],
	[.698,.71,-.967,.526,.792,.41,.108,.824],
	[.614,1.49,-.818,.767,.72,.49,.078,.8],
	[.685,1.502,-.797,.892,.74,.49,.034,.76],
	[.756,.741,-1.106,.54,.816,.35,.114,.84],
	[.448,1.818,-.667,.459,.641,.66,.048,.68],
	[.641,1.91,-.82,1.488,.714,.51,.062,.78],
	[.766,1.797,-.988,1.342,.771,.38,.121,.817],
	[.523,1.622,-.736,.551,.664,.63,.043,.799]]
var kind:int
var die:Array
var tone:Color
var top:float
var air:bool
var sport:bool
var utility:bool

func _init(profile:int,colour:Color,flying:bool):
	kind=profile
	die=DIES[kind]
	tone=colour
	air=flying
	sport=kind in [0,6,9]
	utility=kind in [2,5,8]
	top=HEADROOM[kind]

func _curve(x:float,power:float)->float:
	return signf(x)*pow(absf(x),power) if absf(x)>.000001 else 0.

# Rows can follow the wheelbase (+Z) or rise from the glass belt (+Y).
# Compute actual tangent normals around each loop and keep cap normals
# independent, so the rim reflects a thin line instead of a starburst.
func _skin(f:F,rows:Array,axis:Vector3,base:bool,cap:bool,cockpit:=false):
	var count:int=rows[0].size()
	var first:=f._pos.size()
	var last:=rows.size()-1
	for i in rows.size():
		var row:PackedVector3Array=rows[i]
		for j in count:
			var tangent:=row[(j+1)%count]-row[posmod(j-1,count)]
			var span:Vector3=rows[mini(i+1,last)][j]-rows[maxi(0,i-1)][j]
			var n:=span.normalized().cross(tangent.normalized()).normalized()
			if i==last and cap:n=n.lerp(axis,.61).normalized()
			if i==0 and base:n=n.lerp(-axis,.47).normalized()
			f._v(row[j],n,Vector2(row[j].x,row[j].z),Vector2(float(i)/last,float(j)/count))
			# Leave the cockpit open all the way to the inner door cards.
			if cockpit and row[j].z> -1.125 and row[j].z<=.868 and (j<6 or j>=count-6):continue
			if i>0:
				var a:=first+i*count+j
				var b:=first+i*count+(j+1)%count
				f._idx.append_array(PackedInt32Array([a-count,b-count,b,a-count,b,a]))
	for i:int in [0,last]:
		if (i==0 and not base) or (i==last and not cap):continue
		var k:=f._pos.size()
		for pt:Vector3 in rows[i]:
			f._v(pt,-axis if i==0 else axis,Vector2(pt.x,pt.y),Vector2(.5,.5))
		for j in range(1,count-1):
			f._idx.append_array(PackedInt32Array([k,k+j,k+j+1] if i==last else [k,k+j+1,k+j]))

func _hull(f:F,stations:Array,count:int,exponent:float,ridge:=0.):
	var rows:=[]
	for section:Vector4 in stations:
		var row:=PackedVector3Array()
		for j in count:
			var a:=TAU*j/count
			var u:=_curve(sin(a),exponent)
			var v:=_curve(cos(a),exponent)
			var h:=lerpf(section.z,section.w,.5+.5*v)
			# Pressed fender crowns flow into the waist instead of an applied rail.
			var bow:=smoothstep(.34,1.15,absf(section.x))*(1.-smoothstep(1.68,2.13,absf(section.x)))
			h+=ridge*bow*smoothstep(.37,.89,absf(u))*maxf(0.,v)
			row.append(Vector3(section.y*u,h,section.x))
		rows.append(row)
	_skin(f,rows,Z,true,true,count==48)

func _belt(s:Vector4,a:float)->Vector3:
	var p:float=die[5]
	var x:=_curve(sin(a),p)
	var z:=_curve(-cos(a),p*.94)
	return Vector3(x*s.y*(1.+.036*z),s.x,lerpf(s.z,s.w,.5+.5*z))

func _greenhouse(f:F,stations:Array,count:int,solid:bool):
	var rows:=[]
	for station:Vector4 in stations:
		var row:=PackedVector3Array()
		for j in count:row.append(_belt(station,TAU*j/count))
		rows.append(row)
	_skin(f,rows,Y,solid,solid)

func _frame(f:F,s:Vector4,r:float):
	var path:=[]
	for j in 57:path.append(_belt(s,TAU*j/56.))
	for i in 56:f.rod(path[i],path[i+1],r,-1.,6,false)

func shell(f:F,glass:F,far:bool):
	var nose:float=die[0]
	var back:float=die[7]
	var rise:float=die[6]
	var end:float=die[1]
	var rake:float=die[2]
	var tail:float=die[3]
	var crown:float=die[4]
	var slope:=.058 if sport else (.157 if utility else .099)
	var prow:=.05 if utility else (-.109 if sport else -.032)
	var hip:=.721 if air else .863
	var stations:=[
		Vector4(-2.18,nose*.81,-.276,prow-.085),
		Vector4(-2.153,nose,-.337,prow-.031),
		Vector4(-2.093,nose+.094,-.385,prow),
		Vector4(-1.976,lerpf(nose,.89,.71),-.419,prow+.055),
		Vector4(-1.77,.887,-.471,slope*.64),
		Vector4(-1.602,.809 if air else .886,-.484,.073),Vector4(-1.362,hip,-.49,.087),
		Vector4(-1.125,.814 if air else .89,-.49,.092),Vector4(-.902,.957,-.509,.09),
		Vector4(-.57,.972,-.51,.085),Vector4(-.183,.962,-.522,.083),
		Vector4(.42,.964,-.513,.082),Vector4(.868,.969,-.506,.091),
		Vector4(1.107,.841 if air else .91,-.495,.105),Vector4(1.382,hip,-.479,.119),
		Vector4(1.64,.837 if air else .91,-.467,.129),Vector4(1.834,.925,-.448,.124),
		Vector4(2.015,back+.081,-.422,.107),Vector4(2.113,back,-.399,.064),
		Vector4(2.145,back*.94,-.326,.019)]
	f.paint(tone,.227,.51,0.,0 if far else PAINT)
	if far:
		var coarse:=[]
		for i:int in [0,3,6,9,12,14,16,19]:coarse.append(stations[i])
		_hull(f,coarse,10,.48,rise)
	else:
		_hull(f,stations,48,.431 if utility else .552,rise)
		f.paint(INK,.64,.113)
		f.box(Vector3(0,-.382,-.143),Vector3(1.61,.075,2.199))
		f.bevel(Vector3(0,.031,-1.096),Vector3(1.547,.136,.271),Basis.IDENTITY,.048)
		for side:float in [-1.,1.]:
			f.bevel(Vector3(.799*side,-.132,-.104),Vector3(.178,.414,2.062),Basis.IDENTITY,.049)
		f.paint(INK,.38,.21,0.,CARBON)
		_hull(f,[Vector4(-2.168,nose+.073,-.458,-.413),Vector4(-2.105,nose+.124,-.482,-.27),
			Vector4(-1.96,.861,-.506,-.309),Vector4(-1.76,.786,-.548,-.32),Vector4(-.958,.805,-.551,-.346),
			Vector4(-.754,.955,-.574,-.341),Vector4(.722,.96,-.574,-.331),Vector4(1.,.77,-.569,-.334),
			Vector4(1.687,.776,-.532,-.319),Vector4(1.985,.906,-.512,-.3),Vector4(2.13,back,-.448,-.299)],24,.4)
	var start:=-1.46 if utility else (-1.616 if sport else -1.587)
	var base:=Vector4(.037,.868,start,end)
	var band:=Vector4(.106,.854,start+.074,end-.045)
	var high:=Vector4(top-.044,crown+.044,rake-.098,tail+.109)
	var lip:=Vector4(top,crown+.006,rake,tail)
	var panes:=[base,band,band.lerp(high,.38)+Vector4(.008,.018,-.024,.046),
		band.lerp(high,.76)+Vector4(.013,.014,-.017,.032),high,lip]
	if far:
		f.paint(Color("1d3545"),.14,.32)
		_greenhouse(f,[base,lip],12,false)
	else:
		glass.paint(INK,.104,.14)
		_greenhouse(glass,panes,56,false)
	var roof:=[lip+Vector4(-.017,.024,-.032,.045),lip+Vector4(.016,.013,.009,.008),
		lip+Vector4(.046,-.043,.051,-.063),lip+Vector4(.072,-.153,.176,-.204),lip+Vector4(.081,-.307,.35,-.357)]
	f.paint(INK if kind in [1,3,6,8] else tone,.206,.49,0.,0 if far else (CARBON if kind in [1,3,6,8] else PAINT))
	_greenhouse(f,[roof[0],roof[3]] if far else roof,12 if far else 48,true)
	if far:return
	f.paint(INK,.364,.117)
	_frame(f,band,.022)
	_frame(f,lip,.024)
	f.paint(BRASS if kind in [0,7] else EDGE,.203,.83,0.,11)
	_frame(f,band+Vector4(.009,.011,-.013,.011),.008)
	for side:float in [-1.,1.]:
		for angle:float in [.809,1.65,2.328]:
			if sport and angle==1.65:continue
			var path:=[]
			for station:Vector4 in panes:path.append(_belt(station,side*angle))
			f.paint(INK,.241,.39)
			f.pipe(path,.024 if angle<1. else (.039 if angle<2. else .045),8)
			if angle>2.:
				path.clear()
				for station:Vector4 in panes:path.append(_belt(station,side*2.415))
				f.paint(tone,.23,.54,0.,PAINT)
				f.pipe(path,.035,8)
	_door(f)
	_face(f)
	_rear(f)
	_options(f)
	_package(f)

func _door(f:F):
	for s:float in [-1.,1.]:
		var stem:=Vector3(s*.864,.137,-.706)
		var wing:=stem+Vector3(.21*s,.076,-.038)
		f.paint(INK,.302,.41)
		f.rod(stem-X*s*.04,wing,.041,.023,8)
		f.ball(wing,Vector3(.129,.059,.095),16,7,Basis(Y,.31*s))
		f.paint(tone,.21,.52,0.,PAINT)
		f.ball(wing+Vector3(0,.017,-.014),Vector3(.127,.054,.096),16,7,Basis(Y,.31*s))
		f.paint(Color("526779"),.106,.89)
		f.ball(wing+Vector3(.023*s,.002,.081),Vector3(.112,.047,.018),16,6,Basis(Y,.31*s))
		f.paint(LED,.22,.37,.47)
		f.rod(wing+Vector3(.046*s,.001,-.112),wing+Vector3(.119*s,.001,-.072),.005,-1.,5)
		# Undercut rocker and a swept blade between the wheel openings.
		f.paint(INK,.337,.26,0.,CARBON)
		f.bevel(Vector3(.939*s,-.382,0),Vector3(.137,.231,1.724),Basis(X,.046),.053)
		f.paint(tone,.233,.44,0.,PAINT)
		f.bevel(Vector3(.954*s,-.426,-.057),Vector3(.124,.084,1.598),Basis(X,.073),.038)
		f.paint(BRASS if air else EDGE,.238,.81,0.,11)
		f.rod(Vector3(1.014*s,-.469,-.772),Vector3(1.018*s,-.37,.713),.011,.019,6)
		f.paint(INK,.42,.3)
		for j in 6:
			var a:=Vector3(1.008*s,-.359+j*.007,.404+j*.061)
			f.rod(a,a+Vector3(-.025*s,.105,-.05),.012,.007,5)
		for z:float in ([-.132] if sport or kind in [2,5] else [-.153,.607]):
			var p:=Vector3(.949*s,-.097,z)
			f.paint(INK,.267,.32)
			f.bevel(p,Vector3(.038,.046,.208),Basis.IDENTITY,.017)
			f.paint(EDGE,.22,.79,0.,11)
			f.bevel(p+Vector3(.021*s,.006,0),Vector3(.011,.019,.167),Basis.IDENTITY,.004)
		if kind in [1,3]:
			f.paint(Color("1d2e42"),.24,.43)
			f.bevel(Vector3(.963*s,-.2,0),Vector3(.035,.069,1.699))
			for j in 5:
				f.paint(LED if kind==3 else INK,.25,.46)
				f.box(Vector3(.983*s,-.2,-.781+j*.08),Vector3(.006,.052,.037),Basis(X,-.22))

# The optical carrier wraps from the grille out to the front quarter.
# The three skins use one guide curve, leaving a reveal around the glass.
func _lamp_guide(s:float,t:float)->Vector3:
	var x0:float=die[0]*.57
	var y0:=-.19 if sport else (-.098 if utility else -.149)
	var tip:=-1.745 if sport else -1.827
	var sweep:=pow(t,4.2 if utility else 3.17)
	return Vector3(s*lerpf(x0,.864,t),y0+t*t*(.166 if sport else .111),lerpf(-2.214,tip,sweep))

func _carrier(f:F,s:float,height:float,depth:float,advance:float):
	var strips:=[]
	for j in 21:
		var t:float=(j if s>0. else 20-j)*.05
		var center:=_lamp_guide(s,t)
		var row:=PackedVector3Array()
		var scale_h:float=(.64+.36*minf(1.,t*11.))*(1.-.82*pow(t,3.4))
		var scale_z:=1.-.72*pow(t,5.)
		for k in 16:
			var a:=TAU*k/16.
			var dy:=_curve(cos(a),.537)*height*scale_h
			var dz:=(-_curve(sin(a),.472)+1.)*depth*scale_z+advance+.35*dy
			row.append(center+Vector3(0,dy,dz))
		strips.append(row)
	_skin(f,strips,X,true,true)

func _face(f:F):
	for s:float in [-1.,1.]:
		f.paint(tone,.217,.54,0.,PAINT)
		_carrier(f,s,.117,.136,.017)
		f.paint(INK,.162,.34)
		_carrier(f,s,.083,.084,-.003)
		f.paint(Color("263345"),.107,.69)
		_carrier(f,s,.063,.056,-.009)
		var count:=3 if kind in [1,4,6] else 2
		for j in count:
			var t:=.134+j*(.164 if count==3 else .219)
			var p:=_lamp_guide(s,t)-Z*.014-Y*.009
			var angle:=Basis(Y,-s*t*1.18)
			var dir:=angle.z
			var r:=.032 if count==3 else .041
			f.paint(EDGE,.139,.874,0.,11)
			f.rod(p+dir*.026,p-dir*.012,r,r*.97,20)
			f.paint(Color("142433"),.13,.51)
			f.rod(p-dir*.012,p-dir*.016,r*.794,-1.,20)
			f.paint(Color("99c6df"),.105,.52,.327)
			f.ball(p-dir*.013,Vector3(r*.61,r*.61,.012),16,7,angle)
			f.paint(LED,.2,.28,1.45)
			f.rod(p-dir*.025,p-dir*.027,r*.284,-1.,12)
		f.paint(LED,.176,.24,1.246 if kind!=1 else .864)
		for j in 16:
			var t:=.051+j*.055
			var a:=_lamp_guide(s,t)+Vector3(0,.047*(1.-t*t),-.007)
			var b:=_lamp_guide(s,t+.055)+Vector3(0,.047*(1.-(t+.055)*(t+.055)),-.007)
			f.rod(a,b,.008,.008,6,false)
		for j in (5 if sport else 3):
			var t:=.559+j*.059
			var p:=_lamp_guide(s,t)-Z*.014
			f.paint(Color("f7ad54") if utility else LED,.169,.26,.723)
			f.rod(p-Y*.034,p+Y*.011+Vector3(.009*s,0,.021),.005,.003,6)
		f.paint(INK,.309,.364,0.,CARBON)
		var h:=Vector3(.609*s,-.353,-2.023)
		var turn:=Basis(Y,-s*.632)
		f.bevel(h,Vector3(.451,.141,.148),turn,.062)
		f.paint(Color("53616a"),.274,.743,0.,11)
		for j in 6:
			f.box(h+turn*Vector3((-.144+.054*j)*s,0,-.074),Vector3(.012,.083,.023),turn*Basis(Z,-s*.39))
		f.paint(BRASS if sport else EDGE,.207,.84,0.,11)
		f.rod(Vector3(s*.396,-.424,-2.169),Vector3(s*.829,-.394,-1.959),.012,.009,6)
	var y:=-.186 if sport else (-.086 if utility else -.133)
	f.paint(INK,.37,.23,0.,CARBON)
	f.bevel(Vector3(0,-.352,-2.127),Vector3(.978,.186,.149),Basis.IDENTITY,.065)
	for j in 22:
		f.paint(Color("384652"),.327,.71,0.,11)
		f.box(Vector3((j-10.5)*.04,-.352,-2.204),Vector3(.009,.096,.014),Basis(Z,.35 if j>10 else -.35))
	f.paint(INK,.28,.54)
	f.bevel(Vector3(0,y,-2.17),Vector3(.182,.077,.046),Basis.IDENTITY,.022)
	f.paint(BRASS,.207,.872,0.,11)
	for j in 3:f.box(Vector3(.034*(j-1),y,-2.196),Vector3(.018,.046,.007),Basis(Z,-.34))

func _rear(f:F):
	f.paint(INK,.205,.447)
	f.bevel(Vector3(0,-.084,2.115),Vector3(1.587,.21,.115),Basis.IDENTITY,.056)
	for s:float in [-1.,1.]:
		f.paint(Color("7b1019"),.116,.358,.296)
		f.bevel(Vector3(.466*s,-.076,2.17),Vector3(.575,.123,.027),Basis.IDENTITY,.013)
		f.paint(Color("ff3921"),.191,.17,1.47)
		f.rod(Vector3(.115*s,-.044,2.186),Vector3(.738*s,-.044,2.186),.009,.013,6)
		for j in (8 if sport else 4):
			var p:=Vector3(s*(.714-.046*j),-.122,2.183)
			f.rod(p,p+Vector3(s*.019,.055,0),.009,.005,6)
		var jet:=Vector3(.562*s,-.343,2.108)
		f.paint(INK,.32,.45,0.,CARBON)
		f.rod(jet-Z*.125,jet+Z*.046,.162,.119,20)
		f.paint(EDGE,.196,.862,0.,11)
		f.ring(jet+Z*.05,Z,.102,.012,20,5)
		f.paint(Color("22313d"),.27,.58)
		f.rod(jet+Z*.046,jet+Z*.052,.089,-1.,18)
		if air:
			f.paint(Color("7bdcff"),.21,.31,1.77)
			f.ring(jet+Z*.055,Z,.069,.007,18,4)
			f.rod(jet+Z*.052,jet+Z*.061,.029,-1.,12)
		f.paint(INK,.331,.49,0.,CARBON)
		for i in 3:f.box(Vector3((.15+i*.083)*s,-.436,1.944),Vector3(.016,.168,.418),Basis(X,-.11))
	f.paint(INK,.31,.42)
	f.bevel(Vector3(0,-.268,2.156),Vector3(.442,.145,.044))
	f.paint(Color("ece5c9"),.35,.24,.127)
	f.box(Vector3(0,-.268,2.18),Vector3(.401,.104,.008))
	# Seven-segment fleet number, punched in the same batch as the plate.
	f.paint(INK,.397,.19)
	for i in 5:
		var digit:int=[3,1,kind,7,(kind*3+2)%10][i]
		var mask:int=[63,6,91,79,102,109,125,7,127,111][digit]
		var p:=Vector3(-.151+.069*i+(.031 if i>1 else 0.),-.268,2.186)
		for j in 7:
			if not (mask & (1<<j)):continue
			if j in [0,3,6]:
				f.box(p+Y*(.033 if j==0 else (-.033 if j==3 else 0.)),Vector3(.041,.009,.003))
			else:
				f.box(p+X*(.018 if j<3 else -.018)+Y*(.017 if j in [1,5] else -.017),Vector3(.008,.034,.003))

func _options(f:F):
	if kind in [2,5]:
		var width:=.839 if kind==2 else .894
		var roof:=.824 if kind==2 else .942
		f.paint(tone,.259,.463,0.,PAINT)
		_hull(f,[Vector4(.651,.764,-.022,roof-.115),Vector4(.712,width,-.04,roof-.012),
			Vector4(.869,width,-.052,roof),Vector4(1.941,width,-.062,roof),
			Vector4(2.064,width-.033,-.021,roof-.04)],28,.24)
		for s:float in [-1.,1.]:
			f.paint(INK,.334,.384)
			f.bevel(Vector3(s*.387,roof*.564,2.074),Vector3(.758,roof-.186,.043))
			f.paint(tone,.25,.47,0.,PAINT)
			f.bevel(Vector3(s*.387,roof*.564,2.101),Vector3(.723,roof-.229,.041))
			f.paint(INK,.328,.394)
			f.bevel(Vector3(s*.117,.287,2.13),Vector3(.083,.156,.037))
			if kind==2:
				for j in 5:
					var z:=.907+j*.236
					f.bevel(Vector3(s*width,.391,z),Vector3(.048,.651,.054),Basis(X,-.096))
					f.box(Vector3(s*.404,roof+.006,z-.031),Vector3(.798,.032,.056))
			else:
				f.bevel(Vector3(s*width,.502,1.392),Vector3(.028,.46,1.087),Basis.IDENTITY,.013)
				f.paint(Color("667888"),.23,.69)
				for j in 9:f.box(Vector3(s*(width+.018),.492,.987+j*.099),Vector3(.021,.32,.03),Basis(X,-.24))
	elif kind in [1,3]:
		f.paint(INK,.231,.397)
		var width:=.658 if kind==1 else 1.218
		f.bevel(Vector3(0,top+.114,.053),Vector3(width,.112,.285),Basis.IDENTITY,.051)
		for i in 10:
			f.paint(Color("ff4325") if kind==3 and i<5 else (Color("6aaaff") if kind==3 else Color("ffbb4e")),.244,.196,1.37)
			f.bevel(Vector3(width*(i-4.5)*.092,top+.143,.053),Vector3(width*.086,.062,.271),Basis.IDENTITY,.021)
	elif kind in [7,8]:
		for s:float in [-1.,1.]:
			f.paint(EDGE,.248,.834,0.,11)
			f.rod(Vector3(s*.552,top+.065,-.61),Vector3(s*.552,top+.106,1.063),.021,-1.,8)
			for z:float in [-.533,.912]:
				f.paint(INK,.41,.286)
				f.rod(Vector3(s*.552,top+.019,z),Vector3(s*.552,top+.101,z),.056,.032,8)
		if kind==8:
			f.paint(INK,.377,.284,0.,CARBON)
			f.bevel(Vector3(0,.817,.175),Vector3(1.326,.081,1.473))
			f.paint(Color("857259"),.621,.27)
			f.bevel(Vector3(0,.906,.23),Vector3(1.151,.162,1.196),Basis.IDENTITY,.049)
			for s:float in [-1.,1.]:
				f.paint(INK,.496,.153)
				f.bevel(Vector3(s*.369,.925,.23),Vector3(.061,.144,1.217))
				for j in 3:
					var p:=Vector3(s*(.114+.213*j),.918,-.469)
					f.paint(INK,.376,.348)
					f.rod(p+Z*.044,p-Z*.056,.078,-1.,12)
					f.paint(LED,.14,.41,.687)
					f.rod(p-Z*.056,p-Z*.063,.061,-1.,12)
	elif kind in [6,9,0]:
		var h:=.234 if kind==0 else (.448 if kind==6 else .377)
		var w:=.802 if kind==0 else .994
		f.paint(INK,.264,.342,0.,CARBON)
		for s:float in [-1.,1.]:
			f.rod(Vector3(.582*s,.107,1.716),Vector3(.61*s,h,1.911),.046,.031,6)
			if kind!=0:f.bevel(Vector3(s*w,h,1.913),Vector3(.035,.162,.341),Basis(X,-.169))
		f.bevel(Vector3(0,h,1.914),Vector3(w*2.,.052,.217),Basis(X,-.176),.024)
		f.paint(tone,.218,.55,0.,PAINT)
		f.rod(Vector3(-w,h+.024,2.018),Vector3(w,h+.024,2.018),.014,-1.,8)

# Tooling marks. Each stroke is stamped directly into the brightwork
# batch, so a readable badge doesn't require a label node on every car.
const MARKS:=[
	"LYNX","WREN","KEEL","SWIFT","ATLAS","RAIL","SABLE","MANTA","ORYX","COMET"]
const TYPE:={
	"A":["002640","1333"],"B":["00063645443303","3342413000"],"C":["461605011040"],
	"E":["46060040","0323"],"F":["000646","0333"],"I":["0600"],"K":["0600","460240"],
	"L":["060040"],"M":["0006234640"],"N":["00064046"],"O":["103041453616050110"],
	"R":["00063645443303","2340"],"S":["46160504133342413000"],"T":["0646","2620"],
	"W":["0600234046"],"X":["0640","0046"],"Y":["062346","2320"]}
func _lettering(f:F,text:String,at:Vector3,axis:Vector3,size:float):
	var scale:=size/6.
	var center:=.5*(text.length()-1.)
	for i in text.length():
		var origin:=at+axis*((i-center)*7.4-2.)*scale-Y*size*.5
		for stroke:String in TYPE[text[i]]:
			var last:=Vector3.ZERO
			for j in range(0,stroke.length(),2):
				var x:=float(stroke[j])
				var y:=float(stroke[j+1])
				var p:=origin+(axis*(x+.157*y)+Y*y)*scale
				if j>0:f.rod(last,p,scale*.586,-1.,4,false)
				last=p

func _package(f:F):
	f.paint(EDGE,.218,.86,0.,11)
	_lettering(f,MARKS[kind],Vector3(0,-.112,2.18),X,.041)
	for s:float in [-1.,1.]:
		f.paint(EDGE if not sport else BRASS,.203,.84,0.,11)
		_lettering(f,MARKS[kind],Vector3(1.018*s,-.337,-.237),-Z*s,.051)
		if not air:
			f.paint(INK,.592,.204)
			# Recessed wheel tubs and an enclosed battery tray.
			f.bevel(Vector3(.576*s,-.499,.036),Vector3(.405,.236,3.553),Basis.IDENTITY,.091)
			for z:float in [-1.362,1.382]:
				var hub:=Vector3(.802*s,-.48,z)
				f.rod(hub-X*s*.059,hub+X*s*.017,.356,-1.,24)
				f.rod(hub-X*s*.175,hub+X*s*.124,.083,-1.,12)
	if kind in [0,6,9]:
		for s:float in [-1.,1.]:
			# Louvered recessed air extractors in the upswept hood.
			var p:=Vector3(.399*s,.007,-1.84)
			var b:=Basis(X,-.402)*Basis(Y,s*.222)
			f.paint(INK,.329,.41,0.,CARBON)
			f.bevel(p,Vector3(.139,.026,.265),b,.012)
			f.paint(Color("59626b"),.29,.79,0.,11)
			for j in 5:
				f.box(p+b*Vector3(0,.014,j*.044-.094),Vector3(.114,.009,.024),b*Basis(X,.309))
			f.paint(INK,.291,.348,0.,CARBON)
			f.bevel(Vector3(.718*s,-.448,-1.925),Vector3(.238,.047,.418),Basis(Y,s*.562),.02)
		if kind in [6,9]:
			for s:float in [-1.,1.]:
				# Deep rocker, front splitter and turning vanes.
				f.paint(INK,.327,.418,0.,CARBON)
				f.bevel(Vector3(.918*s,-.532,.034),Vector3(.241,.132,1.733),Basis.IDENTITY,.041)
				f.bevel(Vector3(.927*s,-.447,.572),Vector3(.192,.161,.38),Basis(X,-.325),.034)
				for j in 3:
					f.bevel(Vector3(.828*s,-.296-j*.042,-1.893),Vector3(.131,.024,.218+j*.033),Basis(Y,.504*s)*Basis(X,-.238),.011)
				f.paint(tone,.221,.54,0.,PAINT)
				f.rod(Vector3(s*1.039,-.571,-.811),Vector3(s*1.039,-.567,.852),.011,-1.,6)
	elif utility:
		f.paint(INK,.321,.46,0.,CARBON)
		f.bevel(Vector3(0,-.361,-2.13),Vector3(1.562,.208,.148),Basis.IDENTITY,.063)
		f.bevel(Vector3(0,-.14,-2.178),Vector3(.522,.235,.047),Basis.IDENTITY,.022)
		for j in 8:
			f.paint(Color("757f85"),.294,.74,0.,11)
			f.box(Vector3((j-3.5)*.058,-.144,-2.205),Vector3(.015,.177,.019),Basis(X,-.031))
		f.paint(INK,.28,.47)
		f.bevel(Vector3(0,-.136,-2.221),Vector3(.238,.079,.027),Basis.IDENTITY,.012)
		f.paint(EDGE,.21,.847,0.,11)
		_lettering(f,MARKS[kind],Vector3(0,-.137,-2.237),-X,.035)
		for s:float in [-1.,1.]:
			var p:=Vector3(.62*s,-.353,-2.212)
			f.paint(EDGE,.213,.82,0.,11)
			f.ring(p,Z,.063,.008,16,5)
			f.paint(Color("edab5d"),.171,.36,.692)
			f.ball(p,Vector3(.053,.053,.016),14,6)
			if kind==8:
				f.paint(Color("475059"),.306,.737,0.,11)
				f.rod(Vector3(.332*s,-.422,-2.228),Vector3(.332*s,.039,-2.153),.032,-1.,8)
				f.rod(Vector3(.332*s,.039,-2.153),Vector3(0,.039,-2.153),.032,-1.,8)
				f.rod(Vector3(.332*s,-.221,-2.177),Vector3(.837*s,-.221,-2.03),.023,-1.,8)
				f.paint(BRASS,.302,.64)
				f.ring(Vector3(.218*s,-.439,-2.202),Z,.046,.012,14,6)
	if kind in [1,3]:
		f.paint(INK,.277,.41)
		f.bevel(Vector3(0,top+.133,-.097),Vector3(.496,.122,.029),Basis.IDENTITY,.013)
		f.paint(LED if kind==3 else Color("ffbe5f"),.24,.31,.957)
		_lettering(f,MARKS[kind],Vector3(0,top+.132,-.117),-X,.065)
