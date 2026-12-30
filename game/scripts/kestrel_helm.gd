extends RefCounted
## Fixed cockpit hardware in metres relative to the pilot's eye. Only the
## Kestrel interior carries this furniture. Moving controls are not baked in.
const Forge = preload("res://scripts/relay_forge.gd")
const GUN := Color("26343c")
const EDGE := Color("a9a9a1")
const INK := Color("0c151b")
const BRASS := Color("be8647")
const OXIDE := Color("cd5f2a")
const CERAMIC := Color("bdc2b8")
const BLUE := Color("8de5fa")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const DECK := -1.15

# The seat roll has one continuous hide over several changes in radius.
# Share profile normals across rings instead of faceting the shoulders.
static func bolster(profile: PackedVector2Array) -> ArrayMesh:
	const STEPS := 28
	var source := Geo.lathe(profile,STEPS)
	var data := source.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var slopes := PackedVector2Array()
	for i in profile.size():
		var ds := (profile[mini(i+1,profile.size()-1)]-profile[maxi(i-1,0)]).normalized()
		slopes.append(Vector2(ds.y,-ds.x))
	for i in points.size():
		@warning_ignore("integer_division")
		var n := i/(STEPS*6)
		var p := points[i]
		if absf(p.y-profile[n+1].y)<.00001: n+=1
		var radial := Vector3(p.x,0,p.z).normalized()
		normals[i] = (radial*slopes[n].x+Y*slopes[n].y).normalized()
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TANGENT] = null
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return result

static func install(pit: Node3D) -> void:
	var root := Node3D.new()
	root.name = "FlightHardware"
	pit.add_child(root)
	var chassis := Forge.new()
	var trim := Forge.new()
	for side: float in [-1.,1.]:
		_mount(chassis,side)
		_seat(trim,side)
		_controls(trim,side)
		_panel(trim,side)
	_canopy(chassis)
	_foredeck(chassis)
	var finish := Mats.sm("relay_prop",{"wear":.125,"grime":.09})
	chassis.place(root,"BridgeMount",finish,27.).layers = 4
	trim.place(root,"Instruments",finish,9.).layers = 4

# Flush cable raceways connect the seat rails to the plinth. No step in
# the aisle, which also has to accommodate the return-to-bridge shot.
static func _mount(f: Forge, side: float) -> void:
	f.at = Transform3D(Basis.IDENTITY, Vector3(0,DECK,0))
	f.paint(INK,.64,.19)
	f.bevel(Vector3(.873*side,.004,-.28),Vector3(1.168,.008,2.16))
	f.paint(GUN,.44,.58)
	for x: float in [.311,1.437]:
		f.bevel(Vector3(side*x,.010,-.28), Vector3(.027,.012,2.142))
	f.bevel(Vector3(.875*side,.01,.78),Vector3(1.138,.009,.025))
	f.paint(BRASS,.34,.62)
	f.box(Vector3(side*1.415,.011,-.28),Vector3(.006,.005,2.091))
	f.box(Vector3(.86*side,.011,.755),Vector3(1.10,.005,.006))
	# The carriage cutouts stop behind the toe of each moving slide.
	for x: float in [.396,.589,1.309]:
		f.paint(GUN,.41,.47)
		f.bevel(Vector3(x*side,.011,.627),Vector3(.17,.013,.193))
		f.paint(INK,.57,.32)
		for j in 7:
			f.box(Vector3(x*side,.019,.565+.020*j),Vector3(.132,.004,.011))
		f.paint(EDGE,.31,.71)
		for z: float in [.549,.707]:
			for dx: float in [-.073,.073]:
				f.rod(Vector3(x*side+dx,.015,z), Vector3(x*side+dx,.02,z),.006,-1.,6)
	# Padded toe board, suspended on two pivot arms below the switch bank.
	f.at = Transform3D(Basis(X,-.51),Vector3(side*.195,-1.014,-.637))
	f.paint(GUN,.4,.58)
	f.bevel(Vector3.ZERO,Vector3(.264,.176,.054))
	f.paint(INK,.74,.09)
	f.bevel(Vector3(0,0,.031),Vector3(.234,.142,.016))
	f.paint(EDGE,.44,.59)
	for j in 5:
		f.bevel(Vector3(0,.045-j*.022,.041),Vector3(.202,.006,.005))
	f.paint(BRASS,.36,.67)
	f.rod(Vector3(-.14,-.082,0),Vector3(.14,-.082,0),.017,-1.,12)
	# Reinforced outside cheek of each console. Service cable runs to
	# the hinge from behind the screen, below the sightline to the port.
	f.at = Transform3D.IDENTITY
	f.paint(GUN,.38,.54)
	f.bevel(Vector3(side*1.154,-.79,-1.02),Vector3(.055,.563,.455))
	for i in 3:
		f.paint(INK,.49,.38)
		var a := Vector3(1.175*side,-.927+.055*i,-1.116)
		f.pipe([a,a+Vector3(.084*side,0,0),a+Vector3(.13*side,-.05,.128),Vector3(1.291*side,-1.11,-.78+.066*i)],.021,10)
		f.paint(BRASS,.31,.73)
		f.rod(a,a+X*side*.052,.029,-1.,10)
	f.paint(CERAMIC,.44,.14)
	f.bevel(Vector3(side*.776,-.799,.025),Vector3(.026,.206,.693))
	f.paint(GUN,.34,.58)
	f.bevel(Vector3(side*.789,-.793,.025),Vector3(.011,.165,.593))
	f.paint(OXIDE,.42,.17)
	f.box(Vector3(.795*side,-.726,.025),Vector3(.003,.013,.534))
	for j in 8:
		f.paint(INK,.56,.33)
		f.box(Vector3(.796*side,-.812,-.165+j*.039),Vector3(.006,.077,.017),Basis(X,-.29))

