extends RefCounted
const Cargo=preload("res://scripts/cargo_list.gd")
const Task=preload("res://scripts/task_lighting.gd")
## Last Light. Replace the placeholder stacks, use the existing shelf and
## booth positions, and leave the bartender's aisle and all seats free.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Furniture=preload("res://scripts/relay_furniture.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const METAL:=Color("a77648")
const WOOD:=Color("482821")
const GOLD:=Color("ffb25f")
const INK:=Color("1b2126")
const LABEL:=Color("e3cfa5")

func build(parent:Node3D,stock:Array):
	var room:=Node3D.new()
	room.name="Service"
	room.position=Vector3(-56,-205,162)
	parent.add_child(room)
	var loose:=[]
	var f:=F.new()
	var finish:=F.new()
	var skin:=preload("res://scripts/relay_finish.gd").material("relay_clad",0)
	var contact:=F.new()
	_contact(contact,Vector3(.62,0,0),Vector2(.36,29.976),.437,.39)
	# Same seat height and cylinder envelope as the interaction anchors.
	for k in 7:
		var p:=Vector3(1.7,0,-11.+k*3.4)
		finish.paint(INK,.31,.6,0.,32)
		_contact(contact,p,Vector2(.606,.606),.184,.69,1.)
		finish.rod(p-Y*.002,p+Y*.013,.291,.297,32)
		finish.turned(p,[Vector2(.292,.003),Vector2(.309,.014),Vector2(.309,.033),
			Vector2(.294,.046),Vector2(.168,.063),Vector2(.093,.098),Vector2(.076,.137),
			Vector2(.061,.188),Vector2(.059,.533),Vector2(.081,.59),Vector2(.126,.622),
			Vector2(.268,.653),Vector2(.308,.683)],32)
		finish.paint(METAL,.27,.7,0.,32)
		finish.ring(p+Y*.296,Y,.242,.016,32,7)
		finish.rod(p+Y*.254,p+Y*.305,.072,-1.,16)
		finish.rod(p+Y*.535,p+Y*.551,.066,.07,18)
		finish.rod(p+Y*.021,p+Y*.03,.31,-1.,32,false)
		for j in 3:
			var a:=TAU*j/3.
			finish.rod(p+Y*.267,p+Vector3(cos(a)*.238,.297,sin(a)*.238),.013,-1.,6)
		finish.rod(p+Y*.674,p+Y*.697,.307,-1.,32)
		finish.paint(Color("652d26"),.68,0.,0.,24)
		finish.turned(p,[Vector2(.296,.697),Vector2(.315,.702),Vector2(.32,.72),
			Vector2(.317,.76),Vector2(.31,.781),Vector2(.294,.796),Vector2(.274,.8)],36)
		finish.rod(p+Y*.785,p+Y*.8,.274,-1.,36)
		finish.paint(Color("c18c5a"),.64,0.,0.,24)
		finish.ring(p+Y*.777,Y,.311,.004,36,4)
	# Walnut tambour with a brass kick plate under the serving ledge.
	for k in 172:
		var r:=sin(k*4.136)
		finish.paint(WOOD.lightened(.153+.036*r),.48,0.,0.,23)
		var rib:=Vector3(.71+.0017*r,.713,(k-85.5)*.173)
		finish.bevel(rib,Vector3(.032,.72,.157),Basis.IDENTITY,.009+.002*r)
		if k%5==0:
			finish.paint(WOOD.lightened(.176),.45,.0,0.,23)
			finish.rod(rib+Vector3(.012,-.356,-.069),rib+Vector3(.012,.356,-.069),.012,-1.,8)
	finish.paint(METAL,.27,.73,0.,32)
	for h in [.098,1.079]:finish.box(Vector3(.715,h,0),Vector3(.044,.044,29.92))
	# Continuous foot rail on cast brackets beneath the serving ledge.
	finish.rod(Vector3(.943,.196,-14.92),Vector3(.943,.196,14.92),.035,-1.,10)
	for j in 13:
		var rail:=Vector3(.943,.196,(j-6)*2.473)
		finish.rod(rail-X*.241,rail,.024,-1.,7)
		finish.rod(rail-Y*.192,rail,.021,-1.,7)
		finish.rod(rail-Y*.196,rail-Y*.173,.066,.043,10)
		finish.rod(rail-Z*.042,rail+Z*.042,.047,-1.,10)
		_contact(contact,rail,Vector2(.114,.114),.143,.66,1.)
	for i in stock.size():
		var bottle:Transform3D=stock[i]
		var h:=bottle.basis.y.length()
		var start:=bottle.origin-room.position-Y*h*.5
		loose.append([Cargo.BOTTLE if i%3 else Cargo.TONIC,start,PI*.5+sin(i*8.74)*.19])
		if i%3==1:loose.append([Cargo.TONIC,start+Z*.2,PI*.5-.22])
	var goblets:=[]
	for k in 7:
		var z:float=(k-3)*3.82
		f.paint(METAL,.31,.66)
		f.rod(Vector3(.25,3.99,z),Vector3(.25,6.65,z),.042)
		f.rod(Vector3(-.98,3.99,z),Vector3(-.98,6.65,z),.042)
		for i in 8:
			var p:=Vector3(-.65,3.96,z+(i-3.5)*.27)
			goblets.append(Transform3D(Basis.IDENTITY,p))
		var a:=Vector3(.33,1.182,z)
		f.paint(INK,.71)
		f.box(a+Y*.006,Vector3(.72,.012,1.89))
		for i in 3:loose.append([Cargo.TEA,a+Y*.012+Z*(i-1)*.43])
		loose.append([Cargo.BOTTLE,a-X*.23+Y*.012,PI*.5])
		Cargo.stand(room,Transform3D(Basis.IDENTITY,a),[[Cargo.FRUIT,Z*.72+Y*.012]],Y*.23)
		if k%2==0:_tap_bank(finish,a+Vector3(-.444,-.002,-1.541))
		else:_saucers(finish,a+Vector3(-.426,-.002,1.413),k+2)
		# Bound copper sleeve at the socket of the hanging counter rack.
		f.paint(METAL,.345,.714)
		for x in [-.98,.25]:
			for height in [4.166,6.509]:
				var collar:=Vector3(x,height,z)
				f.rod(collar-Y*.066,collar+Y*.066,.082,.094,10)
				f.rod(collar-Y*.02,collar+Y*.009,.119,-1.,10)
	f.paint(WOOD,.49)
	f.box(Vector3(-.38,4.055,0),Vector3(1.65,.168,29.5))
	f.paint(METAL,.33,.71)
	for x in [-1.16,.412]:
		f.box(Vector3(x,4.074,0),Vector3(.061,.233,29.6))
		f.box(Vector3(x,4.321,0),Vector3(.035,.044,29.6))
		f.paint(GOLD,.34,.31,1.35)
		f.box(Vector3(x,3.949,0),Vector3(.047,.022,29.42))
		f.paint(METAL,.33,.71)
	var cellar:=f.place(room,"Cellar",W.lit([[Vector3(-2.65,2.4,0),18.,GOLD,4.8],[Vector3(.6,3.,0),18.,GOLD,1.34]]),59.,true)
	for k in 7:
		var z:float=(k-3)*3.82
		Task.mount(room,cellar.material_override,Vector3(.194,3.135,z-.8),Vector3(.33,1.186,z),
			Color("ffdcaf"),2.6,4.35,38.,.069,Color("54506a"),1.25)
	for j in 10:
		var z:float=(j-4.5)*2.8
		Task.mount(room,null,Vector3(-2.65,3.12,z-.562),Vector3(-3.694,1.856,z),
			Color("ffcc98"),1.25,3.1,53.,.045,Color("9f552a"),1.45,X)
	_stemware(room,goblets)
	var tables:=[]
	var booth:=preload("res://scripts/relay_booth_work.gd").new()
	f=F.new()
	for x in [10.,19.]:
		for z in [-16.,10.]:
			var o:=Vector3(x,.823,z)
			booth.top(o)
			finish.paint(METAL,.23,.64,0.,32)
			finish.bevel(o-Y*.068,Vector3(2.397,.02,2.397))
			finish.rod(o+Y*2.501,o+Y*6.09,.019,-1.,8)
			finish.turned(o,[Vector2(.488,2.364),Vector2(.49,2.421),Vector2(.327,2.476),Vector2(.091,2.638),Vector2(.091,2.71)],24)
			# Wrap the existing wide shade and pendant stem. An apron,
			# pedestal shoe and inset toe kicks sit inside the booth footprint.
			for h in [3.296,3.584]:finish.ring(Vector3(x,h,z),Y,.774,.022,32,5)
			for i in 16:
				var rib:=Vector3(x,3.29,z)+Basis(Y,i*TAU/16.).x*.774
				finish.rod(rib,rib+Y*.298,.012,-1.,5,false)
			for h in [3.63,5.56,6.552]:
				var sleeve:=Vector3(x,h,z)
				finish.rod(sleeve-Y*.096,sleeve+Y*.075,.096,.078,12)
			# A compressed shoe, fixing screws and socket bridge the pedestal
			# to the decking. The brass lip clears the floor by 6 mm.
			finish.bevel(Vector3(x,.056,z),Vector3(.438,.10,.438),Basis.IDENTITY,.006)
			finish.paint(INK,.81,.07,0.,32)
			finish.bevel(Vector3(x,.004,z),Vector3(.431,.016,.431),Basis.IDENTITY,.003)
			for side_x:float in [-.191,.191]:
				for side_z:float in [-.191,.191]:
					var lug:=Vector3(x+side_x,.105,z+side_z)
					finish.paint(INK,.53,.44,0.,32)
					finish.rod(lug,lug+Y*.003,.014,-1.,12)
					finish.paint(METAL,.34,.74,0.,32)
					finish.rod(lug+Y*.002,lug+Y*.007,.010,.009,6)
			finish.paint(WOOD,.467,0.,0.,23)
			finish.bevel(o-Y*.125,Vector3(2.286,.11,2.286))
			_contact(contact,o,Vector2(.436,.436),.268,.81,.047)
			_contact(contact,o,Vector2(1.63,1.54),.636,.22)
			f.paint(GOLD,.29,.14,2.67)
			f.rod(o+Y*2.349,o+Y*2.37,.443,-1.,24)
			tables.append([o+Y*1.5,4.85,GOLD,1.72])
			for side:float in [-1.,1.]:
				# Three piped seat pads butt up against the channelled back.
				# The old bench has a 515 mm seat and shares the NPC anchor.
				var base:=Vector3(x,.081,z+side*1.726)
				_contact(contact,base,Vector2(2.41,.617),.352,.77)
				finish.paint(INK,.66,0.,0.,23)
				finish.bevel(base,Vector3(2.423,.16,.664))
				finish.paint(METAL,.352,.68,0.,32)
				finish.bevel(base+Y*.081,Vector3(2.422,.031,.666))
				for end:float in [-1.,1.]:
					var post:=base+Vector3(end*1.169,.518,side*.28)
					finish.bevel(post,Vector3(.073,.987,.182))
					finish.ball(post+Y*.488,Vector3(.049,.051,.065),10,5)
				finish.paint(WOOD,.456,.0,0.,23)
				finish.bevel(base+Vector3(0,.525,side*.333),Vector3(2.33,.912,.045))
				finish.paint(METAL,.35,.71,0.,32)
				for j in 7:
					finish.box(base+Vector3((j-3)*.306,.54,side*.361),Vector3(.019,.837,.016))
				for j in 3:
					var seat:=Vector3(x+(j-1)*.793,.472,z+side*1.695)
					Furniture.pad(finish,seat,Vector3(.79,.093,.536),Basis.IDENTITY,Color("692e27"),.048)
				booth.back(finish,o,side)
				var place:=o+Vector3(.44*side,0,.758*side)
				loose.append([Cargo.TEA,place])
				loose.append([Cargo.PLATE if side>0. else Cargo.MEAL,place-X*.51*side])
				# Do not move any cargo anchors. Turn the spoon and folded
				# linen as one unit, or collect them with the used service.
				if x==19. and z<0.:continue
				var yaw:float=0. if x==10. and z>0. else (.27 if z>0. else -.21)*side
				var pull:float=.0 if yaw==0. else .067*side
				finish.at=Transform3D(Basis(Y,yaw),place-X*.264*side+Z*pull)
				_cutlery(finish,Vector3.ZERO,side)
				finish.at=Transform3D.IDENTITY
			loose.append([Cargo.BOTTLE,o-X*.88])
			_table_lamp(finish,o)
			loose.append([Cargo.TABLET,o+X*.71,.32])
			parent._omni(room.position+o+Y*.62,Color("ffb66a"),.18,2.52).light_specular=0.
			Task.mount(room,null,o+Vector3(-.414,2.306,-.13),o+Vector3(.1,0,.23),
				Color("ffd39b"),2.25,4.25,37.,.125,Color("914521"),1.58)
	booth.place(room)
	finish.place(room,"Joinery",skin,94.,true)
	contact.place(room,"BoothShadows",Mats.sm("relay_room_contact"),42.)
	Cargo.display(room,loose)
	f.place(room,"NightService",W.lit(tables),53.,true)

