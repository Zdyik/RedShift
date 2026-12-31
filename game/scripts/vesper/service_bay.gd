extends RefCounted
## Transformer cutouts share one cast foundation. Local +Z is the alley.
## Only the two cached door meshes carry glTF materials. Brackets, cable
## glands, conduit and service plates share a single draw per rack.
const Units := [preload("res://assets/vesper/utility_box_01/utility_box_01_1k.gltf"),
		preload("res://assets/vesper/utility_box_02/utility_box_02_1k.gltf")]
const Batch = preload("res://scripts/vesper/batch.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const F = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("68757a")
const VINYL := Color("21202a")
const BRASS := Color("aa7247")
const SLOTS := [[1,0,1],[0,1,0],[0,1,1],[1,1,0]]
static var panels: Array[Mesh] = []
static var mountings := {}

static func _at(variant: int, index: int) -> Vector3:
	var unit: int = SLOTS[variant][index]
	var x := (index-1)*1.066
	return Vector3(x,.184+(.0 if unit else .112),.036 if unit else -.065)

static func install(batch: Batch, pose: Transform3D, key: int) -> void:
	if panels.is_empty():
		for asset in Units:
			var model: Node = asset.instantiate()
			var unit: MeshInstance3D = model.find_children("*","MeshInstance3D",true,false)[0]
			panels.append(unit.mesh)
			model.free()
	var variant := (key>>6)%SLOTS.size()
	if not mountings.has(variant): mountings[variant] = _rack(variant)
	var rack := MeshInstance3D.new()
	rack.name = "Feeder"
	rack.mesh = mountings[variant]
	rack.material_override = Avenue.finish
	rack.transform = pose
	rack.visibility_range_end = 64.
	batch.root.add_child(rack)
	# Raking light from the existing overhang picks up latches and dents.
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0,2.927,.512)
	lamp.rotation.x = -1.305
	lamp.spot_angle = 53.
	lamp.spot_range = 3.7
	lamp.light_color = Color("ffecd4")
	lamp.light_energy = 2.85
	lamp.shadow_enabled = true
	lamp.shadow_bias = .028
	lamp.distance_fade_shadow = 8.
	lamp.light_volumetric_fog_energy = .08
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 11.
	lamp.distance_fade_length = 10.
	rack.add_child(lamp)
	var w := Vector3(3.28,1.54,.76)
	if batch.ground:
		batch.ground.put(pose.origin,w if absf(pose.basis.x.x)>.5 else Vector3(w.z,w.y,w.x))
		batch.ground.runoff(pose,Vector2(2.21,.38),Batch.GroundContacts.FEEDER+_widths(variant))
		for side: float in [-1.,1.]:
			for j in (2 if side>0. else 3):
				batch.ground.disc(pose*Vector3((1.82+j*.134)*side,0.,-.381),.078)
	batch.solid(pose*Vector3(0,.77,0),w if absf(pose.basis.x.x)>.5 else Vector3(w.z,w.y,w.x))
	for i in 3:
		var cabinet := MeshInstance3D.new()
		cabinet.mesh = panels[SLOTS[variant][i]]
		cabinet.position = _at(variant,i)
		cabinet.visibility_range_end = rack.visibility_range_end
		rack.add_child(cabinet)

# Bend the sleeve continuously. The first and last tangents enter their
# compression fittings vertically, even where the cable runs off centre.
static func _whip(f: F, a: Vector3, b: Vector3, bend: float) -> void:
	var p := a+Y*.241
	var q := b-Y*.209
	for i in 13:
		var t := i/12.
		var c := a.bezier_interpolate(p,q,b,t)
		c.x += bend*pow(sin(PI*t),2.)
		var d := a.bezier_derivative(p,q,b,t)+X*bend*PI*sin(TAU*t)
		var u := d.cross(X).normalized()
		var v := d.normalized().cross(u)
		var k := f._pos.size()
		for j in 8:
			var n := u*cos(j*PI*.25)+v*sin(j*PI*.25)
			f._v(c+n*.024,n,Vector2(t,j/8.),Vector2(999.,999.))
		if i==0: continue
		for j in 8:
			var m := k+j
			var l := k+(j+1)%8
			f._idx.append_array([m-8,m,l-8,l-8,m,l])

static func _tag(f: F, p: Vector3, wide: int, serial: int) -> void:
	# Cover a duplicate manufacturer's number with the utility's riveted
	# replacement tag. Each rack keeps one original of each model.
	var at := p+Vector3(-.323 if wide else .143,1.032,.198)
	f.paint(VINYL,.61,.22)
	f.bevel(at,Vector3(.18,.067,.013),Basis.IDENTITY,.004)
	f.paint(Color("cfba8d"),.43,.34)
	f.box(at+Z*.007,Vector3(.164,.057,.003))
	for s: float in [-1.,1.]:
		var bolt := at+X*.077*s+Z*.008
		f.paint(IRON,.38,.69)
		f.rod(bolt,bolt+Z*.006,.005,-1.,7)
	f.paint(VINYL,.6,.08)
	for i in 15:
		var code := (serial*937+i*29)%13
		f.panel(at+Z*.009+X*(i-7)*.008,Vector2(.002+.002*(code%3),.035 if i%3 else .043))

