extends RefCounted
## One sculptural roof per neighbourhood. Build the six designs lazily,
## then share the meshes and their generated LODs between city blocks.
const Forge := preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := Color("1f2a38")
const INOX := Color("96a0a9")
const BRASS := Color("be7c40")
const IVORY := Color("e1d7c6")
const GLASS := Color("275267")
const SCARLET := Color("fd312e")
const NICKEL := Color("b7bab6")
const PATINA := Color("58706e")
const MARKER := .69
var _cache := {}
var _finish := ShaderMaterial.new()

func _init() -> void:
	_finish.shader = preload("res://shaders/vesper/tower_crown.gdshader")
	preload("res://scripts/finish_detail.gd").bind(_finish)
	_finish.set_shader_parameter("metal_n",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	_finish.set_shader_parameter("metal_r",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	_finish.set_shader_parameter("suites",preload("res://assets/vesper/facades/ribbons.png"))
	_finish.set_shader_parameter("skyline",preload("res://assets/exterior/city.png"))

func place(parent: Node3D, at: Vector3, style: int, angle: float) -> void:
	if not _cache.has(style):
		var f := Forge.new()
		f.paint(INK,.35,.58)
		f.rod(-Y*.24,Y*2.5,18.7,17.4,24)
		f.paint(INOX,.31,.67)
		f.rod(Y*1.7,Y*2.14,18.3,18.4,24,false)
		match style:
			0: _exchange(f)
			1: _foundry(f)
			2: _spire(f)
			3: _stage(f)
			4: _garden(f)
			5: _lantern(f)
		_cache[style] = f.mesh()
	var node := MeshInstance3D.new()
	node.mesh = _cache[style]
	node.material_override = _finish
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.rotation.y = angle
	parent.add_child(node)

# Split observation wheel above the market. The receding top and bottom
# lips frame an inset panoramic window. Ribs land on the radio mast.
func _exchange(f: Forge) -> void:
	f.paint(INOX,.34,.64)
	f.rod(Y*2.,Y*33.,8.4,3.,18)
	f.paint(INK,.27,.6)
	f.turned(Vector3.ZERO,[Vector2(7.,12.),Vector2(16.,15.),Vector2(25.,20.),Vector2(26.,22.)],28)
	f.rod(Y*22.,Y*29.,24.2,22.1,28)
	f.rod(Y*28.,Y*32.,24.,13.,28)
	f.paint(NICKEL,.34,.72)
	f.ring(Y*21.6,Y,26.,.44,32,6)
	f.ring(Y*28.1,Y,23.92,.26,32,5)
	f.paint(GLASS,.19,.12,.77,Forge.GLASS)
	f.rod(Y*22.,Y*28.,24.3,22.6,28,false)
	for i in 14:
		var arm := X.rotated(Y,TAU*i/14.)
		f.paint(INOX,.27,.56)
		f.rod(arm*15.+Y*2.,arm*23.7+Y*20.,.97,.43,6)
		f.rod(arm*24.9+Y*21.,arm*22.8+Y*28.,.44,.35,6)
		f.rod(arm*19.+Y*30.,arm*2.+Y*43.,.57,.14,6)
		f.paint(INK,.44,.53)
		f.rod(arm*16.2+Y*3.,arm*24.3+Y*19.,.154,.154,5)
	f.paint(INOX,.33,.66)
	f.rod(Y*31.,Y*44.,6.,2.3,12)
	f.rod(Y*44.,Y*68.,1.16,.18,10)
	f.ring(Y*44.,Y,2.2,.38,14,5)
	f.paint(SCARLET,.35,.03,MARKER)
	f.ball(Y*68.,Vector3.ONE*.62,8,5)

# A pair of induced-draught towers. The inner lining curls back into each
# throat so the service catwalk and turbine opening are visible from above.
func _foundry(f: Forge) -> void:
	for i in 2:
		var at := X*(12.8-25.6*i)
		var tall := 24.+13.*i
		var wall := [Vector2(11.7,2.),Vector2(8.,tall*.46),Vector2(6.4,tall*.78),
				Vector2(6.6,tall*.9),Vector2(7.8,tall)]
		f.paint(BRASS,.47,.38,.0,Forge.WELD)
		f.turned(at,wall,20)
		f.paint(INK,.58,.19)
		f.turned(at,wall,20,Basis.IDENTITY,true)
		f.rod(at+Y*1.9,at+Y*3.2,12.,11.8,20)
		f.rod(at+Y*(tall-8.),at+Y*(tall-7.9),6.3,6.2,20)
		f.ring(at+Y*tall,Y,7.64,.84,24,7)
		f.paint(INOX,.42,.62)
		f.ring(at+Y*(tall-1.4),Y,7.6,.36,24,5)
		f.ring(at+Y*(tall-7.1),Y,5.44,.81,20,6)
		for j in 2:
			f.paint(INK,.37,.64)
			f.ring(at+Y*(tall*(.44+.3*j)),Y,8.66-1.43*j,.39,18,5)
			f.paint(BRASS,.45,.59)
			f.ring(at+Y*(tall*(.44+.3*j)-.42),Y,8.59-1.43*j,.18,18,5)
		for j in 10:
			var axis := X.rotated(Y,j*TAU/10.)
			f.paint(INK,.35,.62)
			f.rod(at+axis*11.82+Y*2.,at+axis*6.6+Y*(tall*.78),.57,.25,6)
		for j in 3:
			var side := at+Z*(15.+1.3*j)+X*((j-1.)*4.2)
			var upper := side+Y*(tall-8.+j*4.)
			f.paint(INOX,.33,.75)
			f.rod(side,upper,1.71,.97,10)
			f.paint(INK,.38,.35)
			f.rod(upper-Y*3.,upper,1.38,1.38,10)
			f.paint(INOX,.39,.65)
			f.rod(upper-Y*.64,upper-Y*.12,1.47,1.47,10,false)
			if j==2:
				f.paint(SCARLET,.35,.03,MARKER)
				f.ball(upper+Y*.14,Vector3(.34,.22,.34),8,5)

# Bundled ceramic sails tighten around the needle as they climb.
func _spire(f: Forge) -> void:
	f.paint(GLASS,.16,.17,.62,Forge.GLASS)
	f.rod(Y*2.,Y*53.,9.,1.4,12)
	f.paint(INOX,.22,.75)
	f.rod(Y*52.,Y*92.,1.26,.23,10)
	for i in 6:
		var a := TAU*i/6.
		var h := 53.+(i%3)*9.
		var lo := X.rotated(Y,a)*16.5+Y*2.
		for j in 5:
			var t := (j+1.)*.2
			var axis := X.rotated(Y,a+t*1.82)
			var next := axis*(17.2*(1.-t*t)+.55)+Y*(2.+h*t)
			f.paint(IVORY,.26,.08)
			f.rod(lo-Y*.32,next+Y*.22,3.9-t*2.6,3.46-t*2.89,7)
			f.paint(INOX,.37,.61)
			var seam := axis*(3.25-t*2.6)
			f.rod(lo+seam,next+seam,.31,.24,6)
			lo = next
	f.paint(SCARLET,.35,.03,MARKER)
	f.ball(Y*92.,Vector3.ONE*.77,8,5)

# Two split, inclined hoops cradle the suspended nightclub lens.
func _stage(f: Forge) -> void:
	var centre := Y*22.
	for side: float in [-1.,1.]:
		var axis := (Z+Y*side*.45).normalized()
		var pivot := centre+Z*side*7.
		f.paint(INK,.21,.54)
		f.ring(pivot,axis,20.,2.6,32,7)
		f.paint(NICKEL,.33,.69)
		f.ring(pivot+axis*side*2.48,axis,20.,.58,36,6)
		for dx: float in [-1.,1.]:
			f.paint(INOX,.28,.67)
			f.rod(X*dx*14.+Z*side*10.,pivot+X*dx*20.,1.76,.6,8)
			f.rod(pivot+X*dx*20.,centre+X*dx*10.,.84,.65,8)
	f.paint(GLASS,.16,.12,.34,Forge.GLASS)
	f.ball(centre,Vector3(11.8,9.,11.8),24,12)
	f.paint(INK,.36,.51)
	for i in range(-2,3):
		f.ring(centre+Y*i*2.42,Y,11.9*sqrt(1.-.072*i*i),.24,24,5)

# A greenhouse on the roof, surrounded by three asymmetrical collectors.
func _garden(f: Forge) -> void:
	f.paint(GLASS,.17,.12,.56,Forge.GLASS)
	f.ball(Y*2.55,Vector3(17.6,12.,17.6),24,12)
	for i in 3:
		var radial := X.rotated(Y,i*TAU/3.)
		var axis := (Y+radial*.33).normalized()
		var hub := radial*14.+Y*(19.+i*7.)
		var turn := Basis(Quaternion(Y,axis))
		f.paint(IVORY,.31,.16)
		f.rod(radial*10.+Y*2.,hub,1.69,.87,10)
		f.turned(hub,[Vector2(.85,-3.),Vector2(3.,-.77),Vector2(9.,.61),Vector2(13.,3.24)],18,turn)
		f.paint(GLASS,.2,.15,.56,Forge.GLASS)
		f.turned(hub,[Vector2(.1,-1.),Vector2(9.,.62),Vector2(13.,3.24)],18,turn,true)
		f.paint(PATINA,.43,.55)
		f.ring(hub+axis*3.24,axis,13.,.34,24,5)
		f.ring(hub-axis*.6,axis,3.,.51,14,5)
		for j in 6:
			var edge := hub+turn*(X.rotated(Y,j*TAU/6.)*13.+Y*3.24)
			f.paint(INOX,.23,.4)
			f.rod(hub-axis*2.,edge,.31,.16,6)
		for j in 3:
			var stem := X.rotated(Y,(i*3+j)*TAU/9.)
			var last := stem*17.95+Y*2.5
			for k in 5:
				var a := (k+1.)*PI*.1
				var next := stem*18.05*cos(a)+Y*(2.5+12.56*sin(a))
				f.rod(last,next,.31,.29,6)
				last = next

# Three diminishing, double-sided tile roofs. The ridge lines kick up
# beyond the rafters, leaving a band of warm glass between the eaves.
func _lantern(f: Forge) -> void:
	for i in 3:
		var centre := Y*(2.25+i*10.2)
		var r := 24.-i*5.
		f.paint(Color("64584a"),.26,.11,.62,Forge.GLASS)
		f.rod(centre,centre+Y*7.,r*.54,r*.54,8)
		var roof := [Vector2(r,7.),Vector2(r*.86,6.6),Vector2(r*.51,8.7),Vector2(r*.24,12.)]
		f.paint(Color("27413e"),.39,.29)
		f.turned(centre,roof,8)
		f.turned(centre,roof,8,Basis.IDENTITY,true)
		for j in 8:
			var axis := X.rotated(Y,j*TAU/8.)
			var post := centre+axis*r*.58
			var tip := centre+axis*(r+1.6)+Y*8.47
			var joint := centre+axis*r*.84+Y*6.72
			f.paint(BRASS,.27,.75)
			f.rod(post,post+Y*8.,.64,.56,7)
			f.rod(joint,tip,.49,.22,6)
			f.rod(joint,centre+axis*r*.21+Y*12.,.57,.36,6)
			f.paint(PATINA,.43,.55)
			f.rod(joint-Y*.38,centre+axis.rotated(Y,TAU/8.)*r*.84+Y*6.34,.23,.23,6)
			f.rod(tip,tip-Y*.58,.084,.11,6)
			f.paint(BRASS,.43,.64)
			f.ball(tip-Y*1.31,Vector3(.46,.89,.46),7,5)
	f.paint(BRASS,.35,.6)
	f.rod(Y*34.,Y*45.,3.8,.2,10)
	f.paint(BRASS,.31,.71)
	f.ball(Y*45.,Vector3.ONE*.74,8,5)