func _contact(f:F,p:Vector3,size:Vector2,soft:float,opacity:float,roundness:=.21):
	f.support_patch(Vector3(p.x,.009,p.z),size,Basis(X,-PI*.5),soft,opacity,roundness,WOOD)

func _tap_bank(f:F,o:Vector3):
	f.paint(INK,.48,.15,0.,32)
	f.bevel(o+Vector3(.14,.009,0),Vector3(.488,.018,.735))
	f.paint(METAL,.28,.78,0.,32)
	for j in 13:
		f.box(o+Vector3(.224,.021,(j-6)*.051),Vector3(.278,.005,.024))
	f.turned(o,[Vector2(.095,.016),Vector2(.094,.042),Vector2(.046,.073),
		Vector2(.037,.315),Vector2(.079,.351)],16)
	f.rod(o+Vector3(0,.373,-.333),o+Vector3(0,.373,.333),.062,-1.,14)
	for j in 3:
		var p:=o+Vector3(0,.373,(j-1)*.223)
		f.paint(METAL,.29,.71,0.,32)
		# The tube leaves the valve tangent to a 49 mm mandrel bend.
		# Its open lip and recessed bore face the drip tray below.
		f.rod(p,p+X*.139,.032,-1.,16)
		f.rod(p+X*.135,p+X*.155,.032,.019,16)
		f.ring(p+Vector3(.155,-.049,0),Z,.049,.019,12,16,PI,1.5*PI)
		var lip:=p+Vector3(.204,-.078,0)
		f.turned(lip,[Vector2(.017,.0),Vector2(.019,.003),Vector2(.019,.029)],16)
		f.ring(lip+Y*.001,Y,.015,.0025,16,6)
		f.paint(INK,.68,.13,0.,32)
		f.rod(lip+Y*.002,lip+Y*.008,.014,-1.,16)
		f.paint(METAL,.29,.71,0.,32)
		f.rod(p+X*.109,p+Vector3(.089,.12,0),.012,-1.,12)
		f.paint([Color("72291d"),Color("154f49"),LABEL][j],.32,.08,0.,23)
		f.turned(p+Vector3(.089,.115,0),[Vector2(.012,0),Vector2(.021,.006),
			Vector2(.021,.013),Vector2(.017,.026),Vector2(.019,.051),
			Vector2(.031,.088),Vector2(.033,.103),Vector2(.03,.114),
			Vector2(.021,.121),Vector2(0,.124)],18,Basis(Z,.223))

