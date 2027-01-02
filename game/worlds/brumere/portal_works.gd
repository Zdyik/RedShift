extends "res://scripts/relay_forge.gd"
## Station masons' patterns. Positive Z faces the square. The two-centred
## hoods enclose the original ironwork, glass, nameboard and lit fanlight.
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const DARK := Color("52514a")
const BED := Color("796e60")
const HIGH := Color("90816c")
const IRON := Color("303635")
const PORCH := Vector3(0.,8.,23.1)
const PAVING := .12
const WASH := [Color("817464"),Color("746556"),Color("837d6d"),Color("736d67"),Color("776c60")]
var coarse := PackedInt32Array()

func _pattern() -> ArrayMesh:
	var result := ArrayMesh.new()
	var levels := {} if coarse.is_empty() else {.048:coarse}
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],levels,FORM)
	return result

func _shade(value: float) -> void:
	paint(Color(value,value,value))

# An order is a cross-section running from the soffit out to the drip.
# Each knot specifies half-width, rise, projection and sheltered colour.
# Adjacent arcs meet at their common crown without stacked boxes or gaps.
func _point(k: Vector4, t: float) -> Vector3:
	var radius := (k.x*k.x+k.y*k.y)/ (2.*k.x)
	var a := 2.*atan(k.x/k.y)*(1.-absf(t-1.))
	return Vector3((k.x+radius*(cos(a)-1.))*signf(1.-t),radius*sin(a),k.z)

func _order(o: Vector3, profile: Array, cells: int, joints := false) -> void:
	var last: Array[Vector3] = []
	for k: Vector4 in profile: last.append(o+_point(k,0.))
	for i in 2*cells:
		var tint := .91+.081*sin(i*8.231)
		for split: float in ([.951,1.] if joints else [1.]):
			var next: Array[Vector3] = []
			for k: Vector4 in profile: next.append(o+_point(k,(i+split)/cells))
			for j in profile.size()-1:
				var base := _pos.size()
				var n := (last[j+1]-last[j]).cross(next[j]-last[j]).normalized()
				var seam := .44 if joints and split==1. else 1.
				_shade(tint*profile[j].w*seam)
				for p: Vector3 in [last[j],next[j],last[j+1],next[j+1]]:
					_v(p,n,Vector2(p.x,p.y),Vector2.ONE*1000.)
				_idx.append_array(PackedInt32Array([base,base+1,base+2,base+2,base+1,base+3]))
			last=next

func _foil(o: Vector3, radius: float, bead: float, petals: int) -> void:
	var r := radius/(1.+1./sin(PI/petals))
	var half := PI*.5+PI/petals
	for i in petals:
		var a := TAU*i/petals+PI*.5
		var c := o+X.rotated(Z,a)*(radius-r)
		ring(c,Z,r,bead,9,5,a+PI-half,a+PI+half)

