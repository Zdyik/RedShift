extends RefCounted
## Interior refit, in the Kestrel's local frame. Fittings are grouped by bay and stay on
## the ship lighting layer so the hangar floods don't shine through the hull.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Print=preload("res://scripts/prop_print.gd")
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
	# All standard ships share the three sections' area lights. The courier
	# substitutes its own pressure ribs and maintenance lockers for the panels.
	Hold.passage(root)
	var courier := Node3D.new()
	courier.name = "CourierLining"
	root.add_child(courier)
	_passage(courier)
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
	# Cargo transfer, port status, bus power and flight link on separate heads.
	var page: int = [15,4,13,6][posmod(variant,4)]
	Print.display(f,page,Vector3(-.112,.029,.051),.83,.47)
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
	_flight_deck(f)
	f.place(root,"BridgeInstruments",W.lit([[Vector3(-4.7,5.44,-35.2),3.6,ICE,.62],
		[Vector3(4.7,5.4,-35.2),3.6,DAY,.69]],{"wear":.24,"grime":.17}),62.)

# The seat shoes are at x=±1.05, z=-33.82. Feed the existing cable
# trenches under the deck, with flush crossovers clear of pilot egress.
func _flight_deck(f:F):
	for s:float in [-1.,1.]:
		f.at=Transform3D(Basis.IDENTITY,Vector3(0,4.,-34.))
		f.paint(INK,.65,.19)
		f.bevel(Vector3(.843*s,.004,-.29),Vector3(1.68,.008,2.37),Basis.IDENTITY,.003)
		f.paint(CARBON,.47,.42)
		f.bevel(Vector3(.844*s,.011,-.284),Vector3(1.635,.011,2.314),Basis.IDENTITY,.004)
		# Captive bolts, heel tread and open-ended rails beneath each carriage.
		var seat:=Transform3D(Basis(UP,s*.139626),Vector3(s*1.05,0,.18))
		var deck:=f.at
		f.at=deck*seat
		for hand:float in [-1.,1.]:
			f.paint(INK,.72,.16)
			f.bevel(Vector3(hand*.31,.022,-.174),Vector3(.111,.014,1.33),Basis.IDENTITY,.004)
			f.paint(ALLOY,.35,.68)
			f.box(Vector3(hand*.31,.032,-.174),Vector3(.069,.013,1.31))
			for z:float in [-.744,-.324,.15,.414]:
				var bolt:=Vector3(hand*.31,.038,z)
				f.paint(INK,.53,.32)
				f.rod(bolt,bolt+UP*.008,.022,-1.,6)
		f.at=deck
		for j in 11:
			f.paint(INK,.83,.08)
			f.box(Vector3(.986*s,.019,.529+.029*j),Vector3(.806,.005,.013))
		f.paint(ALLOY,.41,.53)
		f.box(Vector3(s*.844,.019,.872),Vector3(1.629,.016,.044))
		f.paint(OXIDE,.64,.17)
		for i in 4:f.box(Vector3(s*(1.285+i*.086),.029,.872),Vector3(.041,.005,.043),Basis(UP,.47))
		# Each feedway has removable covers interrupted by a return-air
		# grille. Follow the existing entrance trench rather than the tiles.
		f.paint(INK,.68,.14)
		f.box(Vector3(s*1.87,.006,1.46),Vector3(.372,.012,2.78))
		f.box(Vector3(s*3.29,.006,.33),Vector3(2.65,.012,.492))
		for j in 5:
			f.paint(ALLOY.darkened(.38),.43,.51)
			f.bevel(Vector3(s*1.87,.016,.325+j*.541),Vector3(.334,.015,.52),Basis.IDENTITY,.004)
			f.paint(CARBON,.46,.23)
			f.box(Vector3(s*1.87,.026,.325+j*.541),Vector3(.27,.011,.419))
			f.paint(ALLOY,.39,.61)
			for k in 7:f.box(Vector3(s*1.87,.034,.161+j*.541+.053*k),Vector3(.234,.008,.012))
		for j in 4:
			var p:=Vector3(s*(2.329+j*.64),.019,.33)
			f.paint(CARBON,.39,.41)
			f.bevel(p,Vector3(.616,.019,.459),Basis.IDENTITY,.006)
			f.paint(ALLOY,.33,.69)
			for side:float in [-1.,1.]:
				for k:float in [-1.,1.]:
					var bolt:=p+Vector3(side*.254,.01,k*.17)
					f.rod(bolt,bolt+UP*.006,.019,-1.,6)
			f.paint(AMBER if s>0. else ICE,.42,.16,.44)
			f.box(p+Vector3(0,.012,-.129),Vector3(.393,.005,.014))
		# Raked wells sit on the existing sloping sill. The port wing has
		# navigation instruments, the starboard bank has power isolators.
		for i in 3:
			var z:float=-32.46-i*1.63
			var x:float=5.56-i*.392
			var basis:=Basis(UP,s*(-PI*.5+.237))
			f.at=Transform3D(basis,Vector3(s*x,4.,z))
			f.paint(INK,.49,.31)
			f.bevel(Vector3(0,.43,.15),Vector3(1.551,.706,.579),Basis.IDENTITY,.047)
			f.paint(ALLOY,.33,.62)
			f.bevel(Vector3(0,.698,.175),Vector3(1.573,.153,.589),Basis.IDENTITY,.048)
			f.paint(CARBON,.43,.23)
			f.bevel(Vector3(0,.756,.172),Vector3(1.497,.109,.541),Basis.IDENTITY,.038)
			f.paint(ENAMEL.darkened(.13),.49,.25)
			f.bevel(Vector3(0,.477,.455),Vector3(1.405,.237,.041),Basis.IDENTITY,.018)
			f.paint(INK,.59,.18)
			for j in 14:f.box(Vector3(-.29+j*.044,.471,.478),Vector3(.018,.142,.009))
			for hand:float in [-1.,1.]:
				var pad:=Vector3(hand*.618,.468,.487)
				f.paint(INK,.55,.21)
				f.soft_box(pad,Vector3(.078,.158,.027),.012)
				f.paint(ALLOY,.37,.69)
				f.rod(pad+Z*.011,pad+Z*.035,.023,-1.,8)
			if (s<0. and i!=0) or (s>0. and i==1):
				var well:=f.at
				_avionics(f,well*Transform3D(Basis(X,-.58),Vector3(0,.981,.147)),i+int(s))
				f.at=well
			else:
				f.paint(INK,.39,.59)
				f.bevel(Vector3(0,.851,.137),Vector3(1.354,.163,.401),Basis.IDENTITY,.035)
				for j in 6:
					var base:=Vector3(-.516+j*.204,.925,.16)
					f.paint(ALLOY,.29,.73)
					f.rod(base,base+UP*.046,.074,.061,12)
					f.paint(OXIDE if j==2 else CARBON,.44,.32)
					f.rod(base+UP*.046,base+UP*.122,.044,.051,12)
					f.paint(AMBER if j==2 else MINT,.4,.1,.54)
					f.box(base+UP*.124,Vector3(.013,.006,.066),Basis(UP,j*.36))
			f.paint(INK,.53,.19)
			for dy:float in [.137,.224]:
				f.rod(Vector3(-.842,dy,.461),Vector3(.842,dy,.461),.035,-1.,10)
				f.paint(COPPER,.31,.63)
			f.paint(ICE if s<0. else AMBER,.32,.12,.76)
			f.box(Vector3(0,.625,.472),Vector3(1.236,.018,.017))
	f.at=Transform3D.IDENTITY

