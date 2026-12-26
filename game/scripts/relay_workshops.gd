extends RefCounted
## Hands-on trade demonstrations. The same equipment can be used at home.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("12212e")
const SHELL:=Color("d6cdbd")
const ALLOY:=Color("8d9ca2")
const TINT:=[Color("6fcfc4"),Color("ee9756"),Color("c599ef"),Color("64c2ef")]
const ACTION:=["Tend reef tanks","Throw a clay vessel","Focus the prism","Route a parcel drone"]
const HELP:=["A / D  Select tank     F  Feed all three","F  Shape clay in the orange band","A / D  Slide beam     F  Lock on target","WASD  Visit the three lights in order"]
const DONE:=["Reef restored","Vessel fired","Spectrum calibrated","Delivery route saved"]
const COURSE:=[4,14,2]
const DIRECTIONS:=[-1,1,-5,5]
const TARGETS:=[.68,.29,.53]
var paid:={}
var exhibits:={}

static func index(r:Dictionary)->int:
	return r.kit.kind-(6 if r.d.home else 9)

static func bench(f:F,pt:Vector3,k:int):
	var t:Color=TINT[k]
	f.paint(INK)
	f.bevel(pt+Y*.05,Vector3(2.03,.1,.82))
	f.paint(t,.23,.13,.54)
	f.box(pt+Vector3(0,.061,.406),Vector3(1.95,.015,.015))
	f.paint(Color("819399"),.34,.67)
	for x in [-.967,.967]:
		for z in [-.352,.352]:
			var screw:=pt+Vector3(x,.1,z)
			f.rod(screw,screw+Y*.007,.017,-1.,6)
	# Recessed front fascia with an encoder, key row and local status.
	for side:float in [-1.,1.]:
		var rail:=pt+Vector3(side*.93,.048,.41)
		f.paint(ALLOY,.34,.69)
		f.bevel(rail,Vector3(.116,.091,.014),Basis.IDENTITY,.003)
		f.paint(INK,.49,.15)
		f.rod(rail+Z*.004,rail+Z*.026,.032,-1.,12)
		f.paint(t,.42,.11,.92)
		f.box(rail+Z*.026+Y*.016,Vector3(.006,.019,.004))
		for j in 5:
			var key:=pt+Vector3((.813-.058*j)*side,.028,.414)
			f.paint(ALLOY,.43,.61)
			f.bevel(key,Vector3(.04,.031,.012),Basis.IDENTITY,.002)
	match k:
		0:
			for j in 3:
				var v:=pt+X*(j-1)*.59
				f.paint(SHELL)
				f.rod(v+Y*.1,v+Y*.24,.25,.235,16)
				_reef_case(f,v,j)
				f.paint(Color("7c9097"),.3,.69)
				f.rod(v+Y*.948,v+Y*1.003,.231,.214,24)
				for side in [-1.,1.]:
					var u:=v+Vector3(side*.218,0,-.025)
					f.rod(u+Y*.219,u+Y*.981,.021,-1.,8)
				f.paint(INK,.5,.12)
				f.bevel(v+Vector3(0,.164,.243),Vector3(.201,.086,.033))
				preload("res://scripts/prop_print.gd").display(f,2,v+Vector3(0,.165,.261),.172,.078)
				f.paint(t,.23,.26,.69)
				for h in [.24,.95]:f.ring(v+Y*h,Y,.224,.023,16,5)
				for n in 6:
					var p:=v+Y*.266+Z*.077+X*(n-2.5)*.042
					var tip:=p+Y*(.135+sin(n+j)*.074)+X*.024
					var coral:=t.lerp(SHELL,n/8.) if n%3 else Color("f77750")
					f.paint(coral,.42,.08,.27)
					f.rod(p,tip,.016,.008,7)
					for s:float in [-1.,1.]:
						var branch:=tip+Vector3(s*.023,.018+.018*sin(j+n),s*.025)
						f.rod(p.lerp(tip,.63),branch,.009,.005,6)
						f.ball(branch,Vector3.ONE*.008,7,4)
		1:
			f.paint(SHELL)
			f.rod(pt+Y*.1,pt+Y*.24,.42,.38,24)
			f.paint(INK,.44,.29)
			f.bevel(pt+Vector3(-.69,.164,0),Vector3(.303,.129,.156))
			for i in 3:
				var v:=pt+Vector3(-.78+.09*i,.12,0.)
				var end:=v+Y*(.389-i*.058)
				f.paint(Color("a77447"),.59,.02,0.,F.TIMBER)
				f.rod(v,end,.021,.017,10)
				f.paint(Color("c8ccbf"),.32,.67)
				f.rod(end-Y*.032,end,.019,-1.,10)
				if i==0:
					f.ring(end+Y*.04,Z,.036,.005,14,5)
				elif i==1:
					f.bevel(end+Y*.033,Vector3(.046,.072,.009),Basis(Z,.2))
				else:
					f.rod(end,end+Y*.083,.013,.002,8)
			f.paint(INK)
			f.rod(pt+Y*.23,pt+Y*.28,.408,.408,36)
			f.paint(Color("acb3ae"),.32,.63)
			for r in [.236,.302,.379]:
				f.ring(pt+Y*.279,Y,r,.004,32,4)
			_slip_bowl(f,pt+Vector3(.69,.1,-.064))
		2:
			for s in [-1.,1.]:
				var v:Vector3=pt+X*.78*s
				f.paint(SHELL)
				f.rod(v,v+Y*.51,.097,.068,9)
				f.paint(INK,.41,.34)
				f.rod(v+Y*.1,v+Y*.169,.142,.128,16)
				f.rod(v+Y*.51-X*.089,v+Y*.51+X*.089,.094,-1.,16)
				f.ring(v+Y*.51,X,.269,.046,26,7)
				f.paint(SHELL,.35,.56)
				for j in 6:
					var d:=Y.rotated(X,TAU*j/6.)*.231
					f.rod(v+Y*.51,v+Y*.51+d,.012,-1.,6)
				f.paint(t,.26,.22,.91)
				f.ring(v+Y*.51-X*(s*.038),X,.25,.015,24,5)
				f.rod(v+Y*.51,pt+Y*.51,.013,.013,6)
				f.paint(ALLOY,.29,.74)
				for i in 12:
					var turn:=Basis(X,TAU*i/12.)
					f.box(v+Y*.51+turn.y*.305,Vector3(.038,.024,.009),turn)
				f.rod(v+Y*.51+X*s*.087,v+Y*.51+X*s*.126,.073,.061,15)
				f.paint(INK,.45,.32)
				f.rod(v+Y*.51+X*s*.124,v+Y*.51+X*s*.154,.042,-1.,14)
			f.paint(ALLOY,.4,.62)
			f.bevel(pt+Vector3(0,.113,.26),Vector3(1.133,.025,.098))
			f.paint(INK,.58,.07)
			for j in 41:
				f.box(pt+Vector3((j-20)*.026,.128,.251),Vector3(.005,.005,.061 if j%5==0 else .028))
		3:
			for i in 3:
				f.paint(t,.23,.3,.7)
				f.ring(pt+Y*.11,Y,.21+i*.083,.014,20,5)
			for s in [-1.,1.]:
				f.paint(SHELL)
				var tower:=pt+Vector3(.71*s,.24,0)
				f.bevel(tower,Vector3(.22,.29,.4))
				f.paint(INK,.41,.3)
				f.bevel(tower+Y*.146,Vector3(.194,.033,.341))
				for i in 5:f.box(tower+Vector3(0,-.088+.032*i,.2),Vector3(.147,.012,.013))
				preload("res://scripts/prop_print.gd").display(f,6 if s<0. else 15,
					tower+Y*.164,.292,.152,Basis(X,-PI*.5)*Basis(Z,PI*.5))
				f.paint(ALLOY,.33,.72)
				for j in 3:
					var socket:=tower+Vector3((j-1)*.058,.104,.197)
					f.rod(socket,socket+Z*.024,.019,-1.,9)
					f.paint(t,.42,.22,.6 if j==2 else .0)
					f.rod(socket+Z*.024,socket+Z*.026,.012,-1.,9)
					f.paint(ALLOY,.33,.72)

