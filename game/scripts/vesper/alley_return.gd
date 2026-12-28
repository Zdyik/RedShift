extends RefCounted
## Service fittings at the ends of the four through alleys. +Z faces the
## alley, +X or -X runs back from the shop corner. Keep all metal on the
## building side of the pedestrian lane, away from the public doors.
const F = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("667582")
const INK := Color("202831")
const BRASS := Color("bc8950")
const PALE := Color("c5bd9e")
const BULB := [Color("ffc78c"),Color("fff0c1"),Color("d6f5ff")]
const FINISH := [Color("a93d2e"), Color("586f76"), Color("86602e")]
var parts := {}

func install(b: Batch, cell: Vector2i) -> void:
	for face in 4:
		var axes := Basis(Y,face*PI*.5)
		for hand: int in [-1,1]:
			var key := hash(Vector3i(cell.x,cell.y,face*3+hand))
			var choice := (key>>3)%3
			var at := Plan.CENTRE+axes*Vector3(-hand*(Plan.MID-14.),.12,-5.)
			var id := Vector2i(hand,choice)
			if not parts.has(id): parts[id] = _assembly(hand,choice)
			var mi := MeshInstance3D.new()
			mi.transform = Transform3D(axes,at)
			mi.mesh = parts[id]
			mi.material_override = Avenue.finish
			mi.visibility_range_end = 45.
			mi.visibility_range_end_margin = 5.
			b.root.add_child(mi)
			# The hood faces down and along the wall. Restrict each light to
			# its own corner and fade it before the fixture leaves view.
			var lamp := SpotLight3D.new()
			lamp.position = Vector3(hand*.59,2.32,.293)
			lamp.rotation.x = -1.35
			lamp.spot_range = 2.86
			lamp.spot_angle = 63.
			lamp.light_color = BULB[choice]
			lamp.light_energy = .81
			lamp.light_volumetric_fog_energy = .06
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 9.
			lamp.distance_fade_length = 7.
			mi.add_child(lamp)
			var size := Vector3(.49,2.4,.34)
			if b.ground:
				b.ground.disc(at+axes*Vector3(hand*.217,0.,.167),.121)
			b.solid(at+axes*Vector3(hand*.26,1.2,.17),size if face%2==0 else Vector3(size.z,size.y,size.x))

