extends RefCounted
## Interior refit, in the Kestrel's local frame. Fittings are grouped by bay and stay on
## the ship lighting layer so the hangar floods don't shine through the hull.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const INK:=Color("0d1922")
const CARBON:=Color("263543")
const ALLOY:=Color("8595a2")
const ENAMEL:=Color("d1d4cb")
const OXIDE:=Color("a94f23")
const COPPER:=Color("c28143")
const AMBER:=Color("ffab48")
const ICE:=Color("74daff")
const MINT:=Color("7cf0bb")
const UP:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
const BAY:=4

func fit(ship:Node3D):
	var root:=Node3D.new()
	root.name="KestrelSystems"
	ship.add_child(root)
	_bridge(root)
	_passage(root)
	_hold(root)
	_ramp(ship.find_child("RAMP",true,false))
	_machinery(root)
	for mi in root.find_children("*","GeometryInstance3D",true,false): mi.layers=BAY

func _ramp(ramp:Node3D):
	if not ramp:return
	# The cargo cut-out in the hull is open at both edges. Attach guards
	# to the hinged leaf so their contacts follow deployment and retraction.
	var rails:=Kit.collision_body(ramp)
	var f:=F.new()
	for s in [-1.,1.]:
		var x:float=s*2.81
		f.paint(INK,.38,.35)
		f.box(Vector3(x,.12,5.),Vector3(.16,.24,9.86))
		f.paint(ALLOY,.32,.54)
		for j in 8:
			f.box(Vector3(x,.565,.17+j*1.38),Vector3(.095,1.12,.096))
		f.rod(Vector3(x,.63,.12),Vector3(x,.63,9.88),.036)
		f.paint(COPPER,.34,.58)
		f.rod(Vector3(x,1.1,.12),Vector3(x,1.1,9.88),.052)
		f.paint(AMBER,.34,.18,1.48)
		for j in 7:
			f.box(Vector3(x-s*.083,.16,.86+j*1.38),Vector3(.014,.046,.69))
		Kit.box_part(rails,Vector3(x,.566,5.),Vector3(.15,1.17,9.86))
	f.place(ramp,"RampGuards",W.lit([]),78.,true)

func _plate(n,t:String,p:Vector3,height:float,c:Color,yaw:=180.):
	var label:=Kit.label(n,t,p,80,c,1.1,Vector3(0,yaw,0),Ui.head)
	label.pixel_size=height/80.
	label.visibility_range_end=44.
	label.visibility_range_end_margin=6.
	label.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

# Face points down the z axis toward the viewer at positive z.
func _avionics(f,base:Transform3D,variant:int):
	f.at=base
	f.paint(INK,.36,.44)
	f.bevel(Vector3.ZERO,Vector3(1.17,.65,.099))
	f.paint(ALLOY,.31,.57)
	for s in [-1.,1.]:
		f.box(Vector3(s*.574,0,.055),Vector3(.026,.59,.035))
		for y in [-.29,.29]:
			f.rod(Vector3(s*.535,y,.04),Vector3(s*.535,y,.062),.014,.014,6)
	var c:=ICE if variant%2==0 else MINT
	f.paint(c,.28,.1,.88,F.SCREEN)
	f.panel(Vector3(-.112,.029,.051),Vector2(.83,.47))
	f.paint(CARBON,.35,.38)
	f.bevel(Vector3(.43,.022,.059),Vector3(.212,.54,.034))
	for i in 7:
		f.paint(AMBER if i==0 else c,.26,.1,.9,F.BLINK if i==0 else F.LAMP)
		f.box(Vector3(.388,.213-i*.062,.083),Vector3(.055,.019,.012))
		f.paint(ENAMEL,.35,.29)
		f.box(Vector3(.48,.213-i*.062,.088),Vector3(.067,.028,.024))
	f.paint(ALLOY,.39,.46)
	for j in 10: f.box(Vector3(-.476+.079*j,-.264,.061),Vector3(.058,.038,.024))

