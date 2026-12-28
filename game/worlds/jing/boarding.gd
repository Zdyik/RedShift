extends RefCounted
## A courier lantern on the approach to the south gate. The lamp shares
## its paper, tassels, light cycle and wood finish with the city streets.
const Forge = preload("res://scripts/relay_forge.gd")
const Street = preload("settlement_street.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const MARK := Vector3(.83,3.88,0)

static func offset(_world) -> Vector3:
	return Vector3(-5.51,-.18,-5.17)

static func build(world) -> Node3D:
	var root:=StaticBody3D.new()
	root.rotation.y=.45
	var lamp:=MeshInstance3D.new()
	lamp.mesh=world.district.settlements.mesh("s_lamp",0,0)
	lamp.rotation.y=PI*.5
	root.add_child(lamp)
	world.district.add_lamp(root,lamp.transform)
	var foot:=BoxShape3D.new()
	foot.size=Vector3(.39,2.5,.39)
	var owner:=root.create_shape_owner(root)
	root.shape_owner_set_transform(owner,Transform3D(Basis.IDENTITY,Y*1.25))
	root.shape_owner_add_shape(owner,foot)
	var f:=Forge.new()
	var centre:=Vector3(.58,1.33,0)
	f.paint(Street.DARK,.69,0.,0.,1)
	f.bevel(Vector3(.456,2.18,0),Vector3(1.21,.095,.106),Basis.IDENTITY,.012)
	f.bevel(centre,Vector3(.61,1.43,.108),Basis.IDENTITY,.014)
	f.rod(Y*1.78,Vector3(.33,2.168,0),.041,-1.,6)
	f.paint(Street.BRASS,.38,.62)
	for side:float in [-1.,1.]:
		var hook:=Vector3(.58+side*.18,2.09,0)
		f.ring(hook,Z,.065,.012,16,5)
		f.rod(hook-Y*.075,hook+Y*.096,.008,-1.,8)
		f.bevel(Vector3(.456+side*.56,2.18,0),Vector3(.051,.106,.117),Basis.IDENTITY,.009)
		for end:float in [-1.,1.]:
			var pin:=centre+X*side*.263+Y*end*.661
			f.rod(pin-Z*.063,pin+Z*.063,.013,-1.,9)
	# Brass-inlaid edges and a small vermilion seal on both faces.
	for side:float in [-1.,1.]:
		var face:=centre+Z*side*.055
		f.paint(Street.BRASS,.48,.46)
		for end:float in [-1.,1.]:
			f.box(face+X*end*.252,Vector3(.009,1.24,.004))
			f.box(face+Y*end*.621,Vector3(.51,.009,.004))
		f.paint(Street.RED,.76)
		f.box(face+X*side*.137-Y*.527,Vector3(.085,.083,.006))
		var brush:=Label3D.new()
		brush.font=world.overlay.chinese
		brush.text="云\n舟\n驿"
		brush.font_size=112
		brush.line_spacing=1
		brush.pixel_size=.00293
		brush.modulate=Color("ffdf98")
		brush.outline_size=0
		brush.shaded=true
		brush.rotation.y=PI if side<0. else 0.
		brush.position=face+Y*.033+Z*side*.004
		brush.visibility_range_end=48.
		root.add_child(brush)
	f.place(root,"CourierTablet",lamp.mesh.surface_get_material(0),78.,true)
	return root
