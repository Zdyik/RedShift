extends RefCounted
## Cinderwick roof plant. The works start at the slate deck (20.4 m).
## All the catwalks and services are above the passenger circulation.
const Batch = preload("batch.gd")
const Coachwork = preload("coachwork.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1., 1.]
const IRON := Color("32383a")
const SCALE := Color("20282a")
const LEAD := Color("68685f")
const COPPER := Color("945539")
const BRONZE := Color("99704b")
const GREEN := Color("53635b")
const SIDES := 40
const BEND := 2.63
var b: Batch
var lod: int

func build(batch: Batch, level: int, wall: Color) -> void:
	b = batch
	lod = level
	if not b.palette.has("boiler_stock"): _patterns(b.palette)
	for s: float in BOTH:
		var root := Vector3(12.*s,20.,-22.)
		var inner := 44. if s<0. else 36.
		var outer := 24. if s<0. else 32.
		_stack(root,4.2,inner,wall,s)
		_stack(root+X*s*11.,2.77,outer,wall.darkened(.092),s)
		_gallery(root,10.,.4,s,1.,inner,outer)
		_gallery(root,18.7,10.,s,-1.,inner,outer)
		if lod<=1: _rack(root,inner,s)
		_riser(root+X*s*-1.78,23.6,.32,GREEN)
		_riser(root,27.1 if s<0. else 25.4,.426,COPPER)
		_riser(root+X*s*1.72,21.6,.273,BRONZE)
	b = null

static func _patterns(stock: Dictionary) -> void:
	# The same profile persists at every streaming tier. The inside returns
	# below the throat and closes in shadow, leaving the rim visibly hollow.
	var section := PackedVector2Array([
		Vector2(1.083,0.),Vector2(1.083,.066),Vector2(1.053,.072),
		Vector2(1.053,.081),Vector2(1.,.09),Vector2(.77,.91),
		Vector2(.79,.915),Vector2(.79,.927),Vector2(.83,.934),
		Vector2(.83,.946),Vector2(.85,.952),Vector2(.85,.979),
		Vector2(.89,.984),Vector2(.89,.995),Vector2(.856,1.),
		Vector2(.633,1.),Vector2(.613,.994),Vector2(.613,.878),Vector2(0.,.876)])
	var arrays := Coachwork.turn(section,SIDES).surface_get_arrays(0)
	var chart := PackedVector2Array()
	for j in section.size():
		for i in SIDES+1:
			chart.append(Vector2(float(i)/SIDES,section[j].y))
	arrays[Mesh.ARRAY_TEX_UV] = chart
	var shell := ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	stock.meshes.boiler_flue = shell
	stock.meshes.works_bend = _bend()
	var stock_brick := ShaderMaterial.new()
	stock_brick.shader = preload("boiler_flue.gdshader")
	stock_brick.set_shader_parameter("brick_scan",preload("res://assets/botanical/red_brick_03_diff_1k.jpg"))
	stock_brick.set_shader_parameter("brick_n",preload("res://assets/surfaces/red_brick_03_nor_gl_1k.jpg"))
	stock_brick.set_shader_parameter("brick_r",preload("res://assets/surfaces/red_brick_03_rough_1k.jpg"))
	stock_brick.set_shader_parameter("weather",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	stock_brick.set_shader_parameter("oxide",preload("wear/rusty_metal_06_diff_1k.jpg"))
	stock_brick.set_shader_parameter("pits",preload("wear/rusty_metal_06_nor_gl_1k.jpg"))
	stock_brick.set_shader_parameter("steel",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
	stock.boiler_stock = stock_brick
	var plume := QuadMesh.new()
	plume.subdivide_depth = 18
	# Includes the leeward tail after deformation and billboard rotation.
	plume.custom_aabb = AABB(Vector3(-.55,-.65,-.55),Vector3(2.2,1.36,1.88))
	stock.meshes.coal_plume = plume
	var soot := ShaderMaterial.new()
	soot.shader = preload("boiler_smoke.gdshader")
	stock.coal_smoke = soot

func stack(batch: Batch, level: int, wall: Color, p: Vector3, r: float, h: float) -> void:
	b = batch
	lod = level
	if not b.palette.has("boiler_stock"): _patterns(b.palette)
	_stack(p,r,h,wall,signf(p.x))
	b = null

func _stack(p: Vector3, r: float, h: float, wall: Color, s: float) -> void:
	b.part("boiler_flue",p,Vector3(r,h,r),wall,"boiler_stock")
	var height := 9.*r
	var opacity := .83 if r>3. else (.55 if r>2. else .41)
	b.part("coal_plume",p+Y*(h+height*.5-.57),Vector3(5.75*r,height,5.75*r),
			Color(1.,1.,1.,opacity),"coal_smoke")
	# The iron straps fit the batter of the masonry, with a double band
	# below the corbelled head. None of these crosses the open throat.
	var bands := [.097,.31,.57,.772,.858] if r>2. else [.116,.49,.844]
	var width := .246 if r>2. else .155
	for t: float in bands:
		var centre := p+Y*h*t
		var radius := r*lerpf(1.,.77,inverse_lerp(.09,.91,t))
		var diameter := radius*2.+(.19 if t<.13 else .129)
		b.part("pipe",centre,Vector3(diameter,width,diameter),IRON,"iron")
		if lod>1: continue
		b.part("pipe",centre+Y*(.5*width+.018),Vector3(diameter-.032,.054,diameter-.032),BRONZE,"brass")
		if lod>0: continue
		for j in 3:
			var frame := Basis(Y,TAU*j/3.+s*1.11)
			var splice := centre+frame.z*(diameter*.5)
			b.part("box",splice,Vector3(.63,width+.038,.079),LEAD,"iron",frame)
			for a: float in BOTH:
				b.part("stud",splice+frame.x*a*.199+frame.z*.047,Vector3.ONE*.116,SCALE,"iron")
	if lod>1: return
	# Bond the lightning conductor to the straps, clear of the pressure risers.
	var out := Vector3(.81*s,0.,-.586).normalized()
	var foot := p+Y*(.09*h)+out*(r+.111)
	var tip := p+Y*(.91*h)+out*(r*.77+.111)
	b.rod(foot,tip,.057,GREEN,"brass")
	b.rod(foot,p+out*(r*1.083+.057),.057,GREEN,"brass")
	var socket := p+Y*h+out*(r*.812)
	b.rod(tip,socket,.057,GREEN,"brass")
	b.rod(socket-Y*.1,socket+Y*.33,.11,IRON,"iron")
	b.rod(socket,socket+Y*1.82,.038,LEAD,"iron")

# A quarter torus at one unit of pipe radius, with the tangent and
# circumferential UV shared by the adjoining lengths of drawn pipe.
static func _bend() -> ArrayMesh:
	const N := 24
	const ROWS := 10
	var sweep := SurfaceTool.new()
	sweep.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ROWS+1:
		var a := PI*.5*j/ROWS
		var radial := Y*sin(a)+Z*cos(a)
		var centre := BEND*(radial-Y-Z)
		for i in N+1:
			var u := float(i)/N
			var n := radial*cos(u*TAU)+X*sin(u*TAU)
			sweep.set_normal(n)
			sweep.set_uv(Vector2(u,a*BEND))
			sweep.add_vertex(centre+n)
			if i==0 or j==0: continue
			var k := j*(N+1)+i
			for index in [k-N-2,k-1,k-N-1,k-N-1,k-1,k]:
				sweep.add_index(index)
	return sweep.commit()

func _flange(p: Vector3, axis: Vector3, r: float) -> void:
	var run := axis*r
	b.rod(p-run*.62,p+run*.62,r*1.17,SCALE,"iron")
	for end: float in BOTH:
		b.rod(p+run*end*.061,p+run*end*.363,r*1.57,LEAD if end<0. else BRONZE,"iron")
	var spoke := axis.cross(Z if absf(axis.z)<.9 else X)
	for i in 8:
		var q := p+spoke.rotated(axis,TAU*(i+.5)/8.)*r*1.34
		b.part("shaft",q,Vector3(.325,1.11,.325)*r,IRON,"iron",Basis(Quaternion(Y,axis)))

func _riser(p: Vector3, height: float, radius: float, paint: Color) -> void:
	var base := p+Z*5.33
	var corner := base+Y*height
	var lower := corner-Y*(BEND*radius)
	var outlet := corner-Z*(BEND*radius)
	b.part("works_bend",corner,Vector3.ONE*radius,paint,"boiler_stock",Basis.IDENTITY,Batch.Wear.GREASE)
	b.part("turned",(base+lower)*.5,Vector3(radius*2.,lower.y-base.y+.015,radius*2.),
			paint,"boiler_stock",Basis.IDENTITY,Batch.Wear.FOUNDRY)
	b.rod(outlet+Z*.018,corner-Z*3.45,radius,IRON,"iron")
	b.rod(base,base+Y*1.08,radius*1.38,SCALE,"iron")
	for band: float in [2.2,8.9,15.6,height-(BEND+.42)*radius]:
		var c := base+Y*band
		if lod==0: _flange(c,Y,radius)
		else: b.rod(c-Y*.147,c+Y*.147,radius*1.55,IRON,"iron")
		if lod>1 or band>16.: continue
		var shoe := c-Y*.62
		b.rod(shoe-Y*.126,shoe+Y*.126,radius*1.167,LEAD,"iron")
		b.box(shoe-Z*.46,Vector3(.21,.174,.92),IRON,"iron")
		if lod==0:
			for side: float in BOTH:
				var ear := shoe+X*side*radius*1.23
				b.box(ear,Vector3(.218,.175,.148),IRON,"iron")
				b.rod(ear-Z*.1,ear+Z*.13,.058,BRONZE,"brass")
	if lod==0: _flange(outlet-Z*radius*.42,Z,radius)

# Both knees terminate in wall plates. Their depth follows the taper.
func _rack(p: Vector3, h: float, s: float) -> void:
	for band: float in [1.58,8.28,14.98]:
		var rail := p+Y*band+Z*4.61
		b.box(rail,Vector3(4.53,.236,.24),IRON,"iron")
		for side: float in BOTH:
			var foot := rail+X*side*2.07
			var radius := _radius(4.2,h,band)
			var at := p+Y*band+X*side*2.07+Z*sqrt(radius*radius-2.07*2.07)
			var heel := at-Y*1.16+Z*.054
			b.box(at-Y*.53,Vector3(.393,1.77,.317),LEAD,"iron",side*.51)
			b.beam(foot,at,.187,.223,IRON,"iron")
			b.beam(foot,heel,.156,.159,IRON,"iron")
			b.box(foot,Vector3(.367,.43,.266),SCALE,"iron")
			if lod==0:
				for offset: float in BOTH:
					b.part("stud",foot+Z*.144+Y*offset*.119,Vector3.ONE*.125,BRONZE,"brass")
	if lod!=0: return
	# A small, oxidised condensate return piggybacks on the outboard rack.
	var q := p+X*s*2.177+Z*4.87
	b.rod(q,q+Y*14.98,.098,GREEN,"brass")
	b.rod(q+Y*14.98,q+Y*14.98-X*s*.51+Z*.46,.095,GREEN,"brass")
	for band: float in [1.58,8.28,14.98]:
		b.rod(q+Y*(band-.132),q+Y*(band+.131),.158,LEAD,"iron")

static func _radius(r: float, h: float, up: float) -> float:
	return r*lerpf(1.,.77,clampf(inverse_lerp(.09,.91,up/h),0.,1.))

func _gallery(p: Vector3, height: float, start: float, s: float, side: float, inner: float, outer: float) -> void:
	var mid := p+X*s*6.34+Y*height
	var run := X*s
	b.box(mid-Y*.088,Vector3(6.7,.176,2.68),LEAD,"iron")
	var duct := mid-Y*1.15
	b.part("turned",duct,Vector3(.704,6.86,.704),COPPER,"boiler_stock",Basis(Quaternion(Y,run)),Batch.Wear.FOUNDRY)
	for a: float in BOTH:
		var edge := mid+Z*a*1.24
		b.box(edge-Y*.227,Vector3(6.7,.276,.155),SCALE,"iron")
		for end: float in BOTH:
			b.beam(edge+run*end*1.05-Y*.266,edge+run*end*3.42-Y*2.58,.19,.17,IRON,"iron")
		if lod>1: continue
		b.box(edge-Y*.356,Vector3(6.7,.068,.283),IRON,"iron")
		if lod==0:
			for j in range(-4,5):
				b.part("stud",edge+Z*a*.083+run*j*.47-Y*.228,Vector3.ONE*.088,LEAD,"iron")
			_anchor(p,height,run,a,4.2,inner)
			_anchor(p+run*11.,height,-run,a,2.77,outer)
		# The lower landing has an opening on each side: arrival at the
		# front and ascent to the upper landing at the back.
		var opening := side==a or start<1.
		for end: float in BOTH:
			var inside := edge+run*end*(.435 if opening else 0.)
			var far := edge+run*end*2.89
			b.rod(inside+Y*1.07,far+Y*1.07,.043,BRONZE,"brass")
			b.rod(inside+Y*.53,far+Y*.53,.026,IRON,"iron")
			for j in 3:
				if not opening and end<0. and j==0: continue
				var post := inside.lerp(far,j*.5)
				b.rod(post,post+Y*1.07,.035,IRON,"iron")
				if lod==0:
					b.rod(post-Y*.027,post+Y*.14,.076,SCALE,"iron")
					b.part("stud",post+Y*1.076,Vector3.ONE*.137,LEAD,"iron")
	if lod>1: return
	for end: float in BOTH:
		var collar := duct+run*end*1.84
		if lod==0: _flange(collar,run,.352)
		b.rod(collar-run*end*.43,collar-run*end*.22,.436,IRON,"iron")
		b.box(collar-run*end*.325+Y*.63,Vector3(.134,.89,.212),IRON,"iron")
	_ladder(mid+Z*side*1.575,height-start,side)
	if lod==0:
		_landing_lamp(mid+Z*1.24+run*(1.6625 if side>0. else -1.445))
		for j in range(-3,4):
			b.box(mid+run*j*.679,Vector3(.039,.021,2.48),SCALE,"iron")

func _anchor(p: Vector3, h: float, run: Vector3, side: float, r: float, length: float) -> void:
	# Wrap the beam ends with an upright wall cleat and bearing shoe.
	for offset: float in [.521,-1.78]:
		var radius := _radius(r,length,h+offset)
		var face := run*sqrt(radius*radius-1.24*1.24)+Z*side*1.24
		var frame := Basis.looking_at(face,Y,true)
		var at := p+face+Y*(h+offset)
		b.part("box",at,Vector3(.49,1.82,.227),IRON,"iron",frame)
		b.part("box",at+frame.z*.133-Y*.716,Vector3(.618,.224,.433),LEAD,"iron",frame)
		for dir: float in BOTH:
			b.part("stud",at+frame.x*.157*dir+frame.z*.119+Y*.726,Vector3.ONE*.127,BRONZE,"brass")

func _landing_lamp(foot: Vector3) -> void:
	# The small gallery lamps use the existing cylinder and cone draws.
	# Keep the more finely cast ornamental cages for the foreground.
	var lamp := foot+Y*1.845
	b.rod(foot+Y*1.04,lamp-Y*.17,.048,IRON,"iron")
	b.part("cylinder",lamp,Vector3(.251,.445,.251),Color("ffb65f"),"glow")
	b.part("cone",lamp+Y*.314,Vector3(.515,.224,.515),IRON,"iron")
	b.rod(lamp-Y*.234,lamp-Y*.178,.171,BRONZE,"brass")
	b.rod(lamp+Y*.195,lamp+Y*.219,.251,BRONZE,"brass")
	for i in 4:
		var rail := lamp+X.rotated(Y,PI*.5*i+.36)*.139
		b.part("shaft",rail,Vector3(.023,.426,.023),IRON,"iron")

func _ladder(top: Vector3, rise: float, side: float) -> void:
	for end: float in BOTH:
		var rail := top+X*end*.328
		b.box(rail+Y*(1.07-rise)*.5,Vector3(.065,rise+1.07,.084),IRON,"iron")
		b.rod(rail+Y*1.07,top+X*end*.435-Z*side*.335+Y*1.07,.042,BRONZE,"brass")
		for y: float in [.24,rise-.035]:
			b.box(rail-Y*y-Z*side*.23,Vector3(.077,.09,.46),LEAD,"iron")
	if lod>0: return
	var steps := roundi(rise/.32)
	for j in steps:
		var rung := top-Y*(j+.44)*rise/steps
		b.rod(rung-X*.34,rung+X*.34,.027,LEAD,"iron")
