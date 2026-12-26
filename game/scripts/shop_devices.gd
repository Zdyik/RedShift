extends RefCounted
## Bench equipment, built directly into the cached room mesh. +Z is the
## customer's side. Leave the last 19 cm of the counter free for pickups.
const F=preload("res://scripts/relay_forge.gd")
const Print=preload("res://scripts/prop_print.gd")
const Cargo=preload("res://scripts/cargo_list.gd")
const Plants=preload("res://scripts/relay_botany.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("202a36")
const SEAL:=Color("111721")
const SATIN:=Color("849399")
const NICKEL:=Color("c9d4d3")
const PAPER:=Color("f6ead0")
const CREAM:=Color("dbdeda")
const WOOD:=Color("78492e")
const BRASS:=Color("cd9155")
const CLAY:=Color("b64d33")
const GREEN:=Color("32635e")
const MINT:=Color("66edca")
const BLUE:=Color("74cbf6")
const ORANGE:=Color("ff994b")
const SEGMENTS:=[63,6,91,79,102,109,125,7,127,111]
const STROKES:=[Vector2(0,1),Vector2(.54,.5),Vector2(.54,-.5),Vector2(0,-1),Vector2(-.54,-.5),Vector2(-.54,.5),Vector2(0,0)]
var f:F

func _init(batch:F):
	f=batch

# The price rail only quotes fixed merchandise. Random aisle stock and
# sale items at the front of the desk change after this mesh is cached.
func digits(p:Vector3,value:int,count:int,height:float,turn:=Basis.IDENTITY):
	var unit:=height*.45
	for i in count:
		var mask:int=SEGMENTS[value%10]
		value=value/10
		var at:=p+turn.x*((count-1)*.5-i)*unit*1.72
		for j in 7:
			if not (mask & (1<<j)):continue
			var q:Vector2=STROKES[j]
			var size:=Vector2(.9,.169) if q.x==0. else Vector2(.169,.85)
			f.panel(at+turn*Vector3(q.x*unit,q.y*unit,0),size*unit,turn)

func ticket(p:Vector3,id:int,turn:=Basis.IDENTITY):
	f.paint(INK,.46,.25)
	if turn!=Basis.IDENTITY:
		f.box(p-Y*(p.y*.5)-Z*.006,Vector3(.13,p.y,.031))
	f.box(p,Vector3(.149,.057,.012),turn)
	f.paint(PAPER,.62,.02)
	f.panel(p+turn.z*.0068,Vector2(.139,.049),turn)
	f.paint(SEAL,.56,.04)
	digits(p+turn*Vector3(.019,0,.008),Cargo.price(id),3,.034,turn)
	for i in 7:
		f.panel(p+turn*Vector3(-.061+i*.005,.001,.008),Vector2(.002+.001*(i%2),.027),turn)

func shelf(row:Vector3,stock:Array,level:int):
	f.paint(INK,.44,.13)
	f.box(row+Vector3(0,.038,.14),Vector3(2.536,.005,.292))
	for i in 3:
		# Cargo.room_items replaces items 1 and 2 of each group of three.
		var q:=row+X*(-1.12+i*.825)
		ticket(q+Vector3(0,-.003,.316),stock[(level*2+i)%stock.size()])
		f.paint(SATIN,.42,.56)
		f.box(q+Vector3(-.136,.056,.127),Vector3(.008,.042,.258))
		for j in 5:
			f.box(q+Vector3(-.089+j*.179,.046,.262),Vector3(.154,.013,.006))
	f.paint(NICKEL,.42,.43)
	f.box(row+Vector3(0,-.053,.188),Vector3(2.534,.029,.082))
	f.paint(Color("ffd9ac"),.34,.07,1.18)
	f.box(row+Vector3(0,-.07,.188),Vector3(2.489,.012,.042))

func checkout(p:Vector3):
	var t:=Basis(Y,.157)*Basis(X,-.343)
	f.paint(INK,.44,.25)
	f.bevel(p+Y*.018,Vector3(.332,.036,.247),Basis.IDENTITY,.008)
	f.paint(SATIN,.31,.73)
	f.rod(p+Y*.035,p+Y*.161,.068,.041,12)
	f.rod(p+Y*.16-X*.09,p+Y*.16+X*.09,.041,-1.,12)
	var q:=p+Y*.224
	f.paint(INK,.34,.17)
	f.bevel(q,Vector3(.447,.281,.061),t,.013)
	f.paint(BRASS,.36,.62)
	f.bevel(q+t.z*.028,Vector3(.433,.264,.014),t,.004)
	f.paint(SEAL,.32,.19)
	f.bevel(q+t.z*.034,Vector3(.424,.258,.009),t,.003)
	Print.display(f,14,q+t*Vector3(-.053,.021,.04),.299,.17,t)
	for i in 12:
		var u:=q+t*Vector3(.121+.034*(i%3),.065-.041*floori(i/3.),.045)
		f.paint(GREEN if i==11 else (CLAY if i==9 else SATIN),.41,.41)
		f.bevel(u,Vector3(.029,.034,.016),t,.003)
		f.paint(PAPER,.46,.04,.46)
		var cap:=u+t.z*.009
		if i==9:
			for s:float in [-1.,1.]:f.panel(cap,Vector2(.018,.002),t*Basis(Z,s*.785))
		elif i==11:
			f.panel(cap-t.x*.004,Vector2(.008,.002),t*Basis(Z,-.75))
			f.panel(cap+t.x*.003+t.y*.003,Vector2(.016,.002),t*Basis(Z,.94))
		else:digits(cap,0 if i==10 else i+1,1,.018,t)
	f.paint(SATIN,.35,.63)
	f.box(q+t*Vector3(-.049,-.092,.043),Vector3(.274,.028,.015),t)
	f.paint(SEAL,.51,.03)
	f.panel(q+t*Vector3(-.049,-.092,.052),Vector2(.252,.011),t)
	f.paint(MINT,.32,.03,1.21)
	f.panel(q+t*Vector3(.155,.105,.041),Vector2(.088,.009),t)

func _dial(p:Vector3,r:float):
	f.paint(SEAL,.49,.16)
	f.rod(p,p+Z*.012,r*1.15,-1.,20)
	f.paint(NICKEL,.33,.63)
	f.rod(p+Z*.01,p+Z*.036,r,r*.91,20)
	f.paint(INK,.48,.34)
	f.rod(p+Z*.036,p+Z*.041,r*.79,-1.,18)
	for i in 13:
		var b:=Basis(Z,(i-6)*.375)
		f.panel(p+b.y*r*1.29+Z*.003,Vector2(.004,.014 if i%3==0 else .008),b)
	f.paint(ORANGE,.32,.19,.85)
	f.panel(p+Vector3(.48*r,.26*r,.042),Vector2(.006,r*.61),Basis(Z,-1.08))

func _port(p:Vector3,index:int):
	f.paint(SEAL,.35,.31)
	f.rod(p,p+Z*.017,.021,-1.,10)
	f.paint(MINT if index%2 else ORANGE,.35,.15,.51)
	f.rod(p+Z*.017,p+Z*.021,.013,-1.,10)

func _wash():
	# Enamel cabinet on vibration mounts, with a turned drum door, dark
	# convex porthole, over-centre handle and a separate detergent drawer.
	for s:float in [-1.,1.]:
		for z:float in [-.243,.223]:
			var at:=Vector3(.469*s,0,z)
			f.paint(SEAL,.66)
			f.rod(at,at+Y*.047,.052,.041,9)
	f.paint(Color("98b4b6"),.36,.08)
	f.bevel(Vector3(0,.423,-.045),Vector3(1.114,.773,.634),Basis.IDENTITY,.037)
	f.paint(INK,.36,.61)
	f.bevel(Vector3(0,.801,-.045),Vector3(1.12,.039,.648),Basis.IDENTITY,.008)
	f.paint(CREAM,.32,.07)
	f.bevel(Vector3(0,.827,-.04),Vector3(1.135,.039,.658),Basis.IDENTITY,.012)
	f.bevel(Vector3(0,.352,.263),Vector3(1.082,.594,.039),Basis.IDENTITY,.009)
	f.bevel(Vector3(0,.722,.268),Vector3(1.088,.135,.053),Basis.IDENTITY,.008)
	var p:=Vector3(-.103,.355,.279)
	f.paint(SEAL,.38,.22)
	f.rod(p,p+Z*.021,.282,-1.,36)
	f.paint(SATIN,.27,.78)
	f.turned(p,[Vector2(.279,.018),Vector2(.28,.037),Vector2(.268,.048),
		Vector2(.253,.058),Vector2(.221,.061),Vector2(.214,.053)],40,Basis(X,PI*.5))
	f.paint(SEAL,.62,.03)
	f.ring(p+Z*.049,Z,.206,.017,36,6)
	f.paint(Color("253e4d"),.18,.18)
	f.ball(p+Z*.03,Vector3(.207,.207,.037),32,10)
	f.paint(Color("75b3c2"),.22,.44,.16)
	f.ring(p+Z*.053,Z,.158,.003,14,4,3.55,5.61)
	f.paint(INK,.36,.48)
	f.bevel(p-X*.266+Z*.039,Vector3(.074,.139,.064))
	f.bevel(p+X*.243+Z*.055,Vector3(.061,.181,.047))
	f.paint(NICKEL,.28,.62)
	f.ring(p+Z*.082,Z,.245,.014,10,6,PI-.321,PI+.321)
	f.paint(SATIN,.31,.47)
	f.bevel(Vector3(-.38,.722,.295),Vector3(.286,.113,.018))
	f.paint(INK,.49,.19)
	f.box(Vector3(-.38,.744,.305),Vector3(.227,.022,.009))
	_dial(Vector3(-.128,.722,.295),.046)
	f.paint(SEAL,.36,.28)
	f.bevel(Vector3(.15,.722,.294),Vector3(.339,.115,.018),Basis.IDENTITY,.006)
	f.paint(MINT,.24,.07,1.29)
	digits(Vector3(.116,.721,.305),42,2,.082)
	for i in 4:f.panel(Vector3(.201+i*.023,.714,.306),Vector2(.015,.041-i*.005))
	for i in 3:_port(Vector3(.371+i*.059,.723,.295),i)
	Print.face(f,58,Vector3(.381,.506,.284),.164,.179)
	f.paint(INK,.49,.13)
	for i in 6:f.box(Vector3(.381,.164+i*.022,.283),Vector3(.207,.011,.006))
	_side_slots(.557,.401)

func _side_slots(x:float,h:float):
	var turn:=Basis(Y,PI*.5)
	f.paint(INK,.51,.13)
	for i in 7:f.panel(Vector3(x+.0015,h+i*.026,-.083),Vector2(.237,.013),turn)
	Print.face(f,59,Vector3(x+.0015,h-.138,-.082),.137,.146,turn)

func _clinic():
	# A portable patient monitor with an open handle, a latched emergency
	# compartment and a separate tray of colour-coded sample tubes.
	f.paint(INK,.45,.33)
	f.bevel(Vector3(-.083,.04,-.025),Vector3(1.067,.08,.51))
	f.paint(CREAM,.32,.04)
	f.bevel(Vector3(-.14,.372,-.04),Vector3(.908,.631,.424),Basis.IDENTITY,.044)
	f.paint(GREEN,.42,.29)
	f.bevel(Vector3(-.142,.385,.172),Vector3(.867,.549,.056),Basis.IDENTITY,.024)
	f.paint(SEAL,.34,.14)
	f.bevel(Vector3(-.194,.461,.204),Vector3(.711,.358,.031),Basis.IDENTITY,.014)
	Print.display(f,12,Vector3(-.194,.461,.221),.683,.333)
	for i in 3:_port(Vector3(.225,.591-.056*i,.2),i)
	_dial(Vector3(.22,.362,.2),.041)
	f.paint(CREAM,.34,.06)
	f.bevel(Vector3(-.141,.193,.209),Vector3(.82,.127,.025),Basis.IDENTITY,.008)
	f.paint(Color("a32b32"),.47,.08)
	var cross_mark:=Vector3(-.478,.193,.223)
	for s in [Vector2(.086,.029),Vector2(.029,.086)]:f.panel(cross_mark,s)
	f.paint(SATIN,.29,.61)
	for x:float in [-.321,.132]:
		var q:=Vector3(x,.194,.228)
		f.bevel(q,Vector3(.063,.107,.022),Basis.IDENTITY,.004)
		f.box(q+Z*.019,Vector3(.047,.051,.018))
		f.rod(q-X*.035+Z*.017,q+X*.035+Z*.017,.011,-1.,7)
	f.paint(INK,.48,.29)
	f.bevel(Vector3(-.095,.193,.228),Vector3(.272,.044,.021))
	f.paint(NICKEL,.34,.47)
	f.bevel(Vector3(-.095,.205,.248),Vector3(.298,.021,.034))
	for x:float in [-.386,.106]:
		f.bevel(Vector3(x,.728,-.044),Vector3(.058,.11,.068),Basis.IDENTITY,.011)
	f.paint(GREEN,.49,.09)
	f.rod(Vector3(-.416,.779,-.044),Vector3(.136,.779,-.044),.034,-1.,12)
	f.paint(INK,.42,.22)
	for i in 15:
		f.box(Vector3(-.333+i*.027,.779,-.044),Vector3(.006,.071,.04))
	f.paint(GREEN,.52,.13)
	var foot:=Vector3(.463,0,.049)
	f.bevel(foot+Y*.043,Vector3(.28,.086,.359))
	f.paint(SATIN,.3,.67)
	f.bevel(foot+Y*.213,Vector3(.271,.036,.336),Basis.IDENTITY,.008)
	for i in 2:
		f.rod(foot+X*(i-.5)*.225+Y*.07,foot+X*(i-.5)*.225+Y*.21,.012,-1.,8)
	for i in 6:
		var u:=foot+Vector3((i%2-.5)*.105,0,(1-floori(i/2.))*.101)
		var h:=.356+.036*floori(i/2.)
		f.paint(CREAM,.24,.12)
		f.rod(u+Y*.081,u+Y*h,.036,.038,12)
		f.paint([CLAY,GREEN,BRASS][i%3],.38,.16)
		f.rod(u+Y*(h-.029),u+Y*h,.041,-1.,12)
		Print.wrap(f,46,u+Y*(h-.107),.039,.068,2.24,-1.,7)
	# Flexible sensor lead runs through the rear sockets behind the tray.
	f.paint(INK,.52,.03)
	f.pipe([Vector3(.297,.478,-.097),Vector3(.441,.478,-.097),Vector3(.591,.572,-.137),
		Vector3(.627,.388,-.181),Vector3(.602,.122,-.24),Vector3(.443,.078,-.105)],.011,6)

func _pixel_ship(mid:Vector3,col:Color,enemy:bool):
	var stripes:=[3,5,9,7,3] if enemy else [1,3,3,5,9,9,3]
	f.paint(col,.37,.1,1.36)
	for i in stripes.size():
		f.panel(mid-Y*.007*i,Vector2(stripes[i]*.007,.0072))
	f.paint(INK,.44,.08)
	f.panel(mid+Z*.001-Y*.02,Vector2(.012,.007))
	f.paint(ORANGE,.36,.08,1.71)
	for side:float in [-1.,1.]:
		f.panel(mid+Vector3(side*.014,-.007*stripes.size(),.001),Vector2(.008,.017))

func _arcade(accent:Color):
	# Tabletop two-player cabinet, canted screen and overhanging marquee.
	var case_colour:=CLAY.lerp(accent,.28)
	f.paint(INK,.43,.14)
	f.bevel(Vector3(0,.079,-.001),Vector3(1.154,.158,.69))
	f.bevel(Vector3(0,.47,-.176),Vector3(1.096,.686,.319))
	var b:=Basis(X,-.176)
	var face:=Vector3(0,.516,.083)
	f.paint(SEAL,.39,.24)
	f.bevel(face,Vector3(1.079,.588,.22),b,.026)
	for s:float in [-1.,1.]:
		f.paint(case_colour,.35,.11)
		f.bevel(Vector3(s*.564,.471,-.097),Vector3(.071,.749,.51),Basis.IDENTITY,.027)
		f.bevel(Vector3(s*.564,.188,.127),Vector3(.071,.218,.481),Basis.IDENTITY,.021)
		f.paint(BRASS,.33,.66)
		f.box(Vector3(s*.563,.537,.16),Vector3(.022,.591,.017))
		f.paint(INK,.43,.17)
		f.rod(Vector3(.595*s,.566,-.096),Vector3(.61*s,.566,-.096),.141,-1.,22)
		f.paint(ORANGE,.26,.32,.83)
		f.ring(Vector3(.613*s,.566,-.096),X,.108,.009,24,5)
		Print.face(f,48,Vector3(.614*s,.566,-.096),.122,.142,Basis(Y,s*PI*.5))
	f.paint(BRASS,.36,.66)
	f.bevel(Vector3(0,.842,-.019),Vector3(1.208,.111,.593))
	f.paint(SEAL,.37,.12)
	f.bevel(Vector3(0,.845,.281),Vector3(1.16,.083,.024))
	for i in 18:
		f.paint(ORANGE if i%4 else BLUE,.36,.12,.91)
		f.panel(Vector3((i-8.5)*.061,.845,.294),Vector2(.033,.061),Basis(Z,-.48))
	var saved:=f.at
	f.at=saved*Transform3D(b,face+b.z*.112)
	f.paint(Color("142336"),.22,.09,.21)
	f.panel(Vector3.ZERO,Vector2(.978,.483))
	for i in 46:
		f.paint(PAPER if i%5 else BLUE,.31,.11,.58)
		f.panel(Vector3(.469*sin(i*2.41),.187*cos(i*5.72),.002),Vector2.ONE*(.002+.001*(i%4)))
	for i in 5:
		_pixel_ship(Vector3((i-2)*.139,.138-.039*(i%2),.004),CLAY.lightened(.38),true)
	for i in 5:
		f.paint(BLUE,.25,.14,.82)
		f.panel(Vector3(-.396+.019*i,.009-.042*i,.004),Vector2(.036,.004),Basis(Z,.171))
	f.paint(ORANGE,.46,.07,1.31)
	digits(Vector3(-.39,.209,.004),7600,5,.032)
	f.paint(MINT,.41,.08,1.12)
	digits(Vector3(.394,.209,.004),5480,5,.032)
	f.paint(BLUE,.42,.14,.98)
	for i in 3:f.panel(Vector3(.1,.043-.048*i,.003),Vector2(.006,.024))
	_pixel_ship(Vector3(.102,-.139,.004),MINT,false)
	f.at=saved
	f.paint(INK,.36,.33)
	f.bevel(Vector3(0,.166,.248),Vector3(1.11,.091,.272))
	for s:float in [-1.,1.]:
		var u:=Vector3(s*.259,.211,.305)
		var stick:=u-X*.136
		f.paint(SEAL,.51,.12)
		f.rod(stick,stick+Y*.012,.063,.049,14)
		f.paint(SATIN,.32,.62)
		f.rod(stick,stick+Y*.091,.014,-1.,9)
		f.paint(CLAY if s<0. else GREEN,.23,.1)
		f.ball(stick+Y*.103,Vector3.ONE*.038,14,7)
		for j in 4:
			var pt:=u+X*(.017+j*.063)-Y*.002+Z*(.017*cos(j*PI))
			f.paint(SEAL,.46,.08)
			f.rod(pt,pt+Y*.014,.029,-1.,10)
			f.paint(ORANGE if j%2 else BLUE,.24,.05,.67)
			f.rod(pt+Y*.014,pt+Y*.021,.023,.021,12)
		f.paint(NICKEL,.28,.58)
		f.bevel(u+Vector3(0,-.124,.045),Vector3(.137,.083,.026),Basis.IDENTITY,.005)
		f.paint(SEAL,.53,.11)
		f.panel(u+Vector3(0,-.124,.059),Vector2(.098,.015))

func _gyro():
	# Successive rings turn about their own parent axis. The two bearings on
	# each frame actually meet the next frame, including the central flywheel.
	f.paint(INK,.43,.43)
	f.bevel(Y*.042,Vector3(1.284,.084,.539))
	f.paint(BRASS,.31,.71)
	f.bevel(Y*.083,Vector3(1.249,.021,.51),Basis.IDENTITY,.005)
	var centre:=Y*.544
	for side:float in [-1.,1.]:
		var pin:=centre+X*.531*side
		var foot:=Vector3(.531*side,.093,0)
		f.paint(SATIN,.37,.68)
		for s:float in [-1.,1.]:
			f.rod(foot+Z*.186*s,pin,.046,.022,10)
		f.paint(INK,.44,.47)
		f.rod(pin-X*.062,pin+X*.062,.086,-1.,16)
		f.paint(BRASS,.34,.71)
		f.rod(pin+X*.062*side,pin+X*.073*side,.066,.059,18)
		f.paint(SATIN,.37,.67)
		f.rod(pin+X*.071*side,pin+X*.093*side,.039,-1.,6)
	var pose:=Basis.IDENTITY
	var outer:=.531
	for i in 3:
		var axis:=pose.y if i==1 else pose.x
		var r:=.391-.083*i
		pose=Basis(axis,[.245,-.629,-.974][i])*pose
		f.paint([BRASS,INK,NICKEL][i],.33,.64)
		f.ring(centre,pose.z,r,.028,36,7)
		f.paint(INK if i!=1 else BRASS,.29,.57)
		f.ring(centre+pose.z*.027,pose.z,r,.005,32,4)
		for s:float in [-1.,1.]:
			f.paint(SATIN,.37,.73)
			f.rod(centre+axis*(r-.019)*s,centre+axis*outer*s,.023,-1.,10)
			f.paint(INK,.37,.51)
			f.rod(centre+axis*(r-.022)*s,centre+axis*(r+.029)*s,.036,-1.,10)
		if i==0:
			f.paint(PAPER,.41,.18,.25)
			for j in 36:
				var b:=pose*Basis(Z,TAU*j/36.)
				f.panel(centre+b.y*r+b.z*.033,Vector2(.005,.022 if j%3==0 else .012),b)
		outer=r
	f.paint(SATIN,.31,.62)
	f.rod(centre-pose.y*.221,centre+pose.y*.221,.018,-1.,10)
	f.paint(INK,.4,.49)
	f.turned(centre,[Vector2(.018,-.098),Vector2(.037,-.091),Vector2(.051,-.058),
		Vector2(.136,-.038),Vector2(.142,-.031),Vector2(.142,.031),Vector2(.136,.038),
		Vector2(.051,.058),Vector2(.037,.091),Vector2(.018,.098)],28,pose)
	for j in 5:
		f.paint(MINT if j==2 else BRASS,.3,.64,.91 if j==2 else 0.)
		f.ring(centre+pose.y*(j-2)*.013,pose.y,.142,.005,24,4)
	f.paint(INK,.38,.39)
	f.bevel(Vector3(0,.102,.224),Vector3(.419,.167,.089),Basis(X,-.195))
	Print.display(f,5,Vector3(0,.112,.269),.248,.131,Basis(X,-.195))
	Print.face(f,56,Vector3(.166,.112,.269),.067,.094,Basis(X,-.195))
	_port(Vector3(-.166,.11,.265),1)

func _optics():
	# A brass objective, aperture collar and focus helicoid share the same
	# optical axis. Three angled legs support its geared pan / tilt head.
	var mount:=Vector3(-.125,.422,-.062)
	for i in 3:
		var b:=Basis(Y,TAU*i/3.+.53)
		var foot:=mount-Y*.396+b.z*.337
		var knee:=mount.lerp(foot,.51)
		f.paint(INK,.59,.1)
		f.rod(foot-Y*.026,foot+Y*.022,.042,.032,10)
		f.paint(NICKEL,.3,.69)
		f.rod(foot,knee,.02,.027,10)
		f.paint(INK,.37,.52)
		f.rod(knee,mount,.039,.046,10)
		f.rod(knee,knee-b.z*.163,.009,-1.,7)
		f.paint(BRASS,.28,.77)
		f.rod(knee,knee.lerp(mount,.127),.044,-1.,12)
	f.paint(SATIN,.31,.71)
	f.rod(mount-Y*.228,mount+Y*.035,.046,-1.,14)
	f.paint(INK,.35,.46)
	f.rod(mount,mount+Y*.152,.116,.078,20)
	f.paint(BRASS,.32,.68)
	f.rod(mount+Y*.044,mount+Y*.061,.115,-1.,20)
	var b:=Basis(Y,-.417)*Basis(X,-.14)
	var u:=mount+Y*.209
	f.paint(INK,.39,.46)
	f.rod(u-b.x*.182,u+b.x*.182,.073,-1.,16)
	f.paint(BRASS,.32,.74)
	f.rod(u+b.x*.18,u+b.x*.217,.054,.05,16)
	var saved:=f.at
	f.at=saved*Transform3D(b,u)
	f.paint(CREAM,.36,.08)
	f.rod(-Z*.288,Z*.233,.111,.139,26)
	f.paint(INK,.38,.43)
	f.rod(-Z*.414,-Z*.288,.049,.102,20)
	f.rod(-Z*.465,-Z*.414,.056,-1.,16)
	f.rod(-Z*.055,Z*.048,.143,-1.,24)
	f.rod(Z*.171,Z*.329,.153,.187,32)
	f.paint(BRASS,.3,.74)
	for d:float in [-.274,-.216,-.145,-.064,.056,.155]:
		f.rod(Z*d,Z*(d+.014),.135,-1.,22)
	f.rod(Z*.321,Z*.373,.194,.191,36)
	f.paint(SEAL,.2,.12)
	f.rod(Z*.373,Z*.386,.176,.166,36)
	f.paint(Color("306788"),.16,.46)
	f.ball(Z*.378,Vector3(.158,.158,.027),32,9)
	f.paint(Color("152937"),.14,.23)
	f.ball(Z*.392,Vector3(.091,.091,.015),24,8)
	f.paint(Color("468088"),.22,.48)
	f.ring(Z*.403,Z,.072,.0026,24,4)
	f.paint(MINT,.29,.14,.77)
	f.ring(Z*.399,Z,.118,.003,13,4,PI*1.14,PI*1.54)
	f.paint(SATIN,.39,.55)
	for i in 28:
		var axis:=Basis(Z,TAU*i/28.)
		f.box(axis.y*.161+Z*.203,Vector3(.014,.011,.071),axis*Basis(X,-.197))
	f.at=saved
	var base:=Vector3(.418,0,-.117)
	f.paint(INK,.44,.31)
	f.bevel(base+Y*.053,Vector3(.398,.106,.362))
	f.bevel(base+Y*.204,Vector3(.361,.226,.062),Basis(X,-.281))
	Print.display(f,11,base+Vector3(0,.213,.032),.325,.168,Basis(X,-.281))
	Print.face(f,50,base+Vector3(-.111,.053,.183),.071,.078)
	for i in 3:_port(base+Vector3(.012+i*.062,.051,.181),i)

func _nursery(bay:int):
	# The rear propagator has its own roots. Pots in front are movable and
	# leave an empty saucer, never a floating seedling or marker.
	var c:=Vector3(0,0,-.313)
	f.paint(GREEN,.41,.11)
	f.bevel(c+Y*.093,Vector3(1.344,.186,.269))
	f.paint(Color("402e23"),.87)
	f.box(c+Y*.181,Vector3(1.307,.019,.238))
	f.paint(BRASS,.38,.61)
	f.box(c+Y*.043+Z*.134,Vector3(1.309,.013,.012))
	if bay<0:
		for s:float in [-1.,1.]:
			var foot:=c+X*.641*s
			f.paint(NICKEL,.37,.63)
			f.rod(foot+Y*.184,foot+Y*.861,.019,-1.,10)
			f.rod(foot+Y*.851,foot+Y*.851+Z*.288,.019,-1.,10)
			f.paint(INK,.46,.33)
			f.rod(foot+Y*.184,foot+Y*.277,.033,-1.,9)
		f.paint(INK,.38,.56)
		f.bevel(c+Vector3(0,.858,.169),Vector3(1.363,.081,.336))
		for i in 5:
			f.paint(MINT if i%2 else PAPER,.37,.12,1.26)
			f.box(c+Vector3(0,.814,.041+.059*i),Vector3(1.288,.016,.031))
		Print.display(f,0,c+Vector3(.155,.858,.34),.149,.071)
		Print.face(f,37,c+Vector3(.241,.091,.136),.126,.151)
	for i in 7:
		var root:=c+Vector3((i-3)*.172,.189,.038*cos(i*4.1))
		var h:=.141+(.071 if bay>=0 else .298)*absf(cos(i*1.93))
		Plants.tuft(f,root,h,posmod(i+bay+1,4),8 if bay<0 else 5,bay<0)
		if bay<0 and i%2==0:
			var bud:=root+Y*h+X*.067
			f.paint(GREEN,.61)
			f.rod(root,bud,.007,.003,6,false)
			for j in 5:
				var b:=Basis(Y,j*TAU*.2)
				f.paint(Color("e7a565") if i%4==0 else Color("e5d9bc"),.62,.01)
				f.ball(bud+b.z*.018,Vector3(.012,.009,.024),6,4,b*Basis(X,-.44))
	for i in 3:
		var foot:=X*(i-1)*.54
		f.paint([CLAY,GREEN,INK][i],.43,.09)
		f.turned(foot,[Vector2(.109,.001),Vector2(.143,.008),Vector2(.154,.032),Vector2(.149,.04)],28)
		f.turned(foot,[Vector2(.098,.001),Vector2(.13,.008),Vector2(.143,.036),Vector2(.149,.04)],28,Basis.IDENTITY,true)
		f.paint(BRASS,.3,.61)
		f.ring(foot+Y*.039,Y,.15,.004,28,4)
		if bay<0:ticket(foot+Vector3(0,.035,.173),Cargo.POT,Basis(X,-.322))

func _library(tailor:bool,bay:int):
	# The volumes keep their original slots and pickup keys. The rear rail
	# carries fabric swatches in the tailor's shop and dust jackets elsewhere.
	f.paint(WOOD,.57,.04,0.,F.TIMBER)
	f.bevel(Vector3(0,.236,-.102),Vector3(1.298,.472,.081))
	f.paint(BRASS,.34,.61)
	f.rod(Vector3(-.649,.465,-.052),Vector3(.649,.465,-.052),.015,-1.,8)
	for i in 7:
		var q:=X*(i-3)*.192
		f.paint(BRASS,.33,.58)
		f.box(q+Vector3(0,.059,.009),Vector3(.008,.118,.148))
		if i<6 and bay<0:
			var tag_at:=Vector3(.096,.336,-.056) if tailor else Vector3(.096,.033,.089)
			ticket(q+tag_at,Cargo.BOOK if i%2 else Cargo.MAP,Basis.IDENTITY if tailor else Basis(X,-.235))
	f.paint(INK,.52,.09)
	f.box(Vector3(0,.009,.049),Vector3(1.229,.018,.013))
	if tailor:
		# Spools over wooden cores, paper band and a graduated tape.
		for i in 9:
			var q:=Vector3((i-4)*.138,.476,-.095)
			var h:=.141+.056*sin(i*4.21+bay)
			f.paint(BRASS,.39,.54)
			f.rod(q-Y*.011,q+Y*(h+.023),.014,-1.,7)
			f.paint(PAPER,.59,.04)
			for y:float in [0.,h]:
				f.rod(q+Y*y,q+Y*(y+.009),.056,-1.,10)
			var tone:Color=[GREEN,CLAY,INK,Color("976088"),BRASS][i%5]
			f.paint(tone,.76,.0)
			f.rod(q+Y*.009,q+Y*h,.047,-1.,14,false)
			if bay<0:
				f.paint(tone.lightened(.11),.68)
				for j in 8:
					var y:=h*(.13+j*.112)
					f.rod(q+Y*y,q+Y*(y+.002),.048,-1.,14,false)
		f.paint(Color("d69d51"),.66,.01)
		f.box(Vector3(0,.402,-.057),Vector3(1.253,.058,.015))
		f.paint(INK,.58,.0)
		for i in 61:
			var h:=.011+.009*int(i%2==0)+.015*int(i%10==0)
			f.panel(Vector3((i-30)*.02,.379+h*.5,-.048),Vector2(.003,h))
		if bay<0:
			for i in 3:
				var pt:=Vector3((i-1)*.419,.018,.246)
				for j in 3:
					var rot:=Basis(Y,.069*cos(j+i*4.))
					var shade:Color=[GREEN,CLAY,INK][(j+i)%3]
					var centre:=pt+Y*.036*j
					f.pivot=Vector2(.165,998.)
					preload("res://scripts/relay_furniture.gd").pad(f,centre,Vector3(.332,.036,.184),rot,shade,.018,0)
					f.pivot=Vector2.INF
					f.paint(shade.lightened(.32),.67)
					for side:float in [-1.,1.]:
						for stitch in 9:
							f.panel(centre+rot*Vector3(side*(.047+stitch*.012),.005,.095),Vector2(.006,.0014),rot)
				f.paint(PAPER,.62,.0)
				f.box(pt+Y*.037,Vector3(.069,.113,.196),Basis(Y,.042))
				Print.face(f,54,pt+Y*.094,.064,.089,Basis(X,-PI*.5))
	elif bay<0:
		for i in 4:
			var at:=Vector3((i-1.5)*.291,.389,-.06)
			f.paint(INK,.44,.26)
			f.bevel(at,Vector3(.249,.109,.026),Basis.IDENTITY,.006)
			Print.face(f,29+i,at+Z*.014,.228,.093)

func _service_bay(type_id:int,bay:int):
	# The island bays carry test electronics, sealed parts or consumables
	# instead of four identical full-size machines in the same room.
	var mark:int=[0,58,56,37,46,48,41,54,50,62][type_id]
	var screen:int=[0,4,5,0,3,6,8,1,11,4][type_id]
	var coat:Color=[WOOD,CREAM,INK,GREEN,CREAM,CLAY,WOOD,BRASS,INK,SATIN][type_id]
	f.paint(INK,.44,.39)
	f.bevel(Y*.042,Vector3(1.291,.084,.569))
	if bay==1:
		f.paint(SATIN,.37,.64)
		f.rod(Y*.084,Y*.418,.061,.043,12)
		f.paint(coat,.39,.14)
		var b:=Basis(X,-.25)
		f.bevel(Y*.482,Vector3(.881,.473,.119),b,.026)
		Print.display(f,screen,Y*.482+b.z*.061,.826,.419,b)
		f.paint(SATIN,.38,.55)
		for s:float in [-1.,1.]:
			var base:=Vector3(.519*s,.084,0)
			f.rod(base,base+Y*.14,.084,.062,12)
			f.rod(base+Y*.14,base+Y*.176,.068,-1.,12)
		return
	for i in 3:
		var p:=X*(i-1)*.419+Y*.084
		var h:=.246+.093*absf(cos(i*1.8+type_id))
		f.paint(coat,.43,.17)
		if bay==0:
			f.bevel(p+Y*h*.5,Vector3(.372,h,.371))
			f.paint(SATIN,.37,.57)
			f.bevel(p+Y*h,Vector3(.379,.031,.378),Basis.IDENTITY,.006)
			for s:float in [-1.,1.]:
				f.box(p+Vector3(.143*s,h-.049,.191),Vector3(.041,.117,.016))
			Print.face(f,mark,p+Vector3(0,h*.5,.187),.157,.178)
		else:
			f.turned(p,[Vector2(.112,0),Vector2(.145,.03),Vector2(.145,h),Vector2(.106,h+.042)],16)
			f.paint(BRASS,.36,.58)
			f.rod(p+Y*(h+.041),p+Y*(h+.071),.109,.103,16)
			Print.wrap(f,mark,p+Y*.048,.149,.17,1.38,-1.,8)

func show(p:Vector3,type_id:int,accent:Color,bay:int,home:bool):
	var saved:=f.at
	f.at=saved*Transform3D(Basis.IDENTITY,p)
	if bay>=0 and type_id in [1,2,4,5,8]:
		_service_bay(type_id,bay)
	else:
		match type_id:
			0:
				for i in 3:
					var q:=X*(i-1)*.52
					f.paint(WOOD,.55,.03,0.,F.TIMBER)
					f.box(q+Z*.096,Vector3(.46,.003,.434))
					f.paint(BRASS,.41,.51)
					f.box(q+Z*.31+Y*.005,Vector3(.46,.01,.009))
					if bay<0 and not home:ticket(q+Vector3(0,.031,.237),Cargo.MEAL,Basis(X,-.286))
			1:_wash()
			2:_gyro()
			3:_nursery(bay)
			4:_clinic()
			5,9:_arcade(accent)
			6,7:_library(type_id==7,bay)
			8:_optics()
	if bay<0 and not home:
		for x:float in [-.38,.28]:
			var mid:=Vector3(x,0,.514)
			f.paint(INK,.64,.06)
			f.box(mid,Vector3(.226,.002,.166))
			f.paint(BRASS,.32,.61)
			for s:float in [-1.,1.]:
				f.box(mid+X*s*.11+Y*.004,Vector3(.004,.008,.161))
	f.at=saved
