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
const ACCENTS:=[Color("ed975e"),Color("8cdbff"),Color("e9bf78"),Color("71dde2"),Color("e6c683"),Color("9bd1b9")]
const LEATHER:=[Color("60352e"),Color("333d4a"),Color("5a5143"),Color("223541"),Color("79523e"),Color("494440")]
var panels:=F.new()
var body:=F.new()
var skin:ShaderMaterial
var display:ShaderMaterial
var rim:MeshInstance3D
var model:=-1
var look:=Vector2.ZERO
var turn:=0.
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

func build(kind:int):
	if model==kind:return
	for node in get_children():
		remove_child(node)
		node.queue_free()
	model=kind
	accent=ACCENTS[kind]
	saddle=LEATHER[kind].darkened(.21)
	trim=Color("9c8871") if kind in [0,4] else EDGE
	body=F.new()
	panels=F.new()
	skin=Mats.sm("traffic_trim")
	display=Mats.sm("traffic_gauges",{"accent":accent})
	_dashboard()
	_doors()
	_console()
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
	gear=Kit.label(self,"P",Vector3(AXIS-.068,.19,-.672),48,accent,1.,Vector3(-12.,0.,0.),Ui.mono)
	gear.pixel_size=.000403
	for j in 2:
		var x:float=[.103,.192][j]
		var title:=Kit.label(self,["NAV","SYSTEM"][j],Vector3(x,.024,-.625+(x-.103)*.24),32,WHITE,.84,Vector3(-13.,-14.,0.),Ui.mono)
		title.pixel_size=.000238
	part(Vector3(0,-.081,-.941),Vector3(1.733,.347,.518),SOFT,.066)
	part(Vector3(0,.092,-.997),Vector3(1.759,.142,.572),INK,.048)
	part(Vector3(0,.143,-1.039),Vector3(1.744,.064,.569),SOFT,.028)
	part(Vector3(0,.042,-.714),Vector3(1.734,.095,.071),saddle,.023)
	strip(Vector3(-.855,.081,-.676),Vector3(.855,.081,-.676),trim,.0041)
	strip(Vector3(-.853,.013,-.676),Vector3(.846,.013,-.676),accent,.0023,.83)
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
		for i in 5:
			part(Vector3(px,.092+.012*i,-.692),Vector3(.229,.004,.026),EDGE,.001,Basis(X,-.29))
		part(Vector3(px,.114,-.679),Vector3(.026,.014,.016),trim,.003)
		# A stitch follows the leather crash rail.
		for j in 68:
			var at:=Vector3(side*(.026+j*.0118),.033,-.677)
			strip(at,at+X*side*.0068,Color("d3ac87"),.00082)
	part(Vector3(AXIS,.192,-.862),Vector3(.52,.147,.279),SOFT,.039)
	part(Vector3(AXIS,.263,-.785),Vector3(.488,.038,.177),INK,.016,Basis(X,.068))
	_screen(1,Transform3D(Basis(X,-.208),Vector3(AXIS,.183,-.692)),Vector2(.433,.14))
	var centre:=Transform3D(Basis(Y,-.25)*Basis(X,-.23),Vector3(.103,.115,-.658))
	_screen(2,centre,Vector2(.299,.175))
	for side in [-1.,1.]:
		var dial:Vector3=centre*Vector3(.123*side,-.129,.024)
		body.paint(trim,.3,.82)
		body.rod(dial-Z*.054,dial,.022,-1.,24)
		body.paint(INK,.41,.27)
		body.rod(dial,dial+Z*.003,.018,-1.,24)
		strip(dial+Z*.004,dial+Y*.013+Z*.004,accent,.0015,1.1)
	for j in 7:
		var at:=centre*Vector3((j-3)*.026,-.127,.015)
		part(at,Vector3(.023,.026,.029),INK,.003,centre.basis)
		strip(at+Z*.016-X*.005,at+Z*.016+X*.005,accent,.0013,1.2)
	part(Vector3(.462,-.048,-.689),Vector3(.481,.142,.031),saddle,.012)
	part(Vector3(.473,-.016,-.664),Vector3(.112,.016,.018),EDGE,.004)
	strip(Vector3(AXIS,-.034,-.724),Vector3(AXIS,.017,-.457),INK,.046)
	for index in [0,1,2]:
		var text_pos:=Vector3(AXIS+float(index-1)*.137,.144,-.675)
		var label:=Kit.label(self,["PWR","KM/H","HULL"][index],text_pos,36,WHITE,.91,Vector3(-12.,0.,0.),Ui.mono)
		label.pixel_size=.000237
	for side in [-1.,1.]:
		var lever:Vector3=Vector3(AXIS+side*.06,.037,-.553)
		strip(lever,lever+X*side*.134,INK,.013)
		strip(lever+X*side*.104,lever+X*side*.151,SOFT,.018)
		strip(lever+X*side*.147,lever+X*side*.151,trim,.0184)

