extends Node3D
## Single instrument set for the occupied seat. Parked cars retain simple
## upholstery behind the tinted glass. Instrument faces never need a viewport.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const AXIS:=-.336
const INK:=Color("11151b")
const SOFT:=Color("272e36")
const EDGE:=Color("87929b")
const WHITE:=Color("d1d8dc")
const ACCENTS:=[Color("ed975e"),Color("8cdbff"),Color("e9bf78"),Color("71dde2"),Color("e6c683"),Color("9bd1b9"),
	Color("ff6943"),Color("87f4d2"),Color("e9ae52"),Color("bde861")]
const LEATHER:=[Color("60352e"),Color("333d4a"),Color("5a5143"),Color("223541"),Color("79523e"),Color("494440"),
	Color("852e2c"),Color("416769"),Color("865c36"),Color("3b4742")]
const LOW_ROOF:=[0,6,9]
const Coach=preload("res://scripts/traffic_coachwork.gd")
const Headliner=preload("res://scripts/traffic_headliner.gd")
const Capture=preload("res://scripts/relay_finish.gd")
# CUSTOM0.w=1 is reserved for luminous trim by Forge.paint().
enum Surface { PERFORATED=2, GRIP, BELT, INLAY, MESH, MIRROR, FLOOR, FELT, COVER, BOLSTER, ARMREST, DOOR }
var panels:=F.new()
var body:=F.new()
var skin:ShaderMaterial
var display:ShaderMaterial
var rim:MeshInstance3D
var model:=-1
var mirror_deck:=-1
var look:=Vector2.ZERO
var turn:=0.
var travel:=0.
var accent:Color
var saddle:Color
var trim:Color
var gear:Label3D

func part(p:Vector3,size:Vector3,c:Color,r:=.006,b:=Basis.IDENTITY):
	var hide_skin:bool=c==saddle or c==SOFT
	body.paint(c,.655 if hide_skin else (.39 if c==INK else .357),.025 if hide_skin else (.22 if c==INK else .54))
	body.bevel(p,size,b,r)

func strip(a:Vector3,b:Vector3,c:Color,r:=.0023,energy:=0.):
	body.paint(c,.31,.49,energy)
	body.rod(a,b,r,-1.,8)

# Etched backlit markings, in millimetres on the key face. Keeping these
# in the trim mesh avoids a Label3D and its own draw call per switch.
func _mark(p:Vector3,b:Basis,path:Array,c:Color=WHITE,width:=1.35):
	body.paint(c,.41,.09,.84)
	for j in range(1,path.size()):
		var a:Vector2=path[j-1]
		var d:Vector2=path[j]-a
		var mid:=a+d*.5
		body.panel(p+b*Vector3(mid.x,mid.y,0.)*.001,Vector2(d.length()+.58,width)*.001,b*Basis(Z,d.angle()))

func _climate(index:int,p:Vector3,b:Basis):
	match index:
		0,6:
			# Defrost and heated seat. Three distinct filaments.
			if index==0:
				_mark(p,b,[Vector2(-4,-4),Vector2(-7,4),Vector2(0,6),Vector2(7,4),Vector2(4,-4)])
			else:
				_mark(p,b,[Vector2(-7,6),Vector2(-5,-5),Vector2(6,-5)])
			for i in 3:
				_mark(p+b.x*(i-1)*.003,b,[Vector2(0,-3),Vector2(1,0),Vector2(0,3)],accent,1.)
		1,5:
			_mark(p,b,[Vector2(-5,0),Vector2(5,0)])
			if index==5:_mark(p,b,[Vector2(0,-5),Vector2(0,5)])
		2:
			for i in 4:
				_mark(p,b*Basis(Z,i*PI*.5),[Vector2(0,0),Vector2(0,5),Vector2(3,5),Vector2(0,2)],accent)
		3:
			_mark(p,b,[Vector2(-7,-5),Vector2(0,7),Vector2(7,-5),Vector2(-7,-5)],Color("ff5033"),1.8)
		4:
			for i in 3:
				_mark(p,b*Basis(Z,i*PI/3.),[Vector2(0,-6),Vector2(0,6)],Color("91ddff"))

func build(kind:int):
	if model==kind:return
	for node in get_children():
		remove_child(node)
		node.queue_free()
	model=kind
	accent=ACCENTS[kind]
	saddle=LEATHER[kind].darkened(.21)
	trim=Color("9c8871") if kind in [0,4,7,8] else EDGE
	body=F.new()
	panels=F.new()
	mirror_deck=-1
	skin=Mats.sm("traffic_trim",{"accent":accent,"saddle":saddle,
		"felt_d":preload("res://assets/surfaces/rough_linen_diff_1k.jpg"),
		"felt_n":preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"),
		"felt_r":preload("res://assets/surfaces/rough_linen_rough_1k.jpg")})
	display=Mats.sm("traffic_gauges",{"accent":accent})
	_dashboard()
	_doors()
	_console()
	_passenger()
	body.place(self,"Cabin",skin)
	panels.place(self,"Readouts",display)
	_wheel()
	# Subtle interior bounce, fully contained by the car's small envelope.
	var spill:=Kit.omni(self,Vector3(-.073,.417,-.342),Color("d1e2f8"),.047,.96)
	spill.light_specular=.43
	spill.light_volumetric_fog_energy=0.
	body=null
	panels=null

func _screen(index:int,frame:Transform3D,size:Vector2):
	var z:=frame.basis.z
	part(frame.origin-z*.019,Vector3(size.x+.028,size.y+.023,.033),trim,.008,frame.basis)
	part(frame.origin-z*.008,Vector3(size.x+.024,size.y+.019,.019),INK,.005,frame.basis)
	panels.paint(WHITE,.2,.0,0.,index)
	panels.panel(frame.origin+z*.003,size,frame.basis)

