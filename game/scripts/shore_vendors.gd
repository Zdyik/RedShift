extends RefCounted
## Story-linked stalls live on ShoreLeave, independently of the district.
## Keep the original counter collisions and NPC anchors in the ring frame.
const S=preload("res://scripts/street_goods.gd")
const Task=preload("res://scripts/task_lighting.gd")
const F=S.F
const Coals=preload("res://scripts/relay_coals.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const RED:=Color("983823")
const GREEN:=Color("1d5343")
const WOOD:=Color("a26034")
const IRON:=Color("293337")
const GOLD:=Color("d59f50")
const SILVER:=Color("939e9b")
const WARM:=Color("ffda95")

static func _sign(parent:Node3D,f:F,caption:String,w:float,pt:Vector3,reverse:bool,c:Color):
	f.paint(GOLD,.33,.63)
	f.bevel(pt,Vector3(w,.348,.082))
	f.paint(c.darkened(.34),.53,.13)
	f.bevel(pt+Z*.035,Vector3(w-.026,.32,.045))
	for s:float in [-1.,1.]:
		f.paint(GOLD,.27,.57)
		f.rod(pt+X*(w*.5-.082)*s+Z*.058,pt+X*(w*.5-.082)*s+Z*.064,.022,-1.,10)
	var pose:=Basis(Y,PI) if reverse else Basis.IDENTITY
	var label:=Kit.label(parent,caption,pose*(pt+Z*.059),72,Color("ffe2ad"),1.,Vector3(0,180 if reverse else 0,0),Kit.Type.ROMAN,"brass")
	label.pixel_size=minf(.003,(w-.34)/(label.font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,72).x+1))
	label.visibility_range_end=74.

# Pell keeps seed drawers in the middle, stock bags under the worktop
# and a ventilated rack for clay pots. Preserve the original solid envelope.
static func _nursery(f:F):
	S.board(f,Y*1.055,Vector3(4.64,.09,1.62),Color("b68454"))
	f.paint(GREEN,.41,.2)
	f.bevel(Y*.166,Vector3(4.54,.162,1.525))
	f.box(Vector3(0,.608,-.736),Vector3(4.518,.798,.058))
	f.bevel(Y*.977,Vector3(4.569,.09,1.562))
	f.box(Vector3(0,.584,.0),Vector3(2.182,.71,1.317))
	for s:float in [-1.,1.]:
		for x:float in [1.113,2.226]:
			for z:float in [-.716,.716]:
				var foot:=Vector3(s*x,0,z)
				f.paint(IRON,.38,.58)
				f.rod(foot,foot+Y*.148,.056,.047,10)
				S.board(f,foot+Y*.563,Vector3(.104,.903,.104),WOOD)
				f.paint(GOLD,.35,.63)
				for h:float in [.184,.923]:f.bevel(foot+Y*h,Vector3(.112,.052,.112))
		for j in 6:
			S.board(f,Vector3(s*2.223,.301+j*.105,0),Vector3(.053,.082,1.37),Color("965a37"))
		for h:float in [.232,.582]:
			S.board(f,Vector3(s*1.674,h,0),Vector3(1.053,.041,1.48),WOOD)
			f.paint(GOLD,.32,.65)
			f.rod(Vector3(s*1.134,h+.085,.733),Vector3(s*2.212,h+.085,.733),.013,-1.,8)
		# Roll-topped sacks of soil, set back from the brass guard.
		for k in 3:
			var p:=Vector3(s*1.667+(k-1)*.309,.256,.414)
			f.paint(Color("c09d6b").darkened(.045*k),.73)
			f.pivot=S.MAT_FABRIC
			f.turned(p,[Vector2(.095,0),Vector2(.127,.027),Vector2(.139,.117),Vector2(.131,.192),Vector2(.091,.225),Vector2(.036,.251),Vector2(.061,.291)],14)
			f.pivot=Vector2.INF
			f.paint(GREEN,.68)
			f.rod(p+Y*.241,p+Y*.267,.057,.046,10)
			f.paint(S.INK,.67)
			f.rod(p+Y*.287,p+Y*.29,.048,-1.,10)
			S.Print.wrap(f,k+(4 if s>0. else 0),p+Y*.054,.142,.141,1.28,.142,8)
			_pots(f,p+Y*.347,.116,3-k%2)
	for j in 3:
		for k in 4:
			var p:=Vector3((k-1.5)*.511,.35+j*.232,.702)
			S.board(f,p,Vector3(.502,.222,.107),WOOD.darkened(.053*((j+k)%4)))
			f.paint(GREEN,.46,.25)
			f.bevel(p+Z*.056,Vector3(.459,.181,.022))
			f.paint(GOLD,.31,.72)
			f.bevel(p+Vector3(0,.032,.069),Vector3(.218,.091,.024))
			# Use the name and batch bands alone for the drawer card.
			var start:=f._pos.size()
			f.paint(Color.WHITE,.65)
			for u:float in [0.,1.]:
				for v:float in [0.,1.]:
					var card:=p+Vector3((u-.5)*.192,.032+(v-.5)*.067,.082)
					S.Print._point(f,card,Z,(4*j+k)%8,.026+u*.948,.018+.292*v)
			f._idx.append_array(PackedInt32Array([start,start+1,start+2,start+2,start+1,start+3]))
			f.paint(GOLD,.37,.67)
			f.rod(p+Vector3(-.103,-.054,.103),p+Vector3(.103,-.054,.103),.013,-1.,9)
			for s:float in [-1.,1.]:
				var bolt:=p+Vector3(s*.085,-.054,.067)
				f.rod(bolt,bolt+Z*.036,.019,.012,9)
				f.rod(p+Vector3(.19*s,.034,.066),p+Vector3(.19*s,.034,.073),.009,-1.,6)

