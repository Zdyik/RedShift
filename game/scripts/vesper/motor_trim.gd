extends RefCounted
## External trim is per vehicle. End caps are referenced to the end of
## the stamping, so lamps and licence plates share a moving frame.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("101820")
const GRAPHITE:=Color("303a41")
const SILVER:=Color("9aabb1")
const EDGE:=Color("d3d3cd")
const RUBBER:=Color("070e16")
const HONEY:=Color("ffba47")
const ICE:=Color("b2e9ff")
const STOP:=Color("fa3022")
const CHERRY:=Color("66191e")
const TAXI:=0
const GT:=1
const VAN:=2
const TRAIL:=3
const SALOON:=4
const CITY:=5
const TRUCK:=6
const PLATE:=14
const SIGN:=15
const CARBON:=16
const CARGO:=18
const MESH:=19
const PAINT:=8
const NOSE:=[.677,.489,.871,.958,.695,.559,.992]
const TAIL:=[.865,.861,1.064,1.068,.872,.79,1.047]
var f:F
var k:int
var long:float
var w:float
var sill:float
var belt:float
var apex:float
var cab:Vector4
var colour:Color
var low:bool
var work:bool

func fit(frame:F,kind:int,distant:bool,length_m:float,width:float,floor_m:float,waist:float,
		roof:float,canopy:Vector4,tint:Color,socket:Vector3):
	f=frame
	k=kind
	low=distant
	long=length_m
	w=width
	sill=floor_m
	belt=waist
	apex=roof
	cab=canopy
	colour=tint
	work=k in [TRUCK,VAN,TRAIL]
	_front()
	_tail(socket)
	match k:
		TAXI:_meter()
		GT:_aero()
		VAN:_freight()
		TRAIL:_expedition()
		SALOON:_saloon()
		CITY:_hatch()
		TRUCK:_pickup()

func _paint():
	f.paint(colour,.247,.43,0.,PAINT)

func _part(p:Vector3,d:Vector3,bevel:=.02,turn:=Basis.IDENTITY):
	if low:f.box(p,d,turn)
	else:f.bevel(p,d,turn,bevel)

func _plate(y:float,d:float):
	var p:=Vector3(0,y,d*(long+.078))
	f.paint(INK,.41,.18)
	f.bevel(p,Vector3(.438,.137,.025),Basis.IDENTITY,.009)
	f.paint(SILVER,.34,.22,.0,PLATE)
	f.box(p+Z*d*.014,Vector3(.409,.109,.008))
	f.paint(EDGE,.28,.68)
	for s:float in [-1.,1.]:
		f.rod(p+Vector3(s*.186,.0,d*.019),p+Vector3(s*.186,.0,d*.022),.006,.006,6)

# Cross sections define the centre and full height of each feature. The
# path is sampled in metric space so the optical falloff and LED pitches
# remain continuous around both turns of the light guide.
func _band(s:float,d:float,out:float,keys:Array,depth:=.009):
	var path:=PackedVector3Array()
	var count:=keys.size()/3
	var pitch:=1 if low else 4
	var span:float=(keys[keys.size()-3]-keys[0])*.5
	for i in count:
		path.append(Vector3(keys[i*3],keys[i*3+1],keys[i*3+2]))
	var first:=f._pos.size()
	var half:=w-(.082 if work else .096)
	var side:=s*d
	var steps:=(count-1)*pitch
	var back:float=.0 if low or depth==0. else depth
	var rows:=2 if back==.0 else 4
	for j in steps+1:
		var i:=mini(j/pitch,count-2)
		var t:=float(j-i*pitch)/pitch
		var v:=path[i].cubic_interpolate(path[i+1],path[maxi(0,i-1)],path[mini(count-1,i+2)],t)
		# Preserve monotonic X where the points bunch up near the outer
		# corner. Roll the housing about the end of the side pressing.
		v.x=lerpf(path[i].x,path[i+1].x,t)
		var r:=maxf(.003,v.z*.5)
		var x:=v.x
		var lip:=maxf(0.,x-half+.096)
		var z:=long+out-lip*lip*4.9
		var n:=(Z*d+X*s*lip*9.8).normalized()
		var u:=x-path[0].x-span
		var extent:=Vector2(span,r)
		var slope:=(path[i+1].y-path[i].y)/(path[i+1].x-path[i].x)
		var up:=(Y-X*s*slope).normalized()
		if back:
			f._v(Vector3(x*s,v.y-r,(z-back)*d),-up,Vector2(u,-r),extent)
		f._v(Vector3(x*s,v.y-r*.88,z*d),n-up*.187,Vector2(u,-r),extent)
		f._v(Vector3(x*s,v.y+r*.88,z*d),n+up*.187,Vector2(u,r),extent)
		if back:
			f._v(Vector3(x*s,v.y+r,(z-back)*d),up,Vector2(u,r),extent)
		if j==0:continue
		for ii in rows-1:
			var a:=first+(j-1)*rows+ii
			var b:=a+rows
			if side>0.:f._idx.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1]))
			else:f._idx.append_array(PackedInt32Array([a,b,a+1,b,b+1,a+1]))
	# Close the return at both ends of a moulding. The mirrored halves
	# meet at X = 0, where drawing two coplanar caps would cause flicker.
	if rows==4:
		for end:int in [0,1]:
			if end==0 and path[0].x==.0:continue
			var u:=first+end*steps*rows
			var at:=f._pos.size()
			var sign_x:=s*(2.*end-1.)
			var size:=Vector2(depth*.5,.5*path[0 if end==0 else -1].z)
			for i in 4:
				var uv:=Vector2(1. if i in [1,2] else -1.,1. if i>1 else -1.)
				f._v(f._pos[u+i],X*sign_x,uv*size,size)
			if d*sign_x>0.:f._idx.append_array(PackedInt32Array([at,at+1,at+2,at,at+2,at+3]))
			else:f._idx.append_array(PackedInt32Array([at,at+2,at+1,at,at+3,at+2]))