func _dashboard():
	var cluster:=Transform3D(Basis(X,-.208),Vector3(AXIS,.183,-.692))
	gear=Kit.label(self,"P",cluster*Vector3(-.066,.006,.004),48,accent,1.,Vector3(-12.,0.,0.),Kit.Type.DATA,"led")
	gear.pixel_size=.000403
	part(Vector3(0,-.081,-.941),Vector3(1.733,.347,.518),SOFT,.066)
	part(Vector3(0,.092,-.997),Vector3(1.759,.142,.572),INK,.048)
	part(Vector3(0,.143,-1.039),Vector3(1.744,.064,.569),SOFT,.028)
	part(Vector3(0,.042,-.714),Vector3(1.734,.095,.071),saddle,.023)
	# The rails terminate against the instrument surrounds. A continuous
	# strip here used to pierce the angled guidance screen on its left.
	for ends:Vector2 in [Vector2(-.846,-.083),Vector2(.263,.846)]:
		strip(Vector3(ends.x,.081,-.676),Vector3(ends.y,.081,-.676),trim,.0041)
		strip(Vector3(ends.x,.013,-.676),Vector3(ends.y,.013,-.676),accent,.0023,.83)
	for side in [-1.,1.]:
		var px:float=side*.681
		var tweeter:=Vector3(side*.716,.178,-1.068)
		body.paint(SOFT,.5,.15)
		body.rod(tweeter,tweeter+Y*.008,.059,-1.,28)
		for ring in 5:
			body.paint(INK,.47,.19)
			body.ring(tweeter+Y*.009,Y,.009+ring*.01,.0035,24,4)
		for j in 12:
			part(Vector3(side*(.08+j*.042),.176,-1.165),Vector3(.029,.007,.066),INK,.003)
		part(Vector3(px,.116,-.735),Vector3(.256,.081,.065),trim,.014)
		part(Vector3(px,.116,-.714),Vector3(.244,.072,.037),INK,.009)
		for k in 7:
			body.paint(SOFT,.42,.1)
			body.box(Vector3(px+(k-3)*.031,.116,-.695),Vector3(.003,.065,.007),Basis(Y,-side*.32))
		for i in 5:
			var fin:=Vector3(px,.092+.012*i,-.692)
			part(fin,Vector3(.229,.004,.026),SOFT,.001,Basis(X,-.29))
			strip(fin+Vector3(-.114,.0037,.012),fin+Vector3(.114,.0037,.012),EDGE,.00155)
		part(Vector3(px,.114,-.679),Vector3(.026,.014,.016),trim,.003)
		for j in 3:
			strip(Vector3(px-.008,.111+j*.003,-.6707),Vector3(px+.008,.111+j*.003,-.6707),INK,.00065)
		# A stitch follows the leather crash rail.
		for j in 68:
			var at:=Vector3(side*(.026+j*.0118),.033,-.677)
			strip(at,at+X*side*.0068,Color("d3ac87"),.00082)
	# Wrapped binnacle, glare lip and two recessed annular gauge bezels.
	part(Vector3(AXIS,.187,-.862),Vector3(.499,.136,.279),SOFT,.036)
	_pad(Vector3(AXIS,.255,-.832),Vector3(.258,.024,.114),SOFT,Basis(X,.039))
	part(Vector3(AXIS,.264,-.702),Vector3(.431,.015,.107),INK,.006)
	strip(Vector3(AXIS-.205,.263,-.648),Vector3(AXIS+.205,.263,-.648),trim,.0016)
	_screen(1,cluster,Vector2(.433,.14))
	for side in [-1.,1.]:
		var c:=cluster*Vector3(side*.13878,-.00465,.007)
		body.paint(INK,.33,.21)
		body.ring(c,cluster.basis.z,.0623,.0047,48,7)
		body.paint(trim,.25,.82)
		body.ring(c+cluster.basis.z*.0042,cluster.basis.z,.063,.00142,48,5)
		body.ring(c+cluster.basis.z*.002,cluster.basis.z,.0574,.00086,48,4)
		# The needle runs under this two-piece spindle, leaving the
		# emissive dial legible through the steering wheel.
		body.rod(c-cluster.basis.z*.005,c+cluster.basis.z*.002,.0059,.005,20)
		body.paint(INK,.31,.26)
		body.rod(c+cluster.basis.z*.002,c+cluster.basis.z*.003,.0039,-1.,20)
		for k in 7:
			var tick:=cluster.basis*Basis(Z,2.35-k*4.7/6.)
			body.paint(WHITE,.36,.23,.57)
			body.panel(c+tick.y*.053+tick.z*.001,Vector2(.0017,.0054),tick)
	var centre:=Transform3D(Basis(Y,-.25)*Basis(X,-.23),Vector3(.103,.115,-.608))
	part(centre*Vector3(0.,-.021,-.064),Vector3(.34,.24,.091),SOFT,.026,centre.basis)
	part(centre*Vector3(0.,-.127,-.025),Vector3(.326,.063,.068),SOFT,.011,centre.basis)
	part(centre*Vector3(0.,-.127,.008),Vector3(.314,.053,.01),trim,.004,centre.basis)
	part(centre*Vector3(0.,-.127,.012),Vector3(.304,.046,.01),INK,.004,centre.basis)
	_screen(2,centre,Vector2(.299,.175))
	for j in 2:
		var title:=Kit.label(self,["GUIDANCE","SYSTEM"][j],centre*Vector3(-.079+j*.164,.071,.0036),36,WHITE,1.,Vector3.ZERO,Kit.Type.DATA,"glass")
		title.basis=centre.basis
		title.pixel_size=.00025
	for j in 3:
		var tag:=Kit.label(self,["HULL","PWR","TURN"][j],centre*Vector3(.048,.04-.042*j,.0036),32,WHITE,.9,Vector3.ZERO,Kit.Type.DATA,"glass")
		tag.basis=centre.basis
		tag.pixel_size=.00022
	for side in [-1.,1.]:
		var dial:Vector3=centre*Vector3(.123*side,-.127,.043)
		var n:=centre.basis.z
		body.paint(trim,.3,.82)
		body.rod(dial-n*.056,dial,.022,-1.,24)
		body.ring(dial-n*.018,n,.022,.0016,24,5)
		body.paint(INK,.41,.27)
		body.rod(dial,dial+n*.003,.018,-1.,24)
		for i in 20:
			var edge:Vector3=dial+centre.basis*Vector3(.022*cos(TAU*i/20.),.022*sin(TAU*i/20.),-.003)
			body.rod(edge-n*.012,edge,.001, -1.,4,false)
		for i in 13:
			var dial_basis:=centre.basis*Basis(Z,(i-6)*.35)
			body.paint(Color("88c8fc") if i<6 else Color("ff714c"),.4,.1,.84)
			body.panel(dial-n*.025+dial_basis.y*.025,Vector2(.0019,.003),dial_basis)
		strip(dial+n*.004,dial+centre.basis*Vector3(side*.006,.012,.004),accent,.0015,1.1)
	for j in 7:
		var at:=centre*Vector3((j-3)*.026,-.127,.02)
		part(at,Vector3(.023,.034,.018),Color("303239") if j!=3 else Color("712a21"),.003,centre.basis)
		_climate(j,at+centre.basis.z*.0097,centre.basis)
		if j in [0,2,6]:
			body.paint(accent if j==2 else INK,.43,.1,1.21 if j==2 else 0.)
			body.panel(at+centre.basis*Vector3(0,.011,.0096),Vector2(.007,.00165),centre.basis)
	part(Vector3(.462,-.048,-.689),Vector3(.481,.142,.031),saddle,.012)
	part(Vector3(.478,-.029,-.673),Vector3(.157,.049,.013),INK,.005)
	part(Vector3(.478,-.023,-.664),Vector3(.134,.021,.023),trim,.006,Basis(X,-.25))
	strip(Vector3(.423,-.026,-.652),Vector3(.533,-.026,-.652),SOFT,.0014)
	body.paint(trim,.28,.78)
	body.rod(Vector3(.583,-.029,-.676),Vector3(.583,-.029,-.67),.012,-1.,18)
	strip(Vector3(.578,-.029,-.669),Vector3(.588,-.029,-.669),INK,.0015)
	strip(Vector3(AXIS,-.034,-.724),Vector3(AXIS,.017,-.457),INK,.046)
	for index in [0,1,2]:
		var text_pos:=cluster*Vector3(float(index-1)*.13878,-.036,.0036)
		var label:=Kit.label(self,["PWR","KM/H","HULL"][index],text_pos,36,WHITE,.91,Vector3(-12.,0.,0.),Kit.Type.DATA,"glass")
		label.pixel_size=.000237
	for side in [-1.,1.]:
		var lever:Vector3=Vector3(AXIS+side*.06,.037,-.553)
		strip(lever,lever+X*side*.134,INK,.013)
		strip(lever+X*side*.104,lever+X*side*.151,SOFT,.018)
		strip(lever+X*side*.147,lever+X*side*.151,trim,.0184)
		for i in 3:
			body.paint(trim,.31,.54)
			body.ring(lever+X*side*(.109+.009*i),X,.018,.00094,15,4)