static func _pots(f:F,p:Vector3,r:float,n:int):
	f.pivot=S.MAT_CLAY
	for i in n:
		var foot:=p+Y*r*i*.49
		f.paint(Color("ab5f38").darkened(.09*(i%2)),.54)
		f.turned(foot,[Vector2(.69*r,0),Vector2(.94*r,1.02*r),Vector2(1.07*r,1.08*r),Vector2(1.07*r,1.25*r),Vector2(.938*r,1.26*r)],18)
		if i==n-1:
			f.paint(Color("75412a"),.6)
			f.turned(foot,[Vector2(.63*r,.12*r),Vector2(.94*r,1.26*r)],18,Basis.IDENTITY,true)
			f.rod(foot+Y*r*.1,foot+Y*r*.14,r*.66,-1.,16)
	f.pivot=Vector2.INF

# Both sides of the stitched canopy follow the same folds. The valance
# hangs freely below a taut front tube and has a scalloped bound edge.
static func _canvas(x:float,t:float)->Vector3:
	var fold:=sin((x+2.48)*PI/.413333)
	var sag:=sin(t*PI)
	var y:=3.186-.283*t-sag*(.111+.033*fold*fold)-.045*(1.-x*x*.163)
	return Vector3(x,y,-2.11+3.21*t)

static func _valance(x:float,u:float,down:float)->Vector3:
	var p:=_canvas(x,1.)
	return p+Vector3(0,-down*(.117+.085*sin(PI*u)),.014+down*.04*cos(2.*PI*u))

static func _awning(f:F):
	for side:float in [-1.,1.]:
		var post:=Vector3(side*2.154,0,-1.62)
		f.paint(IRON,.39,.58)
		f.rod(post,post+Y*3.15,.048,-1.,14)
		f.rod(post+Y*2.14,post+Vector3(0,2.815,1.66),.026,-1.,9)
		f.rod(post+Y*3.051,post+Vector3(0,2.795,2.622),.042,-1.,12)
		for y:float in [.03,2.11,2.99]:
			f.paint(GOLD,.33,.61)
			f.rod(post+Y*y,post+Y*(y+.093),.065,-1.,10)
		f.paint(SILVER,.33,.61)
		f.rod(Vector3(side*1.566,2.71,.941),Vector3(side*1.566,2.928,.941),.014,-1.,8)
	var w:=4.96/12.
	f.pivot=S.MAT_FABRIC
	for j in 12:
		var left:=(j-6)*w
		var tone:=GREEN.lightened(.026*(j%3)) if j%3 else Color("ddceaa")
		for flap:bool in [false,true]:
			var rows:=4 if flap else 11
			for side:float in [-1.,1.]:
				var start:=f._pos.size()
				for k in rows+1:
					var t:=float(k)/rows
					for i in 9:
						var u:=i*.125
						var x:=left+w*u
						var p:=_valance(x,u,t) if flap else _canvas(x,t)
						var across:=_valance(x+.004,u+.01,t)-_valance(x-.004,u-.01,t) if flap else _canvas(x+.004,t)-_canvas(x-.004,t)
						var along:=-Y if flap else _canvas(x,t+.01)-_canvas(x,t-.01)
						var n:=along.cross(across).normalized()*side
						f.paint(tone.darkened(.091 if i in [0,8] else .0),.73)
						f._v(p,n,Vector2(x,t*(.175 if flap else 3.224)),S.MAT_FABRIC)
						if i==0 or k==0:continue
						var a:=start+k*9+i-10
						if side>0.:f._idx.append_array(PackedInt32Array([a,a+1,a+9,a+1,a+10,a+9]))
						else:f._idx.append_array(PackedInt32Array([a,a+9,a+1,a+1,a+9,a+10]))
		f.paint(Color("dda858"),.65)
		for i in 8:
			var u:=i*.125
			f.rod(_valance(left+w*u,u,.97),_valance(left+w*(u+.125),u+.125,.97),.009,-1.,5,false)
		f.paint(tone.darkened(.19),.66)
		for k in 11:
			f.rod(_canvas(left,k/11.),_canvas(left,(k+1.)/11.),.007,-1.,5,false)
	f.pivot=Vector2.INF
	f.paint(IRON,.38,.63)
	f.rod(Vector3(-2.428,2.824,1.002),Vector3(2.428,2.824,1.002),.029,-1.,12)
	f.rod(Vector3(-2.394,2.791,.62),Vector3(2.394,2.791,.62),.026,-1.,10)
	for j in 4:
		var q:=Vector3((j-1.5)*1.011,2.802,.62)
		f.paint(IRON,.3,.65)
		f.rod(q-Y*.135,q,.098,.038,12)
		f.paint(WARM,.28,.06,1.8)
		f.rod(q-Y*.144,q-Y*.134,.084,-1.,12)

