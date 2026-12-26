extends RefCounted
## All dimensions are metres. Local front faces +Z. Builders append to the
## caller's Forge, so doors, work stands and lifting gear retain their LODs.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("15222a")
const RUBBER:=Color("1f2223")
const CARBON:=Color("354450")
const STEEL:=Color("6f7e86")
const NICKEL:=Color("c1c7c5")
const ENAMEL:=Color("b6442a")
const HAZARD:=Color("e6992f")
const MINT:=Color("63e8cb")
const CREAM:=Color("e6d8bd")

## Paired flanges and trapped gasket. Axis is a unit vector in the part frame.
static func coupling(f:F,p:Vector3,axis:Vector3,r:float):
	var d:=axis*r
	f.paint(RUBBER,.66,.06)
	f.rod(p-d*.19,p+d*.19,r*1.3,-1.,16)
	f.paint(NICKEL,.32,.71)
	for s in [-1.,1.]:
		f.rod(p+d*s*.043,p+d*s*.3,r*1.44,r*1.4,16)
	f.paint(CARBON,.41,.55)
	var radial:=axis.cross(X if absf(axis.x)<.9 else Y)
	for i in 6:
		var q:=p+radial.rotated(axis,i*PI/3.)*r*1.19
		f.rod(q-d*.45,q+d*.45,r*.118,-1.,6)

static func switchbox(f:F,point:Vector3):
	f.paint(INK,.57,.16)
	f.bevel(point+Z*.025,Vector3(.58,.84,.09))
	f.paint(STEEL,.35,.53)
	f.bevel(point+Z*.081,Vector3(.53,.792,.038))
	f.paint(CARBON,.43,.21)
	f.bevel(point+Z*.104,Vector3(.48,.738,.021))
	f.paint(INK,.39,.13)
	f.bevel(point+Y*.173+Z*.119,Vector3(.412,.273,.027))
	f.paint(MINT,.27,.02,1.38,F.SCREEN)
	f.panel(point+Y*.173+Z*.134,Vector2(.368,.236))
	for s in [-1.,1.]:
		var p:=point+Vector3(.116*s,-.126,.113)
		f.paint(INK,.49,.22)
		f.rod(p,p+Z*.043,.088,-1.,16)
		f.paint(HAZARD if s<0. else ENAMEL,.38,.18)
		f.rod(p+Z*.039,p+Z*.074,.063,.059,16)
		f.paint(NICKEL,.27,.66)
		f.box(p+Z*.075,Vector3(.045,.008,.004))
		if s<0.:f.box(p+Z*.075,Vector3(.008,.045,.005))
	for i in 11:
		f.paint(INK,.61,.15)
		f.box(point+Vector3((i-5)*.036,-.294,.116),Vector3(.014,.059,.006))

## Corrugated front of a transit case with one pair of cam locks.
## The back and sides stay with the original collision volume.
static func container(f:F,p:Vector3,w:float,h:float):
	f.paint(INK,.57,.18)
	f.box(p+Z*.008,Vector3(w*.957,h*.91,.028))
	f.paint(STEEL,.44,.46)
	for j in 12:
		var x:=(j-5.5)*w*.073
		f.box(p+Vector3(x,0,.032),Vector3(w*.043,h*.86,.063))
	for s in [-1.,1.]:
		f.paint(CARBON,.37,.49)
		f.box(p+Vector3(s*w*.464,0,.041),Vector3(w*.049,h*.91,.116))
		f.box(p+Vector3(0,s*h*.417,.052),Vector3(w*.925,.107,.103))
		f.paint(NICKEL,.34,.67)
		var latch:Vector3=p+Vector3(s*w*.103,0,.107)
		f.rod(latch-Y*h*.42,latch+Y*h*.42,.036,-1.,8)
		for y in [-.364,.364]:
			f.paint(CARBON,.46,.24)
			f.box(latch+Y*(h*y),Vector3(.218,.12,.096))
		f.paint(HAZARD,.4,.19)
		f.bevel(latch+Vector3(s*.163,-h*.17,.034),Vector3(.398,.056,.061))
	f.paint(CREAM,.48,.07)
	var slip:=p+Vector3(-w*.298,h*.227,.071)
	f.box(slip,Vector3(.823,.367,.021))
	f.paint(INK,.54,.08)
	for i in 11:
		f.box(slip+Vector3(-.308+.061*i,0,.013),Vector3(.013+.01*(i*7%4),.231,.01))