func _doors():
	# The occupied chassis already has a sill at |x|=.710 and a floor
	# at -.3445. Keep the entire inner face and the carpet above them.
	body.paint(Color("262b30"),.81,.0,.0,int(Surface.FLOOR))
	body.bevel(Vector3(0,-.35,-.156),Vector3(1.414,.04,1.624),Basis.IDENTITY,.008)
	for side:float in [-1.,1.]:
		var mat:=Vector3(side*.367,-.327,-.399)
		body.paint(Color("393f45"),.77,.02,.0,int(Surface.FLOOR))
		body.bevel(mat,Vector3(.437,.012,.538),Basis.IDENTITY,.002)
		body.paint(INK,.48,.04)
		for k in 12:
			body.box(mat+Vector3(0,.007,(k-5.5)*.036),Vector3(.391,.004,.014))
		for s:float in [-1.,1.]:
			strip(mat+Vector3(.201*s,.006,-.236),mat+Vector3(.201*s,.006,.236),SOFT,.0027)
	for i in 2:
		var p:=Vector3(AXIS+(i-.5)*.176,-.249,-.572)
		var face:=Basis(X,-.433)
		var width:=.116 if i==0 else .069
		strip(p-face.z*.022,p+Vector3(0,.127,-.163),SOFT,.012)
		part(p,Vector3(width,.114,.019),trim,.006,face)
		for j in 5:
			body.paint(INK,.49,.03)
			body.box(p+face*Vector3(0,(j-2)*.019,.011),Vector3(width-.017,.009,.006),face)
	for side in [-1.,1.]:
		var x:float=side
		_door_card(x)
		# Reinforced windshield header, A-pillar liner and passenger side vent.
		var cap:float=Coach.HEADROOM[model]+.108
		var header:=Vector3(x*.686,cap,-.791)
		strip(Vector3(x*.776,.083,-1.449),header,SOFT,.051)
		strip(header,Vector3(x*.751,cap-.035,-.692),SOFT,.057)
		strip(header,Vector3(x*.531,cap-.003,-.694),SOFT,.05)
		strip(Vector3(x*.726,.168,-1.307),Vector3(x*.648,cap,-.784),trim,.005)
		strip(Vector3(x*.752,cap-.035,-.71),Vector3(x*.769,cap-.036,.415),INK,.046)
		strip(Vector3(x*.752,cap-.071,-.653),Vector3(x*.769,cap-.072,.415),trim,.0037)
		strip(Vector3(x*.739,.075,.012),Vector3(x*.725,cap,.097),SOFT,.031)
	Headliner.fit(body,model,trim)
	# Roof console and anti-glare inner rear-view mirror.
	var ht:float=Coach.HEADROOM[model]-.003
	part(Vector3(0,ht+.076,-.611),Vector3(.157,.044,.202),SOFT,.015)
	for side:float in [-1.,1.]:
		var reading:=Vector3(side*.047,ht+.053,-.553)
		body.paint(trim,.32,.71)
		body.rod(reading+Y*.005,reading-Y*.004,.022,.019,16)
		body.paint(WHITE,.38,.09,.33)
		body.rod(reading-Y*.004,reading-Y*.005,.016,-1.,16)
		part(reading-X*side*.03-Z*.049,Vector3(.024,.012,.037),INK,.003)
	strip(Vector3(0,ht+.06,-.668),Vector3(0,ht,-.612),INK,.014)
	var b:=Basis(Y,-.223)*Basis(X,-.068)
	var mirror:=Vector3(0,ht,-.618)
	part(mirror,Vector3(.231,.071,.04),INK,.019,b)
	body.paint(Color("334651"),.092,.82,0.,int(Surface.MIRROR))
	body.bevel(mirror+b.z*.019,Vector3(.218,.057,.008),b,.004)
	body.paint(accent,.221,.05,.94)
	body.panel(mirror+b*Vector3(.069,-.032,.021),Vector2(.009,.002),b)
	part(mirror+b*Vector3(0,-.037,.002),Vector3(.043,.013,.018),SOFT,.002,b)