static func _tray(j:int) -> Transform3D:
	return Transform3D(Basis(Y,.041*sin(j*3.1+.7)),Vector3((j-1)*1.027,1.10,.354+.034*sin(j*4.)))

static func seeds(parent:Node3D) -> MeshInstance3D:
	Kit.col_box(parent,Vector3(4.6,1.1,1.6),Y*.55)
	var f:=F.new()
	_nursery(f)
	_awning(f)
	for s:float in [-1.,1.]:
		f.paint(IRON,.35,.61)
		var post:=Vector3(2.1*s,1.1,.684)
		f.rod(post,post+Y*1.758,.04,-1.,12)
		for r:float in [0.,1.63]:
			f.paint(GOLD,.36,.54)
			f.rod(post+Y*r,post+Y*(r+.093),.058,-1.,12)
	_sign(parent,f,"PELL'S SEEDS    /    CUTTINGS   +   SOIL",3.68,Vector3(0,2.552,.946),true,GREEN)
	for j in 3:
		f.at=_tray(j)
		S.tray(f,Vector3.ZERO,.981,.654,.108,WOOD)
		S.board(f,Vector3(0,.111,-.124),Vector3(.91,.169,.274),GREEN)
		S.board(f,Vector3(0,.207,-.009),Vector3(.908,.043,.014),WOOD)
		for k in 3:
			S.board(f,Vector3((k-1.5)*.224+.112,.062,.153),Vector3(.009,.078,.284),WOOD)
		S.tag(f,Vector3(.089*sin(j*1.57),.069,.337),j*4%8,.078,.101)
	f.at=Transform3D.IDENTITY
	for s:float in [-1.,1.]:
		for k in 3:
			S.pot(f,Vector3(1.789*s+.064*cos(k*4.),1.1,.457-.391*k),.183+.058*k,k+1)
	for k in 5:
		S.pot(f,Vector3(2.634+(k%2)*.583+.08*sin(k*5.),0,1.21-k*.565),.401+.052*(k%3),k)
	for k in 5:
		var q:=Vector3(-1.31+.635*k,1.1,-.471)
		S.tray(f,q,.606,.52,.093,WOOD)
		for i in 6:
			S.Plant.tuft(f,q+Vector3((i%3-1)*.164,.042,(i/3-.5)*.219),.229+.058*sin(i*5.+k),k,9)
	var lights:=[[Vector3(-1.55,2.42,1.),3.7,WARM,1.43],[Vector3(1.48,2.46,1.27),4.,WARM,1.58]]
	var seeds:=f.place(parent,"Pell",S.material(lights),178.,true)
	seeds.rotation.y=PI
	Task.mount(seeds,seeds.material_override,Vector3(-1.43,2.232,.82),Vector3(-.36,1.088,.18),
		Color("ffdda8"),1.86,3.66,53.,.074,Color("c27c44"),1.68)

	return seeds

# The nursery and its detailed LODs are already built. Only the packet
# tilts depend on the random stream at the instant of disembarkation.
static func fill_trays(seeds:MeshInstance3D):
	var f:=F.new()
	for j in 3:
		f.at=_tray(j)
		# Keep the same twelve draws in the same order. All extra offset
		# and tilt variation comes from the existing sample and cell index.
		for k in 4:
			var n:=k+4*j
			var tilt:=randf()
			var x:=(k-1.5)*.224
			var roll:=.085*sin(n*2.57)+.069*(tilt-.5)
			var lean:=.098+.346*tilt
			var yaw:=.121*cos(n*3.3)+.16*(tilt-.5)
			var rear:=Basis(Y,-yaw)*Basis(X,-.243-.141*cos(4.*n))*Basis(Z,-roll)
			var near:=Basis(Y,yaw)*Basis(X,-lean)*Basis(Z,roll)
			S.packet(f,Vector3(x+.007*cos(n),.196+rear.y.y*.145,-.097+.039*sin(n*2.03)),n+4,rear)
			S.packet(f,Vector3(x,.026+near.y.y*.145,.167+.043*cos(3.*n)),n,near)
	f.place(seeds,"SeedPackets",seeds.material_override,178.,true)