func _pipe_finish(f, circuit: int, painted_return := false):
	match circuit:
		0: f.paint(ALLOY,.382,.896)
		1:
			if painted_return: f.paint(OXIDE,.496,.04)
			else: f.paint(COPPER,.351,.928)
		_: f.paint(CARBON,.667,.028)

# Offset sweep around the four corners of the pressed latch cup. Each pair
# gives the corner radius and height above the enamel, both in metres. The
# inner return, bright rolled lip and compressible gasket share a centreline.
func _press(f:F,profile:Array[Vector2]):
	const STEPS:=6
	const STRIDE:=4*(STEPS+1)+1
	var corners:=[Vector2(.044,.143),Vector2(-.044,.143),Vector2(-.044,-.143),Vector2(.044,-.143)]
	var across:=0.
	for layer in profile.size():
		var p:=profile[layer]
		var prev:=profile[maxi(layer-1,0)]
		var next:=profile[mini(layer+1,profile.size()-1)]
		var tangent:=((p-prev).normalized()+(next-p).normalized()).normalized()
		across+=p.distance_to(prev)
		var along:=0.
		var last:=Vector2.ZERO
		for i in STRIDE:
			var corner:=floori(float(i)/(STEPS+1))%4
			var angle:=PI*.5*(corner+float(i%(STEPS+1))/STEPS)
			var radial:=Vector2.from_angle(angle)
			var point:Vector2=corners[corner]+radial*p.x
			# Use a common neutral radius so brushing aligns across the rolled lip.
			var neutral:Vector2=corners[corner]+radial*.024
			if i:along+=last.distance_to(neutral)
			last=neutral
			var n:=Vector3(radial.x*tangent.y,radial.y*tangent.y,-tangent.x)
			var k:=f._pos.size()
			f._v(Vector3(point.x,point.y,p.y),n,Vector2(along,across),Vector2(999.,999.))
			if i and layer:
				var a:=k-STRIDE-1
				f._idx.append_array(PackedInt32Array([a,k-1,a+1,a+1,k-1,k]))