func _front():
	var end:float=NOSE[k]
	var extent:=w-.058
	var bottom:=sill+.021
	var height:=end-bottom
	for s:float in [-1.,1.]:
		_paint()
		_band(s,-1.,.019,[0.,bottom+height*.492,height*1.109,.41,bottom+height*.493,height*1.123,
			extent-.132,bottom+height*.49,height*1.111,extent,bottom+height*.478,height*.823],.153)
		f.paint(INK,.291,.439,0.,CARBON)
		if work:
			_band(s,-1.,.073,[0.,sill+.066,.134,.546,sill+.069,.149,extent,sill+.134,.237],.15)
		else:
			_band(s,-1.,.098,[0.,sill+.029,.056,.47,sill+.021,.041,extent-.083,sill+.057,.088,
				extent,sill+.116,.076],.157)
		match k:
			GT:_lancet_nose(s)
			SALOON:_vigil_nose(s)
			TAXI:_mica_nose(s)
			CITY:_pebble_nose(s)
			VAN:_packet_nose(s)
			TRAIL:_karst_nose(s)
			TRUCK:_trestle_nose(s)
	if low:return
	if k!=GT:_plate([.349,.0,.504,.528,.329,.316,.484][k],-1.)
	f.paint(SILVER,.223,.783)
	var emblem:=Vector3(0,end-.051,-long-.061)
	for s:float in [-1.,1.]:
		f.rod(emblem,emblem+Vector3(.059*s,.021,.003),.013,.007,6)
		f.rod(emblem,emblem+Vector3(s*.021,.027,-.003),.009,.006,6)

func _lancet_nose(s:float):
	# Two-level front splitter. The negative space under each swept
	# headlamp leaves a painted Y-shaped support for the aero blades.
	f.paint(INK,.383,.266,0.,MESH)
	_band(s,-1.,.047,[0.,.246,.154,.159,.242,.166,.37,.278,.237,.469,.292,.166,
		.566,.325,.043],.026)
	_band(s,-1.,.038,[.512,.181,.034,.669,.239,.129,.819,.284,.164,.934,.336,.079],.025)
	f.paint(Color("101621"),.194,.562)
	_band(s,-1.,.043,[.36,.422,.013,.537,.438,.097,.776,.462,.121,.916,.489,.051],.031)
	if not low:
		f.paint(Color("274058"),.159,.47)
		_band(s,-1.,.055,[.433,.418,.011,.568,.429,.059,.771,.457,.064,.852,.473,.031])
		for j in 3:_projector(Vector3(s*(.562+.079*j),.426+.008*j,-long-.068),.024)
		_paint()
		_band(s,-1.,.072,[.325,.152,.018,.439,.208,.065,.578,.343,.082,
			.756,.385,.046,.935,.404,.028],.031)
		f.paint(Color("252e35"),.284,.53,0.,22)
		_band(s,-1.,.089,[.581,.178,.009,.729,.209,.018,.829,.254,.021,.913,.336,.029],.019)
		f.paint(SILVER,.29,.69)
		for j in 3:
			var p:=Vector3(s*(.166+.087*j),.239,-long-.061)
			f.box(p,Vector3(.009,.137,.017),Basis(Z,-s*.578))
	f.paint(ICE,.138,.279,3.47)
	_band(s,-1.,.086,[.325,.433,.007,.476,.455,.015,.657,.479,.022,.835,.49,.021,.914,.476,.011],0.)
	_band(s,-1.,.081,[.726,.431,.007,.829,.453,.017,.912,.473,.009],0.)

