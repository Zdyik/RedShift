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
var armour: Array[Node3D] = []
var elbows: Array[Node3D] = []
var rails: Array[Node3D] = []
var last_legs := -1.
var last_travel := INF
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
	_armour()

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

# One small optical model. Its dimensions use the ship's metre coordinates
# at 1:250. Keep the six engines and the break between the drive banks.
const SCALE := .004
const CENTRE := Vector3(0,5.45,0)
func _kestrel() -> MeshInstance3D:
	var m:=Forge.new()
	m.at=Transform3D(Basis.from_scale(Vector3.ONE*SCALE),-CENTRE*SCALE)
	m.paint(CYAN)
	var axis:=Basis.from_scale(Vector3(1.,.65,1.))*Basis(Vector3.RIGHT,PI*.5)*Basis(UP,PI*.125)
	m.turned(Vector3(0,5.44,0),[Vector2(0,-58.),Vector2(2.24,-58.),
		Vector2(7.,-44.),Vector2(11.7,-23.),Vector2(11.5,13.6),
		Vector2(9.9,27.),Vector2(6.,49.8),Vector2(0.,49.8)],8,axis)
	m.paint(BLUE)
	m.bevel(Vector3(0,6.53,-36.21),Vector3(13.,2.5,18.62),Basis(Vector3.RIGHT,-.065),.83)
	for side:float in [-1.,1.]:
		m.paint(CYAN)
		m.bevel(Vector3(side*9.48,9.78,-11.),Vector3(3.98,4.17,29.),Basis.IDENTITY,.86)
		m.bevel(Vector3(side*13.,5.46,16.5),Vector3(6.34,6.,19.),Basis.IDENTITY,1.11)
		m.bevel(Vector3(13.6*side,7.,6.8),Vector3(11.6,9.,11.),Basis(Vector3.UP,-side*.32),2.)
		m.bevel(Vector3(8.*side,15.,18.7),Vector3(2.9,5.,6.6),Basis(Vector3.RIGHT,-.59),.72)
		m.paint(LIT)
		for z in [-16.9,-12.56,-8.22,-3.88]:
			m.box(Vector3(11.31*side,5.96,z),Vector3(.53,1.46,2.68))
		var aft := Vector3(side*3.03,6.66,50.45)
		m.paint(BLUE)
		m.rod(aft-Vector3.BACK*6.,aft,2.81,2.55,10)
		m.paint(LIT)
		m.ring(aft,Vector3.BACK,2.4,.29,14,4)
	return m.place(self,"Kestrel07",light,5.)

# Both sides share the same low-poly optics. Their pivots and the
# gimballed exhausts follow the actual drive poses, including touchdown.
func _armour() -> void:
	var m:=Forge.new()
	m.paint(CYAN)
	m.turned(Vector3(.97,-.34,0.),[Vector2(.12,-13.),Vector2(4.8,-6.),
		Vector2(6.67,4.),Vector2(6.44,12.),Vector2(5.57,16.1),Vector2(.01,16.1)],8,
		Basis(Vector3.RIGHT,PI*.5)*Basis(UP,PI*.125))
	m.bevel(Vector3(1.55,2.56,18.),Vector3(11.5,2.95,14.3),Basis(Vector3.RIGHT,.08),1.24)
	m.paint(BLUE)
	m.rod(Vector3(-6.,0.,0.),Vector3(6.38,0.,0.),3.9,-1.,16)
	m.paint(LIT)
	m.ring(Vector3(6.4,0.,0.),Vector3.RIGHT,3.,.43,16,4)
	var end:=Forge.new()
	for d in [-1.,1.]:
		var point := Vector3(d*3.03,0.,5.8)
		end.paint(CYAN)
		end.rod(point-Vector3.BACK*8.,point,2.82,2.55,10)
		end.paint(LIT)
		end.ring(point,Vector3.BACK,2.22,.32,14,4)
	var shell:=m.mesh()
	var bell:=end.mesh()
	var rail:=Forge.new()
	rail.paint(AMBER)
	rail.bevel(O,Vector3(3.3,2.,6.3),Basis.IDENTITY,.41)
	var rail_mesh:=rail.mesh()
	for i in 2:
		var part:=Kit.mi(ship,shell,light)
		part.visibility_range_end=5.
		armour.append(part)
		elbows.append(Kit.mi(part,bell,light))
		rails.append(Kit.mi(part,rail_mesh,light))

