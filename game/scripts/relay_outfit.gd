extends RefCounted
## Dock fittings. All dimensions are metres, floor at y=0 within each module.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Hardware=preload("res://scripts/dock_hardware.gd")
const DARK:=Color("101c26")
const GRAY:=Color("516575")
const TRIM:=Color("a3b4bc")
const BONE:=Color("e4ded0")
const OCHRE:=Color("d38432")
const GOLD:=Color("ffb450")
const BLUE:=Color("69ddff")
const GREEN:=Color("79ffc5")
const UP:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT

func build(st):
	_dock(st.hangar)
	_air_handlers(st.hangar)
	_apron(st.hangar)
	_scanners(st.interiors)
	_atrium(st.interiors)
	_terminal(st.interiors)
	_balcony(st.interiors)

func _frame(parent,title:String,point:Vector3) -> Node3D:
	var n:=Node3D.new()
	n.name=title
	n.position=point
	parent.add_child(n)
	return n

func _sign(n:Node3D,t:String,p:Vector3,height:float,c:Color,limit:=120.,rot:=Vector3.ZERO):
	var l:=Kit.label(n,t,p,96,c,1.,rot,Kit.Type.DIN,"paint" if height>1. else "glass")
	l.pixel_size=height/96.
	l.visibility_range_end=limit
	l.visibility_range_end_margin=limit*.1
	l.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

# Bent box section with a bevelled shoulder, used for frames viewed edge-on and face-on.
func _rib(f,half:float,top:float,cut:float,z:float,w:float,d:float,start:=0.):
	var h:=top-cut
	for s in [-1.,1.]:
		f.box(Vector3(s*half,(h+start)*.5,z),Vector3(w,h-start+.38*w,d))
		f.box(Vector3(s*(half-.5*cut),top-.5*cut,z),Vector3(w,cut*sqrt(2.)+.4*w,d),Basis(Z,s*PI*.25))
	f.box(Vector3(0,top,z),Vector3((half-cut)*2.+.41*w,w,d))