func _vigil_nose(s:float):
	f.paint(GRAPHITE,.213,.714)
	_band(s,-1.,.041,[0.,.496,.299,.256,.505,.291,.461,.557,.208,.527,.615,.046],.028)
	f.paint(INK,.289,.417,0.,MESH)
	_band(s,-1.,.058,[0.,.493,.264,.256,.505,.264,.447,.551,.179,.495,.603,.02],.01)
	_band(s,-1.,.042,[.409,.278,.071,.649,.302,.132,.791,.394,.229,.847,.472,.061],.02)
	f.paint(INK,.171,.394)
	_band(s,-1.,.046,[.381,.605,.033,.508,.596,.104,.724,.605,.115,.887,.598,.042],.023)
	if not low:
		f.paint(SILVER,.198,.769)
		_band(s,-1.,.072,[0.,.636,.023,.32,.639,.018,.486,.655,.014],.008)
		_band(s,-1.,.076,[.277,.221,.014,.537,.221,.018,.767,.296,.023,.845,.452,.013],.013)
		for i in 9:
			var t:=i/8.
			f.box(Vector3(s*(.023+.401*t),.49+.063*t*t,-long-.068),
				Vector3(.011,.215-.089*t*t,.016),Basis(Z,-s*.298*t))
		for i in 3:_projector(Vector3(s*(.555+.072*i),.584,-long-.071),.022)
	f.paint(ICE,.151,.291,2.831)
	_band(s,-1.,.082,[.381,.62,.008,.532,.635,.019,.737,.648,.024,.874,.61,.016],0.)
	_band(s,-1.,.082,[.624,.554,.007,.757,.57,.018,.874,.61,.013],0.)

func _mica_nose(s:float):
	f.paint(INK,.258,.474)
	_band(s,-1.,.043,[0.,.534,.172,.496,.536,.185,.741,.54,.181,.868,.513,.091],.023)
	f.paint(GRAPHITE,.384,.47,0.,MESH)
	_band(s,-1.,.047,[0.,.322,.171,.446,.319,.189,.748,.365,.061],.021)
	if not low:
		for j in 2:_projector(Vector3(s*(.493+.151*j),.526,-long-.059),.059)
		f.paint(SILVER,.194,.728)
		for j in 3:_band(s,-1.,.069,[0.,.482+.049*j,.013,.342,.486+.046*j,.014],.005)
		_band(s,-1.,.057,[0.,.437,.017,.416,.439,.015,.838,.449,.021],.009)
		f.paint(HONEY,.223,.369,1.828)
		_band(s,-1.,.077,[.739,.536,.083,.852,.524,.056],0.)
	f.paint(ICE,.168,.213,2.871)
	_band(s,-1.,.079,[.394,.584,.013,.533,.606,.018,.703,.604,.022],0.)

func _pebble_nose(s:float):
	f.paint(INK,.279,.394,0.,MESH)
	_band(s,-1.,.042,[0.,.317,.191,.284,.313,.189,.476,.332,.089,.583,.361,.026],.029)
	var p:=Vector3(s*.564,.477,-long-.045)
	_round(p,.131)
	if not low:
		f.paint(SILVER,.22,.67)
		_band(s,-1.,.062,[.058,.483,.011,.244,.473,.017,.43,.492,.021])
		f.paint(HONEY,.204,.28,1.78)
		_band(s,-1.,.064,[.645,.374,.017,.733,.448,.058,.756,.509,.014],0.)

func _packet_nose(s:float):
	f.paint(INK,.312,.297,0.,MESH)
	_band(s,-1.,.042,[0.,.514,.283,.422,.516,.247,.667,.602,.113],.023)
	f.paint(INK,.242,.445)
	_band(s,-1.,.042,[.336,.752,.047,.56,.741,.094,.813,.709,.137,.937,.653,.061],.018)
	if not low:
		for j in 2:_projector(Vector3(s*(.63+.092*j),.722-.013*j,-long-.066),.032)
		f.paint(SILVER,.26,.681)
		for j in 3:_band(s,-1.,.067,[.0,.455+.068*j,.011,.421,.483+.053*j,.012],.012)
	f.paint(ICE,.19,.221,2.73)
	_band(s,-1.,.08,[.402,.769,.01,.722,.765,.028,.919,.677,.024],0.)
	f.paint(HONEY,.188,.227,2.14)
	_band(s,-1.,.072,[.827,.609,.13,.871,.611,.113],0.)

func _karst_nose(s:float):
	f.paint(RUBBER,.339,.238,0.,MESH)
	_band(s,-1.,.04,[0.,.745,.344,.531,.742,.363,.82,.759,.297,.921,.764,.131],.043)
	_round(Vector3(s*.687,.793,-long-.052),.128)
	if not low:
		f.paint(GRAPHITE,.261,.442)
		for j in 4:
			f.bevel(Vector3(s*(.055+.104*j),.746,-long-.056),Vector3(.055,.274,.054),Basis.IDENTITY,.017)
		f.paint(HONEY,.197,.297,1.31)
		_band(s,-1.,.071,[.75,.589,.017,.837,.638,.062,.889,.668,.038],0.)

func _trestle_nose(s:float):
	f.paint(Color("424f55"),.263,.517,0.,22)
	_band(s,-1.,.034,[0.,.715,.44,.423,.714,.461,.62,.746,.378],.033)
	f.paint(RUBBER,.317,.278,0.,MESH)
	_band(s,-1.,.057,[0.,.723,.392,.393,.725,.403,.544,.754,.298],.017)
	f.paint(INK,.259,.423)
	_band(s,-1.,.041,[.516,.755,.188,.663,.757,.363,.858,.731,.322,.964,.774,.109],.028)
	if not low:
		f.paint(SILVER,.204,.73)
		for j in 3:_band(s,-1.,.074,[0.,.652+.075*j,.023,.469,.659+.071*j,.036],.012)
		for j in 2:_projector(Vector3(s*.723,.68+.115*j,-long-.066),.051)
	f.paint(ICE,.166,.33,2.648)
	_band(s,-1.,.086,[.549,.903,.023,.767,.899,.036,.868,.855,.042],0.)
	_band(s,-1.,.086,[.783,.577,.019,.843,.612,.035,.868,.731,.276],0.)

