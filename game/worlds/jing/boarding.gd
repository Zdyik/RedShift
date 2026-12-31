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
	var brush:=TextMesh.new()
	brush.font=world.overlay.chinese
	brush.text="云\n舟\n驿"
	brush.font_size=96
	brush.curve_step=1.3
	brush.depth=.016
	var mould := brush.get_mesh_arrays()
	var rect := brush.get_aabb()
	var fit := minf(.335/maxf(.001,rect.size.x),.985/maxf(.001,rect.size.y))
	# A small reverse-cut chop repeats the first character on each face.
	var seal:=TextMesh.new()
	seal.font=brush.font
	seal.text="云"
	seal.font_size=72
	seal.curve_step=1.3
	seal.depth=.0015
	var stamp:=seal.get_mesh_arrays()
	var bounds:=seal.get_aabb()
	var scale_ink:=.064/maxf(.001,maxf(bounds.size.x,bounds.size.y))
	for side:float in [-1.,1.]:
		var face:=centre+Z*side*.055
		f.paint(Street.BRASS,.48,.46)
		for end:float in [-1.,1.]:
			f.box(face+X*end*.252,Vector3(.009,1.24,.004))
			f.box(face+Y*end*.621,Vector3(.51,.009,.004))
			var shoe:=face+X*end*.252+Y*.605
			f.bevel(shoe,Vector3(.051,.199,.012),Basis.IDENTITY,.004)
			f.rod(shoe-Y*.059,shoe-Y*.059+Z*side*.012,.012,.008,8)
			f.rod(shoe+Y*.055,shoe+Y*.055+Z*side*.012,.012,.008,8)
		var turn:=Basis(Y,PI if side<0. else 0.)
		var chop:=face+X*side*.137-Y*.527
		var slant:=turn*Basis(Z,-.046)
		f.paint(Color("b99055"),.62,.24)
		f.bevel(chop,Vector3(.094,.092,.004),slant,.0014)
		f.paint(Color("9d2919"),.79)
		f.bevel(chop+slant.z*.0021,Vector3(.083,.081,.002),slant,.0007)
		var first:=f._pos.size()
		f.paint(Color("e6c890"),.7,.18)
		for i in stamp[Mesh.ARRAY_VERTEX].size():
			var letter:Vector3=(stamp[Mesh.ARRAY_VERTEX][i]-bounds.get_center())*Vector3(scale_ink,scale_ink,1.)
			f._v(chop+slant.z*.0033+slant*letter,slant*stamp[Mesh.ARRAY_NORMAL][i],Vector2(letter.x,letter.y),Vector2(999,999))
		for i:int in stamp[Mesh.ARRAY_INDEX]:f._idx.append(first+i)
		# Seat the dark bronze bases inside the timber and leaf only their
		# upper faces. Both readings join the existing solid tablet mesh.
		var points:PackedVector3Array=mould[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=mould[Mesh.ARRAY_NORMAL]
		var offset:=f._pos.size()
		for i in points.size():
			var pt:=(points[i]-rect.get_center())*Vector3(fit,fit,1.)
			if normals[i].z>.9:
				# Only the dark return takes the heavy copper verdigris.
				# The burnished gold face keeps a warm diffuse component.
				f.paint(Color("ffd894"),.44,.30)
			else:
				f.paint(Color("70432a"),.627,.46)
			f._v(face+Y*.033+Z*side*.006+turn*pt,turn*normals[i],Vector2(pt.x,pt.y),Vector2(999,999))
		for i:int in mould[Mesh.ARRAY_INDEX]: f._idx.append(offset+i)
	f.place(root,"CourierTablet",lamp.mesh.surface_get_material(0),78.,true)
	return root
