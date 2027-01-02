extends RefCounted
## Enamelled iron stands with a lit hood, rain-stained posters and studded rims.
const Batch = preload("batch.gd")
const INK := Color("263534")
const IRON := Color("343338")
const EDGE := Color("ab804d")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BILLS := [
	preload("prints/br_belford.png"), preload("prints/br_cinderwick.png"),
	preload("prints/br_verdant.png"), preload("prints/br_starminster.png"),
	preload("prints/br_capehaven.png"), preload("prints/br_junction.png"),
	preload("prints/br_pines.png"), preload("prints/br_coastal.png")
]
const COUNT := 24
var poster := ShaderMaterial.new()

func _init() -> void:
	poster.shader = preload("letterpress.gdshader")
	for i in BILLS.size():
		poster.set_shader_parameter("sheet%d" % i,BILLS[i])
	poster.set_shader_parameter("paper",preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
	poster.set_shader_parameter("stain",preload("wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))

# Every station has exactly six double-sided boards. Seven is coprime to
# twenty-four, so every bill appears once. Lead with the local destination.
static func bill(city: int, board: int, slot: int) -> int:
	return posmod(city*3+(board*4+slot)*7,COUNT)

func stand(b: Batch, centre: Vector3, yaw: float, city: int, board: int, lit: bool) -> void:
	if not b.palette.has("engraving"):
		b.palette.engraving = poster
		b.palette.meshes.print_face = QuadMesh.new()
	var ax := Basis(Y,yaw)
	var axis := ax.x
	var front := ax.z
	var hub := centre+Y*1.68
	b.solid(centre+Y*1.42,Vector3(2.64,2.84,.31),yaw)
	b.box(hub,Vector3(2.51,2.32,.17),INK,"iron",yaw)
	for side: float in [-1.,1.]:
		var p := centre+axis*1.275*side
		b.rod(p,p+Y*2.95,.065,IRON,"iron")
		for foot in [0.,.14,.39,2.69,2.84]:
			b.part("cylinder",p+Y*(foot+.06),Vector3(.18,.12,.18),EDGE if foot>.18 else IRON,"brass")
		b.part("sphere",p+Y*3.,Vector3.ONE*.179,EDGE,"brass")
		b.box(hub+Y*1.097*side,Vector3(2.65,.054,.27),EDGE,"brass",yaw)
		var rail := hub+front*.093*side
		b.box(rail,Vector3(.069,2.19,.05),EDGE,"brass",yaw)
		for i in 2:
			var q := rail+axis*(i-.5)*1.19
			var id := bill(city,board,i+(0 if side>0 else 2))
			# A backing edge, with one outward-facing print on each side of
			# the stand. Rotate the rear sheet so lettering reads left to right.
			b.part("box",q,Vector3(1.097,2.046,.02),Color("736040"),"paper",ax)
			var frame := Basis(axis*side,Y,front*side)
			b.part("print_face",q+front*side*.011,Vector3(1.097,2.046,1.),
				Color(1.,1.,1.,id/32.),"engraving",frame)
			for c in [-1.,1.]:
				for y in [-1.,1.]:
					b.part("sphere",q+axis*.503*c+Y*.97*y+front*.012*side,Vector3.ONE*.034,EDGE,"brass")
		var lip := hub+front*side*.24+Y*1.205
		b.box(lip,Vector3(2.91,.13,.49),INK,"iron",yaw)
		b.box(lip+front*.229*side-Y*.069,Vector3(2.93,.041,.08),EDGE,"brass",yaw)
		if lit: b.box(lip-Y*.066,Vector3(1.93,.04,.039),Color("f4bc73"),"glow",yaw)
	if lit:
		var lamp := OmniLight3D.new()
		lamp.position = hub+Y*.93+front*.46
		lamp.omni_range = 3.6
		lamp.light_energy = 1.88
		lamp.light_color = Color("ffd193")
		lamp.light_volumetric_fog_energy = .3
		b.root.add_child(lamp)

func forecourt(b: Batch, city: int) -> void:
	for s: float in [-1.,1.]:
		var column := 0 if s<0. else 1
		# Allow a reading distance between the meridian piers and railings.
		var front := Vector3(10.52*s,.12,59.18) if city==3 else Vector3(9.25*s,.12,61.4)
		stand(b,front,-.38*s,city,column,true)
		# Leave both faces accessible. The enamel panels are across the
		# tracks, and the foundry and garden fill the last southern bay.
		stand(b,Vector3(25.2*s,.2,-10.72),0,city,column+2,true)
		stand(b,Vector3(7.6*s,.12,111.2 if city in [1,2] else 106.),PI,city,column+4,false)

func street(b: Batch, city: int, cell: Vector2i) -> void:
	var seed_id := hash(cell)
	if seed_id%3==1:
		# Neighbouring blocks, including diagonals, choose disjoint sets.
		var group := posmod(cell.x+2*cell.y+city,6)
		stand(b,Vector3(-32.92,.12,25.2),PI*.5,city,group,false)
	if cell.y==0 or cell==Vector2i(-1,2): return
	# Two drooping, suspended telegraph lines with porcelain strain insulators.
	var z := -24. if seed_id%2 else 22.
	for side: float in [-1.,1.]:
		var a := Vector3(30.,9.2,z+.46*side)
		var end := a+X*20.
		b.rod(a-X*2.,a+X*2.,.061,IRON,"iron")
		b.rod(end-X*2.,end+X*2.,.061,IRON,"iron")
		for j in 9:
			var p := a.lerp(end,j/8.)
			p.y -= sin(PI*j/8.)*1.78
			if j>0:
				var q := a.lerp(end,(j-1.)/8.)
				q.y -= sin(PI*(j-1.)/8.)*1.78
				b.beam(q,p,.029,.029,IRON,"iron")
			if j==1 or j==7:
				b.part("cylinder",p,Vector3(.135,.22,.135),Color("948572"),"stone")
