extends RefCounted
## Each prototype is a self-contained clump. The leading stems and flowers
## keep their positions as the small shoots drop out at medium distance.
enum { FLOWERS, SILVER, FERN, SHINGLE, PADS, LOTUS, REEDS, MOONCAP, AZALEA, ROSETTE, SEDGE,
	BRUSH, BRAKE, HERBS }
enum { LEAF, BLOOM, PLUME, STONE, LILY, PETAL, LIGHT, CAP, FIREFLY, FROND, BROAD, LITTER, BLADE,
	TWIG, LEAFLET }
const Y := Vector3.UP
const X := Vector3.RIGHT
const GOLDEN := 2.39996323
const CHARTREUSE := Color("799541")
const MOSS := Color("396542")
const JADE := Color("25725f")
const IVORY := Color("ffe6b0")
const ICE := Color("58efff")
# Match the spatial culling of the small colonies to their visual range.
# A host tree occasionally owns plants beyond its district edge.
const COLONY_REACH := { BRUSH: 51., BRAKE: 33., HERBS: 21. }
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
		_material.set_shader_parameter("twig",preload("materials/forest/tree_small_02_leaves_diff_1k.jpg"))
		_material.set_shader_parameter("twig_a",preload("materials/forest/tree_small_02_leaves_alpha_1k.jpg"))
		_material.set_shader_parameter("twig_n",preload("materials/forest/tree_small_02_leaves_nor_gl_1k.jpg"))
		_material.set_shader_parameter("twig_arm",preload("materials/scans/textures/tree_small_02_leaves_arm_1k.jpg"))

func mesh(kind: int,lod: int) -> Mesh:
	var id := kind+lod*16
	if _cache.has(id): return _cache[id]
	_near = lod==0
	match kind:
		FLOWERS, AZALEA:
			if _photo: _sprays(kind==AZALEA)
			else: _flowers(kind==AZALEA)
		SILVER, REEDS:
			if _photo: _rushes(kind==REEDS)
			else: _silver(kind==REEDS)
		FERN:
			if _photo: _rosette(true)
			else: _fern()
		ROSETTE: _rosette(false)
		SHINGLE: _shingle()
		LOTUS: _lotus(true)
		PADS: _lotus(false)
		MOONCAP: _mooncap()
		SEDGE: _sedge()
		BRUSH: _brush()
		BRAKE: _brake()
		HERBS: _herbs()
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = _v
	buffers[Mesh.ARRAY_NORMAL] = _n
	buffers[Mesh.ARRAY_COLOR] = _color
	buffers[Mesh.ARRAY_TEX_UV] = _uv
	buffers[Mesh.ARRAY_INDEX] = _index
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
	if _photo and kind==SHINGLE:
		# A closed solid can cull its back faces, including in the shadow pass.
		var rock := ShaderMaterial.new()
		rock.shader = preload("river_stone.gdshader")
		rock.set_shader_parameter("stone",preload("materials/mossy_rock_diff_1k.jpg"))
		rock.set_shader_parameter("pores",preload("materials/mossy_rock_nor_gl_1k.jpg"))
		rock.set_shader_parameter("grit",preload("materials/mossy_rock_rough_1k.jpg"))
		result.surface_set_material(0,rock)
	elif COLONY_REACH.has(kind):
		var local := _material.duplicate() as ShaderMaterial
		local.set_shader_parameter("colony_reach",COLONY_REACH[kind])
		result.surface_set_material(0,local)
	else:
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
	if _photo and _near:
		# Each lobe cups at a different pitch. UVs point back to the
		# throat for the pigment gradient, not to a cutout of the flower.
		var petals := 5 if d.x<.57 else 6
		for j in petals:
			var a := TAU*j/petals
			var ray := across*cos(a)+up*sin(a)
			var side := normal.cross(ray)
			var uv := Vector2(cos(a),sin(a))
			var pitch := .31+.24*sin(4.*a+d.x*9.)
			var size := r*(.92+.12*cos(j*4.9+d.z*6.))
			var base := _v.size()
			_point(p,normal,Color("bd9582"),BLOOM)
			for s: float in [-1.,1.]:
				var wing := ray*.51+normal*(pitch*.89+.19)+side*s*.38
				_point(p+size*wing,normal-ray*.39+side*s*.36,Color("f2d2c9"),BLOOM,uv*.56)
			for s: float in [-1.,1.]:
				var rim := ray*.95+normal*pitch+side*s*.23
				_point(p+size*rim,normal-ray*.17+side*s*.31,Color.WHITE,BLOOM,uv)
			_index.append_array(PackedInt32Array([base,base+1,base+2]))
			_connect(base+1)
		return
	_point(p if _photo else p+Y*.009,normal,Color.WHITE,BLOOM)
	for j in n+1:
		var a := TAU*j/n
		var ray := across*cos(a)+up*sin(a)
		var uv := Vector2(cos(a),sin(a))
		_point(p+ray*r+Y*r*.23,normal-ray*.22,Color.WHITE,BLOOM,uv)
		if j<n: _index.append_array(PackedInt32Array([k,k+1+j,k+2+j]))

