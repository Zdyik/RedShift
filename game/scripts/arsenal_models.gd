extends RefCounted
## All small arms use the same grip origin. +X points along the bore.
const C=preload("res://scripts/cargo_list.gd")
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("111a22")
const RUBBER:=Color("222a31")
const STEEL:=Color("495865")
const TI:=Color("a4b5b9")
const WHITE:=Color("d3d9d5")
const RED:=Color("f3693b")
const LIT:=Color("66e6f9")
const GOLD:=Color("c69554")
const PAINT:=[Color("aab4b7"),Color("456477"),Color("bb5e35"),Color("876549"),Color("d2cfc2"),Color("457e81")]
var f:F

func b(c:Color,at:Vector3,size:Vector3,turn:=0.,glow:=0.):
	f.paint(c,.32 if c!=RUBBER else .63,.52 if c!=RUBBER else .07,glow)
	if glow==0. and size[size.min_axis_index()]>.009:f.bevel(at,size,Basis(Z,turn),.004)
	else:f.box(at,size,Basis(Z,turn))

func tube(c:Color,at:Vector3,dir:Vector3,r:float,end:=-1.,glow:=0.):
	f.paint(c,.25,.56,glow)
	f.rod(at,at+dir,r,end,16)

func build(forge:F,id:int):
	f=forge
	if id<=C.BURST:_firearm(id)
	elif id<=C.KNIFE:_blade(id==C.KATANA)
	else:_suit(id)

