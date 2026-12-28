extends Node3D
## Two physical emitters on the glare shield, in pilot-eye coordinates. All
## geometry is built once. Nothing here needs a viewport or a texture readback.
const Forge = preload("res://scripts/relay_forge.gd")
const CYAN := Color(.16,.86,1.)
const LIT := Color(.48,1.,1.)
const BLUE := Color(.04,.42,.69)
const AMBER := Color(1.,.98,.21)
const SPACING := .875
const BASE := Vector3(0,-.279,-1.09)
const UP := Vector3.UP
const O := Vector3.ZERO
var relay: MeshInstance3D
var ship: MeshInstance3D
var wings: Array[MeshInstance3D] = []
var light := Mats.sm("flight_projection")
var columns := Mats.sm("flight_projection",{"beam":true})
var focus := 0
var zoom := Vector2.ONE

func build() -> void:
	name="FlightProjectors"
	var bases:=Forge.new()
	var beams:=Forge.new()
	var rims:=Forge.new()
	for side in [-1.,1.]:
		var pos:Vector3=BASE+Vector3.RIGHT*SPACING*side
		bases.at=Transform3D(Basis.IDENTITY,pos)
		bases.paint(Color("15212c"),.22,.68)
		bases.rod(-UP*.044,UP*.012,.198,.19,56)
		bases.paint(Color("7095a9"),.28,.84)
		bases.ring(UP*.013,UP,.186,.004,60,5)
		bases.paint(Color("091521"),.26,.38)
		bases.rod(UP*.013,UP*.023,.18,.176,56)
		bases.paint(Color("55cefa"),.22,.34,2.3)
		bases.ring(UP*.024,UP,.158,.0018,64,4)
		bases.ring(UP*.024,UP,.067,.0028,40,4)
		for j in 3: bases.ring(UP*.024,UP,.12,.0017,20,4,TAU*j/3.,TAU*j/3.+1.75)
		bases.rod(UP*.024,UP*.026,.043,-1.,32)
		beams.at=Transform3D(Basis.IDENTITY,Vector3.RIGHT*SPACING*side)
		beams.rod(O,UP*.205,.038,.16,40,false)
		rims.at=Transform3D(Basis.IDENTITY,pos)
		rims.paint(CYAN)
		rims.ring(UP*.124,UP,.142,.0011,56,4)
		rims.ring(UP*.033,UP,.104,.0013,48,4)
		rims.paint(LIT)
		for j in 24:
			var dir:=Vector3.RIGHT.rotated(UP,j*TAU/24.)
			rims.rod(UP*.124+dir*.137,UP*.124+dir*.15,.0016,-1.,4)
	bases.place(self,"OpticalBeds",Mats.sm("relay_prop"),6.)
	var field:=beams.place(self,"LightCones",columns,5.)
	field.position=BASE+UP*.026
	rims.place(self,"IndexRings",light,5.)
	relay=_relay()
	ship=_kestrel()
	for side in [-1.,1.]: wings.append(_wing(side))

func _relay() -> MeshInstance3D:
	var m:=Forge.new()
	# Twin rails around an open service drum. The amber pier is the actual
	# docking side, kept easy to follow as the station turns.
	m.paint(CYAN)
	for r in [.146,.194]:
		m.ring(O,UP,r,.008,64,6)
	m.paint(LIT)
	for h in [-.016,.016]: m.ring(UP*h,UP,.183,.002,64,4)
	for i in 36:
		var turn:=Basis(UP,i*TAU/36.)
		m.at=Transform3D(turn,O)
		m.paint(AMBER if i==0 else (BLUE if i%3==0 else CYAN))
		m.box(Vector3(0,0,.169),Vector3(.025,.03,.038))
		m.paint(AMBER if i==0 else LIT)
		m.box(Vector3(0,.018,.171),Vector3(.014,.007,.023))
		if i%6==0:
			m.paint(CYAN)
			m.rod(UP*.017,Vector3(0,0,.15),.004,.008,6)
			m.rod(-UP*.038,Vector3(0,0,.15),.0035,.005,5)
			m.rod(Vector3(0,0,.19),Vector3(0,0,.22),.013,.012,8)
	m.at=Transform3D.IDENTITY
	m.paint(AMBER)
	m.box(Vector3(0,0,.21),Vector3(.044,.042,.031))
	m.paint(CYAN)
	m.turned(O,[Vector2(.006,-.129),Vector2(.017,-.082),Vector2(.02,-.042),
		Vector2(.039,-.033),Vector2(.052,0),Vector2(.04,.026),Vector2(.027,.057),Vector2(.018,.084),Vector2(.005,.107)],24)
	m.paint(LIT)
	m.ring(UP*.019,UP,.051,.004,32,5)
	m.ring(-UP*.039,UP,.036,.0035,24,5)
	m.rod(UP*.07,UP*.142,.006,.002,8)
	return m.place(self,"HighCouncilRelay",light,5.)

