extends RefCounted
## Placeholder people and small robots. Each kind is one mesh; relay_walk.gdshader walks them, so a crowd of
## five hundred costs a handful of draws and no script time. To replace a character, swap its mesh here:
## keep the feet at y 0, face -z, and paint limbs with LEG_ and ARM_ kinds so they still swing.
const Forge = preload("res://scripts/relay_forge.gd")
const SKIN := [Color(.80,.62,.50),Color(.55,.38,.28),Color(.36,.24,.18),Color(.70,.52,.40)]
const HAIR := [Color(.10,.08,.07),Color(.30,.20,.12),Color(.60,.58,.56),Color(.52,.14,.28),Color(.14,.12,.10)]

## A standing or walking figure. look: 0 long coat, 1 jacket and bag, 2 hood, 3 work vest.
static func person(f: Forge, look: int, coat := Color.WHITE, coat_kind := Forge.TINT, limbs := true, arms := true):
	var skin: Color = SKIN[look%4]
	var trousers := Color(.12,.13,.16) if look!=1 else Color(.20,.17,.15)
	for s in [-1.,1.]:
		f.pivot = Vector2(.92,.62) if limbs else Vector2.INF
		f.paint(trousers,.78,0.,0.,(Forge.LEG_A if s<0. else Forge.LEG_B) if limbs else Forge.PLAIN)
		f.rod(Vector3(s*.09,.93,0),Vector3(s*.10,.50,0),.092,.074,7,false)
		f.rod(Vector3(s*.10,.50,0),Vector3(s*.10,.08,.01),.074,.052,7,false)
		f.paint(Color(.07,.07,.08),.6,0.,0.,(Forge.LEG_A if s<0. else Forge.LEG_B) if limbs else Forge.PLAIN)
		f.ball(Vector3(s*.10,.055,-.045),Vector3(.055,.055,.135),8,5)
		if not arms: continue
		f.pivot = Vector2(1.40,.42) if limbs else Vector2.INF
		f.paint(coat if look!=3 else Color(.16,.17,.20),.75,0.,0.,(Forge.ARM_A if s<0. else Forge.ARM_B) if limbs else coat_kind if look!=3 else Forge.PLAIN)
		f.rod(Vector3(s*.205,1.40,0),Vector3(s*.255,1.10,.01),.062,.052,7,false)
		f.rod(Vector3(s*.255,1.10,.01),Vector3(s*.235,.86,-.06),.050,.038,7,false)
		f.paint(skin,.70,0.,0.,(Forge.ARM_A if s<0. else Forge.ARM_B) if limbs else Forge.PLAIN)
		f.ball(Vector3(s*.233,.82,-.075),Vector3(.036,.05,.036),6,4)
	f.pivot = Vector2.INF
	f.paint(coat,.72,0.,0.,coat_kind)
	var keep := f.at
	f.at = f.at*Transform3D(Basis.from_scale(Vector3(1.,1.,.66)),Vector3.ZERO)
	match look:
		0: f.turned(Vector3.ZERO,[Vector2(.27,.48),Vector2(.235,.75),Vector2(.185,.98),Vector2(.215,1.22),Vector2(.225,1.40),Vector2(.13,1.49),Vector2(.07,1.52)],14)
		1: f.turned(Vector3.ZERO,[Vector2(.19,.86),Vector2(.20,.96),Vector2(.205,1.20),Vector2(.225,1.38),Vector2(.14,1.48),Vector2(.07,1.52)],14)
		2: f.turned(Vector3.ZERO,[Vector2(.22,.78),Vector2(.205,1.),Vector2(.215,1.22),Vector2(.225,1.38),Vector2(.17,1.48),Vector2(.11,1.52)],14)
		_: f.turned(Vector3.ZERO,[Vector2(.185,.88),Vector2(.20,1.),Vector2(.215,1.22),Vector2(.225,1.38),Vector2(.13,1.48),Vector2(.07,1.52)],14)
	f.at = keep
	if look==3:
		f.paint(Color(.92,.96,1.),.4,0.,.5,Forge.LAMP)
		for y in [1.02,1.20]: f.ring(Vector3(0,y,0),Vector3.UP,.205,.016,14,4)
	f.paint(skin,.70)
	f.rod(Vector3(0,1.47,0),Vector3(0,1.58,-.01),.052,.048,8,false)
	f.ball(Vector3(0,1.655,-.012),Vector3(.082,.112,.098),12,8)
	if look==2:
		f.paint(coat,.75,0.,0.,coat_kind)
		f.ball(Vector3(0,1.675,.035),Vector3(.118,.135,.118),12,8)
	elif look==3:
		f.paint(Color(.80,.48,.10),.45)
		f.ball(Vector3(0,1.715,0),Vector3(.112,.080,.13),12,6)
	else:
		f.paint(HAIR[look*2%5],.6)
		f.ball(Vector3(0,1.70,.022),Vector3(.094,.092,.108),12,7)
	if look==1:
		f.paint(Color(.34,.24,.15),.65)
		f.box(Vector3(.27,.92,.05),Vector3(.12,.30,.36))
		f.rod(Vector3(.24,1.06,.05),Vector3(-.12,1.46,.02),.014,.014,5,false)
	if look==2:
		# a lit collar: half the station wears one so the carts can see them
		f.paint(Color(.30,.80,1.),.4,0.,1.8,Forge.LAMP)
		f.ring(Vector3(0,1.475,0),Vector3.UP,.115,.010,14,4)