static func _reef_case(f:F,p:Vector3,j:int):
	# A cutaway cylinder around the fish and coral, with the entire front
	# left open. The old solid cylinder pushed the fish outside the tank.
	for i in 14:
		var rot:=Basis(Y,PI+(i-6.5)*PI/14.)
		f.paint(Color("17485a").lerp(Color("1b6675"),.5+.5*cos(i*.49)),.22,.08,.29)
		f.box(p+rot.z*.207+Y*.595,Vector3(.048,.71,.012),rot)
	f.paint(INK,.44,.34)
	f.rod(p+Y*.227,p+Y*.262,.207,-1.,22)
	f.rod(p+Y*.927,p+Y*.952,.211,-1.,22)
	for side:float in [-1.,1.]:
		var rail:=p+Vector3(.168*side,0,.136)
		f.paint(ALLOY,.36,.69)
		f.rod(rail+Y*.241,rail+Y*.951,.011,-1.,8)
		for i in 3:
			var band:=rail+Y*(.311+i*.275)
			f.rod(band,band+Y*.024,.016,-1.,8)
		for i in 5:
			var grain:=p+Vector3((i-2)*.059,.267,.073*side+.026*sin(i*2.38))
			f.paint(Color("a98762").lightened(.028*posmod(i+j,4)),.72)
			f.ball(grain,Vector3(.036,.017,.024),7,4,Basis(Y,i*1.87))
	f.paint(TINT[0],.28,.11,.96)
	f.ring(p+Y*.916,Y,.159,.008,18,5)
	f.paint(INK,.43,.39)
	f.rod(p+Y*.998,p+Y*1.037,.088,.079,18)
	f.paint(ALLOY,.32,.61)
	for i in 4:
		f.box(p+Vector3(.0,1.037,(i-1.5)*.025),Vector3(.098,.007,.011))

