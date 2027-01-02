extends RefCounted
## One surface per prototype, shared by all instances in a streamed cell.
## Forks are deterministic at all three LODs, including the tree's lean.
const Sprays := preload("res://worlds/jing/flora_sprays.gd")
const Native = preload("trees/native_stands.gd")
var _hardwood: ShaderMaterial
const WholeTree = preload("trees/whole_tree.gd")
const Canopy := "res://worlds/brumere/nature/canopy/"
var bake := false
var _lod_indices := PackedInt32Array()
const Y := Vector3.UP
const X := Vector3.RIGHT
const BARK := Color("60473a")
const GOLDEN := 2.39996323

var _cache := {}
var _material: ShaderMaterial
var _branch_material: ShaderMaterial
const Boughs = preload("trees/boughs.gd")
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _col := PackedColorArray()
var _uv := PackedVector2Array()
var _meta := PackedVector2Array()
var _indices := PackedInt32Array()
var _lod: int
var _style: int
var _stock: String
var _photo := false

func set_photo(enabled: bool) -> void:
	if enabled == _photo: return
	_photo = enabled
	_material = null
	_hardwood = null
	_cache.clear()

func mesh(kind: String, style: int, lod: int) -> Mesh:
	_lod = clampi(lod,0,2)
	_style = posmod(style,3)
	_stock = kind
	var key := StringName("%s_%d_%d" % [kind,_style,_lod])
	if _cache.has(key):
		return _cache[key]
	var native := _photo and kind in Native.TYPES
	var specimen := _photo and kind in WholeTree.SPECIES
	if _photo and _lod>0 and (specimen or native or kind in ["sapling","bamboo"]):
		if not _branch_material: _branch_material = Boughs.material()
		if native: Native.new().build(self,kind,_style,_lod)
		elif specimen: WholeTree.new().build(self,kind,_style,_lod)
		elif kind=="bamboo": _bamboo()
		else: Boughs.sapling(self,_style,_lod)
		return _finish(key,_branch_material)
	if (specimen or native) and not bake and _lod==0:
		var path := WholeTree.path(kind,_style)
		if ResourceLoader.exists(path):
			var tree := load(path) as ArrayMesh
			if tree and tree.get_surface_count()==1 and tree.surface_get_material(0):
				_cache[key] = tree
				return tree
	if not _material:
		_material = ShaderMaterial.new()
		if _photo:
			_material.shader = preload("flora_photo.gdshader")
			_material.set_shader_parameter("pine_bark",preload(Canopy+"knotted_pine_bark_diff_2k.jpg"))
			_material.set_shader_parameter("pine_n",preload(Canopy+"knotted_pine_bark_nor_gl_2k.jpg"))
			_material.set_shader_parameter("pine_arm",preload(Canopy+"knotted_pine_bark_arm_1k.jpg"))
			_material.set_shader_parameter("bark",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
			_material.set_shader_parameter("bark_n",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
			_material.set_shader_parameter("bark_r",preload("res://assets/surfaces/bark_willow_rough_1k.jpg"))
			_material.set_shader_parameter("stone",preload("materials/mossy_rock_diff_1k.jpg"))
			_material.set_shader_parameter("stone_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))
			_material.set_shader_parameter("needles",preload("materials/forest/pine_tree_01_twig_diff_1k.jpg"))
			_material.set_shader_parameter("needles_a",preload("materials/forest/pine_tree_01_twig_alpha_1k.jpg"))
			_material.set_shader_parameter("needles_n",preload("materials/forest/pine_tree_01_twig_nor_gl_1k.jpg"))
			_material.set_shader_parameter("leaflet",preload("materials/canopy_detail/LeafSet024_2K-JPG_Color.jpg"))
			_material.set_shader_parameter("leaflet_a",preload("materials/canopy_detail/LeafSet024_2K-JPG_Opacity.jpg"))
			_material.set_shader_parameter("leaflet_n",preload("materials/canopy_detail/LeafSet024_2K-JPG_NormalGL.jpg"))
			_material.set_shader_parameter("maple",preload("materials/canopy_detail/LeafSet027_2K-JPG_Color.jpg"))
			_material.set_shader_parameter("maple_a",preload("materials/canopy_detail/LeafSet027_2K-JPG_Opacity.jpg"))
			_material.set_shader_parameter("maple_n",preload("materials/canopy_detail/LeafSet027_2K-JPG_NormalGL.jpg"))
			_material.set_shader_parameter("single",preload("materials/forest/island_tree_02_leaves_diff_1k.jpg"))
			_material.set_shader_parameter("single_a",preload("materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
			_material.set_shader_parameter("single_n",preload("materials/forest/island_tree_02_leaves_nor_gl_1k.jpg"))
		else:
			_material.shader = preload("res://worlds/jing/flora.gdshader")
		_material.set_shader_parameter("sprays",Sprays.new().build(_photo))
	if native:
		Native.new().build(self,kind,_style,_lod)
		if kind=="hackberry":
			if not _hardwood:
				_hardwood = _material.duplicate() as ShaderMaterial
				_hardwood.set_shader_parameter("single",preload("materials/botany/island_tree_03_leaves_diff_1k.jpg"))
				_hardwood.set_shader_parameter("single_a",preload("materials/botany/island_tree_03_leaves_alpha_1k.jpg"))
				_hardwood.set_shader_parameter("single_n",preload("materials/botany/island_tree_03_leaves_nor_gl_1k.jpg"))
			return _finish(key,_hardwood)
	elif specimen:
		WholeTree.new().build(self,kind,_style,_lod)
	else: _generate(kind)
	if _v.is_empty(): return null
	return _finish(key)

func _generate(kind: String) -> void:
	match kind:
		"pine": _tree(Sprays.PINE)
		"sapling": _sapling()
		"maple": _tree(Sprays.MAPLE)
		"blossom": _tree(Sprays.BLOSSOM)
		"willow": _tree(Sprays.WILLOW)
		"bamboo": _bamboo()
		"grass": _meadow(false)
		"reeds": _meadow(true)
		"rock": _stone()
		"shrub": _shrub()
		_:
			push_error("Unknown Jing flora: %s" % kind)

func _finish(key: StringName, override: ShaderMaterial=null) -> Mesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _col
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _meta
	arrays[Mesh.ARRAY_INDEX] = _indices
	var result := ArrayMesh.new()
	result.resource_name = key
	var lods := {}
	if not _lod_indices.is_empty():
		lods[.036] = _lod_indices
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	_lod_indices.clear()
	result.surface_set_material(0,override if override else _material)
	_cache[key] = result
	_v.clear()
	_n.clear()
	_col.clear()
	_uv.clear()
	_meta.clear()
	_indices.clear()
	return result

func _point(p: Vector3, n: Vector3, tint: Color, uv: Vector2, mode: float, sway := 0.) -> void:
	_v.append(p)
	_n.append(n.normalized())
	_col.append(tint)
	_uv.append(uv)
	_meta.append(Vector2(mode,sway))

func _join(k: int, stride: int) -> void:
	_indices.append_array(PackedInt32Array([
		k,k+stride,k+1,k+1,k+stride,k+stride+1
	]))

func _radial(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

# Build a single tapered, continuous tube through all the crooks in a limb.
func _stem(path: PackedVector3Array, r0: float, r1: float, sides: int, tint := BARK, mode := 0.) -> void:
	var axis := (path[1]-path[0]).normalized()
	var side := axis.cross(Y if absf(axis.y)<.8 else X).normalized()
	var along := 0.
	for j in path.size():
		var f := j/float(path.size()-1)
		if j > 0:
			along += path[j].distance_to(path[j-1])
		axis = (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		side = side.slide(axis).normalized()
		var across := axis.cross(side)
		var radius := lerpf(r0,r1,f)
		if j == 0 and r0 > .21:
			radius *= 1.38
		var tone := tint.darkened(.19*(1.-f))
		for i in sides+1:
			var a := TAU*i/sides
			var n := side*cos(a)+across*sin(a)
			var p := path[j]+n*radius*(1.0+.072*cos(5.*a+j))
			if j+1 < path.size() and i < sides:
				_join(_v.size(),sides+1)
			var wrap := a*r0
			if _photo and mode == 0.:
				# Whole rotations of the photograph meet at the seam.
				wrap = a/TAU*maxf(1.,roundf(r0*TAU*1.17))
			_point(p,n,tone,Vector2(wrap,along),mode)

func _card(tile: int, root: Vector3, branch: Vector3, half_span: Vector3,
		tint: Color, sway := 1., base_sway := 0.) -> void:
	var uv := Vector2(tile % 4, tile >> 2)
	var down := tile == Sprays.WILLOW
	var lower := 0.003 if down else .997
	var upper := 1.-lower
	var side := half_span.normalized()
	var n := (Y*.83+branch.normalized()*.39).normalized()
	if _photo:
		n = (Y*.65+branch.normalized()*.75).normalized()
	var dark := tint.darkened(.37 if tile == Sprays.TURF else .19)
	if _photo and down and _lod<2:
		var twist := 1.17*sin(root.x*7.41+root.z*2.89)
		var along := branch.normalized()
		var count := 4 if _lod==0 else 2
		for j in count+1:
			var f := float(j)/count
			var p := root+branch*f+(side*twist+Y.cross(side)*.86)*(.17*sin(PI*f)+.06*sin(2.*PI*f))
			var span := half_span.rotated(along,twist*f)
			if j<count: _join(_v.size(),2)
			for x: float in [-1.,1.]:
				_point(p+span*x,n+side*x*.37,dark.lerp(tint,f),uv+Vector2(.5+x*.496,.003+.994*f),
						3.,lerpf(base_sway,sway,f))
		return
	_join(_v.size(),2)
	if _photo and tile in [Sprays.PINE,Sprays.MAPLE,Sprays.BLOSSOM,Sprays.LEAF,Sprays.BAMBOO]:
		# Roll the tips independently of the join at the twig. A little
		# twist keeps long shoots from vanishing in the edge-on view.
		var twist := sin(branch.x*14.6+branch.z*7.2+root.y*4.)
		var front := half_span.rotated(branch.normalized(),.66*twist)
		var skew := branch*(.165*twist)
		var base := half_span*.83
		_point(root-base,n-side*.46,dark,uv+Vector2(.003,lower),3.,base_sway)
		_point(root+base,n+side*.46,dark,uv+Vector2(.997,lower),3.,base_sway)
		if _lod==0:
			var fold := half_span.rotated(branch.normalized(),-.45*twist)
			var rib := root+branch*.55+Y*(branch.length()*(.088+.054*twist))
			var mid := dark.lerp(tint,.56)
			var flex := lerpf(base_sway,sway,.41)
			_join(_v.size(),2)
			_point(rib-fold,n-side*.51,mid,uv+Vector2(.003,.45),3.,flex)
			_point(rib+fold,n+side*.51,mid,uv+Vector2(.997,.45),3.,flex)
		_point(root+branch-front-skew,n-side*.33,tint,uv+Vector2(.003,upper),3.,sway)
		_point(root+branch+front+skew,n+side*.33,tint,uv+Vector2(.997,upper),3.,sway)
		return
	_point(root-half_span,n-side*.34,dark,uv+Vector2(.003,lower),3.,base_sway)
	_point(root+half_span,n+side*.34,dark,uv+Vector2(.997,lower),3.,base_sway)
	_point(root+branch-half_span,n-side*.34,tint,uv+Vector2(.003,upper),3.,sway)
	_point(root+branch+half_span,n+side*.34,tint,uv+Vector2(.997,upper),3.,sway)

static func trunk_path(tile: int,seed: float) -> PackedVector3Array:
	var pine := tile == Sprays.PINE
	var h := 9.6 if pine else (7.4 if tile==Sprays.WILLOW else (5.35 if tile==Sprays.BLOSSOM else 6.15))
	var lean := Vector3(cos(seed),0.,sin(seed))*(1.48 if pine else .74)
	var turn := Y.cross(lean)
	return PackedVector3Array([
		-Y*.58,Y*h*.13+lean*.16,Y*h*.28+lean*.73+turn*.18,
		Y*h*.43+lean*.49+turn*.44,Y*h*.58+lean*1.15+turn*.35,
		Y*h*.78+lean*1.4-turn*.19,Y*h*.95+lean
	])

func _tree(tile: int) -> void:
	var pine := tile == Sprays.PINE
	var willow := tile == Sprays.WILLOW
	var colour: Color
	match tile:
		Sprays.PINE: colour = [Color("467660"),Color("38685c"),Color("5d794b")][_style]
		Sprays.MAPLE: colour = [Color("e65422"),Color("edae33"),Color("ca3322")][_style]
		Sprays.WILLOW: colour = [Color("84a451"),Color("6a9c60"),Color("90a944")][_style]
		_: colour = [Color("ffc1bd"),Color("f8dbd0"),Color("f490a4")][_style]
	var seed := _style*2.13+.36+tile*1.58
	var path := trunk_path(tile,seed)
	var trunk_width := .37 if pine or willow else .277
	if _lod == 2:
		_stem([path[0],path[2],path[4],path[6]],trunk_width,.09,3)
	else:
		_stem(path,trunk_width,.063,11 if _lod==0 else 4)
	if _lod == 0:
		for i in 7:
			var d := _radial(i*GOLDEN+seed)
			_stem([path[1]*.64,d*.37+Y*.16,d*(.8+.34*sin(7.*i))-Y*.13],.157,.045,5)
	# Alternating limbs trail off into horizontal clouds on the pines.
	for i in 8:
		var t := i/7.
		var angle := seed+i*GOLDEN+.37*sin(i*4.+seed)
		var d := _radial(angle)
		var side := Y.cross(d)
		var section := 2.+3.8*t
		var start := path[int(section)].lerp(path[int(section)+1],fmod(section,1.))
		var reach := (3.04 if pine else 2.52)*(1.-.48*t)*(1.+.16*sin(i*3.3+seed))
		var bend := start + (d*.56+side*.11)*reach + Y*(.28 if pine else .88)
		var end := start + d*reach + Y*(.57 if pine else 1.19)
		if i == 7:
			end = path[6]
		elif _lod < 2:
			if _lod == 0:
				var joint := bend.lerp(end,.52)+Y*(.22*sin(angle*4.))+side*.16
				_stem([start,bend,joint,end],.143-.061*t,.033,6)
			else:
				_stem([start,bend,end],.143-.061*t,.033,3)
		var tint := colour.darkened(.18*(1.-t)).lightened(.06*sin(angle*3.))
		var extent := 1.47+.25*cos(i*4.6+seed)
		if pine:
			extent *= 1.23-.36*t
		var center := end
		if _lod == 2:
			center = end.lerp(start,.35)
			extent *= 1.34
		elif _lod == 1:
			center = end.lerp(start,.16)
			extent *= 1.23
		_cloud(tile,center,extent,angle,tint)
		if _lod == 0 and i < 7:
			for sign_side in [-1.,1.]:
				var tip: Vector3 = bend+side*sign_side*extent*.57+d*.36+Y*(.45+.21*cos(angle*3.))
				_stem([bend,tip],.068,.018,4)
				_cloud(tile,tip,extent*.68,angle+sign_side,tint.darkened(.08),true)
		if willow and i < 7:
			var veils := 8 if _lod==0 else (2 if _lod==1 else 1)
			for k in veils:
				var bearing := _radial(angle+.47*(k-.5*(veils-1)))
				var q := end+bearing*.89+Y*.31
				var fall := minf(q.y-.46,3.55+sin(i*3.+k+seed))
				_card(Sprays.WILLOW,q,bearing*.23-Y*fall,Y.cross(bearing)*(.31 if _lod==0 else .97),tint.darkened(.13*sin(k)),2.8,.33)

# Calibrated petiole positions inside each of the nine cells on each
# ambientCG sheet. Match the footprint of the scanned stem to the twig
# even on blades with an asymmetric margin or a strongly curved stalk.
const GREEN_BASE := [Vector2(.538,.977),Vector2(.492,.96),Vector2(.478,.964),
	Vector2(.484,.957),Vector2(.508,.972),Vector2(.527,.978),
	Vector2(.58,.956),Vector2(.48,.966),Vector2(.466,.97)]
const MAPLE_BASE := [Vector2(.503,.942),Vector2(.526,.94),Vector2(.467,.96),
	Vector2(.522,.935),Vector2(.46,.941),Vector2(.535,.952),
	Vector2(.529,.95),Vector2(.618,.946),Vector2(.476,.973)]

func _blade(origin:Vector3, delta:Vector3, wing:Vector3, shade:Color, phase:float, flex:float, curved:bool, specimen:=false) -> void:
	var maple := _stock=="maple"
	var pick := posmod(roundi(phase*27.23),9)
	var cell := Vector2(pick%3,floorf(pick/3.))
	var heel: Vector2 = MAPLE_BASE[pick] if maple else GREEN_BASE[pick]
	var length_m := delta.length()
	var length_axis := delta.normalized()
	var span := wing.slide(length_axis).normalized()
	var normal := span.cross(length_axis)
	if normal.y<0.: normal=-normal
	# Thin hanging blades, broader orchard shoots and fan-shaped maples.
	var width := (.99 if maple else (.31 if _stock=="willow" else .79))
	width *= length_m*(.95+.105*cos(phase*1.7))
	var rows := 3 if specimen else (2 if curved else 1)
	var columns := 3 if specimen else 2
	var mode := (10.16 if specimen else 5.)+(.21 if maple else 0.)
	var stain := shade.darkened(.051+.14*sin(phase))
	for j in rows+1:
		var t := j/float(rows)
		var s := sin(PI*t)
		var across := span.rotated(length_axis,t*.68*sin(phase*2.31))
		var bow := origin+delta*t+normal*length_m*.124*s
		var bend := normal+length_axis*.32*(2.*t-1.)+Y*.18
		for k in columns:
			if j<rows and k+1<columns: _join(_v.size(),columns)
			var x := float(k)/(columns-1)
			var local_uv := Vector2(lerpf(.032,.968,x),lerpf(heel.y,.008,t))
			var lateral := local_uv.x-lerpf(heel.x,.5,t)
			var p := bow+across*width*lateral-normal*width*absf(lateral)*.19*s
			var n := bend+across*(lateral*.86+.13*sin(phase+t))
			_point(p,n,stain,(cell+local_uv)/3.,mode,flex+.15*t)

# Each broadleaf shoot has a live twig with alternating leaves. Rotated
# insertion points reveal the lower surfaces at oblique canopy angles.
func _sprig(root:Vector3,shoot:Vector3,wing:Vector3,tint:Color,twist:float,initial:float,flex:float) -> void:
	var axis := shoot.normalized()
	var side := wing.slide(axis).normalized()
	var normal := side.cross(axis)
	if normal.y<0.: normal=-normal
	var length_m := shoot.length()
	var phase := root.dot(Vector3(17.17,7.31,13.91))+twist*6.7
	var fork := root+shoot*.37+normal*length_m*.048
	var tip := root+shoot*.745
	for j in 3:
		if j<2: _join(_v.size(),2)
		var anchor := root if j==0 else (fork if j==1 else tip)
		for sign_x:float in [-1.,1.]:
			_point(anchor+side*sign_x*(.0044-.00139*j),normal+side*sign_x*.6,
				tint,Vector2(sign_x,.5*j),5.44,lerpf(initial,flex,j*.37))
	var count := 5 if _lod==0 else 3
	for i in count:
		var step := i/float(count-1)
		var t := lerpf(.13,1.,step)+.054*sin(phase+i*4.4)*(1.-step)
		var petiole := root.lerp(fork,2.*t) if t<.5 else fork.lerp(tip,2.*t-1.)
		var angle := phase+GOLDEN*i
		var spiral := side.rotated(axis,.96*twist*t+.57*sin(angle))
		var lateral := (1. if i%2 else -1.)*(1.-.37*step)
		var dir := axis*(.33+.35*step)+spiral*lateral+normal*(.28*cos(angle))
		if i==count-1: dir=axis+spiral*.27*sin(phase)
		if _stock=="willow": dir-=Y*.33
		var size := clampf(length_m*(.337+.067*sin(angle)),.103,.259)
		if _stock=="willow": size*=1.21
		if _stock=="maple": size*=1.12
		var tilt := normal.cross(dir).rotated(dir.normalized(),.64*sin(phase+i))
		_blade(petiole,dir.normalized()*size,tilt,tint,angle,
			lerpf(initial,flex,t*.74),_lod==0 and (i==0 or i==count-1))

# A pine spray follows its original bent shoot and photographed needle mask.
func _shoot(pine: bool, root: Vector3, shoot: Vector3, wing: Vector3, tint: Color, twist: float, lateral := false,
		initial := .07,flex := .91) -> void:
	if not pine:
		_sprig(root,shoot,wing,tint,twist,initial,flex)
		return
	var axis := shoot.normalized()
	var across := wing.slide(axis).normalized()
	var normal := across.cross(axis)
	if normal.y < 0.: normal = -normal
	# The oblique scan turns through a tighter bend than the upright spray.
	# Keep an intermediate pair on both so no triangle crosses the opaque
	# extrusion around the top edge of the needles on the source atlas.
	var segments := 2 if _lod==0 else 1
	for i in segments+1:
		var f := i/float(segments)
		var p := root+shoot*f+normal*shoot.length()*.061*sin(PI*f)
		var side := across.rotated(axis,twist*(f-.42))
		var n := (Y*.71+normal.rotated(axis,twist*(f-.42))*.59+axis*(f-.23)*.42).normalized()
		# Two different sprays on the pine scan. The second grows sideways.
		var centre := Vector2(lerpf(.135,.129,f),lerpf(.438,.042,f))
		var edge := Vector2(.021+.073*f+.037*sin(PI*f),0.)
		var span := .396
		var offset := 0.
		if lateral:
			# Asymmetric silhouette. The first stem crosses y=.470, while
			# the available transparent gutter extends mostly above it.
			var k := roundi(f*2.)
			var low: float = [.417,.339,.343][k]
			var high: float = [.484,.524,.518][k]
			centre = Vector2([.657,.774,.938][k],(low+high)*.5)
			edge = Vector2(0.,(high-low)*.5)
			offset=centre.y-[.470,.438,.415][k]
			span = .281
		if i < segments: _join(_v.size(),2)
		for sign_x: float in [-1.,1.]:
			var reach := (offset+edge.length()*sign_x)*shoot.length()/span
			_point(p+side*reach,n+side*sign_x*.29,tint.darkened(.16*(1.-f)),
					centre+edge*sign_x,4.,lerpf(initial,flex,f))

# Individual needles radiate from the same curved internode as each
# photographed spray. Their tips give volume when seen edge-on at eye level.
func _needles(p: Vector3,shoot: Vector3,wing: Vector3,hue: Color,phase: float,count: int) -> void:
	var axis := shoot.normalized()
	var side := wing.slide(axis).normalized()
	var normal := side.cross(axis)
	if normal.y<0.: normal=-normal
	for j in count:
		var f := .16+.76*(float(j)+.2*sin(phase+j))/count
		var v := side.rotated(axis,phase+j*GOLDEN)
		var spread := axis.cross(v)*(.0014+.00065*cos(phase-j))
		var a := p+shoot*f+normal*(shoot.length()*.122*minf(f,1.-f))
		var b := a+(axis*(.59+.27*f)+v*.79+Y*.11)*(.117+.043*sin(phase+j*1.62))
		var tint := hue.lightened(.09+.06*cos(phase+j*2.4))
		var k := _v.size()
		var sway := .07+.84*f
		_point(a-spread,v+Y*.65,hue,Vector2.ZERO,9.,sway)
		_point(a+spread,v+Y*.85,hue,Vector2.RIGHT,9.,sway)
		_point(b,v+Y*.92,tint,Vector2(.5,1.),9.,sway+.083)
		_indices.append_array(PackedInt32Array([k,k+2,k+1]))

# Reuse the cone scales in the same scan. Closed, uneven rings give them
# real volume when a low branch passes over the player's head.
func _cone(root: Vector3, axis: Vector3, phase: float) -> void:
	var side := axis.cross(X).normalized()
	var width := axis.length()*.31
	for j in 5:
		var f := j*.25
		var radius := width*(.09+.95*pow(maxf(0.,sin(f*PI)),.69))
		for i in 6:
			var a := TAU*i/5.
			var ray := side.rotated(axis.normalized(),a+.21*j)
			var p := root+axis*f+ray*radius*(1.+.074*cos(a*3.+phase))
			if j<4 and i<5: _join(_v.size(),6)
			_point(p,ray+axis.normalized()*(f*2.-1.),Color.WHITE,Vector2(.31+.10*i/5.,.14+.159*f),6.)

# Juveniles have live needles almost to the ground. The same whorls and
# leader are used in all three meshes, with just one surface per stand.
func _sapling() -> void:
	var seed := _style*1.91+.8
	var h := 3.71+.36*sin(seed)
	var tilt := _radial(seed)*.31
	var tint: Color = [Color("647441"),Color("526341"),Color("636a3c")][_style]
	var root := -Y*.31
	var top := Y*h+tilt
	if _lod==0:
		# The live stem and the side shoots must follow the same curve when
		# the vertex shader bends the leader away from its neighbours.
		_stem([root,root.lerp(top,.25),root.lerp(top,.5),root.lerp(top,.75),top],.085,.015,6)
	else:
		_stem([root,top],.085,.015,3)
	for j in 15:
		if _lod==2 and j%3: continue
		var t := j/14.
		var phase := seed+j*GOLDEN+.42*sin(j*1.42+seed)
		var d := _radial(phase)
		var side := Y.cross(d)
		var start := root.lerp(top,.23+t*.75)
		var reach := (1.12+.22*cos(j*3.+seed))*(1.-t*.72)
		var rise := -.17+.62*t+.16*sin(phase*1.83)
		var branch := d*reach+Y*rise
		var c := tint.darkened(.24*(1.-t)+.077*sin(phase*2.))
		if _photo and _lod==0:
			var joint := start+branch*.58
			if j<6:
				joint -= Y*.061
				var crook := start.lerp(joint,.65)+side*(.043*sin(seed+j))+Y*.031
				var bend := joint.lerp(start+branch,.38)-Y*.019
				_stem([start,crook,joint,bend,start+branch],.027,.004,5)
			else:
				_stem([start,start+branch],.022,.004,4)
			# Several short photographed tips, growing from the actual
			# crooked bough, instead of a metre-wide folded card at eye height.
			for k in 10:
				var s := -1. if k%2 else 1.
				var f := (k+1)/10.
				var ray := d.rotated(Y,s*(1.-f)*1.33)
				var anchor := start.lerp(joint,f/.58) if f<.58 else joint.lerp(start+branch,(f-.58)/.42)
				if j<6:
					var nearest := minf(f/.377,(.58-f)/.203)
					if f<.58: anchor += (side*(.043*sin(seed+j))+Y*.031)*nearest
					else: anchor -= Y*.019*minf((f-.58)/.1596,(1.-f)/.2604)
				var sprout := (ray*.32+Y*(.197+.126*sin(phase+k)))*(.82+.15*reach+.14*sin(phase+2.41*k))
				var wing := Y.cross(ray)+Y*(s*.57+.25*sin(phase+k))
				var twist := sin(phase+k*1.5)
				var lateral := k%3!=0
				_shoot(true,anchor,sprout,wing,c,twist,lateral)
				_needles(anchor,sprout,wing,c,phase+k,8 if lateral else 13)
				if k%2==0:
					_shoot(true,anchor+sprout*.19,sprout.rotated(Y,-s*.79)*.81,wing.rotated(Y,-s*.79),c,-s*.54,true,.23)
				else:
					_shoot(true,anchor+sprout*.31,(sprout.rotated(Y,s*.96)-Y*.07)*.77,wing.rotated(ray,1.11),c,-twist,true,.33)
			continue
		var overlap := 1.84 if _lod==2 else 1.38
		var wing := (side+Y*.55*cos(phase))*(.34+.32*reach)*overlap
		_card(Sprays.PINE,start,branch*1.16+Y*.43*overlap,wing,c,.71)
		if _lod==1 and j%3==0:
			_card(Sprays.PINE,start+branch*.32,branch*.78+Y*.61,wing.rotated(d,1.15)*.82,c,.67)


func _cloud(tile: int, center: Vector3, extent: float, seed: float, tint: Color, small := false) -> void:
	var pine := tile == Sprays.PINE
	var card_tile := Sprays.LEAF if tile == Sprays.WILLOW else tile
	var depth := .58 if pine else .86
	if _lod == 2:
		var width := _radial(seed)*extent*1.15
		_card(card_tile,center-Y*depth*.69,Y*depth*2.,width,tint)
		if tile != Sprays.WILLOW:
			_card(card_tile,center-Y*depth*.52,Y*depth*1.76,Y.cross(width),tint)
		return
	var count := (10 if small else 26) if _lod==0 else 8
	for j in count:
		var d := _radial(seed+j*GOLDEN)
		var t := j/float(count)
		var radius := extent*(1.08-.45*t+.18*sin(j*4.4+seed))
		var rise := depth*(1.65*t+.36*sin(2.*j+seed)-.47)
		var root := center-Y*depth*.23
		var tip := center+d*radius+Y*rise
		var width := extent*(.45 if _lod==0 else .75)
		var tilt := .49*cos(seed+2.17*j)
		var tone := tint.lightened(.127*t).darkened(.087*(1.-sin(3.*j+seed)))
		if _lod == 0:
			root = root.lerp(tip,.12)
		_card(card_tile,root,tip-root,(Y.cross(d)+Y*tilt)*width,tone,.77,.16)

func _shrub() -> void:
	var tint: Color = [Color("748a46"),Color("739558"),Color("7d974c")][_style]
	if _photo:
		tint = tint.lerp(Color("4b542d"),.59)
		for i in (12 if _lod==0 else 6):
			var direction := _radial(_style+i*GOLDEN)
			var fork := direction*(.21+.15*sin(i*3.24)) + Y*(.13+.075*cos(i))
			if _lod==0: _stem([-Y*.11,fork],.016,.007,3)
			for j in (3 if _lod==0 else 2):
				var ray := direction.rotated(Y,.91*j-.8)
				_shoot(false,fork,ray*(.34+.09*cos(j+i))+Y*(.31+.23*sin(i+2.*j)),Y.cross(ray),tint,1.42*sin(j+i))
		return
	_cloud(Sprays.LEAF,Y*.14,.83,_style,tint)
	if _lod == 0 and _style != 1:
		for i in 7:
			var d := _radial(i*GOLDEN)
			_card(Sprays.BLOSSOM,Y*.34+d*.37,d*.19+Y*(.35+.19*sin(i)),Y.cross(d)*.13,Color("ffdfbc"))

func _meadow(reeds: bool) -> void:
	var hue: Color = [Color("9cad5f"),Color("819d57"),Color("c0b360")][_style]
	if _photo: hue = [Color("73784a"),Color("596a3d"),Color("897644")][_style]
	var count := 8 if _lod == 0 else (4 if _lod == 1 else 2)
	var h := 1.24 if reeds else .51
	if _photo:
		# Mip levels of the old turf card merged the blades into a pale
		# rectangle on distant banks. Keep the leading leaves at every
		# distance, reducing each to one triangle beyond the near field.
		for i in (19 if _lod==0 else count*2):
			var radial := _radial(_style+GOLDEN*i+.39*cos(i*2.92))
			var foot := radial*(.12+.067*sin(2.5*i))-Y*.11
			var width := (.011+.005*cos(i))*(1.21 if reeds else 1.)
			var side := Y.cross(radial)*width
			var c := hue.lerp(Color("987342"),.74 if i%5==0 else .08)
			var top := foot+Y*h*(.77+.34*sin(i+_style))+radial*(.34+.19*cos(2.2*i))
			var k := _v.size()
			if _lod>0:
				_point(foot-side*1.72,Y,c.darkened(.54),Vector2.ZERO,1.)
				_point(foot+side*1.72,Y,c.darkened(.54),Vector2.ZERO,1.)
				_point(top,Y+radial*.27,c,Vector2(.5,.5),1.,.69)
				_indices.append_array(PackedInt32Array([k,k+2,k+1]))
				continue
			for j in 6:
				var t := j*.2
				var spine := foot.lerp(top,t)+(Y*h*.29-radial*.103)*sin(t*PI)
				var curl := side.rotated(radial,t*1.26*sin(i+_style))*(1.-.73*t*t)
				k=_v.size()
				if j==5:
					_point(spine,Y+radial*.3,c,Vector2(.5,.5),1.,.69)
					_indices.append_array(PackedInt32Array([k-2,k,k-1]))
				else:
					if j<4: _join(k,2)
					for edge: float in [-1.,1.]:
						var n := Y+radial*(1.-t)+curl.normalized()*edge*.42
						_point(spine+curl*edge,n,c.darkened(.54*(1.-t)),Vector2(.5+.41*edge,t*.5),1.,t*t*.69)
		if not reeds or _lod==2: return
		for i in (3 if _lod==0 else 1):
			var d := _radial(i*GOLDEN+_style)
			var base := d*.12-Y*.12
			var top := d*(.26+.19*cos(i+_style))+Y*(1.21+.24*sin(i*8.24+_style))
			var plume := Color("ac9268").darkened(.14*sin(i*1.39+_style))
			var tip := top+Y*.24+d*.11
			_stem([base,top,tip],.008,.0015,3,Color("877242"),1.)
			for j in (8 if _lod==0 else 3):
				var ray := _radial(j*GOLDEN+i)
				var t := (.09 if _lod==0 else .31)*j
				var start := top.lerp(tip,t)
				var end := top.lerp(tip,t+.38)+ray*(.059-.066*t)
				var wing := ray.cross(Y)*(.011 if _lod==0 else .016)
				var k := _v.size()
				_point(start-wing,Y,plume.darkened(.23),Vector2.ZERO,1.)
				_point(start+wing,Y+ray*.37,plume,Vector2(.5,.5),1.)
				_point(end,Y,plume,Vector2.ONE,1.,.21)
				_indices.append_array(PackedInt32Array([k,k+2,k+1]))
		return
	for i in count:
		var d := _radial(i*GOLDEN + _style)
		var height := h*(1.+.21*cos(i*4.21+_style))
		var root := d*.23-Y*.095
		_card(Sprays.TURF,root,Y*height+d*.22,Y.cross(d)*.47,hue,1.29 if reeds else .57)
		if reeds and i%2==0 and _lod<2:
			var base := root*.84
			var top := base+Y*height*1.17+d*.18
			_stem([base,top],.01,.005,3,Color("a39159"),1.)
			_card(Sprays.PLUME,top,Y*.39+d*.11,Y.cross(d)*.111,Color("ffe6af"),1.36)

static func culm(i: int,style: int,photo: bool) -> PackedVector3Array:
	var a := i*GOLDEN+style*1.4
	var d := Vector3(cos(a),0.,sin(a))
	var base := d*(.19+.14*i)-Y*.35
	var h := 6.52+1.17*cos(i*1.8+style*.6)
	var top := base+Y*h+d*(.4+.45*sin(6.47*i))
	if not photo: return PackedVector3Array([base,top])
	top += d*(.32+.63*cos(i*4.+style))
	return PackedVector3Array([base,base.lerp(top,.54)-d*(.28+.18*sin(i)),top])

func _bamboo() -> void:
	# Use the same curved leaf charts and narrow blades as the willow.
	var tips := WholeTree.new()
	tips.willow = true
	tips.host = self
	var retained := 0
	var count := 6 if _photo or _lod != 2 else 4
	for i in count:
		var path := culm(i,_style,_photo)
		var base := path[0]
		var top := path[-1]
		var tint := Color("608150").lightened(.09*cos(i))
		var elbow := path[1]
		if _photo:
			tint = Color("56653c").lightened(.066*cos(i+_style))
			_stem(path,.059,.018,8 if _lod==0 else 3,tint,1.)
			# Raised culm nodes catch narrow highlights in side light.
			if _lod==0:
				var dir := (elbow-base).normalized()
				for k in 7:
					var centre := base+dir*((1.+k)/2.14)
					var ratio := centre.distance_to(base)/elbow.distance_to(base)
					if ratio>=1.: break
					var radius := lerpf(.059,.038,ratio)
					_stem([centre-dir*.026,centre,centre+dir*.03],radius*1.19,radius*1.06,6,tint.lightened(.07),1.)
		else:
			_stem(path,.068,.029,8 if _lod==0 else 3,tint,1.)
		var sprays := 16 if _lod==0 else (10 if _lod==1 else (6 if _photo else 3))
		for j in sprays:
			var v := _radial(i+GOLDEN*j)
			var start := base.lerp(top,1.-j*.61/sprays)
			var extent := 1.28+.35*sin(i+j)
			var reach := v*extent+Y*(.42+.34*cos(3.3*j))
			if _photo:
				var t := .98-j*.67/sprays
				start = base.lerp(elbow,t/.54) if t<.54 else elbow.lerp(top,(t-.54)/.46)
				var stalk := v*extent*.41+Y*(.26+.14*cos(i+j))
				var tip := start+stalk
				var leaves := tint.lightened(.031+.065*sin(2.*i+j))
				var phase := i*1.52+j*2.155+_style
				var side := Y.cross(v)
				var length_m := extent*(.79+.21*sin(phase))
				var end := tip+v*length_m-Y*(.19+.25*cos(j))
				if _lod==0:
					var middle := tip.lerp(end,.5)+Y*(.13+.09*sin(phase))
					_stem([start,tip,middle,end],.021,.004,4,tint,1.)
					for m in 4:
						var u := m*.245
						var joint := tip.lerp(middle,2.*u) if u<.5 else middle.lerp(end,2.*u-1.)
						var hand := 1. if m%2 else -1.
						var ray := (v+side*hand*(1.04-u*.51)).normalized()
						var twig := ray*(.44-.21*u)+Y*.16*cos(phase+m)
						_stem([joint,joint+twig],.006,.002,3,tint,1.)
						# Below a few pixels per blade the same rachis, tip and outer
						# corners are enough. Keep every branch and every leaf position.
						_lod_indices.append_array(_indices.slice(retained))
						for k in 6:
							var f := k*.19
							var a := phase+k*1.86+m*3.
							var stem := joint+twig*f
							var blade := ray.rotated(Y,(.32+.69*(1.-f))*(1. if k%2 else -1.))
							blade = (blade+Y*(.41*cos(a)-.31*f)).normalized()
							var size := .31+.083*cos(a*.66)
							var first := _v.size()
							tips._leaf(stem,blade*size,Y.cross(blade)+Y*.71*sin(a),leaves,a,.17+.36*f,true)
							_lod_indices.append_array(PackedInt32Array([first,first+2,first+3,first+2,first+5,first+3]))
						retained = _indices.size()
				else:
					var mode := 3
					var spans := 4 if _lod==1 else 2
					if _lod==1: _stem([start,tip,end],.021,.004,3,tint,1.)
					for m in spans:
						var turn := phase*.11+m*1.9
						var ray := v.rotated(Y,.78*sin(phase+m*2.38))
						var origin := tip.lerp(end,.24*m) if _lod==1 else start.lerp(tip,m*.79)
						var reach_m := extent*(.84 if _lod==1 else 1.43)
						var droop := .37*cos(j+i+m)-.16
						Boughs._spray(self,origin,(ray+Y*droop)*reach_m,leaves,turn,mode,(m+j)%4,.37,_lod==1)
				continue
			if _lod==0:
				_stem([start,start+reach*.46],.012,.007,3,tint,1.)
			var side := Y.cross(v)+Y*.37
			_card(Sprays.BAMBOO,start,reach,side*(.58 if _lod==0 else .83),tint.lightened(.11),1.21)

func _stone() -> void:
	var shade: Color = [Color("797c76"),Color("8e8a7b"),Color("695e57")][_style]
	var sides := 11 if _lod == 0 else (6 if _lod==1 else 4)
	var rings := 8 if _lod == 0 else (5 if _lod==1 else 3)
	var count := 5 if _lod == 0 else (3 if _lod==1 else 2)
	for i in count:
		var tilt := _radial(_style*3.16)
		var base := _radial(i*GOLDEN+_style)*(.0 if i==0 else 1.05)
		var width := 1.32/(1.+.57*i)
		var height := 3.6/(1.+.34*i)
		for j in rings+1:
			var t := float(j)/rings
			var center := base+Y*(t*height-.58)+tilt*(.71*t-.24*sin(t*6.))
			var span := width*(1.04-.23*t+.12*sin(17.*t+_style+i))
			if j==rings:
				span = .0
			var tone := shade.darkened(.36*(1.-t))
			for k in sides+1:
				var dir := _radial(k*TAU/sides)
				var rough := sin(dir.x*4.81+dir.z*8.3+i+_style+.26*j)
				var p := center+(dir+Y*(.13*rough-.13*dir.z))*span*(1.+.25*rough)
				var n := Y if j==rings else dir+Y*(.13+.18*sin(t*19.)+.28*t)
				if j < rings and k < sides:
					_join(_v.size(),sides+1)
				_point(p,n,tone.lightened(.065*rough),Vector2.ZERO,2.)
