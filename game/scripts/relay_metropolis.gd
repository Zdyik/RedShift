extends RefCounted
const DetailGrid=preload("res://scripts/relay_detail_grid.gd")
const Frontages=preload("res://scripts/relay_housefronts.gd")
## Full-width street walls on a metre grid. The central bay is owned by
## relay_housefronts, including the retractable panel and service ladder.
const F=preload("res://scripts/relay_forge.gd")
const Campaign=preload("res://scripts/relay_campaign.gd")
const Print=preload("res://scripts/prop_print.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CANVAS:=14 # Tight outdoor duck, separate from indoor wool.
const INK:=Color("212b31")
const STONE:=Color("cfc1a8")
const ZINC:=Color("667379")
const BRASS:=Color("b5874e")
const BULB:=Color("ffda95")
const PAINT:=[Color("87412f"),Color("693b32"),Color("c59e6d"),Color("375266"),Color("c7bca9"),Color("3e5554")]
const AWNING:=[Color("197566"),Color("b4392b"),Color("bc612c"),Color("176981"),Color("842f43"),Color("2c665b")]
const STORES:=[
	["CANAL GOODS","PANTRY","RIVERSIDE","ORGANICS"],
	["KILN COFFEE","COCOA","PASTRY","BEAN & LEAF"],
	["ORCHARD TEA","FLOWERS","FRUIT MARKET","THE APIARY"],
	["NORTH OPTICS","CAMERA","BLUE LAB","PRECISION"],
	["THE BAKERY","WHEAT","MILL HOUSE","RYE & SALT"],
	["DAILY PRESS","ATLAS","TYPESET","BOOKS"]
]
var cache:={}
var roofs:={}
var shops:={}
var f:F
var shapes:=[]
var modules:={}
var screens:={}
var terraces:={}

# Each cafe table, bentwood chair and sunshade is one instanced assembly.
# Keep the group within the side-shop span, clear of the central entrance.
func _terrace(kind:int):
	if terraces.has(kind):return
	f=F.new()
	shapes=[]
	var tea:=kind==2
	var shade:Color=Color("d9a64e") if tea else Color("506b60")
	var wood:=Color("975737")
	var hub:=Vector3(0,0,0)
	f.paint(INK,.42,.37)
	f.rod(hub,hub+Y*.089,.411,.331,16)
	f.rod(hub+Y*.078,hub+Y*.769,.115,.077,12)
	f.paint(wood,.38,.17,0.,23)
	f.rod(hub+Y*.738,hub+Y*.811,.773,-1.,24)
	f.paint(BRASS,.3,.61)
	f.ring(hub+Y*.776,Y,.771,.025,24,5)
	f.rod(Y*.811,Y*3.56,.061,-1.,10)
	# Two sides of the same cloth. Each stretcher terminates on a rib,
	# and the valance hangs from the edge instead of exposing the back.
	var cover:=[Vector2(1.956,2.813),Vector2(.636,3.346),Vector2(.048,3.488)]
	var skirt:=[Vector2(1.967,2.631),Vector2(1.956,2.813)]
	f.paint(shade,.69,0.,0.,CANVAS)
	for profile in [skirt,cover]:
		f.turned(hub,profile,12)
		f.turned(hub,profile,12,Basis.IDENTITY,true)
	f.paint(STONE,.66,0.,0.,CANVAS)
	f.turned(hub,[Vector2(1.97,2.63),Vector2(1.968,2.656)],12)
	f.paint(BRASS,.34,.88,0.,32)
	f.rod(Y*3.46,Y*3.603,.094,.078,8)
	f.rod(Y*2.142,Y*2.255,.108,.095,10)
	for i in 12:
		var axis:=Vector3(sin(i*TAU/12.),0,cos(i*TAU/12.))
		var end:=axis*1.946+Y*2.796
		f.paint(INK,.41,.14,0.,32)
		f.rod(Y*3.333+axis*.632,end,.015,.012,5,false)
		f.rod(Y*2.19,Y*3.097+axis*1.209,.018,-1.,5,false)
		f.paint(STONE,.62,0.,0.,CANVAS)
		f.rod(Y*3.359+axis*.63,Y*2.82+axis*1.955,.013,.014,5,false)
		f.paint(BRASS,.29,.74,0.,32)
		f.ball(end,Vector3(.034,.052,.034),6,4)
	for side in [-1.,1.]:
		var p:=Vector3(side*1.074,0,.13*side)
		f.paint(wood,.46,.08,0.,23)
		f.rod(p+Y*.429,p+Y*.517,.351,-1.,14)
		for s in [-1.,1.]:
			for j in [-1.,1.]:
				var v:=Vector3(s*.225,0,j*.211)
				f.paint(INK,.34,.51)
				f.rod(p+v*1.27,p+v+Y*.454,.031,.042,6)
			var back:Vector3=p+X*side*.267+Z*s*.217
			f.rod(back+Y*.44,back+Y*.97+X*side*.126,.034,-1.,6)
		# Curved chair backs and brass foot rails.
		f.paint(wood,.46,.04,0.,23)
		for j in 6:
			var a:float=side*(j-2.5)*.299
			var back:=p+Vector3(side*.374*cos(a),.868,.376*sin(a))
			f.box(back,Vector3(.056,.203,.113),Basis(Y,-side*a)*Basis(Z,-side*.136))
		f.paint(BRASS,.34,.68,0.,32)
		f.ring(p+Y*.39,Y,.329,.014,16,4)
		for j in [-1.,1.]:
			var foot:=p+Vector3(.266*j,.169,0.)
			f.rod(foot-Z*.248,foot+Z*.248,.013,-1.,5,false)
		# Recessed coffee, a glazed inner wall, handle roots, enamel saucer.
		var cup:=Vector3(side*.432,.812,.246*side)
		f.paint(STONE,.23,0.,0.,17)
		f.turned(cup,[Vector2(0,.006),Vector2(.081,0),Vector2(.12,.009),Vector2(.144,.024),
			Vector2(.142,.028),Vector2(.09,.012),Vector2(.002,.012)],24)
		f.turned(cup,[Vector2(.05,.012),Vector2(.05,.022),Vector2(.07,.043),Vector2(.087,.146),
			Vector2(.087,.159),Vector2(.082,.162),Vector2(.079,.156),Vector2(.076,.141)],28)
		f.ring(cup+X*.082+Y*.094,Z,.045,.009,20,6,1.13,5.12)
		f.paint(Color("301812"),.125,0.,0.,17)
		f.drink(cup+Y*.146,.0776,28)
		f.paint(Color("c8965e"),.21,0.,0.,17)
		f.ring(cup+Y*.145,Y,.073,.0039,20,4)
		f.paint(BRASS,.225,.71,0.,32)
		for h in [.051,.127]:f.ring(cup+Y*h,Y,.072+(h-.051)*.159,.0018,20,4)
		f.ring(cup+Y*.026,Y,.143,.0027,24,4)
		f.rod(cup+Vector3(.109,.032,-.107),cup+Vector3(.109,.027,.061),.005,-1.,6,false)
		f.ball(cup+Vector3(.109,.029,.085),Vector3(.019,.004,.03),10,5)
		for j in [-1.,1.]:
			f.rod(p+Vector3(side*.26,.464,j*.217),p+Vector3(side*.356,.832,j*.217),.018,-1.,7)
			f.rod(p+Vector3(side*.349,.887,j*.217),p+Vector3(side*.39,.887,j*.217),.017,-1.,8)
		f.ring(p+Y*.499,Y,.35,.009,22,4)
	# A ribbed bud vase and a spray of flowers on the cafe table.
	var vase:=Vector3(-.125,.812,.219)
	f.paint(Color("28695c"),.27,.01,0.,17)
	f.turned(vase,[Vector2(.059,0),Vector2(.091,.098),Vector2(.043,.217),Vector2(.056,.251)],12)
	for j in 5:
		var bud:=vase+Vector3(.123*cos(j*2.4),.387+.124*sin(j*1.41),.11*sin(j*2.4))
		f.paint(Color("426136"),.58,.0,0.,13)
		f.rod(vase+Y*.198,bud,.006,-1.,4,false)
		f.paint(Color("f7a050") if j%2 else Color("f4d5cd"),.75,.0,0.,13)
		for i in 5:
			var side:=Basis(Y,i*TAU/5.)
			f.ball(bud+side.z*.036,Vector3(.024,.021,.041),5,3,side)
	for data in [[Vector3(2.96,.88,1.29),.44],[Vector3(.14,1.97,.14),1.764],[Vector3(3.62,.398,3.62),2.896]]:
		var shape:=BoxShape3D.new()
		shape.size=data[0]
		shapes.append([shape,Transform3D(Basis.IDENTITY,Y*data[1])])
	terraces[kind]=[f.mesh(),shapes]

func _face(c:Vector3,w:float,angle:float,relief:float):
	var rot:=Basis(Y,angle)
	# Both halves of each tenant need a full opening. An independent
	# rounding here used to place every other pier through the merchandise.
	var n:=2*maxi(1,roundi(w/6.54)) if angle==0. else maxi(1,roundi(w/3.34))
	var pitch:=w/n
	for j in n:
		f.paint(STONE,.71,.1,0.,1)
		f.panel(c+rot.x*((j+.5)*pitch-w*.5),Vector2(pitch+.001,1.),rot)
	for j in n+1:
		var u:=pitch*j-w*.5
		var v:=c+rot.x*u
		var depth:=relief*(1. if j%3 else 1.24)
		var width:=.24 if j%3 else .504
		f.paint(STONE,.7,.1,0.,2)
		f.box(v+rot.z*(depth*.5-.029),Vector3(width,1.,depth+.06),rot)
		if j%3==0:
			f.paint(ZINC,.3,.57,0.,3)
			f.box(v+rot.z*(depth+.033),Vector3(.089,1.,.073),rot)
			# Two exposed folds sit against the solid pilaster. At the
			# outside edge each return goes 1 mm into the stone. No
			# hidden back, end caps or interior side walls to submit.
			for s in [-1.,1.]:
				var lip:Vector3=v+rot.x*(s*.184)+rot.z*(depth+.0205)
				for side in [-1.,1.]:
					f.panel(lip+rot.x*(side*.018),Vector2(.05608,1.),rot*Basis(Y,side*.874))

func _skin(dims:Vector2)->Mesh:
	if cache.has(dims):return cache[dims]
	f=F.new()
	var w:=dims.x*.5
	var d:=dims.y
	for s in [-1.,1.]:
		if w>8.7:_face(Vector3(s*(7.63+w)*.5,.5,.273),w-7.63,0.,.291)
		# Leave the two bridge thresholds physically clear.
		var az:float=s*PI*.5
		_face(Vector3(s*(w+.141),.5,-2.68),5.36,az,.148)
		_face(Vector3(s*(w+.141),.5,-(d+8.48)*.5),d-8.48,az,.148)
	_face(Vector3(0,.5,-d-.179),dims.x,PI,.176)
	cache[dims]=f.mesh()
	return cache[dims]

func _part(c:Color,p:Vector3,dims:Vector3,finish:=32,solid:=false,basis:=Basis.IDENTITY):
	var stock:=finish==32 and (c==BRASS or c==ZINC)
	f.paint(c,.34 if stock else .46,.83 if stock else .16,0.,finish)
	if solid and finish==32 and dims[dims.min_axis_index()]>.219 and dims[dims.max_axis_index()]<4.:
		f.bevel(p,dims,basis,.027)
	else:f.box(p,dims,basis)
	if solid:
		var shape:=BoxShape3D.new()
		shape.size=dims
		shapes.append([shape,Transform3D(basis,p)])

func _lit(p:Vector3,dims:Vector3):
	f.paint(BULB,.3,.4,.069,1)
	f.box(p,dims)

# A structural bay spans four storeys. Only its width is fitted to the
# frontage. Shelf heights always coincide with the actual floor slabs.
func _screen(kind:int):
	if screens.has(kind):return
	shapes=[]
	f=F.new()
	var chalk:=Color("e5e0cd")
	var copper:=Color("b66b45")
	var verdigris:=Color("418582")
	match kind:
		0:
			# A projecting masonry flue, a dark recessed slot and copper caps.
			_part(PAINT[0],Vector3(-3.89,7.6,.64),Vector3(2.1,15.2,1.13),3,true)
			_part(INK,Vector3(-3.89,7.6,1.212),Vector3(.86,15.18,.11))
			for x in [-4.47,-3.31]:
				_part(copper,Vector3(x,7.6,1.241),Vector3(.115,15.2,.31))
			for j in 4:
				var y:=j*3.8+3.52
				_part(INK,Vector3(.99,y,.748),Vector3(7.96,.29,1.12),32,true)
				_part(copper,Vector3(.99,y+.133,1.32),Vector3(7.99,.18,.14))
				_part(BRASS,Vector3(-3.89,y,1.223),Vector3(1.78,.31,.418))
		1:
			# Riveted transfer girder and a pair of slender steel diagonals.
			for s in [-1.,1.]:
				_part(INK,Vector3(4.64*s,7.6,.772),Vector3(.66,15.2,1.09),32,true)
				_part(copper,Vector3(4.64*s,7.6,1.321),Vector3(.333,15.17,.14))
				_part(ZINC,Vector3(0,7.6,.92+s*.177),Vector3(.35,17.41,.302),32,false,Basis(Z,s*.544))
			_part(INK,Vector3(0,7.6,.69),Vector3(9.92,1.54,1.05),32,true)
			for j in [-1.,0.,1.]:
				_part(copper,Vector3(0,7.6+j*.54,1.253),Vector3(9.98,.116,.338))
		2:
			# Champagne bronze fluting climbs a stepped pair of stone fins.
			for s in [-1.,1.]:
				var x:float=s*4.16
				_part(STONE,Vector3(x,7.6,.688),Vector3(1.54,15.2,1.19),4,true)
				_part(PAINT[2],Vector3(x,7.6,1.368),Vector3(.93,15.2,.542),4)
				_part(BRASS,Vector3(x,7.6,1.654),Vector3(.556,15.2,.217))
				_lit(Vector3(x,7.6,1.79),Vector3(.104,14.91,.065))
				for j in [-1.,1.]:
					_part(BRASS,Vector3(x+j*.626,7.6,1.291),Vector3(.107,15.2,.212))
			# Cast sunburst over the spandrel, picked out by narrow drip rails.
			_part(Color("584334"),Vector3(0,7.56,.55),Vector3(7.43,.96,.726))
			for s in [-1.,1.]:
				_part(BRASS,Vector3(0,7.56+s*.49,.957),Vector3(7.42,.163,.22))
				_part(STONE,Vector3(0,7.56+s*.622,.853),Vector3(7.4,.148,.31),4)
			for i in range(-3,4):
				var bar:=1.79-absf(i)*.19
				_part(BRASS,Vector3(i*.59,7.79,1.),Vector3(.242,bar,.243),32,false,Basis(Z,-i*.196))
		3:
			# Staggered white solar shelves with a blue-grey folded soffit.
			for j in 4:
				var depth:float=[1.01,1.48,1.98,1.48][j]
				var y:=j*3.8+3.36
				_part(PAINT[3],Vector3(0,y,.19+depth*.5),Vector3(9.99,.61,depth),32,true)
				_part(chalk,Vector3(0,y+.177,.291+depth),Vector3(9.997,.47,.39),4)
				_part(ZINC,Vector3(0,y-.197,.255+depth),Vector3(9.99,.131,.17))
			for x in [-2.11,1.31]:
				_part(Color("6f979f"),Vector3(x,7.6,.746),Vector3(.247,15.2,1.07),32,false,Basis(Y,.467))
		4:
			# Offset double-height loggias, with a deep reveal in warm timber.
			for j in 2:
				var y:=3.8+j*7.6
				var s:=1.-j*2.
				_part(chalk,Vector3(s*3.57,y,.834),Vector3(2.72,7.6,1.471),4,true)
				_part(STONE,Vector3(-s*4.52,y,.69),Vector3(.872,7.6,1.129),4,true)
				_part(chalk,Vector3(0,y+3.13,.8),Vector3(9.99,1.296,1.453),4,true)
				_part(Color("89482c"),Vector3(-s*.9,y+2.404,.851),Vector3(6.21,.19,1.32),23)
				for i in 3:
					_part(copper,Vector3(s*(1.37+i*.32),y-.52,.951),Vector3(.13,5.88,1.27))
		5:
			# Patinated iron folded into a two-storey diamond truss.
			for s in [-1.,1.]:
				_part(verdigris,Vector3(4.72*s,7.6,.7),Vector3(.53,15.2,1.096),32,true)
				for j in [-1.,1.]:
					var rot:=Basis(Z,s*j*.552)
					var p:=Vector3(s*2.34,7.6+j*3.8,.845)
					_part(PAINT[5],p,Vector3(.7,8.89,.612),32,false,rot)
					_part(verdigris,p+Z*.32,Vector3(.386,8.867,.198),32,false,rot)
				_part(BRASS,Vector3(s*4.6,7.6,1.21),Vector3(.77,.87,.46))
			_part(INK,Vector3(0,.36,.692),Vector3(9.96,.71,.963),32,true)
			_part(BRASS,Vector3(0,.715,1.076),Vector3(9.93,.149,.39))
			_part(verdigris,Vector3(0,.45,1.186),Vector3(1.19,.87,.153))
	_connections(kind)
	screens[kind]=[f.mesh(),shapes]

# Use the host screen's existing four-storey instance. These assemblies
# sit on the solid piers and shelves, not in front of operable glazing.
func _connections(kind:int):
	match kind:
		0:
			for i in 4:
				var plate:=Vector3(-3.89,1.724+3.8*i,1.27)
				_register(plate,.78,.427,i)
				_part(ZINC,plate+Y*.293+Z*.141,Vector3(1.14,.094,.47),32,false,Basis(X,.21))
		1:
			for s in [-1.,1.]:
				var p:=Vector3(s*4.616,7.6,1.484)
				_part(ZINC,p,Vector3(.72,1.636,.122))
				for i in [-1.,1.]:
					_part(BRASS,p+Y*(.54*i)+Z*.079,Vector3(.536,.211,.092))
				for j in [-1.,1.]:
					_register(Vector3(s*2.83,7.6+.266*j,1.261),1.517,.389,int(j*s))
		2:
			for s in [-1.,1.]:
				for j in [3.65,11.25]:
					var neck:=Vector3(s*4.16,j,1.587)
					_part(INK,neck,Vector3(1.134,.27,.407))
					_part(BRASS,neck+Z*.208,Vector3(1.373,.131,.107))
		3:
			for i in 4:
				var depth:float=[1.01,1.48,1.98,1.48][i]
				var y:=3.36+3.8*i
				for s in [-1.,1.]:
					var end:=Vector3(s*4.18,y-.30,depth-.01)
					var start:=Vector3(s*4.18,y-.883,.302)
					_part(ZINC,start+Y*.249,Vector3(.181,.76,.32))
					f.paint(INK,.39,.6,0.,32)
					f.rod(start,end,.067,-1.,5,false)
					_part(ZINC,end,Vector3(.26,.296,.371))
				_register(Vector3(-.4,y+.17,.49+depth),1.82,.388,i)
		4:
			for i in 2:
				var y:=6.93+i*7.6
				for s in [-1.,1.]:
					var x:float=s*3.734
					_register(Vector3(x,y,1.538),1.52,.78,i+int(s))
					_part(BRASS,Vector3(x,y+.51,1.69),Vector3(1.753,.103,.498))
		5:
			for s in [-1.,1.]:
				var shoe:=Vector3(s*4.61,7.6,1.489)
				for i in [-1.,1.]:
					_part(INK,shoe+X*(i*.218),Vector3(.081,.74,.122))
					for j in [-1.,1.]:
						_part(ZINC,shoe+Vector3(i*.218,j*.246,.08),Vector3(.132,.132,.074))
				_register(Vector3(s*2.02,.336,1.186),1.664,.541,int(s))

func _register(centre:Vector3,width:float,height:float,variant:int):
	_part(INK,centre,Vector3(width+.093,height+.078,.113))
	f.paint(STONE if variant%2 else ZINC,.48,.51,0.,15)
	f.panel(centre+Z*.058,Vector2(width,height))
	_part(ZINC,centre+Vector3(0.,height*.5+.041,.092),Vector3(width+.12,.073,.209),32,false,Basis(X,.14))

# The centre has the address, retractable window and ladder. On the sides
# the bridge reaches z=-8.48. Keep both corridors clear to the roof.
func _wings(d:Dictionary)->Array:
	var out:=[]
	var half_width:float=d.size.x*.5
	var wing:=half_width-7.68
	var run:float=d.size.y-8.61
	var bays:=maxi(1,roundi(wing/11.))
	var sides:=maxi(1,roundi(run/17.))
	for s in [-1.,1.]:
		if wing>3.8 and not (d.style==1 and s>0. and d.size.x>=30.):
			var pitch:=wing/bays
			for i in bays:
				var p:=Vector3(s*(7.68+pitch*(i+.5)),0,0)
				# Leave the landmark's glulam trusses in front of the screen.
				var depth:=.63 if d.landmark else 1.
				out.append(Transform3D(Basis.IDENTITY.scaled(Vector3(pitch*.1,1.,depth)),p))
		for j in sides:
			var p:=Vector3(half_width*s,0,-8.61-run*(j+.5)/sides)
			out.append(Transform3D(Basis(Y,s*PI*.5).scaled_local(Vector3(run*.1/sides,1.,.56)),p))
	return out

# Illustrated house labels for grocers, roasters, tea merchants and bakers.
# Opticians and bookshops retain the existing catalogue on both packages.
const PROVISIONS:=[[0,1,2,3,4,5,6,7,8],[2,7,1,5,8],[1,0,4,8],[],[5,7,8,2,4],[]]

func _sleeve(p:Vector3,size:float,cell:int,round_can:bool):
	# Each label uses its own [0,1] chart, even on the curved tins. Keep
	# the end seam inside the tin's rolled beads and off the carton lids.
	var tag:=Vector2(982.,cell)
	var span:=minf(.184,size-.048) if round_can else minf(.149,size-.055)
	var centre:=p+Y*(size*(.5 if round_can else .455))
	f.paint(Color.WHITE,.63)
	if not round_can:
		f.pivot=tag
		f.panel(centre+Z*.0714,Vector2(.148,span),Basis.IDENTITY,0)
		f.pivot=Vector2.INF
		return
	var start:=f._pos.size()
	for i in 13:
		var u:=float(i)/12.
		var angle:=(u-.5)*span/.083
		var axis:=Vector3(sin(angle),0,cos(angle))
		var mid:=centre+axis*.083
		f._v(mid-Y*span*.5,axis,Vector2(u,1.),tag)
		f._v(mid+Y*span*.5,axis,Vector2(u,0.),tag)
		if i>0:
			var k:=start+2*i
			f._idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))