# A three-sided, tapering stem has no edge-on holes. Side shoots always
# grow from the actual bend, even after the distant mesh sheds its leaves.
func _culm(foot: Vector3,bend: Vector3,top: Vector3,r: float,c: Color) -> void:
	var axis := (top-foot).normalized()
	var cross_axis := axis.cross(X).normalized()
	var lateral := axis.cross(cross_axis)
	for i in 3:
		var center := foot if i==0 else (bend if i==1 else top)
		var k := _v.size()
		for j in 3:
			var angle := TAU*j/3.
			var n := lateral*cos(angle)+cross_axis*sin(angle)
			if i<2:
				var a := k+j
				var b := k+(j+1)%3
				_index.append_array(PackedInt32Array([a,b,a+3,a+3,b,b+3]))
			_point(center+n*r*(1.-.31*i),n+Y*.43,c.darkened(.18*(2-i)),LEAF,Vector2(1.,i*.5))

func _sprays(bush: bool) -> void:
	# A few old, bare lower branches and forked new growth. Different
	# heights on either side keep short bushes from forming round topiary.
	var size := 1. if bush else .57
	var count := (7 if bush else 5) if _near else (4 if bush else 3)
	for i in count:
		var d := _rad(i*GOLDEN+.63*sin(i*8.19))
		var side := Y.cross(d)
		var f := .5+.49*cos(i*4.62+.91)
		var foot := d*(.037+.081*f)*size-Y*.105
		var fork := (d*(.14+.13*f)+Y*(.24+.17*cos(i*2.61)))*size
		var end := (d*(.23+.35*f)+Y*(1.03-.42*f+.12*cos(i*1.48)))*size
		var bark := Color("6e5841") if bush else Color("67733b")
		if _near:
			_culm(foot,fork,end,.014 if bush else .0054,bark)
		else:
			_strip(foot,end,side*.012,bark)
		for j in ((3 if bush else 2) if _near else 1):
			var tip := end
			var base := fork if _near else foot
			var direction := d
			if j>0:
				base = fork.lerp(end,.36 if j==1 else .08)
				direction = d.rotated(Y,1.17 if j==1 else -1.46)
				tip = base+size*(direction*(.23+.14*f)+Y*(.31+.13*sin(i*2.84+j)))
				_culm(base,(base+tip)*.5+direction*.04*size,tip,.006 if bush else .0037,bark)
			var leaves := (5 if bush else 3) if _near else 3
			for m in leaves:
				var ray := direction.rotated(Y,2.72*m+.45*i+.6*j)
				var t := .15+.78*m/leaves
				var shoot := base.lerp(tip,t)
				if j>0: shoot += direction*size*.08*minf(t,1.-t)
				var length := size*(.23+.051*cos(i*2.81+m)-.057*t)
				if not _near: length *= 1.43
				var lift := .39+.49*sin(m*3.16+i*1.77+j)
				var tint := Color("bbc58c").lerp(Color("ced6b5"),.5+.5*ray.x)
				if m==0 and i%3==1: tint = Color("b19062")
				_blade(shoot,(ray+Y*lift)*length,length*.28,length*(.237 if bush else .17),
						tint,BROAD,(i*3+m+j*2)%LEAVES.size(),2 if _near else 1)
			if j==0 or (j==1 and i%3==0):
				var radius := (.044 if bush else .064)+.021*sin(i*4.51+j)
				_bloom(tip,radius*size,direction)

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
			_leaf(p,(direction+Y*.32)*length,Y.cross(direction)*length*.29,c)
		if not bush or i%3!=0:
			var bloom_size := (.134 if bush else .084)*(.89+.22*f)
			_bloom(top,bloom_size,d)
			if bush and _near:
				var bud := top+side*.114-Y*.051
				_bloom(bud,.09,d.rotated(Y,.64))