## Someone who stays put: placed in a prop mesh. pose: 0 stands, 1 sits, 2 reaches forward to work.
static func still(f: Forge, at: Vector3, yaw: float, look: int, coat: Color, pose := 0):
	var keep := f.at
	f.at = f.at*Transform3D(Basis(Vector3.UP,yaw),at)
	if pose==1:
		var skin: Color = SKIN[look%4]
		var y := -.44                    # sitting on a 0.5 m seat
		for s in [-1.,1.]:
			f.paint(Color(.13,.14,.17),.75)
			f.pipe([Vector3(s*.10,.52,.06),Vector3(s*.12,.54,-.36),Vector3(s*.12,.08,-.38)],.075,7)
			f.paint(Color(.07,.07,.08),.6)
			f.ball(Vector3(s*.12,.05,-.43),Vector3(.055,.05,.13),8,5)
			f.paint(coat,.75)
			f.pipe([Vector3(s*.21,1.38+y,0),Vector3(s*.27,1.10+y,-.04),Vector3(s*.16,1.06+y,-.30)],.052,7)
			f.paint(skin,.70)
			f.ball(Vector3(s*.15,1.06+y,-.35),Vector3(.036,.036,.05),6,4)
		f.paint(coat,.72)
		var k := f.at
		f.at = f.at*Transform3D(Basis.from_scale(Vector3(1.,1.,.7)),Vector3.ZERO)
		f.turned(Vector3(0,y,0),[Vector2(.21,.90),Vector2(.20,1.05),Vector2(.215,1.22),Vector2(.225,1.38),Vector2(.13,1.48),Vector2(.07,1.52)],14)
		f.at = k
		f.paint(skin,.70)
		f.rod(Vector3(0,1.47+y,0),Vector3(0,1.58+y,-.01),.052,.048,8,false)
		f.ball(Vector3(0,1.655+y,-.012),Vector3(.082,.112,.098),12,8)
		f.paint(HAIR[(look*3+int(absf(yaw)*7.))%5],.6)
		f.ball(Vector3(0,1.70+y,.022),Vector3(.094,.092,.108),12,7)
	else:
		person(f,look,coat,Forge.PLAIN,false,pose!=2)
		if pose==2:
			f.paint(coat,.75)
			for s in [-1.,1.]: f.pipe([Vector3(s*.21,1.40,0),Vector3(s*.27,1.16,-.10),Vector3(s*.13,1.12,-.42)],.056,7)
	f.at = keep

static func walker(look: int) -> ArrayMesh:
	var f := Forge.new()
	person(f,look)
	return f.mesh()

static func umbrella() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color(.60,.64,.70),.35,.1,0.,Forge.TINT)
	f.turned(Vector3(0,0,0),[Vector2(.62,2.02),Vector2(.58,2.10),Vector2(.42,2.21),Vector2(.20,2.28),Vector2(.01,2.31)],16)
	f.paint(Color(.10,.11,.13),.7)
	f.turned(Vector3(0,-.012,0),[Vector2(.62,2.02),Vector2(.58,2.10),Vector2(.42,2.21),Vector2(.20,2.28),Vector2(.01,2.31)],16,Basis.IDENTITY,true)
	f.paint(Color(.45,.80,1.),.3,0.,2.6,Forge.LAMP)
	f.ring(Vector3(0,2.02,0),Vector3.UP,.62,.011,24,5)
	f.rod(Vector3(.10,1.02,-.16),Vector3(0,2.30,0),.012,.012,5,false)
	return f.mesh()

