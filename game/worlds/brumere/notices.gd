extends RefCounted
## Enamelled iron stands with a lit hood, rain-stained posters and studded rims.
const Batch = preload("batch.gd")
const INK := Color("263534")
const IRON := Color("343338")
const EDGE := Color("ab804d")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var poster := ShaderMaterial.new()

func _init() -> void:
	poster.shader = preload("letterpress.gdshader")
	poster.set_shader_parameter("sheet",preload("broadsides.png"))
	poster.set_shader_parameter("paper",preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))

func stand(b: Batch, centre: Vector3, yaw: float, n: int, lit: bool) -> void:
	b.palette.engraving = poster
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
			var id := posmod(n+i+(0 if side>0 else 2),4)
			b.part("box",q,Vector3(1.097,2.046,.023),Color(1.,1.,1.,id*.25),"engraving",ax)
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
		stand(b,Vector3(9.25*s,.12,61.4),-.38*s,0 if s<0 else 2,true)
		stand(b,Vector3(15.8*s,.2,10.92),0,city+int(s),true)
		stand(b,Vector3(7.6*s,.12,106.),PI,1 if s<0 else 3,false)

func street(b: Batch, cell: Vector2i) -> void:
	var seed_id := hash(cell)
	if seed_id%3==1:
		stand(b,Vector3(-32.92,.12,25.2),PI*.5,seed_id%4,false)
	if cell.y==0: return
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