static func tool_cart(f:F):
	f.paint(ENAMEL,.43,.24)
	f.bevel(Y*.75,Vector3(1.5,1.1,.8),Basis.IDENTITY,.064)
	f.paint(INK,.56,.23)
	f.bevel(Vector3(0,.747,.397),Vector3(1.412,.951,.029))
	f.bevel(Y*1.297,Vector3(1.491,.029,.77))
	for i in 4:
		var drawer:=Vector3(0,.394+i*.233,.411)
		f.paint(ENAMEL,.42,.16)
		f.bevel(drawer,Vector3(1.355,.216,.032))
		f.paint(INK,.49,.21)
		f.box(drawer+Y*.053+Z*.021,Vector3(1.188,.071,.027))
		f.paint(NICKEL,.31,.68)
		f.bevel(drawer+Y*.071+Z*.042,Vector3(1.211,.033,.044))
		f.paint(CREAM,.43)
		f.box(drawer+Vector3(-.472,-.045,.018),Vector3(.181,.065,.006))
		f.paint(INK,.56)
		for k in i+1:
			f.box(drawer+Vector3(-.529+.027*k,-.044,.022),Vector3(.01,.035,.003))
	for s in [-1.,1.]:
		var x:float=s*.614
		for t in [-1.,1.]:
			var wheel:=Vector3(x,.102,t*.286)
			f.paint(RUBBER,.74,.05)
			f.rod(wheel-Z*.041,wheel+Z*.041,.102,-1.,16)
			f.paint(STEEL,.34,.63)
			f.rod(wheel-Z*.051,wheel+Z*.051,.059,-1.,12)
			f.bevel(wheel+Vector3(-.019,.063,t*.054),Vector3(.051,.158,.024),Basis(Z,.29))
		f.paint(NICKEL,.32,.66)
		f.pipe([Vector3(.731*s,1.203,-.234),Vector3(.82*s,1.203,-.234),
			Vector3(.82*s,1.203,.234),Vector3(.731*s,1.203,.234)],.019,8)
		f.paint(CARBON,.49,.24)
		for i in 6:f.box(Vector3(.75*s,.691+i*.05,0),Vector3(.012,.026,.438))
	# Chrome combination spanners and insulated drivers on a rubber mat.
	for i in 3:
		var tool:=Vector3(-.533+i*.173,1.33,0)
		var length:=.214-.028*i
		f.paint(NICKEL,.26,.77)
		f.ring(tool+Z*length,Y,.046,.013,14,5)
		f.bevel(tool,Vector3(.047,.021,length*2.-.061))
		for side in [-1.,1.]:
			f.bevel(tool+Vector3(.027*side,0,-length),Vector3(.023,.029,.094),Basis(Y,-side*.47))
	for i in 3:
		var tool:=Vector3(.145+i*.179,1.344,.085)
		f.paint(NICKEL,.24,.78)
		f.rod(tool,tool-Z*(.367-.05*i),.011,-1.,8)
		f.paint(HAZARD if i==1 else ENAMEL,.48,.05)
		f.rod(tool-Z*.021,tool+Z*.167,.029,.036,12)
		f.paint(RUBBER,.62,.04)
		for j in 3:f.rod(tool+Z*(.093+.027*j),tool+Z*(.106+.027*j),.036,-1.,10)

