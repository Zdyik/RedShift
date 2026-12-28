extends RefCounted
## Patterns are shared across the station, including all four faces of the clock.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static func roofs(stock: Dictionary) -> void:
	if stock.has("tower_slate"): return
	var slate := ShaderMaterial.new()
	slate.shader = preload("tower_slate.gdshader")
	slate.set_shader_parameter("mineral",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	stock.tower_slate = slate
	# Flared sprockets at the eaves, a lead roll at the change of pitch,
	# and an upper cap that seats the spindle of the weather finial.
	var f := Forge.new()
	f.turned(Vector3.ZERO,[
		Vector2(0,0),Vector2(.516,0),Vector2(.528,.008),Vector2(.527,.019),
		Vector2(.49,.036),Vector2(.453,.064),Vector2(.419,.1),Vector2(.372,.18),
		Vector2(.277,.371),Vector2(.271,.385),Vector2(.284,.387),Vector2(.283,.403),
		Vector2(.265,.411),Vector2(.239,.442),Vector2(.186,.52),Vector2(.134,.62),
		Vector2(.076,.774),Vector2(.046,.88),Vector2(.041,.892),Vector2(.051,.896),
		Vector2(.05,.913),Vector2(.032,.921),Vector2(.019,.976),Vector2(0,1.)],32)
	stock.meshes.tower_roof = f.mesh()
	stock.meshes.oxeye = _oxeye()

static func _oxeye() -> ArrayMesh:
	# Hooded attic vent. The tapered sleeve passes through the roof slope,
	# with the blades recessed behind a rolled zinc surround.
	var f := Forge.new()
	f.paint(Color("47645e").srgb_to_linear())
	f.rod(-Z*1.85,-Z*.14,.76,.95,20)
	f.paint(Color("141c20").srgb_to_linear())
	f.rod(-Z*.15,Z*.01,.86,.82,20)
	f.paint(Color("b58c5c").srgb_to_linear())
	f.ring(Vector3.ZERO,Z,.83,.099,24,6)
	f.ring(-Z*.13,Z,.98,.09,14,6,PI,TAU)
	f.bevel(-Y*.91-Z*.29,Vector3(1.65,.14,1.13),Basis.IDENTITY,.04)
	f.paint(Color("708077").srgb_to_linear())
	for i in range(-2,3):
		var y := i*.245
		f.box(Y*y+Z*.086,Vector3(2.*sqrt(.55-y*y),.085,.16),Basis(X,.39))
	f.rod(Y*.92-Z*.12,Y*1.33-Z*.12,.16,.022,8)
	return f.mesh()

static func spandrel() -> ArrayMesh:
	# One quarter of the dial frame, in metres, centred on the clock arbor.
	# Leave openings through the quatrefoil to reveal the backing brick.
	var f := Forge.new()
	var centre := Vector3(5.94,5.94,.31)
	f.paint(Color("47655f").srgb_to_linear())
	f.ring(Vector3.ZERO,Z,7.33,.125,15,6,PI,1.5*PI)
	f.box(Vector3(6.89,4.79,0),Vector3(.15,4.29,.32))
	f.box(Vector3(4.79,6.89,0),Vector3(4.29,.15,.32))
	f.rod(centre-Z*.53,centre-Z*.09,.35,.25,12)
	f.paint(Color("c19b66").srgb_to_linear())
	f.ring(centre-Z*.14,Z,.91,.082,20,6)
	for i in 4:
		var j := Basis(Z,i*PI*.5)
		f.ring(centre+j.y*.469,Z,.328,.069,12,5)
		f.rod(centre+j.y*.66+j.x*.66-Z*.12,centre+j.y*.91+j.x*.91-Z*.12,.13,.042,6)
	f.ball(centre,Vector3(.236,.236,.19),10,5)
	return f.mesh()

static func frieze() -> ArrayMesh:
	# The projecting ledge bears on paired console blocks above a recessed
	# metal frieze. Separate coping stones leave real shadow gaps.
	var f := Forge.new()
	f.paint(Color("58615c").srgb_to_linear())
	f.box(-Z*.53,Vector3(15.83,.65,.64))
	for i in range(-5,6):
		var p := X*i*1.46
		f.paint(Color("b4a48e").darkened(.034*((i+5)*7%4)).srgb_to_linear())
		f.bevel(p+Y*.365+Z*.023,Vector3(1.445,.19,.69),Basis.IDENTITY,.037)
		for s: float in [-1.,1.]:
			var foot := p+X*s*.39
			f.box(foot+Y*.17-Z*.02,Vector3(.255,.24,.58))
			f.box(foot-Y*.088-Z*.156,Vector3(.202,.43,.32),Basis(X,.37))
		f.paint(Color("bc8758").srgb_to_linear())
		f.ball(p-Z*.21,Vector3(.116,.116,.101),8,4)
	return f.mesh()