func _doors():
	part(Vector3(0,-.434,-.156),Vector3(1.767,.071,1.624),INK,.019)
	for side in [-1.,1.]:
		var x:float=side
		part(Vector3(x*.84,-.138,-.209),Vector3(.099,.432,1.723),SOFT,.043)
		part(Vector3(x*.808,-.085,-.207),Vector3(.068,.194,1.189),saddle,.029)
		part(Vector3(x*.767,-.175,-.117),Vector3(.137,.079,.54),SOFT,.031)
		strip(Vector3(x*.775,.022,-.781),Vector3(x*.775,.022,.423),accent,.0021,.79)
		strip(Vector3(x*.765,-.041,-.496),Vector3(x*.765,-.069,-.311),trim,.013)
		for j in 3:part(Vector3(x*.731,-.128,-.296+.052*j),Vector3(.041,.018,.039),INK,.003)
		# Reinforced windshield header, A-pillar liner and passenger side vent.
		var cap:=.686 if model==0 else .787
		strip(Vector3(x*.776,.083,-1.449),Vector3(x*.686,cap,-.791),SOFT,.051)
		strip(Vector3(x*.726,.168,-1.307),Vector3(x*.648,cap,-.784),trim,.005)
		part(Vector3(x*.34,cap-.03,-.637),Vector3(.481,.041,.182),SOFT,.018)
		strip(Vector3(x*.752,cap-.035,-.71),Vector3(x*.769,cap-.036,.415),INK,.046)
		strip(Vector3(x*.752,cap-.071,-.653),Vector3(x*.769,cap-.072,.415),trim,.0037)
		strip(Vector3(x*.739,.075,.012),Vector3(x*.725,cap,.097),SOFT,.031)
		# Stamped door pulls with a recessed surround and tweeter grille.
		part(Vector3(x*.772,-.06,-.405),Vector3(.031,.066,.243),INK,.014)
		strip(Vector3(x*.751,-.049,-.492),Vector3(x*.751,-.062,-.318),trim,.009)
		for j in 47:
			var v:=Vector3(x*.769,-.116,-.661+.022*j)
			strip(v,v+Z*.011,Color("cfaf90"),.00073)
	# Roof console and anti-glare inner rear-view mirror.
	var ht:=.578 if model==0 else .633
	part(Vector3(0,ht+.076,-.611),Vector3(.157,.044,.202),SOFT,.015)
	strip(Vector3(0,ht+.06,-.668),Vector3(0,ht,-.612),INK,.014)
	var b:=Basis(Y,-.223)*Basis(X,-.068)
	part(Vector3(0,ht,-.618),Vector3(.231,.071,.04),INK,.019,b)
	part(Vector3(0,ht,-.618)+b.z*.019,Vector3(.218,.059,.008),Color("334651"),.004,b)
	part(Vector3(.043,ht-.029,-.58),Vector3(.007,.003,.002),accent,.0006)

# Centre tunnel, drive mode selector and dual cup wells.
func _console():
	part(Vector3(.004,-.213,-.224),Vector3(.22,.304,1.038),SOFT,.039)
	part(Vector3(.004,-.065,-.301),Vector3(.198,.028,.743),trim,.012)
	part(Vector3(.004,-.049,-.301),Vector3(.184,.013,.719),INK,.005)
	for z in [-.27,-.125]:
		body.paint(EDGE,.28,.7)
		body.ring(Vector3(.004,-.044,z),Y,.061,.0031,22,5)
		body.paint(SOFT,.59,.08)
		body.rod(Vector3(.004,-.043,z),Vector3(.004,-.041,z),.053,-1.,24)
	body.paint(trim,.32,.64)
	body.rod(Vector3(.004,-.048,-.473),Vector3(.004,.019,-.473),.047,.039,28)
	body.paint(INK,.36,.32)
	body.rod(Vector3(.004,.019,-.473),Vector3(.004,.022,-.473),.034,-1.,24)
	for i in 20:
		var a:=TAU*i/20.
		strip(Vector3(.044*cos(a),-.024,-.473+.044*sin(a)),Vector3(.04*cos(a),.01,-.473+.04*sin(a)),EDGE,.0022)
	part(Vector3(.004,-.052,.162),Vector3(.215,.13,.378),saddle,.044)

func _wheel():
	body=F.new()
	body.paint(SOFT,.66,.013)
	body.ring(Vector3.ZERO,Z,.162,.0187,56,10)
	for i in [-1.,1.]:
		var side:float=i
		var a:=Vector3(side*.143,-.022,0.)
		body.ball(a,Vector3(.038,.056,.023),12,6)
		part(Vector3(side*.107,-.021,0.),Vector3(.095,.059,.032),trim,.011,Basis(Z,side*.22))
		part(Vector3(side*.104,-.018,.014),Vector3(.066,.048,.023),INK,.007)
		for q in 3:
			part(Vector3(side*.102,-.031+q*.013,.028),Vector3(.049,.01,.005),SOFT,.002)
			strip(Vector3(side*.101,-.031+q*.013,.031),Vector3(side*.116,-.031+q*.013,.031),WHITE,.0011,.67)
		strip(Vector3(side*.03,-.038,-.011),Vector3(side*.067,-.148,0),trim,.0094)
		part(Vector3(side*.118,.026,-.053),Vector3(.035,.113,.018),EDGE,.007,Basis(Z,side*.17))
	for i in 4:
		strip(Vector3((i-1.5)*.004,.159,-.015),Vector3((i-1.5)*.004,.159,.016),accent,.004)
	part(Vector3(0,-.009,.014),Vector3(.159,.125,.065),SOFT,.026)
	for j in 3:
		part(Vector3((j-1)*.014,-.007,.047),Vector3(.008,.028,.004),trim,.002,Basis(Z,-.42))
	rim=body.place(self,"Steering",skin)
	rim.position=Vector3(AXIS,.009,-.47)

func update(dt:float,v,speed:float,steer:float):
	var mode:="P" if speed<.35 else ("R" if v.velocity.dot(v.basis.z)>1. else "D")
	if gear.text!=mode:gear.text=mode
	turn=lerpf(turn,clampf(steer,-1.,1.)*.86,1.-exp(-dt*9.))
	rim.basis=Basis(X,-.287)*Basis(Z,turn)
	display.set_shader_parameter("speed",speed*3.6)
	display.set_shader_parameter("hull",float(v.hull.integrity)*.01)