func _projector(p:Vector3,r:float):
	f.paint(SILVER,.119,.82)
	f.rod(p+Z*.008,p-Z*.009,r,r*.92,12)
	f.paint(INK,.183,.33)
	f.rod(p-Z*.009,p-Z*.01,r*.8,r*.74,12)
	f.paint(ICE,.127,.186,3.71)
	f.rod(p-Z*.011,p-Z*.017,r*.56,r*.516,12)

func _round(p:Vector3,r:float):
	if low:
		f.paint(ICE,.173,.27,2.69)
		f.rod(p,p-Z*.019,r,r,9)
		return
	f.paint(SILVER,.191,.68)
	f.rod(p+Z*.075,p-Z*.026,r*1.15,r,22)
	f.paint(INK,.219,.39)
	f.rod(p-Z*.023,p-Z*.03,r*.96,r*.92,22)
	f.paint(ICE,.198,.136,2.3)
	f.ring(p-Z*.034,Z,r*.78,r*.087,22,6)
	_projector(p-Z*.035,r*.47)
	if k==TRAIL:
		f.paint(GRAPHITE,.247,.64)
		f.box(p-Z*.047,Vector3(.207,.014,.011))

func _tail(port:Vector3):
	var top:float=TAIL[k]
	var beam:=Vector3(0,top-.116,long)
	var width:=w-(.044 if work else .113)
	var span:=top-sill
	for s:float in [-1.,1.]:
		_paint()
		_band(s,1.,.022,[0.,sill+span*.496,span*1.071,width*.64,sill+span*.505,span*1.08,width+.024,sill+span*.535,span*.911],.174)
		f.paint(GRAPHITE if work else INK,.33,.42,0.,CARBON)
		if work:
			_band(s,1.,.089,[0.,sill+.091,.167,.622,sill+.078,.151,width,sill+.127,.214],.193)
		else:
			var rise:=.161 if k==GT else .075
			_band(s,1.,.076,[0.,sill+.065,.147,.331,sill+.065,.141,.622,sill+.089,.117,width,sill+rise,.134],.127)
		f.paint(INK,.254,.423)
		_band(s,1.,.041,[0.,top-.124,.123,.378,top-.125,.146,.662,top-.102,.187,width,top-.139,.118],.035)
		if low:continue
		f.paint(STOP,.233,.292,1.054)
		_band(s,1.,.078,[width-.251,sill+.188,.012,width-.164,sill+.195,.023,width-.074,sill+.229,.014],0.)
	if not low:
		if k!=GT:_plate(top-.352,1.)
		f.paint(INK,.352,.546)
		f.rod(port-Z*.041,port,.072,.068,14)
		f.paint(SILVER,.269,.56)
		f.ring(port,Z,.052,.004,16,5)
		f.paint(ICE,.256,.18,.67)
		f.box(port+Y*.027+Z*.007,Vector3(.046,.006,.008))
		for i in 3:
			f.paint(RUBBER,.403,.19)
			f.rod(port+X*.023*(i-1),port+X*.023*(i-1)+Z*.003,.009,.009,8)
	for s:float in [-1.,1.]:
		var p:=beam+X*s*(width-.226)
		if k in [TRUCK,VAN,TRAIL]:
			p.x=s*(width-.114)
			p.y=top-.182
			f.paint(CHERRY,.22,.39)
			_part(p+Z*.046,Vector3(.163,.274,.052))
			f.paint(STOP,.182,.19,2.76)
			for i in (1 if low else 4):
				f.box(p+Vector3(0,-.083+.052*i,.08),Vector3(.132,.032,.014))
		elif k==GT:
			f.paint(STOP,.144,.314,2.761)
			_band(s,1.,.067,[.042,.752,.008,.409,.749,.015,.614,.761,.026,.844,.751,.019,.907,.734,.008],0.)
			_band(s,1.,.074,[.442,.701,.007,.651,.711,.014,.787,.703,.024,.868,.669,.009],0.)
			if not low:
				f.paint(RUBBER,.308,.398,0.,MESH)
				_band(s,1.,.041,[.462,.396,.053,.607,.448,.177,.775,.479,.201,.885,.545,.074],.018)
				f.paint(SILVER,.212,.726)
				var pipe:=Vector3(s*.681,.261,long+.078)
				f.rod(pipe-Z*.124,pipe,.067,.064,14)
				f.paint(INK,.467,.231)
				f.rod(pipe,pipe+Z*.006,.054,.055,14)
		elif k==SALOON:
			f.paint(CHERRY,.233,.411)
			_band(s,1.,.055,[.173,.758,.022,.571,.781,.106,.741,.781,.115,.871,.73,.037],.014)
			f.paint(STOP,.184,.211,2.126)
			_band(s,1.,.079,[0.,.781,.012,.268,.783,.017,.631,.794,.023,.778,.784,.032,.864,.748,.013],0.)
			_band(s,1.,.077,[.452,.73,.009,.669,.741,.016,.828,.731,.021],0.)
		elif k==TAXI:
			f.paint(CHERRY,.241,.376)
			_band(s,1.,.054,[.326,.751,.114,.684,.751,.143,.834,.726,.113],.017)
			f.paint(STOP,.17,.198,2.312)
			_band(s,1.,.074,[.381,.77,.024,.641,.781,.029,.798,.755,.021],0.)
			_band(s,1.,.073,[.381,.72,.017,.664,.72,.027,.784,.729,.019],0.)
		elif low:
			f.paint(STOP,.19,.214,2.144)
			f.rod(p,p+Z*.072,.102,.102,9)
	if not low and k==GT:
		f.paint(INK,.33,.51,0.,CARBON)
		for i in range(-4,5):
			f.box(Vector3(i*.112,sill+.061,long+.038),Vector3(.013,.131,.116),Basis(X,-.136))

