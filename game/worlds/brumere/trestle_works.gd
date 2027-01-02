extends "res://scripts/relay_forge.gd"
## Rook crossing. Every pair of surveyed 16 m panels shares one springing.
## Coarse and riveted patterns use the same end shoes and bearing levels.
const Batch = preload("batch.gd")
const Splice = preload("rook_splice.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const CAST := Color("454945")
const INK := Color("242f30")
const STONE := Color("69635a")
const SLATE := Color("404440")
const SEATS := [1.53,6.08,10.87,16.98,23.15]
const CROWN := 1.91
# The custom material reads Batch's service byte for these four finishes.
const MASONRY := 1 as Batch.Wear
const TREAD := 2 as Batch.Wear
const FASCIA := 3 as Batch.Wear
const FORGING := 4 as Batch.Wear
var _simple := false

static func install(stock: Dictionary, lod: int) -> void:
	if not stock.has("trestle"):
		var skin := ShaderMaterial.new()
		skin.shader = preload("trestle_stock.gdshader")
		skin.set_shader_parameter("steel",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		skin.set_shader_parameter("rust",preload("wear/rusty_metal_06_diff_1k.jpg"))
		skin.set_shader_parameter("oxide_n",preload("wear/rusty_metal_06_nor_gl_1k.jpg"))
		skin.set_shader_parameter("grime",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
		skin.set_shader_parameter("stone",preload("res://assets/botanical/sandstone_blocks_05_diff_1k.jpg"))
		skin.set_shader_parameter("stone_n",preload("res://assets/surfaces/sandstone_blocks_05_nor_gl_1k.jpg"))
		skin.set_shader_parameter("scratches",preload("wear/Scratches001_1K-JPG_Opacity.jpg"))
		stock.trestle = skin
		stock.meshes.trestle_bent = new()._tower(false)
		stock.meshes.trestle_span = new()._span(false)
	if lod==0 and not stock.meshes.has("trestle_joint"):
		stock.meshes.trestle_joint = new()._tower(true)
		stock.meshes.trestle_haunch = new()._span(true)
		stock.meshes.trestle_sill = new()._sill()

func _stock() -> ArrayMesh:
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],{},FORM)
	return result

func _section(a: Vector3, d: Vector3, height: float, breadth: float, face := Z) -> void:
	var tangent := (d-a).normalized()
	var vertical := face.cross(tangent).normalized()
	var frame := Basis(tangent,vertical,tangent.cross(vertical))
	var mid := (a+d)*.5
	var span := a.distance_to(d)
	if _simple:
		box(mid,Vector3(span,height,breadth),frame)
		return
	var flange := minf(height*.17,.095)
	paint(Color(.62,.65,.68))
	box(mid,Vector3(span,height-1.93*flange,breadth*.276),frame)
	paint(Color.WHITE)
	for s: float in BOTH:
		box(mid+vertical*s*(height-flange)*.5,Vector3(span,flange,breadth),frame)

func _knuckle(p: Vector3, face: Vector3, size: Vector2) -> void:
	var frame := Basis.looking_at(face,Y,true)
	paint(Color(.69,.69,.66))
	bevel(p,Vector3(size.x,size.y,.095),frame,.026)
	paint(Color(1.,.934,.78))
	for i: float in BOTH:
		for j: float in BOTH:
			var q := p+frame.x*i*(size.x*.5-.122)+Y*j*(size.y*.5-.122)
			rod(q+face*.041,q+face*.114,.074,.046,7)

func _foot(a: Vector3) -> void:
	for i in 3:
		var size := 1.61-.26*i
		var thick := .143 if i!=1 else .225
		paint(Color(.76,.74,.68) if i==1 else Color.WHITE)
		bevel(a+Y*(.076+.178*i),Vector3(size,thick,size),Basis.IDENTITY,.035)
	for u: float in BOTH:
		for v: float in BOTH:
			var q := a+X*u*.682+Z*v*.682
			rod(q+Y*.121,q+Y*.264,.076,.076,6)

func _leg(side: float, end: float, depth: float) -> Vector3:
	var slope := (depth-1.53)/(23.15-1.53)
	return Vector3(side*lerpf(.967,2.73,slope),-depth,end*lerpf(4.73,5.26,slope))

func _tower(fine: bool) -> ArrayMesh:
	_simple = not fine
	for s: float in BOTH:
		for dir: float in BOTH:
			var foot := _leg(s,dir,23.15)
			_section(_leg(s,dir,1.27),foot,.798,.815)
			if fine: _foot(foot-Y*.148)
			else: box(foot+Y*.09,Vector3(1.49,.46,1.37))
		for i in SEATS.size():
			var h: float = SEATS[i]
			var a := _leg(-1.,s,h)
			var d := _leg(1.,s,h)
			_section(a,d,.622,.687)
			_section(_leg(s,-1.,h),_leg(s,1.,h),.531,.618,X)
			if fine:
				for node: Vector3 in [a,d]:
					_knuckle(node+Z*s*.438,Z*s,Vector2(1.02,1.1))
					_knuckle(node+X*signf(node.x)*.419,X*signf(node.x),Vector2(.84,.98))
			if i==0: continue
			var top: float = SEATS[i-1]
			# Flats pass on opposite sides of the crossing. The battens
			# remain in plane with their end cleats on the raked columns.
			var stagger := Z*s*.155
			_section(a+stagger,_leg(1.,s,top)+stagger,.329,.282)
			_section(d-stagger,_leg(-1.,s,top)-stagger,.329,.282)
			_section(_leg(s,-1.,top)+X*.144,_leg(s,1.,h)+X*.144,.331,.267,X)
			_section(_leg(s,1.,top)-X*.144,_leg(s,-1.,h)-X*.144,.331,.267,X)
			if fine:
				var mid := (_leg(1.,s,top)+a)*.5
				_knuckle(mid+Z*s*.324,Z*s,Vector2(.56,.59))
	# The top bearing spreads deck loads to the four columns.
	paint(Color(.67,.72,.73))
	box(-Y*1.544,Vector3(3.36,.65,10.72))
	return _stock()

func _span(fine: bool) -> ArrayMesh:
	_simple = not fine
	# The web plates seat at the same four-metre joints as the doubled
	# foundry arch. The first pair runs into the sill above the pier.
	for i in range(-3,4):
		var x := i*4.
		var drop := (1.28+5.2*x*x/256.)*CROWN
		var tie := X*x-Y*drop
		_section(tie-Z*4.72,tie+Z*4.72,.367,.375,X)
		for s: float in BOTH:
			var q := tie+Z*4.72*s
			var top := X*x+Z*4.72*s-Y*1.45
			# The feet meet the upper flange. Extending the feet to the
			# centre of the bow exposed cut ends through its recessed web.
			_section(q+Y*.475,top,.375,.456)
			if i!=0: _section(q+Y*.475,top-X*signf(x)*3.94,.315,.33)
			if fine:
				_knuckle(q+Z*s*.275,Z*s,Vector2(.758,.663))
				_knuckle(top-Y*.324+Z*s*.243,Z*s,Vector2(.683,.525))
	for s: float in BOTH:
		var seat := Z*s*4.72-Y*1.449
		_section(seat-X*16.,seat+X*16.,.411,.626)
		for end: float in BOTH:
			var knee := X*end*14.08+Z*s*4.72-Y*10.2
			_section(knee,X*end*11.92+Z*s*4.72-Y*1.43,.39,.45)
			if fine: _knuckle(knee+Z*s*.407,Z*s,Vector2(.83,.89))
		for i in range(-2,2):
			var start := X*i*8.+Z*4.67*s-Y*(1.472+s*.108)
			_section(start,start+X*8.-Z*s*9.34,.184,.213,Y)
	return _stock()

func _sill() -> ArrayMesh:
	# One 2 m plate between the balusters, in the outward-facing frame.
	# The first 1.17 m of width is within the maintenance walk.
	paint(Color(.64,.68,.69))
	box(Vector3(0.,-1.68,.175),Vector3(2.,.104,.491))
	box(Vector3(0.,-.82,.246),Vector3(.092,1.48,.126))
	box(Vector3(0.,-.87,.337),Vector3(.195,1.565,.049))
	var outline := _idx.duplicate()
	for i in range(-4,5):
		if i!=0:
			for row: float in [-.207,-1.465]:
				var stud := Vector3(i*.207,row,.178)
				rod(stud,stud+Z*.068,.035,.022,7)
		var q := Vector3(0.,-.84+.162*i,.352)
		rod(q,q+Z*.052,.044,.029,7)
	# Drain grating against the ballast and a separate rolled outer rail.
	for edge: float in [-.326,-1.321]:
		bevel(Vector3(0.,.071,edge),Vector3(2.,.027,.082),Basis.IDENTITY,.008)
	box(Vector3(0.,.066,-.815),Vector3(.059,.032,1.129))
	for i in 15:
		var slot := Vector3(-.941+i*.134,.066,-1.218)
		paint(Color(.14,.17,.18))
		box(slot,Vector3(.059,.012,.09))
	for x: float in [-.86,.86]:
		for edge: float in [-.36,-1.186]:
			var q := Vector3(x,.069,edge)
			paint(Color(.94,.89,.77))
			rod(q,q+Y*.017,.031,.026,6)
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],{.058:outline},FORM)
	return result