func _dock(parent):
	var n:=_frame(parent,"CustomsPressureLock",Vector3(0,-205,215))
	var f:=F.new()
	f.paint(DARK,.36,.41)
	_rib(f,10.6,13.15,3.4,3.5,3.6,3.6)
	f.paint(GRAY,.33,.54)
	_rib(f,10.4,13.,3.1,5.37,2.53,.47)
	f.paint(DARK,.28,.66)
	_rib(f,10.2,12.83,3.,5.64,1.15,.18)
	f.paint(OCHRE,.37,.43)
	_rib(f,9.62,12.28,2.8,5.81,.46,.32)
	f.paint(GOLD,.32,.14,3.)
	_rib(f,9.02,11.66,2.55,5.54,.106,.17,.28)
	f.paint(BLUE,.24,.17,2.5)
	_rib(f,8.91,11.59,2.52,3.24,.136,.15,.28)
	# The lock has paired air reservoirs, flanged unions and protected cable trays.
	for s in [-1.,1.]:
		f.paint(DARK,.42,.41)
		f.box(Vector3(s*19.,8.2,3.6),Vector3(13.8,16.4,6.7))
		Kit.col_box(n,Vector3(13.8,16.4,6.7),Vector3(s*19.,8.2,3.6))
		Kit.col_box(n,Vector3(3.6,10.4,3.6),Vector3(s*10.6,5.2,3.5))
		Kit.col_box(n,Vector3(2.53,10.,.85),Vector3(s*10.4,5.,5.57))
		f.paint(GRAY,.28,.64)
		for j in 3:
			var x:float=s*(13.9+j*1.98)
			f.paint(OCHRE if j==1 else TRIM,.32,.42)
			f.rod(Vector3(x,.64,7.45),Vector3(x,11.7,7.45),.84,.84,24)
			Kit.col_cylinder(n,.88,11.7,Vector3(x,6.49,7.45))
			f.ball(Vector3(x,11.67,7.45),Vector3(.84,.9,.84))
			f.paint(DARK,.36,.64)
			for y in [1.,2.,6.3,10.6,11.6]:
				f.rod(Vector3(x,y,7.45),Vector3(x,y+.21,7.45),.92,.92,16)
			f.paint(GRAY,.28,.68)
			f.pipe([Vector3(x,12.,7.45),Vector3(x,13.5,7.45),Vector3(x+s*1.25,14.75,7.45),Vector3(s*32,14.75-j*.5,6.9-j*.8),Vector3(s*34.,14.,2.)],.25)
			Hardware.coupling(f,Vector3(x,12.98,7.45),UP,.25)
			# Glass sight tube between elbows tapped into the accumulator.
			f.paint(DARK,.37,.47)
			f.bevel(Vector3(x,3.925,8.288),Vector3(.409,2.917,.198))
			f.paint(BLUE,.21,.07,.64,F.GLASS)
			f.rod(Vector3(x,2.605,8.441),Vector3(x,5.25,8.441),.092,-1.,14)
			f.paint(GREEN if j==0 else GOLD,.24,.1,1.12)
			f.box(Vector3(x,3.+j*.266,8.531),Vector3(.072,.71+j*.531,.026))
			f.paint(TRIM,.34,.68)
			for y in [2.61,5.25]:f.rod(Vector3(x,y,8.23),Vector3(x,y,8.57),.162,.136,10)
			for k in 9:f.box(Vector3(x+.15,2.894+k*.252,8.392),Vector3(.092 if k%4==0 else .046,.021,.021))
		f.paint(TRIM,.34,.62)
		for j in 10:
			f.box(Vector3(s*10.65,.68+.88*j,5.82),Vector3(1.18,.61,.28))
			f.box(Vector3(s*22.,.54+j*.51,7.05),Vector3(4.9,.24,.67),Basis(X,.35))
		f.paint(OCHRE,.44,.2)
		f.box(Vector3(s*22.,9.,7.),Vector3(5.25,6.33,.4))
		_sign(n,"03",Vector3(s*22.,9.,7.21),3.56,BONE,350.)
		f.paint(BLUE,.3,.14,2.)
		f.box(Vector3(s*21.95,12.7,7.07),Vector3(5.3,.24,.3))
		f.paint(TRIM,.35,.5)
		f.truss(Vector3(s*26.,17.6,5.2),Vector3(s*51.,34.,3.),2.,2.,.19,8)
		f.paint(GOLD,.32,.2,2.2)
		f.rod(Vector3(s*26.,16.,6.27),Vector3(s*51.,32.4,4.07),.075)
		f.paint(DARK,.35,.64)
		f.box(Vector3(s*19.,.76,8.23),Vector3(13.8,1.52,1.12))
		Kit.col_box(n,Vector3(13.8,1.52,1.16),Vector3(s*19.,.76,8.23))
		f.paint(OCHRE,.46,.3)
		for j in 22: f.box(Vector3(s*(12.86+j*.587),.76,8.816),Vector3(.29,.92,.035),Basis(Z,s*.37))
		f.paint(TRIM,.37,.58)
		for y in [.184,1.326]:f.bevel(Vector3(s*19.,y,8.807),Vector3(13.46,.086,.127))
		Hardware.switchbox(f,Vector3(s*10.64,1.546,5.956))
	f.paint(DARK,.32,.55)
	f.box(Vector3(0,17.4,5.65),Vector3(53.,5.,3.6))
	f.paint(GOLD,.35,.2,1.75)
	for y in [15.2,19.6]: f.box(Vector3(0,y,7.49),Vector3(52.,.082,.11))
	f.paint(GRAY,.45,.53)
	f.truss(Vector3(-37.,21.3,5.),Vector3(37.,21.3,5.),2.7,2.4,.21,18)
	f.place(n,"LockAndAccumulators",W.lit([[Vector3(0,8,14),26.,GOLD,4.],[Vector3(21,12,11),15.,BLUE,2.],[Vector3(-21,12,11),15.,BLUE,2.]]),680.)