func _meter():
	var p:=Y*(apex+.111)-Z*.148
	f.paint(INK,.296,.42)
	_part(p-Y*.091,Vector3(.839,.106,.294),.027)
	f.paint(HONEY,.29,.13,.68)
	_part(p,Vector3(.777,.185,.236),.031)
	if not low:
		f.paint(HONEY,.294,.23,0.,SIGN)
		for d:float in [-1.,1.]:f.box(p+Z*.121*d,Vector3(.704,.152,.008))
		f.paint(INK,.271,.43)
		f.bevel(p+Y*.093,Vector3(.773,.023,.238),Basis.IDENTITY,.009)
		for s:float in [-1.,1.]:
			f.bevel(p+X*s*.372,Vector3(.04,.198,.241),Basis.IDENTITY,.015)
			var q:=Vector3(s*.779,.47,long-.118)
			f.bevel(q,Vector3(.14,.404,.327),Basis(Y,-s*.552),.04)
		f.paint(HONEY,.235,.27,1.83)
		for s:float in [-1.,1.]:
			f.box(p+X*s*.394,Vector3(.011,.082,.166))
		f.paint(SILVER,.238,.68)
		for s:float in [-1.,1.]:
			_band(s,-1.,.041,[0.,.643,.018,.557,.648,.017,.813,.609,.012])
			_band(s,1.,.058,[0.,.681,.019,.479,.671,.016,.772,.652,.014])
		f.paint(INK,.327,.33,.0,17)
		f.box(Vector3(0,.749,long+.042),Vector3(.757,.067,.018))
		f.paint(HONEY,.234,.32,1.28)
		for s:float in [-1.,1.]:
			f.box(Vector3(s*.754,.738,long+.071),Vector3(.045,.091,.014))

func _aero():
	# Raised aerofoil on rear deck struts.
	f.paint(INK,.27,.52,0.,CARBON)
	for s:float in [-1.,1.]:
		f.box(Vector3(s*.554,.969,long-.226),Vector3(.049,.274,.112),Basis(X,.437))
	_part(Vector3(0,1.077,long-.144),Vector3(1.92,.043,.207),.015,Basis(X,-.137))
	if low:return
	for s:float in [-1.,1.]:
		f.box(Vector3(s*.939,1.082,long-.146),Vector3(.021,.143,.263),Basis(X,-.131))
	f.paint(STOP,.197,.32,1.84)
	f.box(Vector3(0,1.088,long-.039),Vector3(.667,.013,.011))
	f.paint(GRAPHITE,.288,.52)
	f.bevel(Vector3(0,.522,long+.055),Vector3(.667,.161,.032),Basis.IDENTITY,.009)
	f.paint(INK,.344,.37,0.,MESH)
	f.box(Vector3(0,.522,long+.073),Vector3(.621,.117,.011))
	_plate(.502,1.)