static func pier(b: Batch, left: Vector3, ax: Basis, height: float, long_span: bool, lod: int) -> void:
	var gauge := 1. if long_span else .649
	var depth := minf(23.30 if long_span else 14.38,height*.68)
	# Abutments and the short, low approaches remain solid stone.
	if depth<8.: depth = 1.769
	var cap := left-Y*(depth+.639)
	var size := Vector3(1.754*gauge,1.,1.175 if depth>=8. else 1.)
	var bottom := height+11.
	var tall := bottom-depth-1.14
	var shell := Vector3(7.379*gauge,tall,12.03 if depth>=8. else 10.31)
	b.part("box",left-Y*(bottom-.5*tall),shell,STONE,"trestle",ax,MASONRY)
	if lod==0:
		b.part("rook_ashlar",cap,size,Color("766f64"),"stone",ax)
	else:
		b.part("box",cap,Vector3(4.55,1.28,10.6)*size,STONE,"trestle",ax,MASONRY)
	if depth<8.:
		b.part("box",left-Y*1.497,Vector3(4.19,.62,10.2),INK,"iron",ax)
		return
	var foot := left-Y*depth
	var vertical := (depth-1.53)/(23.3-1.53)
	b.part("trestle_joint" if lod==0 else "trestle_bent",left-Y*(1.53*(1.-vertical)),
			Vector3(gauge,vertical,1.),CAST,"trestle",ax,FORGING)
	b.part("box",foot-Y*1.397,Vector3(7.71*gauge,.341,12.25),SLATE,"trestle",ax,MASONRY)
	if lod>1: return
	b.part("box",foot-Y*.053,Vector3(8.146*gauge,.149,12.63),SLATE,"trestle",ax,MASONRY)
	if tall>14.:
		# A wider footing takes the thrust into the gorge floor. In deep
		# water place the upper step at the splash line.
		var step := minf(foot.y-1.08,tall*.7) if foot.y>5. else tall*.68
		b.part("box",foot-Y*((step+tall)*.5),Vector3(7.86*gauge,tall-step,12.41),SLATE,"trestle",ax,MASONRY)
		b.part("box",foot-Y*step,Vector3(8.017*gauge,.632,12.56),STONE,"trestle",ax,MASONRY)
		if long_span:
			for end: float in BOTH:
				for side: float in BOTH:
					var quoin := foot+ax.x*end*3.327+ax.z*side*5.649
					b.part("box",quoin-Y*(step+1.27)*.5,Vector3(.93,step-1.25,.945),
							Color("7b7468"),"trestle",ax,MASONRY)