func _air_handlers(parent):
	# Vertical service banks repeat high above the pedestrian apron. The rotors
	# turn on their own local axle in the existing station machinery shader.
	var f:=F.new()
	f.paint(DARK,.35,.59)
	f.rod(Z*-2.,Z*.3,14.,13.5,48)
	for i in 2:
		f.paint(GRAY if i==0 else TRIM,.32,.68)
		f.ring(Z*.5,Z,12.15+i*1.45,.64-i*.37,56)
	f.paint(GOLD,.35,.19,1.85)
	f.ring(Z*.9,Z,12.97,.09,56,6)
	f.pivot=Vector2.ZERO
	f.paint(TRIM,.4,.51,.85,F.SPIN_Z)
	for i in 15:
		var b:=Basis(Z,i*TAU/15.)
		f.box(b*Vector3(6.65,0,1.45),Vector3(9.5,1.48,.35),b*Basis(Z,.26)*Basis(X,.58))
	f.pivot=Vector2.INF
	f.paint(GRAY,.29,.61)
	f.rod(Z*.3,Z*3.,3.45,2.65,24)
	f.paint(DARK,.37,.51)
	f.rod(Z*2.98,Z*3.16,2.18,1.988,24)
	f.paint(TRIM,.3,.69)
	f.rod(Z*3.13,Z*3.414,1.28,1.14,18)
	for j in 8:
		var hub:=Basis(Z,j*TAU/8.)*X*1.62
		f.rod(hub+Z*3.12,hub+Z*3.27,.133,-1.,6)
	# Coarse stationary guard ahead of the moving blades.
	f.paint(GRAY,.33,.52)
	for r in [4.9,7.27,9.641,11.998]:
		f.ring(Z*2.679,Z,r,.108,40,5)
	for i in 6:
		var b:=Basis(Z,i*PI/3.)
		f.box(b*Vector3(7.42,0,2.52),Vector3(10.5,.39,.47),b)
	f.paint(OCHRE,.34,.43)
	f.ring(Z*3.,Z,2.49,.21)
	f.paint(DARK,.43,.45)
	f.box(UP*-16.,Vector3(42.,2.,5.))
	f.paint(TRIM,.37,.52)
	f.truss(Vector3(-22.,-17.,2.),Vector3(22.,-17.,2.),2.,1.5,.12,11)
	for s in [-1.,1.]:
		for i in 3:
			var x:float=s*(16.9+i*1.37)
			f.paint(OCHRE if i==0 else GRAY,.34,.55)
			f.pipe([Vector3(x,-21.,1.),Vector3(x,10.,1.),Vector3(x+s*4.,14.,1.),Vector3(x+s*4.,23.,1.)],.53)
			Hardware.coupling(f,Vector3(x,-6.113,1.),UP,.53)
			f.paint(DARK,.46,.4)
			for j in 6: f.box(Vector3(x,-14.+4.5*j,1.),Vector3(1.3,.4,1.4))
		f.paint(BLUE,.34,.15,1.75)
		f.box(Vector3(s*17.,-16.,2.59),Vector3(6.,.17,.32))
	var spots:=[]
	for s in [-1.,1.]:
		for i in 5: spots.append(Transform3D(Basis(UP,-s*PI*.5),Vector3(s*140.,-119.,263.+i*84.)))
	for s in [-1.,1.]: spots.append(Transform3D(Basis.IDENTITY,Vector3(s*65.,-178.,222.)))
	F.many(parent,"AirReclamation",f.mesh(),W.lit([[Vector3(0,0,12.),27.,BLUE,2.4]]),spots,[],740.)
	f=F.new()
	f.paint(GRAY,.39,.5)
	f.truss(Vector3(-144.,0,0),Vector3(144.,0,0),4.,5.,.37,32)
	for s in [-1.,1.]:
		f.paint(DARK,.37,.6)
		f.pipe([Vector3(0,2.,2.9),Vector3(s*103.,2.,2.9),Vector3(s*133.,-22.,2.9),Vector3(s*149.,-22.,2.9)],.91)
		f.paint(OCHRE,.34,.5)
		f.truss(Vector3(s*102.,0,0),Vector3(s*143.,-34.,0),3.,4.,.3,8)
		f.paint(BLUE,.22,.21,2.8)
		for i in 7: f.box(Vector3(s*(5+i*17),-2.65,2.4),Vector3(10.,.2,.26))
	spots.clear()
	for j in 5: spots.append(Transform3D(Basis.IDENTITY,Vector3(0,-84.,262.+84.*j)))
	F.many(parent,"RoofSpans",f.mesh(),W.lit([]),spots,[],880.)

