extends RefCounted
## Three independent pieces of sill stock. Each base is at the origin;
## the window shader selects and positions them after resolving the bay.
const Forge = preload("res://scripts/relay_forge.gd")
const Goods = preload("res://worlds/jing/street_wares.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const VASE := 20
const BOWL := 21
const LEAF := 22
const STEM := 23
const PAPER := 24
const CLOTH := 25
const THREAD := 26
const THROAT := 27
const SOIL := 28

static func build(f: Forge) -> void:
	var old_at := f.at
	var old_pivot := f.pivot
	var old_color := f._c
	var old_paint := f._p.duplicate()
	f.at = Transform3D.IDENTITY
	f.pivot = Vector2.INF
	# The shoulder, tucked foot and flared rim of the market's meiping.
	_throw(f,VASE,22,Color("dce1db"),[
		Vector2(.050,0),Vector2(.059,0),Vector2(.061,.004),Vector2(.061,.017),
		Vector2(.055,.021),Vector2(.068,.045),Vector2(.077,.101),Vector2(.086,.164),
		Vector2(.112,.249),Vector2(.115,.277),Vector2(.111,.303),Vector2(.099,.325),
		Vector2(.077,.341),Vector2(.041,.357),Vector2(.031,.371),Vector2(.030,.396),
		Vector2(.042,.412),Vector2(.043,.418),Vector2(.038,.420),Vector2(.025,.396),
		Vector2(.022,.354)])
	_throw(f,BOWL,20,Color("98b8a8"),[
		Vector2(.060,0),Vector2(.072,0),Vector2(.075,.003),Vector2(.074,.013),
		Vector2(.091,.021),Vector2(.102,.038),Vector2(.111,.079),Vector2(.118,.084),
		Vector2(.118,.093),Vector2(.113,.096),Vector2(.106,.092),Vector2(.104,.070)])
	_fern(f)
	_books(f)
	f.at = old_at
	f.pivot = old_pivot
	f._c = old_color
	f._p = old_paint

# Reuse the street vendor's wheel, including the pressure marks, off-axis
# lip and normals across the seam. The sill shader wants a full turn in U.
static func _throw(f: Forge,kind: int,sides: int,glaze: Color,profile: Array) -> void:
	var start := f._pos.size()
	var lip := profile.size()-3
	var height: float = profile[lip].y
	f.pivot = Vector2(kind,0.)
	Goods._wheel(f,Vector3.ZERO,profile,sides,glaze,lip,{},22,Vector2(.0,1.))
	for i in range(start,f._pos.size()):
		f._uv[i] = Vector2(float((i-start)%(sides+1))/sides,clampf(f._pos[i].y/height,0.,1.))
	# The dark throat and topsoil have independent normals and finish.
	var rim := f._pos.size()-sides-1
	var hub := f._pos.size()
	var vase := kind==VASE
	f.pivot = Vector2(THROAT if vase else SOIL,0.)
	f.paint(Color("191717") if vase else Color("59402e"))
	var y := .356 if vase else .082
	f._v(Y*y,Y,Vector2(.5,.5),f.pivot)
	for i in sides:
		var point := f._pos[rim+i]
		point.y = y if vase else .079+.0016*sin(i*4.89)
		if not vase: point *= Vector3(1.023,1.,1.023)
		var uv := Vector2(point.x,point.z)*(.5/(.024 if vase else .11))+Vector2(.5,.5)
		f._v(point,Y,uv,f.pivot)
		f._idx.append_array(PackedInt32Array([hub,hub+1+i,hub+1+(i+1)%sides]))

static func _twig(f: Forge,a: Vector3,b: Vector3,r: float,end: float,sides: int) -> void:
	var first := f._pos.size()
	f.rod(a,b,r,end,sides,false)
	for i in sides+1:
		for j in 2: f._uv[first+i*2+j] = Vector2(float(i)/sides,j)

static func _fern(f: Forge) -> void:
	# Alternate sprays on four arching stems. Each spray starts at an
	# actual stem joint, including the two leaflets at the bend.
	for shoot in 4:
		var phase := shoot*2.4+.51
		var outward := Vector3(cos(phase),0.,sin(phase))
		var length: float = [.457,.311,.376,.255][shoot]
		var base := Y*.074+outward*.026
		var prev := base
		for j in range(1,5):
			var t := j*.25
			var lean := t*t*(.022 if shoot==0 else .054)
			var knot := base+outward*lean+Y*(t*length)
			f.pivot = Vector2(STEM,0.)
			f.paint(Color("605334").lerp(Color("728346"),t))
			_twig(f,prev,knot,.0047-.00075*(j-1),.0047-.00075*j,4)
			prev = knot
			if j==1: continue
			var a := phase+1.91*(j-3)+.21*sin(shoot+j)
			var run := Vector3(cos(a),0.,sin(a))
			var side := Y.cross(run)
			var mid := knot+run*.052+Y*(.028+.009*sin(phase+j))
			var tip := knot+run*(.106+.012*cos(phase-j))+Y*(.019+.024*cos(phase+j))
			_twig(f,knot,mid,.0023,.0017,3)
			_twig(f,mid,tip,.0017,.0009,3)
			f.pivot = Vector2(LEAF,0.)
			for i in 9:
				var u := .079+.103*i
				var p := knot.lerp(mid,2.*u) if u<.5 else mid.lerp(tip,2.*u-1.)
				var angle := 5.24*i+phase+1.77*j
				var spread := .048*(1.-.39*u) if i<8 else .0
				var dir := run*(.021+.022*u)+side*spread*(1. if i%2==0 else -1.)
				dir += Y*(.024*sin(angle)-.011+.008*j)
				var tint := Color("314630").lerp(Color("89994c"),.43+.28*cos(angle)+.24*t)
				_leaf(f,p,dir,.009+.003*cos(angle),tint)

# Two sections give the blade a tapered silhouette, camber and drooping
# tip. Separate winding and normals light the pale underside from below.
static func _leaf(f: Forge,p: Vector3,dir: Vector3,width: float,tint: Color) -> void:
	var across := Y.cross(dir).normalized()*width
	for face in 2:
		var k := f._pos.size()
		for uv: Vector2 in [Vector2(.5,0.),Vector2(0.,.31),Vector2(1.,.31),
				Vector2(.15,.68),Vector2(.85,.68),Vector2(.5,1.)]:
			var u := uv.x*2.-1.
			var v := uv.y
			var pos := p+dir*v+across*u+Y*(.037*v-.052*v*v-.003*absf(u))
			var normal := (dir+Y*(.037-.104*v)).cross(across-Y*.004*u).normalized()
			f._c = tint.darkened(.29*(1.-v)).lightened(.093*face)
			f._v(pos,normal if face==0 else -normal,uv,f.pivot)
		if face==0:
			f._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3,k+2,k+4,k+3,k+3,k+4,k+5]))
		else:
			f._idx.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2,k+2,k+3,k+4,k+3,k+5,k+4]))

