extends RefCounted
## Each prototype is a self-contained clump. The leading stems and flowers
## keep their positions as the small shoots drop out at medium distance.
enum { FLOWERS, SILVER, FERN, SHINGLE, PADS, LOTUS, REEDS, MOONCAP, AZALEA, ROSETTE, SEDGE,
	BRUSH, BRAKE, HERBS, NETTLE, DANDELION, OATS, HAIRGRASS, GRAVEL, TAPEGRASS }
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
const COLONY_REACH := { BRUSH: 51., BRAKE: 33., HERBS: 21., NETTLE: 31., DANDELION: 19., OATS: 32., HAIRGRASS: 26. }
var _cache := {}
var _material := ShaderMaterial.new()
var shingle := ShaderMaterial.new()
var lily := ShaderMaterial.new()
var _near: bool
var _photo := false
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _color := PackedColorArray()
var _uv := PackedVector2Array()
var _index := PackedInt32Array()

func _init() -> void:
	shingle.shader = preload("river_stone.gdshader")
	lily.shader = preload("lily.gdshader")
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
	var id := kind+lod*32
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
		NETTLE: _nettle()
		DANDELION: _dandelion()
		OATS, HAIRGRASS: _grass_spikes(kind==HAIRGRASS)
		GRAVEL:
			_cobble(0,9,3)
			_cobble(1,6,2)
			_cobble(2,5,2)
		TAPEGRASS: _tapegrass()
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = _v
	buffers[Mesh.ARRAY_NORMAL] = _n
	buffers[Mesh.ARRAY_COLOR] = _color
	buffers[Mesh.ARRAY_TEX_UV] = _uv
	buffers[Mesh.ARRAY_INDEX] = _index
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
	if _photo and kind in [SHINGLE,GRAVEL]:
		# A closed solid can cull its back faces, including in the shadow pass.
		shingle.set_shader_parameter("stone",preload("materials/mossy_rock_diff_1k.jpg"))
		shingle.set_shader_parameter("pores",preload("materials/mossy_rock_nor_gl_1k.jpg"))
		shingle.set_shader_parameter("grit",preload("materials/mossy_rock_rough_1k.jpg"))
		result.surface_set_material(0,shingle)
	elif kind in [LOTUS,PADS]:
		result.surface_set_material(0,lily)
	elif kind==TAPEGRASS:
		var ribbon := ShaderMaterial.new()
		ribbon.shader = preload("tapegrass.gdshader")
		result.surface_set_material(0,ribbon)
	elif COLONY_REACH.has(kind):
		var local := _material.duplicate() as ShaderMaterial
		local.set_shader_parameter("colony_reach",COLONY_REACH[kind])
		if kind in [NETTLE,DANDELION]:
			var scan := "nettle_plant" if kind==NETTLE else "dandelion_01"
			var channels := {"diff":"broad","alpha":"broad_a","nor_gl":"broad_n"}
			for channel in channels:
				local.set_shader_parameter(channels[channel],load("res://worlds/jing/materials/botany/%s_%s_1k.jpg"%[scan,channel]))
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

# Geometry follows the petiole-to-tip axis of each source leaf. The centre
# column is raised and the two halves rotate around the midrib separately.
func _herb_leaf(base: Vector3,d: Vector3,lift: float,r: float,c: Color,uv_root: Vector2,
		uv_tip: Vector2,uv_wing: Vector2,phase: float) -> void:
	var side := Y.cross(d).normalized()
	for j in 6:
		var t := j*.2
		var bow := sin(t*PI)
		var spine := base+d*t+Y*(lift*bow-.29*lift*t*t)+side*(.23*r*bow*sin(phase))
		var rim := side.rotated(d.normalized(),(.08+t*.59)*sin(phase*4.1))
		var n := rim.cross(d).normalized()
		if n.y<0.: n=-n
		var tone := c.darkened(.31*(1.-t))
		for x: float in [-1.,0.,1.]:
			if j<5 and x<1.: _connect(_v.size(),3)
			var roll := (.21+.15*cos(t*7.+phase))*r*absf(x)
			var pos := spine+rim*x*r-n*roll*bow
			var uv := uv_root.lerp(uv_tip,t)+uv_wing*x
			_point(pos,n+rim*x*.46+Y*.21+d.normalized()*(t-.5)*.32,tone,BROAD,uv)

