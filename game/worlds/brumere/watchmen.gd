extends "res://scripts/relay_forge.gd"
## A matched pair of bronze lamp bearers on the outer faces of the jambs.
## Local +Z looks out over the square. The return of the cowl is hollow.
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const CAST := Color(.151,.144,.119)
const LIP := Color(.308,.222,.116)
const RECESS := Color(.027,.031,.028)
const WICK := Vector3(0,1.53,.889)
var strokes := 48
var hand := 1.
var fine := true

# The ring's tangent crossed with the direction of travel gives the
# outside normal, including on the inner return of the hood and cuffs.
func _loft(rows: Array[PackedVector3Array], tones: Array[Color]) -> void:
	var width := rows[0].size()
	var first := _pos.size()
	for i in rows.size():
		var front := rows[mini(i+1,rows.size()-1)]
		var back := rows[maxi(i-1,0)]
		paint(tones[i])
		for j in width:
			var next := (j+1)%width
			var tangent := rows[i][next]-rows[i][posmod(j-1,width)]
			var normal := tangent.cross(front[j]-back[j]).normalized()
			var q := rows[i][j]
			_v(q,normal,Vector2(q.x,q.y),Vector2.ONE*1000.)
			if i==0: continue
			var a := first+(i-1)*width+j
			var b := first+(i-1)*width+next
			_idx.append_array([a,a+width,b,b,a+width,b+width])

func _robe() -> void:
	var rows: Array[PackedVector3Array] = []
	var tones: Array[Color] = []
	# Seam at the back, broad hem which settles into the plinth. Pinch the
	# folds at the waist before they fan over the shoulders of the mantle.
	var levels := [Vector3(-.051,.652,.49),Vector3(.032,.661,.511),Vector3(.077,.658,.51),
		Vector3(.101,.61,.48),Vector3(.31,.564,.438),Vector3(.66,.515,.392),
		Vector3(1.04,.472,.385),Vector3(1.41,.437,.365),Vector3(1.78,.423,.349),
		Vector3(2.12,.412,.353),Vector3(2.39,.454,.394),Vector3(2.64,.592,.412),
		Vector3(2.785,.633,.421),Vector3(2.837,.556,.349),Vector3(2.901,.331,.303),
		Vector3(2.937,.082,.093)]
	for i in levels.size():
		var ring_points := PackedVector3Array()
		var k: Vector3 = levels[i]
		for j in strokes:
			var a := TAU*j/strokes
			var gather := k.x*(.29+.23*sin(a*2.))+hand*.26*sin(k.x*1.73)
			var v := a+gather*.35
			var fold := .62*sin(9.*v)+.28*cos(14.*v)+.32*sin(5.*v+.44)
			var r := 1.+(.146-.051*smoothstep(.35,2.,k.x))*fold
			var lap := maxf(.0,cos(a))*(sin(k.x*3.1)*.053-.245*smoothstep(2.34,2.963,k.x))
			ring_points.append(Vector3(sin(a)*k.y*r+hand*.067*sin(k.x*2.),
				k.x+.034*fold+lap,cos(a)*k.z*r+.024*k.x))
		rows.append(ring_points)
		tones.append(LIP if i in [1,2] else (CAST if i<13 else RECESS))
	_loft(rows,tones)
	# The front panels are cast in a single sweep. Finish the selvedge
	# with a narrow return so the edge holds a glint from the lantern.
	for s: float in BOTH:
		rows.clear()
		tones.clear()
		for j in 20:
			var t := float(j)/19.
			var x := .186+.113*pow(t,4.)-.067*sin(t*PI*1.51)
			var z := .48-.122*t+.04*cos(7.*t)-.19*smoothstep(.85,1.,t)
			var strip := PackedVector3Array()
			for i in 14:
				var a := TAU*i/14.
				var u := sin(a)
				var width := (.121+.029*sin(t*6.3))
				var crease := .028*sin(u*5.7+t*4.9)
				strip.append(Vector3(x*s+u*width+hand*.064*sin(t*TAU),
					.077+2.612*t+.037*u*s,z+.125*cos(a)+crease))
			rows.append(strip)
			tones.append(LIP if j==0 else CAST*.84)
		_loft(rows,tones)

