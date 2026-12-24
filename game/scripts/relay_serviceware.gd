extends RefCounted
const Cargo=preload("res://scripts/cargo_list.gd")
## Last Light. Replace the placeholder stacks, use the existing shelf and
## booth positions, and leave the bartender's aisle and all seats free.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const METAL:=Color("a77648")
const WOOD:=Color("482821")
const GOLD:=Color("ffb25f")
const INK:=Color("1b2126")
const LABEL:=Color("e3cfa5")
const GLASS:=[Color("a14f23"),Color("20817c"),Color("97653a"),Color("953e33"),Color("516e43")]

func build(parent:Node3D,stock:Array):
	var room:=Node3D.new()
	room.name="Service"
	room.position=Vector3(-56,-205,162)
	parent.add_child(room)
	var loose:=[]
	var f:=F.new()
	var finish:=F.new()
	var skin:=preload("res://scripts/relay_finish.gd").material("relay_clad",0)
	# Same seat height and cylinder envelope as the interaction anchors.
	for k in 7:
		var p:=Vector3(1.7,0,-11.+k*3.4)
		finish.paint(INK,.31,.6,0.,32)
		finish.turned(p,[Vector2(.303,.003),Vector2(.309,.033),Vector2(.243,.062),Vector2(.087,.106),Vector2(.063,.533),Vector2(.102,.61),Vector2(.311,.683)],20)
		finish.paint(METAL,.27,.7,0.,32)
		finish.ring(p+Y*.296,Y,.242,.018,20,5)
		for j in 3:
			var a:=TAU*j/3.
			finish.rod(p+Y*.267,p+Vector3(cos(a)*.238,.297,sin(a)*.238),.013,-1.,6)
		finish.rod(p+Y*.674,p+Y*.697,.307,-1.,24)
		finish.paint(Color("652d26"),.68,0.,0.,24)
		finish.rod(p+Y*.697,p+Y*.78,.32,.306,24)
		finish.rod(p+Y*.78,p+Y*.8,.306,.274,24)
	# Walnut tambour with a brass kick plate under the serving ledge.
	finish.paint(WOOD.lightened(.17),.48,0.,0.,23)
	for k in 172:
		finish.box(Vector3(.709,.713,(k-85.5)*.173),Vector3(.027,.72,.149))
	finish.paint(METAL,.27,.73,0.,32)
	for h in [.098,1.079]:finish.box(Vector3(.715,h,0),Vector3(.044,.044,29.92))
	for i in stock.size():
		var bottle:Transform3D=stock[i]
		var h:=bottle.basis.y.length()
		var start:=bottle.origin-room.position-Y*h*.5
		loose.append([Cargo.BOTTLE if i%3 else Cargo.TONIC,start])
		if i%3==1:loose.append([Cargo.TONIC,start+Z*.2])
	for k in 7:
		var z:float=(k-3)*3.82
		f.paint(METAL,.31,.66)
		f.rod(Vector3(.25,3.99,z),Vector3(.25,6.65,z),.042)
		f.rod(Vector3(-.98,3.99,z),Vector3(-.98,6.65,z),.042)
		for i in 8:
			var p:=Vector3(-.65,3.96,z+(i-3.5)*.27)
			f.paint(Color("b69d7a"),.16,.54)
			f.rod(p,p-Y*.106,.011)
			f.rod(p,p+Y*.012,.062)
			f.turned(p,[Vector2(.065,-.23),Vector2(.07,-.16),Vector2(.046,-.11),Vector2(.01,-.097)],10)
			f.paint(GOLD,.33,.52,.43)
			f.ring(p-Y*.229,Y,.065,.004,10,4)
		var a:=Vector3(.33,1.182,z)
		f.paint(INK,.71)
		f.box(a+Y*.006,Vector3(.72,.012,1.89))
		for i in 3:loose.append([Cargo.TEA,a+Y*.012+Z*(i-1)*.43])
		loose.append([Cargo.BOTTLE,a-X*.23+Y*.012])
		Cargo.stand(room,Transform3D(Basis.IDENTITY,a),[[Cargo.FRUIT,Z*.72+Y*.012]],Y*.23)
	f.paint(WOOD,.49)
	f.box(Vector3(-.38,4.055,0),Vector3(1.65,.168,29.5))
	f.paint(METAL,.33,.71)
	for x in [-1.16,.412]:
		f.box(Vector3(x,4.074,0),Vector3(.061,.233,29.6))
		f.box(Vector3(x,4.321,0),Vector3(.035,.044,29.6))
		f.paint(GOLD,.34,.31,1.35)
		f.box(Vector3(x,3.949,0),Vector3(.047,.022,29.42))
		f.paint(METAL,.33,.71)
	f.place(room,"Cellar",W.lit([[Vector3(-2.65,2.4,0),18.,GOLD,4.8],[Vector3(.6,3.,0),18.,GOLD,1.34]]),59.)
	var tables:=[]
	f=F.new()
	for x in [10.,19.]:
		for z in [-16.,10.]:
			var o:=Vector3(x,.823,z)
			finish.paint(WOOD.lightened(.14),.42,.0,0.,23)
			finish.bevel(o-Y*.035,Vector3(2.385,.071,2.385))
			finish.paint(METAL,.23,.64,0.,32)
			finish.bevel(o-Y*.068,Vector3(2.397,.02,2.397))
			finish.rod(o+Y*2.501,o+Y*6.09,.019,-1.,8)
			finish.turned(o,[Vector2(.488,2.364),Vector2(.49,2.421),Vector2(.327,2.476),Vector2(.091,2.638),Vector2(.091,2.71)],24)
			f.paint(GOLD,.29,.14,2.67)
			f.rod(o+Y*2.349,o+Y*2.37,.443,-1.,24)
			tables.append([o+Y*1.5,4.85,GOLD,1.72])
			for side in [-1.,1.]:
				for i in 9:
					var a:=o+Vector3((i-4)*.26,-.034,side*1.942)
					f.paint(Color("642c23"),.59)
					f.ball(a,Vector3(.143,.268,.083),10,6)
					f.paint(METAL,.38,.55)
					f.ball(a-Z*side*.083,Vector3.ONE*.012,6,4)
				var place:=o+Vector3(.44*side,0,.758*side)
				loose.append([Cargo.TEA,place])
				loose.append([Cargo.PLATE if side>0. else Cargo.MEAL,place-X*.51*side])
			loose.append([Cargo.BOTTLE,o-X*.88])
			f.paint(METAL,.37,.56)
			for y in [0.,.27]:f.rod(o+Y*y,o+Y*(y+.03),.112)
			loose.append([Cargo.TABLET,o+X*.71,.32])
			parent._omni(room.position+o+Y*.62,Color("ffb66a"),.59,2.52)
	finish.place(room,"Joinery",skin,94.,true)
	Cargo.display(room,loose)
	f.place(room,"NightService",W.lit(tables),53.)