func _nettle() -> void:
	for j in 2:
		var main := _rad(j*GOLDEN+1.)
		var base := main*.093-Y*.026
		var height := .52-.15*j
		var top := base+main*.12+Y*height
		var elbow := base.lerp(top,.59)-main*.047
		_culm(base,elbow,top,.006,Color("727336"))
		for k in 5:
			var t := .24+.183*k
			var joint := base.lerp(elbow,t/.59) if t<=.59 else elbow.lerp(top,(t-.59)/.41)
			for s in 2:
				var a := k*1.65+s*PI+j*.83+.23*sin(k+2.*j)
				var ray := _rad(a)
				var stem := joint+(ray*.051+Y*.021)*(1.-.6*t)
				_strip(joint,stem,Y.cross(ray)*.003,Color("647134"))
				var len := (.194-.09*t)*(.93+.19*sin(a*4.91))
				var d := ray*len+Y*(t-.59)*len*1.91
				var hue := Color("607535").lerp(Color("98a355"),t*.58)
				if (s+k+j)%2==0:
					_herb_leaf(stem,d,len*.24,len*.56,hue,Vector2(.181,.152),Vector2(.012,.152),Vector2(0.,.094),a)
				else:
					_herb_leaf(stem,d,len*.28,len*.55,hue,Vector2(.201,.634),Vector2(.009,.634),Vector2(0.,.083),a)

func _dandelion() -> void:
	var base := Y*.018
	for j in 10:
		var a := GOLDEN*j+.17*sin(j*2.62)
		var len := .257-.013*j+.034*cos(a)
		var ray := _rad(a)*len+Y*(.041+.0087*j)
		var c := Color("667233").lerp(Color("92a857"),j*.083)
		if j%2==0:
			_herb_leaf(base,ray,.07,len*.145,c,Vector2(.907,.896),Vector2(.304,.889),Vector2(0.,.104),a)
		else:
			_herb_leaf(base,ray,.061,len*.128,c,Vector2(.135,.919),Vector2(.093,.213),Vector2(.074,0.),a)
	# Real cupped flowerhead with a crown of separate outer ray florets.
	var top := Vector3(.072,.243,.029)
	_culm(-Y*.019,Vector3(.058,.129,.012),top,.0041,Color("819039"))
	for j in 24:
		var d := _rad(j*GOLDEN)
		var turn := Y.cross(d)
		var len := .037+.008*sin(j*3.82)
		var v := d*len+Y*(.013+.007*cos(j))
		var k := _v.size()
		for f: float in [0.,.56,1.]:
			if f<1.: _connect(_v.size())
			for s: float in [-1.,1.]:
				var offset := turn*s*(.001+.004*f)
				var q := top+v*f+offset-Y*.007*sin(f*PI)
				var uv := Vector2(.684,.133)+Vector2(q.x-top.x,q.z-top.z)*2.11
				_point(q,Y+turn*s*.41-d*.34,Color("ffe290"),15,uv)

func _grass_spikes(airy: bool) -> void:
	var hue := Color("87934b") if airy else Color("aaa25a")
	for j in 19:
		var d := _rad(j*GOLDEN+.21*cos(j*4.31))
		var len := .21+.11*sin(j*4.17)
		var h := (.26 if airy else .16)+.101*cos(j)
		var base := d*(.036+.023*sin(j*7.)) - Y*.036
		_strap(base,d,h,len,.007 if airy else .009,1.12*sin(j),hue.darkened(.17*cos(j*3.41)),BLADE,5)
		if j>=3: continue
		var bend := base+Y*(.213+.061*sin(j))+d*.027
		var top := bend+Y*(.17+.089*cos(j*2.22))+d*.09
		_culm(base,bend,top,.003,hue)
		if airy:
			for i in 3:
				var side := _rad(2.04*i+j)
				var tip := top+Y*(.028+.077*i)+side*(.057-.013*i)
				_strip(top,tip,Y.cross(side)*.0018,hue,PLUME)
				_panicle(tip,side,.078+.031*cos(i+j),j*6.3+i)
		else:
			_panicle(top,d,.158+.037*sin(j*2.),j*5.41)

func _sedge() -> void:
	for i in 16:
		var d := _rad(i*GOLDEN+.53*cos(i*3.85))
		var foot := d*(.075+.061*sin(4.71*i)) - Y*.092
		var reach := .24+.154*sin(i*7.13)
		var h := .45+.125*cos(3.6*i)-.45*reach
		var c := Color("8d7548") if i%4==1 else Color("4d5e39").lerp(Color("94944f"),.41+.33*sin(i*2.7))
		_strap(foot,d,h,reach,.009+.004*cos(i*13.),1.24*sin(i*7.55),c,BLADE,5 if i%3==1 else 4)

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
				_point(p,normal,tint.darkened(.31*(1.-float(j)/rows)),STONE,Vector2(0.,i*.171))
		# The final ring is still 1.8 degrees below the pole. Close it so
		# an exact downward ray through the crown cannot miss the surface.
		var apex:=_v.size()
		_point(base+Y*.62*w,Y,tint,STONE,Vector2(0.,i*.171))
		for k in range(apex-n-1,apex-1):
			_index.append_array(PackedInt32Array([k,k+1,apex]))