func _freight():
	var first:=cab.w-.069
	var back:=long-.006
	var p:=Vector3(0,1.624,(first+back)*.5)
	var span:=back-first
	_paint()
	_part(p,Vector3(1.978,1.379,span),.084)
	f.paint(INK,.277,.45)
	_part(Vector3(0,2.108,-.733),Vector3(1.535,.18,1.081),.061)
	# Double-door loading bay. The rubber seal and the embossed returns
	# are separate from both locking rods and the stainless cam latches.
	var face:=Vector3(0,1.621,long+.008)
	_part(face,Vector3(1.823,1.246,.044),.018)
	f.paint(GRAPHITE,.327,.41)
	_part(Vector3(0,1.122,long+.036),Vector3(1.926,.069,.1),.018)
	f.paint(INK,.347,.29)
	_part(Vector3(0,1.084,-long+.049),Vector3(1.883,.063,.157),.017)
	for s:float in [-1.,1.]:
		var lid:=face+X*s*.442+Z*.023
		_paint()
		_part(lid,Vector3(.837,1.153,.024),.011)
		f.paint(GRAPHITE,.306,.48)
		_part(p+X*s*.996+Y*.499,Vector3(.038,.058,span-.095))
		if low:continue
		f.paint(EDGE,.297,.486,.0,CARGO)
		f.box(p+X*s*.991+Y*.096,Vector3(.014,.525,2.18))
		f.paint(INK,.32,.478)
		f.box(p+X*s*.995-Y*.321,Vector3(.016,.027,span-.131))
		f.bevel(lid+X*s*.076-Y*.267+Z*.019,Vector3(.523,.308,.019),Basis.IDENTITY,.008)
		f.bevel(Vector3(1.005*s,1.574,first+.068),Vector3(.026,1.115,.064))
		f.bevel(Vector3(1.005*s,1.574,back-.073),Vector3(.026,1.115,.064))
		for j in 4:
			f.bevel(lid+Vector3(s*.064,.013+.114*j,.018),Vector3(.51,.05,.019),Basis.IDENTITY,.007)
		f.paint(GRAPHITE,.312,.52)
		for j in 3:
			f.box(lid+Vector3(s*.077,-.353+j*.091,.033),Vector3(.461,.044,.018))
			f.bevel(face+Vector3(s*.871,-.376+j*.375,.042),Vector3(.154,.072,.058))
			f.bevel(face+Vector3(s*.146,-.38+j*.419,.046),Vector3(.121,.071,.049))
		f.paint(SILVER,.33,.641)
		f.rod(face+Vector3(s*.146,-.503,.064),face+Vector3(s*.146,.576,.064),.018,.018,8)
		f.bevel(face+Vector3(s*.272,-.074,.077),Vector3(.296,.038,.03),Basis(Z,s*.151),.012)
		for j in 3:f.box(face+Vector3(s*.864,-.376+j*.375,.075),Vector3(.067,.053,.015))
		f.paint(HONEY,.244,.25,1.73)
		f.box(face+Vector3(s*.739,.63,.036),Vector3(.195,.036,.032))
		for j in 4:f.box(Vector3(1.004*s,1.188,first+.297+j*.681),Vector3(.017,.044,.352))
		f.paint(INK,.369,.341)
		f.bevel(Vector3(s*.895,.542,-long+.046),Vector3(.161,.393,.211),Basis(Y,s*.416),.039)
		f.paint(HONEY,.279,.31,1.32)
		f.box(Vector3(s*.822,.551,-long-.076),Vector3(.033,.204,.017))
	if not low:
		f.paint(EDGE,.278,.491,0.,CARGO)
		f.box(face+Vector3(-.509,.275,.049),Vector3(.526,.198,.009))
		f.paint(HONEY,.311,.21,.841)
		for j in 3:f.box(Vector3((j-1)*.311,2.152,-1.276),Vector3(.134,.041,.021))

