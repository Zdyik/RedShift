extends RefCounted
## Each prototype is a self-contained clump. The leading stems and flowers
## keep their positions as the small shoots drop out at medium distance.
enum { FLOWERS, SILVER, FERN, SHINGLE, PADS, LOTUS, REEDS, MOONCAP, AZALEA, ROSETTE }
enum { LEAF, BLOOM, PLUME, STONE, LILY, PETAL, LIGHT, CAP, FIREFLY, FROND, BROAD, LITTER }
const Y := Vector3.UP
const X := Vector3.RIGHT
const GOLDEN := 2.39996323
const CHARTREUSE := Color("799541")
const MOSS := Color("396542")
const JADE := Color("25725f")
const IVORY := Color("ffe6b0")
const ICE := Color("58efff")
var _cache := {}
var _material := ShaderMaterial.new()
var _near: bool
var _photo := false
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _color := PackedColorArray()
var _uv := PackedVector2Array()
var _index := PackedInt32Array()

func _init() -> void:
	_material.shader = preload("wilds_surface.gdshader")
	_material.set_shader_parameter("moss",preload("materials/mossy_rock_diff_1k.jpg"))

func set_photo(enabled: bool) -> void:
	if enabled == _photo: return
	_photo = enabled
	_cache.clear()
	_material.set_shader_parameter("photo",enabled)
	if enabled:
		_material.set_shader_parameter("fern",preload("materials/forest/fern_02_diff_1k.jpg"))
		_material.set_shader_parameter("fern_a",preload("materials/forest/fern_02_alpha_1k.jpg"))
		_material.set_shader_parameter("fern_n",preload("materials/forest/fern_02_nor_gl_1k.jpg"))
		_material.set_shader_parameter("broad",preload("materials/forest/island_tree_02_leaves_diff_1k.jpg"))
		_material.set_shader_parameter("broad_a",preload("materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
		_material.set_shader_parameter("broad_n",preload("materials/forest/island_tree_02_leaves_nor_gl_1k.jpg"))

func mesh(kind: int,lod: int) -> Mesh:
	var id := kind+lod*16
	if _cache.has(id): return _cache[id]
	_near = lod==0
	match kind:
		FLOWERS: _flowers(false)
		AZALEA: _flowers(true)
		SILVER: _silver(false)
		REEDS: _silver(true)
		FERN:
			if _photo: _rosette(true)
			else: _fern()
		ROSETTE: _rosette(false)
		SHINGLE: _shingle()
		LOTUS: _lotus(true)
		PADS: _lotus(false)
		MOONCAP: _mooncap()
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = _v
	buffers[Mesh.ARRAY_NORMAL] = _n
	buffers[Mesh.ARRAY_COLOR] = _color
	buffers[Mesh.ARRAY_TEX_UV] = _uv
	buffers[Mesh.ARRAY_INDEX] = _index
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
	result.surface_set_material(0,_material)
	_cache[id] = result
	_v.clear()
	_n.clear()
	_color.clear()
	_uv.clear()
	_index.clear()
	return result

func _rad(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func _point(p: Vector3,n: Vector3,tint: Color,kind: int,uv := Vector2.ZERO) -> void:
	tint.a = kind/255.
	_v.append(p)
	_n.append(n.normalized())
	_color.append(tint)
	_uv.append(uv)

func _connect(k: int,d := 2) -> void:
	_index.append_array(PackedInt32Array([k,k+1,k+d,k+d,k+1,k+1+d]))

func _strip(a: Vector3,b: Vector3,side: Vector3,c: Color,kind := LEAF) -> void:
	var n := Y+(b-a).normalized()*.36
	_connect(_v.size())
	_point(a-side,n,c.darkened(.36),kind,Vector2(-1,0))
	_point(a+side,n,c.darkened(.36),kind,Vector2(1,0))
	_point(b-side,n,c,kind,Vector2(-1,1))
	_point(b+side,n,c,kind,Vector2(1,1))

func _leaf(p: Vector3,d: Vector3,span: Vector3,c: Color,kind := LEAF) -> void:
	var n := Y+d.normalized()*.39
	if _near and (kind==PETAL or span.length()>.041):
		var k := _v.size()
		_point(p,n,c.darkened(.42),kind)
		for t: float in [.31,.69]:
			var center := p+d*t+Y*span.length()*(.46 if kind!=PETAL else -.48)
			for s: float in [-1.,1.]:
				_point(center+s*span*(1.12-t*.46),n+s*span.normalized()*.37,c.darkened((1.-t)*.16),kind,Vector2(s,t))
		_point(p+d,n,c.lightened(.065),kind,Vector2(0,1))
		_index.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2,k+2,k+3,k+4,k+3,k+5,k+4]))
		return
	var mid := p+d*.48+Y*(span.length()*.53)
	_connect(_v.size())
	_point(p,n,c.darkened(.43),kind)
	_point(mid-span,n-span.normalized()*.26,c.darkened(.12),kind,Vector2(-1,.5))
	_point(mid+span,n+span.normalized()*.26,c,kind,Vector2(1,.5))
	_point(p+d,n,c.lightened(.065),kind,Vector2(0,1))

