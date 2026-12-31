extends RefCounted
## Crown galleries share the lift and floor plate. Their window bay is
## operated by a local tenant. Geometry and collider lists are built once
## per district, independent of how many towers the visitor has opened.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("17202c")
const GUN:=Color("415161")
const STEEL:=Color("a6b0bb")
const BRONZE:=Color("b48044")
const WARM:=Color("ffdfad")
const ENAMEL:=Color("e7daca")
const OAK:=Color("875132")
var rim:Color
var wash:Color

func build(room,f:F,district:int):
	rim=room._edge
	wash=room._ink
	match district:
		0:
			_bench(room,f)
			_coffee(room,f)
		1:_depot(room,f)
		2:_telescope(room,f)
		3:
			_bench(room,f)
			_decks(f)
		4:_nursery(room,f)
		5:
			_bench(room,f)
			_escapement(f)

func _bench(room,f:F):
	for side:float in [-1.,1.]:
		var p:=X*(.921*side)
		f.paint(INK,.38,.56)
		f.bevel(p+Y*.055,Vector3(.467,.11,.816))
		f.paint(GUN,.42,.34,0.,29)
		f.bevel(p+Y*.489,Vector3(.42,.79,.694),Basis.IDENTITY,.038)
		for i in 3:
			var drawer:=p+Vector3(0,.25+i*.245,.347)
			f.paint(rim,.31,.52)
			f.bevel(drawer,Vector3(.378,.204,.017),Basis.IDENTITY,.005)
			f.paint(INK,.48,.3)
			f.bevel(drawer+Z*.016,Vector3(.202,.034,.021),Basis.IDENTITY,.007)
	f.paint(INK,.33,.36)
	f.bevel(Y*.857,Vector3(2.64,.096,.923),Basis.IDENTITY,.029)
	f.paint(OAK,.44,.06,0.,23)
	f.bevel(Y*.932,Vector3(2.731,.094,.991),Basis.IDENTITY,.034)
	f.paint(rim,.27,.73)
	f.box(Y*.884+Z*.463,Vector3(2.52,.017,.012))
	room._solid(f,Y*.49,Vector3(2.7,.98,.946))

func _coffee(room,f:F):
	var machine:=Vector3(.506,.98,-.054)
	f.paint(INK,.46,.34)
	f.bevel(machine+Y*.05,Vector3(1.21,.1,.667))
	f.paint(Color("9d3426"),.26,.39,0.,29)
	f.bevel(machine+Y*.329-Z*.198,Vector3(1.16,.48,.267),Basis.IDENTITY,.041)
	f.bevel(machine+Y*.553,Vector3(1.197,.213,.552),Basis.IDENTITY,.043)
	for i in 17:
		f.paint(STEEL,.19,.75)
		f.box(machine+Vector3((i-8)*.061,.102,.124),Vector3(.029,.008,.32))
	for side:float in [-1.,1.]:
		var head:=machine+X*side*.254+Z*.148
		f.paint(STEEL,.24,.73)
		f.rod(head+Y*.4,head+Y*.46,.08,.112,14)
		f.rod(head+Y*.344,head+Y*.412,.037,.051,10)
		f.paint(INK,.38,.18)
		f.rod(head+Y*.414,head+Y*.391+Z*.257,.024,.032,8)
		f.paint(ENAMEL,.31,.12)
		f.rod(head+Y*.109,head+Y*.232,.048,.078,18)
		f.ring(head+Y*.186+X*side*.078,Z,.044,.008,12,6)
		f.paint(Color("30170d"),.21)
		f.rod(head+Y*.232,head+Y*.234,.069,-1.,14)
		for j in 4:
			var button:=head+Vector3((j-1.5)*.062,.57,.131)
			f.paint(wash if j==1 else STEEL,.26,.45,.61 if j==1 else 0.)
			f.rod(button,button+Z*.015,.019,-1.,8)
		var post:=Vector3(side*1.205,.98,-.361)
		f.paint(rim,.29,.63)
		f.rod(post,post+Y*1.27,.029,-1.,10)
	f.paint(OAK,.39,.14,0.,23)
	f.bevel(Vector3(0,2.24,-.078),Vector3(2.667,.092,.699))
	f.paint(WARM,.35,.15,1.61)
	f.box(Vector3(0,2.187,.089),Vector3(2.479,.018,.069))
	for i in 3:
		var p:=Vector3(-.968+.278*i,.98,-.185)
		f.paint([BRONZE,GUN,ENAMEL][i],.38,.36)
		f.rod(p,p+Y*(.45-i*.062),.114,-1.,18)
		f.paint(INK,.32,.28)
		f.rod(p+Y*(.45-i*.062),p+Y*(.478-i*.062),.121,-1.,18)
		room._cup(f,p+Z*.424)
	# Upholstered counter stools and foot rests.
	for side:float in [-1.,1.]:
		var base:=Vector3(side*.73,0,1.065)
		f.paint(INK,.39,.47)
		f.rod(base,base+Y*.067,.299,.232,20)
		f.paint(rim,.27,.74)
		f.rod(base+Y*.058,base+Y*.598,.088,.049,12)
		f.ring(base+Y*.241,Y,.216,.021,16,6)
		f.rod(base+Y*.241-X*.219,base+Y*.241+X*.219,.014)
		f.paint(Color("80312a"),.67,.05,0.,24)
		f.rod(base+Y*.58,base+Y*.714,.264,.285,24)
		room._solid(f,base+Y*.357,Vector3(.54,.714,.54))