func _cowl() -> void:
	var rows: Array[PackedVector3Array] = []
	var tones: Array[Color] = []
	# Each section is depth, half width, half height and elevation.
	var profile := [Vector4(-.361,.032,.058,3.28),Vector4(-.284,.248,.314,3.24),
		Vector4(-.124,.344,.478,3.232),Vector4(.126,.39,.545,3.211),
		Vector4(.35,.393,.54,3.214),Vector4(.536,.352,.473,3.182),
		Vector4(.625,.328,.442,3.173),Vector4(.637,.294,.403,3.17),
		Vector4(.602,.276,.384,3.16),Vector4(.449,.247,.339,3.17),
		Vector4(.231,.241,.293,3.185),Vector4(.154,.098,.177,3.22),
		Vector4(.136,.028,.062,3.224)]
	for i in profile.size():
		var k: Vector4 = profile[i]
		var points := PackedVector3Array()
		for j in strokes:
			var a := TAU*j/strokes
			var down := cos(a)
			var top := pow(maxf(0.,-down),9.)
			var gather := .026*cos(8.*a+.92*k.x)*maxf(.0,down)
			var sway := hand*(-.093*k.x+.024*down)
			points.append(Vector3(sway+k.y*sin(a)*(1.+.21*down+gather),
				k.w-k.z*(down-.108*top+gather),k.x+minf(1.,k.z*2.85)*(-.173*down+top*.042+gather)))
		rows.append(points)
		tones.append(LIP if i in [6,7] else (CAST if i<8 else (CAST*.49 if i==8 else RECESS)))
	_loft(rows,tones)
	paint(RECESS)
	rod(Y*3.221+Z*.064,Y*3.221+Z*.15,.13,-1.,16)
	# One continuous folded mantle over both shoulder seams.
	rows.clear()
	tones.clear()
	for i in 19:
		var t := float(i)/18.
		var r := .652-.337*t
		var lip := pow(.5+.5*cos(t*TAU*3.),2.)
		var points := PackedVector3Array()
		for j in strokes:
			var a := TAU*j/strokes
			var sag := pow(maxf(.0,cos(a)),2.)*(.369+.051*(1.-t))
			var roll := (.043-.019*smoothstep(.67,1.,t))*lip+.017*sin(6.*a+t*3.)
			points.append(Vector3(sin(a)*(r+roll),2.754+.384*t-sag+.041*sin(3.*a+hand),
				cos(a)*(.612-.236*t+roll)+.104-.086*smoothstep(.64,1.,t)))
		rows.append(points)
		tones.append(LIP if i==0 else (RECESS if i>=17 else CAST*(.58+lip*.68)))
	_loft(rows,tones)
	paint(LIP)
	var clasp := Vector3(0.,2.507,.748)
	ring(clasp,Z,.128,.019,24,6)
	paint(CAST*.41)
	rod(clasp-Z*.143,clasp,.122,-1.,24)
	paint(LIP)
	rod(clasp,clasp+Z*.037,.042,.024,9)
	for i in 8:
		var d := X.rotated(Z,i*TAU/8.)
		rod(clasp+d*.037+Z*.017,clasp+d*.119,.015,.007,6)