static func _widths(variant:int) -> int:
	var flags := 0
	for i in 3: flags |= int(SLOTS[variant][i])<<i
	return flags

# The short vented riser carries the small box on a pair of folded
# channels. Light passes through the seven punched slots to the grout
# and through the back of the stand. All dimensions are in metres.
static func _vented_stand(f: F, p: Vector3) -> void:
	var center := p-Y*.0715
	for side: float in [-1.,1.]:
		f.bevel(center+X*.23*side,Vector3(.090,.125,.49),Basis.IDENTITY,.004)
		f.bevel(center+Y*.047*side,Vector3(.37,.031,.49),Basis.IDENTITY,.003)
	for i in 6:
		f.box(center+Vector3((i-2.5)*.056,0.,.237),Vector3(.022,.063,.016))
	for i in 7:
		f.box(center+Vector3((i-3)*.056,.031,.249),Vector3(.044,.009,.018),Basis(X,.28))

static func _rack(variant: int) -> Mesh:
	var f := F.new()
	_backplate(f,variant)
	# Pass the real widths of the three cabinets to the foundation material.
	# Bit i marks the 950 mm mounting, otherwise it is a 550 mm mounting.
	f.pivot=Vector2(_widths(variant),0.)
	f.paint(Color("666866"),.79,.06,0.,29)
	f.bevel(Y*.081,Vector3(3.28,.162,.76),Basis.IDENTITY,.022)
	f.pivot=Vector2.INF
	# A continuous bed of non-shrink grout between the chamfered
	# foundation and the uneven paving. Keep it within the surveyed foot.
	f.paint(Color("45403a"),.86)
	f.bevel(Y*.011,Vector3(3.267,.024,.748),Basis.IDENTITY,.005)
	f.paint(VINYL,.44,.19)
	f.bevel(Vector3(0,1.995,-.342),Vector3(3.22,.166,.14))
	f.paint(IRON,.43,.63)
	f.bevel(Vector3(0,2.018,-.264),Vector3(3.27,.118,.04))
	# Conduit straps and flexible whips bend independently behind the boxes.
	for i in 3:
		var large: int = SLOTS[variant][i]
		var p := _at(variant,i)
		var w := .55+.4*large
		if SLOTS[variant].find(large)!=i: _tag(f,p,large,variant*3+i)
		# Slotted steel mountings under a separate isolation pad. The top of
		# each seal is the measured zero of the imported cabinet.
		f.paint(IRON,.49,.74)
		if large:
			f.bevel(Vector3(p.x,(.153+p.y)*.5,p.z),Vector3(w,p.y-.171,.49),Basis.IDENTITY,.005)
		else:
			_vented_stand(f,p)
		f.paint(VINYL,.69,.09)
		f.bevel(p-Y*.0045,Vector3(w-.012,.009,.462),Basis.IDENTITY,.003)
		for s: float in [-1.,1.]:
			var hole := Vector3(p.x+s*(w*.5-.063),.162,.331)
			# The folded end of each strap reaches back to the chassis.
			var toe := p.z+.244
			var length := .378-toe
			f.paint(IRON,.65,.49)
			f.bevel(Vector3(hole.x,.1685,toe+length*.5),Vector3(.102,.013,length),Basis.IDENTITY,.002)
			f.bevel(Vector3(hole.x,.174,toe+.005),Vector3(.102,.019,.014),Basis.IDENTITY,.002)
			f.paint(VINYL,.45,.3)
			f.rod(hole+Y*.013,hole+Y*.018,.035,-1.,12)
			f.paint(BRASS,.55,.59)
			f.rod(hole+Y*.018,hole+Y*.04,.025,-1.,6)
			f.paint(IRON,.52,.73)
			f.rod(hole+Y*.04,hole+Y*.048,.013,-1.,10)
			f.paint(VINYL,.71,.07)
			var a := p+Vector3(s*.14,1.118,-.081)
			var c := Vector3(p.x+.25*s+.038*i,1.846,-.342)
			_whip(f,a+.053*Y,c+.021*Y,s*(.047+.021*i))
			f.paint(IRON,.47,.66)
			f.rod(a,a+.054*Y,.046,-1.,6)
			f.rod(c,c+.083*Y,.043,-1.,8)
			f.paint(BRASS,.48,.61)
			f.rod(a+Y*.054,a+Y*.077,.039,-1.,8)
		f.paint(IRON,.44,.62)
		var mount := Vector3(p.x,1.998,-.342)
		f.bevel(mount,Vector3(.106,.211,.194))
		f.paint(VINYL,.54,.45)
		f.rod(mount+.088*Z,mount+.117*Z,.022,-1.,6)
	for j in 2:
		var x := (.36 if j==0 else .5)*(1. if variant%2==0 else -1.)
		f.paint(IRON,.42,.68)
		f.rod(Vector3(x,2.04,-.331),Vector3(x,3.057,-.331),.042,-1.,9)
		for h: float in [2.21,2.87]:
			f.paint(BRASS,.43,.54)
			f.rod(Vector3(x,h,-.331),Vector3(x,h+.044,-.331),.054,-1.,9)
	return Batch.near_mesh(f)