func _case(f:F,p:Vector3,paint:Color):
	f.paint(paint,.48,.31,0.,29)
	f.bevel(p+Y*.201,Vector3(.776,.402,.647),Basis.IDENTITY,.044)
	f.paint(INK,.41,.32)
	f.bevel(p+Y*.314,Vector3(.782,.021,.654),Basis.IDENTITY,.008)
	for s:float in [-1.,1.]:
		f.paint(STEEL,.27,.68)
		f.box(p+Vector3(s*.267,.311,.332),Vector3(.072,.109,.022))
		f.paint(GUN,.42,.41)
		f.bevel(p+X*s*.393+Y*.211,Vector3(.026,.141,.254),Basis.IDENTITY,.009)
		f.paint(INK,.51,.15)
		f.box(p+X*s*.409+Y*.211,Vector3(.016,.075,.184))
	f.paint(ENAMEL,.64)
	f.box(p+Vector3(.121,.206,.326),Vector3(.2,.085,.008))
	f.paint(INK,.58)
	for code in 10:
		f.box(p+Vector3(.044+.017*code,.208,.331),Vector3(.004+.004*(code%3),.046,.002))

func _depot(room,f:F):
	for s:float in [-1.,1.]:
		var foot:=X*s*.967
		f.paint(INK,.39,.63)
		f.bevel(foot+Y*.073,Vector3(.38,.146,1.265))
		f.paint(Color("c76527"),.44,.51,0.,29)
		f.bevel(foot+Y*.856-Z*.477,Vector3(.233,1.562,.242))
		f.paint(STEEL,.32,.64)
		f.box(foot+Y*.91-Z*.342,Vector3(.16,1.417,.045))
	for level in 2:
		var rack:=Y*(.272+level*.809)
		f.paint(GUN,.43,.41)
		f.bevel(rack-Y*.067,Vector3(2.692,.134,1.041))
		f.paint(WARM,.27,.13,.79)
		f.box(rack-Y*.053+Z*.522,Vector3(2.516,.034,.012))
		for j in 3-level:
			_case(f,rack+Vector3((j-1)*.886,0,.083),[GUN,BRONZE,Color("a64b1b")][j+level])
	for i in 5:
		var p:=Vector3(.822+i*.019,1.081+i*.033,.012)
		f.paint(ENAMEL,.62)
		f.bevel(p+Y*.016,Vector3(.471,.032,.359),Basis(Y,i*.081),.005)
	room._solid(f,Y*.738,Vector3(2.68,1.478,1.056))