# Shallow display cases sit within the existing stone reveal. They never
# occupy the doorway. Use real shelves around a recessed timber back.
func _display(kind:int,x:float):
	var frame:=Color("694332") if kind%2 else INK
	var accent:Color=AWNING[kind]
	var base:=Vector3(x,.42,.265)
	_part(frame,base+Y*.68,Vector3(2.55,1.36,.041),23)
	for j in [-1.,1.]:
		_part(BRASS,base+Vector3(1.248*j,.68,.099),Vector3(.031,1.36,.231))
	for row in 3:
		var level:=base+Y*(row*.449)
		_part(frame,level+Z*.097,Vector3(2.54,.042,.247),23)
		_part(BRASS,level+Z*.224,Vector3(2.54,.013,.014))
		_lit(level+Vector3(0,.418,.152),Vector3(2.42,.013,.041))
		for j in 9:
			if (kind*3+j+row*4)%11==0:continue
			var size:=.19+.029*((j/2*3+kind+row*2)%5)
			var p:=level+Vector3((j-4)*.268,.022,.117+.009*sin(j*3.76+row))
			var tint:Color=[accent,STONE,Color("c29b6d"),Color("324250")][(j/3+row+kind)%4]
			var range_:Array=PROVISIONS[kind]
			var cell:int=-1 if range_.is_empty() else range_[(j+3*row+2*kind)%range_.size()]
			# Recessed closures and a wrapped front at eye level.
			if (row+kind)%3==1:
				f.paint(tint,.41,.04,0.,16)
				f.rod(p,p+Y*size,.081,-1.,18)
				f.paint(BRASS,.38,.8,0.,32)
				f.rod(p+Y*size,p+Y*(size+.018),.085,.084,18)
				for edge in [.005,size-.007]:
					f.rod(p+Y*edge,p+Y*(edge+.006),.082,-1.,18,false)
				if cell>=0:_sleeve(p,size,cell,true)
				else:Print.wrap(f,8+(kind+j/3+row)%7,p+Y*.023,.083,size-.048,2.31,-1.,12)
			else:
				f.paint(tint,.58,.0,0.,16)
				f.bevel(p+Y*size*.5,Vector3(.182,size,.141),Basis.IDENTITY,.007)
				f.paint(accent.darkened(.38),.56,.0,0.,13)
				f.box(p+Y*(size-.016),Vector3(.185,.026,.144))
				f.box(p+Y*.009,Vector3(.185,.009,.144))
				if cell>=0:_sleeve(p,size,cell,false)
				else:Print.face(f,15+(kind+j/3+row)%6,p+Vector3(0,size*.452,.0714),.148,size*.717)
	_part(frame,base+Vector3(0,1.345,.093),Vector3(2.54,.065,.236),23)

