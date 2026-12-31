extends RefCounted
## Detail meshes share the street shader. Coordinates are metres relative to
## the counter top, the bottom of a basket or a shop's existing prop anchor.
const Forge = preload("res://scripts/relay_forge.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BAMBOO := Color("c99351")
const SHADE := Color("735030")
const LACQUER := Color("632a20")
const TEAL := Color("629184")
const PORCELAIN := Color("d0d9cf")
const INDIGO := Color("224364")
const BRASS := Color("ae7946")
const ROPE := Color("ac8f65")
const IRON := Color("504944")

static func _line(f: Forge,p: Vector3,rad: float,thick:float,c: Color,n := 16) -> void:
	f.paint(c,.31,.05)
	f.ring(p,Y,rad,thick,n,4)

static func _join(f: Forge,base: int,n: int) -> void:
	for i in n:
		var k := base+i
		f._idx.append_array(PackedInt32Array([k,k+1,k+n+1,k+1,k+n+2,k+n+1]))

# A row of three tradesman's parcels. UV2.y distinguishes the front,
# unprinted side gussets and counter textiles from the caddy slips (zero).
static func parcels(f: Forge,p: Vector3,first: int) -> void:
	for j in 3:
		var page := first+j
		var phase := (page+.24)*4.27+p.x
		var at := p+Vector3((j-1)*.223,0.,.027*sin(phase))
		var turn := Basis(Y,.106*cos(phase)+.12*(1-j))
		var width := .092+.004*cos(phase*1.45)
		var height := .246+.023*sin(phase*.76)
		_parcel(f,at,turn,width,height,page)

static func _parcel(f: Forge,p: Vector3,b: Basis,w: float,h: float,page: int) -> void:
	# Eight creases and a bowed centre. The last sections pinch together
	# at the fold, then turn the paper forward over the printed face.
	const CORNERS := [Vector2(-.89,.82),Vector2(0,1.),Vector2(.89,.82),Vector2(1.,.53),
		Vector2(.99,-.73),Vector2(.78,-.97),Vector2(-.82,-1.),Vector2(-1.,-.59),Vector2(-1.,.48)]
	const SECTIONS := [Vector4(.88,0.,.75,0.),Vector4(1.,.072,1.,0.),
		Vector4(.986,.34,1.02,.01),Vector4(1.,.67,.87,.04),Vector4(1.01,.813,.52,.05),
		Vector4(.98,.946,.112,.06),Vector4(.975,.987,.047,.08),Vector4(.97,1.,.046,.143),
		Vector4(.964,.962,.041,.233)]
	var last := PackedVector3Array()
	for i in SECTIONS.size():
		var section: Vector4 = SECTIONS[i]
		var row := PackedVector3Array()
		for j in CORNERS.size():
			var corner: Vector2 = CORNERS[j]
			# Continue the same pressed crease around the tight top turn.
			var crease := sin(2.4*page+.78*mini(i,5)+4.7*j)
			var tip := section.y*section.y
			var x := w*(section.x*corner.x+.019*crease+.058*tip*sin(page))
			var y := h*section.y*(1.+.029*corner.x*cos(page*4.6)+.009*crease)
			var z := w*.62*(section.z*(corner.y+.036*crease)+section.w)
			row.append(p+b*Vector3(x,y,z))
		if i>0:
			for j in CORNERS.size():
				var k := (j+1)%CORNERS.size()
				var n := (row[k]-last[j]).cross(row[j]-last[k]).normalized()
				var printed := j<2 and i<=5
				var u := j*.5 if printed else 0.
				var right := u+.5 if printed else 1.
				var lo := 1.-clampf((SECTIONS[i-1].y-.027)/.887,0.,1.)
				var hi := 1.-clampf((section.y-.027)/.887,0.,1.)
				var key := Vector2(page,1. if printed else 2.)
				f.paint(Color("c4a06c").darkened(.07*cos(.47*j+page)),.83,0.,0.,30)
				var a := f._pos.size()
				f._v(last[j],n,Vector2(u,lo),key)
				f._v(last[k],n,Vector2(right,lo),key)
				f._v(row[k],n,Vector2(right,hi),key)
				f._v(row[j],n,Vector2(u,hi),key)
				f._idx.append_array(PackedInt32Array([a,a+2,a+1,a,a+3,a+2]))
		last = row
	# A folded binding covers the open edge and follows the actual tilt.
	f.paint(Color("91603e"),.79)
	f.rod(last[0],last[2],.0048,.0041,7)

# Bend a woven runner over the real counter edge. Use cloth length for
# the V coordinate, including the seam around the 16 mm radius turn.
static func runner(f: Forge,p: Vector3,page: int,width: float) -> void:
	const COLUMNS := 17
	var start := f._pos.size()
	var length := width*(.61+.061*sin(page*3.65))
	f.paint(Color.WHITE,.74,0.,0.,30)
	for j in 12:
		var a := clampf((j-1)*PI/8.,0.,PI*.5)
		var fall := maxf(0.,(j-5)/6.)
		var run := -.044 if j==0 else .016*sin(a)
		for i in COLUMNS+1:
			var u := float(i)/COLUMNS
			var phase := TAU*(2.6*u+.13*fall)+page*3.15
			var drape := fall*(length+.008*cos(phase*.37)+.006*sin(phase))
			var sag := .013*fall*sin(phase)
			var s := p+Vector3((u-.5)*width+.008*fall*cos(phase*.25),
				.003+.016*(cos(a)-1.)-drape,run+sag+.012*fall)
			var n := Vector3(-.212*fall*cos(phase)/width,cos(a),sin(a)).normalized()
			var v := (drape+.016*a+(.044 if j>0 else 0.))/(length+.069)
			f._v(s,n,Vector2(u,v),Vector2(page,3.))
		if j>0: _join(f,start+(j-1)*(COLUMNS+1),COLUMNS)

# Throw each vessel once in its local frame. The wheel is a little off
# centre, then finger pressure varies around the open lip. A shared phase
# keeps the inside and outside together, even through the glaze band.
static func _wheel(f: Forge,p: Vector3,profile: Array,n: int,c: Color,lip: int,
		bands: Dictionary,kind: int,print_band: Vector2,design := -1) -> void:
	var base := f._pos.size()
	var phase := p.dot(Vector3(7.26,17.67,-5.05))
	var height: float = profile[lip].y
	var radius: float = profile[lip].x
	var drift := Vector3(cos(phase),0,sin(phase))*minf(.004,.021*radius)
	var wave := minf(.0034,minf(.035*height,.023*radius))
	var kiln := c.lerp(Color("bca982"),.064+.062*sin(phase))
	var stride := n+1
	# Four paintings wrap the belly once, with the join behind the vessel.
	# Neighbours on a tray advance by one painting; cup and saucer match.
	var jar := kind==22
	var plate := kind==15
	var wide := jar or height>.115
	var pattern := posmod(roundi(p.x*(2. if wide else 4.))+roundi(p.z*(1.4 if jar else 3.))+int(not jar),4)
	if design>=0: pattern = design
	var register := .75+.102*sin(phase*1.32)
	if plate: radius = profile[5].x
	for i in profile.size():
		var row: Vector2 = profile[i]
		# The back of the lip and the inner wall are unpainted.
		var band := inverse_lerp(print_band.x,print_band.y,row.y/height) if i<=lip else 1.12
		if plate: band = smoothstep(7.,9.,float(i))
		var lift := smoothstep(.0,.88,row.y/height)
		var rim := maxf(0.,1.-absf(float(i-lip))*.37)
		var body := kiln
		if jar and i>lip: body = kiln.darkened(.28+.18*(i-lip))
		if bands.has(i): body = bands[i]
		if i<2: body = Color("89654b") if i==0 else Color("b69371")
		f.paint(body,.76 if i<2 else .22,0.,0.,0 if i<2 else kind)
		var pitch := .004*sin(76.*row.y+phase)
		for j in stride:
			var u := float(j)/n
			var a := TAU*(j%n)/n
			var side := Vector3(cos(a),0.,sin(a))
			var squeeze := cos(a*2.+phase)
			var press := sin(a*3.-phase)
			var wear := smoothstep(.57,.97,cos(a+phase*.83))
			var exposed := wear*rim
			var r := row.x*(1.+lift*(.013*squeeze+.006*press+pitch)-.012*exposed)
			var y := row.y+wave*rim*(.48*press+.51*sin(a+phase)-.72*wear)
			var point := p+drift*lift+side*r+Y*y
			var uv := Vector2(register-u,row.y/height)
			# Project from above so a saucer has no polar singularity.
			if plate: uv = Vector2(.5,.5)+Vector2(side.x,side.z)*(.5*row.x/radius)
			f._c = body.darkened(.024*squeeze+.033*press).lerp(Color("b68959"),.64*exposed)
			f._v(point,Y,uv,Vector2(pattern,band))
		if row.x==0.:
			for j in n:
				var k := base+(i-1)*stride+j
				f._idx.append_array(PackedInt32Array([k,k+1,k+stride]))
		elif i>0: _join(f,base+(i-1)*stride,n)
	# Differentiate the warped profile. Wrap at the UV seam, keeping the
	# duplicate vertices' normals identical. The centre of a bowl is flat.
	for i in profile.size():
		if profile[i].x==0.: continue
		var row := base+i*stride
		for j in stride:
			var k := row+j
			var slope := f._pos[k+stride if i<profile.size()-1 else k]-f._pos[k-stride if i>0 else k]
			var arc := f._pos[row+(j+1)%n]-f._pos[row+(j+n-1)%n]
			f._nor[k] = slope.cross(arc).normalized()

# Each profile follows the outside from the cut foot to the lip and then
# descends into the throat. Preserve the brush pattern through neck changes.
static func vase(f: Forge,p: Vector3,h: float,c: Color,form: int) -> void:
	var profile := [Vector2(.119,0),Vector2(.138,0),Vector2(.145,.009),Vector2(.145,.042),Vector2(.132,.048)]
	match form:
		0: # High shoulders, a short neck and a narrow mouth
			profile.append_array([Vector2(.16,.09),Vector2(.18,.24),Vector2(.205,.39),
				Vector2(.266,.595),Vector2(.275,.66),Vector2(.263,.73),Vector2(.236,.772),
				Vector2(.184,.81),Vector2(.098,.85),Vector2(.075,.885),Vector2(.071,.942)])
		1: # Pear body and trumpet lip
			profile.append_array([Vector2(.175,.064),Vector2(.217,.112),Vector2(.25,.201),
				Vector2(.257,.296),Vector2(.232,.405),Vector2(.181,.51),Vector2(.106,.64),
				Vector2(.079,.722),Vector2(.076,.821),Vector2(.087,.89),Vector2(.114,.949)])
		_:
			profile.append_array([Vector2(.199,.087),Vector2(.258,.154),Vector2(.294,.25),
				Vector2(.301,.355),Vector2(.276,.46),Vector2(.227,.543),Vector2(.142,.602),
				Vector2(.082,.658),Vector2(.068,.716),Vector2(.066,.89),Vector2(.079,.952)])
	var mouth: float = [.098,.145,.09][form]
	profile.append_array([Vector2(mouth,.981),Vector2(mouth+.003,.992),Vector2(mouth,.999),
		Vector2(mouth-.015,1.),Vector2(mouth-.02,.987),Vector2(.056,.925),Vector2(.051,.84)])
	for i in profile.size(): profile[i] *= h
	var register := [Vector2(.125,.796),Vector2(.085,.57),Vector2(.091,.581)]
	_wheel(f,p,profile,34,c,19,{17:Color("937345")},22,register[form])
	f.paint(Color("201913"),.7)
	f.rod(p+Y*(h*.842),p+Y*(h*.848),h*.058,h*.058,16)

# Model porcelain with a shadowed foot, rolled edge and a real interior.
static func _cup(f: Forge,p: Vector3,c: Color,full: bool,design := -1) -> void:
	_wheel(f,p,[Vector2(.026,0),Vector2(.033,0),Vector2(.035,.003),Vector2(.034,.011),
		Vector2(.051,.024),Vector2(.065,.064),Vector2(.066,.067),Vector2(.066,.071),
		Vector2(.065,.075),Vector2(.062,.076),Vector2(.06,.074),Vector2(.057,.062),
		Vector2(.056,.059),Vector2(.055,.056),Vector2(.047,.03),Vector2(.033,.02),
		Vector2(0,.02)],24,c,9,{6:INDIGO,12:c.lerp(Color("8e522c"),.41)},16,Vector2(.165,.832),design)
	if full:
		f.paint(Color("71351a"),.065,0.,0.,20)
		# Centre on the potter's offset wheel and bury the edge in the glaze.
		var phase := p.dot(Vector3(7.26,17.67,-5.05))
		var offset := Vector3(cos(phase),0.,sin(phase))*.0012
		f.drink(p+offset+Y*.061,.0587,24,Forge.Drink.TEA)

static func _plate(f: Forge,p: Vector3,r: float,c: Color,design := -1) -> void:
	_wheel(f,p,[Vector2(.46,0)*r,Vector2(.53,0)*r,Vector2(.55,.018)*r,Vector2(.55,.07)*r,
		Vector2(.91,.163)*r,Vector2(1.,.239)*r,Vector2(.965,.253)*r,Vector2(.92,.225)*r,
		Vector2(.89,.208)*r,Vector2(.84,.18)*r,Vector2(.58,.12)*r,Vector2(.0,.106)*r],
		28,c,6,{8:INDIGO},15,Vector2(0.,1.),design)

static func teapot(f: Forge,p: Vector3,angle: float,c: Color) -> void:
	var axis := Basis(Y,angle)
	var spout := axis.x
	_wheel(f,p,[Vector2(.067,0),Vector2(.077,0),Vector2(.08,.004),Vector2(.08,.014),
		Vector2(.091,.021),Vector2(.115,.033),Vector2(.118,.035),Vector2(.121,.038),
		Vector2(.134,.061),Vector2(.139,.086),Vector2(.137,.113),
		Vector2(.128,.135),Vector2(.117,.155),Vector2(.102,.169),Vector2(.077,.182),
		Vector2(.074,.187),Vector2(.074,.196),Vector2(.068,.198),
		Vector2(.078,.202),Vector2(.078,.208),Vector2(.047,.224),Vector2(.0,.231)],
		32,c,17,{6:INDIGO,17:Color("311e16"),18:BRASS},16,Vector2(.192,.871))
	f.paint(c,.23,0.,0.,23)
	# One thrown knob. The fillet sits in the lid; the neck narrows below
	# the rolled lip and the shallow dimple catches the glaze at its crown.
	f.turned(p,[Vector2(.026,.226),Vector2(.023,.231),Vector2(.016,.233),
		Vector2(.011,.237),Vector2(.012,.241),Vector2(.019,.244),
		Vector2(.024,.248),Vector2(.025,.251),Vector2(.023,.255),
		Vector2(.016,.258),Vector2(.009,.258),Vector2(.005,.256),Vector2(0,.255)],22)
	var base := f._pos.size()
	var end := Vector3.ZERO
	var tangent := Vector3.ZERO
	for i in 13:
		var t := i/12.
		end = p+spout*(.105+.15*t)+Y*(.081+.116*t*t*(2.55-1.55*t))
		tangent = (spout*.15+Y*(.116*t*(5.1-4.65*t))).normalized()
		var radius := .020+.032*pow(1.-t,2.)+.003*smoothstep(.83,1.,t)
		for j in 17:
			var a := TAU*j/16.
			var side := axis.z*cos(a)+axis.z.cross(tangent)*sin(a)
			f._v(end+side*radius,(side+tangent*(1.-t)*.28).normalized(),Vector2(a*radius,t*.18),Vector2.ONE)
		if i>0: _join(f,base+(i-1)*17,16)
	# Roll the last cross section into the actual throat. The underside
	# turns back into the spout instead of meeting a flat disc at the end.
	for section: Vector2 in [Vector2(.022,.002),Vector2(.019,.0034),
			Vector2(.016,.002),Vector2(.015,-.002),Vector2(.014,-.012),Vector2(.013,-.027)]:
		var start := f._pos.size()-17
		var occluded := smoothstep(0.,.027,-section.y)
		f.paint(c.darkened(.87*occluded),.23+.42*occluded,0.,0.,23)
		for j in 17:
			var a := TAU*(j%16)/16.
			var side := axis.z*cos(a)+axis.z.cross(tangent)*sin(a)
			var normal := (tangent*maxf(section.y,0.)+side*(section.x-.019)).normalized()
			f._v(end+tangent*section.y+side*section.x,normal,Vector2(TAU*j/16.*section.x,.18+section.y),Vector2.ONE)
		_join(f,start,16)
	# Pressed strap, thicker where the clay was thumbed into the body.
	var loop := f._pos.size()
	for i in 25:
		var t := i/24.
		var a := t*PI
		# Press both ends into the thrown shoulder, below the removable lid.
		var reach := .107+.143*sin(a)-.032*t
		var location := p-spout*reach+Y*(.106-.055*cos(a))
		var path := (-spout*(.143*PI*cos(a)-.032)+Y*(.055*PI*sin(a))).normalized()
		var width := .014+.009*pow(cos(a),6.)
		f.paint(c.lerp(Color("ad895e"),.32*sin(a)),.33,0.,0.,23)
		for j in 11:
			var b := TAU*j/10.
			var normal := axis.z*cos(b)+axis.z.cross(path)*sin(b)
			f._v(location+normal*width,normal,Vector2(width*b,.32*t),Vector2.ONE)
		if i>0: _join(f,loop+(i-1)*11,10)
	f.paint(Color("281611"),.55)
	f.rod(end-tangent*.031,end-tangent*.026,.014,.0135,16)

# A damp foot leaves a partial print. The two edges lose contact at
# different rates, with a thicker tide line on the downhill side.
static func cup_mark(f: Forge,p: Vector3,r: float,a: float) -> void:
	var base := f._pos.size()
	var stain := Color("482611")
	for i in 23:
		var u := float(i)/22.
		var q := a+5.27*u
		var d := Vector3(cos(q),0.,sin(q))
		var breadth := r*pow(maxf(0.,sin(PI*u)),.58)*(.106+.046*sin(5.*q)+.029*sin(13.*q))
		var ring := r*(1.+.026*cos(7.*q))
		f.paint(stain.lightened(.085+.032*sin(q*2.)),.59)
		f._v(p+d*(ring-breadth),Y,Vector2(q*r,.0),Vector2.ONE)
		f.paint(stain,.42)
		f._v(p+d*(ring+breadth*.48),Y,Vector2(q*r,breadth),Vector2.ONE)
		if i>0: _join(f,base+2*(i-1),1)
	for j in 3:
		var q := a+.22*j
		var spot := p+Vector3(cos(q),0.,sin(q))*r*(1.42+j*.17)
		f.paint(stain,.26+.09*j)
		f.ball(spot,Vector3(.005-j*.001,.0008,.003),7,3,Basis(Y,-q))

# The tray has a shallow cloud-shaped apron on the long sides and two
# raised grips cut from the end boards. Sweep the eased top edge through
# both shoulders so that there is a real opening below either handle.
static func _apron(f: Forge,p: Vector3,b: Basis,handle: bool) -> void:
	var half := .289 if handle else .407
	var lengths := PackedFloat32Array([0.,.053,.076,.089,.104,.118,.141,.194,.268,half])
	var points := PackedFloat32Array()
	for i in range(lengths.size()-1,0,-1): points.append(-lengths[i])
	points.append_array(lengths)
	var rows: Array[PackedVector3Array] = []
	var phase := p.dot(Vector3(17.34,2.03,-18.25))
	for x in points:
		var grip := 1.-smoothstep(.072,.124,absf(x))
		var palm := 1.-smoothstep(.0,.213,absf(x))
		var shoulder := 1.-smoothstep(.006,.041,absf(absf(x)-.107))
		var worn := .00094*sin(49.*x+phase)*palm
		var high := .064+.002*shoulder+worn
		var low := .011+.004*shoulder+.007*palm
		if handle:
			high += grip*.029+palm*.009
			low += grip*.053
		else:
			high -= grip*.007
			low += grip*.009
		var width := .01+worn*.51
		rows.append(PackedVector3Array([
			Vector3(x,low,-width), Vector3(x,low,width-.002),
			Vector3(x,low+.002,width),Vector3(x,high-.005,width),
			Vector3(x,high-.001,width-.002),Vector3(x,high,width-.005),
			Vector3(x,high,-width+.003),Vector3(x,high-.003,-width)]))
	f.paint(Color("883829").darkened(.069*cos(phase)),.37,0.,0.,28)
	for j in 8:
		var k := f._pos.size()
		var top := j==0 or j==5
		for i in rows.size():
			var a := rows[i][j]
			var e := rows[i][(j+1)%8]
			var tangent := rows[mini(i+1,rows.size()-1)][j]-rows[maxi(i-1,0)][j]
			var n := b*tangent.cross(e-a).normalized()
			for q: Vector3 in [a,e]:
				var uv := Vector2(q.x,q.z if top else q.y-.038)
				f._v(p+b*q,n,uv,Vector2(half,.01 if top else .034))
			if i>0: _join(f,k+2*(i-1),1)
	if handle:
		# Rattan bindings keep a split from running through the two grips.
		for s: float in [-1.,1.]:
			for i in 3:
				f.paint(ROPE.darkened(.09+.075*i),.67,0.,0.,19)
				var ctr := p+b.x*s*(.044+i*.005)+Y*.086
				f.ring(ctr,b.x,.0146,.0024,12,4)
	else:
		# Corner shoes wrap around each exposed end grain. Shallow pegs
		# secure the crosspieces through the apron, above the four feet.
		for s: float in [-1.,1.]:
			var end := p+b.x*(s*.407)
			f.paint(Color("78532e"),.46,.46)
			f.bevel(end+Y*.037,Vector3(.004,.053,.021),b,.0015)
			f.bevel(end-b.x*(s*.021)+Y*.036+b.z*.0107,Vector3(.045,.036,.003),b,.001)
			f.paint(BRASS,.31,.69)
			for u: float in [.009,.032]:
				var pin := end-b.x*(s*u)+Y*.036
				f.rod(pin+b.z*.011,pin+b.z*.014,.0048,.0041,8)

static func _tea_tray(f: Forge,p: Vector3) -> void:
	f.paint(Color("522419"),.42,0.,0.,28)
	f.bevel(p+Y*.029,Vector3(.776,.018,.58),Basis.IDENTITY,.004)
	for s: float in [-1.,1.]:
		_apron(f,p+Z*s*.299,Basis(Y,0. if s>0. else PI),false)
		_apron(f,p+X*s*.397,Basis(Y,s*PI*.5),true)
		f.paint(SHADE,.68,0.,0.,1)
		f.bevel(p+Z*s*.277+Y*.043,Vector3(.753,.01,.019),Basis.IDENTITY,.002)
		for t: float in [-1.,1.]:
			f.paint(Color("542715"),.58,0.,0.,28)
			f.bevel(p+Vector3(s*.368,.011,t*.27),Vector3(.072,.022,.066),Basis.IDENTITY,.006)
	for i in 19:
		# Tea drips into the slats below the spout. Keep the tops coplanar.
		var stain := smoothstep(13.,18.,float(i))
		f.paint(SHADE.darkened(.06*sin(i*2.)+.26*stain),.74-.24*stain,0.,0.,1)
		var x := (i-9)*.039+.0008*sin(i*1.74)
		f.bevel(p+X*x+Y*.044,Vector3(.034+.001*sin(i),.012,.534),Basis.IDENTITY,.0016)

static func tea(f: Forge,p: Vector3) -> void:
	cup_mark(f,p+Vector3(-.202,.00086,.392),.034,2.36+p.x)
	_tea_tray(f,p)
	var table := p+Y*.05
	teapot(f,table+Vector3(.133,0,-.076),.47,TEAL)
	var first := posmod(roundi(p.x*3.+p.z*5.),4)
	for i in 3:
		var q := table+Vector3(.203-i*.219,0,.167+sin(i*4.)*.022)
		var design := (first+i)%4
		_plate(f,q,.091,PORCELAIN,design)
		_cup(f,q+Y*.0104,PORCELAIN,i!=1,design)
	_cup(f,table+Vector3(-.207,0,-.081),TEAL,false,(first+3)%4)
	f.paint(BAMBOO,.68)
	for i in 2:
		var a := table+Vector3(-.36,.006,-.236+i*.02)
		f.rod(a,a+Z*.055+X*.28-Y*.003,.006,.003,6)

# A steamed bun follows a folded profile and pinches shut at the crown.
static func _bun(f: Forge,p: Vector3,yaw: float,r: float) -> void:
	const N := 20
	var base := f._pos.size()
	for i in 7:
		var u := i/6.
		var h := r*(.89+.89*sin((u-.5)*PI))
		var radius := r*sqrt(maxf(.0001,1.-pow((u-.5)*1.98,2.)))
		for j in N+1:
			var a := j*TAU/N+yaw
			var pinch := smoothstep(.35,.84,u)*(.5+.5*cos(a*8.+u*4.))
			var n := Vector3(cos(a),0,sin(a))
			var t := Vector3(-sin(a),0,cos(a))
			var top := h-r*(.103*pinch+.13*smoothstep(.84,1.,u))
			var point := p+n*radius*(1.-.23*pinch)+Y*top
			var normal := (n*(1.-u*.45)+Y*(u-.48)*3.3+t*(pinch-.5)*u).normalized()
			f.paint(Color("efd9ac").darkened(.19*pinch+.19*(1.-u)),.79,0.,0.,17)
			f._v(point,normal,Vector2(a*r,top),Vector2.ONE)
		if i>0: _join(f,base+(i-1)*(N+1),N)
	f.paint(Color("c4ae89"),.73)
	f.ball(p+Y*r*1.57,Vector3(.13,.07,.13)*r,5,3)

static func steamer(f: Forge,p: Vector3,tiers: int) -> void:
	for t in tiers:
		var row := p+Y*t*.139
		f.paint(BAMBOO.darkened(.046*t),.76,0.,0.,14)
		f.turned(row,[Vector2(.32,.0),Vector2(.323,.124),Vector2(.328,.139),
			Vector2(.307,.139),Vector2(.302,.028),Vector2(0,.028)],22)
		for h in [.016,.121]: _line(f,row+Y*h,.323,.008,SHADE,22)
		for j in 6:
			var b := Basis(Y,j*TAU/6.)
			f.paint(SHADE,.71)
			f.box(row+b.z*.324+Y*.064,Vector3(.013,.108,.006),b)
	var top := p+Y*((tiers-1)*.139+.028)
	f.paint(Color("b0885d"),.76)
	for j in 11:
		var x := (j-5)*.051
		f.box(top+X*x+Y*.007,Vector3(.043,.014,2.*sqrt(.292*.292-x*x)))
	for j in 7:
		var a := TAU*j/6.+.33*tiers
		var centre := top+Vector3(cos(a),0,sin(a))*(.186 if j<6 else .0)
		_bun(f,centre+Y*.014,j*.41,.073+.006*sin(j*7.))

static func cakes(f: Forge,p: Vector3) -> void:
	_plate(f,p,.31,PORCELAIN)
	for i in 7:
		var a := TAU*i/6.+.064*cos(4.*i)
		var body := p+Y*(.04 if i!=6 else .033)+Vector3(sin(a),0,cos(a))*((.178+.008*sin(i*6.7)) if i!=6 else 0.)
		var stamp := posmod(i*5+roundi(7.*p.z+2.*p.x),9)
		f.paint(Color("be722e").darkened(.12*sin(7.*i)),.62,0.,0.,31)
		var start := f._pos.size()
		f.turned(body,[Vector2(.061,.0),Vector2(.074,.012),Vector2(.073,.032),Vector2(.066,.044),
				Vector2(.058,.053),Vector2(.045,.057),Vector2(.031,.061),Vector2(.0,.062)],20)
		# A continuous top projection across the lathe pole, rotated for
		# each cake. Side crust darkens toward the underside.
		for v in range(start,f._pos.size()):
			var local := f._pos[v]-f.at*body
			f._uv[v] = Vector2(.5,.5)+Vector2(local.x,local.z).rotated(a+.13*i)/.152
			f._uv2[v] = Vector2(stamp,local.y)
		# Crimp the outer crust without disturbing the stamped centre.
		for v in range(start,start+6*21):
			var q := v-start
			var fold := cos(TAU*9.*(q%21)/20.+a+.15*(q/21))
			var delta := f._pos[v]-f.at*body
			var d := Vector3(delta.x,0,delta.z).normalized()
			f._pos[v] += d*.003*fold
			f._nor[v] = (f._nor[v]+Y*.19*fold).normalized()
		if stamp not in [1,7]: continue
		for j in 9:
			var q := body+Y*(.062-j*.00031)+Basis(Y,j*2.4+i).z*.0106*sqrt(j)
			f.paint(Color("f8d492") if j%5 else Color("633718"),.75)
			f.ball(q,Vector3(.006,.0019,.0025),5,3,Basis(Y,a+j*8.1))

static func fish(f: Forge,p: Vector3,angle: float,length: float,shade: Color,skin := 0,bend := 0.) -> void:
	var b := Basis(Y,angle)
	var profile := [Vector2(-.49,.004),Vector2(-.466,.049),Vector2(-.41,.088),Vector2(-.28,.134),
		Vector2(-.13,.154),Vector2(.074,.143),Vector2(.251,.09),Vector2(.353,.035),
		Vector2(.487,.124)]
	var start := f._pos.size()
	for i in profile.size():
		var band: Vector2 = profile[i]
		var slope: Vector2 = profile[mini(i+1,profile.size()-1)]-profile[maxi(i-1,0)]
		var tail := i==profile.size()-1
		for j in 17:
			var a := j*TAU/16.
			var u := maxf(.0,band.x+.08)
			var nx := .0 if tail else -.68*slope.y/slope.x
			var normal := b*Vector3(nx-2.*u*bend*cos(a),sin(a),cos(a)*(.13 if tail else .68)).normalized()
			var notch := .089*(1.-absf(cos(a))) if tail else .0
			var q := Vector3(band.x-notch,band.y*sin(a)*(.13 if tail else .68),band.y*cos(a))
			q.z += bend*u*u
			q.y -= .077*smoothstep(.25,.48,band.x)
			var tint := shade.lerp(Color("d6cfb6"),smoothstep(-.53,.93,cos(a)))
			f.paint(tint.darkened(.24 if i>6 else .0),.27,.26,0.,18)
			f._v(p+b*q*length,normal,Vector2(band.x,a*.11),Vector2(posmod(skin,3),cos(a)*.5+.5))
		if i>0: _join(f,start+(i-1)*17,16)
	var eye := p+b*Vector3(-.399,.061,-.017)*length
	f.paint(Color("b0a788"),.26,.21)
	f.ball(eye,Vector3.ONE*(length*.023),7,4)
	f.paint(Color("182022"),.16)
	f.ball(eye+Y*length*.016,Vector3.ONE*(length*.014),6,4)
	if absf(bend)>.01:
		# Raised opalescent eye and the lip behind the gill cover.
		f.paint(Color("cedad7"),.16,.19)
		f.ball(eye+b*Vector3(.005,.028,-.004)*length,Vector3.ONE*(length*.0049),5,3)
		var last := Vector3.ZERO
		for j in 8:
			var a := lerpf(.31,2.79,j/7.)
			var gill := p+b*Vector3(-.323+.036*sin(a),.093*sin(a),.126*cos(a))*length
			if j:
				f.paint(Color("46514b"),.19,.22)
				f.rod(last,gill,.007*length,.005*length,5,false)
			last=gill
	f.paint(shade,.36,.16)
	for i in 6:
		var t := i/5.
		var root := p+b*Vector3(-.224,.098,.021)*length
		var tip := p+b*Vector3(-.066-.041*t,.085,.075+.066*t)*length
		f.paint(shade.lightened(.04*t),.42,.11)
		f.rod(root,tip,.012*length,.0035*length,4,false)

static func fish_board(f: Forge,p: Vector3,serving := false) -> void:
	var phase := p.x*11.+p.z*7.
	var inverse := f.at.affine_inverse()
	# End-grain chopping block with two through dowels. Most cuts cluster
	# at the working edge; intermittent scoring catches light on one side.
	for j in 5:
		var first := f._pos.size()
		f.paint(BAMBOO.darkened(.19+.14*sin(phase+j*4.2)),.67,0.,0.,32)
		f.bevel(p+X*(j-2)*.163+Y*.029,Vector3(.162,.058,.734+.009*cos(j+phase)),Basis.IDENTITY,.004)
		for k in range(first,f._pos.size()):
			# One wet patch across joints. Do not project onto the table,
			# vertical edges or undersides of the chopping boards.
			var point := inverse*f._pos[k]-p
			f._uv2[k]=Vector2(point.x+(5. if serving else 3.),point.z)
			if point.y<.053: f._uv2[k].y+=1.5
	for s: float in [-1.,1.]:
		var pin := p+X*.406*s+Y*.029
		for v: float in [-.276,.26]:
			f.paint(SHADE,.74)
			f.rod(pin+Z*v,pin+Z*v+X*.003*s,.011,.009,8)
	for j in 20:
		var a := phase+j*2.43
		var nick := p+Vector3(-.084+.197*cos(a),.05845,.304+.028*sin(2.8*a))
		var end := nick+Vector3(.024+.043*sin(2.06*a),0,-.055-.031*sin(a))
		f.paint(Color("412517"),.38)
		f.rod(nick,end,.0017,.00042,4,false)
	# The seller has lifted one fish onto the plate, leaving an empty wet
	# patch on the right block. Loose scales remain at the cut end.
	var stock := [Vector4(-.087,-.246,.49,.057),Vector4(-.04,-.082,.422,3.25),
		Vector4(-.12,.079,.467,-.039),Vector4(-.056,.236,.343,2.97)]
	if serving:
		stock = [Vector4(-.116,-.219,.51,3.39),Vector4(-.049,.018,.407,-.24),Vector4(-.135,.217,.352,3.18)]
	for i in stock.size():
		var item: Vector4 = stock[i]
		var center := p+Vector3(item.x,.058+.102*item.z,item.y)
		var shade: Color = [Color("3c4c4d"),Color("738586"),Color("34545b"),Color("9c886e")][i]
		fish(f,center,item.w,item.z,shade,i+roundi(phase),.24*cos(i*2.2+phase))
	if serving:
		for j in 19:
			var t := j*2.4
			var spot := p+Vector3(.096+.075*cos(t),.059,.21+.092*sin(1.91*t))
			f.paint(Color("a9bdaf").darkened(.21+.16*cos(t)),.19,.46)
			f.ball(spot,Vector3(.006,.0018,.004),5,3,Basis(Y,t))
	f.paint(IRON,.38,.48)
	var rot := Basis(Y,-.25+.101*sin(phase))
	var blade := p+Vector3(.281,.063,.075)
	f.bevel(blade,Vector3(.114,.009,.205),rot,.003)
	f.paint(Color("c3bbaa"),.28,.71)
	f.bevel(blade-rot.x*.058,Vector3(.014,.003,.198),rot,.001)
	var grip := blade+rot.x*.034+Y*.011+rot.z*.085
	f.paint(SHADE,.71,0.,0.,1)
	f.rod(grip,grip+rot.z*.162,.018,.021,9)
	f.paint(BRASS,.43,.54)
	f.rod(grip,grip+rot.z*.021,.021,.021,9)
	for v: float in [.043,.141]:
		var rivet := grip+rot.z*v
		f.rod(rivet+Y*.016,rivet+Y*.021,.005,.004,7)

# Split cane passes alternately inside and outside an even set of stakes.
# Four faces around each strip give the shadow pass the same openings as
# the colour pass, including the edge seen when the sun grazes the basket.
const STAKES := 32
const COURSES := 18
const WITHE := [Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]

static func _withe(f: Forge,p: Vector3,row: int) -> void:
	var base := .064+.032*row
	var radius := .352+.202*base
	var half := .0096+.0012*cos(row*2.49)
	var weave := .0108 if row%2==0 else -.0108
	f.paint(BAMBOO.darkened(.13+.065*sin(row*1.963)),.76,0.,0.,14)
	var begin := f._pos.size()
	for i in STAKES*2+1:
		var a := PI*i/STAKES
		var outward := Vector3(sin(a),0.,cos(a))
		var tangent := Vector3(cos(a),0.,-sin(a))
		var phase := i*PI*.5
		var roll := weave*cos(phase)
		var slope := -weave*STAKES*.5*sin(phase)/radius
		var h := base+.0024*sin(4.*a+row*.7)+.0012*sin(a*7.-row)
		var n := (outward-tangent*slope-Y*.202).normalized()
		for corner: Vector2 in WITHE:
			var height := h+half*corner.y
			var r := .352+height*.202+roll+.0029*corner.x
			var normal := (n*corner.x+Y*.39*corner.y).normalized()
			f._v(p+outward*r+Y*height,normal,Vector2(a*radius,height),Vector2(7.,0.))
		if i==0: continue
		for j in 4:
			var start := begin+(i-1)*4
			var a0 := start+j
			var a1 := start+(j+1)%4
			f._idx.append_array(PackedInt32Array([a0,a1,a0+4,a0+4,a1,a1+4]))

static func basket(f: Forge,p: Vector3) -> void:
	# Only the base, fish tray and binding lip are closed. The middle of
	# the hamper is hollow all the way through to the weave on the far side.
	f.paint(BAMBOO.darkened(.2),.83,0.,0.,14)
	var old := f.pivot
	f.pivot = Vector2(7.,0.)
	f.rod(p,p+Y*.04,.35,.359,STAKES)
	f.turned(p,[Vector2(.479,.632),Vector2(.491,.714),Vector2(.506,.759),
		Vector2(.474,.759),Vector2(.44,.649),Vector2(0,.636)],STAKES)
	f.pivot = old
	for row in COURSES: _withe(f,p,row)
	for i in STAKES:
		var b := Basis(Y,i*TAU/STAKES)
		f.paint(BAMBOO.darkened(.13+.08*sin(i)),.77)
		f.rod(p+b.z*.357+Y*.023,p+b.z*.499+Y*.731,.009,.009,6,false)
	for i in 7:
		var h: float = [.042,.114,.282,.475,.664,.712,.753][i]
		_line(f,p+Y*h,.352+h*.202,.012 if i<5 else .021,SHADE.lightened(.1),24)
	for s in [-1.,1.]:
		f.paint(ROPE,.81,0.,0.,19)
		f.ring(p+X*.481*s+Y*.687,X,.112,.016,14,5)
	for i in 6:
		var q := p+Y*(.681+.013*(i%2))+Basis(Y,i*1.28).z*(.255 if i!=5 else .0)
		fish(f,q,i*1.28,.417+.04*cos(i),Color("375557"),i)

static func hawser(f: Forge,p: Vector3) -> void:
	var last := p+X*.163+Y*.046
	for i in range(1,107):
		var a := i*.28
		var r := .163+i*.0034
		var q := p+Vector3(cos(a)*r,.042+.003*sin(a*3.),sin(a)*r*.93)
		f.paint(ROPE.darkened(.13+.09*sin(a*3.)),.85,0.,0.,19)
		f.rod(last,q,.043,.043,6,false)
		last = q
	f.pipe([last,last+X*.096-Y*.001,p+Vector3(.65,.043,-.275),p+Vector3(.79,.043,.024)],.038,5)

static func _leaf_bed(p: Vector3) -> float:
	# Same cross section as settlement_street._roadbed. Straddling leaves
	# span the grate while each extremity meets the curb or the water.
	var d := absf(p.x)
	if d<.178 and absf(p.z)<.54: return .072
	if d<.096: return .016
	if d<.117: return lerpf(.016,.05,inverse_lerp(.096,.117,d))
	if d<.145: return lerpf(.05,.058,inverse_lerp(.117,.145,d))
	return lerpf(.058,.052,clampf(inverse_lerp(.145,.23,d),0.,1.))

static func sweep(f: Forge,p: Vector3,key: int,drain := false) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = key
	for i in 53:
		var yaw := dice.randf()*TAU
		var length := dice.randf_range(.058,.138)
		var base := p+Vector3(dice.randfn(0.,.47),dice.randf_range(.0,.007),dice.randfn(0.,.196))
		if drain: base.y = _leaf_bed(base)+.0018
		var b := Basis(Y,yaw)
		f.paint(Color("9e562b").lerp(Color("c9a464"),dice.randf()).darkened(.24*dice.randf()),.84,0.,0.,21)
		var k := f._pos.size()
		for j in 4:
			for side in [-1.,1.]:
				var point: Vector3 = base+b.x*(sin(PI*j/3.)*length*side*.241)+b.z*(j*length/3.)
				if drain: point.y = _leaf_bed(point)+.0016
				var curl: float = .004*sin(37.*yaw+float(j)+side*.79)
				point.y += .0074*absf(float(j)-1.5)+curl
				f._v(point,(Y+b.x*side*.23).normalized(),Vector2(side*.5,float(j)/3.),Vector2.ONE)
		for j in 3: _join(f,k+j*2,1)
		if i%6 == 0:
			f.paint(SHADE,.81)
			f.rod(base,base+b.z*length*2.16,.006,.002,4,false)