func _portal() -> ArrayMesh:
	# The inner roll still sits just outside the gaslights. The outer
	# orders climb clear of the barrel and return into its brickwork.
	_order(Vector3.ZERO,[
		Vector4(8.56,8.55,-.64,.47),Vector4(8.56,8.55,.66,.89),
		Vector4(8.64,8.66,.80,1.21),Vector4(8.81,8.85,.80,.63),
		Vector4(8.88,8.94,.68,.42),Vector4(9.01,9.11,.68,.64),
		Vector4(9.08,9.19,1.02,.96),Vector4(9.21,9.39,1.13,1.28),
		Vector4(9.31,9.53,1.09,.66),Vector4(9.44,9.72,.80,.36),
		Vector4(9.55,9.89,.80,.79),Vector4(9.61,10.00,1.27,1.27),
		Vector4(9.72,10.13,1.27,.34),Vector4(9.78,10.24,1.08,.52),
		Vector4(10.49,11.82,1.08,.33),Vector4(10.51,11.87,1.56,1.21),
		Vector4(10.64,12.02,1.68,.93),Vector4(10.87,12.28,1.68,1.12),
		Vector4(10.99,12.43,1.49,.67),Vector4(10.99,12.43,-1.24,.39),
		Vector4(10.39,10.39,-1.24,.49)],16,true)
	# An open outer gable, carried on short ribs above the solid arch.
	_order(Vector3.ZERO,[
		Vector4(11.037,14.48,.12,.38),Vector4(11.037,14.48,1.42,.71),
		Vector4(11.10,14.59,1.56,1.19),Vector4(11.205,14.71,1.56,.43),
		Vector4(11.218,14.75,1.763,1.06),Vector4(11.38,14.985,1.763,1.21),
		Vector4(11.513,15.087,1.415,.78),Vector4(11.513,15.087,.12,.42),
		Vector4(11.037,14.48,.12,.32)],18,true)
	coarse = _idx.duplicate()
	_crest()
	# Foiled recesses diminish towards the springers.
	# Keep their rims in the square view after the small cusps fade.
	for s: float in BOTH:
		for i in 10:
			var t := .289+i*.071
			var q := _point(Vector4(10.14,11.03,1.107,1.),1.+s*(1.-t))
			var r := .244+.252*t*t
			_shade(1.18)
			_foil(q,r,.057,4)
			_shade(.752)
			var rim := _idx.size()
			ring(q,Z,r+.047,.044,18,5)
			coarse.append_array(_idx.slice(rim))
	var key := _idx.size()
	_shade(1.03)
	bevel(Y*11.14+Z*1.365,Vector3(.716,2.24,.604),Basis.IDENTITY,.119)
	coarse.append_array(_idx.slice(key))
	_shade(.4)
	rod(Y*11.25+Z*1.661,Y*11.25+Z*1.711,.442,-1.,12)
	_shade(1.32)
	_foil(Y*11.25+Z*1.758,.428,.067,4)
	return _pattern()

func _crest() -> void:
	const INNER := Vector4(10.99,12.43,1.14,1.)
	const OUTER := Vector4(11.037,14.48,1.14,1.)
	const STEP := .087
	for s: float in BOTH:
		for i in 10:
			var t := 1.+s*STEP*i
			var a := _point(INNER,t)
			var b := _point(OUTER,t)
			var d := (b-a).normalized()
			_shade(.87)
			var start := _idx.size()
			if i!=0 or s<0.:
				rod(a-d*.16,b+d*.16,.152 if i else .282,.129 if i else .253,8,false)
				rod(a+Z*.223-d*.067,b+Z*.223+d*.073,.092,-1.,7,false)
			if i%2==0 and (i!=0 or s<0.):
				var stalk := b+Y*.369+X*s*(.16 if i else 0.)
				var tip := 1. if i else 1.8
				turned(stalk,[Vector2(.189,0.),Vector2(.221,.209),Vector2(.151,.285),
					Vector2(.121,.49*tip),Vector2(.182,.583*tip),Vector2(.017,.941*tip)],8)
				for hand: float in BOTH:
					var fork := stalk+Y*.317*tip+X*hand*.062
					rod(fork,fork+X*hand*.214+Y*.273*tip,.081,.056,6)
			coarse.append_array(_idx.slice(start))
			if i>=8: continue
			# Project the gap onto the normal of the arch. The small
			# eyelets close naturally as the two springing lines meet.
			t+=s*STEP*.5
			a=_point(INNER,t)
			b=_point(OUTER,t)
			var tangent := _point(INNER,t+.001)-_point(INNER,t-.001)
			var radius := minf(.593,absf((b-a).dot(tangent.normalized().cross(Z)))*.5)
			var centre := (a+b)*.5
			_shade(1.12)
			start=_idx.size()
			ring(centre,Z,radius,.081,18,6)
			coarse.append_array(_idx.slice(start))
			if radius>.29: _foil(centre+Z*.043,radius-.082,.052,3)
			if radius<.564: continue
			# Seats under the larger rings at the crown.
			rod(centre-Y*radius,a-Y*.033,.097,.183,8,false)
			rod(centre+Y*radius,b+Y*.033,.097,.183,8,false)