# The cast lever has draft, rolled shoulders, a deeper thumb stop and a
# shallow waist. The profile is a series of sections along the hinge axis'
# perpendicular, given as y, half width, front face and rear face in mm.
func _cast_trigger(f:F):
	const STEPS:=5
	const SIDES:=4*(STEPS+1)
	var sections:=[
		Vector4(-184,22,8,-7),Vector4(-182,27,12,-13),Vector4(-178,30,15,-15),
		Vector4(-173,31,16,-16),Vector4(-161,31,16,-16),Vector4(-125,31,16,-16),
		Vector4(-115,30.7,16,-15),Vector4(-106,30,15,-14),Vector4(-83,28.4,13,-13),
		Vector4(-67,28.8,13.2,-13),Vector4(-53,30,15,-14),Vector4(-44,31,16,-16),
		Vector4(-26,31,16,-16),Vector4(4,31,16,-16),Vector4(11,29,14,-14),
		Vector4(14,26,11,-11),Vector4(15,22,7,-7)]
	var corners:=[Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]
	var first:=f._pos.size()
	for j in sections.size():
		var sec:Vector4=sections[j]*.001
		var prev:Vector4=sections[maxi(0,j-1)]
		var next:Vector4=sections[mini(sections.size()-1,j+1)]
		var slope:Vector4=(next-prev)/(next.x-prev.x)
		var r:=minf(.008,(sec.z-sec.w)*.41)
		for i in SIDES:
			var k:=floori(float(i)/(STEPS+1))
			var side:Vector2=corners[k]
			var v:=Vector2.from_angle(PI*.5*(k+float(i%(STEPS+1))/STEPS))
			var p:=Vector3(side.x*(sec.y-r)+v.x*r,sec.x,(sec.z if side.y>0. else sec.w)+(v.y-side.y)*r)
			var dy:=side.x*v.x*slope.y+v.y*(slope.z if side.y>0. else slope.w)
			f._v(p,Vector3(v.x,-dy,v.y).normalized(),Vector2(p.x,p.y+.0845),Vector2(.031,.0995))
			if j:
				var a:=first+(j-1)*SIDES+i
				var b:=first+(j-1)*SIDES+(i+1)%SIDES
				f._idx.append_array(PackedInt32Array([a,b,a+SIDES,a+SIDES,b,b+SIDES]))
	for j in [0,sections.size()-1]:
		var head:=f._pos.size()
		var section:Vector4=sections[j]
		var cap:=UP if j else -UP
		f._v(UP*section.x*.001,cap,Vector2.ZERO,Vector2(.031,.016))
		var inv:=f.at.affine_inverse()
		for i in SIDES:
			var p:=inv*f._pos[first+j*SIDES+i]
			f._v(p,cap,Vector2(p.x,p.z),Vector2(.031,.016))
			var a:=head+1+i
			var b:=head+1+(i+1)%SIDES
			f._idx.append_array(PackedInt32Array([head,a,b] if j else [head,b,a]))

# One shared tool for normal and emergency releases, powder coat varies by
# installation. The cam pin is captured between two lugs and the ridges
# on the thumb pad follow the lever, even at the exposed lower edge.
func _release() -> ArrayMesh:
	var f:=F.new()
	f.paint(INK,.72,.02)
	_press(f,[Vector2(.048,-.001),Vector2(.046,.005),Vector2(.043,.007),Vector2(.034,.007)])
	f.paint(Color("5f727e"),.35,.77)
	_press(f,[Vector2(.038,.006),Vector2(.037,.012),Vector2(.032,.017),Vector2(.029,.018),
		Vector2(.014,.018),Vector2(.011,.017)])
	f.paint(Color("b8bfbb"),.244,.82)
	_press(f,[Vector2(.011,.017),Vector2(.008,.015),Vector2(.007,.012)])
	f.paint(CARBON,.51,.27)
	_press(f,[Vector2(.007,.012),Vector2(.006,.005),Vector2(.004,.002)])
	f.paint(Color("08121a"),.7,.03)
	f.panel(Z*.002,Vector2(.101,.30))
	for side in [-1.,1.]:
		for h in [-1.,1.]:
			var stud:=Vector3(side*.064,h*.153,.018)
			f.paint(INK,.53,.29)
			f.rod(stud,stud+Z*.001,.0082,-1.,18)
			f.paint(ALLOY,.29,.82)
			f.turned(stud,[Vector2(.0079,.001),Vector2(.0075,.0018),Vector2(.0063,.0019)],18,Basis(X,PI*.5))
			f.rod(stud+Z*.001,stud+Z*.003,.0061,.0054,18)
			f.paint(INK,.61,.23)
			var slot:=Basis(Z,1.24*side+.91*h+.46*h*side)
			f.panel(stud+Z*.0034,Vector2(.009,.0016),slot)
			f.paint(Color("ababb0"),.29,.79)
			f.panel(stud+Z*.0035+slot.y*.0009,Vector2(.008,.00036),slot)
		f.paint(CARBON,.48,.28)
		f.bevel(Vector3(side*.042,.102,.017),Vector3(.016,.054,.031))
		f.paint(COPPER,.33,.71)
		f.rod(Vector3(side*.032,.103,.029),Vector3(side*.038,.103,.029),.014,-1.,12)
	f.paint(ALLOY,.28,.8)
	f.rod(Vector3(-.05,.103,.029),Vector3(.05,.103,.029),.008,-1.,12)
	f.paint(CARBON,.41,.3)
	f.bevel(Vector3(0,-.115,.013),Vector3(.088,.054,.02))
	f.paint(ALLOY,.39,.69)
	f.bevel(Vector3(0,-.115,.025),Vector3(.062,.034,.014),Basis(X,-.18))
	f.paint(INK,.62,.1)
	for s in [-1.,1.]:
		f.panel(Vector3(s*.008,-.115,.033),Vector2(.019,.0036),Basis(X,-.18)*Basis(Z,s*.51))
	f.at=Transform3D(Basis(X,-.126),Vector3(0,.103,.029))
	f.paint(Color("d4d4d4"),.42,.26,0.,F.TINT)
	_cast_trigger(f)
	# Recessed service key with an interrupted paint witness. The quarter
	# turn socket has a real inner wall, so the dark face sits below the lip.
	var key_face:=Vector3(0,-.026,.016)
	f.paint(INK,.63,.14)
	f.rod(key_face-Z*.001,key_face+Z*.001,.0165,-1.,32)
	f.paint(ALLOY,.31,.79)
	f.turned(key_face,[Vector2(.015,.001),Vector2(.014,.0035),Vector2(.012,.004),
		Vector2(.008,.004)],32,Basis(X,PI*.5))
	f.paint(CARBON,.52,.44)
	f.turned(key_face,[Vector2(.008,.001),Vector2(.008,.004)],32,Basis(X,PI*.5),true)
	f.paint(ALLOY,.4,.74)
	f.rod(key_face+Z*.001,key_face+Z*.003,.0058,-1.,3)
	f.paint(ENAMEL,.58,.08)
	f.panel(key_face+Vector3(.0105,0,.0044),Vector2(.004,.0028))
	f.panel(key_face+Vector3(.019,0,.0006),Vector2(.004,.0028))
	# The projecting ribs are individually overmoulded on a rubber insert.
	f.paint(Color("19232b"),.69,.03)
	f.soft_box(Vector3(0,-.144,.016),Vector3(.046,.052,.0024),.001)
	f.paint(Color("394046"),.57,.03)
	for gap in 5:
		f.soft_box(Vector3(0,-.162+gap*.009,.0178),Vector3(.040,.0045,.003),.0012)
	# Two stamped chevrons on the crown. Paint wears away before the relief.
	f.paint(Color("d8ccb8"),.47,.12)
	for row in 2:
		for s in [-1.,1.]:
			f.panel(Vector3(s*.0054,-.06-row*.007,.0146-row*.0008),Vector2(.0124,.0021),Basis(X,.115)*Basis(Z,s*.45))
	# An unpainted strike at the heel where gloves repeatedly catch the lip.
	f.paint(Color("b5bab6"),.27,.84)
	f.rod(Vector3(-.021,-.18,.012),Vector3(.019,-.18,.012),.0026,.0015,7)
	return f.mesh()