func _telescope(room,f:F):
	var head:=Y*1.278
	for j in 3:
		var radial:=Basis(Y,j*TAU/3.).z
		var foot:=radial*.782
		f.paint(GUN,.31,.67)
		f.rod(foot,foot+Y*.062,.105,.08,14)
		f.rod(foot+Y*.061,head,.043,.069,12)
		f.paint(rim,.26,.71)
		f.rod(foot.lerp(head,.278),foot.lerp(head,.352),.072,.078,12)
		f.rod(Y*.513,foot.lerp(head,.391),.019,-1.,8)
	f.paint(INK,.28,.57)
	f.rod(Y*1.217,Y*1.448,.249,.196,20)
	f.paint(STEEL,.29,.61)
	f.ring(Y*1.383,Y,.234,.024,20,6)
	var pivot:=Y*1.724
	f.rod(Y*1.424,pivot,.129,-1.,12)
	var axis:=Vector3(.842,.351,-.43).normalized()
	f.paint(ENAMEL,.27,.41)
	f.rod(pivot-axis*.814,pivot+axis*.98,.158,.277,24)
	f.paint(GUN,.23,.64)
	f.rod(pivot+axis*.918,pivot+axis*1.182,.302,.321,24,false)
	f.rod(pivot-axis*.917,pivot-axis*.794,.117,.202,18)
	for s:float in [-.062,.062]:
		var p:=pivot-axis*.918+axis.cross(Y).normalized()*s
		f.rod(p,p-axis*.104,.057,-1.,16)
	for j in 4:
		var a:=j*.419-.55
		f.paint(rim,.26,.69)
		f.ring(pivot+axis*a,axis,.218+a*.067,.023,24,6)
	f.paint(Color("19648f"),.14,.31,.28,F.GLASS)
	f.rod(pivot+axis*.977,pivot+axis*.986,.286,-1.,24)
	room._solid(f,Y*.86,Vector3(1.29,1.72,1.38))

func _decks(f:F):
	for s:float in [-1.,1.]:
		var p:=Vector3(s*.757,.98,.11)
		f.paint(GUN,.32,.47)
		f.bevel(p+Y*.049,Vector3(.786,.098,.641))
		f.paint(INK,.24,.46)
		f.rod(p+Y*.096,p+Y*.139,.292,.286,32)
		for j in 5:
			f.paint(STEEL,.31,.48)
			f.ring(p+Y*.14,Y,.134+.029*j,.0026,32,4)
		f.paint(wash,.38,.11,.69)
		f.rod(p+Y*.138,p+Y*.142,.092,-1.,20)
		f.paint(rim,.21,.78)
		f.rod(p+X*s*.314-Z*.185+Y*.132,p+X*s*.184+Z*.166+Y*.156,.011,-1.,7)
		var box:=Vector3(s*1.097,1.816,-.306)
		f.rod(Vector3(s*1.097,.98,-.31),box,.046,-1.,12)
		f.paint(INK,.43,.16,0.,29)
		f.bevel(box,Vector3(.445,.722,.313),Basis.IDENTITY,.031)
		for j in 2:
			var cone:=box+Y*(.197-.323*j)+Z*.154
			f.paint(GUN,.35,.28)
			f.rod(cone,cone+Z*.017,.099+j*.066,-1.,20)
			f.paint(rim,.24,.56)
			f.ring(cone+Z*.018,Z,.1+j*.067,.012,20,6)
			f.paint(INK,.46,.13)
			f.ball(cone+Z*.031,Vector3(.081,.081,.051),12,6)
	f.paint(INK,.42,.23)
	f.bevel(Vector3(0,1.039,.026),Vector3(.586,.118,.704))
	for i in 8:
		var p:=Vector3((i-3.5)*.067,1.1,.167)
		f.paint(GUN,.41,.33)
		f.box(p,Vector3(.027,.009,.285))
		f.paint(STEEL,.34,.61)
		f.box(p+Y*.007+Z*(sin(i*2.21)*.109),Vector3(.046,.012,.027))
		f.paint(wash,.24,.1,1.34)
		f.box(p-Z*.333,Vector3(.027,.012,.104+.113*(i%2)))

func _nursery(room,f:F):
	for s:float in [-1.,1.]:
		var p:=X*s*1.272
		f.paint(GUN,.42,.52)
		f.bevel(p+Y*.082,Vector3(.198,.164,1.012))
		f.rod(p+Y*.145,p+Y*2.688,.055,-1.,12)
		for j in 4:
			var h:=p+Y*(.281+.786*j)
			f.paint(rim,.24,.64)
			f.rod(h-Y*.058,h+Y*.059,.086,-1.,12)
	for j in 4:
		var deck:=Y*(.281+.786*j)
		f.paint(GUN,.42,.39)
		f.bevel(deck,Vector3(2.476,.086,.719))
		if j:
			f.paint(WARM,.27,.12,1.3)
			f.box(deck-Y*.054,Vector3(2.411,.022,.119))
		if j<3:
			for i in 5:
				if i==j*2:continue
				room._planter(f,deck+Y*.043+X*((i-2)*.452),.237+.042*sin(i*3.72+j))
	room._solid(f,Y*1.35,Vector3(2.633,2.7,.761))