func _expedition():
	f.paint(INK,.33,.42)
	for s:float in [-1.,1.]:
		_part(Vector3(s*.631,1.914,.529),Vector3(.061,.126,2.285),.017)
		_part(Vector3(s*1.021,.271,0),Vector3(.134,.084,2.),.017)
	# A steel basket, strapped recovery kit and a full size spare tyre.
	var drum:=Vector3(-.111,1.412,long-.044)
	f.paint(RUBBER,.467,.119)
	f.rod(drum-Z*.156,drum+Z*.104,.362,.362,12 if low else 26)
	f.paint(Color("383f3c"),.421,.27)
	_part(Vector3(-.226,2.045,.445),Vector3(.701,.177,1.254),.041)
	f.paint(Color("806337"),.438,.26)
	_part(Vector3(.343,2.047,.559),Vector3(.354,.16,.908),.031)
	if low:return
	f.paint(INK,.33,.42)
	# The swing carrier is bolted to the lower tailgate, not the glass.
	f.bevel(Vector3(-.109,1.129,long-.139),Vector3(1.403,.117,.168),Basis.IDENTITY,.024)
	f.rod(Vector3(-.75,1.122,long-.112),drum-Z*.139,.034,.042,9)
	f.rod(Vector3(.548,1.122,long-.112),drum-Z*.139,.034,.042,9)
	f.bevel(Vector3(0,1.789,1.967),Vector3(1.536,.067,.214),Basis(X,.125),.019)
	f.paint(STOP,.226,.25,1.436)
	f.box(Vector3(0,1.782,2.074),Vector3(.476,.023,.013))
	f.paint(INK,.33,.42)
	for s:float in [-1.,1.]:
		f.rod(Vector3(s*.649,2.04,-.413),Vector3(s*.649,2.04,1.543),.027,.027,8)
		for j in 4:
			var p:=Vector3(s*.649,2.04,-.413+.652*j)
			f.rod(p-Y*.106,p,.022,.022,7)
		f.paint(GRAPHITE,.336,.34)
		var stop:=Vector3(-.109+s*.624,1.109,long-.162)
		f.bevel(stop,Vector3(.128,.131,.197),Basis.IDENTITY,.016)
		f.bevel(Vector3(.896*s,.637,long-.079),Vector3(.138,.47,.194),Basis(Y,-s*.319),.029)
		f.paint(INK,.33,.42)
	for j in 2:
		f.bevel(Vector3(-.226,2.046,-.006+j*.923),Vector3(.715,.189,.056),Basis.IDENTITY,.017)
		f.bevel(Vector3(.343,2.047,.278+j*.585),Vector3(.365,.186,.046),Basis.IDENTITY,.017)
	f.rod(Vector3(-.649,2.04,1.543),Vector3(.649,2.04,1.543),.026,.026,8)
	f.paint(Color("181f22"),.48,.183)
	for j in 28:
		var turn:=Basis(Z,TAU*j/28.)
		f.box(drum+turn*Y*.359,Vector3(.061,.038,.231),turn*Basis(Y,-.053 if j%2==0 else .053))
	f.paint(GRAPHITE,.332,.687)
	f.ring(drum+Z*.106,Z,.256,.013,22,6)
	f.rod(drum+Z*.099,drum+Z*.119,.236,.228,22)
	f.paint(INK,.285,.55)
	f.rod(drum+Z*.117,drum+Z*.124,.193,.186,22)
	for j in 6:
		var turn:=Basis(Z,j*TAU/6.)
		f.paint(SILVER,.286,.73)
		f.bevel(drum+turn*Y*.129+Z*.127,Vector3(.061,.159,.029),turn,.012)
		f.paint(GRAPHITE,.31,.69)
		f.rod(drum+turn*Y*.085+Z*.138,drum+turn*Y*.085+Z*.147,.018,.018,6)
	f.paint(GRAPHITE,.271,.55)
	f.rod(drum+Z*.126,drum+Z*.148,.081,.077,12)
	f.paint(INK,.33,.42)
	for j in 4:
		f.rod(Vector3(-.632,1.939,-.417+.631*j),Vector3(.632,1.939,-.417+.631*j),.019,.019,8)
	f.bevel(Vector3(0,1.947,-.591),Vector3(1.198,.11,.093))
	for i in 9:
		f.paint(ICE,.198,.465,.718)
		f.box(Vector3((i-4)*.124,1.948,-.643),Vector3(.087,.053,.014))
	f.paint(INK,.36,.45)
	f.rod(Vector3(-.511,.761,-long-.071),Vector3(.511,.761,-long-.071),.03,.03,12)
	f.bevel(Vector3(0,.424,-long-.078),Vector3(.863,.154,.047),Basis.IDENTITY,.017)
	for s:float in [-1.,1.]:
		f.rod(Vector3(.511*s,.443,-long-.072),Vector3(.511*s,.761,-long-.071),.031,.031,8)
		f.rod(Vector3(.511*s,.761,-long-.071),Vector3(.683*s,.772,-long+.011),.031,.03,8)
		f.bevel(Vector3(s*.856,.471,long-.046),Vector3(.194,.257,.209),Basis(Y,-s*.41),.045)
		f.paint(HONEY,.238,.32,1.05)
		f.ring(Vector3(s*.291,.864,-long-.079),Z,.059,.009,14,6)
		f.paint(Color("c45e2d"),.338,.56)
		f.ring(Vector3(s*.427,.319,long+.081),Z,.065,.018,12,6)
		f.paint(INK,.36,.45)

func _saloon():
	for s:float in [-1.,1.]:
		f.paint(INK,.234,.568)
		_band(s,1.,.032,[0.,.899,.027,.421,.896,.034,.732,.879,.046,.858,.854,.014],.141)
		if low:continue
		f.paint(SILVER,.194,.769)
		_band(s,1.,.055,[.0,.891,.011,.412,.89,.015,.732,.884,.017,.836,.864,.011],.009)
		_band(s,1.,.059,[.0,.682,.009,.422,.669,.012,.746,.687,.018,.836,.711,.008],.007)
		_band(s,1.,.088,[.242,.277,.016,.517,.262,.021,.727,.282,.019,.821,.324,.008],.012)

func _hatch():
	f.paint(INK,.268,.45)
	_part(Vector3(0,1.324,1.061),Vector3(1.128,.068,.224),.023,Basis(X,.182))
	f.paint(STOP,.213,.23,2.148)
	f.box(Vector3(0,1.305,1.175),Vector3(.539,.016,.009))
	if low:return
	f.paint(INK,.322,.34)
	f.bevel(Vector3(0,.848,long-.096),Vector3(.744,.065,.127),Basis.IDENTITY,.017)
	f.rod(Vector3(.097,.894,1.654),Vector3(-.45,.973,1.536),.019,.009,7)
	for s:float in [-1.,1.]:
		var p:=Vector3(s*.507,.671,long+.068)
		f.paint(INK,.252,.49)
		f.rod(p-Z*.062,p+Z*.006,.138,.128,22)
		f.paint(CHERRY,.28,.341)
		f.rod(p+Z*.005,p+Z*.015,.118,.107,22)
		f.paint(STOP,.19,.24,2.214)
		f.ring(p+Z*.021,Z,.089,.013,20,6)
		f.rod(p+Z*.017,p+Z*.027,.042,.037,12)