# Each protective jamb has three removable rubbing plates. The inner
# side carries a captive guide for the diffuser, the outer edge a seal.
# The release tool is shared. The plate, clips and test pin belong to
# the wall, so their finishes stay fixed when a release is replaced.
func _service_bezel(f:F,root:Node,side:float,at:Vector3,emergency:bool):
	var axis:=X*side
	var base:=at+Z*.001
	# A folded sheet return surrounding the handle. The centre is open
	# for the existing gasket, with clearance for its protruding lip.
	var seat:=PackedVector2Array([Vector2(-.079,-.208),Vector2(.079,-.208),Vector2(.106,-.18),
		Vector2(.106,.18),Vector2(.079,.208),Vector2(-.079,.208),Vector2(-.106,.18),Vector2(-.106,-.18)])
	for i in seat.size():
		var a:=seat[i]
		var b:=seat[(i+1)%seat.size()]
		var along:=(b-a).normalized()
		var normal:=Vector3(along.y,-along.x,0.)
		var orient:=Basis(Z,along.angle())
		var mid:=base+Vector3((a.x+b.x)*.5,(a.y+b.y)*.5,0.)
		f.paint(Color("3d4442"),.46,.32)
		f.bevel(mid,Vector3(a.distance_to(b)+.006,.019,.0038),orient,.0012)
		f.paint(Color("989c90"),.39,.63)
		f.bevel(mid+Z*.0022+normal*.002,Vector3(a.distance_to(b)+.002,.011,.004),orient,.0015)
	for sy:float in [-1.,1.]:
		var p:=base+axis*.196+UP*sy*.133
		f.paint(CARBON,.48,.24)
		f.soft_box(p+Z*.005,Vector3(.054,.115,.012),.005)
		f.paint(ALLOY,.32,.76)
		for j in 3:
			var q:=p+UP*.034*(j-1)+Z*.012
			f.rod(q-UP*.016,q+UP*.016,.011,-1.,12)
		f.paint(INK,.51,.2)
		f.rod(p-UP*.053+Z*.012,p+UP*.053+Z*.012,.005,-1.,10)
		for sx:float in [-1.,1.]:
			var pin:=base+X*(.137*sx)+UP*(.188*sy)
			f.paint(CARBON,.51,.29)
			f.rod(pin,pin+Z*.0019,.011,.0097,14)
			f.paint(ALLOY,.31,.82)
			f.rod(pin+Z*.0019,pin+Z*.004,.008,.0069,12)
			f.paint(INK,.45,.19)
			f.panel(pin+Z*.0042,Vector2(.0106,.002),Basis(Z,1.91*sx+.35*sy))
	if not emergency:return
	# Recessed inspection card towards the aisle, clear of the hinges.
	var plate:=base-axis*.199+UP*.029
	f.paint(CARBON,.58,.21)
	f.soft_box(plate,Vector3(.143,.206,.009),.004)
	f.paint(Color("b8af8e"),.69,.08)
	f.panel(plate+Z*.0051,Vector2(.131,.19))
	f.paint(OXIDE,.48,.1)
	f.panel(plate+UP*.072+Z*.0055,Vector2(.131,.046))
	var yaw:=Vector3(0,-90.*side,0)
	var title:=Kit.label(root,"RELEASE",f.at*(plate+UP*.072+Z*.006),64,ENAMEL,.98,yaw,Ui.head)
	var info:=Kit.label(root,"01   UNLOCK\n02   PULL\n03   HOLD",f.at*(plate+Z*.006),56,INK,.84,yaw,Ui.head)
	title.pixel_size=.022/64.
	info.pixel_size=.015/56.
	for label in [title,info]:
		label.visibility_range_end=5.
		label.visibility_range_end_margin=1.
		label.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	f.paint(INK,.57,.22)
	for j in 24:
		f.panel(plate+Vector3((j-11.5)*.0044,-.071,.0056),Vector2(.001+posmod(j*17,7)*.00039,.017))
	var test:=base-axis*.199-UP*.157
	f.paint(CARBON,.63,.12)
	f.soft_box(test,Vector3(.092,.036,.013),.006)
	for i in 3:
		var lamp:=test+X*(i-1)*.026
		f.paint(ALLOY,.26,.72)
		f.rod(lamp+Z*.006,lamp+Z*.009,.009,.008,12)
		f.paint(MINT if i==0 else Color("233635"),.22,.1,.62 if i==0 else 0.)
		f.rod(lamp+Z*.009,lamp+Z*.011,.006,.005,12)