func _apron(parent):
	# Flush inspection hatches, latch wheels and drains around each landing plate.
	var f:=F.new()
	f.paint(DARK,.35,.57)
	f.box(Vector3(0,.011,0),Vector3(7.,.02,3.6))
	f.paint(GRAY,.39,.63)
	f.box(Vector3(-.94,.024,0),Vector3(4.87,.019,3.33))
	for i in 15: f.box(Vector3(2.51,.03,-1.42+i*.203),Vector3(1.66,.05,.095))
	f.paint(DARK,.37,.54)
	f.rod(Vector3(-1,.032,0),Vector3(-1,.044,0),1.41,1.41,16)
	f.paint(TRIM,.36,.65)
	f.ring(Vector3(-1,.05,0),UP,1.28,.034,32,5)
	f.paint(GRAY,.39,.62)
	f.rod(Vector3(-1,.047,0),Vector3(-1,.067,0),1.18,1.18,32)
	f.paint(DARK,.5,.35)
	f.ring(Vector3(-1,.069,0),UP,.783,.014,24,4)
	f.rod(Vector3(-1,.067,0),Vector3(-1,.074,0),.301,.294,16)
	f.paint(TRIM,.34,.73)
	f.rod(Vector3(-1,.074,0),Vector3(-1,.093,0),.216,.187,8)
	f.paint(DARK,.49,.25)
	f.box(Vector3(-1,.096,0),Vector3(.237,.009,.041))
	for side in [-1.,1.]:
		f.bevel(Vector3(-1+side*.537,.074,0),Vector3(.227,.018,.527))
		f.paint(TRIM,.34,.68)
		f.bevel(Vector3(-1+side*.537,.098,0),Vector3(.057,.043,.401))
		f.paint(DARK,.49,.25)
	for i in 8:
		var b:=Basis(UP,i*TAU/8.)
		f.paint(OCHRE,.41,.43)
		f.box(b*Vector3(1.18,.079,0)-X,Vector3(.66,.039,.21),b)
		f.paint(TRIM,.28,.64)
		var p:=b*Vector3(1.12,0,0)-X
		f.rod(p+UP*.095,p+UP*.119,.078,.078,6)
	f.paint(GOLD,.24,.18,1.8)
	for s in [-1.,1.]:
		f.box(Vector3(-3.22,.053,s*1.14),Vector3(.08,.03,.64))
		f.box(Vector3(0,.017,s*2.),Vector3(7.,.02,.055))
	var spots:=[]
	for z in [290.,410.,530.]:
		for x in [-88.,88.]:
			for j in 12:
				var b:=Basis(UP,(j+.5)*PI/6.)
				spots.append(Transform3D(b,Vector3(x,-205.,z)+b*Vector3(0,0,33.5)))
	F.many(parent,"DeckServices",f.mesh(),W.lit([]),spots,[],216.)
	f=F.new()
	for s in [-1.,1.]:
		f.paint(DARK,.45,.38)
		f.box(Vector3(s*4.3,.007,0),Vector3(.71,.014,14.))
		f.paint(OCHRE,.39,.36)
		f.box(Vector3(s*3.7,.014,0),Vector3(.14,.023,13.96))
		f.paint(TRIM,.35,.45)
		for j in 26: f.box(Vector3(s*4.31,.02,-6.63+j*.53),Vector3(.5,.024,.18))
		f.paint(BLUE,.3,.21,1.48)
		f.box(Vector3(s*3.91,.035,0),Vector3(.064,.038,6.6))
		for z in [-2.,0.,2.]:
			f.box(Vector3(s*.78,.021,z),Vector3(1.81,.023,.22),Basis(UP,-s*.52))
	spots.clear()
	for j in 14: spots.append(Transform3D(Basis.IDENTITY,Vector3(0,-205,231.+j*14.)))
	F.many(parent,"ArrivalsLane",f.mesh(),W.lit([]),spots,[],345.)