func _door_card(s:float):
	var inward:=-s*X
	var face:=Basis(Y,-s*PI*.5)
	part(Vector3(s*.718,-.129,-.209),Vector3(.075,.424,1.721),SOFT,.032)
	# The shoulder rolls over a rubber window seal. A strip of brushed
	# alloy terminates at the lock pin rather than spanning the trim.
	body.paint(SOFT,.63,.021,0.,int(Surface.DOOR))
	body.soft_box(Vector3(s*.693,.061,-.16),Vector3(.066,.045,1.16),.018)
	body.paint(saddle,.661,.022,0.,int(Surface.DOOR))
	body.soft_box(Vector3(s*.682,-.058,-.186),Vector3(.057,.207,1.092),.022)
	strip(Vector3(s*.72,.081,-.699),Vector3(s*.72,.081,.333),INK,.0057)
	strip(Vector3(s*.704,.0837,-.649),Vector3(s*.704,.0837,-.133),trim,.0017)
	var pin:=Vector3(s*.69,.0835,-.104)
	body.paint(INK,.34,.26)
	body.rod(pin-Y*.005,pin+Y*.004,.015,.013,20)
	body.paint(trim,.24,.79)
	body.ring(pin+Y*.004,Y,.012,.0016,20,6)
	body.rod(pin+Y*.004,pin+Y*.019,.0065,-1.,16)
	body.paint(SOFT,.45,.18)
	body.rod(pin+Y*.018,pin+Y*.023,.0085,.007,16)
	body.paint(Color("b1472e"),.32,.13)
	body.rod(pin+Y*.012,pin+Y*.015,.0068,-1.,16,false)
	strip(Vector3(s*.652,.019,-.693),Vector3(s*.652,.019,.338),trim,.0033)
	strip(Vector3(s*.652,.012,-.693),Vector3(s*.652,.012,.338),accent,.0018,.74)
	for j in 52:
		var v:=Vector3(s*.652,-.101,-.647+.018*j)
		strip(v,v+Z*.01,Color("cfaf90"),.00082)
	# Recessed pocket, release lever with a return at the pivot, lock flag.
	var origin:=Vector3(s*.65,-.043,-.414)
	part(origin,Vector3(.019,.082,.231),trim,.008)
	part(origin+inward*.006,Vector3(.016,.072,.221),INK,.006)
	var pivot:=origin+Z*.078+inward*.03
	body.paint(SOFT,.36,.14)
	body.rod(pivot-Y*.025,pivot+Y*.025,.022,-1.,16)
	body.paint(trim,.245,.76)
	body.rod(pivot-Y*.014,pivot+Y*.014,.0235,-1.,16)
	body.rod(pivot+Y*.025,pivot+Y*.027,.015,.014,16)
	body.paint(INK,.42,.18)
	body.rod(pivot+Y*.027,pivot+Y*.028,.005,-1.,6)
	var lever:=pivot+inward*.017-Z*.075
	part(lever,Vector3(.019,.026,.156),trim,.006,Basis(Y,s*.19)*Basis(X,.095))
	strip(lever-Y*.007-Z*.072+inward*.022,lever-Y*.018+Z*.068,SOFT,.002)
	part(origin-Z*.085+inward*.02+Y*.018,Vector3(.012,.021,.027),SOFT,.004)
	body.paint(Color("ed4a31"),.29,.06,.42)
	body.panel(origin-Z*.085+inward*.027+Y*.018,Vector2(.013,.004),face)
	# Switches sit forward of the elbow pad, on a recessed console.
	part(Vector3(s*.656,-.167,-.107),Vector3(.114,.068,.548),SOFT,.023)
	_pad(Vector3(s*.651,-.133,.014),Vector3(.052,.034,.148),saddle)
	var bank:=Vector3(s*.636,-.131,-.239)
	part(bank,Vector3(.063,.018,.189),trim,.005)
	part(bank+Y*.005,Vector3(.059,.016,.182),INK,.004)
	for j in 3:
		var key:=bank+Z*(j-1)*.054+Y*.013
		var switch_basis:=Basis(X,-.18)
		part(key,Vector3(.04,.018,.042),SOFT,.004,switch_basis)
		var p:=key+switch_basis.y*.01
		var top:=switch_basis*Basis(X,-PI*.5)
		var glyph:=[Vector2(-8,-4),Vector2(-5,4),Vector2(8,4),Vector2(8,-4),Vector2(-8,-4)]
		_mark(p,top,glyph,WHITE)
		if j==2:_mark(p,top,[Vector2(-7,6),Vector2(8,-6)],accent,1.9)
		strip(key+switch_basis*Vector3(-.018,.008,.017),key+switch_basis*Vector3(.018,.008,.017),trim,.0019)
	# Speaker shell and crimped rim sit away from the window switches.
	# The punched grille uses the actual radial cap UVs in traffic_trim.
	var audio:=Vector3(s*.675,-.203,-.525)
	body.paint(INK,.44,.19)
	body.rod(audio-inward*.013,audio+inward*.033,.103,.096,32)
	body.paint(trim,.26,.72)
	body.ring(audio+inward*.033,X,.094,.0032,36,5)
	body.paint(Color("434956"),.42,.26,0.,int(Surface.MESH))
	body.rod(audio+inward*.033,audio+inward*.035,.089,-1.,32)
	part(audio+inward*.037-Y*.056,Vector3(.003,.013,.043),trim,.001)
	for j in 4:
		body.paint(INK,.34,.1)
		body.panel(audio+inward*.039-Y*.056+Z*(j-1.5)*.006,Vector2(.003,.008),face*Basis(Z,-.34))
	# Lower pocket, with a dark return inside the opening.
	part(Vector3(s*.648,-.291,-.142),Vector3(.066,.059,.531),SOFT,.014)
	part(Vector3(s*.623,-.267,-.142),Vector3(.015,.067,.531),INK,.005)
	strip(Vector3(s*.621,-.232,-.4),Vector3(s*.621,-.232,.116),saddle,.0037)