# Long strap leaves change both pitch and roll along the blade. Keeping
# all sections on the same spine avoids gaps as the wind bends the tip.
func _strap(foot: Vector3,d: Vector3,h: float,reach: float,w: float,roll: float,
		tint: Color,kind: int,sections: int) -> void:
	var side := Y.cross(d)
	for i in sections+1:
		var t := float(i)/sections
		var p := foot+d*reach*t*t+Y*(h*t+reach*.76*t*(1.-t))
		p += side*(roll*.22*reach*t*t)
		var span := side.rotated((d+Y).normalized(),roll*t)
		var tone := tint.darkened(.46*(1.-t)*(1.-t))
		var k := _v.size()
		if i==sections:
			_point(p,Y+d*.27,tone,kind,Vector2(0.,1.))
			_index.append_array(PackedInt32Array([k-2,k-1,k]))
			return
		if i+1<sections: _connect(k)
		for s: float in [-1.,1.]:
			var n := Y+d*(.63-.25*t)+span*s*.33
			_point(p+span*w*s*(1.-.46*t),n,tone,kind,Vector2(s,t))

func _sedge() -> void:
	for i in 16:
		var d := _rad(i*GOLDEN+.53*cos(i*3.85))
		var foot := d*(.075+.061*sin(4.71*i)) - Y*.092
		var reach := .24+.154*sin(i*7.13)
		var h := .45+.125*cos(3.6*i)-.45*reach
		var c := Color("8d7548") if i%4==1 else Color("4d5e39").lerp(Color("94944f"),.41+.33*sin(i*2.7))
		_strap(foot,d,h,reach,.009+.004*cos(i*13.),1.24*sin(i*7.55),c,BLADE,3 if i%3==1 else 2)

# A thin rachis and separate sprays of grain. The seed head is open to
# the sky between the branchlets rather than a pair of pale crossed cards.
func _panicle(p: Vector3,d: Vector3,length: float,phase: float) -> void:
	var axis := (Y+d*(.51+.39*cos(phase))).normalized()
	var straw := Color("a38150").lerp(Color("d8bd86"),.47+.38*cos(phase*2.43))
	var tip := p+axis*length
	_strip(p,tip,Y.cross(d)*(.0029 if _near else .005),straw,PLUME)
	for i in (9 if _near else 3):
		var t := .07+.61*fposmod(.382*i,1.)
		var ray := _rad(phase+i*GOLDEN)
		var base := p.lerp(tip,t)
		var branch := length*(axis*(.32+.09*sin(i*2.62))+ray*(.26-.18*t))
		var wing := (Y.cross(ray)+ray*.21)*(.008+.003*sin(i*2.9))
		_leaf(base,branch,wing if _near else wing*1.8,straw,PLUME)
		if _near and i%2==0:
			var awn := base+branch*.42
			var point := base+branch+length*(axis*.13+ray*.065)
			_strip(awn,point,ray*.0012,straw,PLUME)