static func _seat(f: Forge, side: float) -> void:
	var seat := Transform3D(Basis(Y,side*deg_to_rad(8.)),Vector3(side*1.05,-.55,.18))
	# Dished head restraint, chrome pins and a perimeter binding.
	f.at = seat*Transform3D(Basis(X,deg_to_rad(-6.)), Vector3(0,.62,.02))
	f.paint(INK,.51,.24)
	f.bevel(Vector3(0,0,.052),Vector3(.28,.156,.044),Basis.IDENTITY,.014)
	f.paint(GUN,.36,.46)
	f.bevel(Vector3(0,0,.076),Vector3(.216,.087,.01))
	for i in 3:
		f.paint(INK,.62,.12)
		f.bevel(Vector3(0,-.018+.018*i,.082),Vector3(.178,.008,.005))
	f.at = seat*Transform3D(Basis(X,deg_to_rad(-8.)),Vector3(0,.1,0))
	for hand: float in [-1.,1.]:
		# Belt passes through a steel roller that tucks into the shoulder.
		var belt := Basis(Z,-.116*hand)
		var mid := Vector3(.119*hand,.017,-.073)
		var upper := mid+belt*Y*.301-Z*.005
		f.paint(INK,.4,.38)
		f.bevel(upper,Vector3(.093,.057,.014),belt)
		f.paint(EDGE,.29,.67)
		f.rod(upper-belt*X*.043-Z*.01,upper+belt*X*.043-Z*.01,.008,-1.,14)
		f.paint(GUN,.43,.21)
		f.rod(upper-belt*X*.027-Z*.01,upper+belt*X*.027-Z*.01,.010,-1.,14)
		# Manual release pin and the red webbing tab under the buckle.
		f.paint(EDGE,.32,.7)
		f.bevel(mid+belt*Vector3(0,-.216,-.007),Vector3(.069,.067,.012),belt)
		f.paint(INK,.57,.23)
		f.bevel(mid+belt*Vector3(0,-.216,-.015),Vector3(.061,.048,.008),belt)
		f.paint(OXIDE,.56,.08)
		f.bevel(mid+belt*Vector3(0,-.214,-.021),Vector3(.048,.023,.006),belt)
		# Keep the pipes captive on the rear shell.
		f.paint(INK,.55,.17)
		f.pipe([Vector3(.119*hand,.17,.12), Vector3(.167*hand,.141,.147),
			Vector3(.175*hand,-.128,.147),Vector3(.121*hand,-.196,.116)],.011,10)
		f.paint(BRASS,.35,.62)
		for y: float in [.114,-.092]:
			f.rod(Vector3(.175*hand,y-.009,.147),Vector3(.175*hand,y+.009,.147),.013,-1.,12)
		f.paint(Color("59656c"),.37,.35)
		f.bevel(Vector3(.186*hand,-.017,.146),Vector3(.041,.036,.031))
	f.paint(GUN,.32,.58)
	f.bevel(Vector3(0,.055,.125),Vector3(.233,.129,.011))
	f.paint(INK,.54,.31)
	for j in 8:
		f.box(Vector3((j-3.5)*.026,.061,.132),Vector3(.013,.073,.006),Basis(Z,-.22))
	f.paint(BRASS,.36,.68)
	f.bevel(Vector3(0,-.027,.127),Vector3(.146,.008,.008))