func _kestrel() -> MeshInstance3D:
	var m:=Forge.new()
	m.paint(CYAN)
	m.turned(O,[Vector2(.028,-.20),Vector2(.054,-.167),Vector2(.075,-.063),
		Vector2(.067,.022),Vector2(.049,.127),Vector2(.022,.20),Vector2(.002,.243)],28,Basis(Vector3.RIGHT,-PI*.5))
	m.paint(BLUE)
	m.ball(Vector3(0,.04,-.085),Vector3(.044,.033,.089),18,8)
	m.paint(LIT)
	m.ring(Vector3(0,0,.085),Vector3.BACK,.08,.006,36,5)
	m.ring(Vector3(0,0,.075),Vector3.BACK,.079,.0025,36,4)
	for side in [-1.,1.]:
		var p:=Vector3(.068*side,-.006,.053)
		m.paint(CYAN)
		m.rod(p-Vector3.BACK*.099,p+Vector3.BACK*.117,.01,.032,14)
		m.rod(p+Vector3.BACK*.117,p+Vector3.BACK*.145,.032,.024,14)
		m.rod(Vector3(.039*side,.025,.062),Vector3(.063*side,.092,.171),.018,.004,6)
		m.paint(LIT)
		m.rod(p+Vector3.BACK*.145,p+Vector3.BACK*.15,.021,.018,14)
		m.ring(p+Vector3.BACK*.146,Vector3.BACK,.023,.003,20,5)
		m.ring(p+Vector3.BACK*.128,Vector3.BACK,.031,.0026,20,5)
		m.rod(Vector3(.022*side,.009,-.19),Vector3(.069*side,.019,.039),.001,.003,7)
	m.rod(Vector3(0,0,.198),Vector3(0,0,.207),.025,.018,20)
	var model:=m.place(self,"Kestrel07",light,5.)
	model.scale.y=.78
	return model

func _wing(side:float) -> MeshInstance3D:
	var m:=Forge.new()
	m.paint(CYAN)
	# Three tapered spars form a swept, lenticular wing.
	var tip:=Vector3(.175*side,.005,.073)
	for i in 3:
		m.rod(Vector3(0,0,-.043+.041*i),tip+Vector3(0,0,.01*i),.029,.007,8)
	m.paint(LIT)
	m.rod(Vector3(0,.015,-.056),tip,.004,.002,6)
	m.box(tip,Vector3(.004,.014,.032))
	var wing:=m.place(ship,"Port" if side<0 else "Starboard",light,5.)
	wing.position=Vector3(.04*side,-.01,.026)
	wing.scale.y=.46
	return wing

func toggle(index:int) -> void:
	focus=0 if focus==index else index

func update_display(data:Dictionary, time:float, dt:float, active:bool) -> void:
	if not active and not visible:return
	visible=active
	if not active:
		focus=0
		zoom=Vector2.ONE
		return
	# Keep both emitters on the shelf on narrower windows without changing
	# the lens or flattening the models. Scale about the base, not the eye.
	var fit:=clampf(get_viewport().get_visible_rect().size.aspect()/1.72,.65,1.)
	if not is_equal_approx(scale.x,fit):
		scale=Vector3.ONE*fit
		position=BASE*(1.-fit)
	light.set_shader_parameter("clock",time)
	columns.set_shader_parameter("clock",time)
	light.set_shader_parameter("emphasis",data.get("jump_charge",0.))
	zoom=zoom.lerp(Vector2(1.42 if focus==1 else 1.,1.42 if focus==2 else 1.),1.-exp(-dt*8.))
	var bank:float=data.get("bank",0.)
	var fold:float=data.get("wing_fold",0.)
	var align:Vector2=data.get("align",Vector2.ZERO)
	relay.position=Vector3(-SPACING,.009+.117*(zoom.x-1.)+.005*sin(time*1.3),BASE.z)
	relay.basis=Basis(Vector3.RIGHT,.54)*Basis(UP,.68+sin(time*.29)*.65+clampf(align.x,-1.,1.)*.15)
	relay.scale=Vector3.ONE*zoom.x
	ship.position=Vector3(SPACING,.016+.11*(zoom.y-1.)+.005*cos(time*1.2),BASE.z)
	ship.basis=Basis.from_euler(Vector3(.39+data.get("pitch",0.)*.22,-1.37+.18*sin(time*.36),clampf(bank,-1.,1.)*.55))
	ship.scale=Vector3(1.,.88,1.)*zoom.y
	for i in 2: wings[i].rotation.y=fold*(.89 if i==0 else -.89)
