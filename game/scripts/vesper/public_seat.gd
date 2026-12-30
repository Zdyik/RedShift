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
const CAP := Color("bb9060")
var body: ArrayMesh
var fittings: ArrayMesh
var finish: ShaderMaterial
var placements := []

func place(b, pose: Transform3D) -> void:
	placements.append(pose)
	if not b.ground: return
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
	var district := []
	for i in placements.size(): district.append(tint.srgb_to_linear())
	F.many(b.root,"Concourse seats",body,finish,placements,district,290.,true,0.,290.)
	F.many(b.root,"Seat fasteners",fittings,finish,placements,district,34.,false,0.,44.)
	placements.clear()

func _machine() -> void:
	var main := F.new()
	var trim := F.new()
	# Each end of the centre butt joint gets its own fixing. There is a
	# 12 mm movement gap between the two lengths of exterior timber.
	for side: float in [-1.,1.]:
		var run := X*1.828*side
		for j in 3:
			var y := .609+.181*j
			main.paint(Color("e1caa6").darkened(.04*j),.49,0.,0.,F.TIMBER)
			main.bevel(run+Y*y,Vector3(3.644,.153,.101),Basis.IDENTITY,.009)
			for x: float in [.069,2.86]:
				for face: float in [-1.,1.]:
					_head(trim,Vector3(x*side,y,.0505*face),Z*face)
		for row: float in [-1.,1.]:
			for j in 3:
				var z := (.18+.2*j)*row
				main.paint(Color("ffe5c4").darkened(.056*j),.41,0.,0.,F.TIMBER)
				main.bevel(run+Vector3(0,.447,z),Vector3(3.644,.085,.18),Basis.IDENTITY,.01)
				for x: float in [.069,2.86]:
					_head(trim,Vector3(x*side,.4895,z),Y)
		var rail := Vector3(0,.367,.594*side)
		main.paint(IRON,.37,.54)
		main.bevel(rail,Vector3(7.17,.075,.097),Basis.IDENTITY,.012)
		main.paint(Color.WHITE,.28,.1,1.41)
		main.box(rail+Z*.049*side,Vector3(7.058,.022,.005))
	main.paint(EDGE,.35,.65)
	main.bevel(Y*1.076,Vector3(7.306,.061,.192),Basis.IDENTITY,.014)
	for x: float in FRAMES:
		main.paint(IRON,.44,.66)
		main.bevel(Vector3(x,.349,0),Vector3(.201,.101,1.092),Basis.IDENTITY,.019)
		main.paint(SHOE,.79)
		main.box(Vector3(x,.401,0),Vector3(.19,.007,1.092))
		for side: float in [-1.,1.]:
			# Steel cheeks rise out of the yoke between the two rows.
			var web := Vector3(x,.681,.065*side)
			main.paint(IRON,.36,.62)
			main.bevel(web,Vector3(.199,.733,.031),Basis.IDENTITY,.008)
			trim.paint(CAP,.29,.67)
			trim.box(web+Z*.016*side,Vector3(.009,.679,.003))
			var pad := Vector3(x,0.,side*.46)
			main.paint(SHOE,.76)
			main.box(pad+Y*.006,Vector3(.335,.014,.253))
			main.paint(EDGE,.46,.62)
			main.bevel(pad+Y*.033,Vector3(.346,.04,.267),Basis.IDENTITY,.009)
			main.paint(IRON,.4,.57)
			main.bevel(pad+Vector3(0,.178,-.072*side),Vector3(.168,.329,.156),Basis(X,-.516*side),.016)
			for stud: float in [-1.,1.]:
				var p := pad+Vector3(stud*.129,.053,side*.049)
				trim.paint(SHOE,.67)
				trim.rod(p,p+Y*.005,.026,-1.,9)
				trim.paint(EDGE,.39,.65)
				trim.rod(p+Y*.005,p+Y*.022,.019,-1.,6)
	body=Batch.near_mesh(main)
	fittings=Batch.near_mesh(trim)

func _head(f:F,p:Vector3,axis:Vector3) -> void:
	if axis.y==0.: p+=axis*.03
	f.paint(SHOE,.55)
	f.rod(p-axis*.001,p+axis*.001,.017,-1.,10)
	f.paint(CAP,.32,.72)
	f.rod(p+axis*.001,p+axis*.004,.014,.012,8)
	f.paint(IRON,.52,.51)
	f.rod(p+axis*.004,p+axis*.005,.005,-1.,6)