# Upholstery loft. Its normals come from the same fourth-power surface as
# the silhouette, so shoulder rolls and the head restraint shade smoothly.
func _pad(p:Vector3,r:Vector3,tone:Color,b:=Basis.IDENTITY,vented:=false,cover:=0):
	body.paint(tone,.286 if tone==trim else .647,.74 if tone==trim else .012,0.,int(Surface.PERFORATED) if vented else cover)
	var start:=body._pos.size()
	var close_up:=cover==Surface.BOLSTER or cover==Surface.ARMREST
	var rows:=24 if close_up else 10
	var cols:=40 if close_up else 20
	for i in rows+1:
		var a:=PI*i/rows
		for j in cols+1:
			var t:=TAU*j/cols
			var d:=Vector3(sin(a)*cos(t),cos(a),sin(a)*sin(t))
			var v:=Vector3(sqrt(absf(d.x)),sqrt(absf(d.y)),sqrt(absf(d.z)))*d.sign()
			var n:Vector3=(v*v*v/r).normalized()
			var q:=r*v
			var uv:=Vector2(t*r.x,a*r.y)
			if cover==Surface.BOLSTER:uv=Vector2(q.z,q.y)
			if cover==Surface.ARMREST:uv=Vector2(q.x,q.z)
			body._v(p+b*q,b*n,uv,Vector2(999.,999.))
	for i in rows:
		for j in cols:
			var k:=start+i*(cols+1)+j
			body._idx.append_array(PackedInt32Array([k,k+cols+2,k+1,k,k+cols+1,k+cols+2]))