func _bloom(p: Vector3,r: float,d: Vector3) -> void:
	var normal := (Y+d*.92).normalized()
	var across := Y.cross(d)
	var up := across.cross(normal)
	var k := _v.size()
	var n := 7 if _near else 4
	_point(p+Y*.009,normal,Color.WHITE,BLOOM)
	for j in n+1:
		var a := TAU*j/n
		var ray := across*cos(a)+up*sin(a)
		var uv := Vector2(cos(a),sin(a))
		_point(p+ray*r+Y*r*.23,normal-ray*.22,Color.WHITE,BLOOM,uv)
		if j<n: _index.append_array(PackedInt32Array([k,k+1+j,k+2+j]))

func _flowers(bush: bool) -> void:
	var radius := .61 if bush else .37
	var height := .97 if bush else .48
	var count := (14 if bush else 8) if _near else (6 if bush else 4)
	for i in count:
		var d := _rad(i*GOLDEN)
		var side := d.cross(Y)
		var f := fposmod(i*.37+.23,1.)
		var base := d*f*radius*.51-Y*.115
		var top := d*radius*(.19+.79*f)+Y*height*(1.1-.35*f+.13*cos(3.4*i))
		var c := JADE.lerp(CHARTREUSE,.41+.28*sin(4.35*i))
		_strip(base,top,side*(.012 if bush else .006),c)
		if _near:
			_strip(base,top,d*.006,c)
		var leaves := (8 if bush else 3) if _near else 2
		for j in leaves:
			var direction := _rad(i*GOLDEN+2.76*j)
			var p := base.lerp(top,.39+.58*j/leaves)
			var length := radius*(.54-.17*j/leaves)
			if _photo and bush and _near:
				_blade(p,(direction+Y*.32)*length,length*.26,length*.31,c,BROAD,(i+j)%4,2)
			else:
				_leaf(p,(direction+Y*.32)*length,Y.cross(direction)*length*.29,c)
		if not bush or i%3!=0:
			_bloom(top,(.134 if bush else .084)*(.89+.22*f),d)
			if bush and _near:
				_bloom(top+side*.114-Y*.051,.09,d.rotated(Y,.64))

func _silver(reeds: bool) -> void:
	var low := -.32 if reeds else -.11
	var n := (21 if _near else 8)
	for j in n:
		var d := _rad(GOLDEN*j)
		var p := d*(.17+.11*sin(4.73*j))+Y*low
		var u := d.cross(Y)*(.025 if reeds else .019)
		var h := (.69+.32*sin(j*2.74))*(1.52 if reeds else 1.)
		var end := p+Y*(h-low)+d*(.24+.26*cos(j*1.2))
		var c := MOSS.lerp(CHARTREUSE,.62+.36*cos(j*4.9))
		if not reeds: c = c.lerp(Color("ccc27a"),.42)
		var middle := p.lerp(end,.74)+Y*.17-d*.113
		if _near:
			var base := _v.size()
			var nrm := Y+d*.41
			_point(p-u,nrm,c.darkened(.39),LEAF,Vector2(-1.,0.))
			_point(p+u,nrm,c.darkened(.39),LEAF,Vector2(1.,0.))
			_point(middle-u,nrm,c,LEAF,Vector2(-1.,.68))
			_point(middle+u,nrm,c,LEAF,Vector2(1.,.68))
			_point(end,nrm,c.lightened(.07),LEAF,Vector2(0.,1.))
			_connect(base)
			_index.append_array(PackedInt32Array([base+2,base+3,base+4]))
		else:
			_leaf(p,end-p,u*1.7,c)
	for j in (6 if _near else 3):
		var d := _rad(GOLDEN*j)
		var p := d*.097+Y*low
		var apex := d*.21+Y*(1.04+.24*sin(j*4.62)+(.34 if reeds else 0.))
		var c := Color("968649") if reeds else Color("cbbf85")
		_strip(p,apex,Y.cross(d)*.012,c)
		if reeds and j%2==1:
			_leaf(apex,Y*.22+d*.029,d*.027,Color("865335"))
			_leaf(apex,Y*.22+d*.029,d.cross(Y)*.027,Color("9b643d"))
		else:
			var head := apex+Y*(.31+.061*sin(j*2.))+d*.16
			_strip(apex,head,d.cross(Y)*.08,IVORY,PLUME)
			_strip(apex,head,d*.079,Color("fff5d3"),PLUME)

