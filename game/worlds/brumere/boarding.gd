extends RefCounted
## The connecting service shares the station porters' parcel trolley.
const Batch = preload("batch.gd")
const Goods = preload("goods.gd")
const Type = preload("rail_type.gd")
const INK := Color("132f30")
const GOLD := Color("cc9955")
const PAPER := Color("f8e4bc")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const MARK := Vector3(0,2.21,0)

static func offset(world) -> Vector3:
	if world.stop==5:
		# The centre of the bracketed landing is 6 m east and 1.87 m
		# outboard of the spawn. SurfacePort applies the arrival yaw.
		var fix := Vector3(6.,-.386,1.87)
		if "rapids" in OS.get_cmdline_user_args(): fix=Vector3(6.3,-.44,-.135)
		return fix.rotated(Y,-deg_to_rad(world.walker.yaw))
	# The first five stops have a 12 cm raised stone apron.
	return Vector3(4.32,-.33 if world.stop<5 else -.45,-6.25)

static func build(world) -> Node3D:
	var b:=Batch.new(world.district.palette)
	b.limit=89.
	Goods.trolley(b,Vector3.ZERO,mini(4,world.stop))
	# Iron uprights fasten to the rear edge of the bed. A double-sided
	# enamel headboard identifies the service from both sides of the square.
	var centre:=Vector3(0,1.83,-.426)
	for side:float in [-1.,1.]:
		var foot:=X*side*.897-Z*.458
		b.rod(foot+Y*.47,foot+Y*2.21,.029,INK,"iron")
		for h:float in [.53,1.54,2.106]:
			b.rod(foot+Y*(h-.021),foot+Y*(h+.021),.046,GOLD,"brass")
		b.part("sphere",foot+Y*2.235,Vector3.ONE*.078,GOLD,"brass")
		b.rod(foot+Y*1.155,centre+X*side*.568-Y*.292,.018,INK,"iron")
	b.box(centre,Vector3(2.04,.597,.095),GOLD,"brass")
	b.box(centre,Vector3(2.009,.564,.106),INK,"enamel")
	for facing:float in [0.,PI]:
		var turn:=Basis(Y,facing)
		var face:=centre+turn.z*.053
		Type.border(b,face,turn,1.998,.56)
		Type.cast(b,face+.061*Y,turn,"KESTREL",Type.ROMAN,1.55,.208,.013,PAPER)
		Type.cast(b,face-.134*Y,turn,"AIR  EXPRESS",Type.BOOK,1.51,.093,.009,Type.OLD_GOLD)
		for s:float in [-1.,1.]:
			b.box(face-.123*Y+X*s*.651,Vector3(.312,.01,.009),GOLD,"brass")
	var root:=b.finish()
	root.rotation.y=-.56
	if world.stop==5: root.rotation.y=0. if "rapids" in OS.get_cmdline_user_args() else .44
	return root