# Portrait of a trade in each second window. The campaign print above
# sits inside its own stepped light box, independent of the live glass.
const WINDOW_ART:=[5,8,4,1,10,7]
func _counter(kind:int,x:float):
	var frame:=Vector3(x,1.838,.369)
	_part(INK,frame,Vector3(2.289,1.168,.171))
	_part(BRASS,frame+Z*.081,Vector3(2.181,1.109,.034))
	_part(INK,frame+Z*.106,Vector3(2.131,1.065,.024))
	for s in [-1.,1.]:
		_part(BRASS,frame+Vector3(s*.794,.637,0),Vector3(.024,.192,.031))
		_part(INK,Vector3(x+s*1.22,.803,.342),Vector3(.07,.822,.176))
	_part(Color("6c3826"),Vector3(x,.592,.358),Vector3(2.487,.36,.244),23)
	_part(INK,Vector3(x,1.053,.299),Vector3(2.449,.529,.041),23)
	_part(STONE,Vector3(x,.787,.41),Vector3(2.545,.073,.304),27)
	_lit(Vector3(x,1.235,.42),Vector3(2.27,.033,.137))
	for j in 6:
		var p:=Vector3(x+(j-2.5)*.393,.828,.41)
		match kind:
			1,4:
				# Glazed serving plates and scored, golden brown loaves.
				f.paint(STONE,.38,.03,0.,32)
				f.rod(p,p+Y*.027,.132,.17,10)
				f.paint(Color("d39249") if j%3 else Color("995326"),.76,0.,0.,8)
				f.ball(p+Y*.1,Vector3(.158,.124+.016*sin(3.79*j),.116),14,7)
				f.paint(Color("f9ca7a"),.79,0.,0.,8)
				for m in [-1.,0.,1.]:
					f.rod(p+Vector3(.05*m,.196,-.047),p+Vector3(.05*m+.024,.151,.093),.013,-1.,4,false)
			0,2:
				f.paint(Color("f6b75a") if (j+kind)%2 else Color("c5532b"),.59,.01,0.,8)
				for dx in [-.088,.088]:f.ball(p+Vector3(dx,.091,0.),Vector3(.091,.089,.091),12,7)
				f.ball(p+Y*.239,Vector3(.097,.102,.097),14,8)
				f.paint(INK,.64)
				f.rod(p+Y*.331,p+Y*.368+X*.009,.006,.004,6)
				f.paint(Color("547336"),.59,0.,0.,13)
				f.ball(p+Y*.347-X*.037,Vector3(.048,.007,.022),8,4,Basis(Z,-.32))
				_part(Color("6d462d"),p+Vector3(0,.043,.115),Vector3(.382,.079,.036),23)
			3:
				_part(INK,p+Y*.12,Vector3(.31,.216,.139))
				f.paint(ZINC,.37,.62,0.,32)
				f.rod(p+Y*.12,p+Y*.12+Z*.155,.096,-1.,10)
				f.paint(BRASS,.37,.65,0.,32)
				f.ring(p+Y*.12+Z*.157,Z,.083,.009,10,3)
				f.paint(INK,.16,.07,0.,6)
				f.rod(p+Y*.12+Z*.154,p+Y*.12+Z*.161,.074,-1.,24)
				f.ball(p+Y*.12+Z*.161,Vector3(.064,.064,.014),20,8)
				f.paint(INK,.46,.23,0.,32)
				for k in 3:f.ring(p+Y*.12+Z*(.084+.023*k),Z,.096,.006,18,4)
				f.bevel(p+Vector3(.114,.122,.071),Vector3(.067,.196,.054),Basis.IDENTITY,.014)
				f.paint(ZINC,.38,.67,0.,32)
				f.rod(p+Vector3(.094,.222,0),p+Vector3(.094,.247,0),.023,-1.,12)
				f.bevel(p+Vector3(-.019,.231,0),Vector3(.081,.029,.116),Basis.IDENTITY,.005)
				Print.face(f,60,p+Vector3(-.117,.189,.071),.06,.039)
			_:
				for i in 4:
					var height:=.19+.13*absf(sin(j*5.7+i))
					var spine:=p+Vector3((i-1.5)*.073,height*.5,0)
					Print.volume(f,spine,.067,height,.161,PAINT[(j+i)%6],j+i)