static func _slip_bowl(f:F,p:Vector3):
	f.paint(Color("a56438"),.54,.01)
	f.turned(p,[Vector2(.119,0),Vector2(.125,.016),Vector2(.164,.063),Vector2(.169,.103),
		Vector2(.165,.111),Vector2(.154,.108),Vector2(.147,.081)],24)
	f.paint(Color("bb8154"),.25,.05)
	f.rod(p+Y*.068,p+Y*.082,.149,-1.,24)
	f.paint(Color("ecc686"),.78,.05)
	f.ball(p+Vector3(.023,.088,.042),Vector3(.084,.027,.054),14,7,Basis(Y,.61))
	f.paint(Color("97512e"),.61,.03,0.,F.TIMBER)
	for s:float in [-1.,1.]:
		var h:=p+Vector3(.168*s,.023,.31)
		f.rod(h,h+Z*.091,.019,-1.,9)
	f.paint(ALLOY,.44,.68)
	f.rod(p+Vector3(-.165,.023,.353),p+Vector3(.165,.023,.353),.003,-1.,5,false)

func _moving(k:int)->Mesh:
	if exhibits.has(k):return exhibits[k]
	var t:Color=TINT[k]
	var f:=F.new()
	match k:
		0:
			for j in 3:
				var v:=Vector3((j-1)*.59,.63+sin(j*2.)*.102,.072)
				var scales:Color=[Color("409692"),Color("de7e44"),Color("457eb0")][j]
				f.paint(scales,.28,.16,.18)
				f.ball(v,Vector3(.089,.051,.042),16,8)
				f.paint(scales.lightened(.36),.23,.14,.16)
				f.ball(v+Vector3(.006,-.023,0),Vector3(.071,.03,.039),14,6)
				f.paint(scales.darkened(.19),.36,.1,.13)
				f.ball(v+Vector3(-.019,.044,0),Vector3(.039,.019,.006),10,5,Basis(Z,.17))
				for s:float in [-1.,1.]:
					f.ball(v+Vector3(-.092,.016*s,0),Vector3(.034,.014,.006),8,5,Basis(Z,-s*.59))
				for s:float in [-1.,1.]:
					f.paint(SHELL,.27,.13,.19)
					f.ball(v+Vector3(.052,.012,.031*s),Vector3.ONE*.013,10,5)
					f.paint(INK,.22,.09)
					f.ball(v+Vector3(.052,.012,.04*s),Vector3.ONE*.009,8,5)
					f.paint(scales.darkened(.37),.34,.12,.08)
					f.ball(v+Vector3(-.012,-.013,.041*s),Vector3(.023,.012,.004),8,4,Basis(Z,.41))
					for k2 in 4:
						var u:=Vector3(-.05+.019*k2,.024,(.028+.003*k2)*s)
						f.ball(v+u,Vector3(.005,.018,.003),6,4,Basis(Z,.393))
				f.paint(scales,.4,.1,.24)
				f.rod(v-Y*.032,v-Y*.073-X*.041,.015,.003,6)
				f.paint(SHELL,.4,.1,.26)
				for i in 3:f.ball(v+Y*(.078+.029*i)+X*sin(i*3.+j)*.1,Vector3.ONE*.009,7,4)
		1:
			f.paint(Color("b65c39"),.47,.12)
			f.turned(Vector3.ZERO,[Vector2(.195,0),Vector2(.209,.013),Vector2(.192,.039),Vector2(.195,.071),
				Vector2(.256,.16),Vector2(.314,.253),Vector2(.323,.32),Vector2(.295,.41),Vector2(.161,.549),Vector2(.133,.61),
				Vector2(.123,.674),Vector2(.15,.709),Vector2(.15,.72),Vector2(.128,.73),Vector2(.114,.711),Vector2(.1,.663),Vector2(.112,.602)],36)
			f.paint(Color("763924"),.66)
			f.turned(Vector3.ZERO,[Vector2(0.,.21),Vector2(.201,.246),Vector2(.112,.602)],24,Basis.IDENTITY,true)
			f.paint(Color("ffdf9c"),.4,.42,.23)
			for i in 8:
				var a:=i*PI*.25
				f.ball(Vector3(.311*cos(a),.31,.311*sin(a)),Vector3(.016,.041,.016),7,5)
			for u in [.33,.36]:f.ring(Y*u,Y,.323-.28*(u-.33),.008,32,5)
			f.ring(Y*.044,Y,.195,.007,32,5)
			f.ring(Y*.646,Y,.13,.006,32,5)
			f.paint(Color("7a3b24"),.54,.06)
			for i in 4:
				var h:=.077+i*.015
				f.ring(Y*h,Y,.198+.01*i,.0027,36,4)
			f.paint(Color("38766b"),.23,.08)
			f.ring(Y*.696,Y,.141,.009,36,6)
		2:
			for j in 6:
				var v:=X*(j-2.5)*.169
				var tone:=Color.from_hsv(j/7.,.68,.89)
				for side:float in [-1.,1.]:
					# Flat normals keep each prism facet distinct when the bank turns.
					for i in 8:
						var a:=Basis(Y,TAU*i/8.)
						var b:=Basis(Y,TAU*(i+1)/8.)
						var root:=f._pos.size()
						var normal:=(a.z+b.z+Y*.507*side).normalized()
						f.paint(tone.lightened(.082*(i%3)),.21,.27,.17+.054*(i%3))
						for radial:Vector3 in [a.z,b.z]:
							f._v(v+radial*.074+Y*.028*side,normal,Vector2.ZERO,Vector2.ONE)
							f._v(v+radial*.011+Y*.261*side,normal,Vector2.ONE*.1,Vector2.ONE)
						f._idx.append_array(PackedInt32Array([root,root+1,root+2,root+2,root+1,root+3] if side>0.
							else [root,root+2,root+1,root+2,root+3,root+1]))
					f.paint(ALLOY,.31,.68)
					f.rod(v+Y*.255*side,v+Y*.274*side,.015,.011,8)
					f.rod(v+Y*.013*side,v+Y*.032*side,.081,.078,12)
				f.paint(INK,.35,.38)
				f.rod(v-Y*.016,v+Y*.016,.083,-1.,12)
				f.paint(tone,.29,.16,.72)
				f.rod(v-Y*.006,v+Y*.006,.084,-1.,12,false)
		3:
			f.paint(SHELL)
			f.ball(Vector3.ZERO,Vector3(.21,.11,.15),20,10)
			f.paint(INK,.41,.33)
			f.bevel(Y*.101,Vector3(.162,.032,.109),Basis.IDENTITY,.009)
			f.paint(ALLOY,.32,.69)
			for i in 7:f.box(Y*.118+X*(i-3)*.018,Vector3(.009,.012,.081))
			for side:float in [-1.,1.]:
				var foot:=X*side*.111-Y*.113
				f.rod(foot-Z*.096,foot+Z*.096,.012,-1.,8)
				for z:float in [-.069,.069]:
					f.rod(foot+Z*z,foot+Z*z+Y*.076-X*side*.03,.009,-1.,7)
			for s in [-1.,1.]:
				for d in [-1.,1.]:
					var v:=Vector3(s*.26,0,d*.19)
					f.paint(INK)
					f.rod(Vector3.ZERO,v,.035,.036,6)
					f.rod(v-Y*.048,v+Y*.023,.049,.041,12)
					f.paint(SHELL,.31,.46)
					for i in 3:
						var b:=Basis(Y,i*TAU/3.)
						f.box(v+b*Vector3(.061,.026,0),Vector3(.092,.009,.026),b*Basis(X,.33))
					f.rod(v+Y*.018,v+Y*.043,.028,.018,10)
					f.paint(INK,.38,.39)
					f.ring(v+Y*.022,Y,.124,.014,28,6)
					for i in 3:
						var spoke:=Basis(Y,TAU*i/3.)*X*.126
						f.rod(v-Y*.017,v+spoke+Y*.014,.008,.005,6)
					f.paint(t,.28,.23,.49)
					f.ring(v+Y*.036,Y,.124,.004,28,4)
			f.paint(INK)
			f.box(Z*.14,Vector3(.22,.08,.053))
			f.rod(Z*.152,Z*.195,.044,.038,16)
			f.paint(ALLOY,.34,.71)
			f.ring(Z*.194,Z,.035,.005,16,5)
			f.paint(Color("2e6079"),.15,.48)
			f.ball(Z*.195,Vector3(.031,.031,.014),12,6)
			f.paint(t,.23,.2,.78)
			for side:float in [-1.,1.]:
				f.box(Z*.17+X*.079*side,Vector3(.044,.021,.013))
	exhibits[k]=f.mesh()
	return exhibits[k]