func _bridge(root):
	var f:=F.new()
	# Instrument wells follow the curved pressure shell and leave the centre sightline clear.
	for s in [-1.,1.]:
		for i in 3:
			var b:=Basis(Z,-s*(.185+i*.115))
			f.at=Transform3D(b,Vector3(0,4.33,-28.17))
			f.paint(CARBON,.33,.51)
			f.bevel(Vector3(s*.51,3.4,0),Vector3(.111,.27,5.47))
			f.paint(COPPER if i==1 else ALLOY,.3,.64)
			f.rod(Vector3(s*.51,3.27,-2.72),Vector3(s*.51,3.27,2.73),.052)
			f.paint(ICE,.27,.18,1.)
			for j in 5: f.box(Vector3(s*.511,3.202,-2.27+1.12*j),Vector3(.039,.023,.73))
			f.paint(ALLOY,.31,.56)
			for z in [-2.53,-.32,2.43]: f.box(Vector3(s*.51,3.5,z),Vector3(.204,.63,.095))
		for x in [2.07,3.39]:
			_avionics(f,Transform3D(Basis(UP,PI)*Basis(X,-.17),Vector3(s*x,4.54,-25.49)),int(x))
		f.at=Transform3D(Basis.IDENTITY,Vector3(0,4,-25))
		for i in 2:
			f.paint(INK,.36,.44)
			f.bevel(Vector3(s*(2.1+i*1.24),2.23,-.48),Vector3(1.11,.56,.098))
			f.paint(ALLOY,.35,.39)
			for j in 10:
				f.box(Vector3(s*(1.68+i*1.24+j*.092),2.22,-.55),Vector3(.047,.38,.06),Basis(UP,.35))
			f.paint(AMBER,.26,.21,1.15)
			f.bevel(Vector3(s*(2.1+i*1.24),1.88,-.53),Vector3(1.04,.022,.035))
		f.paint(COPPER,.3,.54)
		f.pipe([Vector3(s*3.9,.13,-.47),Vector3(s*3.9,1.97,-.47),Vector3(s*3.25,2.64,-.47),Vector3(s*1.44,2.64,-.47)],.041)
		f.paint(INK,.37,.58)
		f.bevel(Vector3(s*1.15,1.11,-.398),Vector3(.227,2.22,.29))
		for j in 4:
			f.paint(ENAMEL,.36,.34)
			f.bevel(Vector3(s*1.146,.31+.55*j,-.562),Vector3(.168,.48,.064))
			f.paint(CARBON,.33,.56)
			f.box(Vector3(s*1.148,.31+.55*j,-.597),Vector3(.085,.326,.023))
		f.paint(AMBER,.27,.12,1.1)
		f.box(Vector3(s*1.035,1.18,-.55),Vector3(.018,1.96,.04))
		f.paint(CARBON,.3,.5)
		f.box(Vector3(s*1.87,.019,-3.39),Vector3(.34,.032,5.53))
		f.paint(ALLOY,.37,.59)
		for j in 49: f.box(Vector3(s*1.87,.044,-.72-.11*j),Vector3(.24,.022,.051))
	# Overhead master junction and recessed landing-status telltales.
	f.paint(INK,.32,.49)
	f.box(Vector3(0,3.22,-.34),Vector3(2.32,.54,.21))
	for j in 13:
		f.paint(AMBER if j%5==1 else ICE,.3,.11,.88,F.BLINK if j%5==1 else F.LAMP)
		f.box(Vector3((j-6)*.154,3.22,-.46),Vector3(.096,.103,.02))
	f.place(root,"BridgeInstruments",W.lit([],{"wear":.24,"grime":.17}),62.)