static func _backplate(f: F, variant: int) -> void:
	# Mounting strut against the wall, removable infill sheets behind the
	# cutouts and a bank of pipes feeding the neighbouring shop. Leave the
	# bend radius above the cabinet tops free for the existing black leads.
	for i in 3:
		var at := Vector3((i-1)*1.066,1.115,-.442)
		f.paint(Color("354957") if i!=variant%3 else Color("635d53"),.61,.27)
		f.bevel(at,Vector3(1.046,1.812,.066),Basis.IDENTITY,.014)
		for s: float in [-1.,1.]:
			var lip := at+X*s*.489+Z*.043
			f.paint(IRON,.39,.62)
			f.bevel(lip,Vector3(.034,1.769,.043),Basis.IDENTITY,.006)
			for y: float in [-.77,.08,.62]:
				f.paint(VINYL,.61,.17)
				f.rod(lip+Y*y,lip+Y*y+Z*.032,.018,-1.,6)
		for j in 5:
			f.paint(VINYL,.57,.21)
			f.box(at+Y*(.475+.053*j)+Z*.034,Vector3(.692,.031,.007))
			f.paint(IRON,.49,.51)
			f.box(at+Y*(.489+.053*j)+Z*.043,Vector3(.714,.015,.031),Basis(X,.34))
	for s: float in [-1.,1.]:
		var base := Vector3(1.82*s,0,-.381)
		for i in (2 if s>0. else 3):
			var p := base+X*s*.134*i
			f.paint(BRASS if i==1 else IRON,.41,.62)
			var h_top := 2.91+.116*i
			f.pipe([p,p+Y*(h_top-.066),p+Y*h_top-Z*.064,p+Y*h_top-Z*.107],.041 if i==1 else .052,8)
			# Floor penetration with a dark elastomer seal and zinc ferrule.
			f.paint(VINYL,.74,.07)
			f.rod(p-Y*.002,p+Y*.024,.078,.073,12)
			f.paint(IRON,.46,.55)
			f.rod(p+Y*.024,p+Y*.057,.068,.061,12)
			f.paint(VINYL,.62,.09)
			f.ring(p+Y*.057,Y,.052 if i==1 else .055,.007,12,5)
			for h: float in [.16,.94,1.84,2.63]:
				f.paint(VINYL,.47,.2)
				f.rod(p+Y*(h-.069),p+Y*(h+.069),.061,-1.,10)
				f.paint(IRON,.31,.77)
				f.rod(p+Y*(h-.036),p+Y*(h+.036),.067,-1.,10)
				f.bevel(p+Y*h-Z*.054,Vector3(.112,.062,.094))
			f.paint(Color("ecd19d"),.54,.08)
			f.rod(p+Y*(1.32+.065*i),p+Y*(1.379+.065*i),.054,-1.,10)
		# Each feeder has a split junction box. The service side carries
		# an analogue load meter behind a recessed lip.
		var joint := base+X*(.067 if s>0. else -.134)+Y*(1.17 if s>0. else 1.56)
		var width := .31 if s>0. else .42
		f.paint(VINYL,.51,.22)
		f.bevel(joint,Vector3(width,.263,.188),Basis.IDENTITY,.022)
		f.paint(IRON,.49,.48)
		f.bevel(joint+Z*.104,Vector3(width-.018,.239,.038),Basis.IDENTITY,.015)
		for side: float in [-1.,1.]:
			for end: float in [-1.,1.]:
				var pin := joint+Vector3((width*.5-.036)*side,.086*end,.122)
				f.paint(BRASS,.43,.67)
				f.rod(pin,pin+Z*.013,.012,-1.,6)
		if s<0.:
			f.paint(VINYL,.5,.1)
			for j in 4:
				f.box(joint+Y*(.054-j*.036)+Z*.123,Vector3(.204,.014,.008))
			continue
		var dial := joint+Z*.122
		f.paint(VINYL,.47,.36)
		f.rod(dial,dial+Z*.031,.099,.09,24)
		f.paint(BRASS,.31,.71)
		f.ring(dial+Z*.033,Z,.085,.006,24,6)
		f.paint(Color("e1d8ae"),.6,.04)
		f.rod(dial+Z*.031,dial+Z*.033,.08,-1.,24)
		f.paint(VINYL,.5,.08)
		for j in 13:
			var a := (j-6)*.32
			var direction := X*sin(a)+Y*cos(a)
			f.rod(dial+Z*.034+direction*(.052 if j%3==0 else .062),dial+Z*.034+direction*.072,.002,-1.,4)
		f.paint(Color("ba361c"),.33,.12)
		f.rod(dial+Z*.037,dial+Z*.037+X*(variant-.9)*.025+Y*.054,.005,.002,6)
		f.rod(dial+Z*.033,dial+Z*.041,.013,-1.,10)