func _assembly(hand: int, version: int) -> Mesh:
	var f := F.new()
	var d := X*hand
	# Folded crash guard on the return, raised off the wet pavement.
	f.paint(INK,.53,.43)
	f.bevel(d*.199+Y*.86+Z*.016,Vector3(.398,1.68,.051))
	f.paint(IRON,.41,.58)
	f.bevel(-d*.02-Z*.126+Y*.865,Vector3(.047,1.68,.31))
	# Replaceable rubbing strips cover the folded metal at handcart height.
	for y: float in [.39,.97,1.48]:
		f.paint(INK,.63,.09)
		f.bevel(-d*.052-Z*.122+Y*y,Vector3(.03,.071,.306),Basis.IDENTITY,.008)
		f.paint(PALE,.56,.17)
		f.bevel(-d*.068-Z*.117+Y*(y+.008),Vector3(.007,.029,.21),Basis.IDENTITY,.002)
	for y: float in [.13,.52,1.42,1.62]:
		f.paint(BRASS,.43,.68)
		var pin := -d*.04-Z*.202+Y*y
		f.rod(pin,pin-d*.017,.017,-1.,6)
	# A reinforced elbow turns into the wall above the shop canopy.
	var foot := d*.217+Z*.167
	var color: Color = FINISH[version]
	f.paint(color,.47,.45)
	f.rod(foot,foot+Y*5.36,.083,-1.,16)
	var prev := foot+Y*5.36
	for i in 6:
		var a := (i+1)*PI/12.
		var p := foot+Y*5.36+.155*(Y*sin(a)-Z*(1.-cos(a)))
		f.rod(prev,p,.083,-1.,12,false)
		prev = p
	f.paint(INK,.36,.48)
	f.rod(foot,foot+Y*.114,.121,.094,12)
	for h: float in [.23,.87,1.57,2.78,4.31,5.24]:
		var p := foot+Y*h
		f.paint(INK,.41,.47)
		f.bevel(p-Z*.101,Vector3(.31,.074,.16))
		f.rod(p-Y*.042,p+Y*.042,.105,-1.,14)
		f.paint(IRON,.29,.75)
		f.rod(p-Y*.024,p+Y*.024,.112,-1.,16)
		for s: float in [-1.,1.]:
			var end := p+X*.135*s-Z*.028
			f.rod(end,end+Z*.021,.022,-1.,6)
	for y: float in [1.81,1.93,3.9]:
		f.paint(PALE,.54,.18)
		f.rod(foot+Y*y,foot+Y*(y+.059),.084,-1.,16)
	# Flanged clean-out with captive cap and a short safety chain.
	var centre := foot+Y*(1.14+.077*version)
	f.paint(color,.46,.52)
	f.rod(centre,centre+Z*.118,.096,.132,16)
	f.paint(INK,.36,.54)
	f.rod(centre+Z*.118,centre+Z*.141,.124,-1.,16)
	f.paint(BRASS,.33,.78)
	f.rod(centre+Z*.141,centre+Z*.169,.106,.09,16)
	f.rod(centre+Z*.169,centre+Z*.195,.045,-1.,6)
	for i in 6:
		var angle := i*PI/3.+.19
		var bolt := centre+Z*.139+.114*(X*cos(angle)+Y*sin(angle))
		f.rod(bolt,bolt+Z*.021,.013,-1.,6)
	f.paint(IRON,.46,.66)
	for i in 17:
		var a := (i/16.-.5)*PI
		var p := centre+Z*.16+d*(.08*sin(a))-Y*(.073+.131*cos(a))
		var tangent := (d*(.08*cos(a))+Y*(.131*sin(a))).normalized()
		f.ring(p,Z if i%2==0 else Z.cross(tangent),.015,.003,8,4)
	# Inspection panel and sloping drip lip. Leave a protected recess
	# between pipe and box for the cable, instead of a painted seam.
	var box := d*(.805+version*.096)+Y*(1.36-.11*version)
	var centre_light := d*.59+Y*2.43+Z*.179
	f.paint(INK,.43,.46)
	f.pipe([box+Y*.38+Z*.05,box+Y*.53+Z*.05,centre_light-Y*.17-Z*.129,
			centre_light-Z*.129],.019,8)
	f.bevel(centre_light-Z*.139,Vector3(.19,.203,.078))
	f.paint(IRON,.49,.53)
	f.bevel(centre_light+Y*.053-Z*.048,Vector3(.27,.052,.286))
	f.rod(centre_light-Y*.009,centre_light+Y*.044,.101,.135,16)
	f.paint(BULB[version],.31,.02,1.46)
	f.ball(centre_light-Y*.033,Vector3(.078,.067,.078),12,6)
	f.paint(INK,.52,.34)
	for j in 6:
		var a := PI*j/3.
		var pin := centre_light+(X*cos(a)+Z*sin(a))*.087
		f.rod(pin,pin-Y*.081,.005,-1.,5)
	f.ring(centre_light-Y*.081,Y,.087,.006,12,5)
	f.paint(INK,.51,.31)
	f.bevel(box+Z*.054,Vector3(.49,.76,.11))
	f.paint(IRON,.46,.48)
	f.bevel(box+Z*.114,Vector3(.445,.704,.041),Basis.IDENTITY,.012)
	f.bevel(box+Z*.102+Y*.387,Vector3(.54,.024,.21),Basis(X,.12),.006)
	f.paint(INK,.44,.31)
	f.bevel(box+Z*.143+Y*.121,Vector3(.279,.224,.026))
	for j in 6:
		f.paint(IRON,.4,.61)
		f.box(box+Z*.16+Y*(.042+.031*j),Vector3(.252,.012,.023),Basis(X,.47))
	f.paint(BRASS,.37,.62)
	f.rod(box+Z*.131-Y*.164,box+Z*.156-Y*.164,.036,-1.,12)
	for s: float in [-1.,1.]:
		var pipe := box+X*s*.103+Z*.063
		f.paint(INK,.61,.23)
		f.rod(pipe-Y*.372,pipe-Y*(box.y-.014),.025,-1.,9)
		f.paint(BRASS,.38,.58)
		f.rod(pipe-Y*.364,pipe-Y*.443,.034,-1.,6)
		f.paint(IRON,.49,.48)
		f.bevel(pipe-Y*.714,Vector3(.082,.037,.062))
	return Batch.near_mesh(f)