func _passage(root):
	var f:=F.new()
	# Door openings are at -18.92, -5 and 9.5. Spans end before the original sliding leaves.
	for s in [-1.,1.]:
		for i in 3:
			f.paint([ALLOY,COPPER,CARBON][i],.36,.51)
			var a:=Vector3(s*(.66+i*.152),7.02-i*.065,-24.84)
			f.rod(a,a+Z*40.7,.057,.057,10)
		for segment in [[-24.68,-19.98],[-17.86,-6.06],[-3.94,8.44],[10.56,15.75]]:
			var span:float=segment[1]-segment[0]
			var count:=roundi(span/2.32)
			var width:=span/count
			for j in count:
				var z:float=segment[0]+(j+.5)*width
				var b:=Basis(UP,-s*PI*.5)
				f.at=Transform3D(b,Vector3(s*1.21,4.,z))
				f.paint(CARBON,.38,.42)
				f.bevel(Vector3(0,1.36,0),Vector3(width-.034,2.68,.043))
				f.paint(ENAMEL,.43,.21)
				f.bevel(Vector3(0,1.81,.037),Vector3(width-.156,1.48,.056))
				f.paint(ALLOY,.37,.41)
				f.box(Vector3(0,.544,.044),Vector3(width-.168,.83,.057))
				f.paint(INK,.37,.35)
				f.box(Vector3(0,2.29,.071),Vector3(width*.59,.32,.025))
				f.box(Vector3(0,.56,.074),Vector3(width*.72,.53,.028))
				f.paint(CARBON,.33,.43)
				for k in 7:
					f.box(Vector3(0,.36+k*.066,.1),Vector3(width*.65,.032,.041),Basis(X,.42))
				f.paint(ALLOY,.31,.53)
				for k in 14:
					f.box(Vector3((k-6.5)*width*.039,2.29,.098),Vector3(.027,.237,.029),Basis(UP,.45))
				# Pressed recessed access panel with latch pairs, seal and ID marks.
				for side in [-1.,1.]:
					var cx:float=side*width*.402
					f.paint(CARBON,.46,.52)
					f.box(Vector3(cx,1.894,.067),Vector3(.012,.936,.009))
					for y in [1.468,2.332]:
						var stud:=Vector3(cx,y,.076)
						f.paint(ALLOY,.22,.71)
						f.rod(stud,stud+Z*.012,.028,-1.,8)
						f.paint(INK,.54,.43)
						f.rod(stud+Z*.012,stud+Z*.014,.012,-1.,6)
				f.paint(ALLOY,.27,.51)
				f.bevel(Vector3(-.257,1.447,.072),Vector3(.27,.102,.012))
				f.paint(INK,.52,.19)
				for m in 7:
					f.box(Vector3(-.357+.031*m,1.444,.08),Vector3(.01+.007*(m%3),.059,.004))
				f.paint(OXIDE,.43,.32)
				f.bevel(Vector3(0,1.22,.069),Vector3(width-.172,.132,.018))
				f.paint(COPPER,.35,.53)
				f.rod(Vector3(-width*.44,1.,.093),Vector3(width*.44,1.,.093),.026)
				f.paint(CARBON,.36,.48)
				for k in [-1.,1.]:
					f.box(Vector3(k*width*.386,1.,.073),Vector3(.06,.115,.109))
					f.rod(Vector3(k*width*.432,1.49,.061),Vector3(k*width*.432,1.49,.084),.021,.021,6)
				if (j+int(s))%3==0:
					_avionics(f,Transform3D(b,Vector3(s*1.112,5.77,z)),j)
				else:
					f.paint(CARBON,.37,.31)
					f.bevel(Vector3(0,1.74,.073),Vector3(.45,.119,.025))
					f.paint(ICE,.33,.1,1.)
					for k in 4: f.box(Vector3(-.154+k*.073,1.74,.093),Vector3(.038,.033,.011))
		f.at=Transform3D.IDENTITY
		for z in [-18.92,-5.,9.5]:
			for k in [-1.,1.]:
				f.paint(INK,.36,.39)
				f.box(Vector3(s*1.174,5.18,z+k*.812),Vector3(.167,2.36,.24))
				f.paint(ALLOY,.32,.48)
				for j in 3: f.box(Vector3(s*1.083,4.4+j*.78,z+k*.833),Vector3(.051,.676,.174))
				f.paint(ICE,.32,.14,1.15)
				f.box(Vector3(s*1.052,5.22,z+k*.748),Vector3(.024,1.93,.021))
			f.paint(INK,.38,.46)
			f.bevel(Vector3(s*1.15,6.4,z),Vector3(.19,.18,1.68))
			f.paint(AMBER,.35,.17,1.3)
			f.box(Vector3(s*1.044,6.411,z),Vector3(.024,.027,1.46))
		f.paint(CARBON,.35,.54)
		f.box(Vector3(s*.83,4.006,-4.6),Vector3(.267,.011,40.35))
		f.paint(ALLOY,.33,.56)
		for i in 166:
			f.box(Vector3(s*.83,4.016,-24.55+.241*i),Vector3(.18,.01,.107))
		f.paint(AMBER,.34,.12,.83)
		for j in 24:
			f.box(Vector3(s*.66,4.019,-24.45+1.69*j),Vector3(.028,.013,.66))
	f.place(root,"Deck02ServiceWalls",W.lit([],{"wear":.27,"grime":.18}),57.)
	f=F.new()
	for s in [-1.,1.]:
		var turn:=Basis(Z,s*.7854)
		f.paint(CARBON,.38,.48)
		f.bevel(Vector3(s*.831,2.65,0),Vector3(.236,.951,.24),turn)
		f.box(Vector3(1.109*s,1.19,0),Vector3(.162,2.31,.203))
		f.paint(ALLOY,.34,.5)
		f.box(Vector3(.789*s,2.61,0),Vector3(.207,.772,.286),turn)
		f.paint(ICE,.31,.22,1.43)
		f.box(Vector3(.706*s,2.523,0),Vector3(.038,.598,.136),turn)
		f.paint(COPPER,.35,.56)
		for y in [.23,1.12,2.23]: f.box(Vector3(1.076*s,y,0),Vector3(.169,.078,.274))
	f.paint(INK,.36,.41)
	f.box(Vector3(0,3.026,0),Vector3(1.19,.209,.235))
	f.paint(ENAMEL,.33,.27)
	for i in 12: f.box(Vector3(-.44+i*.08,2.935,0),Vector3(.043,.068,.25))
	var spots:=[]
	for z in [-24.39,-21.93,-16.1,-12.23,-8.29,-2.21,1.63,5.62,11.78,15.65]:
		spots.append(Transform3D(Basis.IDENTITY,Vector3(0,4,z)))
	F.many(root,"PressureRibs",f.mesh(),W.lit([],{"wear":.32}),spots,[],62.)