# The right emitter shows the fitted outer silhouette on the live drive rig.
var trim: MeshInstance3D
var rotor: MeshInstance3D
var stock_mesh: Mesh
var fittings := {}
var fingers: Array[MeshInstance3D] = []
func fit_ship(index: int) -> void:
	fittings.clear()
	fingers.clear()
	if rotor: rotor.free()
	if trim: trim.free()
	if not stock_mesh: stock_mesh=ship.mesh
	var fixed: bool = Vessel.Fleet.SHIPS[index].has("kit")
	ship.mesh=null if fixed else stock_mesh
	for pod in armour: pod.visible=not fixed
	if index==0: return
	var m:=Forge.new()
	m.at=Transform3D(Basis.from_scale(Vector3.ONE*SCALE),-CENTRE*SCALE)
	for side:float in [-1.,1.]:
		m.paint(CYAN)
		match index:
			1:
				m.bevel(Vector3(side*14.,5.,-19.),Vector3(12.,7.,61.),Basis(UP,.42*side),2.)
				m.paint(LIT)
				m.bevel(Vector3(side*10.,14.,23.),Vector3(2.,16.,19.),Basis(Vector3.RIGHT,.53),.85)
			2:
				m.bevel(Vector3(side*19.,6.,-20.),Vector3(16.,12.,50.),Basis.IDENTITY,3.)
				for j in 3:
					m.paint(LIT if j==1 else CYAN)
					m.bevel(Vector3(25.*side,7.,-38.+15.*j),Vector3(12.,14.,13.8),Basis.IDENTITY,1.6)
			3:
				m.bevel(Vector3(15.*side,5.,-9.),Vector3(9.,8.,15.),Basis(UP,.06*side),2.)
				m.rod(Vector3(16.*side,6.,-6.),Vector3(15.*side,20.,-6.),6.,3.)
			4:
				if side<0: continue
				m.turned(Vector3(0,5,0),[Vector2(.5,-58),Vector2(10,-39),Vector2(12,0),Vector2(11,36),Vector2(6,55)],12,
					Basis.from_scale(Vector3(1.,.44,1.))*Basis(Vector3.RIGHT,PI*.5))
				for tier in [Vector3(0,16,-28),Vector3(0,17,3),Vector3(0,24,6),Vector3(0,16,31)]:
					var w:=8. if tier.y==24 else 11.
					var l:=38. if tier.y==17 else (26. if tier.y==24 else 19.)
					m.paint(CYAN)
					m.box(tier-Vector3.UP*3.2,Vector3(w*1.42,6.2,l-3.))
					m.paint(LIT)
					for d in [-1.,1.]:
						m.bevel(tier+Vector3(d*w*.5,1,0),Vector3(w,1.9,l),Basis(Vector3.BACK,-.18*d),.51)
						for e in [-1.,1.]: m.rod(tier+Vector3(d*w,0,e*l*.42),tier+Vector3(d*w,2,e*l*.54),1.1,.54,6)
			5:
				if side>0:
					m.box(Vector3(0,6,0),Vector3(18,8,103))
					m.rod(Vector3(0,16,-53),Vector3(0,16,4),7.,7.,16)
					m.bevel(Vector3(0,17,7),Vector3(20,16,13),Basis.IDENTITY,2.)
					m.bevel(Vector3(0,14,33),Vector3(19,11,34),Basis.IDENTITY,2.)
					m.rod(Vector3(0,21,-44),Vector3(0,27,-44),2.4,4.,8)
					m.paint(AMBER)
					for z in [-53,-41,-29,-17,-5]: m.ring(Vector3(0,16,z),Vector3.BACK,7.21,.66,18,4)
				m.paint(LIT)
				for j in 4: m.ring(Vector3(14.5*side,4.58,-33.+10.*j),Vector3.RIGHT,4.2,.78,14,4)
				for z in [6,12,21,27,41,47]: m.ring(Vector3(11*side,3,z),Vector3.RIGHT,2.67,.7,10,4)
			6:
				if side<0: continue
				m.turned(Vector3(0,6,0),[Vector2(1,-55),Vector2(11,-38),Vector2(22,6),Vector2(13,36),Vector2(1,55)],16,
					Basis.from_scale(Vector3(1.,.32,1.))*Basis(Vector3.RIGHT,PI*.5))
				m.turned(Vector3(0,11,4),[Vector2(19,-4),Vector2(27,0),Vector2(30,3),Vector2(12,7),Vector2(7,12),Vector2(2,15)],24,Basis.from_scale(Vector3(1.,1.,1.3)))
				m.paint(LIT)
				for d in [-1.,1.]:
					m.ring(Vector3(0,20,4),Vector3(.36*d,1.,.12).normalized(),15.,.73,32,4)
	trim=m.place(ship,"Hull",light,5.)
	if index==5: _add_coupling()
	if index in [2,3]:
		for j in (4 if index==2 else 3):
			var p:=Forge.new()
			p.at=Transform3D(Basis.from_scale(Vector3.ONE*SCALE),Vector3.ZERO)
			p.paint(LIT if j>1 else CYAN)
			if index==2:
				match j:
					0: p.box(Vector3(19.,5.5,-39.),Vector3(8.,7.,17.))
					1: p.bevel(Vector3(19.,5.5,-50.),Vector3(10.,19.,10.),Basis.IDENTITY,2.)
					_:
						for x in [15.43,22.57]:
							p.box(Vector3(x,15.46 if j==2 else -3.52,-42.6),Vector3(3.,3.,16.))
			else:
				match j:
					0: p.box(Vector3(15.52,5.5,-14.),Vector3(6.,5.,11.))
					1: p.bevel(Vector3(15.7,5.,-24.),Vector3(7.,7.,15.),Basis.IDENTITY,2.)
					2: p.rod(Vector3(15.88,4.78,-31.),Vector3(13.26,1.82,-51.),3.4,1.1,8)
			var unit:=p.place(trim,"Jaw",light,5.)
			fingers.append(unit)
			fingers.append(Kit.mi(trim,unit.mesh,light))
	if index==3:
		var r:=Forge.new()
		r.paint(LIT)
		r.ring(Vector3.ZERO,Vector3.BACK,.057,.006,32,6)
		r.paint(CYAN)
		for j in 8: r.ring(Vector3.ZERO,Vector3.BACK,.063,.003,6,4,j*PI*.25,j*PI*.25+.55)
		rotor=r.place(ship,"Aperture",light,5.)