# A double shop bay, hung from the stone transom with diagonal tie rods.
func _shop(kind:int):
	if shops.has(kind):return
	shapes=[]
	f=F.new()
	var loft:=kind<2
	var paint:Color=AWNING[kind]
	var trim:=BRASS if kind in [0,2,5] else ZINC
	var front:=2.573 if loft else 2.291
	for s in [-1.,1.]:
		var x:float=s*1.637
		_part(INK,Vector3(x,.19,.317),Vector3(3.17,.379,.37))
		_register(Vector3(x,.178,.51),1.03,.25,kind)
		for end in [-1.,1.]:
			f.paint(STONE,.66,.07,0.,4)
			f.bevel(Vector3(x+end*1.048,.185,.525),Vector3(.932,.274,.064),Basis.IDENTITY,.014)
		_part(trim,Vector3(x,.38,.49),Vector3(3.16,.071,.104))
		if s==(-1. if kind%2 else 1.):_display(kind,x)
		else:_counter(kind,x)
		# Store glass gets a stepped reveal and a transom independent of
		# the loading state of the rooms behind it.
		for edge_x in [-1.,1.]:
			_part(trim,Vector3(x+edge_x*1.362,1.738,.402),Vector3(.066,2.647,.202))
		_part(INK,Vector3(x,2.617,.374),Vector3(2.742,.133,.173))
		_part(trim,Vector3(x,2.549,.456),Vector3(2.732,.032,.044))
		for n in range(-2,3):
			_part(trim,Vector3(x+n*.476,2.879,.398),Vector3(.037,.427,.066))
		var rot:=Basis(X,.274 if loft else .18)
		var mid:=Vector3(x,3.236,(front+.39)*.5)
		_part(paint,mid,Vector3(3.123,.111,front-.29),CANVAS if loft or kind in [2,4] else 32,false,rot)
		var edge:=mid+rot.z*(front-.29)*.5
		_part(paint,edge,Vector3(3.16,.486,.108),CANVAS)
		_part(trim,edge+Y*.243,Vector3(3.18,.035,.138))
		_lit(edge-Y*.237,Vector3(3.039,.035,.12))
		for j in [-1.,1.]:
			var offset:=Vector3(j*1.197,0,0)
			f.paint(INK)
			var bracket:=Vector3(x,3.716,.38)+offset
			f.rod(bracket,edge+offset,.026,-1.,8)
			f.paint(trim,.37,.69,0.,32)
			f.bevel(bracket,Vector3(.184,.267,.166),Basis.IDENTITY,.02)
			for u in [-1.,1.]:
				var lug:Vector3=bracket+Y*.091*u+Z*.079
				f.rod(lug,lug+Z*.024,.018,-1.,6)
			f.rod(edge+offset-X*.08,edge+offset+X*.08,.062,-1.,10)
		if loft or kind in [2,4]:
			for j in range(-3,4):
				_part(STONE,mid+rot.y*.057+X*j*.411,Vector3(.146,.012,front-.31),CANVAS,false,rot)
				_part(STONE,edge+Z*.059+X*j*.411,Vector3(.146,.441,.018),CANVAS)
		else:
			for j in 4:
				_part(trim,mid+X*(j-1.5)*.778-rot.y*.087,Vector3(.064,.14,front-.36))
	for x in [-3.24,0.,3.24]:
		_part(INK,Vector3(x,1.86,.462),Vector3(.349,3.71,.389),32,true)
		for y in [.32,3.41]:
			_part(trim,Vector3(x,y,.492),Vector3(.46,.211,.469))
			_part(STONE,Vector3(x,y+.147,.492),Vector3(.51,.091,.503),4)
		_part(trim,Vector3(x,1.94,.661),Vector3(.079,2.86,.077))
		_part(INK,Vector3(x,2.081,.74),Vector3(.248,.761,.23))
		_lit(Vector3(x,2.081,.861),Vector3(.149,.618,.04))
	# A hanging enamel blade and a backlit fascia serve the side shops.
	_part(INK,Vector3(0.,4.18,.581),Vector3(6.4,.77,.647),32,true)
	_part(paint,Vector3(0.,4.18,.912),Vector3(6.27,.666,.047),9)
	# Serviced from the street. The folded end catches, clips and cable
	# loops share the existing storefront draw, including the far bays.
	for side:float in [-1.,1.]:
		var end:=Vector3(side*3.064,4.18,.946)
		f.paint(trim,.48,.56,0.,32)
		f.box(end,Vector3(.062,.634,.033))
		for y:float in [-.248,.248]:
			f.rod(end+Y*y,end+Y*y+Z*.034,.024,-1.,6)
		f.box(Vector3(.0,4.18+side*.313,.947),Vector3(6.071,.035,.054))
	if kind in [0,3,5]:
		var feed:=Vector3(2.93,4.46,.954)
		f.paint(INK,.66,.02)
		f.pipe([feed,feed+Vector3(.024,-.156,.066),feed+Vector3(.129,-.206,.093),
			feed+Vector3(.275,-.22,.028),feed+Vector3(.318,-.077,-.218)],.018,5)
	# Rolled cornice with three gooseneck downlights.
	_part(trim,Vector3(0.,4.584,.71),Vector3(6.53,.102,.868))
	for x in [-2.33,0.,2.33]:
		var mount:=Vector3(x,4.63,.706)
		f.paint(INK,.42,.54,0.,32)
		f.pipe([mount,mount+Y*.264,mount+Vector3(0,.33,.634),mount+Vector3(0,.202,.834)],.031,6)
		var lens:=mount+Vector3(0,.172,.838)
		f.paint(trim,.36,.58,0.,32)
		f.rod(lens,lens-Y*.18,.074,.237,10,false)
		f.paint(BULB,.29,.01,1.51,1)
		f.rod(lens-Y*.18,lens-Y*.196,.214,.181,10)
	_lit(Vector3(0.,3.82,.931),Vector3(6.25,.041,.069))
	_part(BRASS,Vector3(2.68,5.83,1.85),Vector3(.157,.146,3.42))
	for z in [1.85,3.17]:
		_part(INK,Vector3(2.68,5.457,z),Vector3(.091,.75,.096))
	if kind in [0,3,4]:
		var centre:=Vector3(2.68,4.437,2.51)
		f.paint(BRASS,.36,.58,0.,32)
		f.rod(centre-X*.143,centre+X*.143,.943,-1.,24)
		f.paint(paint,.31,.02,0.,9)
		f.rod(centre-X*.153,centre+X*.153,.833,-1.,24)
		var lens:=CylinderShape3D.new()
		lens.radius=.943
		lens.height=.3
		shapes.append([lens,Transform3D(Basis(Z,PI*.5),centre)])
	else:
		_part(INK,Vector3(2.68,4.437,2.51),Vector3(.27,1.54,2.06),32,true)
		_part(paint,Vector3(2.68,4.437,2.51),Vector3(.306,1.393,1.906),9)
	for s in [-1.,1.]:
		f.paint(BULB,.36,.26,.69,1)
		var face:=Vector3(2.68+s*.191,4.437,2.51)
		f.ring(face,X,.413,.047,20,4)
		if kind in [0,2,4]:
			for i in 3:
				var dir:=Vector3(0.,cos((i-1)*.89),sin((i-1)*.89))
				f.rod(face-Y*.201,face-Y*.201+dir*.436,.024,.067,6)
		elif kind==1:
			f.ring(face+Z*.174,X,.077,.022,10,4)
			f.rod(face-Y*.163,face+Y*.054,.104,.182,12)
			f.box(face-Y*.194,Vector3(.042,.027,.434))
			for i in [-1.,1.]:
				f.rod(face+Vector3(0,.118,.055*i),face+Vector3(0,.223,.078*i),.019,.009,5)
		elif kind==3:
			f.ring(face,X,.225,.036,16,4)
			f.rod(face-X*.023,face+X*.023,.089,-1.,12)
		else:
			for i in 3:
				f.box(face+Vector3(0,-.172+i*.17,0),Vector3(.048,.066,.52-i*.086))
	var box:=BoxShape3D.new()
	box.size=Vector3(6.43,.442,front-.24)
	shapes.append([box,Transform3D(Basis(X,.274 if loft else .18),Vector3(0,3.236,(front+.39)*.5))])
	shops[kind]=[f.mesh(),shapes]