func _saucers(f:F,o:Vector3,count:int):
	for i in count:
		var p:=o+Y*(i*.019)
		f.paint(LABEL,.287,.014)
		# Recessed foot and a glazed well, with the next foot seated on
		# its 19 mm shelf. The rolled rim stays clear of the plate above.
		f.turned(p,[Vector2(0,.006),Vector2(.053,.006),Vector2(.057,.001),
			Vector2(.061,0),Vector2(.064,.002),Vector2(.066,.009),
			Vector2(.086,.011),Vector2(.103,.015),Vector2(.135,.024),
			Vector2(.143,.026),Vector2(.144,.029),Vector2(.141,.032),
			Vector2(.132,.032),Vector2(.102,.023),Vector2(.082,.019),
			Vector2(.055,.019),Vector2(0,.019)],48)
		f.paint(METAL,.373,.518,0.,32)
		f.ring(p+Y*.03,Y,.143,.0016,48,6)

func _stemware(room:Node3D,spots:Array):
	# One spun bowl, with an inner wall visible from the player's eye level.
	var glass:=F.new()
	glass.paint(Color("b8a991"),.18,.72)
	glass.rod(-Y*.006,Y*.012,.061,.064,18)
	glass.turned(Vector3.ZERO,[Vector2(.061,-.006),Vector2(.015,-.014),Vector2(.008,-.025),
		Vector2(.008,-.083),Vector2(.014,-.096),Vector2(.044,-.108),Vector2(.064,-.127),
		Vector2(.073,-.156),Vector2(.072,-.194),Vector2(.064,-.23)],18)
	glass.paint(Color("624636"),.23,.58)
	glass.turned(Vector3.ZERO,[Vector2(.06,-.229),Vector2(.068,-.182),Vector2(.068,-.153),
		Vector2(.058,-.129),Vector2(.035,-.113),Vector2(.001,-.104)],18,Basis.IDENTITY,true)
	glass.paint(GOLD,.32,.57,.26)
	glass.ring(-Y*.229,Y,.062,.003,18,5)
	F.many(room,"Stemware",glass.mesh(),W.lit([[Vector3(.46,-1.6,0),3.7,GOLD,1.79]]),spots,[],31.)