# Charcoal is a three-zone commercial hot line with air intakes,
# three ash drawers and a suspended grease hood.
static func _range(f:F):
	f.paint(IRON,.34,.56)
	f.bevel(Y*.584,Vector3(3.905,.866,1.509),Basis.IDENTITY,.04)
	f.paint(SILVER,.32,.69)
	f.bevel(Y*1.057,Vector3(4.024,.111,1.61),Basis.IDENTITY,.022)
	f.bevel(Y*.176,Vector3(3.971,.093,1.583))
	f.bevel(Vector3(0,1.211,-.721),Vector3(3.913,.228,.062))
	f.paint(RED,.37,.25)
	f.bevel(Vector3(0,.883,.756),Vector3(3.951,.222,.094))
	f.bevel(Vector3(0,.313,.762),Vector3(3.918,.16,.066))
	for side:float in [-1.,1.]:
		var post:=Vector3(side*1.836,0,-.696)
		f.paint(IRON,.36,.57)
		f.rod(post,post+Y*2.894,.063,-1.,12)
		f.rod(post+Z*1.388,post+Z*1.388+Y*.188,.081,.066,12)
		f.rod(post+Y*1.992,post+Vector3(0,2.596,1.282),.027,-1.,9)
		f.paint(SILVER,.36,.67)
		for z:float in [-.718,.718]:
			f.bevel(Vector3(1.933*side,.599,z),Vector3(.105,.849,.112))
		f.bevel(Vector3(side*1.951,.583,0),Vector3(.047,.709,1.373))
		f.paint(IRON,.43,.52)
		for j in 8:
			f.box(Vector3(side*1.978,.448+j*.049,0),Vector3(.012,.021,.917))
		f.paint(GOLD,.29,.71)
		f.rod(post+Y*1.287,post+Y*1.351,.075,-1.,12)
		# Riveted side plenum and an insulated return from the extractor.
		var flue:=Vector3(side*1.51,2.962,-.414)
		f.paint(SILVER,.38,.66)
		f.rod(flue,flue+Y*.398,.146,.165,16)
		for j in 3:f.ring(flue+Y*(.062+j*.139),Y,.16,.012,18,5)
		f.paint(IRON,.46,.53)
		f.rod(flue+Y*.396,flue+Y*.414,.19,-1.,16)
		f.paint(RED,.36,.2)
		f.rod(flue+Y*.447,flue+Y*.505,.209,.089,16)
	f.paint(IRON,.37,.46)
	f.bevel(Vector3(0,2.816,0),Vector3(4.277,.318,1.815),Basis.IDENTITY,.055)
	f.paint(RED,.34,.29)
	f.bevel(Vector3(0,2.806,.066),Vector3(4.318,.251,1.781),Basis.IDENTITY,.048)
	f.paint(SILVER,.32,.67)
	f.bevel(Vector3(0,2.622,0),Vector3(4.335,.111,1.875))
	f.bevel(Vector3(0,2.991,0),Vector3(4.172,.089,1.758))
	for j in 3:
		var filter:=Vector3((j-1)*1.285,2.558,-.066)
		f.paint(IRON,.53,.48)
		f.box(filter,Vector3(1.232,.044,1.207))
		f.paint(SILVER,.43,.59)
		for k in 12:f.box(filter+Vector3(0,-.026,(k-5.5)*.098),Vector3(1.193,.021,.08),Basis(X,.38))
		f.paint(WARM,.4,.09,1.66)
		f.bevel(filter+Vector3(0,-.009,.789),Vector3(1.086,.042,.092))
		var panel:=Vector3((j-1)*1.247,.578,.773)
		f.paint(SILVER,.3,.65)
		f.bevel(panel,Vector3(1.215,.347,.067))
		f.paint(IRON,.36,.53)
		for k in 17:
			f.box(panel+Vector3((k-8)*.064,-.045,.035),Vector3(.036,.112,.009),Basis(Z,-.235))
		f.rod(panel+Vector3(-.327,.093,.099),panel+Vector3(.327,.093,.099),.02,-1.,10)
		for side:float in [-1.,1.]:
			var lug:=panel+Vector3(side*.301,.093,.028)
			f.rod(lug,lug+Z*.076,.033,.019,10)
			var dial:=Vector3(panel.x+side*.263,.883,.804)
			f.paint(SILVER,.3,.7)
			f.rod(dial,dial+Z*.017,.089,-1.,18)
			f.paint(IRON,.43,.19)
			f.rod(dial+Z*.017,dial+Z*.071,.069,.063,18)
			for k in 9:
				var turn:=Basis(Z,(k-4)*.527)
				f.paint(WARM if k>0 else Color("ec4d1a"),.4,.14,.42)
				f.box(dial+turn.y*.079+Z*.018,Vector3(.005,.013,.004),turn)
			var needle:=Basis(Z,.912*cos(j*2.13+side))
			f.paint(S.IVORY,.35,.12)
			f.bevel(dial+Z*.076,Vector3(.024,.109,.024),needle,.004)
			f.paint(WARM,.25,.08,1.19)
			f.rod(dial+X*side*.156,dial+X*side*.156+Z*.011,.018,-1.,8)

