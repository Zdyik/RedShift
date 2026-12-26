extends RefCounted
## Shared metric models. The stockroom, hand, preview and dropped objects all
## draw the same mesh, with its local origin resting on the support surface.
const C=preload("res://scripts/cargo_list.gd")
const F=preload("res://scripts/relay_forge.gd")
const Arsenal=preload("res://scripts/arsenal_data.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const D:=Color("18242c")
const B:=Color("384755")
const M:=Color("93a5af")
const P:=Color("e2dfcc")
const T:=Color("6ea9b8")
const A:=Color("b44332")
const W:=Color("a56239")
const G:=Color("6d9b64")
const L:=Color("395779")
var shapes:={}

## Weapons carry their own finish. Everything else shares one.
static func finish(id:int,common:Material,studio:=false)->Material:
	return Arsenal.material(id,studio) if C.ARMS.has(id) else common
var f:F

func get_mesh(id:int)->Mesh:
	if C.ARMS.has(id):return Arsenal.mesh(id)
	if not shapes.has(id):
		f=F.new()
		if id>=C.ARRAY:
			preload("res://scripts/cargo_field_models.gd").new().build(f,id)
		elif C.is_arm(id):
			preload("res://scripts/arsenal_models.gd").new().build(f,id)
		else:_model(id)
		shapes[id]=f.mesh()
		f=null
	return shapes[id]

func box(c:Color,x:float,y:float,z:float,w:float,h:float,d:float,glow:=0.,rot:=Basis.IDENTITY):
	f.paint(c,.36,.41,glow)
	if glow==0. and minf(w,minf(h,d))>.012:
		f.bevel(Vector3(x,y,z),Vector3(w,h,d),rot,.006)
	else:f.box(Vector3(x,y,z),Vector3(w,h,d),rot)

func cyl(c:Color,base:Vector3,direction:Vector3,r:float,r2:=-1.,lit:=0.,n:=20):
	f.paint(c,.3,.45,lit)
	f.rod(base,base+direction,r,r2,n)

func rim(c:Color,pt:Vector3,axis:Vector3,r:float,gauge:float,lit:=0.):
	f.paint(c,.24,.51,lit)
	f.ring(pt,axis,r,gauge,24,6)

func lines(x:float,y:float,z:float,width:float,c:=P):
	for j in 9:
		box(c,x+width*(j-4)*.11,y,z,width*(.027 if j%3 else .078),width*.24,.0013)

func band(c:Color,y:float,h:float,r:float,r2:=-1.,lit:=0.):
	cyl(c,Y*y,Y*h,r,r2,lit)

func optic(pt:Vector3,r:float,deep:float):
	cyl(D,pt,Z*deep,r)
	for j in 3:
		var p:=pt+Z*deep*(.25+j*.25)
		rim(B,p,Z,r,.018*r)
		rim(D,p+Z*.0025,Z,r,.014*r)
	for j in 4:rim(M if j==0 else B,pt+Z*deep*(.08+j*.19),Z,r,.032*r)
	var end:=pt+Z*deep
	cyl(B,end,.012*Z,r,r*.89)
	cyl(D,end+.012*Z,.003*Z,r*.84)
	rim(M,end+.015*Z,Z,r*.79,r*.021)
	rim(T,end+.016*Z,Z,r*.675,r*.012,.37)
	f.paint(Color("12314b"),.1,.66,.1)
	f.ball(end+.016*Z,Vector3(.62*r,.62*r,.19*r),40,18)
	rim(L,end+Z*(.016+r*.147),Z,r*.412,r*.012,.22)
	rim(D,end+Z*(.016+r*.169),Z,r*.323,r*.029)
	cyl(Color("0a121d"),end+Z*(.016+r*.182),Z*.0016,r*.21)
	f.paint(T,.14,.31,1.34)
	f.ball(end+Vector3(-.23,.29,.16)*r,Vector3.ONE*r*.042,10,6)

func _instrument(id:int):
	var sensor:=id==C.SCAN
	var light:=id==C.LAMP
	var drive:=id==C.DRIVE
	var outer:Color=Color("333c45") if sensor else (P if light else (L if drive else B))
	box(D,0,.087,0,.297,.166,.155)
	box(B,0,.16,-.008,.266,.037,.153)
	for s in [-1.,1.]:
		box(outer,.126*s,.092,-.01,.061,.154,.173)
		box(D,.126*s,.02,-.01,.066,.035,.183)
		box(M,.126*s,.033,-.01,.067,.008,.184)
		box(D,.129*s,.147,-.01,.068,.012,.181)
		for j in 5:box(B,.158*s,.059+j*.015,-.009,.009,.007,.116)
		for h in [.046,.157]:
			cyl(D,Vector3(.126*s,h,.074),Z*.009,.008)
			cyl(M,Vector3(.126*s,h,.083),Z*.002,.004)
		box(outer,.099*s,.181,-.031,.043,.022,.088)
	box(D,0,.18,-.008,.13,.03,.103)
	box(M,0,.196,-.006,.098,.004,.084)
	box(D,0,.199,-.006,.081,.003,.065)
	for j in 3:box(T,-.022+j*.022,.202,-.004,.014,.003,.036,.78)
	box(B,0,.082,-.081,.21,.121,.022)
	box(D,0,.096,-.094,.173,.079,.006)
	for j in 7:box(T,-.065+j*.02,.083,-.099,.009,.016+j%4*.009,.003,.9)
	if drive:
		for s in [-1.,1.]:
			var pt:=Vector3(.051*s,.082,.073)
			cyl(M,pt,Z*.062,.046,.039)
			cyl(D,pt+Z*.061,Z*.015,.04,.036)
			rim(T,pt+Z*.077,Z,.033,.004,1.45)
			for j in 9:
				var spin:=Basis(Z,j*TAU/9.)
				f.paint(M)
				f.box(pt+Z*.078+spin*Y*.016,Vector3(.007,.025,.006),spin*Basis(Z,.33))
	elif sensor:
		for s in [-1.,1.]:
			box(D,.159*s,.092,-.008,.009,.095,.152)
			box(Color("424951"),.163*s,.092,-.008,.003,.09,.147)
			for j in 12:
				box(D,.165*s,.078,-.065+j*.01,.002,.047,.005,0.,Basis(X,.26))
			for k in [-1.,1.]:
				cyl(M,Vector3(s*.164,.126,k*.059),X*.002*s,.004)
				cyl(D,Vector3(s*.166,.126,k*.059),X*.001*s,.002)
		box(B,-.087,.168,.078,.118,.03,.014)
		box(D,-.088,.168,.085,.108,.021,.002)
		box(A,-.143,.163,.087,.007,.012,.003)
		box(Color("65717e"),-.019,.09,.079,.226,.14,.032)
		optic(Vector3(-.039,.092,.088),.072,.078)
		box(D,.084,.088,.103,.072,.105,.022)
		for j in 9:box(T if j<6 else B,.084,.053+j*.006,.115,.042,.003,.002,.7 if j<6 else 0.)
		lines(.084,.127,.115,.047,M)
		for j in 3:box(A,.069+j*.008,.148,.115,.005,.012,.003,0.,Basis(Z,-.32))
		for j in 32:
			var axis:=Basis(Z,TAU*j/32.)
			var pos:=Vector3(-.039,.092,.142)+axis*Y*.072
			box(B,pos.x,pos.y,pos.z,.006,.004,.026,0.,axis)
		for j in 3:
			rim(B,Vector3(.119,.181+j*.009,-.058),Y,.013,.002)
		for j in 7:box(A if j==1 else D,-.158,.068+j*.009,-.011,.008,.004,.127)
		cyl(D,Vector3(.119,.167,-.058),Y*.109,.012,.007)
		cyl(A,Vector3(.119,.265,-.058),Y*.017,.008)
		lines(-.12,.103,.096,.046,D)
	elif light:
		cyl(B,Y*.087+Z*.075,Z*.043,.078,.08)
		cyl(P,Y*.087+Z*.116,Z*.007,.068,-1.,1.02)
		rim(M,Y*.087+Z*.12,Z,.075,.007)
		for j in 7:
			var pt:=Vector3(sin(j*PI/3.),cos(j*PI/3.),0.)*(.042 if j!=6 else 0.)+Y*.087+Z*.124
			cyl(Color("fff1cb"),pt,Z*.003,.016,-1.,1.86,6)
	else:
		box(P,0,.108,.079,.255,.088,.018)
		optic(Y*.08+Z*.078,.072,.103)
		box(D,-.073,.165,.072,.076,.041,.037)
		box(T,-.073,.165,.093,.056,.026,.006,.4)

func _model(id:int):
	match id:
		C.SCAN,C.LAMP,C.DRIVE,C.CAMERA:_instrument(id)
		C.TEA:
			band(M,0,.014,.056)
			band(Color("284646"),.013,.145,.055,.072)
			for j in 2:band(W,.042+j*.084,.002,.059+.01*j)
			band(Color("17222a"),.045,.079,.059,.068)
			for j in 3:box(W,.008*j-.008,.102,.066,.005,.026,.002,0.,Basis(Z,-.3))
			band(D,.154,.014,.073)
			band(W,.16,.012,.068)
			rim(P,Y*.171,Y,.068,.006)
			rim(M,Vector3(.065,.085,0),Z,.049,.01)
		C.BOTTLE,C.TONIC,C.SEED,C.REEF,C.TIN,C.CELL:
			var col:Color={C.BOTTLE:W,C.TONIC:T,C.SEED:G,C.REEF:L,C.TIN:A,C.CELL:B}[id]
			var h:=.325 if id==C.BOTTLE else (.245 if id==C.TONIC else .224)
			var r:=.076 if id==C.TIN else .061
			band(D,0,.022,r)
			band(col,.019,h-.076,r,r,.02)
			band(col,h-.057,.031,r,.034)
			band(M,h-.026,.026,.035)
			band(D,.036,.064,r+.002)
			band(P,.102,.02,r+.002)
			lines(0,.052,r+.003,.046)
			for j in 22:
				var a:=j*TAU/22.
				box(B,sin(a)*.035,h-.013,cos(a)*.035,.003,.018,.0015,0.,Basis(Y,a))
			for y in [.019,.026,h-.057]:rim(B,Y*y,Y,r,.0015)
			if id==C.CELL:
				for j in 8:
					var a:=j*PI/4.
					box(T,sin(a)*.061,.145,cos(a)*.061,.013,.04,.005,1.4,Basis(Y,a))
				band(A,.17,.027,.066)
				band(D,.188,.004,.0665)
				for s in [-1.,1.]:cyl(M,Vector3(s*.018,h,0),Y*.015,.009)
			if id in [C.SEED,C.REEF]:
				band(D,h-.054,.021,.063)
				for j in 6:
					var a:=j*TAU/6.
					var q:=Vector3(sin(a),0,cos(a))*.062+Y*.126
					cyl(G if id==C.SEED else T,q,Y*(.023+.014*cos(j)),.012,.005,.57,6)
		C.MEAL,C.PLATE:
			f.paint(P,.28,.16)
			var h:=.113 if id==C.MEAL else .037
			f.turned(Vector3.ZERO,[Vector2(.062,0),Vector2(.071,.012),Vector2(.159,h),Vector2(.148,h),Vector2(.059,.013),Vector2(.001,.013)],24)
			rim(W,Y*h,Y,.155,.004)
			if id==C.MEAL:
				band(A,.084,.014,.141)
				for i in 8:
					rim(G if i%3==0 else Color("ffd086"),Vector3(.047*cos(i),.1,.053*sin(i)),Y,.043,.01)
				for x in [.018,.042]:cyl(W,Vector3(x,.099,0),Vector3(.11,.213,.059),.006)
		C.FRUIT,C.QUARTZ,C.POT,C.JAR:
			if id==C.FRUIT:
				f.paint(A,.38,.12,.22)
				f.ball(Y*.078,Vector3(.082,.078,.074),17,9)
				cyl(W,Y*.14,Y*.054,.008)
				cyl(G,Y*.169,Vector3(.062,.014,0),.026,.002,0.,6)
			elif id==C.QUARTZ:
				for j in 7:
					var q:=Vector3(cos(j*4.),0,sin(j*4.))*.056
					var t:=q*.47+Y*(.099+.139*absf(sin(j*3.91)))
					cyl(L.lightened(.07*j),q+Y*.012,t,.034,.031,.25,6)
					cyl(T,q+Y*.012+t,Y*.047,.031,.001,.34,6)
			elif id==C.POT:
				band(P,0,.142,.095,.127)
				band(W,.103,.021,.129)
				band(D,.141,.01,.116)
				preload("res://scripts/relay_botany.gd").tuft(f,Y*.15,.28,1,26)
			else:
				f.paint(Color("29888c"),.22,.23)
				f.turned(Vector3.ZERO,[Vector2(.091,0),Vector2(.124,.05),Vector2(.123,.12),Vector2(.062,.236),Vector2(.076,.276)],24)
				for j in 5:rim(P,Y*(.133+j*.014),Y,.116-j*.007,.0035)
				rim(W,Y*.275,Y,.075,.006)
		C.COIL,C.LENS,C.GYRO:
			if id==C.GYRO:
				band(D,0,.035,.114)
				for j in 3:rim(M if j<2 else W,Y*.151,Vector3(.85*j,.45*j-1.,.81),.15-j*.021,.013)
				f.paint(T,.2,.24,1.2)
				f.ball(Y*.151,Vector3.ONE*.062,18,9)
			elif id==C.LENS:
				optic(Y*.079-Z*.074,.079,.093)
			else:
				band(D,0,.211,.072)
				for j in 12:rim(W.lightened(.14*(j%2)),Y*(.023+.015*j),Y,.079,.009)
				for y in [.014,.201]:band(B,y,.013,.096)
				band(M,.214,.043,.051)
				band(D,.257,.002,.044)
		C.GEL,C.CIRCUIT,C.BOOK,C.MAP,C.LOG,C.TAPE,C.TABLET:
			var colour:Color={C.GEL:Color("b6382f"),C.CIRCUIT:G,C.BOOK:W,C.MAP:L,C.LOG:A,C.TAPE:B,C.TABLET:D}[id]
			var w:=.128 if id in [C.BOOK,C.MAP,C.GEL] else .209
			var h:=.287 if id in [C.BOOK,C.MAP] else .162
			var d:=.069 if id!=C.LOG else .14
			box(colour,0,h*.5,0,w,h,d)
			box(D,0,h*.585,d*.5,w*.88,h*.64,.004)
			if id in [C.CIRCUIT,C.TABLET]:
				for j in 9:box(T if id==C.TABLET else M,.016*j-.067,h*.55,d*.5+.004,.009,.051+.027*sin(j),.004,.9)
				box(P,0,h*.27,d*.5+.004,.135,.005,.004,.74)
			elif id in [C.BOOK,C.MAP]:
				for k in 5:rim(M if k%2 else W,Y*h*.61+Z*.039,Z,.017+k*.007,.0013)
				box(P,0,h*.99,0,w*.86,.01,d*.87)
				box(W,0,h*.345,.039,w*.67,.002,.002)
			else:
				for x in [-.22,.22]:
					cyl(M,Vector3(w*x,h*.6,d*.5),Z*.009,h*.19)
					cyl(D,Vector3(w*x,h*.6,d*.5+.01),Z*.004,h*.11)
			lines(0,h*.123,d*.5+.002,w*.61)
		C.BOX:
			box(B,0,.195,0,.52,.39,.39)
			for s in [-1.,1.]:
				box(A,.205*s,.205,0,.051,.41,.422)
				for y in [.041,.365]:box(D,0,y,0,.573,.074,.438)
				box(M,.205*s,.239,.217,.071,.1,.031)
			box(P,-.031,.208,.196,.212,.146,.005)
			lines(-.031,.208,.2,.171,D)
		C.TOOL:
			cyl(B,Y*.046-X*.184,X*.23,.046,.042)
			for j in 5:rim(A,Vector3(-.166+.038*j,.046,0),X,.042,.005)
			cyl(M,Y*.046+X*.042,X*.152,.019)
			cyl(D,Y*.046+X*.194,X*.051,.026,.021,0.,6)
		C.PILLOW:
			f.paint(Color("7a98ac"),.84,.03)
			f.ball(Y*.097,Vector3(.35,.097,.261),20,10)
			box(P,0,.091,0,.57,.014,.361)