func _rushes(reeds: bool) -> void:
	var low := -.32 if reeds else -.135
	var vigor := 1.34 if reeds else 1.1
	for i in (19 if _near else 8):
		var d := _rad(i*GOLDEN+.57*cos(i*4.6))
		var spread := .54+.45*sin(i*2.41)
		var foot := d*(.061+.11*spread)+Y*low
		var reach := .12+.51*spread
		var h := (.77-.53*spread+.16*cos(i*7.34))*vigor-low
		var c := Color("53613a").lerp(Color("9c9853"),.46+.37*sin(i*4.83))
		if i%4==2: c = Color("997847")
		_strap(foot,d,h,reach,(.014 if reeds else .01)*(.91+.29*sin(i)),
				1.29*sin(i*3.7),c,LEAF,(4 if i%3==0 else 3) if _near else 2)
	for i in (4 if _near else 2):
		var d := _rad(i*GOLDEN+.4)
		var p := d*.113+Y*low
		var apex := Y*vigor*(.86+.21*sin(i*4.34))+d*(.17+.17*cos(i*1.18))
		var c := Color("74743c") if reeds else Color("96804e")
		if _near:
			var bend := p.lerp(apex,.57)+Y*.043-d*.082
			_culm(p,bend,apex,.0072,c)
			_strap(bend,d,.22,.26,.009,.92,c,LEAF,3)
		else:
			_strip(p,apex,Y.cross(d)*.007,c)
		if reeds and i%2==1:
			var tip := apex+Y*.19+d*.018
			_culm(apex,apex.lerp(tip,.78),tip,.019,Color("74472b"))
			_strip(tip,tip+Y*.066,Y.cross(d)*.002,c)
		else:
			_panicle(apex,d,.217+.055*sin(i*1.74),i*1.93)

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
const LEAVES := [Rect2(.009,.017,.14,.39),Rect2(.159,.015,.187,.377),
		Rect2(.351,.017,.143,.343),Rect2(.508,.015,.153,.346),
		Rect2(.687,.017,.139,.396),Rect2(.011,.622,.178,.35),
		Rect2(.209,.572,.151,.428),Rect2(.414,.59,.153,.41)]
const PETIOLES := [.091,.275,.412,.594,.752,.091,.318,.494]

func _blade(root: Vector3,reach: Vector3,lift: float,radius: float,tint: Color,kind: int,index: int,steps: int) -> void:
	var rect: Rect2 = FRONDS[index] if kind==FROND else LEAVES[index]
	var side := Y.cross(reach).normalized()
	var twist := sin(3.91*root.x+7.*reach.x+index)*.56
	var shift := 0. if kind==FROND else (rect.get_center().x-float(PETIOLES[index]))*2./rect.size.x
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
			var p := center+span*radius*(x+shift*(1.-f))+n*(.25*radius*(1.-absf(x))*sin(f*PI))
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
		var base := d*.047-Y*.037
		_blade(base,Y*.052+d.rotated(Y,1.17)*.198,.046,.043,Color("ad7c4e"),LITTER,i+4,2)

# Curl the paired leaves on either side of the scanned twig's midrib.
# Keep the stem itself on a continuously curved spine, even edge-on.
func _sprig(at: Vector3,ray: Vector3,reach: float,rise: float,lean: float,tint: Color,steps: int) -> void:
	var side := Y.cross(ray)
	var length := Vector2(reach,rise).length()
	var bow := length*.28
	for j in steps+1:
		var t := j/float(steps)
		var axis := (ray*reach+Y*(rise+bow*PI*cos(t*PI))).normalized()
		var span := side.rotated(axis,lean*(.35+.65*t))
		var center := at+ray*(reach*t)+Y*(rise*t+bow*sin(t*PI))
		var n := axis.cross(span)
		var k := _v.size()
		for x in 3:
			var f := x-1.
			var width := length*(.28-.045*t)
			var p := center+span*width*f+n*length*f*f*(.049+.069*sin(t*6.28+lean))
			var uv := Vector2(.702-.024*t+.148*f,.657-.629*t)
			_point(p,n-span*f*.52,tint.darkened(.29*(1.-t)),TWIG,uv)
		if j<steps:
			_connect(k,3)
			_connect(k+1,3)