func animate(r:Dictionary,t:float,job:Dictionary):
	var k:=index(r)
	if not r.has("display"):
		r.display=Kit.mi(r.node,_moving(k),Mats.sm("relay_prop"),r.kit.desk)
	var running:bool=job.get("mode","")=="bench" and job.get("room",{}).get("id")==r.id
	var live:bool=r.state.active or running
	r.work.light_color=TINT[k]
	r.work.light_energy=.78 if live else .17
	match k:
		0:
			r.display.position=r.kit.desk+Vector3(.05*sin(t*2.33),.048*cos(t*1.52),0.)
		1:
			r.display.position=r.kit.desk+Y*.28
			if running:r.display.rotation.y=t*4.
			r.display.scale.y=.37+job.progress*.21 if running else (1. if live else .37)
		2:
			# Keep the rotating crystal bank on the optical axis.
			r.display.position=r.kit.desk+Y*.51
			r.display.rotation.x=t*.74 if live else 0.
		3:
			r.display.position=r.kit.desk+Y*(.59+.09*sin(t*2.2) if live else .23)
			r.display.rotation.y=t*.81 if live else 0.


func start(b,r:Dictionary,p:PlayerTP):
	b._attach(p,r,"bench")
	b.travel.merge({"room":r,"work":index(r),"picked":{},"progress":0,"value":.16,"slot":0 if index(r)!=3 else 10})
	b.board.show()
	b.board.queue_redraw()