# UV bounds around individual laminae, including the naturally split tips.
const FRONDS := [Rect2(.079,.108,.174,.843),Rect2(.304,.02,.159,.76),
		Rect2(.713,.106,.131,.79),Rect2(.501,.504,.139,.469)]
const LEAVES := [Rect2(.009,.017,.14,.39),Rect2(.16,.017,.187,.389),
		Rect2(.351,.017,.143,.349),Rect2(.508,.015,.153,.357)]

func _blade(root: Vector3,reach: Vector3,lift: float,radius: float,tint: Color,kind: int,index: int,steps: int) -> void:
	var rect: Rect2 = FRONDS[index] if kind==FROND else LEAVES[index]
	var side := Y.cross(reach).normalized()
	var twist := sin(3.91*root.x+7.*reach.x+index)*.56
	for j in steps+1:
		var f := float(j)/steps
		var axis := (reach+Y*lift*(PI*cos(f*PI))).normalized()
		var span := side.rotated(axis,twist*f)
		var center := root+reach*f+Y*(lift*sin(f*PI))
		var n := axis.cross(span).normalized()
		if j < steps: _connect(_v.size(),3)
		for s in 3:
			var x := s-1.
			var uv := rect.position+rect.size*Vector2(s*.5,1.-f)
			var p := center+span*radius*x+n*(.25*radius*(1.-absf(x))*sin(f*PI))
			_point(p,n+span*x*.29,tint.darkened(.32*(1.-f)),kind,uv)
		if j < steps: _connect(_v.size()-2,3)

func _rosette(fern: bool) -> void:
	var count := (12 if fern else 9) if _near else 5
	for i in count:
		var d := _rad(i*GOLDEN)
		var size := (.64 if fern else .32)*(1.+.31*sin(4.71*i+1.))
		var height := .38+.24*cos(3.2*i)+.16*sin(1.87*i)
		var c := Color("adb89b").lerp(Color("f3e8ba"),.5+.44*cos(1.52*i))
		_blade(d*.04-Y*.062,(d+Y*height)*size,size*(.59 if fern else .32),
				size*(.14 if fern else .24),c,FROND if fern else BROAD,i%4,(5 if fern else 3) if _near else 2)
	if not _near: return
	# A few curled brown leaves among the shoots, with light wrapping around a lifted rim.
	for i in 4:
		var d := _rad(i*GOLDEN+.21)
		var base := d*(.072+.067*i)+Y*.023
		_blade(base,Y*.013+d.rotated(Y,1.17)*.156,.019,.043,Color("ad7c4e"),LITTER,i,2)

func _fern() -> void:
	for i in 9:
		var d := _rad(i*GOLDEN)
		var side := Y.cross(d)
		var h := .42+.19*sin(i*5.43)
		var reach := .59+.13*cos(i*2.9)
		var c := MOSS.lerp(Color("a7c75e"),i*.067)
		var prev := -Y*.089
		for j in range(1,9):
			var t := j*.125
			var p := d*reach*t+Y*h*sin(t*2.65)
			_strip(prev,p,side*.007,c)
			prev = p
			for s: float in [-1.,1.]:
				var leaf := (side*s+d*.45+Y*(.63-t))*(.039+.11*sin(t*PI))
				_leaf(p,leaf,(d+Y*(.89-t))*.031,c.lightened(t*.09))