func _firearm(id:int):
	var length:float=C.ARMS[id][8]
	var sidearm:=id==C.PISTOL
	var shotgun:=id==C.SHOTGUN
	var long:=id==C.MARKSMAN
	var smg:=id==C.SMG
	var tone:Color=PAINT[id-C.PISTOL]
	var barrel:=Y*.205
	var end:=length-(.027 if sidearm else (.069 if smg else (.224 if long else .114)))
	var start:=-.078 if sidearm else -.122
	var span:=end-start
	var upper:=barrel+X*(end+start)*.5
	var r:=.019 if sidearm else .033
	# Receiver, tapered handgrip and recessed trigger.
	b(INK,upper,Vector3(span,.061,r*2.))
	b(tone,upper+Y*.011,Vector3(span-.009,.036,r*2.+.009))
	b(STEEL,Vector3(.025,.163,0),Vector3(.148,.036,r*1.88))
	b(RUBBER,Vector3(-.007,.103,0),Vector3(.046,.146,.041),-.209)
	b(INK,Vector3(-.02,.035,0),Vector3(.054,.024,.048),-.12)
	b(INK,Vector3(.05,.111,0),Vector3(.072,.008,.024))
	b(STEEL,Vector3(.081,.129,0),Vector3(.009,.04,.022),.134)
	b(TI,Vector3(.047,.136,0),Vector3(.009,.025,.012),-.42)
	for j in 9:b(STEEL,Vector3(-.018+j*.0023,.047+j*.011,0),Vector3(.045,.003,.043),-.075)
	tube(INK,barrel, X*length,.014 if sidearm else .021)
	tube(STEEL,barrel+X*(length-.047),X*.046,.021 if sidearm else .03)
	tube(INK,barrel+X*(length-.006),X*.009,.013 if shotgun else .009)
	for side in [-1.,1.]:
		var wall:Vector3=Z*side*(r+.005)
		for i in 6:
			b(INK,barrel+wall+Vector3(start+.017+i*.009,.012,0),Vector3(.004,.028,.003),-.25)
		b(INK,barrel+wall+X*.053,Vector3(.092,.024,.004))
		b(RED,barrel+wall*1.06+X*.076,Vector3(.031,.015,.004))
		for i in 3:b(LIT,barrel+wall*1.09+X*(.018+i*.012),Vector3(.007,.009,.003),0.,1.3)
		tube(TI,barrel+wall-Y*.022-X*.038,Z*side*.004,.005)
	b(INK,barrel+Vector3(end-.018,.036,0),Vector3(.015,.015,.01))
	b(LIT,barrel+Vector3(end-.023,.043,0),Vector3(.007,.005,.008),0.,1.03)
	if sidearm:
		b(INK,Vector3(-.081,.21,0),Vector3(.009,.041,.042))
		for y in [.2,.211,.222]:b(STEEL,Vector3(-.086,y,0),Vector3(.004,.004,.026))
		for side in [-1.,1.]:b(INK,barrel+Vector3(-.06,.037,side*.014),Vector3(.025,.017,.014))
		return
	# Slotted rail, cheek piece and butt pad.
	var stock:=.162 if smg else (.308 if long else .247)
	b(INK,Vector3(-stock*.51,.18,0),Vector3(stock,.042,.042))
	b(tone,Vector3(-stock+.027,.167,0),Vector3(.074,.098,.051),-.13)
	b(RUBBER,Vector3(-stock-.013,.16,0),Vector3(.025,.126,.058),-.092)
	for j in 9:
		b(INK,Vector3(-stock-.026+j*.0011,.11+j*.012,0),Vector3(.005,.006,.055),-.092)
	for z in [-.025,.025]:
		tube(STEEL,Vector3(-stock-.016,.205,z),X*.044,.006)
		tube(TI,Vector3(-stock-.02,.205,z),X*.004,.003)
	if not smg:b(STEEL,Vector3(-stock+.08,.204,0),Vector3(.159,.034,.058))
	b(INK,Vector3(-.124,.214,0),Vector3(.019,.046,.07))
	b(STEEL,Vector3(-.133,.217,0),Vector3(.006,.026,.056))
	for j in 6:
		b(INK,Vector3(-stock+.025+j*.016,.222,0),Vector3(.006,.005,.051))
		b(LIT if j<4 else INK,Vector3(-.137,.219,-.018+j*.007),Vector3(.002,.006,.005),0.,1.35 if j<4 else 0.)
	for j in int(span/.023):
		b(INK,barrel+Vector3(start+.012+j*.023,.034,0),Vector3(.016,.01,.043))
	b(RUBBER,barrel+Vector3((.171+end)*.5,-.027,0),Vector3(end-.151,.049,.069))
	for j in int((end-.158)/.026):
		b(STEEL,barrel+Vector3(.176+j*.026,-.027,0),Vector3(.007,.049,.072))
		b(INK,barrel+Vector3(.176+j*.026,.01,0),Vector3(.016,.012,.079))
	if shotgun:
		tube(STEEL,barrel-Y*.053+X*.12,X*(length-.157),.02)
		for j in 5:
			tube(RED,Vector3(.13+.024*j,.148,.044),Y*.065,.011)
			tube(GOLD,Vector3(.13+.024*j,.141,.044),Y*.012,.011)
	else:
		var mag:=Vector3(.132,.109,0)
		b(INK,mag,Vector3(.057,.155,.046),.12)
		b(STEEL,mag-Y*.054+X*.008,Vector3(.053,.098,.042),.17)
		b(INK,mag-Y*.097+X*.016,Vector3(.06,.021,.048),.17)
		b(RED,mag-Y*.069+X*.011,Vector3(.055,.012,.044),.17)
	if long:
		b(INK,Vector3(.006,.257,0),Vector3(.12,.046,.042))
		var at:=Y*.302
		tube(INK,at-X*.155,X*.31,.033)
		tube(STEEL,at+X*.125,X*.084,.036,.06)
		tube(INK,at+X*.197,X*.019,.062)
		tube(Color("287590"),at+X*.216,X*.002,.05)
		for x in [-.154,-.054,.051,.148]:tube(STEEL,at+X*x,X*.019,.043)
		tube(RUBBER,at,Y*.061,.023)
		tube(INK,barrel+X*(length-.154),X*.151,.033)
	else:
		b(INK,Y*.249,Vector3(.081,.021,.072))
		for s in [-1.,1.]:
			b(STEEL,Y*.285+Z*.032*s,Vector3(.044,.062,.008))
			b(RED,Y*.279+Z*.032*s-X*.023,Vector3(.004,.01,.007),0.,.75)
			tube(RUBBER,Y*.292+Z*.033*s,Z*s*.013,.012)
			tube(TI,Y*.292+Z*.045*s,Z*s*.003,.007)
			b(INK,Y*.298+Z*.033*s-X*.022,Vector3(.004,.019,.008))
			tube(TI,Y*.251+Z*.022*s-X*.044,X*.009,.004)
		b(INK,Y*.318,Vector3(.044,.009,.071))
		b(STEEL,Y*.323,Vector3(.041,.004,.063))
		b(TI,Y*.252-X*.042,Vector3(.002,.002,.029))