func _passenger():
	# The parked seat remains inside this extra trim. Follow its spine,
	# including the taller head restraint used by the occupied chassis.
	var base:=Vector3(.336,-.104,.297)
	var rake:=Basis(X,.155)
	_pad(base+Vector3(0,.219,-.11),Vector3(.163,.294,.056),saddle,rake,true)
	_pad(base+Vector3(0,-.138,-.229),Vector3(.234,.068,.243),SOFT)
	_pad(base+Vector3(0,-.086,-.24),Vector3(.154,.029,.218),saddle,Basis.IDENTITY,true)
	_pad(base+Vector3(0,.636,.05),Vector3(.168,.104,.096),SOFT,Basis(X,.083))
	_pad(base+Vector3(0,.633,-.018),Vector3(.133,.073,.034),saddle)
	for j in 5:
		# Follow the actual fourth-power section instead of a line
		# suspended in front of the curved bolsters.
		var h:float=(j-2)*.084
		var origin:=base+Vector3(0,.219,-.11)+rake.y*h
		var last:=Vector3.ZERO
		for k in 9:
			var v:float=(k-4)*.035
			var z:float=.056*pow(1.-pow(h/.294,4.)-pow(v/.163,4.),.25)
			var point:=origin+X*v-rake.z*z
			if k>0:strip(last,point,SOFT,.0018)
			last=point
	for s in [-1.,1.]:
		var p:=base+Vector3(.193*s,.197,-.101)
		var facing:=rake*Basis(Y,-s*.202)
		_pad(p,Vector3(.061,.312,.113),Color("424850"),facing,false,Surface.BOLSTER)
		# External welt sits on the same fourth-power cross-section.
		var prev:=Vector3.ZERO
		for i in 25:
			var y:float=lerpf(-.284,.284,i/24.)
			var z:float=-.069+.018*sin(y*8.3)
			var depth:float=.061*pow(maxf(.001,1.-pow(y/.312,4.)-pow(z/.113,4.)),.25)
			var at:Vector3=p+facing*Vector3(s*depth,y,z)
			if i:strip(prev,at,saddle.lightened(.13),.0027)
			prev=at
		_pad(base+Vector3(.183*s,-.097,-.227),Vector3(.054,.064,.246),saddle)
		var welt:Vector3=p-X*s*.025-Z*.108
		strip(welt-rake.y*.214,welt+rake.y*.225,accent if model in LOW_ROOF else saddle.lightened(.135),.00245)
		var stem:=base+Vector3(.089*s,.46,.04)
		strip(stem,stem+Y*.113,trim,.008)
		var rail:=base+Vector3(.159*s,-.24,-.22)
		part(rail,Vector3(.051,.069,.542),INK,.009)
		strip(rail+Y*.033-Z*.251,rail+Y*.033+Z*.253,trim,.006)
	# Height-adjustable belt loop, webbing, sliding tongue and receiver.
	var loop:=Vector3(.669,.399,.084)
	part(loop+X*.028,Vector3(.062,.16,.085),SOFT,.013)
	part(loop,Vector3(.044,.085,.08),INK,.012)
	body.paint(trim,.33,.71)
	body.rod(loop-X*.023+Y*.013,loop-X*.026+Y*.013,.012,-1.,16)
	strip(loop+Vector3(-.027,-.019,-.031),loop+Vector3(-.027,-.019,.031),trim,.005)
	body.paint(Color("454953"),.68,.015,0.,int(Surface.BELT))
	body.box(Vector3(.634,.125,.084),Vector3(.004,.512,.046),Basis(Z,-.044))
	part(Vector3(.63,.129,.084),Vector3(.012,.04,.066),INK,.005)
	part(Vector3(.623,.103,.084),Vector3(.005,.037,.03),trim,.002)
	part(Vector3(.62,.101,.084),Vector3(.002,.009,.019),INK,.001)
	var latch:=Transform3D(Basis(X,.37),Vector3(.12,-.054,.045))
	part(latch.origin,Vector3(.046,.128,.062),INK,.009,latch.basis)
	part(latch*Vector3(0,.064,-.012),Vector3(.034,.012,.027),Color("d14126"),.003,latch.basis)
	part(latch*Vector3(0,.064,.011),Vector3(.033,.003,.009),trim,.001,latch.basis)
	part(latch*Vector3(0,.066,.011),Vector3(.029,.002,.005),Color("060708"),.001,latch.basis)
	for j in 3:
		strip(latch*Vector3(-.011,.07,-.019+.006*j),latch*Vector3(.011,.07,-.019+.006*j),Color("812410"),.0009)
	# Suede sweep and brushed fascia.
	_pad(Vector3(.406,.125,-.755),Vector3(.144,.047,.066),saddle)
	part(Vector3(.419,.116,-.684),Vector3(.238,.059,.015),INK,.007)
	for j in 17:
		part(Vector3(.313+j*.0132,.115,-.674),Vector3(.006,.043,.008),trim,.0015,Basis(Z,-.28))
	var badge:=Kit.label(self,preload("res://scripts/traffic_models.gd").NAMES[model],Vector3(.472,.055,-.672),44,WHITE,.87,Vector3.ZERO,Ui.head)
	badge.pixel_size=.000247

# A square insert around a real 80 mm deep cutout. All four corners
# coincide with the console slabs. There is no flat panel under the lip.
func _cup(c:Vector3):
	var start:=body._pos.size()
	body.paint(SOFT,.31,.25,0.,int(Surface.INLAY))
	for i in 33:
		var a:=TAU*i/32.
		var d:=Vector3(cos(a),0,sin(a))
		for r:float in [.059,.076/maxf(absf(d.x),absf(d.z))]:
			var p:=c+d*r
			body._v(p,Y,Vector2(p.x,p.z),Vector2(999.,999.))
		if i:
			var k:=start+i*2
			body._idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	body.paint(Color("161b21"),.48,.068)
	body.turned(c,[Vector2(.045,-.081),Vector2(.051,-.076),Vector2(.056,-.013),
		Vector2(.057,-.004),Vector2(.059,0)],32,Basis.IDENTITY,true)
	body.paint(trim,.245,.8)
	body.ring(c,Y,.0605,.003,32,6)
	body.paint(INK,.51,.02)
	body.rod(c-Y*.085,c-Y*.08,.049,-1.,24)
	for r:float in [.019,.036]:body.ring(c-Y*.08,Y,r,.0018,24,4)
	for i in 3:
		var rot:=Basis(Y,i*TAU/3.)
		body.paint(SOFT,.48,.09)
		body.bevel(c+rot*Vector3(.051,-.026,0),Vector3(.017,.051,.032),rot*Basis(Z,-.127),.004)
		body.paint(INK,.44,.08)
		for k in 3:
			body.box(c+rot*Vector3(.041,-.024+(k-1)*.006,0),Vector3(.004,.003,.023),rot)

