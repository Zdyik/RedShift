extends RefCounted
## Shop signs sit on the canopy. The open side bay carries the ballast and
## the high-voltage returns. All dimensions are in metres at a 5.6 m span.
const Forge = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const TAG := &"sign_mounts"
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("4c5863")
const OXIDE := Color("865238")
const ZINC := Color("98a3a5")
const CORD := Color("131416")
const BOOT := Color("27272c")
const CHINA := Color("cfbea0")
const WIRE_SIDES := 6

static var _dies: Array[ArrayMesh] = []
static var _finish: ShaderMaterial

# The origin is the centre of the illuminated face, with +Z towards the street.
# Leave the cantilevered blade and its original tie bars on the opposite side.
static func mount(b: Batch, face: Transform3D, width: float, code: int, tint: Color, blade_at: float,
		height:=0.) -> void:
	if not b.root.has_meta(TAG):
		b.root.set_meta(TAG,[[[],[]],[[],[]]])
	var left:=int(blade_at>0.) if blade_at!=0. else ((code>>16)&1)
	var group:Array=b.root.get_meta(TAG)[left]
	var scale_x:=width/5.6
	var scale_y:=height/1.4 if height>0. else scale_x
	group[0].append(face.scaled_local(Vector3(scale_x,scale_y,1.)))
	group[1].append(Color(tint.srgb_to_linear(),float((code>>19)&255)/255.))