static func _condiments(f:F,s:float):
	var tray:=Vector3(1.597*s,1.134,.0)
	f.paint(SILVER,.38,.71)
	f.bevel(tray,Vector3(.547,.044,1.242))
	f.paint(IRON,.38,.37)
	f.box(tray+Y*.024,Vector3(.513,.008,1.212))
	for j in 3:
		var id:=j+(3 if s<0 else 0)
		var pose:=Basis(Y,.346*sin(3.471*id-.2))
		var pos:=tray+Vector3(.071*cos(2.57*id),.029,.396-.267*j+.034*sin(3.*id))
		var h:=.039*cos(3.57*id)
		f.at=Transform3D(pose,pos)
		var color:Color=[Color("e6a13c"),Color("653126"),Color("e1bd7d"),RED,Color("9a6429"),Color("cfb771")][id]
		f.paint(color,.34,.02)
		f.turned(Vector3.ZERO,[Vector2(.068,0),Vector2(.082,.02),Vector2(.082,.222+h),Vector2(.077,.239+h),Vector2(.042,.269+h),Vector2(.041,.284+h)],24)
		f.paint(IRON,.41)
		f.rod(Y*(.272+h),Y*(.308+h),.053,-1.,20)
		f.rod(Y*(.308+h),Y*(.384+h),.024,.007,12)
		f.paint(S.IVORY,.54)
		f.ring(Y*(.276+h),Y,.053,.0028,20,4)
		S.Print.wrap(f,24+id,Y*(.036+h*.16),.083,.163+h*.66,2.35,-1.,16)
	f.at=Transform3D.IDENTITY
	var pot:=tray+Vector3(.033,.028,-.423)
	f.paint(SILVER,.34,.68)
	f.turned(pot,[Vector2(.086,0),Vector2(.095,.011),Vector2(.111,.146),Vector2(.114,.159),Vector2(.1,.167)],22)
	f.ring(pot+Y*.164,Y,.108,.006,24,5)
	f.paint(Color("562517"),.17,.01)
	f.rod(pot+Y*.115,pot+Y*.127,.104,-1.,20)
	for j in 2:
		var stick:=pot+Y*.111+X*(j-.5)*.031
		var end:=pot+Y*(.394+j*.088)+X*(j-.5)*.184+Z*.123
		f.paint(SILVER,.35,.74)
		f.rod(stick,end,.012,-1.,9)
		f.paint(RED,.48,.03)
		f.rod(stick.lerp(end,.56),end,.017,.021,9)

static func _tongs(f:F):
	f.at=Transform3D(Basis(Y,.107),Vector3(.542,1.143,.718))
	f.paint(IRON,.44,.52)
	f.rod(-Y*.029,Y*.023,.022,-1.,10)
	f.paint(GOLD,.34,.64)
	f.rod(Y*.023,Y*.027,.012,-1.,8)
	for s:float in [-1.,1.]:
		var arm:=Basis(Y,s*.135)
		f.paint(SILVER,.29,.72)
		f.bevel(arm.x*.199+Y*s*.006,Vector3(.481,.012,.021),arm,.002)
		f.paint(Color("522d21"),.5,.08)
		f.bevel(arm.x*.111+Y*s*.007,Vector3(.15,.021,.029),arm,.004)
		f.paint(SILVER,.37,.68)
		var grip:=arm.x*.463
		f.bevel(grip,Vector3(.115,.048,.013),arm,.002)
		for j in 6:
			f.rod(grip+arm.x*(j-2.5)*.018-Y*.024,grip+arm.x*(j-2.5)*.018+Y*.024,.01,-1.,6)
	f.at=Transform3D.IDENTITY

static func skewers(parent:Node3D):
	Kit.col_box(parent,Vector3(4.,1.1,1.6),Y*.55)
	var f:=F.new()
	_range(f)
	_sign(parent,f,"S K E W E R S    /    08  CR",3.02,Vector3(0,2.778,.982),false,RED)
	f.paint(IRON,.43,.61)
	f.bevel(Y*1.146,Vector3(2.573,.075,1.011))
	f.paint(Color("311e1a"),.84,.04)
	f.box(Y*1.184,Vector3(2.488,.009,.911))
	for side:float in [-1.,1.]:
		f.paint(IRON,.51,.49)
		f.bevel(Vector3(1.256*side,1.21,0),Vector3(.033,.069,.944),Basis.IDENTITY,.006)
	for k in 3:
		var x:float=(k-1)*.837
		Coals.bed(f,Vector3(x,1.185,0),Vector3(.78,.049,.85),Vector2i(11,10),721+k)
		f.paint(IRON,.48,.54)
		f.pivot=Coals.GRATE
		for j in 13:
			var v:=Vector3(x+(j-6)*.064,1.246,0)
			f.rod(v-Z*.469,v+Z*.469,.011,-1.,8)
		f.pivot=Vector2.INF
		for s:float in [-1.,1.]:
			f.paint(SILVER,.36,.68)
			f.bevel(Vector3(x,1.216,s*.478),Vector3(.834,.086,.037))
		var count:=3 if k==2 else 4
		for i in count:
			var key:=i*11+47*k
			var pt:=Vector3(x+(.788/count)*(i-.5*(count-1))+.011*sin(key),1.306,.069+.062*sin(i*5.38+k))
			var turn:=Basis(Y,sin(k*2+i)*.086)
			f.paint(Color("c69152"),.58,0.,0.,F.TIMBER)
			f.rod(pt-turn.z*.541,pt+turn.z*.529,.0065,-1.,8)
			f.rod(pt-turn.z*.558,pt-turn.z*.535,.001,.0065,7)
			f.bevel(pt+turn.z*.458,Vector3(.033,.012,.169),turn,.004)
			f.paint(RED,.52)
			for a in 2:f.box(pt+turn.z*(.492+a*.018),Vector3(.0335,.013,.009),turn)
			for j in (6 if (i+k)%3==0 else 7):
				var q:=pt+turn.z*(j*.105-.352+.011*sin(2.*j+key))
				var b:=turn*Basis(Z,.426*sin(j*1.7+i))*Basis(Y,.171*cos(2*j+k))
				S.grilled(f,q,b,key+j,1.+.041*sin(key+j))
	for s:float in [-1.,1.]:_condiments(f,s)
	_tongs(f)
	# Broad, low return to the underside of the skewers. Keep these in the
	# existing material so only the brief flare needs a dynamic light.
	var lamps:=[[Vector3(0,2.52,.89),4.,WARM,1.67]]
	for k in 3:
		lamps.append([Vector3((k-1)*.837,1.197,0),.87,Color("ff6321"),1.34])
	var cooker:=f.place(parent,"Charcoal",S.material(lamps),164.,true)
	# A short pocket of burning drippings in the open gap between skewers.
	preload("res://scripts/hearth_fire.gd").attach(cooker,Vector3(.439,1.226,.06),
		Vector3(.125,.244,.273),71.42,true,Vector3(2.61,.61,.91))
	Task.mount(cooker,cooker.material_override,Vector3(.872,2.134,.622),Vector3(0,1.237,0),
		Color("ffe2bc"),1.16,3.06,56.,.049,Color("de501e"),1.43)
	# Use the same soft, view-fading steam as other canyon kitchens.
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(.57,.96)
	sheet.center_offset=Y*.48
	var plumes:=[]
	var weights:=[]
	for j in 6:
		var scale_factor:=.83+.21*cos(3.94*j)
		var source:=Vector3((j-2.5)*.397+.066*cos(j*5.72),1.318,.173*sin(7.94*j))
		plumes.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),source))
		weights.append(Color(.173*j,.65+.23*sin(j*4.47),0,0))
	F.many(parent,"CookingVapour",sheet,Mats.sm("relay_steam",{"power":.071,"tint":Color("ecded0")}),plumes,weights,45.,false,1.)

