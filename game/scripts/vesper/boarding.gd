extends RefCounted
## Curbside skyport reader. The letter faces use the same backlit channel
## stock as the market signs. The cabinet sits beyond the wet gutter.
const Type = preload("typecase.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := Color("101e29")
const STEEL := Color("687982")
const ICE := Color("6be9ec")
const GOLD := Color("ff9146")
const MARK := Vector3(0,2.83,0)

static func offset(_world) -> Vector3:
	return Vector3(5.96,.117,-4.81)

static func build(_world) -> Node3D:
	var root:=StaticBody3D.new()
	root.rotation.y=-1.19
	var body:=BoxShape3D.new()
	body.size=Vector3(1.32,2.62,.29)
	var owner:=root.create_shape_owner(root)
	root.shape_owner_set_transform(owner,Transform3D(Basis.IDENTITY,Y*1.31))
	root.shape_owner_add_shape(owner,body)
	var f:=Forge.new()
	f.paint(INK,.31,.41)
	f.bevel(Y*1.44,Vector3(1.28,2.334,.216),Basis.IDENTITY,.045)
	f.bevel(Y*.053,Vector3(1.39,.128,.47),Basis.IDENTITY,.025)
	f.bevel(Y*2.634+Z*.055,Vector3(1.48,.066,.53),Basis.IDENTITY,.019)
	for side:float in [-1.,1.]:
		f.paint(STEEL,.32,.78)
		f.bevel(X*.64*side+Y*1.34,Vector3(.087,2.55,.274))
		f.bevel(X*.627*side+Y*.183,Vector3(.129,.159,.346))
		f.paint(GOLD,.32,.25,1.65)
		f.box(X*.661*side+Y*2.326+Z*.138,Vector3(.013,.437,.008))
		f.paint(Color("9aa3a1"),.37,.8)
		for edge:float in [-1.,1.]:
			var bolt:=X*.512*side+Z*.165*edge+Y*.112
			f.rod(bolt,bolt+Y*.02,.032,-1.,6)
	# Side vents, removable access panel and an inset pass reader.
	f.paint(Color("273b44"),.37,.54)
	f.bevel(Y*.622+Z*.123,Vector3(1.089,.562,.051))
	f.paint(INK,.29,.31)
	for j in 8:
		f.box(Vector3(-.218,.464+j*.038,.151),Vector3(.422,.017,.011))
	f.bevel(Vector3(.29,.634,.174),Vector3(.32,.434,.083))
	f.paint(ICE,.23,.13,2.)
	f.box(Vector3(.29,.787,.218),Vector3(.195,.014,.008))
	for j in 3:f.ring(Vector3(.253,.601,.218),Z,.046+j*.023,.006,12,5,-.8,.8)
	f.paint(Color("10404c"),.27,.31,.37)
	f.bevel(Vector3(0,1.781,.111),Vector3(1.11,1.589,.038))
	f.paint(GOLD,.39,.22,2.2)
	f.box(Vector3(0,2.071,.137),Vector3(1.004,.014,.012))
	f.paint(ICE,.37,.15,1.85)
	f.rod(Vector3(-.41,1.242,.139),Vector3(.41,1.242,.139),.009,-1.,7)
	for j in 4:
		var dot:=Vector3(-.41+j*.273,1.242,.141)
		f.ring(dot,Z,.037,.011,14,5)
	f.paint(Color("fff5d8"),.35,.1,2.9)
	f.box(Vector3(0,2.598,.216),Vector3(1.245,.018,.047))
	f.place(root,"MarketReader",Mats.sm("relay_prop"),84.,true)
	Type.raised(root,"07",Type.BOLD,Vector3(-.33,2.322,.13),0.,Vector2(.32,.339),.019,GOLD,2.1)
	Type.raised(root,"SKYPORT",Type.CIVIC,Vector3(.188,2.313,.13),0.,Vector2(.61,.16),.018,Type.PORCELAIN,.61)
	Type.raised(root,"KESTREL",Type.BOLD,Vector3(0,1.819,.13),0.,Vector2(1.,.28),.018,Color("fff6e0"),2.1)
	Type.raised(root,"NACRE     LINE 07",Type.ADDRESS,Vector3(0,1.534,.13),0.,Vector2(.945,.082),.012,Type.NICKEL,.28)
	return root
