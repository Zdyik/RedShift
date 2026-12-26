extends RefCounted
## The North Junction lever frame overlooks the first divergence of the rails.
const Batch = preload("batch.gd")
const Instruments = preload("instruments.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("273334")
const GLASS := Color("96623a")
const OAK := Color("5a4332")
const TRIM := Color("b59869")
const GREEN := Color("35544a")

func build(b: Batch, lod: int) -> void:
	var base := Vector3(0,0,14)
	b.box(base+Y*2.,Vector3(10,4.,5.4),Color("734131"),"brick")
	b.box(base+Y*5.89,Vector3(11.4,3.92,5.91),GREEN,"wood")
	b.solid(base+Y*3.9,Vector3(10.,7.8,5.55))
	for s: float in [-1.,1.]:
		var rot := Basis(X,s*.48)
		b.part("box",base+Z*s*1.76+Y*8.68,Vector3(13.,.25,4.14),IRON,"slate",rot)
		b.box(base+Z*s*3.55+Y*7.7,Vector3(13.,.31,.2),TRIM,"wood")
		b.box(base+X*s*4.86+Y*4.28,Vector3(.56,8.57,.67),OAK,"wood")
		b.box(base+X*s*5.15+Y*7.91,Vector3(.87,1.3,4.7),GREEN,"wood")
		b.box(base+X*s*5.74+Y*6.03,Vector3(.12,1.8,5.4),GLASS,"glow")
		for i in 12:
			var p := base+Y*6.03+X*(i-5.5)*.9+Z*s*2.98
			b.box(p,Vector3(.81,1.8,.1),GLASS if i%3 else Color("694424"),"glow")
			b.box(p+Z*s*.06+Y*.19,Vector3(.81,.058,.058),IRON,"iron")
		if lod>1: continue
		for i in 9:
			b.box(base+X*s*5.82+Y*6.03+Z*(i-4)*.66,Vector3(.065,1.8,.07),IRON,"iron")
		for h in [.36,3.56,4.1,5.,7.09]:
			b.box(base+Y*h,Vector3(11.71,.16,6.24),TRIM,"stone")
	b.box(base+X*3.9+Y*9.,Vector3(1.16,4.,1.26),OAK,"brick")
	b.box(base+X*3.9+Y*11.,Vector3(1.44,.42,1.64),TRIM,"stone")
	b.box(base+Y*4.32,Vector3(13.,.26,8.22),OAK,"wood")
	b.box(base-X*5.96+Y*1.56,Vector3(.34,3.11,1.6),IRON,"iron")
	b.box(base-X*6.15+Y*1.51,Vector3(.1,2.71,1.39),GREEN,"wood")
	var gantry := Vector3(-12.,0,0)
	for end: float in [-1.,1.]:
		var foot := gantry+Z*(7.5 if end>0. else -13.)
		b.part("cylinder",foot+Y*4.28,Vector3(.44,8.56,.44),IRON,"iron")
		b.part("cylinder",foot+Y*.6,Vector3(.89,1.2,.89),TRIM,"stone")
		b.solid(foot+Y*4.,Vector3(.49,8.,.49))
		b.beam(foot+Y*4.97,foot+Y*7.06-Z*end*3.,.25,.25,IRON,"iron")
		b.box(gantry+Y*(7.68+end*.62)-Z*2.75,Vector3(.72,.16,21.3),IRON,"iron")
	if lod>1: return
	for j in 21:
		var a := gantry+Z*(j-13.)
		b.beam(a+Y*7.06,a+Y*8.3+Z,.077,.084,TRIM,"brass")
		b.beam(a+Y*8.3,a+Y*7.06+Z,.077,.084,IRON,"iron")
	for j in 3:
		var p := gantry+Y*8.36+Z*(j*4.8-7.2)
		b.rod(p,p+Y*3.56,.12,IRON,"iron")
		b.box(p+Y*2.18-Z,Vector3(.21,.49,2.93),Color("9b3c2f"),"iron")
		b.box(p+Y*2.18-Z*1.74,Vector3(.23,.51,.31),Color("ddd6b8"))
		var lamp := p+Y*2.14-X*.2
		b.rod(lamp-X*.21,lamp+X*.22,.51,IRON,"iron")
		var colour := Color("fc4821") if j!=1 else Color("54ffc3")
		b.part("sphere",lamp-X*.23,Vector3(.38,.71,.71),colour,"glow")
		if lod==0: _pool(b,lamp-X*.65,colour,6.)
	var signpost := base-X*6.4+Y*4.45
	b.box(signpost,Vector3(.23,1.08,7.81),IRON,"iron")
	if lod==0:
		_interlocking(b,base+Vector3(-1.35,0.,-3.54))
		_pool(b,signpost-X*.7+Y,Color("ffc87a"),10.)
		var nameplate := Label3D.new()
		nameplate.text = "N O R T H    J U N C T I O N"
		nameplate.font_size = 72
		nameplate.pixel_size = .007
		nameplate.position = signpost-X*.136
		nameplate.rotation.y = -PI*.5
		nameplate.modulate = Color("efdcac")
		nameplate.outline_size = 1
		b.root.add_child(nameplate)
		for i in 21:
			var c := base+X*(.39*i-4.46)+Z*3.97
			b.box(c+Y*(i*.21+.14),Vector3(.41,.18,1.19),OAK,"wood")
			b.solid(c+Y*(i*.21+.14),Vector3(.41,.18,1.19))
			if i%2==0: b.rod(c+Y*(i*.21)+Z*.61,c+Y*(i*.21+1.37)+Z*.61,.035,IRON,"iron")
		b.rod(base+Vector3(-4.46,1.37,4.58),base+Vector3(3.34,5.57,4.58),.06,TRIM,"brass")

func _interlocking(host: Batch, p: Vector3) -> void:
	# Outside inspection bench against the north wall. The signal wires
	# vanish through the sill instead of crossing the walking lane.
	var top := p+Y*.945
	host.box(top-Y*.065,Vector3(3.21,.13,.939),OAK,"wood")
	host.solid(p+Y*.47,Vector3(3.17,.94,.923))
	host.box(top+Vector3(0.,.61,.531),Vector3(3.29,1.24,.362),GREEN,"enamel")
	host.solid(top+Vector3(0.,.61,.531),Vector3(3.29,1.24,.362))
	for side: float in [-1.,1.]:
		for z: float in [-.33,.33]:
			var foot := p+Vector3(side*1.39,0.,z)
			host.box(foot+Y*.413,Vector3(.137,.826,.137),IRON,"iron")
			host.box(foot+Y*.039,Vector3(.243,.078,.228),TRIM,"brass")
		host.beam(p+Vector3(side*1.39,.18,-.33),p+Vector3(side*.877,.833,-.33),.07,.06,IRON,"iron")
	var b: Batch = host.detail(top,32.)
	for k in 5:
		var x := (k-2)*.594
		var frame := top+Vector3(x,.627,.327)
		b.box(frame,Vector3(.571,1.088,.049),TRIM,"brass")
		b.box(frame-Z*.026,Vector3(.53,1.045,.042),IRON,"enamel")
		Instruments.dial(b,frame+Y*.187-Z*.14,-Z,.219,[-1.31,.43,.078,1.02,-.62][k],
			["HOME", "LOOP", "MAIN", "SIDING", "OUT"][k])
		Instruments.print_mark(b,frame-Y*.406-Z*.056,-Z,Y,"N°  0%d" % (k+1),.276,.067,TRIM)
		for side: float in [-1.,1.]:
			var pin := frame+Vector3(.217*side,.481,-.052)
			b.rod(pin,pin-Z*.023,.019,TRIM,"brass")
			b.rod(pin-Y*.946,pin-Y*.946-Z*.023,.019,TRIM,"brass")
			var eye := frame+Vector3(.113*side,-.194,-.078)
			b.rod(eye+Z*.052,eye-Z*.058,.086,TRIM,"brass")
			var lit := side == (-1. if k%3 else 1.)
			b.part("sphere",eye-Z*.059,Vector3(.134,.134,.062),
				(Color("eb613a") if side>0. else Color("5eb591")) if lit else GREEN,"glow" if lit else "glass")
		_lever(b,top+Vector3(x,0.,-.126),k)
		var cord := p+Vector3(x,.832,-.126)
		b.rod(cord,cord-Y*.39,.032,IRON,"iron")
		b.rod(cord-Y*.39,cord-Y*.39+Z*.98,.022,IRON,"iron")
		Instruments.flange(b,cord-Y*.192,Y,.033)
	for side: float in [-1.,1.]:
		var bulb := top+Vector3(side*.847,1.57,-.389)
		var mount := bulb+Vector3(0.,.135,1.229)
		b.rod(mount,mount-Z*.083,.123,TRIM,"brass")
		b.rod(mount-Z*.083,bulb+Y*.185,.032,IRON,"iron")
		b.rod(bulb+Y*.185,bulb,.068,TRIM,"brass")
		b.part("cone",bulb+Y*.106,Vector3(.537,.172,.537),GREEN,"enamel")
		b.part("torus",bulb+Y*.028,Vector3(.565,.311,.565),TRIM,"brass")
		b.part("sphere",bulb,Vector3(.148,.172,.148),Color("ffdb94"),"glow")
		b.task(bulb-Y*.104,top+Vector3(side*.67,.47,.216),Color("ffcf92"),1.87,3.8,55.,.115,GREEN,1.12,-Z)
	_tools(b,top+Vector3(1.353,.0,-.38))

func _lever(b: Batch, foot: Vector3, slot: int) -> void:
	var paints := [Color("9c2e20"),Color("29588c"),Color("b09b5a"),Color("275d47"),Color("b93622")]
	var hinge := foot+Y*.089
	var tilt: float = [-.6,-.14,.216,-.53,.11][slot]
	var axis := Y.rotated(X,tilt)
	b.box(foot+Y*.029,Vector3(.292,.058,.533),IRON,"iron")
	b.rod(hinge-X*.193,hinge+X*.193,.061,TRIM,"brass")
	for side: float in [-1.,1.]:
		var arc := hinge+X*side*.079
		for k in 7:
			var d := Y.rotated(X,(k-4.)*.24)
			b.beam(arc+d*.195,arc+d.rotated(X,.24)*.195,.04,.031,TRIM,"brass")
			if k%3==0: b.beam(arc,arc+d*.195,.021,.025,IRON,"iron")
		var pin := foot+X*side*.112-Z*.218
		b.rod(pin,pin+Y*.076,.016,TRIM,"brass")
	b.rod(hinge,hinge+axis*.574,.036,paints[slot],"enamel")
	b.rod(hinge+axis*.549,hinge+axis*.741,.045,OAK,"leather")
	for h: float in [.525,.739]: b.rod(hinge+axis*h,hinge+axis*(h+.027),.056,TRIM,"brass")
	b.part("sphere",hinge+axis*.783,Vector3.ONE*.121,paints[slot],"enamel")
	var thumb := hinge+axis*.665+X*.068
	b.rod(thumb,thumb-X*.066-axis*.143,.013,TRIM,"brass")
	b.rod(thumb,hinge+axis*.19+X*.068,.009,TRIM,"brass")

func _tools(b: Batch, p: Vector3) -> void:
	# Socket oil can, curled strap handle, two open-ended spanners.
	var can := p+Vector3(.055,0,.427)
	b.rod(can,can+Y*.219,.098,Color("7e3028"),"enamel")
	b.part("cone",can+Y*.265,Vector3(.198,.105,.198),TRIM,"brass")
	b.rod(can+Y*.288,can+Y*.42-X*.022,.017,IRON,"iron")
	b.rod(can+Y*.42-X*.022,can+Y*.483-X*.133,.011,TRIM,"brass")
	b.part("torus",can+Y*.109+X*.102,Vector3(.135,.2,.166),TRIM,"brass",Basis(X,PI*.5))
	for j in 2:
		var angle := (-.24+.122*j)
		var start := p+X*(.087+j*.084)+Y*.012
		var end := start+Z.rotated(Y,angle)*(.258-.033*j)
		b.beam(start,end,.031,.017,TRIM,"iron")
		for side: float in [-1.,1.]:
			b.beam(end,end+Vector3(side*.021,0,.028),.014,.019,TRIM,"iron")
			b.beam(start,start+Vector3(side*.021,0,-.028),.014,.019,TRIM,"iron")

func _pool(b: Batch, p: Vector3, color: Color, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = p
	lamp.light_color = color
	lamp.light_energy = power
	lamp.omni_range = 7.
	lamp.light_volumetric_fog_energy = 1.49
	b.root.add_child(lamp)