# Two rigid rods per side. Only the express has running gear.
func _add_coupling() -> void:
	for j in [4,5]:
		var p:=Forge.new()
		p.at=Transform3D(Basis.from_scale(Vector3.ONE*SCALE),O)
		p.paint(LIT)
		if j==4: p.rod(Vector3(2.,0,0),Vector3(2.,0,30),.98,.98,6)
		else: p.rod(Vector3(2.74,0,0),Vector3(2.74,0,-9.3),.82,.82,6)
		var unit:=p.place(trim,"Rod",light,5.)
		fittings[j]=[unit,Kit.mi(trim,unit.mesh,light)]

func read_gear(poses: Array[Transform3D]) -> void:
	for j in fittings:
		var frame:=poses[j]
		frame.origin=(frame.origin-CENTRE)*SCALE
		fittings[j][0].transform=frame
		if fittings[j].size()==2:
			fittings[j][1].transform=Transform3D(Basis.FLIP_X,O)*frame

func read_bow(poses: Array[Transform3D]) -> void:
	for i in poses.size():
		var frame:=poses[i]
		frame.origin=(frame.origin-CENTRE)*SCALE
		fingers[2*i].transform=frame
		fingers[2*i+1].transform=Transform3D(Basis.FLIP_X,Vector3.ZERO)*frame

func read_array(t: Transform3D) -> void:
	if rotor: rotor.transform=Transform3D(t.basis,(t.origin-CENTRE)*SCALE)

func read_arms(wings: Array,travel: float,legs: float) -> void:
	if travel==last_travel and legs==last_legs: return
	last_travel=travel
	last_legs=legs
	for i in wings.size():
		var w=wings[i]
		var frame:Transform3D=w.rotor.transform*w.cradle.transform*w.pod.transform
		frame.origin=(frame.origin-CENTRE)*SCALE
		frame.basis=frame.basis.scaled(Vector3.ONE*SCALE)
		armour[i].transform=frame
		elbows[i].transform=w.elbow.transform
		rails[i].transform=w.elevator.transform*w.hardpoint.transform
		rails[i].visible=travel < -.56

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
	var align:Vector2=data.get("align",Vector2.ZERO)
	relay.position=Vector3(-SPACING,.009+.117*(zoom.x-1.)+.005*sin(time*1.3),BASE.z)
	relay.basis=Basis(Vector3.RIGHT,.54)*Basis(UP,.68+sin(time*.29)*.65+clampf(align.x,-1.,1.)*.15)
	relay.scale=Vector3.ONE*zoom.x
	ship.position=Vector3(SPACING,.016+.11*(zoom.y-1.)+.005*cos(time*1.2),BASE.z)
	ship.basis=Basis.from_euler(Vector3(.39+data.get("pitch",0.)*.22,-1.37+.18*sin(time*.36),clampf(bank,-1.,1.)*.55))
	ship.scale=Vector3(1.,.88,1.)*zoom.y