static func _controls(f: Forge, side: float) -> void:
	# Inside the raised rim, the lever clears the quadrant over its
	# complete travel. Work in console coordinates with the user at +Z.
	f.at = Transform3D(Basis.IDENTITY, Vector3(side*.62,-.63,-.128))
	for hand: float in [-1.,1.]:
		f.paint(EDGE,.35,.64)
		f.bevel(Vector3(.133*hand,.001,.178),Vector3(.006,.005,.824))
		f.paint(GUN,.36,.52)
		f.bevel(Vector3(.123*hand,.003,.073),Vector3(.014,.008,.61))
		for z: float in [-.215,-.076,.028,.188,.352]:
			f.paint(INK,.4,.48)
			f.rod(Vector3(.123*hand,.006,z),Vector3(.123*hand,.01,z),.005,-1.,8)
	if side>0.:
		f.paint(GUN,.41,.52)
		f.rod(-Y*.004,Y*.007,.081,.077,44)
		f.paint(BRASS,.3,.69)
		f.ring(Y*.009,Y,.068,.0025,40,6)
		for i in 12:
			var turn := Basis(Y,TAU*i/12.)
			f.paint(EDGE,.32,.74)
			f.rod(turn*Z*.074+Y*.006,turn*Z*.074+Y*.010,.0024,-1.,6)
		# Folded gaiter remains on the fixed pivot.
		for i in 4:
			f.paint(INK,.69,.04)
			f.ring(Y*(.014+.011*i),Y,.057-.007*i,.004,32,7)
	else:
		f.paint(INK,.48,.33)
		f.bevel(Vector3(0,.016,0),Vector3(.036,.006,.122))
		for x: float in [-.041,.041]:
			f.paint(EDGE,.29,.68)
			f.bevel(Vector3(x,.02,0),Vector3(.009,.01,.133))
			f.paint(GUN,.42,.35)
			f.bevel(Vector3(x*1.84,.005,0),Vector3(.039,.013,.158))
			for i in 15:
				f.paint(OXIDE if i<3 else CERAMIC,.39,.15)
				f.box(Vector3(x*1.84,.012,-.063+i*.009),Vector3(.029 if i%7==0 else .013,.002,.002))