static func _books(f: Forge) -> void:
	var bottom := .0
	for j in 3:
		var h: float = [.044,.046,.04][j]
		var w: float = [.316,.301,.294][j]
		var d: float = [.209,.203,.197][j]
		var shift: Vector3 = [Vector3.ZERO,Vector3(.006,0.,-.006),Vector3(-.007,0.,.004)][j]
		var angle: float = [.016,-.041,.054][j]
		f.at = Transform3D(Basis(Y,angle),shift+Y*bottom)
		var start := f._pos.size()
		var paper := Color("d5bd8e").darkened(.045*j)
		f.pivot = Vector2(PAPER,0.)
		var block := (h-.009)*.5
		for l in 2:
			f.paint(paper.darkened(.076*l))
			f.box(Vector3(.001*l,.0045+block*(l+.5),-.001*l),Vector3(w-.008,block,d-.009))
		var cloth: Color = [Color("354557"),Color("84503d"),Color("2e4a51")][j]
		f.pivot = Vector2(CLOTH,0.)
		for y: float in [.0028,h-.0028]:
			f.paint(cloth)
			f.bevel(Y*y,Vector3(w,.0036,d),Basis.IDENTITY,.0011)
		var inverse := f.at.inverse()
		for i in range(start,f._pos.size()):
			var p := inverse*f._pos[i]
			var n := inverse.basis*f._nor[i]
			var uv := Vector2(p.x/w+.5,p.y/h)
			if absf(n.y)>.6: uv.y = .5-p.z/d
			elif absf(n.x)>.6: uv.x = .5-p.z/d
			f._uv[i] = uv
		# Four stitches loop over the cloth cover and around the bound edge.
		f.pivot = Vector2(THREAD,0.)
		f.paint(Color("ceae79").darkened(.045*j))
		var front := .5*d+.001
		var left := -.405*w
		for q in 4:
			var x := left+.27*w*q
			var foot := Vector3(x,.00126,front)
			var head := Vector3(x,h-.00126,front)
			_twig(f,foot,head,.00145,.00145,3)
			_twig(f,head,head-Z*.025,.00145,.00145,3)
			_twig(f,foot,foot-Z*.025,.00145,.00145,3)
		var end := Vector3(left,h-.0009,front-.024)
		_twig(f,end,end-X*(left*2.),.00135,.00135,3)
		bottom += h