func _pickup():
	var start:=cab.w+.03
	var back:=long-.112
	f.paint(INK,.394,.296,0.,CARBON)
	_part(Vector3(0,belt+.019,(start+back)*.5),Vector3(1.84,.064,back-start))
	for s:float in [-1.,1.]:
		var p:=Vector3(s*.891,belt+.115,(start+back)*.5)
		_paint()
		_part(p-Y*.044,Vector3(.185,.359,back-start+.16),.049)
		f.paint(INK,.328,.431)
		f.box(p+Y*.138,Vector3(.188,.023,back-start+.151))
		if low:continue
		f.rod(Vector3(s*.791,belt+.216,start+.054),Vector3(s*.791,apex-.119,start+.054),.046,.046,10)
		f.rod(Vector3(s*.791,apex-.119,start+.054),Vector3(s*.791,belt+.216,start+.688),.046,.046,10)
	f.rod(Vector3(-.791,apex-.119,start+.054),Vector3(.791,apex-.119,start+.054),.046,.046,10)
	_paint()
	_part(Vector3(0,belt+.074,back+.064),Vector3(1.729,.324,.131))
	# Secured tool chest and a bundle of conduit. The rear hoop remains
	# above the load line and provides the anchor for each ratchet strap.
	var crate:=Vector3(-.317,belt+.259,start+.748)
	f.paint(Color("424d50"),.397,.42)
	_part(crate,Vector3(.799,.409,1.074),.043)
	f.paint(Color("7f7562"),.388,.32)
	_part(crate+Y*.219,Vector3(.816,.081,1.086),.022)
	var pipes:=[Vector3(.31,belt+.21,start+.152),Vector3(.585,belt+.21,start+.152),Vector3(.447,belt+.431,start+.152)]
	for q:Vector3 in pipes:
		f.paint(Color("798989"),.385,.621)
		f.rod(q,q+Z*1.403,.134,.134,8 if low else 16)
		if not low:
			f.paint(RUBBER,.508,.21)
			f.rod(q+Z*1.403,q+Z*1.409,.114,.112,14)
	if low:return
	for j in 2:
		var z:=start+.483+j*.622
		f.paint(Color("cb6421"),.376,.267)
		f.bevel(Vector3(-.317,belt+.313,z),Vector3(.842,.463,.067),Basis.IDENTITY,.016)
		for q:Vector3 in pipes:
			f.rod(Vector3(q.x,q.y,z),Vector3(q.x,q.y,z+.067),.14,.14,14)
		f.paint(INK,.362,.28)
		f.bevel(Vector3(-.723,belt+.323,z),Vector3(.07,.123,.093),Basis.IDENTITY,.019)
		f.bevel(crate+Vector3(.262*(j*2-1),.125,.553),Vector3(.09,.12,.043),Basis.IDENTITY,.013)
		f.paint(SILVER,.301,.65)
		f.box(crate+Vector3(.262*(j*2-1),.129,.579),Vector3(.052,.074,.017))
	f.paint(INK,.316,.45)
	f.bevel(Vector3(0,belt+.24,long+.021),Vector3(1.753,.036,.068),Basis.IDENTITY,.012)
	f.bevel(Vector3(0,belt+.111,long+.041),Vector3(.333,.08,.049),Basis.IDENTITY,.018)
	f.paint(SILVER,.273,.68)
	f.box(Vector3(0,belt+.119,long+.066),Vector3(.251,.029,.013))
	for s:float in [-1.,1.]:
		f.paint(INK,.337,.57)
		f.bevel(Vector3(s*.835,1.087,long+.032),Vector3(.194,.487,.087),Basis.IDENTITY,.027)
		f.paint(STOP,.193,.265,2.04)
		f.box(Vector3(s*.771,1.087,long+.084),Vector3(.024,.409,.013))
		f.box(Vector3(s*.903,1.087,long+.084),Vector3(.024,.409,.013))
		for d:float in [-1.,1.]:
			f.box(Vector3(s*.837,1.087+d*.198,long+.084),Vector3(.132,.026,.013))
		f.paint(GRAPHITE,.378,.48)
		f.bevel(Vector3(s*.879,.536,-long+.041),Vector3(.206,.336,.213),Basis(Y,s*.43),.034)
		f.bevel(Vector3(s*.559,.826,-long-.031),Vector3(.061,.346,.087),Basis(Z,-s*.132),.021)
		f.paint(HONEY,.228,.35,1.62)
		f.box(Vector3(s*.774,.54,-long-.084),Vector3(.036,.141,.018))
		f.paint(Color("a53e29"),.382,.49)
		f.ring(Vector3(s*.449,.362,-long-.078),Z,.059,.017,12,6)
	f.paint(GRAPHITE,.361,.418)
	for i in range(-5,6):
		f.box(Vector3(i*.149,belt+.058,(start+back)*.5),Vector3(.044,.027,back-start-.038))
	f.paint(INK,.268,.356)
	f.bevel(Vector3(0,apex-.032,.079),Vector3(1.111,.104,.183))
	f.paint(HONEY,.225,.37,1.365)
	for s:float in [-1.,1.]:
		f.box(Vector3(s*.298,apex-.019,-.021),Vector3(.386,.06,.018))