# Arched coppice stools. Older wood is bare below the forks. The distal
# sprays, side shoots and thinner stalks bend about the same attachment.
func _brush() -> void:
	var wood := Color("72583a")
	for j in 5:
		var ray := _rad(j*GOLDEN+.6*sin(j*7.8))
		var growth := .46+.44*cos(j*3.31+.73)
		var root := ray*.058-Y*.119
		var fork := ray*(.12+.19*growth)+Y*(.26+.24*growth)
		var tip := ray*(.31+.16*growth)+Y*(.57+.36*growth)
		var tint := Color("e9dfad").lerp(Color("c1dbb6"),growth)
		_culm(root,fork,tip,.012,wood)
		_sprig(tip,ray,.46-.16*growth,.09+.29*growth,.84*sin(2.2*j),tint,4)
		var across := ray.rotated(Y,1.04 if j%2==1 else -1.51)
		_sprig(fork,across,.37+.14*growth,.12,.94*cos(3.2*j),tint.darkened(.16),3)
		if j%2==0:
			_sprig(fork.lerp(tip,.45),ray.rotated(Y,1.31),.31,.11,-.71,tint,3)

# Branched bracken has a raised frond and lateral pinnae. The lobes of
# the scan sit on different curved planes along each turning rachis.
func _brake() -> void:
	for j in 3:
		var ray := _rad(j*GOLDEN+.31*j)
		var elbow := ray*.13+Y*(.26+.12*sin(j*4.1))
		var top := ray*.27+Y*(.46+.19*cos(j*4.2))
		_culm(ray*.04-Y*.087,elbow,top,.0064,Color("899247"))
		for i in 5:
			var end := i==4
			var t := 1. if end else .25+.16*i
			var sign_side := -1. if i%2==0 else 1.
			var d := ray if end else ray.rotated(Y,sign_side*(1.64-.88*t))
			var length := .46 if end else .44-.15*t
			var tone := Color("c6d898").lerp(Color("97ac82"),.5+.46*sin(j*3.2+i*1.1))
			if i==0 and j==2: tone = Color("ac945f")
			_blade(elbow.lerp(top,t),(d+Y*(-.48+.82*t))*length,length*(.21+.14*t),
					length*.186,tone,FROND,(i+j)%4,3)

# Three separate leaflets rise from a petiole. A short, dry floor litter
# layer turns upward around them. Both follow the plant's measured slope.
func _herbs() -> void:
	for j in 5:
		var ray := _rad(j*GOLDEN)
		var root := ray*(.12+.09*sin(j*4.28))-Y*.045
		var top := root+ray*.07+Y*(.216+.056*cos(j*2.62))
		_strip(root,top,Y.cross(ray)*.004,Color("78834b"))
		for i in 3:
			var dir := ray.rotated(Y,(i-1.)*1.76)
			var length := .126+.027*sin(j*5.3+i*1.91)
			var tone := Color("d1e396").lerp(Color("9ec793"),.42+.33*sin(j*1.97+i*.7))
			_blade(top,dir*length+Y*(.033+.029*cos(j*3.1+i)),.021,length*.342,tone,LEAFLET,(i+3*j)%8,2)
	for j in 3:
		var ray := _rad(j*GOLDEN+.3)
		_blade(ray*.047-Y*.024,ray*.156+Y*.049,.033,.045,Color("b58a50"),LITTER,j+3,2)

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
	if _photo:
		# Original budgets of 240 and 40 triangles, redistributed to
		# favour the two largest silhouettes. One surface per cluster.
		for i in (5 if _near else 2):
			var sides := (12 if i==0 else (8 if i==1 else 6)) if _near else (6 if i==0 else 4)
			var rings := (5 if i==0 else (3 if i==1 else 2)) if _near else 2
			_cobble(i,sides,rings)
		return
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