# Bent fingers close around the bail. Each section follows the curve
# over the knuckle, across the nail and back into the palm.
func _finger(fist: Vector3, s: float, j: int) -> void:
	var path := [Vector3(-.075,.008,.021),Vector3(-.092,.054,.028),
		Vector3(-.069,.11,.034),Vector3(-.047,.132,.032),
		Vector3(.002,.139,.029),Vector3(.025,.138,.033),
		Vector3(.078,.112,.031),Vector3(.094,.074,.026),
		Vector3(.064,.03,.019)]
	var rows: Array[PackedVector3Array] = []
	var tones: Array[Color] = []
	var length_scale := .84+.17*sin(1.13*j)
	for i in path.size():
		var k: Vector3 = path[i]
		var v: Vector3 = (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var normal := Vector3(0.,-v.y,v.x).normalized()
		var centre := fist+X*s*((j-1.5)*.054-.161*k.x)+Y*(k.x*length_scale+.012*(1-j))+Z*k.y
		var points := PackedVector3Array()
		for n in 10:
			var a := TAU*n/10.
			points.append(centre+k.z*(X*sin(a)+normal*cos(a)))
		rows.append(points)
		tones.append(CAST*(.83 if i in [3,6] else 1.))
	_loft(rows,tones)

func _palm(p: Vector3, radii: Vector3, tilt: float) -> void:
	# Discard the collapsed triangle at each longitudinal seam pole.
	const MERIDIANS := 12
	const BANDS := 8
	var start := _idx.size()
	ball(p,radii,MERIDIANS,BANDS,Basis(Z,tilt))
	var triangles := _idx.slice(start)
	_idx.resize(start)
	for j in range(0,triangles.size(),3):
		if j<MERIDIANS*6 and j%6==0: continue
		if j>=triangles.size()-MERIDIANS*6 and j%6!=0: continue
		_idx.append_array(triangles.slice(j,j+3))

func _sleeve(s: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var tones: Array[Color] = []
	var step := hand*s*.053
	var path := [Vector4(.404,2.798,.046,.19),Vector4(.548,2.65,.064,.239),
		Vector4(.598,2.37,.119,.218),Vector4(.557,2.148,.266,.249),
		Vector4(.493,2.079,.418,.294),Vector4(.432,2.112,.535,.278),
		Vector4(.368,2.176,.633,.245),Vector4(.288,2.236,.723,.214),
		Vector4(.239,2.257,.763,.228),Vector4(.21,2.269,.78,.198),
		Vector4(.211,2.264,.743,.15),Vector4(.299,2.202,.653,.094)]
	for i in path.size():
		var k: Vector4 = path[i]
		var points := PackedVector3Array()
		var tilt := smoothstep(.0,6.,i)
		var axis := Vector3(-s*.57*tilt,lerpf(-1.,.35,tilt),.17+.64*tilt).normalized()
		var side := axis.cross(X).normalized()
		var other := axis.cross(side)
		for j in strokes/2:
			var a := TAU*j*2./strokes
			var v := side*cos(a)+other*sin(a)
			v.y-=pow(maxf(.0,-v.y),2.)*.74*smoothstep(1.,4.,i)
			var centre := Vector3(s*k.x,k.y+step,k.z)
			points.append(centre+v*k.w*(1.+.117*sin(7.*a+.51*i)))
		rows.append(points)
		tones.append(LIP if i in [8,9] else (CAST if i<10 else RECESS))
	_loft(rows,tones)
	paint(CAST)
	var fist := Vector3(s*.116,2.264+step,.831)
	rod(fist+X*s*.24-Y*.071-Z*.24,fist,.106,.101,10,false)
	_palm(fist,Vector3(.154,.109,.11),s*.47)
	if not fine: return
	for j in 4: _finger(fist,s,j)
	_palm(fist+Y*.084+Z*.087,Vector3(.107,.045,.054),-s*.381)

func _bearer(side: float, detailed: bool) -> ArrayMesh:
	fine=detailed
	strokes=56 if fine else 32
	hand=side
	_robe()
	_cowl()
	for s: float in BOTH: _sleeve(s)
	paint(LIP)
	ring(WICK+Y*.594,Z,.128,.026,18,6)
	rod(WICK+Y*.341,WICK+Y*.486,.063,.034,8)
	for s: float in BOTH:
		turned(WICK,[Vector2(.272,s*.266),Vector2(.306,s*.307),Vector2(.294,s*.343),
			Vector2(.143,s*.417),Vector2(.083,s*.47),Vector2(.001,s*.502)],8)
		if fine: ring(WICK+Y*.331*s,Y,.288,.018,24,6)
	for i in 8:
		var d := Z.rotated(Y,TAU*i/8.)
		rod(WICK-Y*.297+d*.244,WICK+Y*.297+d*.244,.028,.021,6)
		if fine:
			for s: float in BOTH:
				rod(WICK+d*.24+Y*.131*s,WICK+d.rotated(Y,.7854)*.24+Y*.294*s,.013,-1.,5,false)
	return mesh()

static func install(b: Batch, lod: int) -> void:
	if lod>1: return
	if not b.palette.has("mourning_bronze"):
		var mat := ShaderMaterial.new()
		mat.shader=preload("mourning_bronze.gdshader")
		for texture_name in ["oxide_n","scraped","deposits","scratches"]:
			mat.set_shader_parameter(texture_name,b.palette.surface.get_shader_parameter(texture_name))
		b.palette.mourning_bronze=mat
	for s: float in BOTH:
		var key := "lamp_bearer_%s_%s"%[int(s),lod]
		if not b.palette.meshes.has(key): b.palette.meshes[key]=new()._bearer(s,lod==0)
		var foot := Vector3(9.717*s,1.656,25.504)
		var pose := Basis(Y,-s*.199)
		b.part(key,foot,Vector3.ONE,Color.WHITE,"mourning_bronze",pose)
		var glass := foot+pose*WICK
		b.part("turned",glass,Vector3(.422,.589,.422),Color("eeaa5d"),"glow")
		if lod==0:
			var light := OmniLight3D.new()
			light.light_color=Color("ffb464")
			light.light_energy=1.18
			light.light_size=.103
			light.light_specular=.32
			light.light_volumetric_fog_energy=1.46
			light.omni_range=3.27
			light.position=glass+pose.z*.106+b.shift
			light.distance_fade_enabled=true
			light.distance_fade_begin=46.
			light.distance_fade_length=22.
			b.root.add_child(light)