func _hold(root):
	var f:=F.new()
	var frame:=Kit.collision_body(root)
	# Load deck and stair landing. The rails and stairs retain the original collision.
	for s in [-1.,1.]:
		for i in 3:
			var x:float=s*(3.45+i*.207)
			f.paint(COPPER if i==1 else ALLOY,.3,.59)
			f.pipe([Vector3(x,2.55,31.72),Vector3(x,5.41,31.72),Vector3(s*2.27,6.81-i*.18,31.72),Vector3(s*1.55,6.81-i*.18,31.72)],.084)
			f.paint(COPPER if i==1 else CARBON,.31,.61)
			f.rod(Vector3(x,6.32+i*.184,16.3),Vector3(x,6.32+i*.184,31.74),.079)
		f.paint(INK,.33,.45)
		f.box(Vector3(s*2.9,3.04,31.775),Vector3(1.16,5.88,.255))
		Kit.box_part(frame,Vector3(s*2.9,3.04,31.71),Vector3(1.16,5.88,.39))
		f.paint(OXIDE,.37,.31)
		for j in 5:
			f.box(Vector3(s*2.91,.66+j*1.15,31.591),Vector3(1.,1.074,.15))
			f.paint(ALLOY,.31,.57)
			f.box(Vector3(s*2.9,1.+j*1.15,31.49),Vector3(.6,.056,.084))
			f.paint(OXIDE,.37,.31)
		f.paint(AMBER,.34,.22,1.55)
		f.box(Vector3(s*2.19,2.82,31.717),Vector3(.062,4.68,.077))
		f.paint(CARBON,.43,.42)
		# The starboard stair has only 1.2 m of usable width. Recess its
		# liner and light strip into the bulkhead above the handrail.
		var panel_start:=23. if s>0. else 16.46
		var panel_center:=(panel_start+31.86)*.5
		var panel_size:=31.86-panel_start
		f.box(Vector3(s*4.46,4.03,panel_center),Vector3(.134,3.91,panel_size))
		Kit.box_part(frame,Vector3(s*4.39,4.03,panel_center),Vector3(.18,3.91,panel_size))
		if s>0.:
			f.box(Vector3(4.535,4.03,19.73),Vector3(.048,3.91,6.54))
		f.paint(ALLOY,.39,.3)
		for j in 6:
			var z:=17.38+2.54*j
			if s>0. and j<3:
				f.box(Vector3(4.505,4.09,z),Vector3(.028,3.71,2.32))
				continue
			f.box(Vector3(s*4.36,4.09,z),Vector3(.11,3.71,2.32))
			for k in [-1.,1.]:
				f.box(Vector3(s*4.233,4.13,z+k*.52),Vector3(.18,2.17,.142),Basis(X,k*.49))
				Kit.box_part(frame,Vector3(s*4.233,4.13,z+k*.52),Vector3(.18,2.17,.142),Basis(X,k*.49))
		f.paint(INK,.37,.43)
		f.box(Vector3(s*4.186,3.03,panel_center),Vector3(.137,.56,panel_size))
		Kit.box_part(frame,Vector3(s*4.186,3.03,panel_center),Vector3(.175,.56,panel_size))
		if s>0.:f.box(Vector3(4.481,3.03,19.73),Vector3(.022,.56,6.54))
		f.paint(ICE,.28,.13,1.45)
		for j in 5:
			var flush:bool=s>0. and j<2
			f.box(Vector3(4.465 if flush else s*4.107,3.,17.58+j*3.12),Vector3(.016 if flush else .042,.061,2.18))
		f.paint(INK,.36,.5)
		for z in [23.63,26.38,29.13,31.54]:
			f.box(Vector3(s*4.07,3.25,z),Vector3(.329,6.49,.33))
			Kit.box_part(frame,Vector3(s*4.07,3.25,z),Vector3(.36,6.49,.36))
			f.box(Vector3(s*3.43,6.05,z),Vector3(.4,2.047,.33),Basis(Z,s*.75))
			f.paint(COPPER,.33,.61)
			for y in [.23,1.67,3.12,5.09]: f.box(Vector3(s*4.07,y,z),Vector3(.417,.162,.44))
			f.paint(INK,.36,.5)
		f.paint(OXIDE,.41,.25)
		for j in 24: f.box(Vector3(s*3.3,1.083,23.45+j*.34),Vector3(.076,.087,.142))
		# Ribbed guards above the original service lockers.
		for j in 3:
			var z:=24.22+j*2.75
			_avionics(f,Transform3D(Basis(UP,-s*PI*.5),Vector3(s*4.072,3.77,z)),j)
		f.at=Transform3D.IDENTITY
		f.paint(INK,.33,.43)
		f.bevel(Vector3(1.24*s,1.57,16.174),Vector3(.752,3.1,.185))
		Kit.box_part(frame,Vector3(1.24*s,1.57,16.174),Vector3(.752,3.1,.185))
		Kit.box_part(frame,Vector3(2.269*s,1.24,16.21),Vector3(1.17,2.45,.31))
		f.paint(ALLOY,.35,.54)
		f.box(Vector3(s*.953,1.19,16.26),Vector3(.174,2.37,.166))
		f.paint(AMBER,.28,.15,1.4)
		f.box(Vector3(s*.916,1.19,16.36),Vector3(.032,1.97,.034))
		f.paint(COPPER,.33,.6)
		f.pipe([Vector3(1.39*s,.05,16.338),Vector3(1.39*s,2.33,16.338),Vector3(.8*s,3.1,16.338),Vector3(0,3.1,16.338)],.076)
		f.paint(CARBON,.33,.5)
		f.bevel(Vector3(s*2.269,1.24,16.175),Vector3(1.17,2.45,.2))
		for j in 9:
			f.paint(ALLOY,.34,.45)
			f.box(Vector3(s*2.269,.29+j*.103,16.305),Vector3(.99,.058,.147),Basis(X,.44))
		_avionics(f,Transform3D(Basis.IDENTITY,Vector3(s*2.27,1.667,16.37)),int(s+1.))
		f.at=Transform3D.IDENTITY
		f.paint(CARBON,.31,.5)
		f.box(Vector3(s*1.327,.013,19.18),Vector3(.32,.024,6.))
		f.paint(COPPER,.33,.53)
		for j in 19: f.box(Vector3(s*1.327,.033,16.36+j*.31),Vector3(.221,.021,.118),Basis(UP,-s*.54))
	for z in [19.45,23.63,26.38,29.13,31.54]:
		f.paint(CARBON,.36,.5)
		f.truss(Vector3(-4.,6.73,z),Vector3(4.,6.73,z),.28,.5,.056,11)
		f.paint(ICE,.28,.23,1.63)
		for s in [-1.,1.]: f.box(Vector3(s*1.94,6.39,z),Vector3(1.92,.093,.197))
	# Aft engine feedthrough. The service ring stands proud of the bulkhead.
	var c:=Vector3(0,4.8,30.18)
	f.paint(CARBON,.37,.54)
	f.rod(c+Z*1.69,c-Z*.08,2.34,2.1,48)
	f.paint(ALLOY,.33,.56)
	f.ring(c-Z*.08,Z,2.01,.14,56,8)
	f.paint(COPPER,.32,.59)
	f.ring(c-Z*.18,Z,1.76,.08,56,8)
	f.paint(ICE,.29,.14,1.33)
	f.ring(c-Z*.19,Z,1.61,.031,56,6)
	f.paint(INK,.36,.46)
	f.rod(c-Z*.16,c-Z*.48,.86,.67,32)
	f.paint(AMBER,.3,.15,1.14)
	f.ring(c-Z*.49,Z,.54,.021)
	_plate(root,"K   /   07",c-Z*.51,.184,ENAMEL)
	for j in 18:
		var b:=Basis(Z,TAU*j/18.)
		f.paint(CARBON,.38,.45)
		f.box(c+b*Vector3(1.21,0,-.22),Vector3(.813,.219,.158),b*Basis(Z,.34))
		f.paint(ALLOY,.34,.59)
		f.rod(c+b*Vector3(2.,0,-.19),c+b*Vector3(2.,0,-.29),.081,.081,6)
	f.paint(INK,.34,.29)
	f.bevel(Vector3(0,1.397,31.813),Vector3(4.,.87,.17))
	_plate(root,"03    /    FREIGHT LOCK",Vector3(0,1.397,31.706),.318,AMBER)
	_plate(root,"KEEP  CLEAR",Vector3(0,.674,31.813),.19,ENAMEL)
	# Tread nosings match the model's 250 mm rise. Leave stair physics untouched.
	for j in 16:
		var tread:=Vector3(3.88,.25*(j+1),21.89-.34375*j)
		f.paint(ALLOY,.39,.53)
		f.box(tread+UP*.006,Vector3(1.12,.015,.044))
		f.paint(AMBER,.3,.21,.89)
		f.box(tread-X*.46-UP*.024+Z*.02,Vector3(.154,.027,.022))
		f.paint(INK,.43,.35)
		for k in 4: f.box(tread+UP*.007-Z*(.063+.06*k),Vector3(1.07,.012,.022))
	f.paint(COPPER,.33,.6)
	f.rod(Vector3(3.295,1.01,21.92),Vector3(3.295,5.01,16.42),.045)
	f.paint(ICE,.29,.14,1.27)
	f.rod(Vector3(3.284,.935,21.91),Vector3(3.284,4.935,16.41),.013)
	f.place(root,"FreightLock",W.lit([[Vector3(0,3.,27.),9.,ICE,.65],[Vector3(0,2.4,20.),7.,AMBER,.54]],{"wear":.48,"grime":.32}),64.)

