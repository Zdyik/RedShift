extends RefCounted
## Four domestic building traditions. A plan occupies the bay east of
## the entry, leaving the egress spine and both window approaches clear.
const F=preload("res://scripts/relay_forge.gd")
const C=preload("res://scripts/cargo_list.gd")
const Plants=preload("res://scripts/relay_botany.gd")
const Furniture=preload("res://scripts/relay_furniture.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BRASS:=Color("bc945d")
const IRON:=Color("1f2934")
const MILK:=Color("e5d9c0")
const ALLOY:=Color("8897a6")
const SHADE:=[Color("3c624d"),Color("225768"),Color("99452a"),Color("394462")]
const INK:=[Color("263f35"),Color("16404c"),Color("713425"),Color("212e46")]
const PALE:=[Color("d6cdaf"),Color("abd0c6"),Color("d9aa80"),Color("abc2ce")]
const LIGHT:=[Color("ffe0af"),Color("bde9e2"),Color("ffbf83"),Color("bccfff")]
var k
var f:F
var shell:F
var region:int
var plan:int
var variant:int
var alternate:=false
var tone:Color
var pale:Color
var shade:Color
var metal:Color
var light:Color
var rng:=RandomNumberGenerator.new()

func box(c:Color,p:Vector3,size:Vector3,finish:=25,turn:=Basis.IDENTITY,radius:=0.):
	var stock:=finish==32 and (c==BRASS or c==ALLOY)
	shell.paint(c,.33 if stock else .5,.87 if stock else .12,0.,finish)
	# Reserve the round profile for exposed worktops and hand-level fittings.
	if finish==23 and size.x>=.74 and size.y>=.035 and size.y<=.128 and size.z>.16:
		# Shelves and serving boards retain the flat, load-bearing top.
		shell.board(p,size,turn,maxf(.007,radius),.68)
	elif radius>0.:
		shell.soft_box(p,size,radius,turn)
	elif finish in [23,27,32] and size[size.min_axis_index()]>.037 and size[size.max_axis_index()]<3.25:
		shell.bevel(p,size,turn,.009 if finish==23 else .014)
	else:shell.box(p,size,turn)

func beam(p:Vector3,size:Vector3,glow:=1.25):
	f.paint(light,.39,.16,glow)
	f.box(p,size)

func post(a:Vector3,b:Vector3,r:float,c:Color):
	f.paint(c,.39,.54)
	f.rod(a,b,r,-1.,10)

func build(kit,deck:int,v:int):
	k=kit
	f=k.f
	shell=k.shell
	region=deck-3
	variant=v
	alternate=(k.kind+region)%2==1
	rng.seed=deck*821+k.kind*23+v
	light=LIGHT[region]
	pale=PALE[region]
	tone=SHADE[region].lerp(k.accent,.22 if not v else .39)
	shade=INK[region]
	metal=BRASS if region%2==0 else ALLOY
	plan=0 if k.kind==0 else 1+posmod(k.kind+[2,0,1,1][region]+v*2,4)
	k.layout=plan
	envelope()
	if alternate:salon()
	else:
		match region:
			0:cedar()
			1:tide()
			2:mesa()
			3:polar()
	station()
	match plan:
		0:bed()
		1:banquette(false)
		2:banquette(true)
		3:studio()
		4:library()

func envelope():
	# A dropped ceiling, a wood or clay floor and a woven threshold.
	box(pale.lerp(MILK,.56),Vector3(-2.145,3.576,-2.87),Vector3(10.48,.034,5.28),28)
	k._register(Vector3(-2.86,3.551,-.66))
	for sign_ in [-1.,1.]:
		var rail:=Vector3(-2.145,3.495,-2.87+sign_*2.474)
		box(shade,rail,Vector3(10.21,.137,.245),23)
		beam(rail-Y*.067-Z*sign_*.085,Vector3(10.13,.012,.026),.89)
	var oak:=region==0 or region==3
	var floor_tint:Color=[Color("dbb88e"),Color("8eaaa8"),Color("a46548"),Color("939999")][region]
	shell.paint(floor_tint,.5,(plan+1)*.1,0.,(29 if alternate else 22) if oak else (30 if region==1 else 4))
	shell.box(Vector3(-2.13,.004,-2.868),Vector3(10.47,.007,5.33))
	var width:float=[2.11,1.68,1.49,2.28][region]
	var rug:=Vector3(-1.08,.012,-2.8)
	if alternate and region==0:
		var center:=Vector3(-1.08,.009,-2.967)
		shell.paint(tone,.83,0.,0.,24)
		shell.rod(center,center+Y*.006,1.414,-1.,48)
		for r in [1.238,1.276,1.346]:
			shell.paint(pale,.65,.08,0.,24)
			shell.ring(center+Y*.006,Y,r,.009,44,4)
	elif region==1:
		for j in 3:
			var center:=Vector3(-1.08,.009,-1.32-j*1.49)
			shell.paint(tone,.6,.2,0.,24)
			shell.rod(center,center+Y*.006,.72,-1.,40)
			shell.paint(pale,.7,.2,0.,24)
			shell.ring(center+Y*.006,Y,.65,.009,36,4)
	elif region==3:
		for j in 9:
			var a:=rug+Z*(j-4)*.437
			box(shade if j%3==0 else tone,a,Vector3(width,.008,.413),24)
			box(ALLOY,a+Y*.005,Vector3(.083,.005,.402),32)
	else:runner(rug,width)
	trim_walls()

func runner(rug:Vector3,width:float):
	box(shade,rug,Vector3(width,.008,4.17),24)
	box(tone,rug+Y*.005,Vector3(width-.17,.004,4.),24)
	for side in [-1.,1.]:
		box(pale,rug+Vector3(side*(width*.5-.117),.009,0),Vector3(.012,.002,3.98),24)
		for j in 5:
			box(pale,rug+Vector3(0,.009,side*(1.69+j*.045)),Vector3(width-.26,.002,.014 if j%2 else .024),24)

func trim_walls():
	# Accent walls terminate at the door jamb, clear of the retracting panel.
	k.contact(Vector3(1.574,0,-5.535),Vector2(3.065,.064),.31,.6)
	k.contact(Vector3(3.096,0,-2.94),Vector2(.071,5.235),.31,.6)
	box(IRON,Vector3(1.574,.053,-5.495),Vector3(3.065,.094,.033),32)
	box(IRON,Vector3(3.058,.053,-2.94),Vector3(.035,.094,5.235),32)
	box(shade,Vector3(1.574,1.784,-5.535),Vector3(3.065,3.541,.053),25)
	box(shade,Vector3(3.096,1.78,-2.94),Vector3(.056,3.54,5.235),25)
	for h in [.11,3.38]:
		box(metal,Vector3(1.55,h,-5.49),Vector3(3.,.026,.02),32)
		box(metal,Vector3(3.035,h,-2.932),Vector3(.018,.026,5.11),32)
	for j in 3:
		var p:=Vector3(-1.02,3.513,-1.43-j*1.42)
		f.paint(IRON)
		f.rod(p,p+Y*.055,.147,-1.,20)
		f.paint(light,.32,.1,.92)
		f.rod(p-Y*.011,p,.114,-1.,18)
		f.paint(metal,.36,.67)
		f.ring(p-Y*.009,Y,.122,.006,24,5)
	# The fixed reveal and cloth are outside the slide pocket.
	for j in 5:
		box(tone,Vector3(-5.8+j*.078,1.68,-.208),Vector3(.077,3.31,.08+.07*(j%2)),24,Basis(Y,.28))
	if variant:
		for j in 4:
			box(pale,Vector3(-4.82,3.29-j*.099,-.178),Vector3(1.18,.061,.13),23,Basis(X,.36))

func cedar():
	# Shoji screen, dark rails and a fan of wood rafters.
	var cedar_wood:=Color("895233")
	for j in 16:
		var pos:=Vector3(3.04,1.95,-5.01+j*.289)
		if j<4 or j>10:
			box(MILK,pos,Vector3(.03,2.54,.275),23)
		else:
			box(cedar_wood,pos+Y*1.048,Vector3(.063,.444,.275),23)
			box(cedar_wood,pos-Y*1.156,Vector3(.063,.228,.275),23)
	# A recessed alcove with a tokonoma shelf, hanging scroll and a
	# single glazed vessel. Keep the display within the wall return.
	var alcove:=Vector3(3.,1.833,-2.987)
	for s in [-1.,1.]:
		box(cedar_wood,alcove+Z*s*1.011,Vector3(.145,1.979,.092),23)
		box(cedar_wood,alcove+Y*s*.957,Vector3(.17,.086,2.121),23)
	beam(alcove+Vector3(-.055,.906,0),Vector3(.022,.016,1.922),.59)
	var scroll:=alcove+Vector3(.006,.051,-.245)
	box(Color("a26a3c"),scroll,Vector3(.023,1.54,.81),15)
	shell.paint(MILK,.81,0.,0.,20)
	shell.panel(scroll-X*.014,Vector2(.714,1.241),Basis(Y,-PI*.5),0)
	for s in [-1.,1.]:
		post(scroll+Vector3(0,.766*s,-.454),scroll+Vector3(0,.766*s,.454),.021,metal)
	var vase:=alcove+Vector3(-.037,-.911,.559)
	shell.paint(Color("588580"),.4,0.,0.,17)
	shell.turned(vase,[Vector2(.071,0),Vector2(.118,.137),Vector2(.094,.231),
		Vector2(.038,.296),Vector2(.035,.376),Vector2(.047,.403)],16)
	Plants.tuft(f,vase+Y*.386,.397,2,10,true)
	for j in 3:
		var p:=Vector3(1.57,1.92,-5.45)+X*(j-1)*.87
		box(pale,p,Vector3(.829,2.47,.052),24)
		for l in 8:box(shade,p+Vector3(0,l*.302-1.04,.043),Vector3(.838,.021,.044),23)
		for l in 4:box(shade,p+Vector3(l*.267-.398,0,.04),Vector3(.024,2.49,.038),23)
	for j in 12:
		box(Color("976044"),Vector3(1.59,3.48,-.58-.42*j),Vector3(3.01,.135,.113),23)
	for j in 2:lantern(Vector3(1.04+j*1.21,2.72+j*.28,-3.22),.27-j*.067)
	for j in 3:
		var p:=Vector3(2.786,2.42+.156*cos(j*2.1),-1.05-j*.418)
		for s in [-1.,1.]:
			post(p+Y*.118+Z*s*.094,Vector3(2.786,3.232,p.z),.005,metal)
		post(Vector3(2.786,3.232,p.z),Vector3(2.786,3.538,p.z),.008,metal)
		Plants.pot(f,p,.52+.051*j,j)

# Layered paper transmits less light near the shade caps and the seams.
# Tint the original vertices, retaining one surface for all shades.
func paper_lantern(p:Vector3,r:float,suite:bool):
	var paper:F=shell if suite else f
	var start:=paper._pos.size()
	if suite:paper.paint(light,.79,0.,0.,12)
	else:paper.paint(light,.72,.0,.64)
	paper.ball(p,Vector3(r,r*1.21,r),32,18)
	for i in range(start,paper._pos.size()):
		var d:Vector3=paper._pos[i]-p
		var h:=d.y/(r*1.21)
		var angle:=atan2(d.z,d.x)
		var cap:=smoothstep(.46,.992,absf(h))
		var seam:=pow(absf(cos(angle*4.)),16.)
		var transmission:=.846-.187*cap-.061*seam-.09*h
		paper._col[i]=light.lerp(Color("c08345"),.37*cap)*transmission

func lantern(p:Vector3,r:float):
	post(p,p+Y*(3.56-p.y),.012,IRON)
	paper_lantern(p,r,false)
	f.paint(BRASS,.38,.62)
	for j in range(-6,7,2):
		var angle:=j*PI/18.
		f.ring(p+Y*r*1.21*sin(angle),Y,r*cos(angle)+.0007,.0032,32,4)
	f.rod(p-Y*r*1.25,p-Y*r*1.16,r*.32,-1.,12)
	f.rod(p+Y*r*1.14,p+Y*r*1.244,r*.331,r*.196,16)
	f.rod(p+Y*(3.493-p.y),p+Y*(3.55-p.y),.046,.08,16)

func tide():
	# Glazed tile wall and a brass-rimmed current chart.
	box(tone,Vector3(3.038,1.81,-2.94),Vector3(.051,3.23,5.06),26)
	for j in 9:
		var p:=Vector3(1.55,3.37+.101*sin(j*.76),-.65-j*.55)
		box(pale,p,Vector3(3.04,.09,.39),25,Basis(X,-.11*cos(j*.76)))
		beam(p-Y*.051,Vector3(2.96,.016,.026),.67)
	var centre:=Vector3(1.57,2.02,-5.427)
	f.paint(Color("102637"),.22,.36)
	f.rod(centre-Z*.06,centre,.985,-1.,48)
	for j in 4:
		f.paint(BRASS if j==1 else ALLOY,.26,.66)
		f.ring(centre+Z*.02,Z,.915+.044*j,.019,52,5)
	for j in 13:
		var a:=centre+Y*(j-6)*.095
		var w:=sqrt(.73-pow((j-6)*.096,2.))
		f.paint(Color("62bbc7").lerp(MILK,j/15.),.37,.41,.35)
		var path:=[]
		for m in 17:path.append(a+Vector3((m/8.-1.)*w,.071*sin(j*.41+m*.51),.02))
		f.pipe(path,.012,4)
	for j in 3:
		var p:=Vector3(2.74,2.37+j*.161,-1.57-j*.49)
		post(p,p+Y*(3.5-p.y),.014,ALLOY)
		f.paint(light,.15,.23,1.13)
		f.ball(p,Vector3(.106,.222,.106))

func mesa():
	box(pale,Vector3(1.57,1.81,-5.47),Vector3(3.01,3.28,.033),25)
	# Recessed terracotta arch with a layered landscape relief.
	var c:=Vector3(1.57,1.784,-5.415)
	f.paint(shade,.82)
	f.rod(c-Z*.032,c,1.17,-1.,48)
	for j in 4:
		var r:=1.185+j*.073
		f.paint(BRASS if j==0 else tone,.55)
		f.ring(c,Z,r,.035,32,5,0.,PI)
		for s in [-1.,1.]:box(tone,c+Vector3(s*r,-.8,.0),Vector3(.07,1.6,.079),25)
	f.paint(light,.39,.13,.52)
	f.rod(c+Vector3(.27,.35,0),c+Vector3(.27,.35,.021),.361,-1.,40)
	for j in 29:
		var x:=j*.075-1.05
		var h:=.69+.28*sin(3.*x+.5)+.101*sin(7.*x)
		box(Color("b7663b").lightened(.125*sin(j*.54)),c+Vector3(x,h*.5-.729,.061),Vector3(.067,h,.093),25)
	for j in 8:
		box(IRON,Vector3(3.016,1.75,-.68-j*.647),Vector3(.115,3.49,.104),23)
	for j in 3:
		var p:=Vector3(.87+j*.72,2.79+.155*cos(j*2.18),-3.16)
		post(p,p+Y*(3.5-p.y),.011,IRON)
		f.paint(Color("894326"),.31,.63)
		f.rod(p,p+Y*.24,.231,.062,22)
		f.paint(light,.41,.06,1.39)
		f.rod(p-Y*.026,p,.192,-1.,22)

func polar():
	# Acoustic panels and a suspended array following the polar sky.
	for j in 12:
		var p:=Vector3(.17+.252*j,1.84,-5.456)
		box(tone.lightened(.035*(j%4)),p,Vector3(.239,3.16,.069),24)
		beam(p+Vector3(.109,0,.045),Vector3(.01,1.87+.69*cos(j*.66),.018),.51)
	for j in 5:
		var p:=Vector3(1.55,3.49,-3.1)
		f.paint(ALLOY,.35,.62)
		f.ring(p-Y*j*.066,Y,1.45-.22*j,.022,48,5)
		f.paint(light,.33,.18,.88)
		f.ring(p-Y*(j*.066+.027),Y,1.45-.22*j,.015,48,5)
	for j in 19:
		var p:=Vector3(3.015,1.94,-.84-j*.227)
		var h:=.74+.56*cos(.37*j+1.3)
		box(ALLOY,p,Vector3(.071,h+.47,.15),32)
		beam(p-X*.044,Vector3(.012,h,.053),.47)
	for j in 4:
		box(shade,Vector3(-4.7+j*.63,3.42,-2.09),Vector3(.36,.25,2.89),24)

func bed():
	var p:=Vector3(1.86,0,-4.19)
	k.contact(p,Vector2(1.788,2.284),.23,.56)
	box(shade,p+Y*.089,Vector3(1.76,.17,2.27),32)
	box(MILK,p+Y*.31,Vector3(1.9,.35,2.44),23)
	box(metal,p+Y*.151,Vector3(1.902,.021,2.443),32)
	cushion(MILK,p+Y*.54,Vector3(1.88,.23,2.38))
	cushion(tone,p+Vector3(0,.66,.31),Vector3(1.91,.119,1.8))
	for i in 9:box(pale,p+Vector3(0,.722,.69+i*.035),Vector3(1.81,.004,.016),24)
	box(shade,p+Vector3(0,.64,-1.243),Vector3(1.94,1.28,.062),23)
	for j in 5:
		var tile:=p+Vector3((j-2)*.379,.936,-1.19)
		Furniture.pad(shell,tile,Vector3(.373,.088,.636),Basis(X,PI*.5),shade,.054)
		shell.paint(metal,.41,.68,0.,32)
		shell.rod(tile+Z*.043,tile+Z*.049,.014,.011,10)
	k.collider(p+Y*.356,Vector3(1.91,.712,2.44))
	k.collider(p+Vector3(0,.64,-1.214),Vector3(1.94,1.28,.12))
	for sign_ in [-1.,1.]:k.loose.append([C.PILLOW,p+Vector3(.436*sign_,.656,-.86)])

func banquette(along:bool):
	var centre:=Vector3(2.48,0,-4.104) if along else Vector3(1.56,0,-4.87)
	var turn:=Basis(Y,-PI*.5 if along else 0.)
	var length:=2.27 if along else 2.52
	k.seating(1,centre,Vector3(length*.904,.984,.934),turn)
	for side in [-1.,1.]:
		var edge:Vector3=centre+turn.x*side*length*.277
		cushion(tone if side<0. else pale,edge+Y*.677-turn.z*.048,Vector3(.363,.349,.144),turn*Basis(X,-.34)*Basis(Z,.214*side))
	var p:=centre+turn.z*1.39
	if along:p.x=.895
	Furniture.pedestal(shell,p,.543,.36,metal)
	k.contact(p,Vector2(.694,.694),.183,.64,1.)
	shell.paint(metal,.37,.69,0.,32)
	shell.rod(p+Y*.541,p+Y*.566,.412,.473,40)
	shell.paint(pale,.41,.03,0.,27)
	shell.rod(p+Y*.565,p+Y*.614,.456,-1.,44)
	shell.turned(p,[Vector2(.45,.565),Vector2(.469,.566),Vector2(.475,.572),
		Vector2(.475,.599),Vector2(.471,.609),Vector2(.456,.614)],44)
	k.collider(p+Y*.308,Vector3(.82,.616,.82))
	k.loose.append([C.TEA if k.kind==1 else C.COFFEE,p+Vector3(.18,.614,.093)])
	k.loose.append([[C.WATCH,C.TABLET,C.BADGE,C.LETTER][region],p+Vector3(-.164,.614,0),.46])

func studio():
	var p:=Vector3(2.51,0,-4.057)
	box(MILK,p+Y*.851,Vector3(.96,.092,2.51),23,Basis.IDENTITY,.013)
	k.collider(p+Y*.851,Vector3(.96,.092,2.51))
	for s in [-1.,1.]:
		var foot:Vector3=p+Z*s*.985+Y*.399
		k.contact(foot,Vector2(.692,.44),.195,.58)
		box(shade,foot-Y*.34,Vector3(.683,.116,.424),32)
		box(IRON,foot+Y*.04,Vector3(.731,.731,.485),32)
		k.collider(foot,Vector3(.751,.798,.485))
		for j in 3:
			var front:=foot+Vector3(-.366,.235*j-.194,0)
			box(tone.lerp(MILK,.17),front,Vector3(.043,.226,.466),23,Basis.IDENTITY,.0065)
			Furniture.pull(shell,front-X*.0215+Y*.041,.171,metal,Basis(Y,-PI*.5))
	box(metal,p+Vector3(-.475,.823,0),Vector3(.014,.011,2.475),32)
	if k.kind==2:
		for j in 3:k.loose.append([C.POT,p+Y*.899+Z*(j-1)*.78])
	else:
		var c:=p+Vector3(.276,1.487,0)
		box(IRON,p+Vector3(.237,.91,0),Vector3(.364,.026,.597),32)
		post(c-Y*.61,c,.047,metal)
		box(IRON,c,Vector3(.083,.916,1.62),32,Basis.IDENTITY,.018)
		box(Color("142037"),c-X*.042,Vector3(.009,.875,1.573),6)
		for i in 4:
			shell.paint(metal,.31,.68,0.,32)
			var button:=c+Vector3(-.041,-.446,.59+i*.033)
			shell.rod(button,button-X*.006,.009,-1.,8)
		for j in 22:
			var h:=.12+.44*absf(cos(.61*j))
			beam(c+Vector3(-.051,h*.5-.32,j*.064-.66),Vector3(.014,h,.042),.48)
		k.loose.append([C.TABLET,p+Vector3(-.134,.899,0),PI*-.5])
		k.loose.append([C.POT,p+Y*.9+Z*.9])
		k.loose.append([C.RADIO if k.kind==4 else C.LANTERN,p+Y*.9-Z*.941])
	var seat:=Vector3(1.24,.287,-4.26)
	k.seating(0,Vector3(seat.x,0.,seat.z),Vector3(.716,.991,.703),Basis(Y,PI*.5))

func library():
	var p:=Vector3(2.787,0,-4.01)
	k.contact(p,Vector2(.461,2.42),.227,.56)
	box(IRON,p+Y*1.26,Vector3(.451,2.52,2.42),23)
	k.collider(p+Y*1.26,Vector3(.512,2.52,2.42))
	for j in 5:
		var shelf:=p+Y*(j*.46+.232)-X*.23
		box(MILK,shelf,Vector3(.196,.054,2.4),23)
		box(metal,shelf-X*.099,Vector3(.008,.014,2.38),32)
		for s in [-1.,1.]:
			var end:Vector3=shelf+Z*s*1.205
			box(shade,end+Y*.198,Vector3(.218,.463,.036),23)
			post(end-X*.074-Y*.031,end-Y*.119,.01,metal)
		for n in 15:
			var h:=rng.randf_range(.23,.392)
			var pt:=shelf+Vector3(.018+.021*sin(n*1.3+j),h*.5+.03,-1.09+.155*n)
			var cloth:Color=[tone,shade,pale,MILK,Color("976044")][rng.randi()%5]
			var turn:=Basis(Y,-PI*.5+.036*sin(n*5.+j))
			preload("res://scripts/prop_print.gd").volume(shell,pt,.104+.016*cos(j+n*4.),h,.192,cloth,n+j*3,turn)
	var c:=Vector3(1.19,0,-4.63)
	k.seating(0,c,Vector3(.983,1.113,.923))
	k.loose.append([C.GUIDE,c+Vector3(.05,.474,.158),-.22])
	Plants.pot(f,Vector3(.638,0,-3.31),1.42,region)
	k.collider(Vector3(.638,.219,-3.31),Vector3(.435,.438,.435))

func station():
	var desk:Vector3=k.desk
	k.contact(desk,Vector2(2.391,1.072),.29,.48,.22)
	box(shade,desk-Y*.56,Vector3(2.38,.89,1.06),25)
	k.collider(desk-Y*.56,Vector3(2.38,.89,1.06))
	box(pale,desk-Y*.06,Vector3(2.56,.12,1.22),23 if region%2==0 else 31)
	k.collider(desk-Y*.06,Vector3(2.56,.12,1.22))
	for j in 4:
		var pt:=desk+Vector3((j-1.5)*.58,-.534,.557)
		box(pale,pt,Vector3(.557,.797,.043),23 if region!=1 else 26)
		Furniture.pull(shell,pt+Vector3(0,.29,.0215),.219,metal)
	beam(desk+Vector3(0,-.948,.474),Vector3(2.19,.018,.061),.57)
	# Cabinets are behind the accessible shelf plane. Work surface and
	# all powered equipment remain at their original interaction anchors.
	var rack:=Vector3(-k.wide+1.54,0,-5.30)
	k.contact(rack,Vector2(2.68,.422),.234,.61)
	box(shade,rack+Y*1.39,Vector3(2.68,2.78,.42),25)
	for i in 4:
		var row:=rack+Vector3(0,.52+i*.59,.29)
		box(MILK,row,Vector3(2.68,.073,.59),23)
		beam(row+Vector3(0,-.052,.28),Vector3(2.53,.018,.02),.59)
		Furniture.display_rails(shell,row,metal)
		var shelf:Array=k._shelf()
		for j in 9:k.loose.append([shelf[(i*2+j/3)%shelf.size()],row+Vector3(-1.12+j*.275,.041,.14),.12*sin(i*9+j)])
	k._goods(desk)
	k.loose.append([C.TOOL if k.kind==9 else C.BOTTLE,desk+Vector3(-1.,0,.41)])
	Plants.pot(f,Vector3(-k.wide+.82,0,-.86),1.58,region)
	k.collider(Vector3(-k.wide+.82,.34,-.86),Vector3(.57,.68,.57))
	var p:=Vector3(-3.58,1.9,-5.43)
	if alternate and region in [0,3]:print_wall(p)
	else:wall_collection(p)

func cushion(c:Color,p:Vector3,size:Vector3,turn:=Basis.IDENTITY):
	# Rounded upholstery with continuous normals across the six face seams.
	var half:=size*.5
	var r:=minf(.068,minf(half.x,minf(half.y,half.z))*.76)
	var inner:=half-Vector3.ONE*r
	shell.paint(c,.81,0.,0.,24)
	for face in F.FACES:
		var u:Vector3=face[1]
		var v:Vector3=face[2]
		var n:Vector3=face[0]
		var a:=absf(u.dot(half))
		var b:=absf(v.dot(half))
		var base:=shell._pos.size()
		for y in [-b,-b+r*.49,-b+r,b-r,b-r*.49,b]:
			for x in [-a,-a+r*.49,-a+r,a-r,a-r*.49,a]:
				var pt:Vector3=n*absf(n.dot(half))+x*u+y*v
				var core:=pt.clamp(-inner,inner)
				var normal:=(pt-core).normalized()
				shell._v(p+turn*(core+normal*r),turn*normal,Vector2(x,y),Vector2(1.,1.))
		for y in 5:
			for x in 5:
				var a0:=base+6*y+x
				shell._idx.append_array(PackedInt32Array([a0,a0+6,a0+1,a0+1,a0+6,a0+7]))

func wall_collection(p:Vector3):
	box(shade,p,Vector3(2.23,2.97,.092),23 if variant else 25)
	if region==1:
		# A tide tank set into the rear wall.
		box(Color("165462"),p,Vector3(2.05,2.41,.126),26)
		for j in 11:
			var pt:=p+Vector3(-.86+j*.169,-1.18,.13)
			Plants.tuft(f,pt,.33+.53*rng.randf(),j%2,8)
			var fish:=pt+Y*(.85+rng.randf()*1.17)
			f.paint(BRASS if j%3 else MILK,.3,.39,.21)
			f.ball(fish,Vector3(.104,.043,.039),9,5)
			f.rod(fish-X*.046,fish-X*.145,.012,.049,5)
		for s in [-1.,1.]:beam(p+Y*s*1.221+Z*.106,Vector3(2.06,.042,.051))
	elif region==3:
		# A miniature relief of the routes through the polar valleys.
		for j in 22:
			var x:=j*.087-.92
			var h:=.73+.51*(1.+cos(j*.39+.91*variant))+.36*rng.randf()
			var a:=p+Vector3(x,h*.5-1.12,.083)
			box(pale.lerp(shade,.45*rng.randf()),a,Vector3(.076,h,.068),32)
			beam(a+Vector3(0,h*.5,.044),Vector3(.064,.038,.015),.89)
		for j in 17:
			f.paint(light,.28,.25,1.06)
			f.ball(p+Vector3(rng.randf_range(-.95,.95),rng.randf_range(.65,1.28),.142),Vector3.ONE*.014,6,3)
	else:
		for j in 3:
			var a:=p+Y*(j-1)*.85
			box(metal,a,Vector3(1.78,.045,.274),32)
			beam(a-.03*Y,Vector3(1.67,.017,.169),.54)
			for n in 4:
				var c:=a+Vector3(-.65+n*.436,.024,.036)
				if (j+n+k.kind)%4==0:Plants.pot(f,c,.53,region)
				elif region==0:
					for m in 4:
						var h:=rng.randf_range(.26,.51)
						var at:=c+Vector3((m-1.5)*.085,h*.5,0)
						box([tone,pale,shade,k.accent][m],at,Vector3(.079,h,.172),24)
						box(BRASS,at+Vector3(0,.077,.088),Vector3(.062,.016,.006),32)
				else:
					f.paint(tone.lerp(pale,rng.randf()),.37,.14)
					var h:=rng.randf_range(.19,.55)
					f.turned(c,[Vector2(.069,0),Vector2(.114,h*.29),Vector2(.09,h*.63),Vector2(.04,h*.86),Vector2(.046,h)],14)
					f.paint(metal,.27,.54)
					f.ring(c+Y*h,Y,.046,.008,12,4)

func salon():
	# Alternate wall and lighting treatment in the same neighbourhood.
	# Pendants start above head height, even at the lowest point.
	if region==1:
		lagoon()
		return
	if region==2:
		kiln()
		return
	var anchor:=Vector3(1.575,1.917,-5.431)
	for j in 5:
		var a:=Vector3(.28+j*.641,3.47,-2.84)
		box(shade,a,Vector3(.316,.169,5.055),23 if region%2==0 else 32)
		beam(a-Y*.087,Vector3(.046,.013,4.12),.38)
	for i in 3:
		var p:=anchor+X*(i-1)*.899
		box(metal,p,Vector3(.832,2.29,.055),32)
		box(pale if region!=3 else shade,p+Z*.041,Vector3(.784,2.24,.038),24)
		for j in 12:
			var q:=float(i*12+j)
			var h:=.67+.32*cos(q*.31+k.kind)+.19*sin(q*.75)+.15*rng.randf()
			var at:=p+Vector3((j-5.5)*.063,h*.5-.975,.073)
			box(tone.lerp(metal,q/48.),at,Vector3(.061,h,.019),25)
			if j%2:box(metal,at+Y*(h*.5+.086),Vector3(.026,.105,.018),32)
	if region in [0,2]:
		f.paint(Color("ce643d") if region==0 else BRASS,.55,.08,.15)
		f.rod(anchor+Vector3(.88,.675,.075),anchor+Vector3(.88,.675,.101),.256,-1.,36)
		for j in 3:lantern(Vector3(.72+.79*j,2.88-.23*(j%2),-2.88),.151+j*.024)
	else:
		for j in 22:
			var v:=Vector3(1.57+cos(j*2.4)*1.02,2.86+.24*sin(j*.86),-3.46+sin(j*2.4)*1.17)
			post(v,v+Y*(3.52-v.y),.006,metal)
			f.paint(light,.32,.25,.86)
			f.rod(v,v-Y*(.133+.14*rng.randf()),.034,-1.,7)
	# A wall-mounted instrument or herbarium, selected by the room's use.
	var side:=Vector3(2.992,1.94,-2.036)
	if k.kind in [2,5,7,1] and region==0:
		for j in 3:
			var a:=side+Y*(j-1)*.654
			box(MILK,a,Vector3(.228,.044,2.08),23)
			for i in 5:
				Plants.pot(f,a+Vector3(-.036,.022,(i-2)*.375),.36+.18*rng.randf(),(i+j)%4)
	else:
		f.paint(IRON,.36,.17)
		f.rod(side,side+X*.063,1.08,-1.,42)
		for r in [.56,.98,1.083]:
			f.paint(metal,.36,.45)
			f.ring(side,X,r,.02,38,6)
		for j in 24:
			var rot:=Basis(X,j*TAU/24.)
			var pt:=side+rot*Y*.854
			box(pale,pt,Vector3(.029,.13 if j%2 else .218,.029),32,rot)
		for j in 2:
			var rot:=Basis(X,.52+k.kind*.28+j*2.39)
			box(metal if j==0 else light,side-X*(.056+j*.033)+rot*Y*.325,Vector3(.039,.874,.034),32,rot)

func print_wall(p:Vector3):
	var color:=pale if region!=1 else tone
	box(shade,p,Vector3(2.26,2.92,.079),23)
	var c:=p+Z*.105
	box(color,c,Vector3(1.87,2.52,.076),24)
	for j in 5:
		f.paint(shade.lerp(metal,.157*j),.4,.34)
		f.ring(c+Y*.264+Z*.059,Z,.31+j*.129,.014,44,5,.35*j,TAU-.38*j)
	for j in 3:
		box(shade,c+Vector3(-j*.087,-.756-.076*j,.054),Vector3(1.275-j*.175,.041,.017),32)
	post(c+Vector3(-.77,1.21,.14),c+Vector3(.77,1.21,.14),.044,metal)
	beam(c+Vector3(0,1.192,.114),Vector3(1.39,.035,.032),.8)

func lagoon():
	# Deep sea mural and indirect uplighting in the tidal flats.
	var centre:=Vector3(1.53,1.87,-5.43)
	box(tone,centre,Vector3(2.93,3.17,.078),26)
	for j in 5:
		var p:=centre+Z*.086+Y*(j*.242-.31)
		f.paint(pale.lerp(light,j*.2),.37,.16,.23)
		var path:=[]
		for i in 26:path.append(p+Vector3(-1.28+.1024*i,.266*sin(i*.37+j*.55),0.))
		f.pipe(path,.023,5)
	for j in 8:
		var p:=Vector3(3.008,1.898,-.913-j*.53)
		var d:=.27*cos(j*.78)
		box(pale if j%2 else ALLOY,p,Vector3(.103,2.92,.398),32,Basis(Y,.22))
		box(shade,p-X*.079+Y*d,Vector3(.052,1.87,.205),26)
		beam(p-X*.109+Y*d,Vector3(.01,1.633,.021),.76)
	for j in 3:
		var a:=Vector3(1.57,3.31-j*.062,-2.82)
		f.paint(ALLOY,.29,.68)
		f.ring(a,Y,.59+j*.442,.026,40,5)
	for j in 7:
		var p:=Vector3(1.57+.91*cos(j*2.4),2.59+.18*sin(3.9*j),-2.83+.91*sin(j*2.4))
		post(p,p+Y*(3.51-p.y),.008,metal)
		f.paint(light,.23,.18,.63)
		f.ball(p,Vector3(.104,.108,.104),16,8)

func kiln():
	# A screen of fired clay and a textile hung on bronze rods.
	for j in 6:
		var x:=.389+j*.459
		box(pale,Vector3(x,1.85,-5.431),Vector3(.421,3.19,.083),25)
		for i in 7:
			var p:=Vector3(x,.562+.429*i,-5.349)
			box(tone,p,Vector3(.25,.25,.06),25,Basis(Z,.7854))
			box(shade,p+Z*.044,Vector3(.128,.128,.016),25,Basis(Z,.7854))
	for j in 3:
		var q:=Vector3(3.008,1.923,-1.41-j*1.493)
		box(pale if j!=1 else tone,q,Vector3(.051,2.33,1.304),24)
		post(q+Vector3(0,1.159,-.72),q+Vector3(0,1.159,.72),.035,BRASS)
		for i in 4:
			var a:=q+Vector3(-.053,(i-1.5)*.462,0)
			for s in [-1.,1.]:
				box(shade,a+Z*s*.228,Vector3(.034,.091,.572),24,Basis(X,.56*s))
	for j in 2:
		var p:=Vector3(.77+j*1.41,2.77,-3.58)
		post(p,p+Y*.79,.013,BRASS)
		f.paint(Color("9f5535"),.52,.12)
		f.turned(p,[Vector2(.301,0),Vector2(.278,.184),Vector2(.185,.29),Vector2(.091,.305)],20)
		f.paint(light,.22,.13,.91)
		f.ball(p,Vector3(.236,.09,.236),16,8)