func _jamb(f:F,side:float,edge:float,z:float):
	var base:=Vector3(1.083*side,5.18,z+.833*edge)
	var bias:=side*edge
	f.at=Transform3D(Basis(UP,-side*PI*.5),base)
	f.paint(INK,.57,.2)
	f.bevel(Vector3(-.021*bias,0,-.091),Vector3(.24,2.36,.167))
	f.paint(Color("434d51"),.61,.11)
	f.rod(Vector3(.085*bias,-1.14,.003),Vector3(.085*bias,1.14,.003),.017,-1.,10)
	for j in 3:
		var p:=UP*((j-1)*.78)
		var run:=cos(z*6.37+side*2.72+edge*1.73+j*3.416)
		f.paint(Color("212e39"),.43,.27)
		f.bevel(p-Vector3(0,0,.008),Vector3(.182,.72,.036))
		# Rubbing plates are replaced individually. A few tenths of a
		# degree of clocking fit within the gap and the screw clearances.
		f.paint(ALLOY.lerp(Color("b59c79"),.075+.075*run).darkened(.086*j),.39 if j else .52,.65)
		f.soft_box(p,Vector3(.166,.676,.051),.009,Basis(Z,.0023*run))
		f.paint(CARBON,.44,.31)
		f.bevel(p-X*bias*.068+Z*.026,Vector3(.018,.653,.012))
		f.paint(Color("6d7d81"),.42,.74)
		f.bevel(p+X*bias*.059+Z*.026,Vector3(.014,.63,.009))
		for y in [-.274,.274]:
			var seat:Vector3=p+Vector3(.004*bias,y,.025)
			f.paint(INK,.52,.27)
			f.rod(seat,seat+Z*.003,.021,-1.,10)
			f.paint(Color("776856"),.43,.65)
			f.turned(seat,[Vector2(.020,.0028),Vector2(.0185,.0045),Vector2(.0146,.0045)],16,Basis(X,PI*.5))
			f.paint(ALLOY,.34,.63)
			f.rod(seat+Z*.002,seat+Z*.008,.015,.012,12)
			f.paint(INK,.65,.19)
			var driver:=Basis(Z,bias*.42+y+j+run)
			f.panel(seat+Z*.0086,Vector2(.016,.004),driver)
			f.panel(seat+Z*.0087,Vector2(.0036,.016),driver)
		if j==0:
			# Recessed toe guard. It catches impacts from cargo rollers
			# without obstructing the door, bolts or status strip.
			f.paint(Color("172426"),.71,.024)
			f.soft_box(p+Z*.028,Vector3(.096,.397,.009),.003)
			for row in 7:
				var bumper:=p+Vector3(0,(row-3)*.049,.034)
				var tilt:=.008*run*float((row+1)%3)
				f.paint(Color("3e4746").darkened(.031*(row%3)),.61,.12)
				f.soft_box(bumper,Vector3(.084,.024,.011),.004,Basis(Z,tilt))
		if j==1 and edge<0.:
			Print.face(f,59 if side>0. else 58,p+Z*.0262,.094,.112)
		elif j==1:
			f.paint(OXIDE,.52,.18)
			f.panel(p+Z*.026,Vector2(.099,.061))
			f.paint(ENAMEL,.54,.05)
			for m in 3:
				f.panel(p+Vector3((m-1)*.027,0,.0266),Vector2(.011,.041),Basis(Z,-bias*.44))
	f.paint(ICE,.32,.14,1.15)
	f.box(Vector3(-.085*bias,.04,.031),Vector3(.021,1.93,.024))
	f.paint(CARBON,.41,.26)
	for y in [-.919,-.392,.392,1.]:
		f.bevel(Vector3(-.082*bias,y,.023),Vector3(.041,.032,.049))
	f.at=Transform3D.IDENTITY

# Back-to-back relief channels make the upright read as an extrusion.
# Keep them behind the copper bands and clear of the passage.
func _rib_faces(f:F,side:float,turn:Basis):
	for end in [-1.,1.]:
		f.at=Transform3D(Basis(UP,PI if end<0. else 0.),X*1.109*side)
		for h in [.67,1.695]:
			var centre:=Vector3(0,h,.102)
			f.paint(INK,.64,.14)
			f.bevel(centre,Vector3(.105,.703,.013))
			f.paint(Color("3d525c"),.4,.42)
			f.bevel(centre+Z*.006,Vector3(.083,.673,.014))
			f.paint(CARBON,.51,.2)
			f.panel(centre+Z*.0136,Vector2(.041,.53))
			for y in [-.299,.299]:
				var seat:Vector3=centre+UP*y+Z*.013
				f.paint(ALLOY,.34,.69)
				f.rod(seat,seat+Z*.007,.015,.012,8)
				f.paint(INK,.52,.16)
				f.panel(seat+Z*.0075,Vector2(.015,.004),Basis(Z,y*3.1))
		f.at=Transform3D(turn*Basis(UP,PI if end<0. else 0.),Vector3(.789*side,2.61,.143*end))
		f.paint(CARBON,.45,.38)
		for h in [-.307,.307]:
			f.bevel(UP*h,Vector3(.194,.103,.014))
			f.paint(ALLOY,.29,.76)
			f.rod(UP*h+Z*.006,UP*h+Z*.014,.025,.018,8)
			f.paint(CARBON,.45,.38)
			f.panel(UP*h+Z*.0148,Vector2(.018,.004),Basis(Z,.7*end))
	f.at=Transform3D.IDENTITY

