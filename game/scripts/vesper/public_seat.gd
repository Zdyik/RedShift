extends RefCounted
## One shared casting for both rows. The top of the crossbars, the
## underside of the slats and the rubber isolators all meet at y=.4045.
const F = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const FRAMES := [-2.86,0.,2.86]
const IRON := Color("334655")
const EDGE := Color("89999a")
const SHOE := Color("1d2427")
const Cast = preload("res://scripts/vesper/street_cast.gd")
var body: ArrayMesh
var fittings: ArrayMesh
var finish: ShaderMaterial
var placements := []

func place(b, pose: Transform3D) -> void:
	placements.append(pose)
	if not b.ground: return
	for row:float in [-1.,1.]:
		preload("res://scripts/rain_receivers.gd").register(b.root,pose.translated_local(Vector3(0.,.4895,.38*row)),Vector2(3.65,.29))
	for x: float in FRAMES:
		for side: float in [-1.,1.]:
			b.ground.put(pose*Vector3(x,0.,side*.46),(pose.basis*Vector3(.335,0.,.253)).abs())
	# Separate the elevated receiver from the shoes. The space underneath
	# stays open to the sky at either end, with no false seal on the tiles.
	b.ground.put(pose.origin,(pose.basis*Vector3(7.3,0.,1.34)).abs(),false,true)
	b.ground.runoff(pose,Vector2(3.1,.62),Batch.GroundContacts.SEAT)

func build(b,tint: Color) -> void:
	if placements.is_empty(): return
	if not body:
		_machine()
		finish = Mats.sm("vesper/seat",{
			"grain":preload("res://assets/surfaces/wood_table_worn_diff_1k.jpg"),
			"grain_n":preload("res://assets/surfaces/wood_table_worn_nor_gl_1k.jpg"),
			"grain_r":preload("res://assets/surfaces/wood_table_worn_rough_1k.jpg"),
			"metal_r":preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"),
			"metal_n":preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg")})
		Cast.Avenue.bind_wear(finish)
	var district := []
	for i in placements.size(): district.append(tint.srgb_to_linear())
	F.many(b.root,"Concourse seats",body,finish,placements,district,290.,true,0.,290.)
	F.many(b.root,"Seat fasteners",fittings,finish,placements,district,34.,false,0.,44.)
	placements.clear()

func _machine() -> void:
	var main := F.new()
	var trim := F.new()
	# 12 mm movement gap between the two lengths. Two banks of raked
	# back slats bear directly against the taper of the central web.
	for side: float in [-1.,1.]:
		var run := X*1.828*side
		for row: float in [-1.,1.]:
			var turn := Basis(X,-.079*row)
			var outward := turn.z*row
			for j in 3:
				var y := .609+.181*j
				var back := run+Vector3(0.,y,(.055+(1.043-y)*.079)*row)
				main.paint(Color("f3ddbb").darkened(.039*j),.42,0.,0.,F.TIMBER)
				main.board(back,Vector3(3.644,.153,.066),turn,.013)
				var z := (.18+.2*j)*row
				main.paint(Color("ffe5c4").darkened(.056*j),.41,0.,0.,F.TIMBER)
				main.board(run+Vector3(0,.447,z),Vector3(3.644,.085,.18),Basis.IDENTITY,.014)
				for x: float in [.069,2.86]:
					Cast.screw(trim,back-run+X*x*side+outward*.033,outward,.017)
					Cast.screw(trim,Vector3(x*side,.4895,z),Y,.016)
		# A recessed, gasketed downlight below the front lip of the timber.
		for j in 3:
			var rail := Vector3((j-1)*2.376,.367,.579*side)
			main.paint(IRON,.37,.54)
			main.soft_box(rail,Vector3(2.366,.075,.097),.014)
			trim.paint(SHOE,.54)
			trim.bevel(rail+Z*.048*side,Vector3(2.311,.036,.009),Basis.IDENTITY,.004)
			main.paint(Color.WHITE,.28,.1,.84)
			main.bevel(rail+Z*.053*side,Vector3(2.284,.017,.008),Basis.IDENTITY,.003)
	main.paint(IRON,.35,.61)
	main.soft_box(Y*1.066,Vector3(7.255,.039,.092),.015)
	for x: float in FRAMES:
		_frame(main,trim,X*x)
	body=Batch.near_mesh(main)
	fittings=Batch.near_mesh(trim)

func _frame(main:F,trim:F,root:Vector3) -> void:
	# One arched casting from shoe to shoe. The rising web fits between
	# both backrests, leaving the fixing heads exposed on the timber.
	var half := [Vector2(.14,.28),Vector2(.224,.255),Vector2(.288,.212),
			Vector2(.335,.151),Vector2(.363,.09),Vector2(.363,.049),
			Vector2(.483,.049),Vector2(.463,.081),Vector2(.458,.128),
			Vector2(.466,.176),Vector2(.483,.233),Vector2(.522,.278),
			Vector2(.564,.309),Vector2(.608,.325),Vector2(.618,.353),
			Vector2(.618,.397),Vector2(.12,.397),Vector2(.087,.414),
			Vector2(.071,.45),Vector2(.022,1.048)]
	var web := PackedVector2Array([Vector2(0.,.295)])
	for v:Vector2 in half: web.append(v)
	half.reverse()
	for v:Vector2 in half: web.append(Vector2(-v.x,v.y))
	main.paint(IRON,.43,.47)
	Cast.press(main,root,web,.153,.011,Cast.ACROSS)
	main.paint(SHOE,.76)
	main.bevel(root+Y*.4,Vector3(.177,.009,1.229),Basis.IDENTITY,.002)
	for side: float in [-1.,1.]:
		var pad := root+Z*side*.46
		main.paint(SHOE,.76)
		main.soft_box(pad+Y*.006,Vector3(.335,.014,.253),.006)
		main.paint(Color("555c5b"),.45,.56)
		Cast.press(main,pad+Y*.033,Cast.oblong(.346,.267,.045),.04,.007,Cast.FLOOR)
		# Paired gussets carry side load into the toes. Leave a hollow
		# return under the arch between the two bolted flanges.
		var flange := PackedVector2Array([Vector2(-.045,.051),Vector2(.114,.051),
				Vector2(.096,.076),Vector2(.061,.147),Vector2(.038,.212),
				Vector2(.037,.246),Vector2(.052,.279),Vector2(-.018,.239)])
		trim.paint(Color("485455"),.41,.49)
		for cheek:float in [-1.,1.]:
			Cast.press(trim,pad+X*.068*cheek,flange,.036,.006,Basis(Y,-side*PI*.5))
		for stud: float in [-1.,1.]:
			var p := pad+Vector3(stud*.129,.053,side*.049)
			trim.paint(Color("482b1d"),.64,.27)
			trim.rod(p-Y*.001,p+Y*.004,.032,.028,14)
			trim.paint(Color("756050"),.42,.74)
			trim.rod(p+Y*.004,p+Y*.009,.026,.025,14)
			trim.paint(EDGE,.32,.69)
			trim.turned(p,[Vector2(.023,.009),Vector2(.022,.02),Vector2(.019,.029),
					Vector2(.012,.035),Vector2(.005,.038)],14)
			trim.rod(p+Y*.036,p+Y*.0385,.009,.005,10)
