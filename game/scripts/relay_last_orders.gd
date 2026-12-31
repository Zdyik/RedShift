extends RefCounted
## Night shift at the Last Light. All positions are in the cantina frame.
## Use the empty bays in relay_serviceware, leaving its pick-ups in place.
const F = preload("res://scripts/relay_forge.gd")
const W = preload("res://scripts/relay_works.gd")
const Dials = preload("res://scripts/relay_bar_dials.gd")
const Sections=preload("res://scripts/relay_sections.gd")
const Print = preload("res://scripts/prop_print.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const TOP := Basis(X,Vector3.FORWARD,Y)
const JADE := Color("19504e")
const INK := Color("191a1d")
const GILT := Color("d29a5b")
const COPPER := Color("b46139")
const PEWTER := Color("c4bfb1")
const IVORY := Color("eee1c9")
const LEATHER := Color("783722")
const WARM := Color("ffca92")
const PINE := Color("345653")
const TABLE_Y := .824
const BAR_Y := 1.18
var shade := F.new()

func build(room:Node3D,dials:Dials):
	var f := F.new()
	# The tapped bank and the saucer stacks occupy the front half of
	# alternate bays. Put the two-group espresso machine behind both.
	f.at=Transform3D(Basis(Y,PI*.5),Vector3(-.572,BAR_Y,-5.97))
	_espresso(f,dials)
	f.at=Transform3D.IDENTITY
	_tray(f,Vector3(.391,BAR_Y,-6.086),.073)
	_tray(f,Vector3(.472,BAR_Y,9.198),-.085)
	_tap_badges(f)
	_stores(f)
	_shelf_fittings(f)
	_counter_ticket(f)
	_counter_lip(f)
	f.place(room,"Roastery",W.lit([[Vector3(.23,2.87,-5.8),4.5,WARM,2.25],
		[Vector3(.16,2.87,9.6),4.,WARM,1.94],[Vector3(-2.63,2.83,0),16.2,WARM,1.47]]),34.,true)
	f=F.new()
	var lamps:=[]
	for i in 4:
		var o:=Vector3(10. if i%2==0 else 19.,TABLE_Y,-16. if i<2 else 10.)
		_booth(f,o,i)
		lamps.append([o+Y*1.96,4.1,WARM,2.03])
	f.place(room,"LateTables",W.lit(lamps),32.,true)
	shade.place(room,"ServiceContacts",Mats.sm("relay_room_contact"),36.)

func _occlude(p:Vector3,size:Vector2,feather:float,angle:=0.,curve:=1.):
	shade.support_patch(p+Y*.00085,size,Basis(Y,angle)*TOP,feather,.65,curve,LEATHER)

func _counter_lip(f:F):
	# Rolled edge guard under the guest side of the stone. The ten
	# lengths meet over the slab joints. A darker seat surrounds each
	# countersunk screw where the polishing cloth cannot reach.
	for j in 10:
		var at:=Vector3(.851,1.136,(j-4.5)*3.04)
		var turn:=Basis(Y,PI*.5)
		# The rail is fixed to independent lengths of walnut below the stone.
		var apron:=Vector3(.759,1.039,at.z)
		f.paint(Color("693a24").lerp(Color("996340"),.26+.21*sin(j*3.7)),.5,.03,0.,F.TIMBER)
		Sections.length_of_stock(f,apron,Vector3(3.028,.122,.126),Sections.NOSING,turn,.004)
		f.paint(Color("432319"),.56,.04,0.,F.TIMBER)
		f.soft_box(apron+Vector3(-.027,-.07,0),Vector3(.06,.031,3.028),.012)
		for dz:float in [-1.5,0.,1.5]:
			var strap:=apron+Z*dz
			f.paint(Color("734328"),.42,.58)
			f.bevel(strap+Vector3(.002,-.023,0),Vector3(.138,.161,.038),Basis.IDENTITY,.01)
			f.paint(GILT,.34,.72)
			f.rod(strap+X*.07,strap+X*.077,.011,.008,8)
			f.rod(strap+Vector3(-.012,-.104,0),strap+Vector3(.056,-.084,0),.017,.012,8)
		f.paint(Color("603c2a"),.427,.51)
		f.bevel(at,Vector3(.014,.053,3.035),Basis.IDENTITY,.003)
		f.paint(GILT.lerp(COPPER,.27+.21*sin(5.3*j)),.311,.682)
		f.rod(at+Vector3(.006,.024,-1.516),at+Vector3(.006,.024,1.516),.007,-1.,10)
		f.paint(Color("895932"),.394,.668)
		f.rod(at+Vector3(.007,-.023,-1.516),at+Vector3(.007,-.023,1.516),.004,-1.,8)
		for k in 5:
			var p:=at+Vector3(.006,0.,(k-2)*.722)
			f.paint(INK,.58,.21)
			f.rod(p,p+X*.003,.009,-1.,10)
			f.paint(PEWTER if k==3 and j%3==2 else GILT,.319,.697)
			f.rod(p+X*.003,p+X*.0045,.007,.006,9)
			f.paint(INK,.444,.24)
			f.box(p+X*.00465,Vector3(.0006,.0014,.009),Basis(X,j*1.4+k*2.56))
	# The projecting bosses receive the soles of shoes. The rubbed area
	# on the foot rail stops before the support rings.
	for j in 7:
		var centre:=Vector3(.943,.196,-11.+3.4*j)
		for s:float in [-1.,1.]:
			f.paint(GILT.lerp(PEWTER,.27+.17*sin(j+s)),.24,.69)
			var p:=centre+Z*s*(.126+.032*sin(j*.93+s))
			f.rod(p-Z*.048,p+Z*.047,.0358,-1.,12,false)

func _espresso(f:F,dials:Dials):
	var origin:=f.at
	_occlude(origin.origin,Vector2(.445,.85),.079,0.,.15)
	f.paint(INK,.46,.47)
	f.soft_box(Y*.027,Vector3(.896,.054,.469),.013)
	f.paint(JADE,.253,.28)
	f.soft_box(Vector3(0,.258,-.146),Vector3(.875,.491,.154),.038)
	f.soft_box(Y*.407,Vector3(.922,.193,.47),.042)
	f.paint(GILT,.264,.76)
	for h in [.335,.476]:
		f.bevel(Vector3(0,h,.231),Vector3(.855,.01,.013))
	# Stainless splashback with turned fasteners, shadow under the
	# upper lip and a row of pressed cooling slots.
	f.paint(INK,.477,.16)
	f.soft_box(Vector3(0,.187,-.066),Vector3(.797,.255,.014),.005)
	f.paint(Color("9a8f83"),.346,.69)
	f.soft_box(Vector3(0,.187,-.058),Vector3(.773,.233,.011),.004)
	f.paint(Color("504136"),.43,.51)
	for j in 18:
		f.bevel(Vector3((j-8.5)*.039,.253,-.052),Vector3(.026,.007,.0025),Basis.IDENTITY,.001)
	for h in [.103,.28]:
		for x in [-.363,.363]:
			var rivet:=Vector3(x,h,-.053)
			f.paint(INK,.38,.56)
			f.rod(rivet,rivet+Z*.003,.011,-1.,9)
			f.paint(PEWTER,.25,.72)
			f.rod(rivet+Z*.003,rivet+Z*.005,.007,.006,8)
	f.paint(INK,.451,.25)
	f.bevel(Vector3(0,.178,-.05),Vector3(.164,.043,.008),Basis.IDENTITY,.003)
	for j in 13:
		f.paint(GILT,.345,.64)
		f.box(Vector3((j-6)*.01,.178,-.045),Vector3(.005,.009+.012*absf(sin(j*1.8)),.002))
	for s:float in [-1.,1.]:
		var o:=X*s*.207
		f.paint(COPPER,.306,.66)
		f.rod(o+Y*.503,o+Y*.523,.071,.056,16)
		f.ball(o+Y*.522,Vector3(.058,.021,.058),14,5)
		f.paint(PEWTER,.258,.76)
		f.rod(o+Vector3(0,.261,.126),o+Vector3(0,.314,.126),.067,.084,16)
		f.rod(o+Vector3(0,.225,.126),o+Vector3(0,.262,.126),.016,.041,12)
		f.paint(INK,.419,.46)
		f.ring(o+Vector3(0,.293,.126),Y,.077,.0045,18,5)
		f.paint(GILT,.235,.769)
		f.ring(o+Vector3(0,.264,.126),Y,.067,.005,18,5)
		f.paint(PEWTER,.261,.76)
		for q:float in [-1.,1.]:
			var spout:=o+Vector3(.021*q,.215,.126)
			f.rod(o+Vector3(0,.234,.126),spout,.011,.007,10)
			f.rod(spout,spout-Y*.012,.007,-1.,10)
		var pivot:=o+Vector3(0,.278,.164)
		var axis:=Vector3(.073*s,-.033,.231)
		f.rod(pivot,pivot+axis*.54,.011,-1.,8)
		f.paint(INK,.357,.085)
		f.rod(pivot+axis*.46,pivot+axis,.02,.025,12)
		f.paint(COPPER,.297,.718)
		f.rod(pivot+axis*.887,pivot+axis*.944,.025,-1.,12)
		var wand:=Vector3(.413*s,.358,.187)
		f.rod(wand,wand+X*s*.117,.017,-1.,8)
		var tip:=wand+Vector3(.151*s,-.224,.053)
		var joint:=wand+X*s*.117
		f.ball(joint,Vector3.ONE*.023,12,6)
		f.paint(PEWTER,.297,.709)
		f.rod(joint,tip,.009,-1.,12)
		f.paint(INK,.37,.18)
		f.rod(joint.lerp(tip,.23),joint.lerp(tip,.62),.014,-1.,10)
		f.paint(GILT,.263,.718)
		f.rod(tip+Y*.009,tip-Y*.017,.012,.016,10)
		f.paint(INK,.42,.34)
		f.rod(Vector3(.45*s,.426,.132),Vector3(.51*s,.426,.132),.035,.042,12)
		for j in 4:
			var knob:=o+Vector3((j-1.5)*.064,.405,.236)
			f.paint(GILT,.316,.69)
			f.rod(knob-Z*.006,knob+Z*.012,.022,-1.,10)
			f.paint(WARM if j==1 else INK,.33,.15,1.14 if j==1 else 0.)
			f.rod(knob+Z*.012,knob+Z*.015,.0145,-1.,10)
	f.paint(PEWTER,.297,.71)
	for j in 22:
		f.bevel(Vector3((j-10.5)*.036,.058,.086),Vector3(.025,.009,.269),Basis.IDENTITY,.0019)
	dials.add(f,Vector3(0,.408,.262),Basis.IDENTITY,.053,0,-.52)
	_cup(f,Vector3(.207,.062,.127),.15)
	# Upside-down demitasses kept warm beside the boiler covers.
	for i in 5:
		var rim:=Vector3((i-2)*.145,.503,.132)
		f.paint(IVORY,.231)
		f.turned(rim,[Vector2(.054,0),Vector2(.053,.016),Vector2(.048,.046),
			Vector2(.036,.072),Vector2(.033,.075),Vector2(0.,.075)],14)
		f.ring(rim+Vector3(.051,.037,0),Z,.023,.005,10,5,PI-1.81,PI+1.84)
		f.paint(PINE,.318)
		f.rod(rim+Y*.01,rim+Y*.016,.054,-1.,14,false)
	# Hopper, lid, stepped burr housing and dose chute.
	var p:=X*.766
	_occlude(origin*p,Vector2(.313,.263),.037,0.,.21)
	f.paint(INK,.352,.26)
	f.soft_box(p+Y*.027,Vector3(.272,.054,.336),.015)
	f.paint(JADE,.282,.36)
	f.turned(p,[Vector2(.127,.044),Vector2(.11,.082),Vector2(.083,.228),
		Vector2(.105,.271),Vector2(.11,.387),Vector2(.091,.413)],16)
	f.paint(GILT,.246,.69)
	f.rod(p+Y*.399,p+Y*.437,.128,.124,18)
	f.rod(p+Vector3(0,.331,.064),p+Vector3(0,.284,.141),.051,.031,10)
	f.rod(p+Vector3(0,.285,.14),p+Vector3(0,.231,.14),.031,.024,10)
	f.paint(Color("583521"),.167,.212,0.,F.GLASS)
	f.turned(p,[Vector2(.058,.434),Vector2(.063,.507),Vector2(.133,.538),
		Vector2(.141,.558),Vector2(.141,.713)],18)
	f.paint(INK,.325,.38)
	f.rod(p+Y*.71,p+Y*.742,.15,.142,18)
	f.rod(p+Y*.74,p+Y*.759,.027,-1.,12)
	f.at=origin*Transform3D(Basis.IDENTITY,p)
	Print.wrap(f,2,Y*.557,.144,.145,1.48)
	f.at=origin

func _tap_badges(f:F):
	# Piggyback on the three existing handles of each brass tap bank.
	var angle:=Basis(Y,PI*.5)
	for k in range(0,7,2):
		var rail:=Vector3(-.114,1.553,(k-3)*3.82-1.541)
		for j in 3:
			var o:=rail+Z*(j-1)*.223
			var badge:=o+Vector3(.114,.154,0)
			f.paint(GILT,.306,.694)
			f.rod(o+Vector3(.082,.154,0),badge,.019,-1.,8)
			f.soft_box(badge,Vector3(.015,.121,.101),.005)
			Print.face(f,[0,5,7][j],badge+X*.0085,.091,.111,angle)
			f.paint(GILT,.306,.694)
			f.rod(o-Z*.089,o-Z*.072,.066,-1.,12,false)
			f.rod(o+Z*.072,o+Z*.089,.066,-1.,12,false)
		_occlude(rail+Vector3(.14,-.372,0),Vector2(.482,.726),.034,0.,.09)

func _stores(f:F):
	# Extra batches of lidded tea, rye and berry tins on the rear rail.
	# The scattered stock begins at -13.4 with up to 15 cm of jitter
	# plus a companion at +20 cm, leaving a safe 30 cm gap every 80 cm.
	for bay in 33:
		var row:=(bay*5+bay/4)%3
		if bay%6==2:continue
		var n:=2 if bay%5<2 else 1
		for j in n:
			var z:=-12.9+.8*bay+.13*(j-(n-1)*.5)
			var h:=.193+.039*((bay*3+j)%5)
			var p:=Vector3(-3.554,1.375+.62*row,z)
			var id:=(bay/3+row)%4
			f.paint([PINE,IVORY,LEATHER,INK][id],.361,.27)
			f.rod(p,p+Y*h,.061,-1.,11)
			f.paint(GILT,.302,.645)
			f.rod(p+Y*(h-.009),p+Y*(h+.019),.065,.064,11)
			f.at=Transform3D(Basis(Y,PI*.5+.19*sin(bay+j)),p)
			Print.wrap(f,[7,19,17,2][id],Y*(h*.22),.062,h*.632,2.29,-1.,7)
			f.at=Transform3D.IDENTITY

# Ten arches share the original shelf, mirror and lighting. Keep the back
# hardware behind x=-3.63, clear of the tins at -3.554 and the loose
# bottles at -3.5. The rail clamps sit outside the reach of the stock.
func _shelf_fittings(f:F):
	for bay in 10:
		var z:=(bay-4.5)*2.8
		var walnut:=Color("51281e").lerp(Color("764633"),.46+.28*sin(bay*4.7))
		# Shallow fanlight over the upper course. The mirror stays visible
		# through the ribs, and the centre is left free for the downlight.
		var fan:=Vector3(-3.650,3.105,z)
		f.paint(Color("8f5c3d"),.351,.62)
		f.ring(fan,X,.624,.009,24,4,PI,TAU)
		f.ring(fan,X,.306,.009,16,4,PI,TAU)
		for j:int in [-4,-3,-2,2,3,4]:
			var spoke:=Y*cos(j*.304)+Z*sin(j*.304)
			f.rod(fan+spoke*.306,fan+spoke*.624,.006,-1.,6,false)
		# The lower shelf has a 375 mm clear opening below it. Coffee
		# drawers stay under the brackets and within the existing plinth.
		for n in 3:
			var drawer:=Vector3(-3.507,1.077,z+(n-1)*.764)
			f.paint(walnut.darkened(.18*(n%2)),.5,.04,0.,F.TIMBER)
			f.bevel(drawer,Vector3(.355,.254,.752),Basis.IDENTITY,.006)
			f.paint(JADE.darkened(.39) if (bay+n)%4==2 else walnut.darkened(.44),.5,.12)
			f.bevel(drawer+X*.18,Vector3(.012,.184,.675),Basis.IDENTITY,.002)
			f.paint(GILT,.372,.61)
			var brass:=drawer+X*.189
			f.box(brass+Y*.039,Vector3(.009,.052,.147))
			f.paint(IVORY.darkened(.21),.79)
			f.box(brass+Y*.039+X*.006,Vector3(.005,.034,.118))
			f.paint(COPPER,.37,.65)
			f.rod(brass+Vector3(.04,-.037,-.087),brass+Vector3(.04,-.037,.087),.009,-1.,8)
			for s:float in [-1.,1.]:
				var knob:=brass+Vector3(0,-.037,.079*s)
				f.rod(knob-X*.006,knob+X*.04,.012,.008,8,false)
		for row in 3:
			var y:=1.35+row*.62
			var height:=.536 if row<2 else .409
			# Picture-frame moulding, narrow cabinet join and brass slip.
			var centre:=Vector3(-3.688,y+.038+height*.5,z)
			f.paint(walnut,.489,.042,0.,F.TIMBER)
			for s:float in [-1.,1.]:
				f.box(centre+Z*s*1.189,Vector3(.029,height,.118))
				f.box(centre+Y*s*(height*.5-.019),Vector3(.029,.038,2.28))
			f.paint(Color("986c4a"),.41,.55)
			for s:float in [-1.,1.]:
				f.box(centre+Z*s*1.125+X*.016,Vector3(.006,height-.078,.011))
				f.box(centre+Y*s*(height*.5-.049)+X*.016,Vector3(.006,.009,2.242))
			# The saddle covers only a small section of the strip light.
			# The braces sit above the row below, never across a label.
			for s:float in [-1.,1.]:
				var saddle:=Vector3(-3.29,y+.015,z+s*.864)
				f.paint(INK,.387,.37)
				f.bevel(saddle,Vector3(.058,.102,.158),Basis.IDENTITY,.005)
				f.paint(GILT,.302,.65)
				f.box(saddle+X*.031,Vector3(.008,.077,.133))
				f.paint(LEATHER.darkened(.33),.454,.24)
				f.box(saddle+X*.036,Vector3(.005,.062,.102))
				f.paint(PEWTER,.32,.59)
				f.rod(saddle+X*.038,saddle+X*.043,.013,-1.,8)
				f.paint(Color("99623d"),.393,.6)
				f.rod(saddle+Vector3(-.356,-.119,0),saddle+Vector3(-.036,-.047,0),.009,-1.,7,false)
				f.box(saddle+Vector3(-.373,-.07,0),Vector3(.057,.137,.044))
			# Retain a few wine glasses on inverted stem racks in the
			# shallow space between the second and third tiers.
			if row==2 and bay%3!=0:
				var base:=Vector3(-3.401,y-.046,z+(.427 if bay%2 else -.471))
				f.paint(PEWTER,.266,.673)
				f.box(base,Vector3(.066,.041,.446))
				for j in 3:
					var foot:=base+Vector3(0,-.022,(j-1)*.14)
					f.paint(PEWTER,.233,.61)
					f.rod(foot,foot-Y*.009,.041,-1.,10)
					f.rod(foot-Y*.009,foot-Y*.076,.004,-1.,7,false)
					f.paint(Color("8ba798"),.17,.3,0.,F.GLASS)
					f.turned(foot,[Vector2(.005,-.074),Vector2(.042,-.088),
						Vector2(.053,-.118),Vector2(.049,-.158)],12)
					f.paint(GILT,.271,.69)
					f.rod(foot-Y*.158,foot-Y*.161,.049,-1.,12,false)

# The space in front of the drip tray is free of pick-ups. A boarding pass
# stays under the coaster stack. Its corners stop short of the serving tray.
func _counter_ticket(f:F):
	var card:=Vector3(.519,BAR_Y,-5.246)
	var turn:=Basis(Y,1.267)
	_occlude(card,Vector2(.126,.17),.012,1.267,.08)
	f.paint(IVORY,.74)
	f.box(card+Y*.001,Vector3(.126,.002,.17),turn)
	Print.face(f,27,card+Y*.0024,.124,.168,turn*TOP)
	var base:=card+Vector3(-.036,.0025,.089)
	_occlude(base-Y*.0025,Vector2(.123,.123),.014)
	for j in 5:
		var pad:=base+Vector3(.003*sin(j*3.62),.006*j,.005*cos(j*1.6))
		f.paint(Color("a4673a").darkened(.081*(j%3)),.624,.06,0.,F.TIMBER)
		f.rod(pad,pad+Y*.005,.061,.06,26)
		f.paint(JADE if j%2==0 else LEATHER,.556,.04)
		f.rod(pad+Y*.005,pad+Y*.006,.06,-1.,26)
		if j==4:
			f.paint(GILT,.428,.493)
			f.ring(pad+Y*.006,Y,.052,.0011,26,4)
			Print.face(f,5,pad+Y*.0066,.051,.064,Basis(Y,1.622)*TOP)

func _cup(f:F,p:Vector3,yaw:float):
	f.paint(IVORY,.237)
	f.turned(p,[Vector2(.029,0),Vector2(.036,.005),Vector2(.047,.029),
		Vector2(.054,.072),Vector2(.051,.075),Vector2(.047,.072)],16)
	f.turned(p,[Vector2(.046,.057),Vector2(.047,.072)],16,Basis.IDENTITY,true)
	var side:=Basis(Y,yaw)
	f.ring(p+Y*.041+side.x*.05,side.z,.023,.005,12,5,PI-1.81,PI+1.84)
	f.paint(GILT,.279,.42)
	f.rod(p+Y*.061,p+Y*.065,.0535,-1.,16,false)
	f.paint(Color("63311d"),.134)
	f.drink(p+Y*.062,.0466,16)
	f.paint(Color("cf9258"),.44)
	f.ring(p+Y*.062,Y,.043,.002,18,4,.42,5.65)
	f.paint(IVORY,.421)
	for i in 3:
		f.ball(p+Vector3(0,.062,(i-1)*.009),Vector3(.022-.005*i,.0014,.005),10,3,side)

func _tray(f:F,o:Vector3,yaw:float,clearing:=false):
	_occlude(o,Vector2(.443,.602),.042,yaw,.13)
	var frame:=Transform3D(Basis(Y,yaw),o)
	f.at=frame
	f.paint(INK,.399,.17)
	f.soft_box(Y*.012,Vector3(.456,.024,.608),.008)
	for s:float in [-1.,1.]:
		f.paint(GILT,.293,.714)
		f.bevel(Vector3(s*.222,.024,0),Vector3(.013,.027,.6))
		f.bevel(Vector3(0,.024,s*.299),Vector3(.436,.027,.013))
		for j in [-1.,1.]:
			var post:=Vector3(.094*j,.026,s*.298)
			f.rod(post,post+Y*.055,.008,-1.,7)
		f.rod(Vector3(-.102,.08,s*.298),Vector3(.102,.08,s*.298),.009,-1.,8)
		var cup:=Vector3(.057,.024,s*.144)
		_plate(f,cup)
		if clearing:
			# Stacked used saucers and the film left by a lifted cup.
			var plates:=3 if s>0. else 2
			for j in plates:_plate(f,cup+Y*(j+1)*.013)
			var trace:=cup+Y*(.0126+plates*.013)
			for j in 3:
				var start:=j*1.67+1.91*s
				f.paint(Color("ac6c4a").lightened(.081*j),.32)
				f.ring(trace+X*.006*s,Y,.033+.001*j,.0016-.00032*j,12,4,start,start+1.27-.23*j)
			for j in 6:
				f.paint(Color("98572e").lightened(.084*(j%4)),.39)
				var drop:=trace+Basis(Y,1.73*s+.713*j).x*(.044-.006*j)
				f.ball(drop,Vector3(.002+.0011*(j%4),.0011,.003),7,3)
			continue
		_cup(f,cup+Y*.012,-.37*s)
		_occlude(frame*cup,Vector2(.133,.133),.078)
		shade.support_patch(frame*(cup+Y*.0126),Vector2(.06,.06),TOP,.026,.55,1.,IVORY)
	# Folded service cloth behind the two cups.
	f.paint(IVORY,.881)
	f.bevel(Vector3(-.135,.04,0),Vector3(.13,.031,.479),Basis(Y,.053),.004)
	f.paint(PINE,.79)
	for z in [.176,.189]:
		f.box(Vector3(-.125,.056,z),Vector3(.13,.002,.007),Basis(Y,.053))
	if clearing:
		for s:float in [-1.,1.]:
			var handle:=Vector3(-.132+.033*s,.066,.03*s)
			f.paint(PEWTER,.28,.68)
			f.rod(handle-Z*.118,handle+Z*.062,.008,.004,8)
			f.ball(handle+Z*.09,Vector3(.022,.01,.036),12,6)
	f.at=Transform3D.IDENTITY

func _plate(f:F,p:Vector3):
	f.paint(IVORY,.256)
	f.turned(p,[Vector2(.064,0),Vector2(.073,.004),Vector2(.109,.021),
		Vector2(.109,.025),Vector2(.097,.023),Vector2(.073,.012),Vector2(0.,.012)],20)
	f.paint(PINE,.282)
	f.ring(p+Y*.024,Y,.104,.002,20,4)

func _booth(f:F,o:Vector3,i:int):
	# Inlaid edging returns onto the actual 2.5 m wide bronze subtop.
	var inlay:Color=[JADE,Color("662d24"),INK,Color("433527")][i]
	for edge in 4:
		var b:=Basis(Y,edge*PI*.5)
		f.paint(inlay,.398,.154)
		f.bevel(o+b.z*1.208-Y*.019,Vector3(2.388,.039,.032),b,.006)
		f.paint(GILT,.299,.684)
		f.box(o+b.z*1.203+Y*.001,Vector3(2.391,.002,.004),b)
		f.soft_box(o+b*Vector3(1.21,-.017,1.21),Vector3(.075,.045,.075),.01,b)
		for x in [-1.04,0.,1.04]:
			var stud:=o+b*Vector3(x,-.002,1.213)
			f.rod(stud,stud+Y*.005,.008,-1.,7)
		# Escutcheon plates, expressed seams and fasteners on bench ends.
		var x:=1.214 if edge<2 else -1.214
		var z:=1.706 if edge%2 else -1.706
		var end:=Vector3(o.x+x,.306,o.z+z)
		f.paint(inlay,.36,.16)
		f.bevel(end,Vector3(.023,.218,.471),Basis.IDENTITY,.004)
		f.paint(GILT,.34,.691)
		for h in [-.083,.083]:
			f.box(end+Y*h,Vector3(.029,.009,.431))
			for s in [-.198,.198]:
				var peg:=end+Vector3(0,h,s)
				f.rod(peg,peg+X*signf(x)*.019,.011,-1.,7)
	_occlude(o,Vector2(.24,.24),.072)
	# Four different moments at the Last Light. The bottle, lamp, tray of
	# soup, empty dinner plate, tablet and two mugs belong to Serviceware.
	match i:
		0: # Reading between connections. Coffee is on the reader's side.
			_folio(f,o+Vector3(.764,0,.726),-1.23,true)
			_pot(f,o+Vector3(-.594,0,.388),-.49)
			var cup:=o+Vector3(-.304,0,.629)
			_plate(f,cup)
			_cup(f,cup+Y*.012,1.42)
			_occlude(cup,Vector2(.146,.146),.047)
			_wet(f,cup+Vector3(.028,0,.169))
		1: # Clearing from the aisle. Spoons returned, bill by the reader.
			_tray(f,o+Vector3(.864,0,.632),-.142,true)
			_folio(f,o+Vector3(.706,0,-.471),.84,false)
			_wet(f,o+Vector3(.476,0,-.489))
			_wet(f,o+Vector3(-.29,0,.566))
		2: # Fresh setting. A propped menu, two coffees, no rings or spills.
			_menu(f,o+Vector3(.42,0,-.407),1.022)
			_tray(f,o+Vector3(.846,0,.586),.123)
		3: # Dessert service, passed down towards the diner on the far bench.
			_pot(f,o+Vector3(-.539,0,-.362),-2.39)
			_dessert(f,o+Vector3(.81,0,-.594))
			_wet(f,o+Vector3(-.353,0,-.501))

func _wet(f:F,at:Vector3):
	var mark:=at+Y*.001
	f.paint(Color("57362d"),.182,.045)
	for k in 2:
		f.ring(mark+X*(k*.009),Y,.059,.0016,20,4,.6+k*2.8,3.+k*2.1)
	for k in 4:
		f.ball(mark+Vector3(sin(k*1.6)*.087,0,cos(k*2.1)*.073),Vector3(.006,.0019,.004),6,3)

func _menu(f:F,o:Vector3,yaw:float):
	_occlude(o,Vector2(.257,.156),.042,yaw,.09)
	f.at=Transform3D(Basis(Y,yaw),o)
	for s:float in [-1.,1.]:
		var frame:=Basis(Y,0. if s>0. else PI)*Basis(X,-.227)
		var centre:=Vector3(0,.166,.038*s)
		f.paint(JADE,.54)
		f.bevel(centre,Vector3(.254,.337,.01),frame,.003)
		Print.face(f,24 if s>0. else 2,centre+frame.z*.0057,.233,.304,frame)
	f.paint(GILT,.35,.68)
	f.rod(Vector3(-.13,.33,0),Vector3(.13,.33,0),.006,-1.,10)
	f.at=Transform3D.IDENTITY

func _folio(f:F,o:Vector3,yaw:float,passenger:bool):
	_occlude(o,Vector2(.282,.37),.031,yaw,.12)
	f.at=Transform3D(Basis(Y,yaw),o)
	var cloth:=JADE if passenger else LEATHER
	f.paint(cloth,.614)
	f.soft_box(Y*.009,Vector3(.281,.018,.368),.006)
	f.paint(IVORY,.812)
	f.box(Y*.021,Vector3(.269,.009,.354))
	f.paint(cloth,.587)
	f.bevel(Y*.029,Vector3(.28,.006,.365))
	Print.face(f,22 if passenger else 21,Y*.033,.271,.356,TOP)
	var turned:=Basis(Y,-.224)
	var slip:=Vector3(.132,.035,.029)
	f.paint(IVORY,.851)
	f.box(slip,Vector3(.148,.003,.219),turned)
	Print.face(f,27 if passenger else 26,slip+Y*.002,.144,.215,turned*TOP)
	f.paint(INK,.281,.166)
	var a:=Vector3(-.121,.042,-.087)
	var d:=Vector3(.049,0,.192)
	f.rod(a,a+d,.009,-1.,8)
	f.paint(GILT,.291,.682)
	f.rod(a,a-d*.102,.009,.001,8)
	f.rod(a+d*.683,a+d*.78,.011,-1.,8)
	f.at=Transform3D.IDENTITY

func _pot(f:F,o:Vector3,yaw:float):
	_occlude(o,Vector2(.218,.218),.054)
	f.at=Transform3D(Basis(Y,yaw),o)
	f.paint(COPPER,.291,.633)
	f.turned(Vector3.ZERO,[Vector2(.089,0),Vector2(.117,.014),Vector2(.128,.049),
		Vector2(.107,.141),Vector2(.071,.161),Vector2(.077,.179)],12)
	f.turned(Vector3.ZERO,[Vector2(.077,.179),Vector2(.115,.302),Vector2(.119,.315),
		Vector2(.115,.341),Vector2(.074,.349),Vector2(.012,.368)],12)
	f.paint(INK,.413,.31)
	f.rod(Y*.151,Y*.181,.084,-1.,12)
	f.rod(Y*.362,Y*.391,.027,.036,10)
	f.ring(Vector3(-.12,.245,0),Z,.076,.014,16,6,-1.776,1.81)
	f.paint(GILT,.248,.719)
	f.rod(Y*.17,Y*.177,.085,-1.,12)
	f.rod(Vector3(-.113,.172,0),Vector3(-.076,.172,0),.016,-1.,8)
	f.rod(Y*.326,Y*.332,.119,-1.,12)
	f.rod(Vector3(.081,.273,0),Vector3(.152,.334,0),.039,.023,9)
	f.rod(Vector3(0,.103,.109),Vector3(0,.103,.128),.013,-1.,8)
	f.at=Transform3D.IDENTITY

func _dessert(f:F,o:Vector3):
	_occlude(o,Vector2(.278,.278),.062)
	f.paint(GILT,.29,.72)
	f.turned(o,[Vector2(.117,0),Vector2(.12,.009),Vector2(.051,.034),
		Vector2(.023,.049),Vector2(.015,.069),Vector2(.012,.354)],20)
	f.ring(o+Y*.391,Z,.044,.007,18,5)
	for tier in 2:
		var plate:=o+Y*(.063+.211*tier)
		var r:=.203-.049*tier
		f.paint(IVORY,.23)
		f.turned(plate,[Vector2(.03,0),Vector2(r-.046,.004),Vector2(r,.014),
			Vector2(r,.024),Vector2(r-.039,.014),Vector2(.011,.014)],28)
		f.paint(PINE,.3)
		f.ring(plate+Y*.024,Y,r-.002,.0026,28,4)
		# A gap on each tier marks a serving already taken.
		var slots:=5 if tier else 8
		for i in slots-1:
			var turn:=Basis(Y,TAU*i/slots+.72+1.61*tier+.069*sin(i*2.1))
			var c:=plate+Y*.014+turn.x*(r-.073+.01*sin(i*2.71))
			f.paint(Color("cf8241").darkened(.078*(i%3)),.72)
			f.rod(c,c+Y*.032,.033,.039,16)
			f.paint(Color("763823").lightened(.071*tier),.62)
			f.rod(c+Y*.016,c+Y*.02,.0364,.0375,16,false)
			f.paint(IVORY if (i+tier)%2 else Color("54271a"),.41)
			f.ball(c+Y*.033,Vector3(.039,.012,.039),12,5)
			for j in 5:
				var topping:=c+turn*Basis(Y,1.256*j).x*.022+Y*.044
				f.ball(topping,Vector3(.012,.006,.011),7,4)
			f.paint(Color("942734") if i%3 else Color("3b283c"),.31)
			f.ball(c+Y*.051+turn.x*.006,Vector3.ONE*.011,8,4)
			f.paint(Color("5c703b"),.63)
			f.ball(c+Y*.055-turn.x*.011,Vector3(.012,.002,.006),7,3,turn*Basis(Z,-.46))
	f.paint(Color("cc8e4c"),.81)
	for crumb in 6:
		var v:=Basis(Y,crumb*2.42).x
		f.ball(o+v*(.218+.021*sin(crumb)),Vector3(.003,.003,.005),4,3)
