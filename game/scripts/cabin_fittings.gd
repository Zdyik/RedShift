extends RefCounted
## Dress the existing furniture in vessel.glb. Measurements are in the
## imported deck frame, with the mess floor and bridge at y = 4 m.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Task=preload("res://scripts/task_lighting.gd")
const Furniture=preload("res://scripts/relay_furniture.gd")
const Cloth=preload("res://scripts/cabin_textiles.gd")
const Goods=preload("res://scripts/street_goods.gd")
const Cellar=preload("res://scripts/prop_cellar.gd")
const Plant=preload("res://scripts/relay_botany.gd")
const Print=preload("res://scripts/prop_print.gd")
const Hardware=preload("res://scripts/service_hardware.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("111d26")
const STEEL:=Color("8c9fa7")
const SHELL:=Color("364754")
const OXIDE:=Color("c46535")
const SAND:=Color("d9d7c6")
const AMBER:=Color("ffc473")
const GREEN:=Color("90deb7")
const TEAL:=Color("356975")
const WALNUT:=Color("835438")
const BRASS:=Color("b38249")

# A shelf with an upstand, two angle stays and a lower task light. The
# coordinate frame starts on the wall at the top of the shelf.
static func _shelf(f:F,w:float):
	f.paint(WALNUT,.53,0.,0.,F.TIMBER)
	f.board(Vector3(0,-.024,.162),Vector3(w,.048,.328),Basis.IDENTITY,.009,.46)
	f.paint(SHELL,.42,.38)
	f.bevel(Vector3(0,.036,.014),Vector3(w,.169,.037))
	f.bevel(Vector3(0,-.043,.28),Vector3(w*.81,.043,.056))
	f.paint(Color("ffe2b1"),.37,.06,.79)
	f.box(Vector3(0,-.066,.28),Vector3(w*.778,.009,.041))
	for s in [-1.,1.]:
		var x:float=s*(w*.5-.059)
		f.paint(INK,.51,.27)
		f.bevel(Vector3(x,-.126,.025),Vector3(.081,.291,.046))
		f.bevel(Vector3(x,-.058,.167),Vector3(.08,.033,.312))
		f.rod(Vector3(x,-.243,.042),Vector3(x,-.066,.267),.018,-1.,8)
		f.paint(BRASS,.43,.74)
		f.rod(Vector3(x,-.039,.3),Vector3(x,.09,.3),.016,-1.,8)
	f.rod(Vector3(-w*.5+.057,.08,.3),Vector3(w*.5-.057,.08,.3),.01,-1.,10)

static func _volume(f:F,p:Vector3,id:int,col:Color,height:=.284):
	# Paper pulled in from the boards. Preserve a few page signatures
	# across the top and leave the spine visible above the retaining lip.
	f.paint(Color("ceb997"),.83)
	f.box(p+Y*height*.5,Vector3(.068,height-.009,.167))
	f.paint(col,.69)
	for s in [-1.,1.]:
		f.box(p+Vector3(.037*s,height*.5,-.003),Vector3(.006,height,.191))
	f.bevel(p+Vector3(0,height*.5,.094),Vector3(.08,height,.022),Basis.IDENTITY,.007)
	f.paint(BRASS,.4,.48)
	for y in [.039,height-.027]:f.box(p+Vector3(0,y,.105),Vector3(.079,.004,.003))
	Print.face(f,29+posmod(id,5),p+Vector3(0,height*.556,.107),height*.632,.063,Basis(Z,PI*.5))

static func _rack(f:F,at:Transform3D,kind:int):
	var old:=f.at
	f.at=at
	_shelf(f,1.152)
	for i in 4:
		var cover:Color=[Color("743e2b"),TEAL,Color("9b7749"),SHELL][i]
		_volume(f,Vector3(-.46+i*.084,0,.156),kind+i,cover,.293+.039*sin(i*1.791+kind))
	f.paint(STEEL,.43,.72)
	f.bevel(Vector3(-.156,.12,.132),Vector3(.019,.243,.174))
	Goods.pot(f,Vector3(.29,0,.161),.168,kind)
	f.at=old

static func _pinboard(f:F,at:Transform3D,slips:Array):
	var old:=f.at
	f.at=at
	f.paint(INK,.42,.18)
	f.bevel(Vector3(0,0,.021),Vector3(.976,.748,.063))
	f.paint(WALNUT,.68,0.,0.,F.TIMBER)
	f.bevel(Vector3(0,0,.052),Vector3(.938,.707,.022))
	f.paint(BRASS,.41,.68)
	f.rod(Vector3(-.439,.239,.072),Vector3(.439,.239,.072),.012,-1.,10)
	for i in slips.size():
		var q:=Vector3((i-1)*.281,.041-.038*cos(i*2.1),.083+i*.009)
		var b:=Basis(Z,.09*sin(i+1.74)-.037*i)
		f.paint(SAND,.8)
		f.box(q,Vector3(.272,.379,.006),b)
		Print.face(f,slips[i],q+Z*.004,.259,.366,b)
		f.paint(STEEL,.47,.67)
		f.bevel(Vector3(q.x,.225,q.z+.002),Vector3(.074,.068,.038))
		f.paint(INK,.57)
		f.box(Vector3(q.x,.226,q.z+.022),Vector3(.049,.019,.005))
	f.at=old

static func _reading_lamp(f:F,at:Transform3D):
	var old:=f.at
	f.at=at
	f.paint(SHELL,.44,.46)
	f.bevel(Z*.022,Vector3(.128,.217,.057))
	f.paint(BRASS,.37,.74)
	f.rod(Z*.034,Z*.109,.047,-1.,12)
	f.paint(INK,.51,.17)
	f.pipe([Z*.094,Vector3(.018,.076,.164),Vector3(.057,.114,.228),
		Vector3(.104,.113,.277),Vector3(.149,.066,.311)],.017,8)
	var head:=Vector3(.149,.066,.311)
	var b:=Basis(Z,.38)
	f.paint(BRASS,.33,.73)
	f.rod(head+b.y*.012,head-b.y*.045,.032,-1.,12)
	f.paint(OXIDE,.43,.17)
	f.rod(head-b.y*.044,head-b.y*.146,.037,.088,20)
	f.paint(INK,.49,.29)
	f.rod(head-b.y*.142,head-b.y*.159,.09,-1.,20)
	f.paint(Color("ffdda6"),.34,.05,1.06)
	f.rod(head-b.y*.158,head-b.y*.161,.075,-1.,16)
	f.at=old

# Foam cores under the individually shaped linen and hide covers.
static func _pad(f:F,p:Vector3,size:Vector3,col:Color,r:float,b:=Basis.IDENTITY):
	var previous:=f.pivot
	f.pivot=Cloth.LINEN
	Furniture.pad(f,p,size,b,col,r,F.PLAIN)
	f.pivot=previous

static func _mug(f:F,p:Vector3,tint:Color):
	f.paint(INK,.73)
	f.rod(p,p+Y*.008,.068,.065,16)
	f.paint(tint,.24,.04)
	f.turned(p,[Vector2(.041,.008),Vector2(.049,.012),Vector2(.054,.029),
		Vector2(.057,.117),Vector2(.055,.12),Vector2(.051,.118),Vector2(.05,.079)],20)
	f.pipe([p+Vector3(.053,.098,0),p+Vector3(.087,.094,0),
		p+Vector3(.089,.056,0),p+Vector3(.05,.039,0)],.008,7)
	f.paint(STEEL,.25,.76)
	f.rod(p+Y*.109,p+Y*.115,.0575,-1.,20,false)
	f.paint(Color("63371e"),.2)
	f.drink(p+Y*.087,.0506,20)
	f.paint(Color("bd8b5e"),.43)
	f.ring(p+Y*.087,Y,.045,.002,20,4,.069,4.96)

# A tea towel looped over the rail. The short back leaf tucks against
# the drawer. Two long bias creases open towards the striped lower hem.
static func _towel(f:F,at:Transform3D):
	var old:=f.at
	f.at=at
	const PATH:=[Vector2(-.023,-.164),Vector2(-.023,0),Vector2(-.016,.019),
		Vector2(0,.024),Vector2(.018,.017),Vector2(.023,0),Vector2(.025,-.089),
		Vector2(.025,-.218),Vector2(.028,-.345),Vector2(.034,-.394),
		Vector2(.033,-.408),Vector2(.033,-.424),Vector2(.034,-.445)]
	const WIDTH:=16
	var first:=f._pos.size()
	for j in PATH.size():
		var v:Vector2=PATH[j]
		var slope:Vector2=PATH[mini(j+1,PATH.size()-1)]-PATH[maxi(j-1,0)]
		var d:=maxf(0.,-v.y) if j>=5 else 0.
		for i in WIDTH+1:
			var t:=i/float(WIDTH)-.5
			var a:=t*17.7+d*3.68
			var p:=Vector3(t*(.277+.182*d)+d*.046,v.y+d*(.05*sin(t*9.)-.088*t),v.x+.069*d*sin(a))
			var n:=Vector3(-d*2.85*cos(a),slope.x/slope.length(),-slope.y/slope.length()).normalized()
			var col:=Color("bda98d") if j in [9,11] or i==2 else Color("536776")
			f.paint(col,.83)
			f._v(p,n,Vector2(t*.336,v.y),Cloth.LINEN)
			if i==0 or j==0:continue
			var k:=first+(WIDTH+1)*j+i
			f._idx.append_array(PackedInt32Array([k-WIDTH-2,k-WIDTH-1,k-1,k-1,k-WIDTH-1,k]))
	f.at=old

static func _breakfast(f:F,p:Vector3):
	# Toasted roll, charred vegetables and sliced greens. Use the same
	# tapered produce as the street grills, in smaller portions.
	f.paint(Color("b87538"),.68)
	f.ball(p+Vector3(.021,.042,-.042),Vector3(.082,.043,.053),16,8,Basis(Y,.29))
	f.paint(Color("e6b675"),.76)
	for j in 3:
		f.ball(p+Vector3(-.012+j*.032,.078-.003*absf(j-1.),-.039-.009*j),
			Vector3(.007,.006,.022),8,4,Basis(Y,-.214))
	for j in 4:
		var q:=p+Vector3(-.079+.045*j,.034,.045+.018*sin(2.2*j))
		Goods.grilled(f,q,Basis(Y,.76*j),j+1,.465)
	for j in 4:
		var a:=j*1.46
		var dir:=Vector3(cos(a),0,sin(a))
		var centre:=p+Vector3(-.078,.034,-.028)
		Plant.blade(f,Color("638240"),centre,centre+dir*.043+Y*.024,Y.cross(dir)*.018,Y*.021)

# Instrument glass 9 mm proud of the imported luminous panel. The return
# down the sides covers the old emissive edges from an oblique view.
static func _monitor(f:F,at:Transform3D,w:float,h:float,id:int):
	var saved:=f.at
	f.at=at
	f.paint(INK,.48,.32)
	f.bevel(Z*.003,Vector3(w+.102,h+.116,.012))
	for s in [-1.,1.]:
		f.paint(SHELL,.46,.23)
		f.bevel(Vector3((w*.5+.023)*s,0,-.04),Vector3(.048,h+.116,.147))
		f.bevel(Vector3(0,(h*.5+.026)*s,-.04),Vector3(w+.063,.054,.147))
		f.paint(STEEL,.33,.69)
		f.box(Vector3(0,(h*.5+.034)*s,.036),Vector3(w-.062,.008,.009))
	Print.display(f,id,Z*.011,w-.026,h-.021)
	f.paint(GREEN,.27,.09,.72)
	f.box(Vector3(w*.417,-h*.5-.019,.036),Vector3(.067,.011,.008))
	f.at=saved

static func _galley(f:F):
	# The port counter faces +X. The coffee machine occupies the middle
	# 700 mm. A raised wash basin and a captive dry rack flank it.
	f.at=Transform3D(Basis(Y,PI*.5),Vector3(-4.8,5.,-.5))
	f.paint(SHELL,.46,.38)
	f.bevel(Vector3(0,.396,-.405),Vector3(4.46,.788,.027))
	f.paint(STEEL,.34,.83)
	f.rod(Vector3(-2.14,.728,-.337),Vector3(2.14,.728,-.337),.018,-1.,10)
	for x in [-2.12,-.62,.62,2.12]:
		f.rod(Vector3(x,.728,-.405),Vector3(x,.728,-.325),.029,-1.,10)
	var basin:=Vector3(1.217,0,.055)
	f.paint(INK,.65,.12)
	f.bevel(basin+Y*.012,Vector3(.949,.026,.568))
	f.paint(STEEL,.29,.81)
	f.bevel(basin+Y*.027,Vector3(.933,.017,.557))
	for s in [-1.,1.]:
		f.bevel(basin+Vector3(s*.447,.078,0),Vector3(.042,.114,.555))
		f.bevel(basin+Vector3(0,.078,s*.257),Vector3(.866,.114,.042))
	f.paint(INK,.49,.25)
	f.rod(basin+Y*.035,basin+Y*.039,.058,-1.,16)
	f.paint(STEEL,.25,.77)
	for j in 5:f.box(basin+Vector3(.016*(j-2),.041,0),Vector3(.006,.005,.086))
	var tap:=Vector3(1.217,0,-.293)
	f.rod(tap,tap+Y*.158,.047,.034,16)
	f.pipe([tap+Y*.144,tap+Y*.312,tap+Vector3(0,.388,.025),tap+Vector3(0,.413,.088),
		tap+Vector3(0,.414,.174),tap+Vector3(0,.382,.223),tap+Vector3(0,.317,.231)],.019,10)
	f.rod(tap+Vector3(0,.327,.231),tap+Vector3(0,.294,.231),.031,-1.,14)
	f.rod(tap+Y*.117,tap+Vector3(.135,.163,0),.015,-1.,10)
	Goods.pot(f,Vector3(1.972,0,-.078),.175,2)
	# Draining board at the edge of the basin.
	f.paint(WALNUT,.54,0.,0.,F.TIMBER)
	for i in 5:f.bevel(Vector3(1.765+.081*i,.015,.201),Vector3(.063,.029,.249),Basis.IDENTITY,.007)
	_towel(f,f.at.translated_local(Vector3(1.125,-.183,.453)))
	f.paint(INK,.52,.19)
	f.bevel(Vector3(-1.381,.025,-.129),Vector3(1.218,.047,.422))
	for i in 4:
		var p:=Vector3(-1.798+i*.281,.049,-.136)
		var h:=.273+.039*posmod(2*i,3)
		f.paint(SAND if i%2==0 else TEAL,.36,.06)
		f.turned(p,[Vector2(.095,0),Vector2(.11,.023),Vector2(.11,h-.037),
			Vector2(.091,h-.013),Vector2(.082,h)],18)
		Print.wrap(f,8+i,p+Y*.047,.111,h-.11,1.98,-1.,14)
		f.paint(STEEL,.29,.73)
		f.rod(p+Y*h,p+Y*(h+.034),.094,-1.,18)
	f.paint(STEEL,.3,.71)
	f.pipe([Vector3(-1.961,.02,.041),Vector3(-1.961,.137,.041),
		Vector3(-.794,.137,.041),Vector3(-.794,.02,.041)],.013,8)
	for j in 3:
		var x:float=-.787+.156*j
		f.paint(STEEL,.33,.79)
		f.pipe([Vector3(x,.719,-.34),Vector3(x,.652,-.34),
			Vector3(x,.64,-.278),Vector3(x,.674,-.256)],.008,7)
		f.paint(INK,.56)
		f.rod(Vector3(x,.657,-.294),Vector3(x,.483,-.294),.017,-1.,8)
		f.paint(STEEL,.33,.81)
		f.rod(Vector3(x,.484,-.294),Vector3(x,.374,-.294),.009,-1.,8)
		if j==1:
			f.ball(Vector3(x,.336,-.294),Vector3(.045,.071,.018),12,6)
		else:
			f.bevel(Vector3(x,.332,-.294),Vector3(.091,.125,.011))
			f.paint(INK,.59)
			for k in 3:f.box(Vector3(x+(k-1)*.017,.333,-.287),Vector3(.007,.084,.005))

static func _mess(root:Node3D,bake=null):
	var f:=F.new()
	_galley(f)
	_monitor(f,Transform3D(Basis(Y,PI*.5),Vector3(-5.11,5.8,-7.)),2.2,1.2,7)
	_rack(f,Transform3D(Basis(Y,PI*.5),Vector3(-5.22,5.514,-4.378)),3)
	_pinboard(f,Transform3D(Basis.IDENTITY,Vector3(-3.13,5.605,-12.92)),[26,27,28])
	# Separate cold and dry compartments in the tall fridge at the far
	# end of the mess, with an exposed louvre on the compressor housing.
	f.at=Transform3D(Basis(Y,PI*.5),Vector3(-4.4,4.,-11.6))
	f.paint(INK,.56,.27)
	f.bevel(Vector3(0,1.05,0),Vector3(1.018,2.125,.077))
	f.paint(SAND,.48,.22)
	f.bevel(Vector3(0,.766,.044),Vector3(.962,1.031,.069))
	f.bevel(Vector3(0,1.685,.044),Vector3(.962,.769,.069))
	f.bevel(Vector3(-.498,1.05,-.4),Vector3(.044,2.109,.786))
	Hardware.pull(f,Vector3(-.372,.992,.083),.347,.021)
	Hardware.pull(f,Vector3(-.372,1.565,.083),.286,.021)
	f.paint(INK,.57)
	f.bevel(Vector3(.228,1.748,.083),Vector3(.331,.159,.018))
	f.paint(GREEN,.28,.09,.76)
	for j in 4:f.box(Vector3(.116+.047*j,1.748,.095),Vector3(.028,.043,.007))
	f.paint(STEEL,.42,.59)
	for j in 5:f.box(Vector3(0,.051+j*.037,.057),Vector3(.901,.018,.044),Basis(X,.37))
	var table:=Transform3D(Basis.IDENTITY,Vector3(-3.4,4.,-6.))
	f.at=table
	# The imported cores are full-length solids. Wrap them with segmented
	# seat pads, a skirting return and storage fronts facing the aisles.
	for s in [-1.,1.]:
		f.paint(INK,.46,.38)
		f.bevel(Vector3(1.15*s,.045,0),Vector3(.533,.09,4.013))
		f.bevel(Vector3(1.15*s,.427,0),Vector3(.536,.079,4.014))
		for j in 5:
			var z:float=(j-2)*.796
			var leather:=Color("703f2b") if j==2 else Color("2c454b")
			Cloth.make(f,Cloth.SEAT,Vector3(1.15*s,.464,z),Vector3(.532,.109,.778),
				leather.lightened(.022*posmod(j*3+int(s),4)),j*1.62+s)
			f.paint(SHELL,.47,.32)
			f.bevel(Vector3(1.419*s,.24,z),Vector3(.045,.278,.754))
			f.paint(INK,.55,.11)
			f.bevel(Vector3(1.445*s,.301,z),Vector3(.017,.07,.224))
			f.paint(STEEL,.36,.69)
			f.rod(Vector3(1.457*s,.315,z-.096),Vector3(1.457*s,.315,z+.096),.011,-1.,8)
		for end in [-1.,1.]:
			f.paint(SHELL,.48,.39)
			f.bevel(Vector3(1.15*s,.238,end*2.013),Vector3(.515,.335,.038))
			f.paint(INK,.65)
			for j in 4:f.box(Vector3(1.15*s,.176+.039*j,end*2.034),Vector3(.296,.015,.009))
		f.paint(STEEL,.33,.74)
		f.bevel(Vector3(s*.702,.779,0),Vector3(.032,.099,4.054))
		f.bevel(Vector3(0,.779,s*2.01),Vector3(1.411,.099,.028))
		f.rod(Vector3(s*.264,.238,-1.72),Vector3(s*.264,.238,1.72),.023,-1.,10)
		for z in [-1.691,-.58,.58,1.691]:
			f.rod(Vector3(s*.136,.166,z),Vector3(s*.264,.238,z),.021,-1.,8)
			f.rod(Vector3(s*.136,.474,z),Vector3(s*.553,.72,z),.037,-1.,8)
	f.paint(Color("845d43"),.51,0.,0.,F.TIMBER)
	for j in 4:f.board(Vector3(0,.813,(j-1.5)*.998),Vector3(1.383,.029,.993),Basis.IDENTITY,.006,.54)
	# Two places in use. The plate bases and weighted mugs rest on the
	# linen. A broad folded edge leaves room for the cutlery.
	for s in [-1.,1.]:
		f.at=table*Transform3D(Basis(Y,s*PI*.5+.081*s),Vector3(s*.372,.828,s*1.313+.077))
		Cloth.make(f,Cloth.MAT,Vector3.ZERO,Vector3(.737,.012,.46),Color("42535e"),s)
		var saucer:=Vector3(-.086,.009,0.)
		f.paint(SAND,.26)
		f.rod(saucer,saucer+Y*.009,.109,.134,24)
		f.turned(saucer,[Vector2(.132,.008),Vector2(.166,.035),
			Vector2(.161,.039),Vector2(.119,.008)],24)
		f.paint(TEAL,.39)
		f.ring(saucer+Y*.036,Y,.164,.0027,24,4)
		if s>0.:_breakfast(f,saucer)
		f.paint(STEEL,.26,.85)
		f.rod(Vector3(-.298,.018,-.04),Vector3(-.282,.018,.149),.008,-1.,8)
		f.ball(Vector3(-.298,.018,-.083),Vector3(.023,.009,.048),10,5)
		_mug(f,Vector3(.182,.01,-.073),OXIDE if s>0. else SAND)
		Cloth.make(f,Cloth.MAT,Vector3(.191,.01,.118),Vector3(.231,.018,.123),
			Color("c6af8e"),.1,Basis(Y,.089))
	f.at=table
	# A recipe folio beside a juice bottle. Keep the printed
	# cover and the page block separate so the fore-edge reads in profile.
	var book:=Transform3D(Basis(Y,-.292),Vector3(-.351,.828,1.244))
	f.at=table*book
	f.paint(Color("36402c"),.61)
	f.bevel(Y*.021,Vector3(.257,.042,.342))
	f.paint(Color("d5bea1"),.81)
	f.box(Vector3(.007,.021,.003),Vector3(.249,.03,.335))
	Print.face(f,24,Y*.043,.241,.328,Basis(X,-PI*.5))
	f.paint(OXIDE,.72)
	f.box(Vector3(.062,.025,.176),Vector3(.024,.004,.085))
	f.at=table
	Cellar.bottle(f,Vector3(-.411,.828,.823),3,.065,.293,true,.48)
	f.paint(Color("7a5032"),.78)
	f.ring(Vector3(-.259,.829,.717),Y,.056,.002,24,4,.37,4.73)
	f.paint(SHELL,.4,.21)
	f.bevel(Vector3(0,.849,0),Vector3(.359,.043,.551))
	for j in 2:
		var p:=Vector3(0,.87,(j-.5)*.238)
		f.paint(STEEL,.31,.74)
		f.turned(p,[Vector2(.068,0),Vector2(.079,.013),Vector2(.079,.248),
			Vector2(.07,.291),Vector2(.048,.315)],20)
		Print.wrap(f,1+j,p+Y*.058,.08,.162,2.19,-1.,16)
		f.paint(OXIDE if j==1 else INK,.46,.18)
		f.rod(p+Y*.314,p+Y*.363,.056,.054,16)
	var mess:=f.place(root,"MessFittings",W.lit([[Vector3(-4.65,5.753,-.5),2.4,AMBER,.45],
		[Vector3(-4.928,5.42,-4.378),1.65,Color("ffe2b5"),.46]],
		{"wear":.12,"grime":.1}),25.,true,bake)
	for s:float in [-1.,1.]:
		Task.mount(root,mess.material_override,Vector3(-4.032,6.394,-6.+s*1.79),
			Vector3(-3.36,4.83,-6.+s*.965),Color("ffdbab"),1.77,3.81,44.,.057,
			Color("bc683a"),1.37,Y,true)
	Task.mount(root,mess.material_override,Vector3(-4.438,5.736,-.078),
		Vector3(-4.79,4.996,-.591),Color("a8d9ff"),.88,2.41,56.,.044,Color("506b71"),1.19,Y,true)

# Loose folds spread towards the hem. Both sides of the curtain can be
# seen from the aisle. The top edge stays under the carrier rings.
static func _curtain(f:F,s:float,top:float):
	const N:=28
	const ROWS:=[0.,.035,.073,.31,.65,.796,.825]
	for face in [-1.,1.]:
		var first:=f._pos.size()
		for j in ROWS.size():
			var drop:float=ROWS[j]
			for i in N+1:
				var u:=float(i)/N
				var a:=u*TAU*4.
				var depth:=.027+.009*drop
				var spread:=.317+.138*drop
				var p:=Vector3(.964-spread*u,top-drop-.009*sin(a*.5)*drop,
					s*(.473+depth*cos(a)))
				var n:Vector3=Vector3(-depth*TAU*4.*sin(a),0,s*spread).normalized()*face
				var col:=SAND if j in [1,5,6] else TEAL
				f.paint(col.darkened(.15-.12*cos(a)),.84)
				f._v(p,n,Vector2(u*.7,drop),Cloth.LINEN)
				if i==N or j==0:continue
				var k:=first+j*(N+1)+i
				var a0:=k-N-1
				if face*s>0.:
					f._idx.append_array(PackedInt32Array([a0,k,a0+1,a0+1,k,k+1]))
				else:
					f._idx.append_array(PackedInt32Array([a0,a0+1,k,a0+1,k+1,k]))

static func _bunks(root:Node3D):
	# Two identical racks. The existing square posts are at the ladder
	# end, 1.05 m from the centre of each berth.
	var f:=F.new()
	for s in [-1.,1.]:
		f.paint(SHELL,.42,.38)
		f.bevel(Vector3(.965,1.364,.433*s),Vector3(.087,2.727,.097))
		f.bevel(Vector3(-1.051,.084,.44*s),Vector3(.13,.168,.13))
		f.paint(STEEL,.31,.78)
		f.rod(Vector3(-1.051,.136,.44*s),Vector3(-1.051,2.774,.44*s),.061,-1.,12)
		f.paint(Color("803f28"),.81,.04)
		f.rod(Vector3(-1.051,1.89,.44*s),Vector3(-1.051,2.45,.44*s),.066,-1.,12)
	for i in 4:
		var y:=.285+i*.353
		f.paint(STEEL,.35,.79)
		f.bevel(Vector3(-1.051,y,0),Vector3(.124,.045,.877))
		f.paint(INK,.76)
		for j in 3:f.box(Vector3(-1.051+(j-1)*.029,y+.024,0),Vector3(.013,.009,.73))
	for i in 2:
		var base:=.65+i*1.2
		var top:=base+.898
		f.paint(SHELL,.51,.29)
		f.bevel(Vector3(.978,base+.355,0),Vector3(.076,1.103,.851))
		f.paint(WALNUT,.56,.0,.0,F.TIMBER)
		f.bevel(Vector3(.935,base+.414,0),Vector3(.033,.751,.787))
		_reading_lamp(f,Transform3D(Basis(Y,-PI*.5),Vector3(.917,base+.57,-.233)))
		_pad(f,Vector3(0,base+.012,0),Vector3(1.956,.082,.914),SAND,.08)
		Cloth.make(f,Cloth.PILLOW,Vector3(.667,base+.047,.021-i*.04),
			Vector3(.467,.197,.672),Color("e0d2b7"),.64+i,Basis(Y,-.139+.206*i))
		var cloth:=Color("804f3a") if i==1 else Color("354e5e")
		Cloth.make(f,Cloth.QUILT,Vector3(-.303,base+.047,0),Vector3(1.318,.104,.973),cloth,1.76*i+.37)
		f.paint(INK,.46,.42)
		f.bevel(Vector3(-1.012,base-.187,0),Vector3(.052,.179,.928))
		for s in [-1.,1.]:
			f.paint(SHELL,.43,.47)
			f.bevel(Vector3(0,base-.191,.483*s),Vector3(2.025,.169,.055))
			f.paint(STEEL,.29,.68)
			f.rod(Vector3(-.956,top,.474*s),Vector3(.972,top,.474*s),.017,-1.,10)
			for x in [-.968,.95]:
				f.bevel(Vector3(x,top,.453*s),Vector3(.111,.077,.104))
			for j in 5:
				f.ring(Vector3(.964-j*.079,top,s*.474),X,.028,.005,10,4)
			_curtain(f,s,top-.022)
			# Folding restraint: hinge, padded rail and a short return at
			# the foot end leave a clear step off the ladder.
			for x in [-.464,.368]:
				var pin:=Vector3(x,base-.17,.508*s)
				f.paint(STEEL,.3,.78)
				f.rod(pin,pin+Z*s*.052,.047,-1.,12)
				f.bevel(pin+Vector3(0,.221,s*.024),Vector3(.047,.456,.036))
			f.paint(INK,.65)
			f.rod(Vector3(-.492,base+.271,.532*s),Vector3(.396,base+.271,.532*s),.027,-1.,10)
			f.paint(Color("874738"),.6,.07)
			f.rod(Vector3(-.358,base+.271,.532*s),Vector3(.258,base+.271,.532*s),.032,-1.,10)
		# Enclose the original amber light without covering the lens.
		f.paint(INK,.5,.36)
		f.bevel(Vector3(-.8,base+.744,.4),Vector3(.468,.064,.086))
		f.paint(AMBER,.33,.11,.72)
		f.box(Vector3(-.8,base+.707,.4),Vector3(.397,.012,.057))
	F.many(root,"CrewBerths",f.mesh(),W.lit([[Vector3(.562,1.144,-.082),.942,AMBER,.67],
		[Vector3(.562,2.344,-.082),.942,AMBER,.67]],{"wear":.14,"grime":.09}),
		[Transform3D(Basis.IDENTITY,Vector3(4.2,4.,-1.)),Transform3D(Basis.IDENTITY,Vector3(4.2,4.,-5.6))],[],26.,true)
	# Shared furniture, individual belongings. Keep the wall ledge and
	# correspondence clear of the drapes at the end of the first berth.
	var wall:=F.new()
	var face:=Basis(Y,-PI*.5)
	_rack(wall,Transform3D(face,Vector3(5.22,5.331,.427)),2)
	_pinboard(wall,Transform3D(face,Vector3(5.22,5.641,-3.161)),[26,42,27])
	wall.place(root,"BerthShelves",W.lit([]),19.,true)

static func _command_seat(root:Node3D):
	# Keep the leather, armrests, swivel and headrest in kestrel_refit's
	# Bulkhead. Its rear shell ends at z=-27.783, or +.617 in this frame.
	var f:=F.new()
	f.at=Transform3D(Basis.IDENTITY,Vector3(0,4.,-28.4))
	f.paint(SHELL,.41,.46)
	f.bevel(Vector3(0,.316,.027),Vector3(.842,.267,.881),Basis.IDENTITY,.041)
	f.bevel(Vector3(0,.418,.499),Vector3(.767,.392,.171),Basis.IDENTITY,.049)
	f.paint(INK,.56,.24)
	f.bevel(Vector3(0,.443,.588),Vector3(.617,.233,.027))
	f.paint(STEEL,.38,.63)
	for i in 5:f.box(Vector3(0,.359+.041*i,.621),Vector3(.562,.021,.047),Basis(X,.36))
	f.paint(INK,.47,.38)
	f.bevel(Vector3(0,1.021,.569),Vector3(.818,1.019,.112),Basis.IDENTITY,.041)
	f.paint(SHELL,.37,.52)
	f.bevel(Vector3(0,1.037,.628),Vector3(.675,.914,.073),Basis.IDENTITY,.028)
	f.paint(STEEL,.31,.66)
	f.bevel(Vector3(0,1.397,.672),Vector3(.521,.122,.028))
	f.paint(INK,.54,.21)
	for i in 12:f.box(Vector3((i-5.5)*.036,1.397,.688),Vector3(.016,.081,.008),Basis(Z,-.29))
	# A soft stowage pouch strapped into the rear carrier. Webbing runs
	# through two steel loops, under the flap and down to the buckles.
	Cloth.make(f,Cloth.POUCH,Vector3(0,.961,.649),Vector3(.531,.118,.454),
		Color("324c48"),.41,Basis(X,PI*.5))
	_pad(f,Vector3(0,1.121,.762),Vector3(.544,.044,.168),Color("47615b"),.048,Basis(X,PI*.5))
	Print.face(f,59,Vector3(0,1.128,.786),.178,.082)
	for s in [-1.,1.]:
		var x:float=.184*s
		f.paint(STEEL,.34,.79)
		f.bevel(Vector3(x,1.231,.698),Vector3(.095,.064,.081))
		f.paint(INK,.76)
		f.bevel(Vector3(x,1.232,.753),Vector3(.058,.063,.092))
		f.bevel(Vector3(x,1.097,.791),Vector3(.058,.253,.013))
		f.bevel(Vector3(x,.844,.769),Vector3(.058,.216,.016))
		f.bevel(Vector3(x,.743,.724),Vector3(.058,.019,.105))
		f.paint(STEEL,.31,.73)
		f.bevel(Vector3(x,.97,.768),Vector3(.081,.086,.061))
		f.paint(OXIDE,.38,.14)
		f.bevel(Vector3(x,.97,.801),Vector3(.059,.044,.01))
		# Side returns and the release cap on each recliner hinge.
		f.paint(SHELL,.43,.47)
		f.bevel(Vector3(.412*s,1.031,.525),Vector3(.09,.928,.173),Basis.IDENTITY,.039)
		f.bevel(Vector3(.405*s,.586,-.027),Vector3(.098,.341,.747),Basis.IDENTITY,.036)
		var pin:=Vector3(.434*s,.613,.378)
		f.paint(STEEL,.34,.69)
		f.rod(pin,pin+X*s*.071,.147,.129,18)
		f.paint(INK,.46,.24)
		f.rod(pin+X*s*.07,pin+X*s*.085,.102,-1.,16)
		f.paint(OXIDE,.42,.39)
		f.rod(pin+X*s*.084,pin+X*s*.094,.058,-1.,12)
		f.paint(STEEL,.37,.66)
		f.pipe([Vector3(.366*s,.669,.596),Vector3(.374*s,.792,.686),
			Vector3(.374*s,1.243,.686),Vector3(.362*s,1.334,.586)],.024,8)
		f.paint(OXIDE,.58,.06)
		f.rod(Vector3(.374*s,.843,.686),Vector3(.374*s,1.183,.686),.029,-1.,10)
	f.paint(INK,.44,.28)
	f.bevel(Vector3(0,1.616,.563),Vector3(.413,.109,.048))
	f.paint(OXIDE,.44,.23)
	for i in 3:f.box(Vector3(.069*(i-1),1.616,.59),Vector3(.038,.071,.009),Basis(Z,-.33))
	f.place(root,"ObserverChair",W.lit([],{"wear":.23,"grime":.145}),33.,true)

static func _bridge_stations(root:Node3D):
	# Each original screen starts 40 mm in front of the pedestal and is
	# 1.30 x .55 m. The bezel overlaps only the rim, never the display.
	var f:=F.new()
	f.paint(INK,.47,.38)
	f.bevel(Vector3(0,.056,-.526),Vector3(1.632,.108,1.035))
	f.bevel(Vector3(0,1.205,-.076),Vector3(1.452,.719,.123))
	Print.display(f,6,Vector3(0,1.2,.006),1.301,.551)
	f.paint(SHELL,.44,.31)
	f.bevel(Vector3(0,.496,-.03),Vector3(1.583,.774,.043))
	for s in [-1.,1.]:
		f.paint(STEEL,.36,.7)
		f.bevel(Vector3(.688*s,1.203,-.002),Vector3(.082,.686,.057))
		f.bevel(Vector3(0,1.201+s*.307,-.002),Vector3(1.324,.069,.057))
		f.bevel(Vector3(.731*s,.472,.008),Vector3(.072,.808,.051))
		f.paint(SHELL,.43,.39)
		for j in 3:
			var p:=Vector3(.801*s,.489,-.193-.31*j)
			f.bevel(p,Vector3(.039,.729,.287))
			f.paint(INK,.61)
			for k in 6:f.box(p+Vector3(.022*s,.093+.035*k,0),Vector3(.012,.019,.195))
			f.paint(SHELL,.43,.39)
		Hardware.pull(f,Vector3(.576*s,.493,-.005),.239,.017)
	f.paint(INK,.52,.23)
	f.bevel(Vector3(0,.458,-.003),Vector3(.894,.414,.032))
	f.paint(STEEL,.39,.62)
	for j in 8:f.box(Vector3(0,.31+j*.042,.023),Vector3(.83,.018,.038),Basis(X,.5))
	f.paint(OXIDE,.51,.12)
	f.bevel(Vector3(0,.724,-.002),Vector3(1.047,.047,.035))
	f.at=Transform3D(Basis(X,-.872),Vector3(0,.876,.072))
	f.paint(INK,.55,.21)
	f.bevel(Vector3.ZERO,Vector3(1.372,.239,.092))
	Hardware.dial(f,Vector3(-.573,0,.047),.062,AMBER,.67)
	Hardware.dial(f,Vector3(.573,0,.047),.062,GREEN,-.28)
	for i in 12:
		f.paint(STEEL if i%4!=3 else OXIDE,.43,.24)
		f.bevel(Vector3((i-5.5)*.077,.013,.057),Vector3(.056,.092,.027),Basis(X,.117))
		f.paint(GREEN if i%3==0 else AMBER,.34,.09,.73 if i%4!=0 else .12)
		f.box(Vector3((i-5.5)*.077,-.063,.047),Vector3(.034,.01,.005))
	var poses:=[]
	for s in [-1.,1.]:
		for p in [Vector3(6.048,4.,-27.),Vector3(5.524,4.,-29.6)]:
			poses.append(Transform3D(Basis(Y,-s*PI*.5),Vector3(s*p.x,p.y,p.z)))
	F.many(root,"BridgeWingConsoles",f.mesh(),W.lit([]),poses,[],36.,true)

# The inboard face of the port wall is x = -5.22. These rails, the folded
# monitor arm and the loose leads stay within 290 mm of that face.
static func _headwall(f:F):
	var wall:=Transform3D(Basis(Y,PI*.5),Vector3(-5.22,4.,9.54))
	f.at=wall
	f.paint(INK,.58,.17)
	f.bevel(Vector3(0,1.547,.024),Vector3(3.472,.949,.058))
	f.paint(SAND,.53,.21)
	f.bevel(Vector3(0,1.541,.057),Vector3(3.374,.854,.042))
	f.paint(TEAL,.42,.24)
	f.bevel(Vector3(0,1.378,.081),Vector3(3.395,.123,.022))
	for y in [1.141,1.969]:
		f.paint(STEEL,.48,.83)
		f.bevel(Vector3(0,y,.105),Vector3(3.49,.091,.082))
		f.paint(INK,.59,.17)
		f.box(Vector3(0,y,.149),Vector3(3.399,.024,.008))
		for x in [-1.722,1.722]:
			f.bevel(Vector3(x,y,.106),Vector3(.067,.116,.109))
	# A pair of pivot ears clamp the articulated screen to the top rail.
	f.paint(SHELL,.4,.42)
	f.bevel(Vector3(-1.267,1.958,.145),Vector3(.184,.178,.115))
	f.bevel(Vector3(-1.267,1.762,.177),Vector3(.106,.357,.103))
	f.paint(STEEL,.41,.74)
	f.rod(Vector3(-1.267,1.63,.137),Vector3(-1.267,1.63,.213),.108,-1.,16)
	f.bevel(Vector3(-.983,1.63,.192),Vector3(.598,.098,.068))
	f.bevel(Vector3(-.67,1.617,.215),Vector3(.226,.229,.064))
	_monitor(f,wall.translated_local(Vector3(-.67,1.617,.244)),.923,.505,12)
	f.paint(INK,.68,.05)
	f.pipe([Vector3(-.858,1.359,.192),Vector3(-.841,1.207,.204),
		Vector3(-.917,1.038,.194),Vector3(-1.083,.983,.163),
		Vector3(-1.224,1.052,.177),Vector3(-1.268,1.276,.158)],.014,7)
	f.paint(STEEL,.47,.63)
	f.bevel(Vector3(-1.268,1.294,.122),Vector3(.147,.11,.095))
	# Keyed gas outlets. The left two carry metering tubes, the right
	# socket takes the instrument lead via a knurled quick coupling.
	for i in 3:
		var x:float=.095+.314*i
		var p:=Vector3(x,1.638,.081)
		var tint:Color=[TEAL,OXIDE,Color("b69739")][i]
		f.paint(SHELL,.48,.33)
		f.bevel(p,Vector3(.283,.343,.068))
		f.paint(STEEL,.37,.8)
		f.rod(p+Z*.031,p+Z*.059,.101,.093,16)
		f.paint(tint,.49,.1)
		f.rod(p+Z*.057,p+Z*.079,.08,-1.,16)
		f.paint(INK,.56,.13)
		f.rod(p+Z*.077,p+Z*.094,.051,-1.,14)
		f.paint(STEEL,.32,.84)
		f.rod(p+Z*.092,p+Z*.141,.038,.033,10)
		f.paint(tint,.46,.19)
		f.box(p+Vector3(0,.135,.037),Vector3(.209,.031,.009))
		if i==2:continue
		f.paint(STEEL,.35,.77)
		f.rod(p+Z*.118,p+Vector3(0,-.343,.118),.026,-1.,10)
		f.rod(p+Vector3(0,-.135,.118),p+Vector3(0,-.307,.118),.042,-1.,12)
		f.paint(Color("95bdbe"),.26,.08)
		f.rod(p+Vector3(0,-.156,.118),p+Vector3(0,-.292,.118),.044,-1.,12)
		f.paint(INK,.6)
		for j in 5:f.box(p+Vector3(0,-.176-.024*j,.163),Vector3(.038,.006,.005))
		f.paint(tint,.44,.16)
		f.rod(p+Vector3(0,-.356,.118),p+Vector3(0,-.31,.118),.051,-1.,12)
	# Docked handheld scanner and a slack return cable, clear of the
	# horizontal rail. The ferrules sit on the ends of the same path.
	f.paint(SHELL,.42,.32)
	f.bevel(Vector3(1.287,1.508,.103),Vector3(.433,.713,.068))
	f.paint(INK,.54,.08)
	f.bevel(Vector3(1.287,1.582,.147),Vector3(.291,.487,.079))
	f.pipe([Vector3(.723,1.638,.218),Vector3(.723,1.493,.246),
		Vector3(.692,1.113,.239),Vector3(.713,.933,.205),Vector3(.77,.832,.183),
		Vector3(.858,.769,.168),Vector3(.996,.752,.161),Vector3(1.128,.777,.169),
		Vector3(1.22,.866,.196),Vector3(1.264,.992,.222),Vector3(1.287,1.256,.235)],.016,7)
	f.paint(TEAL,.54,.1)
	f.rod(Vector3(1.287,1.224,.231),Vector3(1.287,1.624,.231),.045,.061,12)
	f.paint(STEEL,.4,.74)
	f.rod(Vector3(1.287,1.219,.231),Vector3(1.287,1.271,.231),.054,-1.,12)
	f.bevel(Vector3(1.287,1.433,.195),Vector3(.228,.061,.179))
	f.paint(SAND,.41,.13)
	f.bevel(Vector3(1.287,1.68,.214),Vector3(.209,.189,.144),Basis.IDENTITY,.044)
	f.paint(INK,.37,.22)
	f.bevel(Vector3(1.287,1.687,.283),Vector3(.134,.091,.012))
	f.paint(GREEN,.32,.08,.83)
	f.box(Vector3(1.287,1.692,.291),Vector3(.092,.018,.006))

static func _medical(root:Node3D):
	var f:=F.new()
	_headwall(f)
	_monitor(f,Transform3D(Basis(Y,-PI*.5),Vector3(-1.46,5.6,11.5)),1.,.6,3)
	f.at=Transform3D(Basis.IDENTITY,Vector3(-3.6,4.,9.))
	# An overhead rail and two telescoping sleeves support the imported
	# luminous scanner. Keep the lower lens and ceiling strip exposed.
	f.paint(SHELL,.4,.33)
	f.bevel(Y*2.713,Vector3(1.309,.148,.586))
	f.paint(INK,.54,.15)
	f.bevel(Y*2.534,Vector3(1.266,.104,.531))
	f.paint(Color("a8eaff"),.32,.08,.99)
	f.box(Y*2.481,Vector3(1.114,.014,.338))
	for s in [-1.,1.]:
		f.paint(SAND,.47,.17)
		f.bevel(Vector3(s*.614,2.601,0),Vector3(.092,.266,.556))
		f.paint(SHELL,.44,.36)
		f.bevel(Vector3(s*.464,3.127,0),Vector3(.185,.087,2.24))
		f.paint(STEEL,.35,.81)
		f.rod(Vector3(s*.464,2.766,0),Vector3(s*.464,3.113,0),.047,-1.,12)
		f.rod(Vector3(s*.464,2.784,0),Vector3(s*.464,2.902,0),.074,-1.,12)
		f.bevel(Vector3(s*.464,3.07,0),Vector3(.21,.102,.357))
		f.paint(TEAL,.46,.11)
		f.bevel(Vector3(s*.454,.431,0),Vector3(.053,.486,1.996))
		for z in [-.567,.567]:
			f.paint(STEEL,.34,.78)
			f.rod(Vector3(.488*s,.582,z),Vector3(.488*s,.963,z),.022,-1.,8)
			f.rod(Vector3(.473*s,.582,z),Vector3(.504*s,.582,z),.058,-1.,12)
		f.rod(Vector3(s*.488,.963,-.579),Vector3(s*.488,.963,.579),.024,-1.,10)
		f.paint(SAND,.52)
		f.rod(Vector3(s*.488,.963,-.414),Vector3(s*.488,.963,.414),.033,-1.,10)
	f.paint(INK,.5,.19)
	f.bevel(Y*.089,Vector3(.94,.176,2.133))
	f.bevel(Vector3(0,.441,-1.051),Vector3(.693,.28,.049))
	Print.display(f,12,Vector3(0,.441,-1.078),.604,.214,Basis(Y,PI))
	_pad(f,Y*.848,Vector3(.864,.072,1.952),Color("85a9aa"),.092)
	Cloth.make(f,Cloth.PILLOW,Vector3(.032,.879,.703),Vector3(.626,.168,.389),SAND,1.77,Basis(Y,.092))
	# Folded patient drape, with the leading edge tucked back at the foot.
	Cloth.make(f,Cloth.MAT,Vector3(-.014,.882,-.697),Vector3(.661,.036,.321),
		Color("5d8a87"),.14,Basis(Y,-.058))
	Cloth.make(f,Cloth.MAT,Vector3(-.021,.907,-.696),Vector3(.624,.036,.307),
		Color("68938d"),.64,Basis(Y,-.027))
	# Service doors and recessed release under the bed rails.
	for side in [-1.,1.]:
		for j in 2:
			var p:=Vector3(.482*side,.437,(j-.5)*.928)
			f.paint(INK,.52,.21)
			f.bevel(p,Vector3(.018,.379,.818))
			f.paint(Color("427077"),.57,.13)
			f.bevel(p+X*side*.013,Vector3(.015,.356,.792))
			f.paint(INK,.55,.07)
			f.bevel(p+Vector3(.023*side,.026,0),Vector3(.018,.106,.284))
			f.paint(STEEL,.41,.62)
			f.bevel(p+Vector3(.036*side,.053,0),Vector3(.024,.034,.244))
	# Three supply bays on the outboard bulkhead.
	for i in 3:
		f.at=Transform3D(Basis(Y,.5*PI),Vector3(-4.6,4.,4.15+.85*i))
		f.paint(INK,.54,.19)
		f.bevel(Vector3(0,1.091,.009),Vector3(.831,2.148,.044))
		f.paint(SAND,.48,.18)
		f.bevel(Vector3(0,1.451,.037),Vector3(.784,1.373,.038))
		for j in 2:
			f.bevel(Vector3(0,.235+j*.352,.037),Vector3(.784,.318,.038))
		Hardware.pull(f,Vector3(.277,1.277,.063),.303,.017)
		f.paint(TEAL,.38,.11)
		f.bevel(Vector3(-.123,1.64,.062),Vector3(.362,.367,.016))
		f.paint(SAND,.55)
		f.box(Vector3(-.123,1.64,.073),Vector3(.246,.077,.009))
		f.box(Vector3(-.123,1.64,.074),Vector3(.077,.246,.009))
	var cot:=f.place(root,"MedicalStation",W.lit([],{"wear":.08,"grime":.065}),23.,true)
	Task.mount(root,cot.material_override,Vector3(-3.104,6.231,9.647),Vector3(-3.66,4.892,9.),
		Color("bde4ff"),1.31,3.16,46.,.065,Color("8bb4aa"),1.32,Y,true)

static func _desk_lamp(f:F):
	var foot:=Vector3(-.694,.026,-.172)
	f.paint(INK,.56,.27)
	f.rod(foot,foot+Y*.031,.105,.093,18)
	f.paint(BRASS,.41,.71)
	f.rod(foot+Y*.031,foot+Y*.116,.034,.024,12)
	var joints:=[foot+Y*.113,Vector3(-.838,.308,-.132),Vector3(-.663,.371,-.037)]
	for i in 3:
		var q:Vector3=joints[i]
		f.paint(SHELL,.43,.43)
		f.rod(q-Z*.033,q+Z*.033,.042,-1.,12)
		f.paint(BRASS,.36,.74)
		f.rod(q+Z*.032,q+Z*.043,.022,.017,10)
		if i<2:
			for s in [-1.,1.]:
				var z:=Vector3(0,0,.019*s)
				f.rod(q+z,joints[i+1]+z,.01,-1.,8)
	f.paint(INK,.63,.04)
	f.pipe([foot+Y*.044,Vector3(-.531,.034,-.226),Vector3(-.364,.034,-.232),
		Vector3(-.343,.035,-.319)],.006,6)
	f.rod(Vector3(-.343,.024,-.319),Vector3(-.343,.042,-.319),.021,-1.,10)
	var lamp:Vector3=joints.back()
	var dir:=Vector3(.373,-1.,.095).normalized()
	f.paint(INK,.5,.11)
	f.rod(lamp,lamp+dir*.064,.029,.04,14)
	f.paint(Color("985334"),.43,.24)
	f.rod(lamp+dir*.062,lamp+dir*.165,.052,.117,24)
	f.paint(BRASS,.38,.68)
	f.rod(lamp+dir*.164,lamp+dir*.178,.121,-1.,24)
	f.paint(Color("ffdbab"),.32,.08,1.41)
	f.rod(lamp+dir*.178,lamp+dir*.18,.109,-1.,22)

static func _desk_objects(f:F):
	_desk_lamp(f)
	# Keyboard on a stitched writing mat. The cable turns back into
	# a grommet at the wall rather than hanging off the front edge.
	var old:=f.at
	Cloth.make(f,Cloth.MAT,Vector3(.032,.026,.074),Vector3(.824,.009,.443),
		Color("43342d"),.41,Basis(Y,-.047))
	f.paint(INK,.57,.08)
	f.pipe([Vector3(.103,.038,-.035),Vector3(.104,.037,-.211),
		Vector3(.174,.037,-.269),Vector3(.246,.038,-.307)],.006,6)
	f.rod(Vector3(.246,.025,-.307),Vector3(.246,.043,-.307),.022,-1.,10)
	f.at=old*Transform3D(Basis(Y,-.065),Vector3(.021,.034,.109))
	f.paint(INK,.52,.12)
	f.bevel(Y*.016,Vector3(.632,.034,.265))
	for j in 4:
		for i in 12:
			if j==3 and i in [3,4,5,6,7,8]:continue
			f.paint(OXIDE if i==0 or (j==2 and i==11) else (SHELL if i>9 or j==3 else Color("b9b69f")),.55,.07)
			var key:=Vector3((i-5.5)*.048+.004*j,.037,-.091+j*.055)
			f.bevel(key,Vector3(.043,.023,.046),Basis.IDENTITY,.006)
			if i in [4,7] and j==2:
				f.paint(INK,.65)
				f.box(key+Vector3(0,.012,.011),Vector3(.023,.002,.003))
	f.paint(STEEL,.44,.13)
	f.bevel(Vector3(.012,.037,.074),Vector3(.279,.023,.046))
	f.at=old
	_mug(f,Vector3(-.597,.027,.161),SAND)
	f.paint(Color("5b3822"),.67)
	f.ring(Vector3(-.494,.028,.091),Y,.057,.0026,24,4,.31,5.15)
	# Half-finished service record, hardback log and capped workshop pencil.
	f.at=old*Transform3D(Basis(Y,-.165),Vector3(.59,.026,.063))
	f.paint(Color("27403c"),.61)
	f.bevel(Y*.026,Vector3(.238,.052,.339))
	f.paint(Color("cab594"),.76)
	f.box(Vector3(.006,.026,.003),Vector3(.231,.039,.328))
	Print.face(f,21,Y*.053,.216,.307,Basis(X,-PI*.5))
	f.at=old*Transform3D(Basis(Y,.171),Vector3(.537,.079,.129))
	f.paint(SAND,.79)
	f.box(Vector3.ZERO,Vector3(.169,.003,.224))
	Print.face(f,28,Y*.002,.158,.22,Basis(X,-PI*.5))
	f.paint(OXIDE,.52,.14)
	f.rod(Vector3(-.063,.01,.091),Vector3(.046,.01,.003),.007,-1.,8)
	f.paint(BRASS,.37,.71)
	f.rod(Vector3(.046,.01,.003),Vector3(.071,.01,-.018),.007,.001,8)
	f.at=old

static func _captain(root:Node3D):
	var f:=F.new()
	var facing:=Basis(Y,-PI*.5)
	_monitor(f,Transform3D(facing,Vector3(5.11,5.5,-16.)),1.2,.7,8)
	_rack(f,Transform3D(facing,Vector3(5.22,5.432,-17.388)),1)
	_pinboard(f,Transform3D(facing,Vector3(5.22,5.607,-14.719)),[42,28,26])
	f.at=Transform3D(facing,Vector3(4.75,4.8,-16.))
	f.paint(Color("935e42"),.5,0.,0.,F.TIMBER)
	f.board(Vector3.ZERO,Vector3(1.637,.053,.743),Basis.IDENTITY,.008,.49)
	_desk_objects(f)
	f.paint(SHELL,.49,.31)
	for i in 3:
		f.bevel(Vector3(0,-.146-.233*i,.363),Vector3(1.506,.211,.034))
		f.paint(STEEL,.31,.78)
		f.bevel(Vector3(0,-.122-.233*i,.387),Vector3(.454,.034,.033))
		f.paint(SHELL,.49,.31)
	f.at=Transform3D(Basis.IDENTITY,Vector3(4.,4.,-21.5))
	f.paint(INK,.5,.23)
	f.bevel(Y*.071,Vector3(1.641,.142,2.143))
	_pad(f,Y*.498,Vector3(1.629,.112,2.106),SAND,.112)
	for s in [-1.,1.]:
		Cloth.make(f,Cloth.PILLOW,Vector3(.364*s,.55,-.746+.033*s),Vector3(.638,.194,.407),
			SAND,s*.92,Basis(Y,-.091*s))
	Cloth.make(f,Cloth.QUILT,Vector3(0,.547,.287),Vector3(1.546,.138,1.736),
		Color("3d545c"),1.972,Basis(Y,PI*.5))
	var study:=f.place(root,"CaptainQuarters",W.lit([[Vector3(4.76,4.994,-16.601),.919,Color("ffcf97"),.93],
		[Vector3(4.94,5.35,-17.388),.97,AMBER,.33]],{"wear":.11,"grime":.095}),24.,true)
	Task.mount(root,study.material_override,Vector3(4.741,4.992,-16.572),Vector3(4.619,4.827,-16.349),
		Color("ffce8d"),.285,1.12,59.,.021,Color("bf7745"),.686,Y,true)
	# Twin chart panes and a perimeter coaming on the navigation table.
	f=F.new()
	f.at=Transform3D(Basis.IDENTITY,Vector3(-3.3,4.,-18.5))
	f.paint(INK,.39,.27)
	f.bevel(Y*.984,Vector3(1.612,.039,1.612))
	for s in [-1.,1.]:
		f.paint(STEEL,.35,.75)
		f.bevel(Vector3(s*.763,.994,0),Vector3(.094,.068,1.624))
		f.bevel(Vector3(0,.994,s*.763),Vector3(1.462,.068,.094))
		f.paint(SHELL,.48,.24)
		for i in 4:
			f.bevel(Vector3(-.594+.396*i,.477,s*.809),Vector3(.364,.794,.037))
			f.bevel(Vector3(s*.809,.477,-.594+.396*i),Vector3(.037,.794,.364))
		Print.display(f,11 if s>0. else 7,Vector3(.349*s,1.006,0),1.366,.672,Basis(Y,PI*.5)*Basis(X,-PI*.5))
	f.place(root,"ChartTable",W.lit([]),22.,true)

static func fit(root:Node3D, loading = null, bake = null):
	_command_seat(root)
	_bridge_stations(root)
	if loading: await loading.step()
	_mess(root,bake)
	if loading: await loading.step()
	_bunks(root)
	if loading: await loading.step()
	_medical(root)
	if loading: await loading.step()
	_captain(root)