# Port and starboard service drawings by the nearest metre of hull station.
# Only the blank side of an access door takes a card. The release bezel,
# emergency badges, ventilation ribs and live avionics keep their clearance.
const SERVICE_CARDS:=[{-24:8,-17:5,-12:0,-3:2,2:1},{-21:7,-14:3,-7:4,5:6}]

func _service_card(liner:F,f:F,p:Vector3,index:int):
	var centre:=p+Z*.065
	f.paint(INK,.48,.24)
	f.bevel(centre+Z*.002,Vector3(.344,.344,.006),Basis.IDENTITY,.002)
	f.paint(ALLOY,.41,.66)
	f.bevel(centre+Z*.007,Vector3(.333,.333,.008),Basis.IDENTITY,.003)
	for side in [-1.,1.]:
		for high in [-1.,1.]:
			# Register the raised heads with the four holes on the drawing.
			var pin:=centre+Vector3(.141*side,.142*high,.011)
			f.paint(COPPER.darkened(.37),.47,.63)
			f.rod(pin,pin+Z*.003,.009,.0071,12)
			f.paint(CARBON,.57,.24)
			f.box(pin+Z*.003,Vector3(.009,.0019,.0008),Basis(Z,.61*high))
	liner.paint(ENAMEL)
	liner.pivot=Vector2(982.,index)
	liner.panel(centre+Z*.0118,Vector2(.312,.312),Basis.IDENTITY,0)
	liner.pivot=Vector2.INF

const Sections=preload("res://scripts/relay_sections.gd")
const SEAL:=[Vector2.ZERO,Vector2(.004,.007),Vector2(.013,.007),Vector2(.017,0.)]
const PRESS:=[Vector2.ZERO,Vector2(.006,.008),Vector2(.013,.011),Vector2(.025,.011),Vector2(.033,.007),Vector2(.037,0.)]

# Equipment is indexed fore to aft. These are installation records, not
# random tints. A new liner gets a matching grip, bezel and replacement tag.
const REPLACED:=[[-14,14],[-24,-3,12]]
const HIGH_TRAFFIC:=[[-17,-7,7],[-21,-10,0,14]]
const DIGITS:=[63,6,91,79,102,109,125,7,127,111]

func _plate_id(f:F,serial:int,renewed:bool):
	# Etched code and barcode on the same batch as the pressure door.
	var plate:=Vector3(-.257,1.447,.072)
	f.paint(Color("53707c") if renewed else ALLOY,.34,.51)
	f.bevel(plate,Vector3(.27,.102,.012),Basis.IDENTITY,.004)
	f.paint(ENAMEL if renewed else INK,.52,.19)
	for n in 2:
		var digit:int=DIGITS[(serial/10 if n==0 else serial%10)]
		var origin:=plate+Vector3(-.101+n*.044,0,.0065)
		for k in 7:
			if (digit & (1<<k))==0:continue
			if k==0 or k==3 or k==6:
				f.panel(origin+UP*(.029 if k==0 else (-.029 if k==3 else 0.)),Vector2(.028,.006))
			else:
				f.panel(origin+Vector3(.015 if k<=2 else -.015,.014 if k==1 or k==5 else -.014,0),Vector2(.006,.026))
	for n in 10:
		f.panel(plate+Vector3(-.014+.014*n,0,.0065),Vector2(.003+.002*((n*serial+n/3)%4),.061))

func _rail_grip(f:F,side:float,renewed:bool):
	# Put the glove rest towards the latch. Keep the rest of the copper
	# exposed, including the ferrules at both ends.
	var centre:=Vector3(side*.276,1.,.093)
	var rubber:=Color("344c55") if renewed else Color("2a2824")
	f.paint(rubber,.62,.05)
	f.rod(centre-X*.318,centre+X*.318,.032,-1.,14)
	for end:float in [-1.,1.]:
		var ax:=X*end
		f.paint(ALLOY if renewed else Color("ae9166"),.31,.81)
		f.rod(centre+ax*.306,centre+ax*.322,.036,.032,14)
		f.paint(rubber.lightened(.08),.51,.08)
		for i in 4:
			var ring:=centre+ax*(.299-.016*i)
			f.rod(ring,ring-ax*.008,.0345,-1.,14)