func _scanners(parent):
	var n:=_frame(parent,"Immigration",Vector3(0,-205,196))
	var f:=F.new()
	f.paint(GRAY,.33,.54)
	_rib(f,2.41,4.55,.94,0,.86,1.49)
	for s in [-1.,1.]:
		f.paint(DARK,.41,.43)
		_rib(f,2.47,4.59,.77,s*.83,.89,.21)
		f.paint(TRIM,.36,.38)
		_rib(f,2.66,4.8,.88,s*.974,.27,.27)
		# Black reveal, alloy shoulders and a recessed insert. The side of
		# the old rectangular strip used to read as a second luminous tube.
		f.paint(DARK,.43,.52)
		_rib(f,2.075,4.18,.67,s*.951,.108,.053,.18)
		for k in [-1.,1.]:
			f.paint(TRIM,.27,.68)
			_rib(f,2.075+k*.042,4.18+k*.042,.67+.024*k,s*.979,.012,.024,.18)
		f.paint(Color("5ed8ef"),.29,.06,2.5)
		_rib(f,2.075,4.18,.67,s*.982,.054,.012,.18)
		f.paint(DARK,.3,.47)
		f.box(Vector3(0,4.62,s*1.001),Vector3(3.35,.66,.27))
		f.paint(OCHRE,.35,.35)
		f.box(Vector3(s*2.42,.51,.94),Vector3(.71,1.,.23))
		f.paint(GRAY,.34,.49)
		for j in 8: f.box(Vector3(s*2.43,2.23+j*.128,.99),Vector3(.52,.052,.13))
		f.paint(DARK,.33,.5)
		f.bevel(Vector3(s*2.43,1.58,.98),Vector3(.67,1.04,.33),Basis.IDENTITY,.054)
		f.paint(TRIM,.36,.57)
		f.bevel(Vector3(s*2.43,1.66,1.145),Vector3(.554,.579,.026))
		preload("res://scripts/prop_print.gd").display(f,10,Vector3(s*2.43,1.66,1.159),.49,.51)
		f.paint(DARK,.37,.34)
		f.bevel(Vector3(s*2.43,1.233,1.168),Vector3(.549,.185,.108))
		f.paint(TRIM,.31,.67)
		f.bevel(Vector3(s*2.43,1.185,1.243),Vector3(.477,.037,.138))
		f.rod(Vector3(s*2.43,2.022,1.144),Vector3(s*2.43,2.022,1.181),.061,.055,16)
		f.paint(Color("1e3949"),.12,.1,0.,F.GLASS)
		f.ball(Vector3(s*2.43,2.022,1.18),Vector3(.04,.04,.031),16,8)
		f.paint(GREEN,.26,.1,.86)
		for k in [-1.,1.]:
			f.box(Vector3(s*2.43+k*.137,2.022,1.146),Vector3(.076,.017,.011))
		f.paint(GREEN,.33,.18,2.3,F.BLINK)
		f.box(Vector3(s*2.43,1.234,1.221),Vector3(.348,.019,.014))
		f.paint(GRAY,.29,.58)
		for j in 2:
			var x:float=s*(2.42-.31*j)
			f.pipe([Vector3(x,4.6,0),Vector3(x,5.42,.1),Vector3(s*1.6,6.3,.1),Vector3(s*.7,6.3,.1),Vector3(s*.7,7.,.1)],.093)
		f.paint(DARK,.36,.5)
		f.box(Vector3(1.8*s,.008,0),Vector3(.24,.013,13.))
		f.paint(BLUE,.28,.21,1.3)
		for j in 12: f.box(Vector3(1.8*s,.024,-5.5+j),Vector3(.042,.013,.57))
		f.paint(OCHRE,.39,.32)
		for j in 5: f.box(Vector3(.4*s,.014,2.3+j*.68),Vector3(.91,.018,.13),Basis(UP,-s*.51))
	# Six replaceable downlight bays under the gantry. The baffles sit
	# proud of the opal sheet so they can occlude it at grazing angles.
	f.paint(GRAY,.39,.64)
	for j in 6:
		var x:float=(j-2.5)*.46
		f.bevel(Vector3(x,4.117,-.012),Vector3(.452,.077,.962),Basis.IDENTITY,.009)
	f.paint(DARK,.44,.46)
	for s in [-1.,1.]:
		f.box(Vector3(0,4.074,s*.424),Vector3(2.78,.023,.075))
		for k in 12:
			f.box(Vector3((k-5.5)*.23,4.074,s*.303),Vector3(.153,.011,.017))
	f.paint(DARK,.44,.57)
	f.bevel(Vector3(0,4.117,.604),Vector3(2.90,.149,.297),Basis.IDENTITY,.024)
	for s in [-1.,1.]:
		f.paint(GRAY,.29,.67)
		f.bevel(Vector3(0,4.048,.62+s*.102),Vector3(2.835,.067,.045),Basis.IDENTITY,.009)
		f.paint(TRIM,.25,.61)
		f.box(Vector3(0,4.019,.62+s*.083),Vector3(2.8,.009,.006))
		for j in 6:
			var x:float=(j-2.5)*.46
			f.paint(DARK,.49,.43)
			f.box(Vector3(x,4.088,.62+s*.134),Vector3(.384,.044,.007))
			f.paint(GRAY,.33,.42)
			for k in 14:
				f.box(Vector3(x+(k-6.5)*.026,4.09,.62+s*.14),Vector3(.008,.043,.012),Basis(Z,.21))
	for j in 7:
		var p:=Vector3((j-3)*.46,4.024,.62)
		f.paint(GRAY,.3,.65)
		f.bevel(p,Vector3(.047,.041,.252),Basis.IDENTITY,.006)
		for s in [-1.,1.]:
			var q:Vector3=p+Z*s*.093
			f.paint(DARK,.47,.25)
			f.rod(q-UP*.019,q-UP*.022,.0135,.0135,12)
			f.paint(TRIM,.27,.82)
			f.rod(q-UP*.022,q-UP*.025,.009,.008,6)
		if j==6: break
		f.paint(TRIM,.24,.78)
		for k in 3:
			f.box(p+X*(k+1)*.115,Vector3(.005,.038,.166))
	var spots:=[]
	for i in 3:
		var x:=float(i-1)*12.
		spots.append(Transform3D(Basis.IDENTITY,X*x))
		_sign(n,"0%d   /   CLEARANCE"%(i+1),Vector3(x,4.62,1.139),.318,GREEN)
		_sign(n,"BAY  03",Vector3(x,4.62,-1.139),.36,GOLD,115.,Vector3(0,180,0))
		for s in [-1.,1.]: Kit.col_box(n,Vector3(.79,3.7,2.17),Vector3(x+s*2.4,1.85,.05))
	var receivers:=W.lit([[Vector3(0,3.,3.2),6.,BLUE,.96]])
	var lines:=[[Vector3(-1.38,4.015,.62),Vector3(1.38,4.015,.62),.061,1.45,Color("a1edff"),3.25]]
	for s in [-1.,1.]:
		lines.append([Vector3(-1.4,4.18,s*1.017),Vector3(1.4,4.18,s*1.017),.031,.77,BLUE,3.85])
		lines.append([Vector3(s*2.075,.18,1.017),Vector3(s*2.075,3.51,1.017),.028,.68,BLUE,3.65])
	F.many(n,"BioScanners",f.mesh(),Mats.tubes(receivers,lines),spots,[],130.,true)
	f=F.new()
	f.paint(GRAY,.37,.58)
	f.truss(Vector3(-22,7.,0),Vector3(22,7.,0),.81,.96,.089,27)
	for x in [-17.,-6.,6.,17.]:
		f.paint(TRIM,.31,.63)
		f.rod(Vector3(x,7.,0),Vector3(x,23.9,0),.12)
		f.paint(GOLD,.28,.21,1.8)
		f.box(Vector3(x,6.44,.1),Vector3(3.1,.12,.32))
	f.place(n,"ScanBus",W.lit([]),135.)