func _escapement(f:F):
	# A clock repairer's movement, held between brass bearing plates.
	for s:float in [-1.,1.]:
		f.paint(BRONZE,.26,.68)
		f.rod(Vector3(s*.55,.98,0),Vector3(s*.55,2.113,0),.045,-1.,10)
	f.rod(Vector3(-.59,2.087,0),Vector3(.59,2.087,0),.04,-1.,10)
	for i in 3:
		var p:Vector3=[Vector3(-.183,1.441,0),Vector3(.295,1.669,0),Vector3(-.177,1.879,.095)][i]
		var r:float=[.292,.211,.127][i]
		f.paint(GUN,.26,.66)
		f.rod(Vector3(-.54,p.y,-.061),Vector3(.54,p.y,-.061),.026,-1.,8)
		f.rod(Vector3(p.x,p.y,-.061),p+Z*.087,.042,-1.,10)
		f.paint(BRONZE,.24,.71)
		f.ring(p,Z,r,.026,32,6)
		for j in 24:
			var b:=Basis(Z,j*TAU/24.)
			f.box(p+b.x*(r+.029),Vector3(.03,.027,.042),b)
			if j%4==0:f.rod(p,p+b.x*r,.014,-1.,6)
	for i in 3:
		var p:=Vector3(-1.04,1.006+i*.057,-.105)
		f.paint([GUN,OAK,ENAMEL][i],.55)
		f.bevel(p,Vector3(.413,.054,.52),Basis(Y,.055*i),.007)
	f.paint(BRONZE,.27,.67)
	f.rod(Vector3(.941,.98,.071),Vector3(.941,1.557,.071),.026)
	f.rod(Vector3(.941,1.557,.071),Vector3(.941,1.68,.071),.245,.059,24,false)
	f.paint(WARM,.32,.01,1.36)
	f.rod(Vector3(.941,1.55,.071),Vector3(.941,1.561,.071),.229,-1.,18)

# Fixed displays over the left lobby plinth. The opposite plinth keeps
# the kinetic art work and its rotating mounts.
func display(room,f:F,p:Vector3,district:int):
	rim=room._edge
	wash=room._ink
	f.at=Transform3D(Basis(Y,.43),p)
	match district:
		1: # Kiln. Cradle for the certified sample cases.
			for s:float in [-1.,1.]:
				var foot:=X*.526*s
				f.paint(GUN,.41,.61)
				f.bevel(foot+Y*.077,Vector3(.348,.154,1.171))
				f.rod(foot+Y*.126-Z*.388,foot+Y*1.91-Z*.388,.073,-1.,10)
				for j in 2:
					f.paint(rim,.36,.56)
					f.bevel(foot+Y*(.186+.867*j),Vector3(.906,.102,.748))
					_case(f,foot+Y*(.237+.867*j),[Color("b96227"),GUN][j])
			f.paint(wash,.37,.28,.69)
			f.bevel(Vector3(0,1.786,-.388),Vector3(1.576,.189,.186))
			room._solid(f,Y*.937,Vector3(1.963,1.874,.844))
		2: # Zenith. Optical alignment rig with a large front objective.
			_telescope(room,f)
		3: # Afterglow. Club monitor cabinet and crossed midranges.
			f.paint(INK,.44,.24,0.,29)
			f.bevel(Y*.611,Vector3(1.339,1.222,1.062),Basis.IDENTITY,.064)
			for s:float in [-1.,1.]:
				var mid:=Vector3(s*.334,1.61,.041)
				f.bevel(mid,Vector3(.666,.776,.752),Basis.IDENTITY,.033)
			for j in 3:
				var pos:=Vector3(0,.616,.53) if j==0 else Vector3(.334*(2*j-3),1.621,.421)
				var r:=.491 if j==0 else .266
				f.paint(GUN,.36,.21)
				f.rod(pos,pos+Z*.032,r,-1.,24)
				f.paint(wash,.29,.41,.77)
				f.ring(pos+Z*.031,Z,r,.022,24,6)
				f.paint(INK,.36,.24)
				f.ball(pos+Z*.038,Vector3(r,r,r*.59)*.41,16,8)
			room._solid(f,Y,Vector3(1.34,2.,1.063))
		5: # Brass. Regulator clock above the pendulum and counterweight.
			f.paint(BRONZE,.31,.72)
			f.rod(Vector3(0,0,-.174),Vector3(0,1.611,-.174),.336,.121,20)
			var hub:=Y*1.661
			f.paint(INK,.42,.36)
			f.rod(hub-Z*.191,hub,.913,-1.,32)
			f.paint(rim,.27,.69)
			f.ring(hub,Z,.895,.059,36,7)
			for i in 12:
				var turn:=Basis(Z,i*TAU/12.)
				f.box(hub+turn.y*.723+Z*.016,Vector3(.061,.159,.03),turn)
			f.paint(WARM,.34,.31,.92)
			f.rod(hub+Z*.058,hub+Vector3(.553,.322,.058),.034,.019,10)
			f.rod(hub+Z*.058,hub+Vector3(-.28,.31,.058),.05,.023,10)
			f.paint(BRONZE,.26,.68)
			f.rod(hub,hub+Z*.113,.09,-1.,12)
			f.rod(Y*.349+Z*.113,Y*.765+Z*.113,.021,-1.,10)
			f.rod(Y*.765,Y*.765+Z*.138,.049,-1.,10)
			f.rod(Y*.349+Z*.023,Y*.349+Z*.178,.189,-1.,18)
			room._solid(f,Y*1.29,Vector3(1.82,2.582,.481))
	f.at=Transform3D.IDENTITY