func _canopy() -> ArrayMesh:
	# Tabernacle suspended off the jamb. The lowest pendant is clear of
	# the shoulders. The outermost drip throws water past the hood.
	_shade(.51)
	bevel(Y*.864-Z*.031,Vector3(1.954,.206,2.01),Basis.IDENTITY,.046)
	_shade(1.04)
	bevel(Y*.997-Z*.068,Vector3(2.081,.145,2.16),Basis.IDENTITY,.03)
	turned(Y*1.021,[Vector2(1.078,0.),Vector2(.982,.089),Vector2(.51,.588),
		Vector2(.344,.828),Vector2(.267,1.032),Vector2(.18,1.215),Vector2(.028,1.489)],8)
	var face := Z*.927
	_order(face,[Vector4(.741,.742,-.587,.26),Vector4(.741,.742,.014,.843),
		Vector4(.81,.931,.102,1.24),Vector4(.882,1.113,.047,.72),
		Vector4(.941,1.268,.16,1.16),Vector4(.992,1.356,.11,.98),
		Vector4(.992,1.356,-.176,.47)],8,true)
	for s: float in BOTH:
		var post := X*s*.853+face
		_shade(.948)
		turned(post,[Vector2(.018,-.39),Vector2(.111,-.226),Vector2(.089,-.194),
			Vector2(.16,-.11),Vector2(.118,.027),Vector2(.119,.728),Vector2(.17,.799),
			Vector2(.172,1.11),Vector2(.098,1.139),Vector2(.011,1.812)],8)
		for z: float in [.31,-.294]:
			var stud := X*s*.861+Z*z
			turned(stud,[Vector2(.013,.058),Vector2(.118,.255),Vector2(.088,.587),
				Vector2(.173,.802)],7)
	coarse=_idx.duplicate()
	for s: float in BOTH:
		var foot := face+X*s*.39
		_order(foot,[Vector4(.314,.376,-.176,.45),Vector4(.314,.376,.012,1.04),
			Vector4(.39,.521,.026,1.13),Vector4(.39,.521,-.168,.54)],6)
		for i in 3:
			var bud := face+X*s*(.951-.098*i)+Y*(.397+.297*i)
			rod(bud,bud+Y*.219+X*s*.074,.084,.019,7)
	_shade(1.17)
	_foil(face+Y*.496,.195,.041,3)
	turned(face,[Vector2(.015,-.29),Vector2(.096,-.115),Vector2(.097,-.072),
		Vector2(.058,-.047),Vector2(.041,.346)],8)
	return _pattern()

func _lancet() -> ArrayMesh:
	# Width of the leaded window below is 2.12 m.
	_order(Vector3.ZERO,[
		Vector4(.953,.964,.014,.41),Vector4(.953,.964,.33,.7),
		Vector4(.986,1.017,.383,1.15),Vector4(1.063,1.122,.383,.44),
		Vector4(1.146,1.41,.312,.58),Vector4(1.216,1.644,.588,1.22),
		Vector4(1.302,1.806,.631,1.07),Vector4(1.382,1.891,.541,.84),
		Vector4(1.382,1.891,-.128,.38),Vector4(1.174,1.255,-.128,.49)],7,true)
	for s: float in BOTH:
		var q := X*.481*s-Y*.412+Z*.317
		_order(q,[Vector4(.419,.701,-.12,.56),Vector4(.419,.701,.0,1.05),
				Vector4(.493,.815,.0,.94),Vector4(.493,.815,-.12,.62)],6)
		bevel(q+X*.551*s-Z*.024,Vector3(.322,.132,.262),Basis.IDENTITY,.039)
	turned(-Y*.603+Z*.259,[Vector2(.012,0.),Vector2(.081,.098),Vector2(.072,.152),
			Vector2(.111,.183),Vector2(.105,.229),Vector2(.064,.267)],9)
	coarse = _idx.duplicate()
	_shade(1.18)
	_foil(Y*.518+Z*.296,.36,.047,3)
	ring(Y*.518+Z*.296,Z,.398,.035,16,5)
	return _pattern()