func _selector(c:Vector3):
	body.paint(INK,.33,.19)
	body.rod(c-Y*.006,c+Y*.008,.063,.058,36)
	body.paint(trim,.24,.77)
	body.ring(c+Y*.003,Y,.061,.0021,36,5)
	body.turned(c,[Vector2(.052,.006),Vector2(.052,.012),Vector2(.043,.016),Vector2(.043,.053),
		Vector2(.041,.057),Vector2(.038,.061),Vector2(.034,.061)],40)
	body.paint(INK,.435,.16)
	body.rod(c+Y*.019,c+Y*.049,.044,-1.,40,false)
	body.rod(c+Y*.058,c+Y*.062,.036,-1.,40)
	# A scalloped aluminium grip under the inset gear indicator.
	for i in 36:
		var rot:=Basis(Y,TAU*i/36.)
		strip(c+rot*Vector3(.044,.019,0),c+rot*Vector3(.044,.049,0),trim,.00194)
	for j in 13:
		var b:=Basis(Y,(j-6)*.239)*Basis(X,-PI*.5)
		body.paint(accent if j%3==0 else EDGE,.32,.43,.59 if j%3==0 else .0)
		body.panel(c+b.y*.07+Y*.0009,Vector2(.0028,.011 if j%3==0 else .005),b)
	body.paint(accent,.29,.33,.96)
	body.ring(c+Y*.062,Y,.031,.0011,36,4)
	panels.paint(WHITE,.17,.0,0.,3)
	panels.panel(c+Y*.063,Vector2(.042,.042),Basis(X,-PI*.5))

# Centre tunnel. The well skirts straddle the gap between the two slabs.
func _console():
	part(Vector3(.004,-.246,-.224),Vector3(.22,.215,1.038),SOFT,.028)
	for s:float in [-1.,1.]:
		part(Vector3(.004+s*.093,-.104,-.224),Vector3(.034,.109,1.038),saddle,.007)
		part(Vector3(.004+s*.093,-.054,-.301),Vector3(.034,.014,.744),trim,.003)
		body.paint(SOFT,.31,.25,0.,int(Surface.INLAY))
		body.box(Vector3(.004+s*.084,-.047,-.301),Vector3(.016,.012,.744))
		strip(Vector3(.004+s*.102,-.046,-.641),Vector3(.004+s*.102,-.046,-.054),INK,.002)
	body.paint(SOFT,.31,.25,0.,int(Surface.INLAY))
	body.box(Vector3(.004,-.094,-.513),Vector3(.152,.106,.32))
	body.box(Vector3(.004,-.094,.115),Vector3(.152,.106,.328))
	for z:float in [-.277,-.125]:_cup(Vector3(.004,-.041,z))
	_selector(Vector3(.004,-.041,-.468))
	var row:=Vector3(.004,-.04,-.375)
	part(row,Vector3(.146,.01,.032),INK,.004)
	for j in 3:
		var p:=row+X*(j-1)*.046+Y*.006
		part(p,Vector3(.042,.011,.028),SOFT,.003)
		var top:=Basis(X,-PI*.5)
		if j==1:
			_mark(p+Y*.006,top,[Vector2(-6,0),Vector2(0,6),Vector2(6,0),Vector2(0,-6),Vector2(-6,0)],accent)
		else:
			var dir:=float(j-1)
			_mark(p+Y*.006,top,[Vector2(-4*dir,5),Vector2(3*dir,0),Vector2(-4*dir,-5)],WHITE)
	part(Vector3(.004,-.084,.155),Vector3(.187,.144,.369),INK,.027)
	part(Vector3(.004,-.034,.155),Vector3(.188,.019,.371),trim,.005)
	part(Vector3(.004,-.025,-.032),Vector3(.071,.017,.013),SOFT,.003)
	_pad(Vector3(.004,.003,.156),Vector3(.095,.031,.186),saddle,Basis.IDENTITY,false,Surface.ARMREST)
	for s:float in [-1.,1.]:
		var p:=Vector3(.004+s*.079,.029,.154)
		strip(p-Z*.132,p+Z*.132,saddle.lightened(.17),.0018)

func _grip():
	# A closed, slightly flat-bottomed leather wrap. UVs are in metres
	# along and around the grip, so the inner baseball seam turns with it.
	body.paint(SOFT,.613,.014,0.,int(Surface.GRIP))
	var start:=body._pos.size()
	for j in 81:
		var a:=j*TAU/80.
		var crosshair:=absf(sin(a))
		var thumb:=exp(-pow((crosshair-.904)*16.,2.))*smoothstep(.12,.35,cos(a))
		var span:=.0188+.0048*smoothstep(.804,.987,crosshair)+.004*thumb
		var h:=.162*cos(a)
		var cut:=.736 if model in LOW_ROOF else .424
		var p:=Vector3(.162*sin(a),h+cut*maxf(0.,-.117-h),0.)
		var radial:=Vector3(sin(a)*(1.-cut if h<-.117 else 1.),cos(a),0).normalized()
		p-=radial*thumb*.0037
		for k in 13:
			var t:=k*TAU/12.
			var n:=radial*cos(t)+Z*sin(t)
			body._v(p+n*span,n,Vector2(.162*a,t*.019),Vector2(999.,999.))
	for j in 80:
		for k in 12:
			var a:=start+j*13+k
			body._idx.append_array(PackedInt32Array([a,a+13,a+1,a+1,a+13,a+14]))