func _atrium(parent):
	var n:=_frame(parent,"RelayOrrery",Vector3(0,-205,158))
	var f:=F.new()
	# Stair-stepped projector, four banks of copper cooling fins and lens iris.
	f.paint(DARK,.37,.54)
	f.box(UP*.57,Vector3(8.06,1.14,8.06))
	f.paint(TRIM,.3,.65)
	f.box(UP*1.12,Vector3(8.21,.14,8.21))
	for j in 4:
		f.at=Transform3D(Basis(UP,j*PI*.5),Vector3.ZERO)
		f.paint(OCHRE,.33,.57)
		for i in 34: f.box(Vector3(-3.8+i*.23,.56,4.04),Vector3(.11,.69,.14),Basis(UP,.4))
		f.paint(DARK,.37,.4)
		f.box(Vector3(0,.55,4.12),Vector3(4.4,.7,.16))
		f.paint(BLUE,.3,.2,2.)
		f.box(Vector3(0,.12,4.09),Vector3(7.93,.056,.055))
		_sign(n,"HIGH   COUNCIL    /    RELAY   03",f.at*Vector3(0,.55,4.204),.224,BONE,55.,Vector3(0,j*90.,0))
		# The four interaction points in BayOps share this tactile control row.
		f.at=f.at*Transform3D(Basis(X,-.346),Vector3(0,1.003,4.151))
		f.paint(DARK,.49,.34)
		f.bevel(Vector3.ZERO,Vector3(1.433,.329,.176))
		f.paint(TRIM,.33,.69)
		f.bevel(Z*.087,Vector3(1.307,.274,.017))
		for s in [-1.,1.]:
			preload("res://scripts/service_hardware.gd").dial(f,Vector3(.474*s,0,.096),.086,BLUE,s*.72)
		preload("res://scripts/prop_print.gd").display(f,11,Vector3(0,0,.097),.654,.213)
	f.at=Transform3D.IDENTITY
	f.paint(GRAY,.36,.65)
	f.rod(UP*1.18,UP*1.43,4.,3.65,32)
	f.paint(DARK,.3,.55)
	f.rod(UP*1.41,UP*1.55,3.54,3.46,48)
	f.paint(BLUE,.31,.24,2.4)
	for i in 4: f.ring(UP*1.55,UP,1.4+.67*i,.037,64,6)
	for i in 32:
		var b:=Basis(UP,i*PI/16.)
		f.paint(TRIM,.34,.65)
		f.box(b*Vector3(2.38,1.62,0),Vector3(1.56,.17,.21),b*Basis(UP,.35))
		f.paint(GOLD,.28,.2,1.85)
		f.box(b*Vector3(3.75,1.33,0),Vector3(.36,.067,.14),b)
		f.paint(BLUE,.27,.17,1.45)
		f.box(b*Vector3(1.32,1.9,0),Vector3(.018,.68,.018))
	# Ribbed seat edges follow the four existing bench colliders.
	for i in 4:
		var a:=PI*.25+i*PI*.5
		f.at=Transform3D(Basis(UP,PI*.5-a),Vector3(8*cos(a),0,8*sin(a)))
		f.paint(DARK,.39,.4)
		f.box(UP*.26,Vector3(4.08,.51,1.04))
		f.paint(Color("af6740"),.48,.12)
		for j in 7: f.box(Vector3(0,.545,-.45+j*.15),Vector3(4.05,.078,.132))
		f.paint(TRIM,.33,.56)
		for x in [-1.85,0.,1.85]:
			f.pipe([Vector3(x,.5,-.37),Vector3(x,.7,-.35),Vector3(x,.73,.32),Vector3(x,.5,.37)],.04)
		f.paint(GOLD,.3,.18,1.24)
		for s in [-1.,1.]: f.box(Vector3(0,.21,s*.523),Vector3(3.62,.037,.018))
	f.at=Transform3D.IDENTITY
	f.place(n,"Projector",W.lit([[UP*4.,10.,BLUE,2.6]]),130.,true)
	var lens:=Kit.collision_body(n)
	Kit.box_part(lens,UP*.57,Vector3(8.14,1.14,8.14))
	Kit.box_part(lens,UP*1.12,Vector3(8.21,.14,8.21))
	Kit.tapered_part(lens,UP*1.18,4.,3.65,.25)
	Kit.cylinder_part(lens,UP*1.48,3.54,.14)
	# The globe stays upright. The illuminated model ring precesses around it.
	var globe:=SphereMesh.new()
	globe.radius=2.37
	globe.height=4.74
	var world:=Kit.mi(parent.holo,globe,Mats.sm("relay_projection"))
	world.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f=F.new()
	f.at=Transform3D(Basis(Z,-.32)*Basis(X,.34),Vector3.ZERO)
	f.paint(BLUE,.29,.17,.94)
	for y in [-.21,.21]: f.ring(UP*y,UP,4.28,.034,96,5)
	f.ring(Vector3.ZERO,UP,3.71,.013,96,5)
	f.paint(GOLD,.3,.2,.97)
	f.ring(Vector3.ZERO,UP,4.91,.012,96,5)
	for j in 96:
		var b:=Basis(UP,j*TAU/96.)
		f.paint(BLUE,.25,.1,.58)
		f.box(b*Vector3(4.27,0,0),Vector3(.25,.22,.21),b)
		if j%4: continue
		f.paint(GOLD,.26,.2,.84)
		f.box(b*Vector3(4.3,.07,0),Vector3(.55,.65,.145),b)
		f.box(b*Vector3(4.92,0,0),Vector3(.36,.04,.048),b)
		if j%12: continue
		f.paint(BLUE,.26,.14,1.6)
		f.rod(b*X*2.4,b*X*4.19,.019)
		f.ball(b*X*4.91,Vector3.ONE*.103,8,5)
	f.place(parent.holo,"ScaleModel",W.lit([]),135.)