func _rose() -> ArrayMesh:
	# The original illuminated spindle remains visible through the centre.
	_shade(.247)
	ring(Vector3.ZERO,Z,1.22,.329,32,7)
	_shade(.735)
	ring(Z*.249,Z,1.42,.118,32,8)
	_shade(1.19)
	ring(Z*.296,Z,1.54,.056,40,6)
	ring(Z*.264,Z,.381,.079,24,6)
	coarse=_idx.duplicate()
	for i in 8:
		var d := X.rotated(Z,PI*.25*i)
		var q := d*.861+Z*.284
		_shade(1.06)
		var rim := _idx.size()
		ring(q,Z,.328,.066,14,6)
		coarse.append_array(_idx.slice(rim))
		_shade(.87)
		_foil(q,.237,.032,3)
		rod(d*.396+Z*.263,d*.54+Z*.263,.071,-1.,7,false)
		rod(d*1.184+Z*.259,d*1.38+Z*.259,.111,.061,7,false)
	return _pattern()

func _jamb() -> ArrayMesh:
	# A bank of attached shafts, standing clear of the existing metal
	# signpost. The wide impost picks up all the rings of the great arch.
	_shade(.64)
	box(Y*3.746-Z*.389,Vector3(1.374,7.48,1.576))
	bevel(Y*.226,Vector3(2.045,.452,2.269),Basis.IDENTITY,.051)
	_shade(1.)
	bevel(Y*.573,Vector3(1.893,.279,2.136),Basis.IDENTITY,.072)
	bevel(Y*.821,Vector3(1.796,.268,1.977),Basis.IDENTITY,.04)
	bevel(Y*7.341,Vector3(1.756,.478,1.991),Basis.IDENTITY,.082)
	bevel(Y*7.69,Vector3(2.091,.34,2.253),Basis.IDENTITY,.067)
	bevel(Y*7.863,Vector3(2.241,.135,2.318),Basis.IDENTITY,.018)
	for i in range(-2,3):
		var q := X*i*.339+Z*(.369 if absi(i)==2 else (.612 if i else .751))
		var r := .254 if i==0 else .178
		_shade(.786 if absi(i)==1 else 1.122)
		turned(q,[Vector2(r*1.39,.916),Vector2(r*1.389,1.139),Vector2(r,1.295),
			Vector2(r,6.734),Vector2(r*1.3,6.946),Vector2(r*1.49,7.176)],10)
	coarse = _idx.duplicate()
	for i in range(-2,3):
		var q := X*i*.339+Z*(.369 if absi(i)==2 else (.612 if i else .751))
		var r := .254 if i==0 else .178
		_shade(.912)
		for h: float in [1.19,1.41,4.07,6.627,6.861]:
			ring(q+Y*h,Y,r*1.09,.052 if h!=4.07 else .032,12,6)
		for side: float in BOTH:
			var start := q+Y*6.824+Z*r*.99
			var leaf := start+Y*.294+X*r*side*.84+Z*.198
			rod(start,leaf,.053,.095,6,false)
			ring(leaf-Y*.031,X,.069,.047,9,5)
	return _pattern()