# Open flower wagon. A sprung frame carries the two shelves. Leave the
# lower section open so the supplies and cross-bracing read from outside.
static func _wagon(f:F):
	for s:float in [-1.,1.]:
		var axle:=X*1.108*s+Y*.348
		f.paint(IRON,.35,.67)
		f.rod(axle-Z*.832,axle+Z*.832,.036,-1.,12)
		for d:float in [-1.,1.]:
			var hub:=axle+Z*.766*d
			f.paint(IRON,.68,.12)
			f.ring(hub,Z,.313,.036,36,7)
			f.paint(GOLD,.36,.61)
			f.ring(hub,Z,.281,.018,32,6)
			f.rod(hub-Z*.058,hub+Z*.058,.067,.058,16)
			f.paint(GREEN,.36,.19)
			f.rod(hub+Z*d*.057,hub+Z*d*.075,.043,.035,10)
			f.paint(GOLD,.35,.63)
			for k in 14:
				var turn:=Basis(Z,k*TAU/14.)
				f.rod(hub+turn.x*.047+Z*(.014 if k%2 else -.014),hub+turn.x*.285,.008,.005,6,false)
			var frame:=Vector3(1.35*s,.48,.593*d)
			f.paint(GREEN,.37,.27)
			f.bevel(frame+Y*.308,Vector3(.083,.675,.086))
			f.rod(frame+Y*.081,frame+Vector3(-s*.449,.66,0),.019,-1.,8)
			f.paint(IRON,.38,.57)
			f.bevel(axle+Vector3(0,.073,.543*d),Vector3(.181,.171,.099))
			for j in 3:
				var leaf:=axle+Vector3(0,.024*j,.544*d)
				for k in 2:
					var dir:=k*2.-1.
					f.bevel(leaf+X*dir*.116,Vector3(.243,.018,.11),Basis(Z,.31*dir),.003)
			f.paint(GOLD,.37,.58)
			f.bevel(frame+Y*.093,Vector3(.101,.114,.106))
		f.paint(GREEN,.35,.34)
		var post:=Vector3(s*1.394,1.189,-.569)
		f.rod(post,post+Y*1.247,.03,-1.,10)
		f.rod(post+Y*.714,post+Vector3(-s*.439,1.069,0),.017,-1.,8)
		f.paint(GOLD,.31,.64)
		f.ball(post+Y*1.238,Vector3.ONE*.051,12,6)
		f.rod(post,post+Y*.121,.045,-1.,10)
		f.paint(GREEN,.34,.23)
		for h:float in [.498,1.056]:f.bevel(Vector3(0,h,.612*s),Vector3(2.897,.098,.113))
		for i in 4:
			S.board(f,Vector3(1.387*s,.655+i*.121,0),Vector3(.047,.092,1.172),WOOD)
	# A leather push bar with brass end sockets.
	f.paint(GREEN,.41,.31)
	for d:float in [-1.,1.]:
		f.paint(GREEN,.41,.31)
		f.rod(Vector3(1.401,.976,.448*d),Vector3(1.654,1.051,.448*d),.024,-1.,10)
		f.paint(GOLD,.34,.59)
		f.rod(Vector3(1.656,1.052,.407*d),Vector3(1.656,1.052,.488*d),.046,-1.,12)
	f.paint(Color("703620"),.47,.04)
	f.pivot=S.MAT_HIDE
	f.rod(Vector3(1.656,1.052,-.422),Vector3(1.656,1.052,.422),.035,-1.,14)
	f.pivot=Vector2.INF
	S.board(f,Y*.523,Vector3(2.833,.071,1.217),WOOD)
	for j in 8:
		S.board(f,Vector3(0,1.148,(j-3.5)*.173),Vector3(3.009,.104,.17),Color("b67d4e").darkened(.03*(j%3)))
	S.board(f,Vector3(0,1.262,-.309),Vector3(2.731,.124,.473),WOOD)
	for j in 3:_pots(f,Vector3(-1.136+.338*j,.559,.31),.132,4-j%2)
	# Paper rolls with recessed cores, tape bands and separate cut ends.
	for j in 6:
		var r:=.069+.01*(j%3)
		var p:=Vector3(.055+j*.216,.555,.306+.113*sin(j*2.47))
		var h:=.351+.059*cos(2.04*j)
		var c:Color=[Color("c79861"),Color("d9ccad"),Color("829e83")][j%3]
		f.paint(c,.68)
		f.rod(p,p+Y*h,r,-1.,16)
		f.paint(GREEN,.46)
		f.rod(p+Y*.148,p+Y*.188,r+.002,-1.,16)
		f.paint(Color("4b372c"),.72)
		f.rod(p+Y*h,p+Y*(h+.002),r*.58,-1.,12)
		f.paint(S.IVORY,.67)
		f.ring(p+Y*h,Y,r*.67,.006,14,4)
	for d:float in [-1.,1.]:
		f.paint(GOLD,.3,.69)
		f.rod(Vector3(-1.354,.656,.621*d),Vector3(1.354,.656,.621*d),.015,-1.,10)