static func arch(b: Batch, centre: Vector3, ax: Basis, lod: int) -> void:
	for s: float in BOTH:
		b.part("rook_bow" if lod==0 else "distance_rib",centre+ax.z*s*4.72,
				Vector3(2.,CROWN,1.51),CAST,"iron",ax,Batch.Wear.FOUNDRY)
	b.part("trestle_haunch" if lod==0 else "trestle_span",centre,Vector3.ONE,CAST,"trestle",ax,FORGING)

static func girder(b: Batch, side: Vector3, ax: Basis, w: float, lod: int, guard: bool) -> void:
	b.part("box",side-ax.y*.862,Vector3(w+.122,1.69,.367),CAST,"trestle",ax,FASCIA)
	if not guard or lod>1: return
	b.part("box",side-ax.z*.799+ax.y*.036,Vector3(w+.03,.052,1.193),SLATE,"trestle",ax,TREAD)
	if lod!=0: return
	for i in 8:
		var p := side+ax.x*((i-3.5)*w*.125)
		b.part("trestle_sill",p,Vector3(w/16.,1.,1.),CAST,"trestle",ax,FORGING)

static func barrier(b: Batch, centre: Vector3, ax: Basis, w: float, lod: int) -> void:
	if lod>0:
		b.part("box",centre+ax.y*1.07,Vector3(w+.18,.11,.1),CAST,"iron",ax)
		b.part("box",centre+ax.y*.49,Vector3(w+.16,.06,.077),INK,"iron",ax)
		if lod==1: b.part("box",centre+ax.y*.273,Vector3(w+.062,.045,.045),INK,"iron",ax)
	b.solid_basis(centre+ax.y*.53,Vector3(w+.03,1.09,.14),ax)