func _passage(root):
	var f:=F.new()
	var releases:=[]
	var coats:=[]
	# Isolate the coated sheet from the instrument shader. Keep the stamped
	# panel, band and badge together in one batch with face-local metre UVs.
	var liner:=F.new()
	# Door openings are at -18.92, -5 and 9.5. Spans end before the original sliding leaves.
	for s in [-1.,1.]:
		var bank:=0 if s<0. else 1
		var serial:=bank+1
		for i in 3:
			_pipe_finish(f,i)
			var a:=Vector3(s*(.66+i*.152),7.02-i*.065,-24.84)
			f.rod(a,a+Z*40.7,.057,.057,10)
		for segment in [[-24.68,-19.98],[-17.86,-6.06],[-3.94,8.44],[10.56,15.75]]:
			var span:float=segment[1]-segment[0]
			var count:=roundi(span/2.32)
			var width:=span/count
			for j in count:
				var z:float=segment[0]+(j+.5)*width
				var station:=roundi(z)
				var emergency:=absf(z-9.5)<2.6
				var renewed:bool=station in REPLACED[bank]
				var frequent:bool=station in HIGH_TRAFFIC[bank]
				var b:=Basis(UP,-s*PI*.5)
				f.at=Transform3D(b,Vector3(s*1.21,4.,z))
				f.paint(CARBON,.548,.097)
				f.bevel(Vector3(0,1.36,0),Vector3(width-.034,2.68,.043))
				# Different replacement batches and the two service doors break
				# up the long, mirrored run of pressure liners.
				var batch:float=.052*posmod(roundi(z*1.37)+int(s),5)
				liner.at=f.at
				var stock:=Color("91a5ab") if renewed else ENAMEL.lerp(Color("baaa8c") if frequent else ALLOY,batch)
				liner.paint(stock)
				liner.bevel(Vector3(0,1.81,.037),Vector3(width-.156,1.48,.056))
				f.paint(ALLOY,.436,.793)
				f.box(Vector3(0,.544,.044),Vector3(width-.168,.83,.057))
				f.paint(INK,.591,.046)
				f.soft_box(Vector3(0,2.29,.071),Vector3(width*.59,.32,.025),.009)
				f.soft_box(Vector3(0,.56,.074),Vector3(width*.72,.53,.028),.011)
				f.paint(ALLOY.darkened(.31),.43,.52)
				Sections.surround(f,Vector3(0,.56,.071),width*.72+.051,.585,.082,PRESS)
				Sections.surround(f,Vector3(0,2.29,.076),width*.59+.045,.36,.069,PRESS)
				f.paint(CARBON,.463,.089)
				for k in 7:
					f.box(Vector3(0,.36+k*.066,.1),Vector3(width*.65,.032,.041),Basis(X,.42))
				f.paint(ALLOY,.394,.857)
				for k in 14:
					f.box(Vector3((k-6.5)*width*.039,2.29,.098),Vector3(.027,.237,.029),Basis(UP,.45))
				# Pressed recessed access panel with latch pairs, seal and ID marks.
				# Run the upper return above the vent and clear the lift studs.
				var surround:=Vector3(0,1.934,.064)
				f.paint(CARBON,.63,.09)
				Sections.surround(f,surround,width*.804+.115,1.191,.127,SEAL)
				f.paint(stock.lerp(ALLOY,.31+batch),.44,.27)
				Sections.surround(f,surround,width*.804+.094,1.17,.116,PRESS)
				for side in [-1.,1.]:
					var cx:float=side*width*.402
					f.paint(CARBON,.46,.52)
					f.box(Vector3(cx,1.894,.067),Vector3(.012,.936,.009))
					for y in [1.468,2.332]:
						var stud:=Vector3(cx,y,.065)
						f.paint(CARBON,.49,.3)
						f.rod(stud,stud+Z*.009,.033,.031,12)
						f.paint(ALLOY,.32,.71)
						f.rod(stud+Z*.008,stud+Z*.02,.026,.022,10)
						f.paint(INK,.54,.3)
						f.rod(stud+Z*.02,stud+Z*.021,.011,-1.,6)
				_plate_id(f,serial,renewed)
				serial+=2
				var strip:=Color("4b656b") if renewed else (Color("855239") if frequent else OXIDE)
				if emergency:strip=Color("247470") if s<0. else OXIDE
				liner.paint(strip)
				liner.bevel(Vector3(0,1.22,.069),Vector3(width-.172,.132,.018))
				if renewed or frequent:_rail_grip(f,s,renewed)
				f.paint(COPPER,.352,.925)
				f.rod(Vector3(-width*.44,1.,.093),Vector3(width*.44,1.,.093),.026)
				for k in [-1.,1.]:
					var saddle:=Vector3(k*width*.386,1.,.093)
					f.paint(CARBON,.53,.21)
					f.bevel(saddle-Z*.02,Vector3(.064,.115,.109))
					f.paint(ALLOY,.33,.79)
					f.rod(saddle-X*.039,saddle+X*.039,.033,-1.,12)
					# Protective ferrules and insulating washers separate
					# the copper rail from its painted saddle.
					for end in [-1.,1.]:
						var collar:=Basis(Z,-end*PI*.5)
						f.paint(Color("ac7647"),.33,.78)
						f.turned(saddle,[Vector2(.034,.039),Vector2(.035,.041),
							Vector2(.035,.049),Vector2(.032,.052),Vector2(.027,.052)],16,collar)
						f.paint(INK,.73,.06)
						f.rod(saddle+X*end*.052,saddle+X*end*.058,.029,.028,14)
					var cap:=Vector3(k*width*.44,1.,.093)
					f.paint(CARBON,.54,.09)
					f.rod(cap-X*k*.017,cap+X*k*.005,.028,.024,10)
					f.paint(INK,.63,.15)
					f.rod(Vector3(k*width*.432,1.49,.061),Vector3(k*width*.432,1.49,.084),.021,.021,6)
				# The emergency release is sunk into a rubber gasket, below the
				# height of the existing grab rails and ribs in the aisle.
				var latch_x:float=s*width*.327
				_service_bezel(f,root,s,Vector3(latch_x,1.793,.065),emergency)
				releases.append(f.at*Transform3D(Basis.IDENTITY,Vector3(latch_x,1.793,.065)))
				var coat:=Color("bd541e") if emergency else (Color("5e838e") if renewed else ALLOY.lerp(ENAMEL,batch))
				coat.a=.08 if renewed else (1. if frequent else .48)
				coats.append(coat)
				if emergency:
					var badge_x:float=-s*width*.288
					liner.paint(Color("247470") if s<0. else OXIDE)
					liner.bevel(Vector3(badge_x,1.796,.074),Vector3(.38,.568,.026))
					f.paint(ENAMEL,.38,.19)
					if s<0.:
						f.box(Vector3(badge_x,1.822,.09),Vector3(.257,.082,.008))
						f.box(Vector3(badge_x,1.822,.091),Vector3(.082,.257,.008))
					else:
						for m in 3:
							f.box(Vector3(badge_x+.085*(m-1),1.822,.09),Vector3(.042,.199,.008),Basis(Z,-.36))
					f.box(Vector3(badge_x,1.579,.09),Vector3(.285,.018,.008))
				if (j+int(s))%3==0 and not emergency:
					_avionics(f,Transform3D(b,Vector3(s*1.112,5.77,z)),j)
				else:
					var card:int=SERVICE_CARDS[bank].get(station,-1)
					if card>=0 and not emergency:
						_service_card(liner,f,Vector3(-s*width*.248,1.827,0),card)
					f.paint(CARBON,.37,.31)
					f.bevel(Vector3(0,1.74,.073),Vector3(.45,.119,.025))
					for k in 4:
						var active:bool=k==0 or ((station+bank+k)%3==0 and not renewed)
						f.paint((MINT if renewed else ICE) if active else Color("576765"),.33,.1,1. if active else 0.)
						f.box(Vector3(-.154+k*.073,1.74,.093),Vector3(.038,.033,.011))
		f.at=Transform3D.IDENTITY
		for z in [-18.92,-5.,9.5]:
			for k in [-1.,1.]:_jamb(f,s,k,z)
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
	F.many(root,"ServiceReleases",_release(),W.lit([],{"wear":.16,"grime":.22,"service_kit":1}),releases,coats,53.)
	f.place(root,"Deck02ServiceWalls",W.lit([],{"wear":.19,"grime":.285,"service_kit":2}),57.)
	liner.place(root,"Deck02Liners",Mats.sm("interior",{"kind":7,"rough":.54,"dust":.17,
			"service_manual":preload("res://assets/patina/relay_1.png"),
			"mill_stock":preload("res://assets/finishes/relay_0.png")}),57.)
	f=F.new()
	for s in [-1.,1.]:
		var turn:=Basis(Z,s*.7854)
		f.paint(CARBON,.51,.081)
		f.bevel(Vector3(s*.831,2.65,0),Vector3(.236,.951,.24),turn)
		f.soft_box(Vector3(1.109*s,1.19,0),Vector3(.162,2.31,.203),.013)
		f.paint(ALLOY,.397,.826)
		f.soft_box(Vector3(.789*s,2.61,0),Vector3(.207,.772,.286),.017,turn)
		f.paint(ICE,.31,.22,1.43)
		f.soft_box(Vector3(.706*s,2.523,0),Vector3(.038,.598,.136),.015,turn)
		# Rolled foot and crown transition into the narrower extruded post.
		f.paint(ALLOY.darkened(.31),.43,.72)
		f.soft_box(Vector3(1.106*s,.129,0),Vector3(.217,.23,.269),.039)
		f.soft_box(Vector3(1.088*s,2.248,0),Vector3(.219,.243,.272),.042)
		for y:float in [.23,1.12,2.23]:
			f.paint(INK,.55,.26)
			f.soft_box(Vector3(1.087*s,y,0),Vector3(.209,.127,.287),.026)
			f.paint(COPPER,.407,.912)
			f.soft_box(Vector3(1.083*s,y,0),Vector3(.224,.082,.303),.031)
			f.paint(ALLOY,.38,.68)
			for side:float in [-1.,1.]:
				var seat:=Vector3(1.063*s,y,.151*side)
				f.rod(seat,seat+Z*side*.008,.023,.019,6)
				f.paint(CARBON,.46,.28)
				f.rod(seat+Z*side*.008,seat+Z*side*.009,.009,.009,6)
				f.paint(ALLOY,.38,.68)
		_rib_faces(f,s,turn)
	f.paint(INK,.36,.41)
	f.soft_box(Vector3(0,3.026,0),Vector3(1.19,.209,.235),.043)
	f.paint(ENAMEL,.527,.029)
	for i in 12:
		var extension:=.023*cos((i-5.5)*.45)
		f.bevel(Vector3(-.44+i*.08,2.935-extension*.5,0),Vector3(.043,.068+extension,.25),Basis.IDENTITY,.012)
	var spots:=[]
	for z in [-24.39,-21.93,-16.1,-12.23,-8.29,-2.21,1.63,5.62,11.78,15.65]:
		spots.append(Transform3D(Basis.IDENTITY,Vector3(0,4,z)))
	F.many(root,"PressureRibs",f.mesh(),W.lit([],{"wear":.21,"service_kit":3}),spots,[],62.)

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