func _buttress() -> ArrayMesh:
	# The pale faces tip back at each weathering. The gallery and spirelet
	# terminate in front of (and below) the roof of the adjacent tower.
	_shade(.71)
	box(Y*3.742+Z*.462,Vector3(1.11,7.48,1.547))
	bevel(Y*.24+Z*.563,Vector3(1.609,.477,1.952),Basis.IDENTITY,.044)
	_shade(.96)
	bevel(Y*.652+Z*.513,Vector3(1.44,.407,1.842),Basis.IDENTITY,.093)
	bevel(Y*1.121+Z*.458,Vector3(1.311,.535,1.714),Basis.IDENTITY,.098)
	bevel(Y*7.344+Z*.397,Vector3(1.351,.443,1.981),Basis.IDENTITY,.046)
	box(Y*7.721+Z*.859,Vector3(1.211,.296,1.087),Basis(X,.538))
	_shade(.696)
	box(Y*11.004+Z*.332,Vector3(.942,6.975,1.055))
	_shade(1.071)
	for h: float in [7.047,14.279,14.614]:
		bevel(Y*h+Z*.36,Vector3(1.296,.213,1.385),Basis.IDENTITY,.049)
	turned(Y*14.643+Z*.463,[Vector2(.788,0.),Vector2(.767,.222),Vector2(.581,.431),
			Vector2(.191,2.963),Vector2(.199,3.098),Vector2(.011,3.486)],8)
	for s: float in BOTH:
		_shade(.968)
		rod(X*s*.433+Z*1.24+Y*1.256,X*s*.433+Z*1.24+Y*6.957,.129,.114,9,false)
		rod(X*s*.403+Z*.882+Y*7.701,X*s*.403+Z*.882+Y*14.20,.099,.088,8,false)
	coarse=_idx.duplicate()
	for i in 2:
		# Narrow blind lancets have actual jamb depth and hood moulds,
		# independent of the wider glazed windows in the wall behind.
		var o := Y*(1.479+6.707*i)+Z*(1.243-i*.373)
		_shade(.191)
		box(o+Y*2.216,Vector3(.684,4.43,.048))
		_shade(.861)
		bevel(o+Y*.053+Z*.087,Vector3(.872,.218,.546),Basis.IDENTITY,.037)
		_order(o+Y*4.393,[Vector4(.281,.652,.018,.481),Vector4(.281,.652,.201,.83),
			Vector4(.359,.891,.215,1.21),Vector4(.452,1.089,.171,1.),Vector4(.452,1.089,-.08,.491)],7)
		_shade(.968)
		for side: float in BOTH:
			var post := o+X*side*.319+Z*.142
			rod(post+Y*.152,post+Y*4.418,.079,.064,8,false)
			rod(post+Y*4.316,post+Y*4.424,.087,.111,8)
			rod(post+Y*.128,post+Y*.613,.112,.079,8)
		var lancet := o+Z*.087
		rod(lancet+Y*.129,lancet+Y*4.115,.037,-1.,6,false)
		_foil(lancet+Y*4.167,.241,.031,3)
		rod(o+Y*5.214+Z*.143,o+Y*5.66+Z*.143,.085,.009,7)
	for s: float in BOTH:
		var base := X*s*.469+Z*.912+Y*14.672
		turned(base,[Vector2(.164,0.),Vector2(.148,.451),Vector2(.166,.545),
			Vector2(.048,1.147),Vector2(.078,1.237),Vector2(.009,1.398)],7)
		for j in 3:
			var bud := Z*.493+Y*(15.41+.713*j)+X*s*(.524-.114*j)
			rod(bud,bud+Y*.207+X*s*.196,.096,.064,7)
	return _pattern()