func _cutlery(f:F,p:Vector3,side:float):
	f.paint(LABEL,.78,0.,0.,14)
	f.bevel(p+Y*.004,Vector3(.106,.008,.27),Basis.IDENTITY,.002)
	f.paint(Color("8c3d2f"),.78,0.,0.,14)
	for dz in [.084,.092]:f.box(p+Vector3(0,.0085,dz*side),Vector3(.101,.002,.004))
	f.paint(Color("beb29d"),.27,.74,0.,32)
	var handle:=p+Y*.016
	f.rod(handle+Z*.117*side,handle-Z*.061*side,.008,.005,8)
	f.ball(handle-Z*.092*side,Vector3(.021,.009,.036),12,6)
	f.paint(METAL,.37,.59,0.,32)
	f.rod(handle+Z*.095*side,handle+Z*.103*side,.009,-1.,8)

func _table_lamp(f:F,p:Vector3):
	f.paint(INK,.43,.34,0.,32)
	f.rod(p,p+Y*.015,.123,.118,24)
	f.paint(METAL,.31,.72,0.,32)
	f.turned(p,[Vector2(.118,.015),Vector2(.114,.03),Vector2(.092,.038),Vector2(.085,.066)],24)
	f.turned(p,[Vector2(.086,.24),Vector2(.098,.265),Vector2(.101,.281),
		Vector2(.083,.292),Vector2(.045,.301),Vector2(.018,.316)],24)
	f.ball(p+Y*.32,Vector3.ONE*.019,12,6)
	for j in 6:
		var post:=p+Basis(Y,j*TAU/6.).x*.089
		f.rod(post+Y*.048,post+Y*.252,.006,-1.,6,false)
	f.paint(Color("ffd399"),.46,.03,1.42,1)
	f.rod(p+Y*.052,p+Y*.247,.085,-1.,24,false)