func cobble_center(i: int) -> Vector3:
	return _rad(i*GOLDEN)*(.0 if i==0 else .41+.117*sin(i))

func cobble_radius(i: int) -> float:
	return .37/(1.+i*.64)

func _cobble(i: int,sides: int,rings: int) -> void:
	var start := _v.size()
	var first := _index.size()
	var base := cobble_center(i)
	var radius := cobble_radius(i)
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

func _tapegrass() -> void:
	# A basal rosette of twisted ribbons. The last ring tapers to a
	# blunt tip and the current bends only the exposed part of the blade.
	for i in 12:
		var ray := _rad(i*GOLDEN)
		var size := .42+.19*cos(i*1.94)
		var tint := Color("658537").lerp(Color("c4b957"),.41+.39*sin(i*3.21))
		for j in 6:
			var t := j*.2
			var axis := ray*(.018+.22*t*t)+Y*(size*t-.077*t*t*t)
			var across := _rad(i*GOLDEN+1.35+2.24*t*sin(i+1.))
			var span := across*(.012-.009*pow(t,6.))
			if j<5: _connect(_v.size())
			for sign_: float in [-1.,1.]:
				_point(axis+span*sign_,Y+ray*t,tint,LEAF,Vector2(sign_,t))

func _lotus(flower: bool) -> void:
	for i in (5 if _near else 3):
		var p := _rad(i*GOLDEN)*(.0 if i==0 else .49+.072*sin(i*2.4))
		p.y = .006+.0014*i
		var k := _v.size()
		var n := 38 if _near else 12
		var c := Color("38694f").lerp(Color("8d9d3e"),.29+.27*cos(i*3.6))
		var r := .217+.045*cos(i*4.1)
		_point(p,Y,c,LILY)
		# The two lobes meet just short of the stem. A flat bearing
		# ring rests on the water, then the exposed lip rolls up.
		for j in n+1:
			var a := i*2.1+j*(TAU-.13)/n
			var d := _rad(a)
			var t := minf(j,n-j)*TAU/n
			var lobe := .73+.27*smoothstep(-.15,.46,t)
			var span := d*r*lobe*(.966+.064*sin(3.*a+i)+.024*cos(8.*a)+.014*sin(17.*a+i))
			span.z *= .93
			var roll := .012*sin(3.*a+i)+.006*cos(7.*a+i)+.005*sin(9.*a)
			var lift := maxf(-.005,roll)+.008*(1.-lobe)
			var uv := Vector2(d.x,d.z)
			var idx := _v.size()
			_point(p+span*.83+Y*(.24*roll),Y-d*roll*3.,c,LILY,uv*.83)
			_point(p+span+Y*lift,Y-d*lift*27.,c,LILY,uv)
			if j<n:
				_index.append_array(PackedInt32Array([k,idx,idx+2]))
				_connect(idx)
	if not flower: return
	var at := Vector3(.039,.334,.068)
	_strip(-Y*.27,at,X*.013,MOSS)
	_strip(-Y*.27,at,Vector3.BACK*.012,MOSS)
	for i in (23 if _near else 10):
		var d := _rad(i*GOLDEN)
		var t := i/(23. if _near else 10.)
		var tip := d*(.183-.124*t)+Y*(.04+.119*t+.011*sin(i*1.72))
		var p := at+Y*(.019*t)
		var side := d.cross(Y)
		if not _near:
			_leaf(p,tip,side*(.078-.042*t),Color.WHITE,PETAL)
			continue
		# Petals droop below their chord, then cup toward the tip.
		var axis := (Y*tip.dot(d)-d*tip.y).normalized()
		for j in 6:
			var u := 1.-pow(1.-j*.2,1.54)
			var bow := sin(PI*u)
			var width := sqrt(maxf(.0004,bow))*(.065-.033*t)
			var centre := p+tip*u-axis*(.033*bow)
			var n := axis+tip.normalized()*.58*cos(PI*u)
			for k in 3:
				var s := float(k-1)
				if j<5 and k<2: _connect(_v.size(),3)
				var vertex := centre+width*(side*s+axis*(.21*s*s))
				_point(vertex,n-side*(s*.4),Color.WHITE,PETAL,Vector2(s,u))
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