func _shingle() -> void:
	# Rounded river cobbles, the larger faces split along irregular faults.
	for i in (5 if _near else 2):
		var base := _rad(i*GOLDEN)*(.0 if i==0 else .37+.126*sin(i))
		var w := .37/(1.+i*.64)
		var tint := Color("a1937e").lerp(Color("727f7c"),.48+.4*cos(i*2.1))
		var n := 8 if _near else 5
		var rows := 3 if _near else 2
		for j in rows+1:
			var a := lerpf(-.69,PI*.49,float(j)/rows)
			for k in n+1:
				var d := _rad(k*TAU/n)
				var normal := d*cos(a)+Y*sin(a)
				var rough := .98+.17*sin(d.x*7.3+d.z*8.49+i+.52*j)
				var p := base+normal*Vector3(w,.62*w,.76*w)*rough
				p.y += (p.x-base.x)*.13*sin(i+3.65)
				if k<n and j<rows: _connect(_v.size(),n+1)
				_point(p,normal,tint.darkened(.31*(1.-float(j)/rows)),STONE)

func _lotus(flower: bool) -> void:
	for i in (5 if _near else 3):
		var p := _rad(i*GOLDEN)*(.0 if i==0 else .37+.14*sin(i*2.4))
		p.y = .013+.007*i
		var k := _v.size()
		var n := 16 if _near else 8
		var c := Color("4c8d58").lerp(Color("a9bd4e"),.26+.24*cos(i*3.6))
		var r := .241+.059*cos(i*4.1)
		_point(p,Y,c.darkened(.23),LILY)
		for j in n+1:
			var d := _rad(i*2.1+j*(TAU-.28)/n)
			var edge := r*(.98+.071*sin(j*4.13))
			var q := p+d*edge+Y*(.023+.017*sin(j*2.8))
			_point(q,Y-.23*d,c,LILY,Vector2(d.x,d.z))
			if j<n: _index.append_array(PackedInt32Array([k,k+j+1,k+j+2]))
	if not flower: return
	var at := Vector3(.039,.334,.068)
	_strip(-Y*.27,at,X*.013,MOSS)
	_strip(-Y*.27,at,Vector3.BACK*.012,MOSS)
	for i in (23 if _near else 10):
		var d := _rad(i*GOLDEN)
		var t := i/(23. if _near else 10.)
		var tip := d*(.176-.13*t)+Y*(.07+.11*t)
		var p := at+Y*(.019*t)
		_leaf(p,tip,d.cross(Y)*(.078-.042*t),Color.WHITE,PETAL)
	_strip(at,at+Y*.071,X*.029,Color("ffca35"))

func _mooncap() -> void:
	# Translucent blue shelves and an orchid above a rosette of curved leaves.
	for j in 14:
		var d := _rad(j*GOLDEN)
		_leaf(-Y*.076,d*.42+Y*(.28+.13*sin(4.*j)),d.cross(Y)*.062,JADE)
	for i in 6:
		var p := _rad(i*GOLDEN)*(.12+.046*i)
		var r := .134-.014*i
		var top := p+Y*(.164+.18*cos(i*1.28)*cos(i*1.28))
		_strip(p-Y*.069,top,X*r*.18,Color("9ec09e"))
		_strip(p-Y*.069,top,Vector3.BACK*r*.18,Color("9ec09e"))
		for layer in 2:
			var apex := top+Y*(.8*r if layer==0 else -.29*r)
			var k := _v.size()
			var kind := CAP if layer==0 else LIGHT
			_point(apex,Y,Color("2353df") if layer==0 else ICE,kind)
			for j in 11:
				var d := _rad(j*TAU/10.)
				_point(top+d*r,Y+d,ICE,kind,Vector2(d.x,d.z))
				if j<10: _index.append_array(PackedInt32Array([k,k+1+j,k+2+j]))
		var mote := top+Y*(.29+.16*sin(3.8*i))
		_leaf(mote,Y*.019,X*.009,ICE,FIREFLY)
	var orchid := Y*.65+X*.12
	_strip(-Y*.08,orchid,X*.012,JADE)
	for j in 8:
		var d := _rad(j*GOLDEN)
		_leaf(orchid,d*.137+Y*(.114+.097*sin(j*2.1)),Y.cross(d)*.047,Color("75c9ff"),LIGHT)