# The lower enclosure always occupies the same 22 x 12 m rectangle.
# A refitted block can keep its street elevation and have a different
# rooftop plant above it. Reuse the same six meshes and shape sets.
const REFITS := [[1,4],[0,3],[4,5],[2,4],[5,0],[1,3]]
func _plant(d:Dictionary)->int:
	var kind:int=d.style
	if d.landmark:return kind
	var batch:=posmod(roundi(d.x*.217)+roundi(d.z*.091)+d.n*7+d.deck*3,17)
	return kind if batch<9 else REFITS[kind][batch%2]

# Setbacks for the upper floors end on whole slabs. Vary the first bay
# instead of stretching the trim over a window or changing the shop level.
func _first_bay(d:Dictionary)->int:
	if d.landmark or d.n<10 or d.size.x<30.:return 2
	return 2+posmod(roundi(d.x*.317)+d.n+d.deck,3)

# On tall dual-aspect blocks, leave one unshaded window band on each
# front wing. Keep a continuous frame at the podium and the crown.
func _open_band(d:Dictionary,wing:Transform3D,start:int)->int:
	if d.landmark or d.size.x<30. or wing.origin.z<-.1:return -1
	var bays:=floori((d.n-start)*.25)
	if bays<4:return -1
	return start+4*(1+posmod(d.id+int(wing.origin.x>0.),bays-2))