static func post(b: Batch, a: Vector3, ax: Basis, size: Vector3, tint: float) -> void:
	b.part("rook_post",a,size,INK.lightened(.034-tint),"iron",ax)
	b.part("rook_cap",a,size,CAST.darkened(tint*1.5),"iron",ax,Batch.Wear.RAIL)
	Splice.fit(b,a,size,ax)

static func landing(b: Batch, toe: Vector3, lod: int) -> void:
	# Two 2 m bays on the first panel east of the Rook arrival mark.
	# All three brackets bear against the same web below the through walk.
	var mid := toe+X*6.
	var plate := mid+Z*1.185
	b.part("box",plate-Y*.026,Vector3(4.34,.18,2.775),SLATE,"trestle",Basis.IDENTITY,TREAD)
	b.solid(plate-Y*.025,Vector3(4.34,.2,2.775))
	b.box(mid+Z*2.402-Y*.206,Vector3(4.34,.245,.212),INK,"iron")
	for x: float in [-1.91,0.,1.91]:
		var heel := mid+X*x+Z*.192
		var tip := heel+Z*2.133-Y*.236
		b.box(heel+Z*1.099-Y*.199,Vector3(.188,.211,2.377),CAST,"iron")
		b.beam(heel-Y*1.478,tip,.165,.173,CAST,"iron")
		if lod==0:
			b.box(heel-Y*.889,Vector3(.323,1.508,.162),INK,"iron")
			b.box(tip-Y*.076,Vector3(.251,.359,.257),INK,"iron")
			for h: float in [.242,1.514]:
				for s: float in BOTH:
					var pin := heel+X*.115*s-Y*h
					b.rod(pin+Z*.071,pin+Z*.119,.034,CAST,"iron")
	barrier(b,toe+X*2.,Basis.IDENTITY,4.,lod)
	barrier(b,toe+X*12.,Basis.IDENTITY,8.,lod)
	var path := [mid-X*2.,mid-X*2.+Z*2.4,mid+Z*2.4,mid+X*2.+Z*2.4,mid+X*2.]
	for i in 4:
		var start: Vector3 = path[i]
		var end: Vector3 = path[i+1]
		var t := start.direction_to(end)
		var ax := Basis(t,Y,t.cross(Y))
		var length := start.distance_to(end)
		var centre := (start+end)*.5
		barrier(b,centre,ax,length,lod)
		if lod==0:
			var size := Vector3(length*.5,1.,1.)
			post(b,start,ax,size,.034)
		else:
			b.box(start+Y*.578,Vector3(.096,1.32,.096),INK,"iron")
		b.part("box",centre+Y*.101,Vector3(length+.062,.128,.139),INK,"iron",ax)
