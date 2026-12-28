extends Node3D
## The door frame is part of the near block, even when the building is empty.
## Local +Z is the street. Walk straight through the sliding doors into -Z.
const Access = preload("res://scripts/vesper/access.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Works = preload("res://scripts/relay_works.gd")
const STEEL := Color("344457")
const TRIM := Color("9d8465")
const INSET := Color("12212c")
static var _veneer: ArrayMesh
var leaves: Array[Node3D] = []
var travel := 0.

func build(palette: Dictionary, cell: Vector2i, corner: int) -> void:
	name = "Portal"
	transform = Access.entry(cell,corner)
	var b := Batch.new(palette)
	b.exposure = .41
	var accent: Color = Plan.INK[Plan.district(cell)]
	var width := Access.WIDTH
	var half := Access.DEPTH
	var wing := half-Access.DOOR
	var top := 9.-Access.BASE
	_wall(b,Vector3(0,top-.09,-half),Vector3(width,.18,width))
	_wall(b,Vector3(0,top*.5,-width+.15),Vector3(width,top,.3))
	_wall(b,Vector3(0,(top+Access.HEIGHT)*.5,-.15),Vector3(Access.DOOR*2,top-Access.HEIGHT,.3))
	for s: float in [-1.,1.]:
		_wall(b,Vector3((half-.15)*s,top*.5,-half),Vector3(.3,top,width-.6))
		_wall(b,Vector3((half-wing*.5)*s,top*.5,-.15),Vector3(wing,top,.3))
		var leaf := Batch.new(palette)
		leaf.exposure = .26
		var x := s*Access.DOOR*.5
		leaf.box(Vector3(x,1.62,0),Vector3(1.6,3.24,.11),INSET)
		leaf.solid(Vector3(x,1.62,0),Vector3(1.6,3.24,.11))
		if not _veneer: _veneer = _leaf_finish()
		var panel := MeshInstance3D.new()
		panel.mesh = _veneer
		panel.position.x = x
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaf.root.add_child(panel)
		for f: float in [-1.,1.]:
			var face := f*.089
			for n in 3:
				leaf.box(Vector3(x,1.43+n*.053,face),Vector3(1.22,.021,.012),accent if n == 0 else TRIM,leaf.glow if n == 0 else null)
			leaf.box(Vector3(.105*s,1.63,face),Vector3(.024,3.11,.015),accent,leaf.glow)
			for d: float in [-1.,1.]:
				var tip := Vector3(s*.90,1.94,face)
				leaf.beam(tip,tip+Vector3(-s*.14,d*.11,0.),.021,.022,accent,leaf.glow)
		leaf.root.position.z = -.41
		leaves.append(leaf.finish(true))
		add_child(leaf.root)
	add_child(b.finish(true))

## Double-sided skin fits inside the 110 mm recess in front of the slab.
## Travelling leaves use the same mesh and the original collision shapes.
static func _leaf_finish() -> ArrayMesh:
	var f := Forge.new()
	for turn: float in [0., PI]:
		f.at = Transform3D(Basis(Vector3.UP,turn),Vector3.ZERO)
		f.paint(Color("4d6068"),.36,.52)
		f.bevel(Vector3(0,.84,.065),Vector3(1.246,1.042,.024))
		f.bevel(Vector3(0,2.91,.065),Vector3(1.246,.542,.024))
		f.paint(Color("092736"),.14,.57)
		f.bevel(Vector3(0,2.085,.061),Vector3(1.221,.979,.018))
		f.paint(Color("ba884e"),.31,.61)
		f.bevel(Vector3(0,.157,.067),Vector3(1.48,.219,.029))
		for y: float in [1.603,2.56]:
			f.box(Vector3(0,y,.077),Vector3(1.23,.018,.014))
		for n in 11:
			f.box(Vector3((n-5)*.087,2.352,.073),Vector3(.034,.097,.005),Basis(Vector3.BACK,-.49))
		for side: float in [-1.,1.]:
			f.paint(Color("80949c"),.29,.72)
			f.bevel(Vector3(.693*side,1.742,.065),Vector3(.11,2.884,.032))
			f.bevel(Vector3(.615*side,2.087,.074),Vector3(.023,.98,.018))
			for y: float in [.39,1.302,2.695,3.119]:
				var stud := Vector3(side*.563,y,.078)
				f.rod(stud,stud+Vector3.BACK*.013,.023,.019,8)
				f.paint(INSET,.49,.36)
				f.rod(stud,stud+Vector3.BACK*.014,.008,.008,6)
				f.paint(Color("80949c"),.29,.72)
		f.paint(INSET,.39,.44)
		for n in 5:
			f.bevel(Vector3(0,.51+.046*n,.079),Vector3(.99,.023,.019))
		f.bevel(Vector3(0,2.907,.079),Vector3(.93,.148,.024))
		f.paint(Color("ffb45f"),.32,.13,.82)
		for n in 7:
			f.box(Vector3((n-3)*.121,2.907,.093),Vector3(.094,.024,.008))
	var mesh := f.mesh()
	var lamps := []
	for s: float in [-1.,1.]:
		lamps.append([Vector3(.0,2.6,s*.97),3.4,Color("f7dec0"),1.6])
	mesh.surface_set_material(0,Works.lit(lamps,{"wear":.34,"grime":.25}))
	return mesh

func _wall(b, at: Vector3, size: Vector3) -> void:
	b.box(at,size,STEEL)
	b.solid(at,size)

func slide(open: bool, dt: float) -> void:
	travel = move_toward(travel,1. if open else 0.,dt*1.9)
	var gap := smoothstep(0.,1.,travel)*1.69
	leaves[0].position.x = -gap
	leaves[1].position.x = gap