func _roof(kind:int):
	if roofs.has(kind):return
	f=F.new()
	shapes=[]
	var facade:Color=PAINT[kind]
	var material:=3 if kind<2 else (4 if kind in [2,4] else 32)
	var count:int=[1,1,4,2,2,2][kind]
	var rise:=3.62 if kind!=2 else 3.91
	# The two recovery units land on isolation pads beside the 22 m
	# penthouse. The supply trunk enters its end wall above the plinth.
	# Dimensions match the service pads in relay_curtain.
	for s in [-1.,1.]:
		var base:Vector3=X*(s*12.27)
		var height:=1.16+.24*posmod(kind+int(s),3)
		_part(STONE,base+Y*.118,Vector3(2.58,.236,4.94),4,true)
		_part(INK,base+Y*(.232+height*.5),Vector3(2.24,height,4.58),32,true)
		_part(ZINC,base+Y*(height+.26),Vector3(2.36,.094,4.68))
		f.paint(ZINC,.42,.51,0.,15)
		for end in [-1.,1.]:
			f.panel(base+Vector3(0,height+.312,end*1.12),Vector2(2.08,2.09),Basis(X,-PI*.5))
			f.panel(base+Vector3(0,.23+height*.5,end*2.296),Vector2(2.,height*.83),Basis(Y,PI if end<0. else 0.))
		_part(ZINC,base+Vector3(-s*.983,height+.442,.52),Vector3(1.316,.471,1.144))
		_part(BRASS,base+Vector3(-s*1.209,height+.49,.52),Vector3(.081,.538,1.217))
	for j in count:
		var w:=22.-j*4.1
		var d:=12.-j*2.42
		var y:=rise*j
		_part(facade,Y*(y+rise*.5),Vector3(w,rise,d),material,true)
		for h in [rise-.43,rise-.149]:
			_part(INK,Y*(y+h),Vector3(w+.44,.16,d+.44))
		_part(STONE if kind!=3 else ZINC,Y*(y+rise-.036),Vector3(w+.68,.112,d+.68),4)
		for side in [-1.,1.]:
			var q:=Vector3(0,y+rise*.443,side*(d*.5+.08))
			_part(INK,q,Vector3(w-.73,rise-.99,.18),6)
			for i in int(w/1.27):
				var x:float=(i-(int(w/1.27)-1)*.5)*1.27
				_part(facade,q+X*x+Z*side*.11,Vector3(.23,rise-.57,.29),material)
				if kind==2:_lit(q+X*x+Z*side*.26,Vector3(.048,rise-.78,.028))
			for h in [-1.,0.,1.]:
				_part(ZINC,q+Y*h*.91+Z*side*.103,Vector3(w-.61,.082,.09))
			for k in 6:
				_part(INK,Vector3(side*w*.5,y+.73+k*.374,0),Vector3(.34,.22,d-.88))
	var h:=count*rise
	if kind==1:
		# An asymmetrical battery of flues above the foundry boiler room.
		for j in 3:
			var p:=Vector3(-7.3+4.25*j,h,-1.2)
			var rise_flue:=12.3-2.64*j
			_part(PAINT[1],p+Y*1.78,Vector3(3.82,3.56,3.82),3,true)
			f.paint(PAINT[0],.69,.08,0.,3)
			f.rod(p+Y*3.56,p+Y*rise_flue,1.42,.84,16)
			f.paint(INK,.39,.34)
			for dh in [.17,.63,1.87]:
				f.rod(p+Y*(rise_flue-dh),p+Y*(rise_flue-dh+.18),1.083,-1.,16)
			var flue:=CylinderShape3D.new()
			flue.radius=1.14
			flue.height=rise_flue-3.56
			shapes.append([flue,Transform3D(Basis.IDENTITY,p+Y*(rise_flue+3.56)*.5)])
		# A steel inspection bridge ties the three flue bases together.
		_part(INK,Vector3(-3.05,h+3.64,.87),Vector3(12.66,.24,1.29),32,true)
		for i in 9:
			_part(ZINC,Vector3(-9.25+1.55*i,h+4.28,1.47),Vector3(.089,1.22,.089))
		for dy in [4.19,4.88]:
			_part(ZINC,Vector3(-3.05,h+dy,1.47),Vector3(12.54,.095,.11))
		_part(PAINT[3],Vector3(6.48,h+1.08,-.89),Vector3(5.57,2.16,4.27),32,true)
		for j in 4:
			_part(INK,Vector3(6.48,h+.41+.469*j,1.28),Vector3(5.2,.21,.28))
	elif kind==0:
		# Timber rooftop cisterns and steel saddle frames.
		# This access bridge bears on the two saddle decks. The outer
		# railing leaves a clear passage for the regulator on the inside.
		_part(INK,Vector3(0,h+2.438,1.931),Vector3(7.56,.22,1.063),32,true)
		for i in 5:
			_part(ZINC,Vector3((i-2)*1.804,h+3.07,2.382),Vector3(.069,1.19,.073))
		for high in [2.972,3.601]:
			_part(ZINC,Vector3(0,h+high,2.382),Vector3(7.36,.061,.071))
		f.paint(BRASS,.43,.66,0.,32)
		f.rod(Vector3(-5.79,h+.48,.33),Vector3(5.79,h+.48,.33),.176,-1.,7)
		for i in [-1.,0.,1.]:
			_part(INK,Vector3(3.76*i,h+.23,.33),Vector3(.244,.458,.584))
		for s in [-1.,1.]:
			var p:=Vector3(s*5.72,h,0)
			for x in [-1.,1.]:
				for z in [-1.,1.]:
					_part(INK,p+Vector3(x*1.3,1.21,z*1.3),Vector3(.172,2.42,.172),32,true)
					_part(ZINC,p+Vector3(0,1.277,z*1.3),Vector3(.11,3.49,.121),32,false,Basis(Z,x*.844))
			_part(INK,p+Y*2.423,Vector3(4.33,.26,4.33),32,true)
			f.paint(Color("855034"),.72,.034,0.,23)
			f.rod(p+Y*2.53,p+Y*7.29,2.04,-1.,18)
			f.paint(ZINC if s<0. else PAINT[5],.42,.57,0.,32)
			f.rod(p+Y*7.29,p+Y*8.42,2.32,.07,18)
			f.paint(INK,.4,.52,0.,32)
			# Rolled steel straps replace the old toroidal bands. Spend
			# those vertices on real supply pipes and a vented cap.
			for n in 6:
				var low:=p+Y*(2.747+n*.861)
				f.rod(low,low+Y*.105,2.072,-1.,18,false)
			for j in [-1.,1.]:
				var feed:=p+Vector3(j*.39,0,0)
				f.paint(ZINC,.43,.63)
				f.rod(feed,feed+Y*2.54,.135,-1.,7,false)
				f.rod(feed+Y*.48,feed+Vector3(0,.48,.36),.128,-1.,6,false)
			if s<0.:
				f.paint(ZINC,.421,.64)
				f.rod(p+Y*8.11,p+Y*9.58,.47,-1.,10)
				f.rod(p+Y*9.58,p+Y*9.88,.761,.087,10)
				_part(BRASS,p+Vector3(0,6.238,2.06),Vector3(1.162,.482,.081))
			else:
				# Pressure regulator and feed stand clear of the walkway.
				_part(PAINT[5],p+Vector3(-1.361,1.036,0),Vector3(.78,2.072,1.33),32,true)
				f.paint(BRASS,.37,.65)
				f.rod(p-X*1.56+Y*1.74,p-X*2.48+Y*1.74,.17,-1.,8)
				f.rod(p-X*2.48+Y*1.58,p-X*2.48+Y*6.4,.158,-1.,8)
				f.rod(p-X*2.59+Y*6.34,p-X*1.97+Y*6.34,.146,-1.,8)
			var tank:=CylinderShape3D.new()
			tank.radius=2.054
			tank.height=5.39
			shapes.append([tank,Transform3D(Basis.IDENTITY,p+Y*5.235)])
	elif kind==2:
		for j in range(-2,3):
			var y:=9.48-absf(j)*2.74
			_part(BRASS,Vector3(1.46*j,h+y*.5,0),Vector3(.77,y,1.19),32,true)
			_lit(Vector3(1.46*j,h+y-.32,0),Vector3(.83,.172,1.25))
		_part(ZINC,Y*(h+12.17),Vector3(.24,5.43,.24),32,true)
		_lit(Y*(h+14.87),Vector3(.33,.397,.33))
		for i in 3:
			var y:=h+10.38+i*1.43
			_part(INK,Y*y,Vector3(4.65-i,.136,.192))
			for s in [-1.,1.]:
				_part(BRASS,Vector3(s*(2.234-i*.5),y,0),Vector3(.15,1.114,.25))
	elif kind==3:
		# Paired asymmetric cooling blades above a dark glazed penthouse.
		_part(INK,Vector3(1.83,h+2.61,0.),Vector3(12.68,5.22,6.27),6,true)
		for j in 7:
			var x:=j*2.31-6.54
			var v:=6.41+j*.82
			_part(Color("b1c5c8"),Vector3(x,h+v*.5,0.),Vector3(.45,v,7.77),32,true)
			_part(PAINT[3],Vector3(x+.09,h+v-.33,0.),Vector3(.74,.79,8.02))
			_lit(Vector3(x,h+v+.1,0),Vector3(.57,.12,7.82))
		for s in [-1.,1.]:
			_part(INK,Vector3(.39,h+7.96,s*3.74),Vector3(15.12,.327,.39),32,false,Basis(Z,.341))
			for j in 2:
				_part(ZINC,Vector3(.39,h+1.42+j*2.64,s*3.201),Vector3(14.235,.246,.331))
	elif kind==5:
		# Two tiers of oxidised metal roof, with a lantern at the apex.
		_part(PAINT[5],Y*(h+2.11),Vector3(11.42,4.22,6.02),32,true)
		for s in [-1.,1.]:
			_part(Color("42847a"),Vector3(0,h+5.35,s*2.6),Vector3(14.04,.47,6.49),32,true,Basis(X,s*.581))
			_part(BRASS,Vector3(0,h+3.63,s*5.25),Vector3(14.21,.44,.4))
		_part(INK,Y*(h+7.2),Vector3(4.55,2.72,2.47),32,true)
		for j in 6:_lit(Vector3(-1.85+j*.74,h+7.72,1.25),Vector3(.46,1.31,.062))
		_part(PAINT[5],Y*(h+8.69),Vector3(5.33,.41,3.09),32,true)
		for s in [-1.,1.]:
			var slope:=Basis(X,s*.581)
			for i in 7:
				_part(ZINC,Vector3((i-3)*2.18,h+5.35,s*2.6)+slope.y*.24,Vector3(.099,.109,6.5),32,false,slope)
			_part(BRASS,Vector3(s*2.128,h+9.36,0),Vector3(.154,1.21,.177))
	else:
		for j in [-1.,1.]:
			_part(ZINC,Vector3(j*3.8,h+1.56,0.),Vector3(5.72,3.12,3.2),32,true)
			for i in 11:_part(INK,Vector3(j*3.8,h+.22+i*.24,1.61),Vector3(5.55,.128,.17))
			var top:=Vector3(j*3.8,h+3.12,0)
			# A ducted cooler on one cabinet and a braced relay on the
			# other. Keep all feet on the existing housings, not the deck.
			if j<0.:
				for s in [-1.,1.]:
					var duct:Vector3=top+X*s*1.347
					f.paint(INK,.386,.57)
					f.rod(duct,duct+Y*.57,1.173,.953,12)
					f.paint(ZINC,.353,.65)
					f.rod(duct+Y*.51,duct+Y*.68,1.011,-1.,12,false)
					for n in 3:
						_part(ZINC,duct+Y*.669,Vector3(1.989,.054,.134),32,false,Basis(Y,n*PI/3.))
			else:
				var mast:=top-X*.873
				_part(INK,mast+Y*4.21,Vector3(.242,8.42,.242),32,true)
				f.paint(ZINC,.414,.63)
				for s in [-1.,1.]:
					f.rod(mast+X*s*1.63,mast+Y*5.711,.123,.087,6,false)
					_part(ZINC,mast+Vector3(s*.79,6.81,0),Vector3(.386,2.089,.434))
				for dy in [6.21,7.41]:
					_part(BRASS,mast+Y*dy,Vector3(1.781,.16,.143))
				f.rod(mast+Y*8.39,mast+Y*11.03,.108,.073,6)
	roofs[kind]=[f.mesh(),shapes]

# Centre of the image is the origin of the rig. Fix the front clearance
# in metres so the light-box is never coplanar with its printed insert.
func _hoarding()->Mesh:
	f=F.new()
	_part(INK,Vector3(0,0,-.294),Vector3(10.46,5.46,.444))
	for side in [-1.,1.]:
		_part(ZINC,Vector3(0,side*2.608,-.051),Vector3(10.32,.147,.126))
		_part(ZINC,Vector3(side*5.099,0,-.051),Vector3(.149,5.12,.126))
		_part(INK,Vector3(side*4.16,0,-.654),Vector3(.26,5.82,.408))
		for s in [-1.,1.]:
			_part(ZINC,Vector3(side*4.16,s*1.917,-1.376),Vector3(.221,.194,2.29))
			f.paint(INK,.51,.41,0.,32)
			f.rod(Vector3(side*4.16,s*.67,-.688),Vector3(side*4.16,s*1.92,-2.345),.089,-1.,6)
	_part(INK,Vector3(0,-2.924,-.924),Vector3(10.65,.162,1.677))
	for i in range(-2,3):
		_part(ZINC,Vector3(i*2.,2.81,-.046),Vector3(.16,.166,1.129))
		_part(INK,Vector3(i*2.,2.805,.506),Vector3(.952,.24,.354))
		_lit(Vector3(i*2.,2.682,.487),Vector3(.866,.042,.261))
	return f.mesh()