static func _bucket(f:F,foot:Vector3,n:int):
	var species:=n%8
	var height:=.222+.039*cos(n*3.7)
	var old:=f.at
	f.at=Transform3D(Basis(Y,.268*cos(n*3.11)+.136*sin(n*5.617)),foot)
	var body:Color=[Color("6d807c"),Color("c39b64"),Color("496660")][n%3]
	f.paint(body,.34,.45)
	f.turned(Vector3.ZERO,[Vector2(.088,0),Vector2(.101,.004),Vector2(.105,.019),Vector2(.105,.032),
		Vector2(.134,height-.016),Vector2(.138,height-.011),Vector2(.141,height),Vector2(.136,height+.008),Vector2(.128,height+.006),Vector2(.123,height-.023)],24)
	f.paint(body.darkened(.33),.39,.36)
	f.turned(Vector3.ZERO,[Vector2(.116,height-.065),Vector2(.123,height-.023)],24,Basis.IDENTITY,true)
	f.paint(Color("253e3f"),.19,.09)
	f.rod(Y*(height-.036),Y*(height-.024),.125,-1.,24)
	f.paint(GOLD,.36,.61)
	f.ring(Y*(height-.006),Y,.138,.0048,24,5)
	f.ring(Y*.018,Y,.105,.004,22,4)
	for s:float in [-1.,1.]:
		var lug:=Vector3(s*.121,height-.043,0)
		f.rod(lug,lug+X*s*.018,.018,.014,9)
	f.paint(SILVER,.34,.67)
	f.ring(Y*(height-.043),Z,.14,.0036,16,4,.0,PI)
	S.Print.wrap(f,8+species,Y*.038,.109,height-.076,1.32,.134,14)
	var stem:=Y*(height-.025)
	S.Plant.tuft(f,stem,.252,n,7,true)
	var count:=4+(n%3)
	for k in count:
		var angle:=2.4*k+n
		var v:=Vector3(cos(angle),0,sin(angle))
		var head:=stem+v*(.132+.032*sin(n+k*.53))+Y*(.274+.083*cos(k*3.76+n)+.059*sin(n*.77))
		S.flower(f,stem+v*.031,head,species,13*n+k,.067+.014*sin(k*3.38+n))
	f.at=old

static func _cuttings(f:F):
	# Leave the trimmer on the narrow front lip, beyond the bucket feet.
	f.at=Transform3D(Basis(Y,-.155),Vector3(.532,1.216,.567))
	for side:float in [-1.,1.]:
		var turn:=Basis(Y,.112*side)
		var p:=Y*side*.004
		f.paint(SILVER,.26,.78)
		f.rod(p,p+turn.x*.133,.016,.001,7)
		f.rod(p,p-turn.x*.084,.012,.008,7)
		f.paint(RED,.47,.07)
		var grip:=p+Vector3(-.131,0,.032*side)
		f.rod(p-turn.x*.066,grip,.009,.012,8)
		f.rod(grip,grip-X*.056,.012,.007,8)
	f.paint(GOLD,.32,.72)
	f.rod(-Y*.016,Y*.018,.011,-1.,8)
	f.at=Transform3D.IDENTITY
	for j in 13:
		var p:=Vector3(-1.31+j*.213,1.205,.532+.099*cos(j*1.86))
		if p.x>.27 and p.x<.72:continue
		var direction:=Basis(Y,j*2.52)*X
		if j%4==1:
			S.Plant.blade(f,Color("628046"),p,p+direction*.084,Y.cross(direction)*.022,Y*.004)
		else:
			var tint:Color=S.PETALS[clampi(roundi(p.x/.39)+3,0,6)]
			S._petal(f,p,Y,direction,.042,.016,.13,.036,.087,tint)