func pendant(room,f:F,hub:Vector3,district:int):
	var span:float=[2.13,2.39,2.75,2.65,2.31][district]
	var top:=hub+Y*2.491
	f.paint(INK,.39,.5)
	f.rod(top-Y*.132,top+Y*.159,span+.155,-1.,40)
	f.paint(room._edge,.31,.64)
	f.ring(top-Y*.139,Y,span+.105,.051,32,6)
	if district==1:
		# Kiln Harbour. Three hoist cages carry broad inspection shades.
		for i in 3:
			var p:=hub+Basis(Y,TAU*i/3.+.38).z*1.396-Y*(i*.416)
			for j in 8:
				var r:=Basis(Y,TAU*j/8.).z
				f.paint(GUN,.35,.62)
				f.rod(p+r*.799,p+Y*.695+r*.343,.035,-1.,8)
				if j%4==0:f.rod(p+Y*.695+r*.343,Vector3(p.x,top.y,p.z)+r*.343,.027,-1.,8)
			f.paint(BRONZE,.29,.64)
			f.rod(p,p+Y*.695,.765,.317,20,false)
			f.ring(p,Y,.793,.061,20,6)
			f.paint(WARM,.22,.22,1.71)
			f.rod(p-Y*.063,p,.732,-1.,20)
	elif district==3:
		# Afterglow. Two suspended waves, each fixed to its own rails.
		for j in 35:
			var x:=(j-17)*.14
			for s:float in [-1.,1.]:
				var a:=top+X*x+Z*(s*.791)
				var b:=a-Y*(2.64+.681*sin(j*.312+s))
				f.paint(STEEL,.22,.69)
				f.rod(a,b+Y*.247,.014,-1.,6)
				f.rod(b+Y*.235,b+Y*.296,.058,-1.,8)
				f.paint(room._ink if s<0. else room._accent,.29,.17,1.73,F.PULSE)
				f.rod(b-Y*.357,b+Y*.24,.047,-1.,10)
	else:
		for i in (13 if district==4 else 31):
			var radial:=Basis(Y,i*2.39996).z
			var a:=top+radial*(span*sqrt((i+.31)/(13. if district==4 else 31.)))
			var b:=a-Y*(1.65+1.362*(.5+.5*sin(i*.814)))
			f.paint(room._edge,.31,.71)
			f.rod(a,b,.017,-1.,6)
			f.rod(b,b+Y*.144,.072,-1.,10)
			if district==4:
				room._planter(f,b,.453)
				f.paint(WARM,.26,.14,1.38)
				f.ring(b,Y,.143,.023,12,6)
			elif district==0:
				f.paint(room._ink if i%3 else WARM,.36,.19,1.12)
				f.ball(b-Y*.212,Vector3(.188,.271,.188),8,5)
				f.paint(BRONZE,.28,.68)
				f.ring(b-Y*.212,Y,.192,.017,12,6)
			else:
				f.paint(ENAMEL if i%3 else room._ink,.26,.29,1.17)
				f.rod(b-Y*.703,b,.012,.18,5)
				f.rod(b,b+Y*.219,.18,.012,5)