# Twin condenser fans and a folded cooling coil on steel L-brackets.
# This small fitting can disappear independently of the display rig.
func _compressor()->Mesh:
	f=F.new()
	var case_p:=Vector3(0,0,.642)
	f.paint(Color("a6a7a0"),.49,.21,0.,32)
	f.bevel(case_p,Vector3(2.63,1.23,.837),Basis.IDENTITY,.057)
	for s in [-1.,1.]:
		var hub:=Vector3(s*.619,0,1.063)
		f.paint(INK,.43,.17,0.,32)
		f.rod(hub,hub+Z*.038,.527,-1.,18)
		f.box(Vector3(s*1.03,-.675,.641),Vector3(.156,.126,1.31))
		f.rod(Vector3(s*1.03,-1.345,.05),Vector3(s*1.03,-.686,1.12),.076,-1.,6)
		f.paint(ZINC,.32,.51,0.,32)
		for i in 5:
			var rot:=Basis(Z,1.2566*i)
			f.box(hub+rot.x*.284+Z*.047,Vector3(.339,.135,.06),rot*Basis(Z,.31))
		f.rod(hub+Z*.044,hub+Z*.115,.144,-1.,10)
		f.ring(hub+Z*.091,Z,.505,.024,24,5)
		for i in 9:
			var offset:=(i-4)*.107
			var half:=sqrt(.509*.509-offset*offset)
			f.box(hub+Z*.129+Y*offset,Vector3(half*2.,.017,.032),Basis(X,.22))
		f.paint(INK,.42,.28,0.,32)
		for u in [-1.,1.]:
			for v in [-1.,1.]:
				var pt:=hub+Vector3(u*.483,v*.467,.002)
				f.rod(pt,pt+Z*.011,.028,-1.,6)
		f.paint(BRASS,.31,.7,0.,32)
		f.rod(hub+Z*.112,hub+Z*.12,.059,-1.,10)
	Print.face(f,63,Vector3(0,-.41,1.064),.142,.132)
	for x in [-1.456,-1.538]:
		f.paint(BRASS,.41,.53,0.,32)
		f.rod(Vector3(x,1.48,.467),Vector3(x,0,.467),.027,-1.,6)
		f.rod(Vector3(x,0,.467),Vector3(-1.27,0,.467),.027,-1.,6)
	return f.mesh()

func _pitches(d:Dictionary)->Array:
	var mounts:=[]
	if d.landmark or d.n<9 or d.z<720.:return mounts
	var wing:float=d.size.x*.5-7.79
	var wide:=minf(18.,wing*.901)
	var seed:=posmod(d.id*17+floori(d.x*.234)+d.deck*13,101)
	var side:float=-1. if seed%2 or d.style==1 else 1.
	var depth:=2.96 if d.style==3 else 2.37
	var foot:=Vector3(side*(7.79+wing*.5),8.38+wide*.25+(seed%3)*3.8,depth)
	if seed%5!=0 or d.z==882.:
		mounts.append([Transform3D(Basis.IDENTITY,foot),wide,seed%12])
		if seed%3==2 and d.n>13:
			mounts.append([Transform3D(Basis.IDENTITY,foot+Y*(wide*.58+1.46)),wide,(seed+5)%12])
	if seed%3!=1:
		# The leading ten metres of each return are reserved for the bridge.
		# The remaining side faces a through street or the cross-block lane.
		var end:float=-1. if d.x<0. else 1.
		var run:=minf(18.,(d.size.y-10.)*.55)
		var centre:=Vector3(end*(d.size.x*.5+1.975),17.1+(seed%3)*7.6,-10.-run*.536)
		if centre.y+run*.3<d.n*3.8:
			mounts.append([Transform3D(Basis(Y,end*PI*.5),centre),run,(seed+7)%12])
	return mounts

func build(b, loading = null):
	var rig:=_hoarding()
	var service_unit:=_compressor()
	var gardens:=[]
	for k in 2:gardens.append(preload("res://scripts/relay_promenade.gd").loggia(k))
	for deck in 7:
		var host:Node3D=b.city.districts.hosts[deck]
		var nearby:Node3D=b.neighbourhoods.street_props.get(deck,host)
		var walls:={}
		if loading: await loading.step()
		var skyline:={}
		var retail:={}
		var balconies:=[[],[]]
		var tables:={}
		var signs:=[]
		var compressors:=[]
		var relief:={}
		var ladders:=[]
		var cornices:=[]
		for d in b.plots:
			if loading and d.id % 128 == 0: await loading.step()
			if d.deck!=deck or d.style<0:continue
			var t:Transform3D=d.frame
			var h:float=d.n*3.8
			var k:int=d.style
			var shade:Color=PAINT[k].lerp(b.Quarters.TONES[deck],.122)
			shade=shade.lightened((d.id%5)*.024)
			if not walls.has(d.size):walls[d.size]=[[],[]]
			walls[d.size][0].append(t.scaled_local(Vector3(1.,h,1.)))
			walls[d.size][1].append(Color(shade.r,shade.g,shade.b,d.n*32+(d.id%4)*8+k))
			if d.n>=6 and deck>=2:
				_screen(k)
				if not relief.has(k):relief[k]=[]
				var start:=_first_bay(d)
				for wing in _wings(d):
					var face:Transform3D=t*wing
					var clear_level:=_open_band(d,wing,start)
					for level in range(start,d.n-3,4):
						if level==clear_level:continue
						relief[k].append(face.translated_local(Y*(level*3.8)))
			if d.size.x<30.:continue
			var plant:=_plant(d)
			_roof(plant)
			if not d.landmark:
				for s in [-1.,1.]:
					var edge:=Transform3D(Basis(Y,s*PI*.5),Vector3(s*d.size.x*.5,0.,-2.786))
					# Tall blocks put the unit on the low service apron.
					# Its return pipe now ends inside the ventilated bay.
					if d.n>9:
						for row in range(3,d.n-1):
							if Frontages.service(d,row):
								compressors.append(t*edge.translated_local(Y*(3.8*row+.708)))
					else:
						for row in range(2+posmod(d.id+int(s),4),d.n,5):
							compressors.append(t*edge.translated_local(Y*(3.8*row-.287)))
			if not skyline.has(plant):
				skyline[plant]=[]
			var z:float=-d.size.y*.638 if not d.landmark else -52.
			var reverse:bool=not d.landmark and posmod(d.id+d.n,5)<2
			var crown:=Transform3D(Basis(Y,PI) if reverse else Basis.IDENTITY,Vector3(0,h,z))
			skyline[plant].append(t*crown)
			var side_bays:=[]
			var dining:=[]
			if not d.landmark:
				var n:=maxi(1,roundi((d.size.x*.5-7.63)/6.54))
				var step:float=(d.size.x*.5-7.63)/n
				for side in [-1.,1.]:
					for j in n:
						var tr:=Transform3D(Basis.IDENTITY.scaled(Vector3(step/6.54,1.,1.)),X*side*(7.63+(j+.5)*step))
						# Tenancies are independent of the tower's structural style.
						var bay:=n+j if side>0. else n-1-j
						var tenant:=posmod(d.id*5+k+5*bay+floori(d.x/34.),6)
						if j==0 and side<0. and posmod(d.id,3)==0:tenant=2
						_shop(tenant)
						if not retail.has(tenant):retail[tenant]=[]
						retail[tenant].append(t*tr)
						var picture:=tr.translated_local(Vector3(1.637 if tenant%2 else -1.637,1.838,.492))
						Campaign.billboard(nearby,t*picture,2.09,1.034,WINDOW_ART[tenant],true)
						if d.n>=3 and tenant in [1,2,4]:
							balconies[tenant%2].append(t*tr.translated_local(Y*6.87))
						if d.n>=5 and posmod(d.id+bay,3)==1 and not Frontages.service(d,4):
							balconies[(tenant+1)%2].append(t*tr.translated_local(Y*14.81))
						if absf(d.x)<223. and d.z>=720.:
							var panel:Transform3D=t*tr
							var unit:=posmod(d.id+bay,STORES[tenant].size())
							const Fonts=preload("res://scripts/sign_fonts.gd")
							var name_on_shop:String=STORES[tenant][unit]
							var face:=Fonts.shop(name_on_shop)
							var title:=preload("res://scripts/vesper/typecase.gd").raised(
								nearby,Fonts.wordmark(name_on_shop,face),face,Vector3(0,4.18,.9355),0.,
								Vector2(5.60,.425 if face in [Fonts.SCRIPT,Fonts.BRUSH,Fonts.ITALIC] else .377),
								.048 if face==Kit.Type.ROMAN else .067,BULB,.82,true,124.)
							# The shops follow the ring, including the bank angle.
							title.transform=panel*title.transform
						side_bays.append([tr,tenant])
						if tenant in [1,2] and d.z>=850. and step>4.28:
							var table:=Transform3D(Basis(Y,.24*side),tr.origin+Z*5.141)
							_terrace(tenant)
							if not tables.has(tenant):tables[tenant]=[]
							tables[tenant].append(t*table)
							dining.append([table,tenant])
			var mounts:=_pitches(d)
			for ad in mounts:
				var pose:Transform3D=t*ad[0]
				var width:float=ad[1]
				var depth_scale:=1. if pose.basis.z.dot(t.basis.z)>.9 else .79
				signs.append(pose.scaled_local(Vector3(width*.1,width*.1,depth_scale)))
				Campaign.billboard(host,pose,width,width*.5,ad[2])
			modules[d.id]=[crown,side_bays,dining,mounts,plant]
			if not d.landmark:
				var length:float=d.size.x*.5-7.64
				for s in [-1.,1.]:
					var front:Transform3D=t.translated_local(X*s*(7.64+length*.5)).scaled_local(Vector3(length,1.,1.))
					for y in [7.6,h-3.8,h]:cornices.append(front.translated_local(Y*y))
				if k==1:
					for level in range(2,d.n):ladders.append(t.translated_local(Vector3(d.size.x*.5-4.45,3.8*level,0)))
		# Stepped cornices throw a real shadow over the arched windows.
		f=F.new()
		_part(INK,Vector3(0,-.37,.476),Vector3(1.002,.221,.42))
		_part(STONE,Vector3(0,-.271,.572),Vector3(1.004,.166,.522),4)
		_part(STONE,Vector3(0,-.115,.666),Vector3(1.009,.139,.696),4)
		_part(ZINC,Vector3(0,-.035,.721),Vector3(1.012,.062,.744))
		for i in 36:
			_part(STONE,Vector3((i-17.5)/36.,-.49,.56),Vector3(.009,.254,.324),4)
		if not cornices.is_empty():DetailGrid.many(nearby,"StoneCoping",f.mesh(),b.envelope[deck],cornices,[],202.,true,0.,112.)
		if not ladders.is_empty():
			_escape()
			DetailGrid.many(nearby,"IronGalleries",f.mesh(),b.cladding[deck],ladders,[],153.,true,0.,92.)
		var wall_mat:=Mats.sm("relay_rainscreen",b.ELEVATIONS)
		wall_mat.set_shader_parameter("quarry_stock",preload("res://assets/patina/relay_3.png"))
		wall_mat.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_3.png"))
		for texture in ["red_brick_03","sandstone_blocks_05"]:
			wall_mat.set_shader_parameter(texture,load("res://assets/botanical/"+texture+"_diff_1k.jpg"))
		for dims in walls:
			if loading: await loading.step()
			# The openings are part of each building, even when only one
			# window is resolved. Retain them with the permanent shell.
			F.many(host,"StreetWall",_skin(dims),wall_mat,walls[dims][0],walls[dims][1],0.,true,0.,236.)
		for k in relief:
			DetailGrid.many(host,"SolarScreen",screens[k][0],b.envelope[deck],relief[k],[],374.,true,0.,184.,.42,true)
		for k in skyline:
			# The penthouses can rise four storeys above the parapet.
			# Keep their generated index LODs for the full camera range.
			F.many(host,"Setback",roofs[k][0],b.envelope[deck],skyline[k],[],0.,true,0.,288.)
		for k in retail:
			DetailGrid.many(nearby,"Storefront",shops[k][0],b.envelope[deck],retail[k],[],152.,true,0.,113.)
		for k in 2:
			DetailGrid.many(nearby,"BalconyGardens",gardens[k],b.neighbourhoods.mat,balconies[k],[],133.,true,0.,99.)
		var feet:=[]
		var foot_shades:=[]
		for k in tables:
			DetailGrid.many(nearby,"CafeTables",terraces[k][0],b.cladding[deck],tables[k],[],118.,true,0.,96.)
			for tr in tables[k]:
				feet.append(tr.translated_local(Y*.012).scaled_local(Vector3(1.4,1.,1.4)))
				foot_shades.append(Color(.386,.386,.37,.76))
				for side in [-1.,1.]:
					feet.append(tr.translated_local(Vector3(side*1.074,.013,.13*side)).scaled_local(Vector3(1.21,1.,1.21)))
					foot_shades.append(Color(.307,.292,.167,.45))
		if not feet.is_empty():
			var plane:=PlaneMesh.new()
			plane.size=Vector2(2.,2.)
			DetailGrid.many(nearby,"CafeContacts",plane,Mats.sm("relay_street_contact"),feet,foot_shades,85.,false,0.,81.)
		# Keep the silhouette of a rooftop sign and its print at all ranges.
		if not signs.is_empty():F.many(host,"SignRigs",rig,b.cladding[deck],signs,[],0.,true,0.,110.)
		if not compressors.is_empty():DetailGrid.many(host,"HeatPumps",service_unit,b.cladding[deck],compressors,[],104.,true,0.,124.,.34,true)
	f=null