static func flowers(parent:Node3D):
	Kit.col_box(parent,Vector3(3.,.9,1.4),Y*.75)
	var f:=F.new()
	_wagon(f)
	_sign(parent,f,"F L O W E R S     /     I N E S",2.94,Vector3(0,2.312,-.565),true,GREEN)
	for j in 2:
		for i in 7:
			var n:=j*7+i
			var foot:=Vector3((i-3)*.39+.043*sin(n*1.67),1.2+j*.124,.318-j*.628+.084*cos(n*4.181))
			_bucket(f,foot,n)
	_cuttings(f)
	f.place(parent,"Ines",S.material([[Vector3(0,2.68,1.41),3.,WARM,.48]],false),122.,true).rotation.y=PI

static func _armrest(f:F,side:float):
	# Cantilever the arm supports off the original legs, outside the
	# seated actors' hands and both ends of the backrest slats.
	var rail:=X*1.089*side
	var root:=rail+Vector3(0,.407,-.183)
	f.paint(IRON,.37,.61)
	f.bevel(root-X*side*.087,Vector3(.262,.075,.113))
	var arc:=rail+Vector3(0,.648,-.136)
	f.rod(root,arc-Z*.084,.029,-1.,10)
	f.ring(arc,X,.084,.029,11,7,PI,PI*1.5)
	f.rod(arc+Y*.084,rail+Vector3(0,.732,.212),.029,-1.,10)
	f.rod(rail+Vector3(0,.732,.193),rail+Vector3(0,.502,.152),.022,-1.,10)
	var scroll:=rail+Vector3(0,.612,-.029)
	f.ring(scroll,X,.101,.013,21,6)
	f.rod(scroll-Z*.102,scroll-Z*.188,.012,-1.,8)
	f.rod(scroll+Z*.102,scroll+Z*.202,.012,-1.,8)
	f.paint(GOLD,.3,.69)
	for k in 4:
		var pt:=scroll+Basis(X,k*PI*.5)*Y*.088
		f.rod(scroll,pt,.009,.005,6)
	f.rod(scroll-X*.021,scroll+X*.021,.026,-1.,10)
	var pad:=rail+Vector3(0,.762,.014)
	S.board(f,pad,Vector3(.104,.044,.411),WOOD.darkened(.22))
	for end:float in [-1.,1.]:
		var sleeve:=pad+Z*end*.174
		f.paint(GOLD,.37,.61)
		f.bevel(sleeve,Vector3(.107,.051,.031),Basis.IDENTITY,.006)
		f.rod(sleeve+Y*.025,sleeve+Y*.029,.009,-1.,8)
		var toe:=rail-X*side*.182+Vector3(0,.065,end*.237)
		f.paint(IRON,.4,.62)
		f.rod(toe-Y*.034,toe+Y*.042,.064,.055,12)
		f.paint(GOLD,.32,.64)
		f.rod(toe+Y*.041,toe+Y*.049,.056,-1.,12)

static func bench()->Mesh:
	var f:=F.new()
	for s:float in [-1.,1.]:
		var p:=X*.907*s
		f.paint(IRON,.4,.71)
		f.pipe([p+Vector3(0,.032,-.242),p+Vector3(0,.394,-.194),p+Vector3(0,.394,.221),
			p+Vector3(0,.039,.241)],.046,10)
		f.rod(p+Vector3(0,.29,.212),p+Vector3(0,.953,.371),.032,-1.,10)
		for d:float in [-1.,1.]:
			f.bevel(p+Vector3(0,.02,d*.239),Vector3(.165,.04,.128))
			f.paint(GOLD,.39,.63)
			for side:float in [-.053,.053]:f.rod(p+Vector3(side,.04,d*.239),p+Vector3(side,.049,d*.239),.012,-1.,6)
			f.paint(IRON,.4,.71)
		_armrest(f,s)
	f.paint(IRON,.4,.71)
	f.rod(Vector3(-.93,.331,0),Vector3(.93,.331,0),.043,-1.,12)
	for j in 9:
		var turn:=Basis(X,.23 if j>=5 else 0.)
		var pt:=Vector3(0,.476,(j-2)*.121) if j<5 else Vector3(0,.589+(j-5)*.118,.238+(j-5)*.028)
		S.board(f,pt,Vector3(2.4,.061,.112) if j<5 else Vector3(2.4,.11,.054),WOOD.darkened(.035*(j%4)),turn)
		for s:float in [-1.,1.]:
			var a:=pt+X*.905*s
			var normal:=Y if j<5 else -turn.z
			f.paint(GOLD,.26,.69)
			f.rod(a+normal*.024,a+normal*.032,.01,-1.,9)
	return f.mesh()
