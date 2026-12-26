extends RefCounted
const Plan = preload("res://scripts/vesper/plan.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Access = preload("res://scripts/vesper/access.gd")
const Portal = preload("res://scripts/vesper/portal.gd")
const INK := Color("1f2934")
const IRON := Color("697887")
const BOARD_COLORS := [Color("ff393c"),Color("49fcff"),Color("ed5fda"),Color("ffc33d")]
var towers := preload("res://scripts/vesper/architecture.gd").new()
var shops := preload("res://scripts/vesper/street.gd").new()
var squares := preload("res://scripts/vesper/squares.gd").new()
var avenue := preload("res://scripts/vesper/avenue.gd").new()
var deck := ShaderMaterial.new()
var poster := ShaderMaterial.new()
var palette := {}

func _init() -> void:
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://shaders/vesper/luminous.gdshader")
	var shell := ShaderMaterial.new()
	shell.shader = preload("res://shaders/vesper/hardscape.gdshader")
	shell.set_shader_parameter("grain",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	shell.set_shader_parameter("coat",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	shell.set_shader_parameter("rust",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	shell.set_shader_parameter("timber",preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))
	palette = {"glow":glow, "shell":shell, "cube":BoxMesh.new(), "shapes":{}}
	deck.shader = preload("res://shaders/vesper/pavement.gdshader")
	deck.set_shader_parameter("tar", preload("res://assets/surfaces/asphalt_01_diff_1k.jpg"))
	deck.set_shader_parameter("grit", preload("res://assets/surfaces/asphalt_01_nor_gl_1k.jpg"))
	deck.set_shader_parameter("cement", preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
	deck.set_shader_parameter("stone", preload("res://assets/surfaces/concrete_floor_nor_gl_1k.jpg"))
	deck.set_shader_parameter("binder",preload("res://assets/surfaces/asphalt_01_rough_1k.jpg"))
	deck.set_shader_parameter("cast_rough",preload("res://assets/surfaces/concrete_floor_rough_1k.jpg"))
	deck.set_shader_parameter("alloy",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	poster.shader = preload("res://shaders/vesper/skyboard.gdshader")
	poster.set_shader_parameter("atlas", preload("res://assets/vesper/skyboards.png"))

func build(cell: Vector2i, lod: int, transit: Node3D) -> Node3D:
	var b := Batch.new(palette)
	var district := Plan.district(cell)
	b.root.name = "Block_%d_%d_%d" % [cell.x,cell.y,lod]
	var slab := Plan.BLOCK-16.
	var pigment := Color(Plan.INK[district],.5 if Plan.square(cell) else 1.)
	b.box(Plan.CENTRE-Vector3.UP*.25,Vector3(Plan.BLOCK,.5,Plan.BLOCK),pigment,deck)
	b.box(Plan.CENTRE+Vector3.UP*.05,Vector3(slab,.14,slab),pigment,deck)
	if lod == 0:
		b.solid(Plan.CENTRE+Vector3.UP*.01,Vector3(slab,.22,slab))
	if Plan.square(cell):
		squares.build(b,cell,district,lod)
	else:
		var open := Access.public_corner(cell)
		var upper := Batch.new(palette) if open >= 0 and lod == 0 else null
		towers.build(b,cell,district,lod,upper)
		if lod < 2: _screens(b,cell,district,lod,upper,open)
		if upper:
			upper.root.name = "Crown"
			b.root.add_child(upper.finish(true))
			var door := Portal.new()
			door.build(palette,cell,open)
			b.root.add_child(door)
		shops.build(b,cell,district,lod)
		if lod == 0:
			for i in 4:
				if i != open:
					b.solid(Access.centre(i)+Vector3.UP*4.5,Vector3(Plan.LOT,9.,Plan.LOT))
	transit.build(b,cell,district,lod)
	avenue.build(b,cell,district,lod)
	if lod < 2: _edge(b,cell)
	return b.finish(lod == 0)

func _screens(b, c: Vector2i, district: int, lod: int, upper, open: int) -> void:
	var anchor: Vector2i = Plan.STOPS[district]
	var id := hash(c)
	for side in 4:
		var key := hash(Vector2i(id,side))
		var yaw := side * PI * .5
		var axes := Basis(Vector3.UP,yaw)
		var x := -43.5 if (key & 8) else 43.5
		var at := Plan.CENTRE + axes * Vector3(x,0.,Plan.MID-11.7)
		if c == anchor + Vector2i(-1,0) and side == 1:
			_board(upper if upper and open==1 else b,Vector3(Plan.BLOCK-11.,21.3,24.),yaw-.27,12.,district%4,lod)
		elif c == anchor + Vector2i(-1,-1) and side == 0:
			_board(upper if upper and open==3 else b,Vector3(Plan.BLOCK-12.3,27.,Plan.BLOCK-12.3),PI*.25,16.,(district+2)%4,lod)
		elif c == anchor + Vector2i(-1,-1) and side == 1:
			continue
		elif key % 10 < (5 if district in [0,3] else 2):
			var w := 11. + float((key>>6)%9)
			var corner := int(at.x>Plan.MID)+2*int(at.z>Plan.MID)
			_board(upper if upper and open==corner else b,at+Vector3.UP*(w+10.),yaw,w,(key>>4)%4,lod)

func _board(b, at: Vector3, yaw: float, w: float, index: int, lod: int) -> void:
	var axes := Basis(Vector3.UP,yaw)
	var tint: Color = BOARD_COLORS[index]
	b.box(at,Vector3(w+.67,w*2.+.7,.74),INK,null,yaw)
	b.box(at+axes.z*.39,Vector3(w,w*2.,.1),Color(1.,1.,1.,index/3.),poster,yaw)
	if lod == 0:
		for side: float in [-1.,1.]:
			var edge := at+axes.x*(w*.5+.24)*side
			b.box(edge+axes.z*.39,Vector3(.07,w*2.,.07),tint,b.glow,yaw)
			for i in 5:
				var support := at+axes.y*(i-2)*w*.46+axes.x*(w*.31*side)
				b.box(support-axes.z*4.,Vector3(.44,.46,8.),IRON,null,yaw)
				b.beam(support-axes.y*2.,support-axes.z*4.,.25,.25,INK)

func _edge(b, c: Vector2i) -> void:
	# The last avenue faces the breakwater. Leave the central routes open.
	for side in 4:
		var outward := Vector2i(0,1)
		match side:
			1: outward = Vector2i(1,0)
			2: outward = Vector2i(0,-1)
			3: outward = Vector2i(-1,0)
		if Plan.valid(c+outward): continue
		var yaw := side*PI*.5
		var axis := Basis(Vector3.UP,yaw)
		var at := Plan.CENTRE+axis.z*(Plan.MID-.5)
		b.box(at-Vector3.UP,Vector3(Plan.BLOCK,10.,1.),IRON,null,yaw)
		b.solid(at+Vector3.UP*3.,Vector3(Plan.BLOCK,6.,1.) if side%2==0 else Vector3(1.,6.,Plan.BLOCK))
		b.box(at+Vector3.UP*3.7,Vector3(Plan.BLOCK,.18,1.1),Color("ff641a"),b.glow,yaw)
		for i in int(Plan.BLOCK/8.):
			b.box(at+Vector3.UP*1.8+axis.x*(i*8.-Plan.MID+4.),Vector3(1.2,3.6,1.3),INK,null,yaw)