func _terminal(parent):
	var n:=_frame(parent,"RingTerminal",Vector3(0,-205,118))
	var f:=F.new()
	f.paint(DARK,.37,.54)
	_rib(f,3.42,5.03,1.14,2.83,1.29,5.58)
	f.paint(TRIM,.34,.53)
	_rib(f,3.46,5.06,1.12,5.65,.84,.32)
	f.paint(OCHRE,.35,.45)
	_rib(f,3.22,4.87,1.,5.86,.23,.12)
	f.paint(BLUE,.29,.18,2.2)
	_rib(f,3.,4.64,.93,5.85,.068,.088,.15)
	f.paint(DARK,.38,.53)
	f.box(Vector3(0,7.86,1.03),Vector3(31.,2.45,2.))
	_sign(n,"RING TRANSFER      /      GALLERY     +     MARKET     +     TERRACE",Vector3(0,7.83,2.037),.84,BONE,126.)
	for s in [-1.,1.]:
		Kit.col_box(n,Vector3(1.35,4.23,5.72),Vector3(s*3.41,2.11,2.89))
		f.paint(GRAY,.35,.4)
		f.box(Vector3(9.*s,3.29,.84),Vector3(9.72,6.58,1.63))
		Kit.col_box(n,Vector3(9.72,6.66,1.72),Vector3(9.*s,3.3,.86))
		f.paint(DARK,.3,.25)
		f.box(Vector3(9.*s,3.62,1.63),Vector3(9.24,5.21,.21))
		f.paint(GOLD,.33,.15,1.85)
		f.box(Vector3(9.*s,5.95,1.75),Vector3(8.49,.068,.045))
		var lines:=["UPLINK    /    RING EXPRESS","D1       DOCK CONTROL","M2       TRADE CANYON","R3–6    RESIDENCES"] if s>0 else ["D0    /    CONCOURSE","01      ARRIVALS","02      THE LAST LIGHT","03      RELAY MARKET"]
		for i in 4:
			var y:=5.29-i*1.19
			_sign(n,lines[i],Vector3(s*9.,y,1.739),.53 if i==0 else .52,GOLD if i==0 else BONE)
			f.paint(GRAY,.3,.2)
			f.box(Vector3(9.*s,y-.55,1.77),Vector3(8.37,.036,.022))
			if i:
				f.paint(GREEN,.3,.2,1.7,F.PULSE)
				f.box(Vector3(9.*s-3.97,y,1.79),Vector3(.086,.57,.044))
		f.paint(BLUE,.32,.12,1.5)
		f.box(Vector3(s*3.,.012,10.),Vector3(.074,.022,8.5))
		for j in 6: f.box(Vector3(s*.63,.017,6.82+j*.67),Vector3(1.38,.023,.093),Basis(UP,-s*.45))
		f.paint(GRAY,.35,.5)
		for j in 14: f.box(Vector3(s*(15.9+.49*j),5.,.45),Vector3(.23,10.,.78),Basis(UP,s*.47))
	f.place(n,"Mezzanine",W.lit([[Vector3(0,4.,10.),15.,BLUE,3.]]),128.)