func _wheel():
	body=F.new()
	_grip()
	for i in [-1.,1.]:
		var side:float=i
		var a:=Vector3(side*.143,-.022,0.)
		_pad(a,Vector3(.037,.054,.024),SOFT,Basis(Z,side*.165),true)
		part(Vector3(side*.107,-.021,0.),Vector3(.095,.059,.032),trim,.011,Basis(Z,side*.22))
		part(Vector3(side*.104,-.018,.014),Vector3(.066,.048,.023),INK,.007)
		var roller:=Vector3(side*.102,-.018,.031)
		strip(roller-X*.019,roller+X*.019,trim,.0074)
		for q in 8:
			body.paint(INK,.34,.35)
			body.ring(roller+X*(q-3.5)*.0036,X,.00742,.0008,10,4)
		for q in [-1.,1.]:
			var key:Vector3=roller+Y*q*.015
			part(key,Vector3(.043,.01,.005),SOFT,.002)
			if side>0.:
				_mark(key+Z*.003,Basis.IDENTITY,[Vector2(-4,-2*q),Vector2(0,2*q),Vector2(4,-2*q)],accent)
			else:
				_mark(key+Z*.003,Basis.IDENTITY,[Vector2(-4,0),Vector2(4,0)])
				if q>0.:_mark(key+Z*.003,Basis.IDENTITY,[Vector2(0,-3),Vector2(0,3)])
		# Forged lower spoke with an inlaid channel and fitted fastener.
		var spoke:=Transform3D(Basis(Z,side*.407)*Basis(X,-.12),Vector3(side*.049,-.082,-.002))
		part(spoke.origin,Vector3(.034,.114,.019),trim,.006,spoke.basis)
		part(spoke*Vector3(0,-.008,.009),Vector3(.021,.084,.007),INK,.003,spoke.basis)
		var fastener:Vector3=spoke*Vector3(0,-.031,.013)
		body.paint(EDGE,.26,.72)
		body.rod(fastener,fastener+spoke.basis.z*.002,.0046,-1.,10)
		body.paint(INK,.46,.19)
		body.rod(fastener+spoke.basis.z*.002,fastener+spoke.basis.z*.003,.0026,-1.,6)
		# The paddle, its machined grip and its legend rotate together.
		var paddle:=Transform3D(Basis(Z,side*.17),Vector3(side*.118,.026,-.053))
		part(paddle.origin,Vector3(.035,.113,.018),EDGE,.007,paddle.basis)
		part(paddle*Vector3(0,.013,.009),Vector3(.025,.077,.005),INK,.002,paddle.basis)
		strip(Vector3(side*.052,.001,-.019),Vector3(side*.118,.004,-.055),INK,.012)
		for k in 6:
			var p:=paddle*Vector3(0,.023-.005*k,.012)
			strip(p-paddle.basis.x*.01,p+paddle.basis.x*.01,trim,.0012)
		var sign_at:=paddle*Vector3(0,.04,.0125)
		_mark(sign_at,paddle.basis,[Vector2(-6,0),Vector2(6,0)],accent,1.85)
		if side>0.:_mark(sign_at,paddle.basis,[Vector2(0,-6),Vector2(0,6)],accent,1.85)
		if model in LOW_ROOF:
			var button:=Vector3(side*.092,-.061,.009)
			body.paint(INK,.37,.28)
			body.rod(button-Z*.023,button+Z*.012,.013,-1.,16)
			body.paint(trim,.246,.71)
			body.ring(button+Z*.012,Z,.012,.0012,16,5)
			body.paint(Color("b3341b") if side>0. else SOFT,.37,.08)
			body.rod(button+Z*.012,button+Z*.015,.0098,.009,16)
			_mark(button+Z*.0155,Basis.IDENTITY,[Vector2(-4,0),Vector2(4,0)])
	_pad(Vector3(0,-.009,.004),Vector3(.086,.068,.033),trim)
	_pad(Vector3(0,-.009,.016),Vector3(.082,.064,.034),SOFT)
	body.paint(INK,.39,.42)
	body.rod(Z*.048-Y*.008,Z*.054-Y*.008,.032,-1.,32)
	body.paint(trim,.27,.73)
	body.ring(Z*.054-Y*.008,Z,.031,.0016,30,5)
	body.ring(Z*.054-Y*.008,Z,.027,.0006,30,4)
	for j in 3:
		part(Vector3((j-1)*.014,-.007,.056),Vector3(.008,.028,.004),accent if j==1 else trim,.002,Basis(Z,-.42))
	rim=body.place(self,"Steering",skin)
	rim.position=Vector3(AXIS,.009,-.47)

func update(dt:float,v,speed:float,steer:float):
	if mirror_deck!=v.deck:
		mirror_deck=v.deck
		var path:=Capture.PATH%mirror_deck
		var ready:=ResourceLoader.exists(path)
		skin.set_shader_parameter("has_capture",ready)
		if ready:skin.set_shader_parameter("skyline_map",load(path))
	var mode:="P" if speed<.35 else ("R" if v.velocity.dot(v.basis.z)>1. else "D")
	if gear.text!=mode:
		Kit.Type.update(gear,mode)
		display.set_shader_parameter("drive_mode",0 if mode=="P" else (1 if mode=="R" else 2))
	turn=lerpf(turn,clampf(steer,-1.,1.)*.86,1.-exp(-dt*9.))
	rim.basis=Basis(X,-.287)*Basis(Z,turn)
	display.set_shader_parameter("speed",speed*3.6)
	display.set_shader_parameter("hull",float(v.hull.integrity)*.01)
	travel=fposmod(travel+dt*speed*.09375,1.)
	display.set_shader_parameter("trajectory",Vector2(turn,travel))