static func finish(b: Batch) -> void:
	if not b.root.has_meta(TAG): return
	if not _finish:
		_finish=ShaderMaterial.new()
		_finish.shader=preload("res://shaders/vesper/sign_hardware.gdshader")
		_finish.set_shader_parameter("sheet",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
		_finish.set_shader_parameter("stain",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_dies=[_assemble(false),_assemble(true)]
	var stock:Array=b.root.get_meta(TAG)
	b.root.remove_meta(TAG)
	for i in 2:
		var group:Array=stock[i]
		if group[0].is_empty(): continue
		Forge.many(b.root,"SignSupports"+str(i),_dies[i],_finish,group[0],group[1],70.,false,.12,48.)

static func _assemble(left: bool) -> ArrayMesh:
	var f:=Forge.new()
	_frame(f)
	_cage(f)
	_ballast(f,left)
	_feeds(f,left)
	if left:
		# Mirror the whole assembly once. Negative instance scales would
		# reverse front faces for just part of a MultiMesh draw.
		for i in f._pos.size():
			f._pos[i]*=Vector3(-1.,1.,1.)
			f._nor[i]*=Vector3(-1.,1.,1.)
		for j in range(0,f._idx.size(),3):
			var swap:=f._idx[j]
			f._idx[j]=f._idx[j+1]
			f._idx[j+1]=swap
	return Batch.near_mesh(f)

static func _frame(f: Forge) -> void:
	for s:float in [-1.,1.]:
		# Rolled angle, gasket, and an actual return around the box side.
		f.paint(IRON,.46,.71)
		f.box(Vector3(0.,s*.707,-.087),Vector3(5.68,.025,.227))
		f.box(Vector3(0.,s*.692,.014),Vector3(5.68,.052,.025))
		f.box(Vector3(s*2.805,0.,-.156),Vector3(.029,1.38,.325))
		f.box(Vector3(s*2.795,0.,.013),Vector3(.054,1.332,.023))
		f.paint(BOOT,.72)
		f.box(Vector3(0.,s*.664,.005),Vector3(5.545,.011,.011))
		# The sign's lower edge floats 25 mm above the canopy without these
		# feet. Both boots overlap the lip and seat in the roof metal.
		f.paint(OXIDE,.63,.57)
		f.box(Vector3(s*2.272,-.728,-.269),Vector3(.293,.062,.531))
		f.box(Vector3(s*2.272,-.611,-.564),Vector3(.193,.265,.043))
		f.paint(IRON,.54,.75)
		f.box(Vector3(s*2.272,-.119,-.581),Vector3(.103,1.144,.067))
		f.rod(Vector3(s*2.272,-.714,-.96),Vector3(s*2.272,.357,-.615),.028,.028,6,false)
		f.box(Vector3(s*2.272,-.728,-.951),Vector3(.185,.057,.182))
		for t:float in [-1.,1.]:
			var tab:=Vector3(s*2.767,t*.642,.034)
			f.paint(ZINC,.47,.77)
			f.box(tab,Vector3(.134,.124,.019))
			f.paint(BOOT,.65,.16)
			f.rod(tab+Z*.009,tab+Z*.017,.036,.036,8)
			f.paint(ZINC,.29,.81)
			f.rod(tab+Z*.017,tab+Z*.037,.023,.023,6)

static func _cage(f: Forge) -> void:
	f.paint(OXIDE,.61,.6)
	f.box(Vector3(3.465,0.,-.264),Vector3(.044,1.38,.092))
	for s:float in [-1.,1.]:
		f.box(Vector3(3.143,s*.663,-.249),Vector3(.681,.045,.128))
		f.box(Vector3(3.143,s*.207,-.204),Vector3(.666,.054,.076))
		f.box(Vector3(3.459,s*.585,-.191),Vector3(.063,.139,.045))
	# Welded wire behind the open service panel. Separate the two legs
	# of the weave so light can be seen through it from below and obliquely.
	f.paint(IRON,.55,.74)
	for i in 6:
		f.box(Vector3(2.884+.101*i,0.,-.252),Vector3(.015,1.33,.014))
	for i in 13:
		f.box(Vector3(3.14,.1*(i-6),-.241),Vector3(.644,.015,.014))

static func _ballast(f: Forge, left: bool) -> void:
	var case_centre:=Vector3(3.137,.0,-.039)
	f.paint(Color("716952") if left else Color("536170"),.51,.56)
	f.soft_box(case_centre,Vector3(.441,.541,.275),.022)
	f.paint(BOOT,.69,.04)
	f.box(case_centre+Z*.135,Vector3(.419,.501,.02))
	f.paint(IRON,.46,.67)
	f.soft_box(case_centre+Z*.154,Vector3(.416,.502,.031),.01)
	for s:float in [-1.,1.]:
		f.paint(ZINC,.4,.74)
		f.box(Vector3(3.137+s*.173,0.,.139),Vector3(.034,.583,.021))
		for t:float in [-1.,1.]:
			f.box(Vector3(3.137+s*.173,t*.282,-.029),Vector3(.034,.022,.322))
			var pin:=Vector3(3.137+s*.173,t*.217,.149)
			f.rod(pin,pin+Z*.013,.015,.015,6)
	# Punched vents and a recessed bakelite service disconnect.
	for i in 6:
		f.paint(CORD,.62,.09)
		f.box(Vector3(3.137,.038+i*.029,.133),Vector3(.236,.017,.008))
		f.paint(IRON,.41,.67)
		f.box(Vector3(3.137,.048+i*.029,.142),Vector3(.24,.012,.022),Basis(X,.23))
	f.paint(CORD,.64,.03)
	f.box(Vector3(3.137,-.109,.149),Vector3(.175,.136,.054))
	f.paint(Color("b56b34") if left else Color("974c39"),.48,.27)
	f.box(Vector3(3.137,-.109,.182),Vector3(.076,.092,.046),Basis(X,.24))

static func _feeds(f: Forge, left: bool) -> void:
	var post:=Vector3(3.036,.272,.043)
	f.paint(CHINA,.32,.0)
	f.rod(post,post+Y*.146,.039,.03,9)
	for i in 3:
		var neck:=post+Y*(.018+i*.035)
		f.rod(neck,neck+Y*.023,.057,.039,9)
	f.paint(BOOT,.69,.05)
	f.rod(post+Y*.119,post+Y*.184,.036,.032,8)
	var clip:=Vector3(.47 if left else 1.237,.686,.194)
	f.paint(ZINC,.37,.72)
	f.box(clip-Z*.094,Vector3(.112,.045,.2))
	f.paint(BOOT,.68)
	f.rod(clip-X*.076,clip+X*.076,.038,.038,8)
	# Bring the lead around the box before crossing the outer panel.
	# All points of the free span clear the raised faces by at least 30 mm.
	var head:=post+Y*.172
	var bend:=Vector3(2.905,.531,.194)
	_wire(f,head,head+Y*.144,bend+X*.108,bend,.022,7)
	_wire(f,bend,bend-X*.48+Z*.024,clip+X*.56+Z*.022,clip,.021,17,true)
	_wire(f,clip,clip-X*.089,clip-X*.131+Y*.058,clip-X*.134-Z*.179,.021,7)
	# A drip loop below the ballast terminates at two sealed glands.
	var plug:=Vector3(3.21,-.27,.013)
	var socket:=Vector3(2.806,-.411,-.099)
	f.paint(BOOT,.62,.01)
	f.rod(plug,plug-Y*.071,.047,.032,8)
	f.rod(socket,socket+X*.079,.042,.032,8)
	_wire(f,plug-Y*.063,plug-Y*.469,socket+X*.374-Y*.097,socket+X*.074,.019,13)

# Transport the cross-section along the bend, avoiding segmented pipes,
# sphere joints and cracks along the cable silhouette.
static func _wire(f: Forge, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		radius: float, steps: int, drape:=false) -> void:
	f.paint(CORD,.51,.01,0.,int(drape))
	var axis:=Z if absf((b-a).normalized().z)<.85 else X
	for i in steps+1:
		var t:=float(i)/steps
		var p:=a.bezier_interpolate(b,c,d,t)
		var tangent:=a.bezier_derivative(b,c,d,t).normalized()
		axis=(axis-tangent*tangent.dot(axis)).normalized()
		var across:=tangent.cross(axis)
		var first:=f._pos.size()
		for k in WIRE_SIDES:
			var angle:=TAU*k/WIRE_SIDES
			var n:=axis*cos(angle)+across*sin(angle)
			f._v(p+n*radius,n,Vector2(angle*radius,t),Vector2(1e3,1e3))
			if i==0: continue
			var prev:=first+k-WIRE_SIDES
			var next:=first+(k+1)%WIRE_SIDES-WIRE_SIDES
			f._idx.append_array(PackedInt32Array([prev,prev+WIRE_SIDES,next,
					next,prev+WIRE_SIDES,next+WIRE_SIDES]))