func advance(b,p:PlayerTP,dt:float,accept:bool,cancel:bool):
	var job:Dictionary=b.travel
	if cancel:
		b._release(p,"Workbench closed")
		return
	var k:int=job.work
	var keys:=["l","r","f","b"]
	match k:
		0:
			for i in 2:
				if Input.is_action_just_pressed(keys[i]):job.slot=posmod(job.slot+DIRECTIONS[i],3)
			if accept:
				job.picked[job.slot]=true
				job.progress=job.picked.size()
		1:
			job.value=.5+.46*sin(job.time*(2.2+job.progress*.39))
			if accept and absf(job.value-TARGETS[job.progress])<.122:job.progress+=1
		2:
			job.value=clampf(job.value+Input.get_axis("l","r")*dt*.54,.0,1.)
			if accept and absf(job.value-TARGETS[job.progress])<.062:job.progress+=1
		3:
			for i in 4:
				if not Input.is_action_just_pressed(keys[i]):continue
				var next:int=job.slot+DIRECTIONS[i]
				if next<0 or next>=15 or next in [6,8]:continue
				if i<2 and next/5!=job.slot/5:continue
				job.slot=next
				if next==COURSE[job.progress]:job.progress+=1
				break
	if job.progress==3:
		var r:Dictionary=job.room
		r.state.active=true
		var code:=Vector2i(r.d.deck,k)
		var message:String=DONE[k]
		if not paid.has(code):
			b.shore._earn(28)
			paid[code]=true
			message+="    /    +28 cr"
		b._release(p,message)
	else:b.board.queue_redraw()

