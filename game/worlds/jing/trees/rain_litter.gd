extends RefCounted
## Three independent rainforest floor colonies. Coordinates are local metres.
## Each tier retains the positions of the main stems, their lean and growth order.
enum { FROND, LEAF, FALLEN, MOSS, WOOD, STIPE, BRACT, FLOWER }
const UP := Vector3.UP
const GOLDEN := 2.39996323
const Plants := preload("../wilds_plants.gd")
const LITTER_SHADER := preload("rain_litter.gdshader")
var _cache := {}
var _material := ShaderMaterial.new()
var _tier := 0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _color := PackedColorArray()
var _uv := PackedVector2Array()
var _idx := PackedInt32Array()

func _init() -> void:
	_material.shader = LITTER_SHADER
	_material.set_shader_parameter("frond",preload("../materials/forest/fern_02_diff_1k.jpg"))
	_material.set_shader_parameter("frond_a",preload("../materials/forest/fern_02_alpha_1k.jpg"))
	_material.set_shader_parameter("frond_n",preload("../materials/forest/fern_02_nor_gl_1k.jpg"))
	_material.set_shader_parameter("leaf",preload("../materials/forest/island_tree_02_leaves_diff_1k.jpg"))
	_material.set_shader_parameter("leaf_a",preload("../materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
	_material.set_shader_parameter("leaf_n",preload("../materials/forest/island_tree_02_leaves_nor_gl_1k.jpg"))
	_material.set_shader_parameter("skin",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
	_material.set_shader_parameter("skin_n",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
	_material.set_shader_parameter("moss",preload("../materials/mossy_rock_diff_1k.jpg"))
	_material.set_shader_parameter("moss_n",preload("../materials/mossy_rock_nor_gl_1k.jpg"))

func mesh(style: int,lod: int) -> ArrayMesh:
	_tier = clampi(lod,0,2)
	var key := style*3+_tier
	if _cache.has(key): return _cache[key]
	match style:
		0: _sword_fern()
		1: _litter()
		2: _heliconia()
		_: return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _color
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_INDEX] = _idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.surface_set_material(0,_material)
	_cache[key] = m
	_v.clear()
	_n.clear()
	_color.clear()
	_uv.clear()
	_idx.clear()
	return m

func _dir(a: float) -> Vector3:
	return Vector3(cos(a),0.,sin(a))

func _vertex(p: Vector3,n: Vector3,c: Color,part: int,uv: Vector2) -> void:
	_v.append(p)
	_n.append(n.normalized())
	c.a = part/255.
	_color.append(c)
	_uv.append(uv)

func _seam(columns: int) -> void:
	var offset := columns+1
	var start := _v.size()-offset*2
	for i in columns:
		var j := start+i
		_idx.append_array(PackedInt32Array([j,j+1,j+offset,j+offset,j+1,j+offset+1]))

# Carry the same transverse vector along a bent stem, including the full
# turn of an unfurling crozier. The closed tip has its own terminal pigment.
func _stalk(path: PackedVector3Array,side: Vector3,base: float,tip: float,
		c: Color,end: Color,sides: int,part := STIPE) -> void:
	var last := path.size()-1
	for j in last+1:
		var f := float(j)/last
		var axis := (path[mini(j+1,last)]-path[maxi(0,j-1)]).normalized()
		var outward := axis.cross(side).normalized()
		var crosswise := outward.cross(axis)
		var pigment := c.lerp(end,f*f if part==FLOWER else f)
		var radius := lerpf(base,tip,f)
		if part==FLOWER: radius *= .66+.61*sin(PI*f)
		for k in sides+1:
			var u := float(k)/sides
			var n := outward*cos(TAU*u)+crosswise*sin(TAU*u)
			_vertex(path[j]+n*radius,n,pigment,part,Vector2(u,f))
		if j>0: _seam(sides)
	if part in [WOOD,FLOWER] and _tier==0:
		var center := _v.size()
		_vertex(path[last],path[last]-path[last-1],end,part,Vector2(.5,.5))
		for i in sides:
			_idx.append_array(PackedInt32Array([center,center-i-1,center-i-2]))

# The V seam runs along the petiole. A second roll at either margin
# catches small glints independently of the raised central fold.
func _blade(p: Vector3,reach: Vector3,arch: float,width: float,phase: float,
		tone: Color,crop: int,steps: int,columns: int,part := LEAF) -> void:
	var side := UP.cross(reach).normalized()
	var rect: Rect2 = Plants.FRONDS[crop] if part==FROND else Plants.LEAVES[crop]
	var stem := rect.get_center().x if part==FROND else float(Plants.PETIOLES[crop])
	var offset := (rect.get_center().x-stem)*2./rect.size.x
	var lean := sin(phase*2.77)*.67
	for j in steps+1:
		var f := float(j)/steps
		var center := p + reach*f + UP*(arch*sin(PI*f))
		var along := (reach+UP*(PI*arch*cos(PI*f))).normalized()
		var right := side.rotated(along,lean*f+.12*sin(phase+7.*f)*f)
		var n := along.cross(right).normalized()
		var ripple := .13*sin(phase+f*23.)
		var fold := .19+(.15 if part==FALLEN else 0.)
		if part==FROND:
			ripple += .16*sin(phase+.62*PI*steps*f)
			fold = .26
		for k in columns+1:
			var u := float(k)/columns
			var x := 2.*u-1.
			var rim := absf(x)
			var h := (ripple*x-fold)*rim*rim
			var spot := center+width*(right*(x+offset*(1.-f))+n*h)
			var normal := n+right*(2.*fold*x-3.*ripple*rim*rim)
			var dye := tone.darkened((1.-f)*.18 + .049*rim)
			_vertex(spot,normal,dye,part,rect.position+rect.size*Vector2(u,1.-f))
		if j>0: _seam(columns)

# Arching, tapering pinnae on mature fronds, tighter young fronds inside.
# Reference https://plants.ces.ncsu.edu/plants/nephrolepis-exaltata/
func _sword_fern() -> void:
	var steps: int = [56,7,4][_tier]
	var columns := 1 if _tier==2 else 2
	var count := 11 if _tier==2 else 13
	for i in count:
		var age := (i*5%13)/12.
		var side := _dir(i*GOLDEN+.14*sin(i*6.87))
		var span := UP.cross(side)
		var length := .82+.11*sin(2.86*i)
		var reach := side*(.13+.63*age)+UP*(.72-.61*age)
		var root := side*.031-UP*.034
		var attach := root+UP*(.104-.039*age)+side*.031
		var tone := Color("dff597").lerp(Color("a8d1bb"),age)
		if _tier<2:
			_stalk([root,attach],span,.004,.0023,Color("4a4722"),Color("8d9b40"),4 if _tier==0 else 3)
		else: attach=root
		_blade(attach,reach*length,.102+.126*age,.061+.024*age,i*5.2,tone,i%4,steps,columns,FROND)
	if _tier==2: return
	for i in 2:
		var d := _dir(1.74+i*2.96)
		var stem := PackedVector3Array()
		var divisions := 6 if _tier==0 else 2
		for j in divisions+1:
			var t := float(j)/divisions
			stem.append(d*(.018+.087*t*t)+UP*(t*(.53+.13*i)-.025))
		var top := stem[-1]
		var curl := 28 if _tier==0 else 6
		for j in range(1,curl+1):
			var t := float(j)/curl
			var a := t*TAU*1.33
			var r := .043-.036*t
			stem.append(top+d*(.043-r*cos(a))+UP*r*sin(a))
		_stalk(stem,UP.cross(d),.0054,.0029,Color("63753d"),Color("bfd96c"),6 if _tier==0 else 3)

func _soil(p: Vector3) -> float:
	var radial := Vector2(p.x/.31,p.z/.244).length()
	return .067-.116*pow(radial,2.3)+.011*sin(p.z*34.+p.x*13.)+.008*cos(p.x*45.-p.z*17.)

func _litter() -> void:
	# A partly buried cushion ties moss, resting wood and the young shoots
	# to the same uneven surface. The outer ring extends below the ground.
	var rings: int = [8,4,2][_tier]
	var slices: int = [21,10,7][_tier]
	for j in rings+1:
		var f := float(j)/rings
		for k in slices+1:
			var a := TAU*k/slices
			var p := _dir(a)*Vector3(.31,0.,.244)*maxf(.014,f)*(1.+.055*cos(5.*a)+.046*sin(8.*a))
			p.y = _soil(p)
			var n := Vector3(p.y-_soil(p+Vector3(.008,0,0)),.008,p.y-_soil(p+Vector3(0,0,.008)))
			_vertex(p,n,Color("b2cf7d").darkened(.39*f),MOSS,Vector2(.47+p.x,.32+p.z))
		if j>0: _seam(slices)
	var count: int = [17,10,6][_tier]
	var steps: int = [7,3,2][_tier]
	for i in count:
		var axis := _dir(2.26*i+.96)
		var a := _dir(i*GOLDEN)*(.173+.05*sin(4.13*i))*Vector3(1.,0.,.82)
		var b := a+axis*(.094+.068*absf(sin(i*1.33)))
		a.y = maxf(-.005,_soil(a))+.006
		b.y = maxf(-.006,_soil(b))+.009
		var tone := Color("743c27").lerp(Color("dd942c"),.42+.39*cos(i*1.53))
		var fold := .012+.007*sin(2.34*i)
		_blade(a,b-a,fold,.029+.005*cos(i*3.33),i,tone,(i*3)%8,steps,4 if _tier==0 else 2,FALLEN)
	if _tier<2:
		var bark := Color("dcb899")
		var branch := PackedVector3Array([Vector3(-.276,.012,.035),Vector3(-.15,.071,.05),
			Vector3(-.037,.078,.087),Vector3(.094,.079,.104),Vector3(.233,.018,.109)])
		_stalk(branch,UP,.021,.008,bark,Color("caa26a"),8 if _tier==0 else 4,WOOD)
		_stalk([branch[1],Vector3(-.109,.105,.003),Vector3(-.048,.112,-.087)],UP,
			.011,.0018,bark,Color("a48765"),5 if _tier==0 else 3,WOOD)
	# Opposite seedling leaves break up the warm litter from below.
	var sprouts: int = [10,5,2][_tier]
	for i in sprouts:
		var p := _dir(i*GOLDEN+.21)*(.12+.078*sin(i*1.82))
		p.y = _soil(p)-.013
		var d := _dir(i*3.721)
		var y := .08+.056*cos(i*4.1)
		var bud := p+d*.034+UP*y
		_stalk([p,bud],UP.cross(d),.0026,.0014,Color("555023"),Color("849e36"),4 if _tier==0 else 3)
		for signum: float in [-1.,1.]:
			var size := .044+.038*absf(sin(i+signum))
			var toward := d*(size*signum)+UP*(.015+.018*signum)
			_blade(bud,toward,.013,.021,i*3.+signum,Color("eaff99"),i%4,steps,1 if _tier==2 else 2)

# Heliconia-like distichous inflorescences. The alternating red bracts
# hold narrow yellow flowers with green tips just above the rim.
# Reference https://www.nparks.gov.sg/florafaunaweb/flora/5/7/5794
func _heliconia() -> void:
	var tiers: int = [11,4,3][_tier]
	var sides: int = [6,2,1][_tier]
	var stalk_sides: int = [7,3,3][_tier]
	for i in 3:
		var d := _dir(i*GOLDEN-.3)
		var span := UP.cross(d)
		var root := d*.045-UP*.041
		var scale := 1.-i*.173
		var crown := root+d*(.085+i*.033)+UP*(.913*scale)
		var base := root.lerp(crown,.53)
		_stalk([root,base,crown],span,.014,.0058,Color("56412b"),Color("879934"),stalk_sides)
		var leaves := 5 if _tier==0 or i==0 else 4
		for j in leaves:
			var f := j/4.
			var insertion := root.lerp(crown,.18+.48*f)
			var ray := d.rotated(UP,.86+.31*sin(i*4.+j*1.78)+j*PI)
			var attach := insertion+(ray*.089+UP*.073)*scale
			var extent := ray*(.386-.142*f)+UP*(.064+.182*f)
			var width := .072+.009*cos(j*4.37)
			var tone := Color("78c899").lerp(Color("c7e089"),f*.53)
			if _tier<2:
				_stalk([insertion,attach],UP.cross(ray),.0058,.0027,Color("577138"),Color("819d43"),stalk_sides)
			else: attach=insertion
			_blade(attach,extent*scale,(.106-.048*f)*scale,width*scale,i*4.09+j,tone,(i*3+j)%5,tiers,sides)
		var count := 5-i
		for j in count:
			var t := float(j)/(count-1)
			var direction := d.rotated(UP,j*PI+.1*sin(j*3.6+i))
			var p := crown - (crown-root)*(.151*(1.-t))
			_bract(p,direction,t,scale)

func _bract(p: Vector3,d: Vector3,t: float,size: float) -> void:
	var length := (.136-.071*t)*size
	var side := UP.cross(d)
	var reach := (d*(1.-.71*t)+UP*(.33+1.16*t))*length
	var base := Color("941a13").lerp(Color("b12a14"),t)
	var tip := Color("ff6113").lerp(Color("fb3110"),t)
	var steps: int = [7,3,2][_tier]
	var columns := 5 if _tier==0 else 2
	for j in steps+1:
		var f := float(j)/steps
		var axis := (reach-UP*length*.17*PI*cos(f*PI)).normalized()
		var up := axis.cross(side)
		var center := p+reach*f-UP*(length*.17*sin(f*PI))
		var r := size*.024*(.08+.92*pow(1.-f,.63))*(1.+.48*sin(f*PI))
		for k in columns+1:
			var u := float(k)/columns
			var x := u*2.-1.
			var q := center+side*(x*r*.64)+up*(x*x*r)
			_vertex(q,up-side*x*2.2,base.lerp(tip,.72*f+.28*x*x),BRACT,Vector2(u,f))
		if j>0: _seam(columns)
	if _tier!=0 or t>.93: return
	for i in 3:
		var a := p+reach*(.11+.12*i)-UP*length*.022
		var b := a+UP*length*(.49-.041*i)+side*(i-1)*.009+d*length*.13
		_stalk([a,a.lerp(b,.59)-d*.006,a.lerp(b,.86),b],side,.0049,.0028,
			Color("ffc235"),Color("738536"),4,FLOWER)