func _blade(long:bool):
	var guard:=Vector3(.097 if long else .062,.114,0)
	var h:=.286 if long else .139
	tube(RUBBER,guard-X*h,X*h,.019)
	tube(GOLD,guard-X*(h+.011),X*.023,.022)
	tube(STEEL,guard-X*.012,X*.02,.046 if long else .036)
	tube(GOLD,guard-X*.004,X*.008,.047 if long else .037)
	for j in (14 if long else 6):
		var at:=guard-X*(.026+j*.0186)
		b(STEEL,at,Vector3(.008,.042,.04),.41)
		b(INK,at,Vector3(.009,.042,.041),-.41)
	var segments:=24 if long else 8
	var length:=.938 if long else .206
	var step:=length/segments
	for i in segments:
		var t:=(i+.5)/segments
		var curve:=.072 if long else .006
		var pos:=guard+X*(length*t)+Y*curve*t*t
		var angle:=atan2(2.*curve*t,length)
		var depth:=(.039 if long else .05)*(1.-.93*smoothstep(.79 if long else .53,1.,t))
		b(TI,pos,Vector3(step+.002,depth,.009),angle)
		b(WHITE,pos-Y*depth*.41,Vector3(step+.001,depth*.19,.01),angle,.21)
		b(STEEL,pos+Y*depth*.28,Vector3(step+.002,depth*.43,.011),angle)
		if t<.85:b(LIT,pos+Y*.004,Vector3(step+.001,.0028,.012),angle,.86)
	b(GOLD,guard+X*.021,Vector3(.041,.045,.022))

func _suit(id:int):
	if id==C.HELMET:
		f.paint(INK,.39,.47)
		f.ball(Y*.174,Vector3(.152,.155,.158),22,12)
		f.paint(STEEL,.36,.52)
		f.ball(Y*.245,Vector3(.159,.104,.164),22,10)
		b(RUBBER,Vector3(0,.173,-.122),Vector3(.264,.11,.095))
		b(Color("226984"),Vector3(0,.175,-.17),Vector3(.236,.067,.012))
		b(LIT,Vector3(0,.193,-.178),Vector3(.21,.005,.005),0.,1.04)
		for s in [-1.,1.]:
			tube(TI,Y*.165+X*s*.124,X*s*.045,.068,.053)
			tube(INK,Y*.165+X*s*.16,X*s*.016,.039)
			b(RED,Vector3(s*.096,.094,-.128),Vector3(.025,.02,.051))
	elif id==C.BRACERS:
		for s in [-1.,1.]:
			var p:Vector3=X*s*.096
			tube(RUBBER,p,Y*.221,.059,.079)
			for j in 4:tube(STEEL,p+Y*(j*.052+.012),Y*.044,.069+j*.004,.073+j*.004)
			b(INK,p+Vector3(0,.119,-.071),Vector3(.072,.147,.031))
			for j in 3:b(LIT,p+Vector3(0,.145-j*.022,-.09),Vector3(.042,.007,.006),0.,1.2)
	else:
		var heavy:=id==C.CUIRASS
		b(RUBBER,Y*.209,Vector3(.374,.413,.252))
		for s in [-1.,1.]:
			b(INK,Vector3(.131*s,.42,0),Vector3(.086,.132,.261),-.09*s)
			b(STEEL,Vector3(.154*s,.32,-.125),Vector3(.107,.167,.066),-.26*s)
			for j in 4:b(INK,Vector3(.194*s,.061+j*.058,0),Vector3(.041,.036,.214))
		for j in 5:
			b(STEEL if heavy else Color("657664"),Vector3(0,.056+j*.073,-.131),Vector3(.325-j*.013,.065,.049))
		b(TI if heavy else INK,Vector3(0,.305,-.157),Vector3(.192,.121,.028))
		b(RED,Vector3(0,.314,-.174),Vector3(.127,.017,.007))
		if heavy:
			for s in [-1.,1.]:
				b(STEEL,Vector3(s*.182,.413,0),Vector3(.114,.128,.293),s*-.37)
				b(TI,Vector3(s*.213,.412,0),Vector3(.038,.074,.301))
