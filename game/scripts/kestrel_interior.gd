extends RefCounted
## Interior refit, in the Kestrel's local frame. Fittings are grouped by bay and stay on
## the ship lighting layer so the hangar floods don't shine through the hull.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Hold=preload("res://scripts/kestrel_hold.gd")
const INK:=Color("0d1922")
const CARBON:=Color("263543")
const ALLOY:=Color("8595a2")
const ENAMEL:=Color("d1d4cb")
const OXIDE:=Color("a94f23")
const COPPER:=Color("c28143")
const AMBER:=Color("ffab48")
const ICE:=Color("74daff")
const DAY:=Color(.90,.955,1.)
const MINT:=Color("7cf0bb")
const UP:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
const BAY:=4

# The fixed interior has the same materials and local transforms on every
# leg. Pack it before chapter-specific doors, cargo and lights are attached.
# Each pilot still gets fresh nodes. The moving ramp belongs to the hull.
static var _fittings: PackedScene

func fit(ship:Node3D, loading = null):
	if _fittings:
		ship.add_child(_fittings.instantiate())
		_ramp(ship.find_child("RAMP",true,false))
		return
	var root:=Node3D.new()
	root.name="KestrelSystems"
	ship.add_child(root)
	_bridge(root)
	if loading: await loading.step()
	_passage(root)
	if loading: await loading.step()
	_hold(root)
	if loading: await loading.step()
	_ramp(ship.find_child("RAMP",true,false))
	_machinery(root)
	for mi in root.find_children("*","GeometryInstance3D",true,false): mi.layers=BAY

	var fittings:=PackedScene.new()
	var pieces:=root.find_children("*","",true,false)
	for piece in pieces: piece.owner=root
	if fittings.pack(root)==OK: _fittings=fittings
	for piece in pieces: piece.owner=null

func _ramp(ramp:Node3D):
	if not ramp:return
	# The cargo cut-out in the hull is open at both edges. Attach guards
	# to the hinged leaf so their contacts follow deployment and retraction.
	var rails:=Kit.collision_body(ramp)
	for s in [-1.,1.]:
		# The stair lands beside the first starboard post bay (art/hold.py).
		var entry := 1.365 if s > 0. else 0.
		Kit.box_part(rails,Vector3(s*2.81,.566,5.+entry*.5),Vector3(.15,1.17,9.86-entry))
	Hold.ramp(ramp)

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

# The inner frame follows the pressure glass, not the wider exterior brow.
# The 8.3 m central pane stays clear of the seated sightline.
func _canopy(f:F) -> void:
	f.at=Transform3D.IDENTITY
	for side:float in [-1.,1.]:
		var foot := [Vector3(side*4.12,4.59,-40.13),Vector3(side*5.37,4.61,-36.95),
			Vector3(side*6.79,4.62,-32.08),Vector3(side*7.49,4.63,-28.18)]
		var head := [Vector3(side*3.76,7.85,-39.48),Vector3(side*4.86,8.27,-36.52),
			Vector3(side*5.95,8.53,-31.85),Vector3(side*6.06,8.56,-28.18)]
		for i in foot.size():
			var lower:Vector3=foot[i]
			var upper:Vector3=head[i]
			var upright:=upper-lower
			var turn:=Basis(Quaternion(UP,upright.normalized()))
			f.paint(INK,.34,.55)
			f.bevel((lower+upper)*.5,Vector3(.164,upright.length()+.15,.24),turn,.035)
			f.paint(ALLOY,.29,.74)
			f.bevel((lower+upper)*.5-X*side*.088,Vector3(.031,upright.length()-.19,.094),turn,.009)
			f.paint(CARBON,.39,.39)
			f.bevel(lower,Vector3(.294,.32,.45),turn,.057)
			f.bevel(upper,Vector3(.329,.52,.49),turn,.056)
			if i==0:continue
			for span:Array in [foot,head]:
				var a:Vector3=span[i-1]
				var b:Vector3=span[i]
				var delta:=b-a
				var axis:=Basis(Quaternion(Z,delta.normalized()))
				f.paint(CARBON,.39,.5)
				f.bevel((a+b)*.5,Vector3(.22,.19,delta.length()+.08),axis,.031)
				f.paint(ALLOY,.28,.7)
				f.rod(a-X*.109*side,b-X*.109*side,.022)
		f.paint(CARBON,.34,.48)
		f.bevel(Vector3(side*2.11,4.28,-40.18),Vector3(4.23,.46,.26))
		f.paint(INK,.32,.45)
		f.bevel(Vector3(side*2.11,4.52,-40.12),Vector3(4.23,.128,.39))
		f.paint(ALLOY,.36,.51)
		for j in 3:
			f.bevel(Vector3(side*(1.5+.86*j),4.41,-40.01),Vector3(.69,.082,.083))
	f.paint(INK,.42,.34)
	f.bevel(Vector3(0,7.96,-39.47),Vector3(7.72,.46,.47),Basis.IDENTITY,.076)
	f.paint(CARBON,.41,.31)
	f.bevel(Vector3(0,8.53,-35.46),Vector3(8.22,.21,8.21),Basis(X,-.123),.049)