static func _panel(f: Forge, side: float) -> void:
	# A removable gasket and retaining strips surround the active LCD.
	f.at=Transform3D(Basis(X,deg_to_rad(-24.)),Vector3(0,-.457,-.92))
	f.paint(EDGE,.29,.77)
	f.bevel(Vector3(0,.145*side,.028),Vector3(.951,.003,.004))
	for y: float in [-.103,.103]:
		var lock := Vector3(.53*side,y,.037)
		f.paint(INK,.58,.3)
		f.rod(lock-Z*.005,lock-Z*.001,.011,-1.,18)
		f.paint(EDGE,.31,.7)
		f.rod(lock,lock+Z*.002,.0076,-1.,12)
		f.paint(INK,.55,.28)
		f.box(lock+Z*.0023,Vector3(.01,.0016,.0008),Basis(Z,-.62))
	# Recessed rails and preload springs sit outside the key legends.
	f.paint(INK,.47,.46)
	f.bevel(Vector3(side*.684,.005,0),Vector3(.018,.249,.036))
	f.paint(BRASS,.35,.68)
	f.bevel(Vector3(side*.684,.005,.019),Vector3(.005,.212,.006))
	f.at=Transform3D(Basis.from_euler(Vector3(deg_to_rad(-26.),deg_to_rad(-side*38.),0)),Vector3(.86*side,-.47,-.7))
	f.paint(EDGE,.29,.74)
	f.bevel(Vector3(0,-.11,.026),Vector3(.411,.003,.004))
	for hand: float in [-1.,1.]:
		f.paint(INK,.47,.43)
		f.bevel(Vector3(.223*hand,.01,.019),Vector3(.012,.239,.019))
		f.paint(EDGE,.31,.66)
		for y: float in [-.084,.102]:
			f.rod(Vector3(.223*hand,y,.024),Vector3(.223*hand,y,.031),.0043,-1.,8)
	# Reinforced cheeks below the lateral instruments.
	f.at = Transform3D(Basis(Y,deg_to_rad(-side*38.)),Vector3(side*.90,-.78,-.62))
	f.paint(INK,.51,.23)
	f.bevel(Vector3(0,.025,.186),Vector3(.351,.182,.024))
	for i in 9:
		f.paint(GUN,.38,.48)
		f.box(Vector3(0,.093-.017*i,.202),Vector3(.297,.009,.014),Basis(X,-.43))
	f.paint(EDGE,.39,.58)
	f.bevel(Vector3(0,.122,.19),Vector3(.186,.006,.014))
	# Hand guard, constrained to the outer edge of the key bank.
	f.at = Transform3D(Basis(X,deg_to_rad(-55.)),Vector3(.34*side,-.656,-.767))
	f.paint(INK,.45,.47)
	for x: float in [-.127,.127]:
		f.bevel(Vector3(x,0,.051),Vector3(.017,.098,.014))
		f.paint(EDGE,.37,.65)
		f.bevel(Vector3(x,.003,.058),Vector3(.006,.068,.003))
		f.paint(INK,.45,.47)
	f.paint(BRASS,.32,.56)
	f.bevel(Vector3(0,-.051,.05),Vector3(.179,.003,.003))
	# Grips on the central selector. Each index has a dull half and a
	# polished half, leaving all the existing luminous ticks visible.
	f.at = Transform3D(Basis(X,deg_to_rad(-55.)),Vector3(0,-.656,-.767))
	for j in 14:
		var dial := Basis(Z,TAU*j/28.+PI*(.5 if side>0. else -.5))
		f.paint(GUN,.38,.56)
		f.box(dial*X*.031+Z*.066,Vector3(.003,.003,.011),dial)
	f.paint(BRASS,.27,.68)
	f.ring(Z*.074,Z,.026,.0013,40,6)
	f.paint(INK,.42,.26)
	f.bevel(Vector3(.14*side,.0,.052),Vector3(.013,.081,.01))

static func _canopy(f: Forge) -> void:
	# Pressure-seal clamps and two segmented defroster channels above
	# the sill. The bottom of the pilot's horizon stays clear.
	for hand: float in [-1.,1.]:
		var p := Vector3(hand*4.12,4.59,-40.13)
		var up := Vector3(hand*3.76,7.85,-39.48)-p
		var turn := Basis(Quaternion(Y,up.normalized()))
		f.at = Transform3D(turn,p+Vector3(0,-5.15,34.))
		for pos: float in [.21,up.length()-.20]:
			f.paint(GUN,.36,.46)
			f.bevel(Y*pos,Vector3(.247,.325,.309))
			f.paint(EDGE,.35,.59)
			f.bevel(Y*pos+Z*.157,Vector3(.173,.127,.025))
			f.paint(INK,.44,.38)
			for x: float in [-.061,.061]:
				f.rod(Y*pos+Z*.163+X*x,Y*pos+Z*.18+X*x,.017,-1.,8)
		f.paint(GUN,.47,.46)
		f.bevel(Y*(up.length()*.5)+Z*.126,Vector3(.104,up.length()-.53,.016))
		f.paint(BRASS,.32,.61)
		f.bevel(Y*(up.length()*.5)+Z*.139,Vector3(.019,up.length()-.64,.012))
		f.at = Transform3D(Basis.IDENTITY,Vector3(0,-5.15,34.))
		for j in 5:
			var x := hand*(.433+j*.783)
			f.paint(GUN,.46,.36)
			f.bevel(Vector3(x,4.424,-39.915),Vector3(.77,.25,.209))
			f.paint(INK,.47,.14)
			f.bevel(Vector3(x,4.434,-39.811),Vector3(.723,.161,.056))
			for k in 4:
				f.paint(EDGE,.4,.56)
				f.box(Vector3(x,4.48-k*.032,-39.775),Vector3(.621,.012,.028),Basis(X,-.35))
			f.paint(BRASS,.4,.66)
			f.box(Vector3(x,4.524,-39.801),Vector3(.549,.009,.057))
			f.paint(BLUE,.32,.06,.65)
			f.bevel(Vector3(x,4.32,-39.8),Vector3(.326,.014,.035))