static func bowser(f:F):
	for s in [-1.,1.]:
		var end:=Vector3(3.15*s,2.1,0)
		f.paint(INK,.51,.31)
		f.rod(end,end+X*s*.14,.54,.42,18)
		f.paint(NICKEL,.38,.62)
		f.rod(end+X*s*.14,end+X*s*.18,.31,-1.,18)
		f.paint(CARBON,.41,.33)
		for x in [1.34,2.37]:
			f.rod(Vector3(s*x-.076,2.1,0),Vector3(s*x+.076,2.1,0),1.377,-1.,32)
			f.bevel(Vector3(s*x,1.083,0),Vector3(.371,.289,2.12))
		f.paint(INK,.37,.16)
		f.bevel(Vector3(-4.26,1.74,1.056*s),Vector3(1.26,.692,.033))
		f.paint(Color("396473"),.16,.16,0.,F.GLASS)
		f.bevel(Vector3(-4.26,1.74,1.077*s),Vector3(1.152,.581,.017))
		f.paint(STEEL,.32,.67)
		f.bevel(Vector3(-4.6,1.256,s*1.053),Vector3(.36,.058,.083))
		f.bevel(Vector3(-4.485,.651,s*1.10),Vector3(.761,.105,.337))
		for x in [-3.6,-1.2,1.2,2.6]:
			var axle:=Vector3(x,.5,s*1.32)
			f.paint(STEEL,.29,.71)
			f.rod(axle,axle+Z*s*.03,.325,.299,18)
			f.paint(INK,.45,.36)
			f.rod(axle+Z*s*.026,axle+Z*s*.077,.134,-1.,8)
			for i in 6:
				var stud:=axle+X.rotated(Z,i*TAU/6.)*.212
				f.rod(stud,stud+Z*s*.049,.029,-1.,6)
	f.paint(STEEL,.4,.61)
	f.rod(Vector3(-4.3,2.24,0),Vector3(-4.3,2.342,0),.179,-1.,16)
	f.bevel(Vector3(0,3.45,0),Vector3(1.317,.183,.826))
	f.rod(Y*3.49,Y*3.646,.365,-1.,18)
	f.paint(HAZARD,.34,.2)
	f.rod(Y*3.632,Y*3.678,.38,-1.,20)
	f.paint(INK,.55,.32)
	f.bevel(Vector3(3.303,1.382,.328),Vector3(.411,.941,.689))
	f.paint(NICKEL,.29,.7)
	f.rod(Vector3(3.278,1.2,.3),Vector3(3.61,1.2,.3),.226,.186,12)
	coupling(f,Vector3(3.49,1.2,.3),X,.164)

static func work_stand(f:F):
	# Ladder, hinged braces and rubber feet follow the existing colliders.
	f.paint(CARBON,.44,.5)
	for x in [7.,9.4]:
		for z in [-1.,1.]:
			var foot:=Vector3(x,0,z)
			f.rod(foot,foot+Y*.077,.129,.101,10)
			for y in [.37,2.77]:f.rod(foot+Y*y,foot+Y*(y+.117),.084,-1.,8)
	for z in [-1.225,-.625]:
		f.rod(Vector3(6.2,0,z),Vector3(6.2,3.37,z+.16),.037,-1.,8)
		f.pipe([Vector3(6.2,3.32,z+.16),Vector3(6.31,3.401,z+.16),Vector3(6.97,3.237,z+.16)],.037,8)
	f.rod(Vector3(7.,.413,-1),Vector3(9.4,2.825,-1),.044,-1.,8)
	f.rod(Vector3(9.4,.413,-1),Vector3(7.,2.825,-1),.044,-1.,8)
	f.paint(HAZARD,.41,.22)
	f.bevel(Vector3(9.4,2.2,-1.),Vector3(.321,.461,.284))
	# Spring-clamped LED work lamp on the actual mast.
	var p:=Vector3(5.,3.8,2.2)
	f.paint(CARBON,.37,.5)
	f.rod(Vector3(5.,0,2.2),p,.05,.04,10)
	f.bevel(p+X*.19,Vector3(.249,.56,.974))
	f.paint(INK,.51,.11)
	f.bevel(p+X*.317,Vector3(.035,.465,.901))
	f.paint(HAZARD,.4,.21)
	for y in [-3.75,-2.6,-.48]:f.rod(p+Y*y,p+Y*(y+.081),.073,-1.,12)
	f.rod(p-Z*.52,p+Z*.52,.075,-1.,10)
	for z in [-.465,.465]:f.bevel(p+Z*z+X*.073,Vector3(.217,.092,.075))
	f.paint(CREAM,.21,.49)
	for j in 6:
		for k in 3:
			var q:=p+Vector3(.335,(k-1)*.14,(j-2.5)*.143)
			f.rod(q,q+X*.019,.063,.056,10)
			f.paint(CREAM,.24,.05,6.,F.LAMP)
			f.rod(q+X*.018,q+X*.024,.043,-1.,10)
			f.paint(CREAM,.21,.49)
