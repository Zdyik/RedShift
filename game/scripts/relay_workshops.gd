extends RefCounted
## Hands-on trade demonstrations. The same equipment can be used at home.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("12212e")
const SHELL:=Color("d6cdbd")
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

static func bench(f,pt:Vector3,k:int):
	var t:Color=TINT[k]
	f.paint(INK)
	f.box(pt+Y*.05,Vector3(2.03,.1,.82))
	f.paint(t,.23,.13,.54)
	f.box(pt+Vector3(0,.104,.372),Vector3(1.95,.035,.039))
	match k:
		0:
			for j in 3:
				var v:=pt+X*(j-1)*.59
				f.paint(SHELL)
				f.rod(v+Y*.1,v+Y*.24,.25,.235,16)
				f.paint(INK)
				f.rod(v+Y*.24,v+Y*.95,.213,.213,18)
				f.paint(t,.23,.26,.69)
				for h in [.24,.95]:f.ring(v+Y*h,Y,.224,.023,16,5)
				for n in 6:
					var p:=v+Y*.27+Z*.207+X*(n-2.5)*.046
					f.paint(t.lerp(SHELL,n/8.),.36,.29,.39)
					f.rod(p,p+Y*(.19+sin(n+j)*.13)+X*.052,.026,.011,6)
		1:
			f.paint(SHELL)
			f.rod(pt+Y*.1,pt+Y*.24,.42,.38,24)
			for i in 3:
				var v:=pt+Vector3(-.78+.09*i,.12,0.)
				f.paint(t)
				f.rod(v,v+Y*(.46-i*.073),.017,.018,7)
			f.paint(INK)
			f.rod(pt+Y*.23,pt+Y*.28,.42,.42,24)
		2:
			for s in [-1.,1.]:
				var v:Vector3=pt+X*.78*s
				f.paint(SHELL)
				f.rod(v,v+Y*.51,.097,.068,9)
				f.paint(t,.26,.22,.91)
				f.ring(v+Y*.51,X,.25,.033,19,6)
				f.rod(v+Y*.51,pt+Y*.51,.013,.013,6)
		3:
			for i in 3:
				f.paint(t,.23,.3,.7)
				f.ring(pt+Y*.11,Y,.21+i*.083,.014,20,5)
			for s in [-1.,1.]:
				f.paint(SHELL)
				f.box(pt+Vector3(.71*s,.24,0),Vector3(.22,.29,.4))

func _moving(k:int)->Mesh:
	if exhibits.has(k):return exhibits[k]
	var t:Color=TINT[k]
	var f:=F.new()
	match k:
		0:
			for j in 3:
				var v:=Vector3((j-1)*.59,.63+sin(j*2.)*.102,.248)
				f.paint(Color("ffbf77") if j==1 else t,.21,.16,.81)
				f.ball(v,Vector3(.089,.051,.042),9,6)
				f.rod(v-X*.082,v-X*.143,.009,.052,4)
				f.paint(SHELL,.4,.1,.55)
				for i in 3:f.ball(v+Y*(.12+.07*i)+X*sin(i*3.+j)*.1,Vector3.ONE*.014,6,4)
		1:
			f.paint(Color("b65c39"),.47,.12)
			f.turned(Vector3.ZERO,[Vector2(.21,0),Vector2(.19,.07),Vector2(.323,.32),Vector2(.295,.41),Vector2(.133,.61),Vector2(.15,.72),Vector2(.123,.73),Vector2(.088,.61)],24)
			f.paint(Color("ffdf9c"),.4,.42,.23)
			for i in 8:
				var a:=i*PI*.25
				f.ball(Vector3(.311*cos(a),.31,.311*sin(a)),Vector3(.016,.041,.016),7,5)
			for u in [.33,.36]:f.ring(Y*u,Y,.332-.28*(u-.33),.012,22,6)
		2:
			for j in 6:
				var v:=Y*.51+X*(j-2.5)*.169
				f.paint(Color.from_hsv(j/7.,.55,.9),.23,.3,.78)
				f.rod(v-Y*.28,v,.01,.12,5)
				f.rod(v,v+Y*.28,.12,.012,5)
		3:
			f.paint(SHELL)
			f.ball(Vector3.ZERO,Vector3(.21,.11,.15),13,7)
			for s in [-1.,1.]:
				for d in [-1.,1.]:
					var v:=Vector3(s*.26,0,d*.19)
					f.paint(INK)
					f.rod(Vector3.ZERO,v,.035,.036,6)
					f.paint(t,.28,.23,.81)
					f.ring(v,Y,.124,.021,17,5)
			f.paint(INK)
			f.box(Z*.14,Vector3(.22,.08,.053))
			f.paint(t,.23,.2,.78)
			f.box(Z*.17,Vector3(.16,.025,.02))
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