# Recessed demister feeds run out to the sill. Everything above deck
# height is within the original rail or mullion, outside the walking lane.
static func _foredeck(f: Forge) -> void:
	f.at = Transform3D(Basis.IDENTITY,Vector3(0,DECK,0))
	for side: float in [-1.,1.]:
		# Three shallow grilles with brass dividers and outboard pilot lights.
		for j in 3:
			var z := -2.135-1.47*j
			f.paint(INK,.55,.37)
			f.bevel(Vector3(side*1.26,.006,z),Vector3(.397,.012,1.451))
			f.paint(EDGE,.41,.59)
			for edge: float in [-.184,.184]:
				f.box(Vector3(side*1.26+edge,.014,z),Vector3(.014,.011,1.439))
			f.paint(GUN,.39,.53)
			for k in 24:
				f.box(Vector3(side*1.26,.016,z-.66+k*.057),Vector3(.313,.011,.021))
			f.paint(BRASS,.38,.63)
			f.box(Vector3(side*1.26,.013,z+.699),Vector3(.321,.009,.034))
			f.paint(BLUE,.41,.1,.88)
			f.box(Vector3(side*1.517,.009,z),Vector3(.022,.015,.69))
		# The sill light is masked from above by the pressure rail.
		f.paint(INK,.47,.42)
		f.bevel(Vector3(2.*side,.174,-5.985),Vector3(3.96,.348,.288))
		f.paint(BLUE,.37,.18,.83)
		f.box(Vector3(2.*side,.087,-5.836),Vector3(3.84,.025,.021))
		# The sill steps follow the narrowing glass. Fit the lower
		# seat of each clamp to the same sloped extrusion as the pane.
		var path := [Vector3(4.12*side,.59,-6.13),Vector3(5.37*side,.61,-2.95),
			Vector3(6.79*side,.62,1.92),Vector3(7.49*side,.63,5.82)]
		for j in 3:
			var a: Vector3 = path[j]
			var span: Vector3 = path[j+1]-a
			var basis := Basis(Quaternion(Z,span.normalized()))
			var inner := -basis.x*side
			f.paint(GUN,.39,.56)
			f.bevel(a+.5*span+inner*.123-Y*.157, Vector3(.169,.285,span.length()-.21),basis)
			f.paint(INK,.49,.37)
			f.bevel(a+.5*span+inner*.215-Y*.159, Vector3(.055,.176,span.length()-.36),basis)
			f.paint(BRASS,.41,.61)
			f.box(a+.5*span+inner*.239-Y*.058,Vector3(.023,.012,span.length()-.39),basis)
			for k in 6:
				var at := a+span*(.125+.15*k)+inner*.247-Y*.14
				f.paint(EDGE,.33,.66)
				for row in 3:
					f.box(at-Y*row*.031,Vector3(.014,.011,span.length()*.13),basis)
				f.paint(BLUE,.41,.13,.93)
				f.box(at-Y*.117,Vector3(.021,.021,span.length()*.10),basis)
	# Structural ribs on the underside of the overhead shield.
	f.at = Transform3D(Basis(X,-.123),Vector3(0,3.38,-1.46))
	f.paint(GUN,.42,.55)
	for x: float in [-3.87,-1.54,1.54,3.87]:
		f.bevel(Vector3(x,-.145,0),Vector3(.158,.136,8.15))
	for i in 4:
		var z := -2.93+i*1.965
		f.paint(INK,.47,.29)
		f.bevel(Vector3(0,-.13,z),Vector3(7.996,.086,.207))
		f.paint(EDGE,.37,.58)
		f.bevel(Vector3(0,-.174,z),Vector3(2.74,.035,.072))
		for side: float in [-1.,1.]:
			f.paint(BLUE,.31,.08,1.28)
			f.box(Vector3(2.69*side,-.173,z),Vector3(1.97,.016,.059))