static func _stock(stock: Dictionary, lod: int) -> void:
	if not stock.has("portal_stone"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("portal_stone.gdshader")
		mat.set_shader_parameter("stone",stock.surface.get_shader_parameter("freestone"))
		mat.set_shader_parameter("chisel",stock.surface.get_shader_parameter("bump"))
		mat.set_shader_parameter("weather",stock.surface.get_shader_parameter("grit"))
		stock.portal_stone = mat
		stock.meshes.portal_hood = new()._portal()
		stock.meshes.portal_shaft = new()._jamb()
		stock.meshes.portal_spur = new()._buttress()
	if lod<=1 and not stock.meshes.has("portal_lancet"):
		stock.meshes.portal_lancet = new()._lancet()
		stock.meshes.portal_canopy = new()._canopy()
		stock.meshes.portal_rose = new()._rose()

static func _window(b: Batch, sill: Vector3, h: float, tower: bool, lod: int, painted := false) -> void:
	var width := 1.04 if tower else 1.
	b.part("portal_lancet",sill+Y*h,Vector3(width,1.,1.),HIGH,"portal_stone")
	b.box(sill+Z*.217-Y*.021,Vector3(2.866*width,.182,.688),BED,"stone")
	b.box(sill+Z*.147-Y*.162,Vector3(2.519*width,.104,.54),DARK,"stone")
	# A hanging boss instead of the centre mullion over painted grisaille.
	if not painted:
		b.box(sill+Z*.266+Y*(h-.455)*.5,Vector3(.076,h-.434,.119),DARK,"stone")
	for s: float in BOTH:
		var foot := sill+X*s*1.134*width+Z*.322
		b.box(foot+Y*h*.5-Z*.186,Vector3(.337,h,.501),DARK,"stone")
		b.rod(foot,foot+Y*h,.109,BED,"stone")
		b.box(foot+Y*(h-.039),Vector3(.495,.179,.537),HIGH,"stone")
		if lod==0:
			b.rod(foot+Y*.07,foot+Y*.449,.162,DARK,"stone")
			b.rod(foot+Y*(h-.263),foot+Y*(h-.11),.173,HIGH,"stone")

static func _spur(b: Batch, p: Vector3, scale: Vector3, shade: Color) -> void:
	b.part("portal_spur",p,scale,shade,"portal_stone",Basis.IDENTITY,
		Batch.Wear.SEAT if p.y<1. else Batch.Wear.GENERAL)
	if p.y>1.: return
	b.solid(p+Vector3(0,3.49,.568)*scale,Vector3(1.262,7.,1.573)*scale)
	if b.collision:
		var seat := Vector3(p.x,PAVING,p.z+.55*scale.z)
		b.footprint(seat,2.82*scale.x,3.35*scale.z,.57,.25,0.,Vector2(1.5*scale.x,1.87*scale.z))

static func _return_wall(b: Batch, side: float, stone: Color, lod: int) -> void:
	# Shadowed blind arcade against the long brick return. The innermost
	# lip is 8.96 m from the centre line, behind the column bases.
	var face := Basis(Z*side,Y,-X*side)
	var base := X*9.382*side
	for z: float in [17.852,21.094]:
		var centre := base+Z*z
		var spring := centre+Y*4.695
		b.part("portal_lancet",spring,Vector3(.973,.987,.668),stone,"portal_stone",face)
		b.part("box",centre+Y*2.862,Vector3(2.049,3.664,.19),IRON,"iron",face)
		b.part("box",centre+Y*.95+face.z*.163,Vector3(2.681,.222,.492),stone,"stone",face)
		b.rod(spring,spring+face.z*.089,.942,IRON,"iron")
		for s: float in BOTH:
			var foot := centre+face.x*s*1.088+face.z*.114
			b.rod(foot+Y*1.021,foot+Y*4.722,.188,stone,"stone")
			b.rod(foot+Y*.956,foot+Y*1.423,.251,BED,"stone")
			b.rod(foot+Y*4.443,foot+Y*4.715,.243,BED,"stone")
		if lod>0: continue
		for i in range(-2,3):
			var q := centre+face.x*i*.349+face.z*.125
			b.rod(q+Y*1.06,q+Y*(4.316 if i==0 else 4.683),.039,DARK,"iron")
		for h: float in [1.294,3.309,4.668]:
			b.part("box",centre+Y*h+face.z*.127,Vector3(2.125,.091,.083),DARK,"iron",face)

static func build(b: Batch, city: int, lod: int) -> void:
	_stock(b.palette,lod)
	preload("watchmen.gd").install(b,lod)
	var stone: Color = WASH[city]
	b.part("portal_hood",PORCH,Vector3.ONE,stone,"portal_stone")
	for s: float in BOTH:
		var jamb := Vector3(9.717*s,.111,24.176)
		b.part("portal_shaft",jamb,Vector3.ONE,stone,"portal_stone",Basis.IDENTITY,Batch.Wear.SEAT)
		b.solid(jamb+Y*3.787,Vector3(1.756,7.574,1.927))
		if lod<=1:
			var socket := Vector3(jamb.x,.118,25.47)
			b.part("portal_canopy",Vector3(jamb.x,5.89,25.442),Vector3.ONE,stone,"portal_stone")
			for h: float in [.15,1.287,1.453]:
				var breadth := 1.83 if h<1. or h>1.4 else 1.71
				b.part("formed",socket+Y*h,Vector3(breadth,.236 if h<1. else .164,1.69),stone,"stone")
			b.part("formed",socket+Y*.69,Vector3(1.522,1.26,1.52),DARK,"stone")
			b.solid(socket+Y*.74,Vector3(1.81,1.52,1.69))
			if b.collision: b.footprint(socket,3.6,3.6,.79,.17,0.,Vector2(1.81,1.69))
		if b.collision: b.footprint(Vector3(jamb.x,PAVING,jamb.z),3.27,3.43,.667,.25,0.,Vector2(2.,2.22))
		_spur(b,jamb+Y*7.834,Vector3(.936,.572,.716),stone)
		_spur(b,Vector3(s*13.968,.11,24.086),Vector3(.916,1.,.942),stone)
		_spur(b,Vector3(s*27.153,.11,24.086),Vector3(.969,1.089,.847),stone)
		_spur(b,Vector3(s*31.461,.11,24.086),Vector3(1.037,1.135,1.09),stone)
		_spur(b,Vector3(s*20.7,.11,23.158),Vector3(.635,.942,.744),stone)
		if lod>1: continue
		_return_wall(b,s,stone,lod)
		for x: float in [11.82,29.3]:
			var base := Vector3(x*s,0.,23.98)
			var h := 18.8 if x<15. else 20.9
			_window(b,base+Y*2.1,4.,true,lod,x<15.)
			_window(b,base+Y*(h-5.2),3.,true,lod)
			b.part("portal_rose",base+Y*(h*.5+1.07)+Z*.195,Vector3.ONE,HIGH,"portal_stone")
			for belt: float in [.714,7.591,h-5.564]:
				b.box(base+Y*belt+Z*.112,Vector3(4.327,.171,.467),DARK,"stone")
		var wing := Vector3(s*20.7,0.,22.97)
		for j in 4:
			var base := wing+X*s*(j-1.5)*3.34
			_window(b,base+Y*1.1,4.48,false,lod,j==1)
			_window(b,base+Y*8.74,3.77,false,lod)
		for belt: float in [7.708,8.181,14.797]:
			b.box(wing+Y*belt+Z*.162,Vector3(12.97,.182,.617),DARK,"stone")
		for hand: float in BOTH:
			var post := wing+X*3.34*hand+Z*.257
			b.rod(post,post+Y*14.87,.213,stone,"stone")
			for h: float in [.752,7.53,8.287,14.559]:
				b.rod(post+Y*(h-.164),post+Y*(h+.137),.313,DARK,"stone")
	if lod==0:
		# Give the existing points of gaslight a continuous metal rail
		# and a dark cup, just behind the blown glass of each burner.
		var rail := PORCH+Z*.169
		for i in 23:
			var d := X.rotated(Z,PI*(i+1)/24.)
			var cup := rail+d*8.02
			if i: b.rod(cup,rail+d.rotated(Z,-PI/24.)*8.02,.058,IRON,"iron")
			b.rod(cup-Z*.056,cup+Z*.092,.167,IRON,"iron")
			if i%2==0: b.rod(cup,rail+d*8.69,.037,IRON,"iron")