func _balcony(parent):
	# The clerestory over the transfer boards. Keep the lower walls free for
	# the existing directory and the jobs interaction.
	var n:=_frame(parent,"DepartureGallery",Vector3(0,-205,118))
	var f:=F.new()
	f.paint(DARK,.34,.48)
	f.box(Vector3(0,10.,1.35),Vector3(43.,.82,2.67))
	f.paint(TRIM,.31,.54)
	f.box(Vector3(0,10.34,2.71),Vector3(43.1,.27,.24))
	f.paint(GOLD,.32,.19,1.65)
	f.box(Vector3(0,9.89,2.72),Vector3(42.4,.06,.09))
	for j in 9:
		var x:float=(j-4)*4.64
		f.paint(DARK,.34,.45)
		f.box(Vector3(x,13.22,.81),Vector3(4.56,5.74,1.6))
		f.paint(Color("456280"),.27,.26,.54,F.WINDOWS)
		f.panel(Vector3(x,13.49,1.62),Vector2(4.19,4.29))
		f.paint(TRIM,.35,.54)
		for k in [-1.,1.]:
			f.box(Vector3(x+1.24*k,13.49,1.69),Vector3(.086,4.31,.137))
			f.box(Vector3(x+1.24*k,11.08,2.48),Vector3(.076,1.42,.096))
		f.paint(GRAY,.31,.51)
		f.box(Vector3(x,15.83,1.91),Vector3(4.53,.31,1.05))
		f.paint(BLUE,.31,.16,1.24)
		f.box(Vector3(x,15.69,2.39),Vector3(2.7,.077,.13))
	f.paint(TRIM,.29,.6)
	for y in [10.76,11.24,11.76]:
		f.rod(Vector3(-21.,y,2.48),Vector3(21.,y,2.48),.047)
	for s in [-1.,1.]:
		for j in 4:
			var x:float=s*(22.35+.64*j)
			f.paint(GRAY,.36,.48)
			f.pipe([Vector3(x,.15,.72),Vector3(x,10.63,1.03),Vector3(x-4.*s,17.65,1.03),Vector3(x-4.*s,23.21,1.03)],.2)
			f.paint(GOLD,.31,.2,1.1)
			for y in [1.,4.,7.,10.]:
				f.rod(Vector3(x,y,1.),Vector3(x,y+.18,1.),.248)
	f.place(n,"ConcourseOffices",W.lit([[Vector3(0,10.,8.),26.,BLUE,1.]]),136.)