func _bridge(root):
	var f:=F.new()
	_canopy(f)
	# Instrument wells follow the curved pressure shell and leave the centre sightline clear.
	for s in [-1.,1.]:
		for i in 3:
			var b:=Basis(Z,-s*(.185+i*.115))
			f.at=Transform3D(b,Vector3(0,4.33,-28.17))
			f.paint(CARBON,.33,.51)
			f.bevel(Vector3(s*.51,3.4,0),Vector3(.111,.27,5.47))
			f.paint(COPPER if i==1 else ALLOY,.3,.64)
			f.rod(Vector3(s*.51,3.27,-2.72),Vector3(s*.51,3.27,2.73),.052)
			f.paint(DAY,.27,.18,1.2)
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
		# cable trench beside the walkway, under bar grating
		f.paint(Color("07090b"),.8,0.)
		f.box(Vector3(s*1.87,.002,-3.39),Vector3(.30,.004,5.5))
		f.paint(ALLOY,.5,.3)
		for e in [-.158,.158]: f.box(Vector3(s*1.87+e,.008,-3.39),Vector3(.010,.016,5.53))
		for j in 122: f.box(Vector3(s*1.87,.009,-.66-.045*j),Vector3(.306,.012,.006))
		for e in [-.08,0.,.08]: f.box(Vector3(s*1.87+e,.008,-3.39),Vector3(.006,.008,5.5))
	# Overhead master junction and recessed landing-status telltales.
	f.paint(INK,.32,.49)
	f.box(Vector3(0,3.22,-.34),Vector3(2.32,.54,.21))
	for j in 13:
		f.paint(AMBER if j%5==1 else ICE,.3,.11,.88,F.BLINK if j%5==1 else F.LAMP)
		f.box(Vector3((j-6)*.154,3.22,-.46),Vector3(.096,.103,.02))
	Hold.bridge(root)
	f.place(root,"BridgeInstruments",W.lit([],{"wear":.24,"grime":.17}),62.)

func _passage(root):
	Hold.passage(root)

func _hold(root):
	var f:=F.new()
	var frame:=Kit.collision_body(root)
	# Everything along the walls is modelled (art/hold.py) and stands in the outlines below.
	Hold.build(root)
	for s in [-1.,1.]:
		for i in 3:
			var x:float=s*(3.45+i*.207)
			f.paint(COPPER if i==1 else ALLOY,.3,.59)
			f.pipe([Vector3(x,2.55,31.72),Vector3(x,5.41,31.72),Vector3(s*2.27,6.81-i*.18,31.72),Vector3(s*1.55,6.81-i*.18,31.72)],.084)
			f.paint(COPPER if i==1 else CARBON,.31,.61)
			f.rod(Vector3(x,6.32+i*.184,16.3),Vector3(x,6.32+i*.184,31.74),.079)
		Kit.box_part(frame,Vector3(s*2.9,3.04,31.71),Vector3(1.16,5.88,.39))
		# The starboard stair has only 1.2 m of usable width, so the lining stops short of it.
		var panel_start:=23. if s>0. else 16.46
		var panel_center:=(panel_start+31.86)*.5
		var panel_size:=31.86-panel_start
		Kit.box_part(frame,Vector3(s*4.39,4.03,panel_center),Vector3(.18,3.91,panel_size))
		for j in 6:
			var z:=17.38+2.54*j
			if s>0. and j<3:continue
			for k in [-1.,1.]: Kit.box_part(frame,Vector3(s*4.233,4.13,z+k*.52),Vector3(.18,2.17,.142),Basis(X,k*.49))
		Kit.box_part(frame,Vector3(s*4.186,3.03,panel_center),Vector3(.175,.56,panel_size))
		for z in [23.63,26.38,29.13,31.54]: Kit.box_part(frame,Vector3(s*4.07,3.25,z),Vector3(.36,6.49,.36))
		Kit.box_part(frame,Vector3(1.24*s,1.57,16.174),Vector3(.752,3.1,.185))
		Kit.box_part(frame,Vector3(2.269*s,1.24,16.21),Vector3(1.17,2.45,.31))
	for z in [19.45,23.63,26.38,29.13,31.54]:
		f.paint(CARBON,.36,.5)
		f.truss(Vector3(-4.,6.73,z),Vector3(4.,6.73,z),.28,.5,.056,11)
		f.paint(DAY,.28,.23,1.75)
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
	f.place(root,"FreightLock",W.lit([[Vector3(0,3.,27.),9.,ICE,.65],[Vector3(0,2.4,20.),7.,AMBER,.54]],{"wear":.48,"grime":.32}),64.)

func _machinery(root):
	Hold.engine_room(root)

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