## A delivery cart the height of a table. It carries somebody's lunch and is very polite.
static func cart() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color(.80,.81,.82),.35,.1)
	f.box(Vector3(0,.55,0),Vector3(.58,.52,.86))
	f.paint(Color.WHITE,.4,.1,0.,Forge.TINT)
	f.box(Vector3(0,.835,.02),Vector3(.54,.05,.78))
	f.paint(Color(.02,.025,.035),.15)
	f.box(Vector3(0,.60,-.435),Vector3(.46,.22,.02))
	f.paint(Color(.55,.95,1.),.3,0.,3.,Forge.LAMP)
	for s in [-1.,1.]: f.ball(Vector3(s*.11,.61,-.447),Vector3(.032,.045,.01),8,5)
	f.paint(Color(1.,.20,.12),.3,0.,3.,Forge.LAMP)
	f.box(Vector3(0,.42,.435),Vector3(.44,.03,.01))
	f.paint(Color(.05,.05,.06),.7)
	for s in [-1.,1.]:
		for z in [-.28,0.,.28]:
			f.pivot = Vector2(.15,z)
			f.paint(Color(.05,.05,.06),.7,0.,1.5,Forge.SPIN_X)
			f.rod(Vector3(s*.27,.15,z),Vector3(s*.35,.15,z),.15,.15,12)
	f.pivot = Vector2.INF
	f.paint(Color(.3,.3,.32),.5,.4)
	f.rod(Vector3(.22,.84,.36),Vector3(.22,1.55,.40),.012,.008,5,false)
	f.paint(Color(1.,.55,.12),.5,0.,2.4,Forge.LAMP)
	f.box(Vector3(.22,1.50,.50),Vector3(.012,.14,.20))
	return f.mesh()

## A deck cleaner: two brushes, a tank, a lamp to warn your ankles.
static func sweeper() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color(.82,.50,.10),.5,.1)
	f.box(Vector3(0,.72,.05),Vector3(1.10,.70,1.60))
	f.paint(Color(.14,.15,.17),.5,.4)
	f.box(Vector3(0,.28,0),Vector3(1.20,.26,1.90))
	f.box(Vector3(0,1.12,.35),Vector3(.80,.14,.80))
	f.paint(Color(.60,.90,1.),.3,0.,3.,Forge.LAMP)
	for s in [-1.,1.]: f.ball(Vector3(s*.26,.86,-.77),Vector3(.085,.085,.02),10,6)
	for s in [-1.,1.]:
		f.pivot = Vector2(s*.48,-1.02)
		f.paint(Color(.55,.56,.50),.9,0.,2.,Forge.SPIN_Y)
		for k in 8:
			var a := TAU*k/8.
			f.box(Vector3(s*.48,.07,-1.02)+Vector3(cos(a),0,sin(a))*.20,Vector3(.36,.09,.05),Basis(Vector3.UP,-a))
	f.pivot = Vector2.INF
	f.paint(Color(1.,.55,.08),.4,0.,10.,Forge.BLINK)
	f.ball(Vector3(0,1.28,.35),Vector3(.09,.10,.09),8,5)
	return f.mesh()

# ------------------------------------------------------------------ putting them on a deck
static func _mat(how: Dictionary) -> ShaderMaterial: return Mats.sm("relay_walk",how)

## people: rows of [angle in degrees, station z, pace, seed]. Sorted into the four looks.
static func fill(parent: Node3D, title: String, people: Array, how: Dictionary, umbrellas := 0., shadows := false) -> Node3D:
	var root := Node3D.new()
	root.name = title
	parent.add_child(root)
	# All tiers use the same generated people. Partition before splitting by
	# mesh so a walker and their umbrella share exactly the same cutoff.
	var lists := [[],[],[],[],[]]
	var cutoffs: Array[Vector2i] = []
	cutoffs.resize(lists.size())
	for tier in 3:
		for i in people.size():
			var sample:=fposmod(i*.41421356,1.)
			if (0 if sample<.45 else 1 if sample<.75 else 2)!=tier: continue
			var w: Array = people[i]
			var c := Color(w[0],w[1],w[2],w[3])
			var look := 3 if i%11==5 else [0,1,2,0,2,1,0][i%7] as int
			lists[look].append(c)
			if fposmod(i*.618,1.)<umbrellas: lists[4].append(c)
		if tier<2:
			for j in lists.size(): cutoffs[j][tier]=lists[j].size()
	for j in lists.size():
		if lists[j].is_empty():continue
		var mi:=place(root,"Umbrellas" if j==4 else "Walkers%d"%j,umbrella() if j==4 else walker(j),lists[j],how,j!=4 and shadows)
		mi.set_meta(&"relay_cutoffs",cutoffs[j])
	return root

static func place(root: Node3D, title: String, mesh: Mesh, list: Array, how: Dictionary, shadows := false) -> MultiMeshInstance3D:
	if list.is_empty(): return null
	var spots := []
	var custom := []
	for c in list:
		spots.append(Transform3D.IDENTITY)
		custom.append(c if c is Color else Color(c[0],c[1],c[2],c[3]))
	var mi := Forge.many(root,title,mesh,_mat(how),spots,custom,0.,shadows)
	mi.add_to_group(&"relay_density")
	mi.custom_aabb = AABB(Vector3(-1400,-260,250),Vector3(2800,800,360))
	return mi