func _escape():
	f=F.new()
	_part(INK,Vector3(0,.092,1.32),Vector3(4.8,.184,1.75))
	for j in 23:
		_part(INK,Vector3((j-11)*.21,.685,2.12),Vector3(.042,1.18,.044))
	for h in [.38,1.23]:
		_part(INK,Vector3(0,h,2.12),Vector3(4.86,.082,.092))
		for x in [-2.34,2.34]:
			_part(INK,Vector3(x,h,1.3),Vector3(.082,.082,1.72))
	for x in [-2.,2.]:
		_part(INK,Vector3(x,-.547,1.194),Vector3(.11,1.69,.142),32,false,Basis(X,.799))
	for z in [.781,1.618]:
		_part(INK,Vector3(0,1.96,z),Vector3(.079,4.929,.093),32,false,Basis(Z,-.701))
	for j in 17:
		_part(ZINC,Vector3((j-8)*.187,.225+j*.224,1.199),Vector3(.229,.052,.862))

func attach(node:StaticBody3D,d:Dictionary,i:int):
	# Fit the deep shelves and piers only for the streamed floors.
	if d.deck>=2 and d.style>=0 and i>=_first_bay(d) and screens.has(d.style):
		var start:=_first_bay(d)
		var row:=posmod(i-start,4)
		if i-row+4<=d.n:
			for wing in _wings(d):
				if i-row==_open_band(d,wing,start):continue
				for item in screens[d.style][1]:
					var shape:BoxShape3D=item[0]
					var placement:Transform3D=wing*item[1]
					placement.origin.y-=row*3.8
					var y:=placement.origin.y
					var half_h:=shape.size.y*.5
					var low:=maxf(0.,y-half_h)
					var high:=minf(3.8,y+half_h)
					if high-low<.01:continue
					var size:=shape.size*placement.basis.get_scale()
					size.y=high-low
					placement.origin.y=(low+high)*.5
					Kit.box_part(node,placement.origin,size,placement.basis.orthonormalized())
	if not modules.has(d.id):return
	var data:Array=modules[d.id]
	for ad in data[3]:
		var pose:Transform3D=ad[0]
		var width:float=ad[1]
		var y:=pose.origin.y-i*3.8
		var low:=maxf(0.,y-width*.3)
		var high:=minf(3.8,y+width*.286)
		if high-low>.005:
			var at:=pose.origin-Y*pose.origin.y+Y*((high+low)*.5)-pose.basis.z*.283
			Kit.box_part(node,at,Vector3(width*1.05,high-low,.548),pose.basis)
	if i==0:
		for bay in data[1]:
			var tr:Transform3D=bay[0]
			for item in shops[bay[1]][1]:
				if item[0] is CylinderShape3D:
					var oid:=node.create_shape_owner(node)
					var placement:Transform3D=tr*item[1]
					placement.basis=placement.basis.orthonormalized()
					node.shape_owner_set_transform(oid,placement)
					node.shape_owner_add_shape(oid,item[0])
					continue
				var box:BoxShape3D=item[0]
				var t:Transform3D=tr*item[1]
				Kit.box_part(node,t.origin,box.size*tr.basis.get_scale(),t.basis.orthonormalized())
		for table in data[2]:
			for item in terraces[table[1]][1]:
				var oid:=node.create_shape_owner(node)
				node.shape_owner_set_transform(oid,table[0]*item[1])
				node.shape_owner_add_shape(oid,item[0])
	if not d.landmark:
		if i>=2 and d.style==1:
			var foot:=Vector3(d.size.x*.5-4.45,0,0)
			Kit.box_part(node,foot+Vector3(0,.092,1.32),Vector3(4.8,.184,1.75))
			Kit.box_part(node,foot+Vector3(0,.685,2.12),Vector3(4.77,1.18,.095))
			Kit.box_part(node,foot+Vector3(0,1.96,1.198),Vector3(.16,4.93,.932),Basis(Z,-.701))
		if i==1 or i>=d.n-2:
			var length:float=d.size.x*.5-7.64
			for s in [-1.,1.]:Kit.box_part(node,Vector3(s*(7.64+length*.5),3.532,.676),Vector3(length,.448,.696))
	if i==d.n-1:
		var top:Transform3D=data[0]
		top.origin.y=3.8
		for item in roofs[data[4]][1]:
			var oid:=node.create_shape_owner(node)
			node.shape_owner_set_transform(oid,top*item[1])
			node.shape_owner_add_shape(oid,item[0])