func _cobble(i: int,sides: int,rings: int) -> void:
	var start := _v.size()
	var first := _index.size()
	var base := _rad(i*GOLDEN)*(.0 if i==0 else .41+.117*sin(i))
	var radius := .37/(1.+i*.64)
	var size := Vector3(1.,.54+.13*sin(i*3.67+.21),.76+.13*cos(i*4.87+.83))*radius
	var tint := Color("b59b80").lerp(Color("81919b"),.52+.33*cos(i*2.1))
	var axis := Basis(Y,1.36*i)
	var cut := (_rad(.48+2.88*i)+Y*.57).normalized()
	var hardness := 2.12+.44*sin(2.7*i+.32)
	# One vertex at each pole. Other rings wrap by index, so wear and
	# normal smoothing cannot open a crack at the longitude seam.
	for row in rings+2:
		var pole := row==0 or row==rings+1
		var u := float(row-1)/(rings-1)
		var lat := lerpf(-.57,1.23 if rings>3 else (.98 if rings==3 else .59),u)
		if pole: lat = -PI*.5 if row==0 else PI*.5
		var h := sin(lat)
		var r := pow(maxf(0.,1.-pow(absf(h),hardness)),1./hardness)
		for k in (1 if pole else sides):
			var phase := (k+.32*(row%2)+.071*sin(k*3.+row+i))*TAU/sides
			var d := _rad(phase)
			var p := d*r+Y*h
			# Polished cobbles keep a broader shoulder. A spalled face
			# truncates one side and a mineral rib survives on the other.
			p -= cut*maxf(0.,cut.dot(p)-.79-.085*sin(i*3.71))*.79
			p *= 1.+.059*sin(5.2*p.x+3.01*p.y+i)*cos(4.5*p.z+1.3*i)
			p.y += .16*p.x*sin(i+3.9)+.092*p.z*cos(i*2.14)
			var pos := base+axis*(size*p)
			_point(pos,axis*(p/size),tint,STONE,Vector2(h,i*.171))
	var top := _v.size()-1
	for k in sides:
		var a := start+1+k
		var b := start+1+(k+1)%sides
		_index.append_array(PackedInt32Array([start,b,a]))
		for j in rings-1:
			# Alternate the diagonal to follow the stagger of the rings.
			if j%2==0:
				_index.append_array(PackedInt32Array([a,b,b+sides,a,b+sides,a+sides]))
			else:
				_index.append_array(PackedInt32Array([a,b,a+sides,a+sides,b,b+sides]))
			a += sides
			b += sides
		_index.append_array(PackedInt32Array([a,b,top]))
	# Average the actual clipped facets with a small ellipsoid bias. No
	# discontinuous split normals at the crown, chipped side or bottom.
	for j in range(first,_index.size(),3):
		var a := _index[j]
		var b := _index[j+1]
		var c := _index[j+2]
		var n := (_v[c]-_v[a]).cross(_v[b]-_v[a]).normalized()
		_n[a] += n
		_n[b] += n
		_n[c] += n
	for j in range(start,top+1):
		_n[j] = _n[j].normalized()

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
		if _photo:
			# The cap rolls under on the outer edge. Each rim is slightly
			# lobed and irregular instead of a single cone of blue light.
			var start := _v.size()
			for ring in 5:
				var radius: float = [.001,.48,.88,1.,.98][ring]
				var rise: float = [.65,.57,.31,.075,-.01][ring]
				for j in 13:
					var d := _rad(j*TAU/12.)
					var radial := d*radius*(1.+.06*sin(5.*d.x+i))
					var q := top+r*(radial+Y*(rise+.067*radius*cos(d.z*4.+i)))
					var normal := Y*(1.-.24*ring)+radial
					if ring<4 and j<12: _connect(_v.size(),13)
					_point(q,normal,Color("486368").lerp(Color("a8c9ab"),radius),CAP,Vector2(radial.x,radial.z))
			_point(top-Y*(r*.21),-Y,Color("b8dbbd"),LIGHT)
			var center := _v.size()-1
			for j in 12:
				var v := start+52+j
				_index.append_array(PackedInt32Array([center,v+1,v]))
			continue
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
	if _photo:
		_strip(-Y*.08,orchid,X*.006,JADE)
		for j in 6:
			var d := _rad(j*TAU/6.)
			_leaf(orchid,d*.08+Y*(.039+.025*cos(j*1.9)),Y.cross(d)*.038,Color("b1dddc"),LIGHT)
		return
	_strip(-Y*.08,orchid,X*.012,JADE)
	for j in 8:
		var d := _rad(j*GOLDEN)
		_leaf(orchid,d*.137+Y*(.114+.097*sin(j*2.1)),Y.cross(d)*.047,Color("75c9ff"),LIGHT)