func draw(panel:Control,job:Dictionary):
	var k:int=job.work
	var c:Color=TINT[k]
	Ui.soft(panel,Rect2(458,92,684,248),Color("081521f2"),14.,14.,14.,14.)
	Ui.text(panel,Vector2(489,134),job.room.kit.title.to_upper(),24,c,Ui.head)
	Ui.text(panel,Vector2(901,133),"%d / 3     SPACE   Exit"%job.progress,17,Ui.TXT,Ui.mono)
	Ui.text(panel,Vector2(489,313),HELP[k],20,Ui.TXT,Ui.body)
	match k:
		0:
			for j in 3:
				var rect:=Rect2(505.+j*208.,170.,162.,91.)
				panel.draw_rect(rect,c if job.picked.has(j) else Color("283a4a"))
				if job.slot==j:panel.draw_rect(rect.grow(6.),SHELL,false,2.5)
				Ui.text(panel,rect.position+Vector2(22,55),"FED" if job.picked.has(j) else "TANK   0"+str(j+1),21,INK if job.picked.has(j) else SHELL,Ui.mono)
		1,2:
			var band:=.122 if k==1 else .062
			var mid:float=TARGETS[job.progress]
			panel.draw_rect(Rect2(498.,196.,604.,36.),Color("293644"))
			panel.draw_rect(Rect2(498.+(mid-band)*604.,196.,1208.*band,36.),c)
			panel.draw_rect(Rect2(495.+job.value*604.,180.,6.,68.),SHELL)
		3:
			for i in 15:
				var pt:=Vector2(529.+i%5*112.,156.+(i/5)*42.)
				panel.draw_rect(Rect2(pt,Vector2(96,37)),Color("243746") if i not in [6,8] else Color("0d1622"))
				if i==COURSE[job.progress]:panel.draw_circle(pt+Vector2(48,18),11.,Color("f5b762"))
				if i==job.slot:panel.draw_rect(Rect2(pt+Vector2(18,6),Vector2(60,25)),c)