func _machinery(root):
	var f:=F.new()
	# Coupled coolant manifold above the existing interactive valve banks.
	for s in [-1.,1.]:
		for j in 3:
			var x:float=s*(3.11+.26*j)
			f.paint([COPPER,ALLOY,OXIDE][j],.34,.58)
			f.rod(Vector3(x,3.445,0.4),Vector3(x,3.445,15.85),.109,.109,12)
		for z in [2.,6.2,10.8,14.9]:
			f.paint(CARBON,.36,.46)
			f.box(Vector3(3.37*s,3.445,z),Vector3(1.,.32,.122))
			f.box(Vector3(5.03*s,3.18,z),Vector3(.49,1.46,.318),Basis(Z,s*.56))
			f.paint(ICE,.31,.13,1.34)
			f.box(Vector3(s*4.812,3.044,z),Vector3(.038,.97,.16),Basis(Z,s*.56))
		for z in [4.,8.5,13.]:
			f.at=Transform3D(Basis(UP,-s*PI*.5),Vector3(s*5.25,2.39,z))
			f.paint(CARBON,.34,.54)
			f.rod(-Z*.16,Z*.43,.85,.78,24)
			f.paint(ALLOY,.32,.61)
			f.ring(Z*.43,Z,.76,.07)
			f.paint(AMBER,.31,.15,1.55)
			f.ring(Z*.49,Z,.596,.021)
			f.paint(INK,.37,.45)
			for j in 12:
				var b:=Basis(Z,TAU*j/12.)
				f.box(b*Vector3(.395,0,.5),Vector3(.421,.091,.09),b*Basis(Z,.3))
			f.paint(COPPER,.32,.56)
			f.rod(Z*.41,Z*.66,.25,.18,12)
			f.at=Transform3D.IDENTITY
	# The reactor fits inside the existing 1.8 m base. Shield petals, return
	# lines and locking dogs repeat around its spine.
	var c:=Vector3(0,0,8.)
	for j in 12:
		var b:=Basis(UP,j*TAU/12.)
		f.at=Transform3D(b,c)
		f.paint(CARBON,.33,.52)
		f.box(Vector3(1.43,1.655,0),Vector3(.193,2.51,.283))
		f.paint(COPPER if j%3==0 else ALLOY,.31,.62)
		f.pipe([Vector3(1.7,.33,0),Vector3(1.574,.58,0),Vector3(1.574,2.61,0),Vector3(1.735,2.98,0)],.063)
		f.paint(ALLOY,.33,.6)
		for y in [.64,1.63,2.61]: f.box(Vector3(1.561,y,0),Vector3(.182,.132,.408))
		f.paint(AMBER,.29,.18,1.2,F.PULSE)
		f.box(Vector3(1.663,1.63,0),Vector3(.024,.064,.24))
		f.paint(CARBON,.41,.4)
		f.box(Vector3(2.163,.012,0),Vector3(.323,.024,1.04))
		f.paint(COPPER,.34,.56)
		for k in 8: f.box(Vector3(2.166,.034,-.437+k*.125),Vector3(.216,.024,.053),Basis(UP,-.46))
	f.at=Transform3D.IDENTITY
	for y in [.21,3.077]:
		f.paint(ICE,.29,.23,1.26)
		f.ring(c+UP*y,UP,1.81,.024,64,6)
	for y in [.51,1.12,1.74,2.36,2.97]:
		f.paint(ALLOY,.33,.63)
		f.ring(c+UP*y,UP,1.255,.036,48,6)
	f.paint(ICE,.28,.2,1.12)
	f.ring(c+UP*.019,UP,2.43,.013,64,5)
	for s in [-1.,1.]:
		for z in [1.91,6.21,10.74,14.96]:
			f.at=Transform3D(Basis(UP,-s*PI*.5),Vector3(5.36*s,1.58,z))
			f.paint(CARBON,.4,.43)
			f.bevel(Vector3.ZERO,Vector3(1.47,3.07,.134))
			f.paint(ALLOY,.36,.54)
			for j in 12: f.box(Vector3(0,-1.38+j*.127,.092),Vector3(1.26,.054,.088),Basis(X,.36))
			_avionics(f,f.at*Transform3D(Basis.IDENTITY,UP*.344+Z*.101),int(z))
	f.place(root,"EngineCircuits",W.lit([[Vector3(0,2.,8.),13.,ICE,.8]]),58.)

# Door ornaments are parented to the moving leaves, never across the aperture.
static func leaf(body:Node3D,side:float):
	var f:=F.new()
	var w:=.425 if side==0. else .65
	f.at=Transform3D(Basis(UP,PI if side==0. else -side*PI*.5),Vector3.ZERO)
	f.paint(INK,.36,.45)
	for x in [-w+.074,w-.074]:
		f.box(Vector3(x,0,.04),Vector3(.047,2.226,.026))
	f.paint(CARBON,.34,.48)
	f.box(Vector3(0,-.55,.04),Vector3(2.*w-.22,.889,.024))
	f.paint(ALLOY,.36,.49)
	for j in 8: f.box(Vector3(0,-.793+.069*j,.058),Vector3(2.*w-.324,.043,.016))
	f.paint(OXIDE,.42,.35)
	f.box(Vector3(0,.769,.042),Vector3(2.*w-.237,.115,.023))
	f.paint(INK,.36,.38)
	for k in 3:
		f.box(Vector3(.108*(k-1),.769,.058),Vector3(.054,.142,.013),Basis(Z,.411))
	f.place(body,"PressureLeaf",W.lit([]),42.).layers=BAY
