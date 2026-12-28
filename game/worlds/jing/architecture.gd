extends RefCounted
## Jing's timber buildings. A single indexed surface per prototype lets a whole
## street share one draw call. Coordinates are metres, doors face local +Z.

const Finish = preload("res://worlds/jing/architecture.gdshader")
enum { TILE, RIDGE, TIMBER, POST, PLASTER, GILT, STONE, COPING, PAPER, DOOR, SILK, PAINT, SOFFIT, FASCIA, SEAL,
	EAVES, IRON, RUBBLE, ASHLAR, CARVED, REED, KNOCKER, BAIL }
const TRIM := ["454542","3c3934","75756d","969387","8a5b39","947249","aa884f","957045"]
const Detail = preload("architecture_detail.gd")
const PALETTES := [
	["264449","486760","542a1f","922d1e","d9b98e","d9a650","666764","958f81","eebf81","71241b","f12d11","1b514d","442623","62372f","192e35"],
	["343d45","49555e","3c3029","57372e","e3dccd","b79151","606465","989e92","e7c79a","4e3023","f04d19","354753","493626","49372d","263341"],
	["3d3333","966737","49231e","722417","af673c","e2a741","716052","b09877","ffc272","651c19","ef350a","334243","4a271c","703322","321c1a"],
]
const AGED := [
	["343939","494841","4d3628","763e32","aa9c84","a78652","686864","827f73","9c8d76","67372d","9d3925","364742","48372d","574037","263432"],
	["383a3a","474845","443831","523f33","bab6a9","95764b","606363","83827b","ac9b86","533c31","ad482a","3e4645","514238","524034","2c3334"],
	["413d39","605749","47372e","6b382c","a58a67","a67d48","746e63","9b8d75","a78f79","663c32","9c3f2c","384440","4c3b31","5c493b","372b22"]
]
const ROT := [Basis.IDENTITY, Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),
	Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD), Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)]

var _cache := {}
var _arches := {}
var _material := ShaderMaterial.new()
var _pos := PackedVector3Array()
var _normal := PackedVector3Array()
var _color := PackedColorArray()
var _uv := PackedVector2Array()
var _beds := PackedVector2Array()
var _index := PackedInt32Array()
var _palette := PackedColorArray()
var _rot := Basis.IDENTITY
var _offset := Vector3.ZERO
var _lod := 0
var _style := 0
var _kind := ""
var _photo := false
var _form := 0

func _init() -> void:
	_material.shader = Finish
	_material.set_shader_parameter("weathering",preload("res://assets/surfaces/concrete_diff_1k.jpg"))

# Select the look before the first prototype is built. Each prototype still
# gets a single material and one draw per MultiMesh.
func set_photo(enable: bool) -> void:
	if _photo == enable: return
	_photo = enable
	_cache.clear()
	_material.set_shader_parameter("photo",enable)
	if not enable: return
	_material.set_shader_parameter("timber",preload("res://worlds/jing/materials/weathered_planks_diff_2k.jpg"))
	_material.set_shader_parameter("timber_n",preload("res://worlds/jing/materials/weathered_planks_nor_gl_2k.jpg"))
	_material.set_shader_parameter("timber_r",preload("res://worlds/jing/materials/weathered_planks_rough_2k.jpg"))
	_material.set_shader_parameter("hardwood",preload("res://assets/surfaces/wood_table_worn_diff_1k.jpg"))
	_material.set_shader_parameter("dressed",preload("materials/mossy_rock_diff_1k.jpg"))
	_material.set_shader_parameter("dressed_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	_material.set_shader_parameter("plaster",preload("res://assets/surfaces/white_plaster_02_diff_1k.jpg"))
	_material.set_shader_parameter("plaster_n",preload("res://assets/surfaces/white_plaster_02_nor_gl_1k.jpg"))
	_material.set_shader_parameter("plaster_r",preload("res://assets/surfaces/white_plaster_02_rough_1k.jpg"))
	_material.set_shader_parameter("stone",preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
	_material.set_shader_parameter("stone_n",preload("res://assets/surfaces/sandstone_blocks_05_nor_gl_1k.jpg"))
	_material.set_shader_parameter("stone_r",preload("res://assets/surfaces/sandstone_blocks_05_rough_1k.jpg"))
	_material.set_shader_parameter("rubble",preload("res://worlds/jing/materials/scans/stone_wall_diff_1k.jpg"))
	_material.set_shader_parameter("rubble_n",preload("res://worlds/jing/materials/scans/stone_wall_nor_gl_1k.jpg"))
	_material.set_shader_parameter("rubble_arm",preload("res://worlds/jing/materials/scans/stone_wall_arm_1k.jpg"))
	_material.set_shader_parameter("art_paper",preload("materials/artisan/paper.png"))
	_material.set_shader_parameter("art_lamps",preload("materials/artisan/lamps.png"))
	_material.set_shader_parameter("art_panels",preload("materials/artisan/panels.png"))
	_material.set_shader_parameter("art_beams",preload("materials/artisan/beams.png"))
	preload("workshop.gd").bind(_material,true)
	preload("workshop.gd").bind_prints(_material,["cut_sheet"])
	preload("wear.gd").bind(_material)

func set_period(index: int) -> void:
	_material.set_shader_parameter("lamplight",[.0,.73,1.,.18][index])

# The shared wall boxes leave the middle ten metres open up to the lintel.
# Close only the curved corners of this opening, preserving the ground path.
func fit_gate(body: StaticBody3D,t: Transform3D,style: int) -> void:
	if not _photo: return
	var square := style==2
	if not _arches.has(square):
		var faces := PackedVector3Array()
		var count := 3 if square else 19
		var corners := [Vector3(-5.,4.04,0),Vector3(-3.05,5.969,0),
			Vector3(3.05,5.969,0),Vector3(5.,4.04,0)]
		for i in count:
			if square and i == 1: continue
			var a: Vector3 = corners[i] if square else Detail._arc(float(i)/count,false)
			var b: Vector3 = corners[i+1] if square else Detail._arc(float(i+1)/count,false)
			for s: float in [-1.,1.]:
				var front := Vector3.BACK*s*(5.53 if square else 5.29)
				var back := Vector3.BACK*s*5.13 if square else Vector3.ZERO
				var h := Vector3(a.x,6.,front.z)
				var j := Vector3(b.x,6.,front.z)
				var p := a+front
				var q := b+front
				faces.append_array(PackedVector3Array([a+back,b+back,q,a+back,q,p,p,q,j,p,j,h]))
				if square:
					faces.append_array(PackedVector3Array([a+back,j-front+back,b+back,a+back,h-front+back,j-front+back]))
		var ceiling := ConcavePolygonShape3D.new()
		ceiling.backface_collision = true
		ceiling.set_faces(faces)
		_arches[square] = ceiling
	var cs := CollisionShape3D.new()
	cs.shape = _arches[square]
	cs.transform = t
	body.add_child(cs)
	if not square:
		# The two opened door leaves lie against the inside of the passage.
		for s: float in [-1.,1.]:
			var leaf := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(.204,3.49,4.78)
			leaf.shape = box
			leaf.transform = t.translated_local(Vector3(4.898*s,1.76,1.438))
			body.add_child(leaf)

func mesh(kind: String, style: int, lod: int) -> Mesh:
	var key := "%s:%d:%d" % [kind,style,lod]
	if _cache.has(key):
		return _cache[key]
	_lod = clampi(lod,0,2)
	_kind = kind
	_style = posmod(style,PALETTES.size())
	_palette.clear()
	var residential := kind in ["house","shop"]
	_form = floori(style/3.0) if residential and _photo else 0
	for hex in (AGED[_style] if _photo else PALETTES[_style]):
		var paint := Color(hex)
		var finish := _palette.size()
		if _form and finish in [POST,DOOR,PAINT,FASCIA]:
			paint = paint.lerp(Color("483931") if _form==1 else Color("694930"),.71)
		# The upper bit enables kiln-to-kiln variation only on domestic roofs.
		var domestic := 128 if residential and finish in [TILE,RIDGE] else 0
		paint.a = float(finish + 32*_lod + domestic)/255.0
		_palette.push_back(paint)
	if _photo:
		for hex in TRIM:
			var paint := Color(hex)
			paint.a = float(_palette.size()+32*_lod)/255.
			_palette.push_back(paint)
	_rot = Basis.IDENTITY
	match kind:
		"house": _house(false)
		"shop": _house(true)
		"hall": _hall()
		"pavilion": _pavilion()
		"pagoda": _pagoda()
		"wall": _wall()
		"tower": _tower(false)
		"gate": _tower(true)
		"arch": _arch()
		_:
			push_error("Unknown Jing building: " + kind)
			return null
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _pos
	data[Mesh.ARRAY_NORMAL] = _normal
	data[Mesh.ARRAY_COLOR] = _color
	data[Mesh.ARRAY_TEX_UV] = _uv
	if not _beds.is_empty():
		for i in range(_beds.size(),_pos.size()): _beds.append(Vector2.ZERO)
		data[Mesh.ARRAY_TEX_UV2] = _beds
	data[Mesh.ARRAY_INDEX] = _index
	var flags := 0
	if _photo and _lod==0:
		data[Mesh.ARRAY_CUSTOM0] = preload("wear.gd").cuts(_pos,_normal,_color)
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},flags)
	result.surface_set_material(0,_material)
	result.resource_name = key
	_cache[key] = result
	_pos.clear()
	_normal.clear()
	_color.clear()
	_uv.clear()
	_beds.clear()
	_index.clear()
	return result

# Face points run anticlockwise viewed from outside. Hip faces at the ridge
# have a collapsed top edge and share this path with ordinary quads.
func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,mat: int) -> void:
	var n := _rot * (c-a).cross(d-b).normalized()
	var offset := _pos.size()
	_pos.push_back(_rot*a+_offset)
	_pos.push_back(_rot*b+_offset)
	_pos.push_back(_rot*c+_offset)
	_pos.push_back(_rot*d+_offset)
	for k in 4:
		_normal.push_back(n)
		_color.push_back(_palette[mat])
	if mat == TILE or mat == SOFFIT:
		_uv.push_back(Vector2(a.x,a.z))
		_uv.push_back(Vector2(b.x,b.z))
		_uv.push_back(Vector2(c.x,c.z))
		_uv.push_back(Vector2(d.x,d.z))
	else:
		var half := Vector2(a.distance_to(b),a.distance_to(d))*0.5
		if mat == SEAL:
			half = Vector2(2.14,0.775)
		_uv.push_back(-half)
		_uv.push_back(Vector2(half.x,-half.y))
		_uv.push_back(half)
		_uv.push_back(Vector2(-half.x,half.y))
	if a != b:
		_index.push_back(offset)
		_index.push_back(offset+2)
		_index.push_back(offset+1)
	if c != d:
		_index.push_back(offset)
		_index.push_back(offset+3)
		_index.push_back(offset+2)

func _panel(mat: int,x: float,y: float,z: float,w: float,h: float) -> void:
	var p := Vector3(x-w*0.5,y-h*0.5,z)
	var right := Vector3(w,0,0)
	var up := Vector3(0,h,0)
	_quad(p,p+right,p+right+up,p+up,mat)

func _box(mat: int,x: float,y: float,z: float,w: float,h: float,d: float,caps := true) -> void:
	var p := Vector3(x-w*0.5,y-h*0.5,z+d*0.5)
	var r := Vector3(w,0,0)
	var u := Vector3(0,h,0)
	var f := Vector3(0,0,-d)
	_quad(p,p+r,p+r+u,p+u,mat)
	_quad(p+r,p+r+f,p+r+u+f,p+r+u,mat)
	_quad(p+r+f,p+f,p+f+u,p+r+u+f,mat)
	_quad(p+f,p,p+u,p+u+f,mat)
	if caps:
		_quad(p+u,p+r+u,p+r+u+f,p+u+f,mat)
		_quad(p+f,p+f+r,p+r,p,mat)

# Open-ended segments, joined at wooden collars or adjacent rings.
func _ring(mat: int,base: Vector3,h: float,r0: float,r1: float,sides := 8) -> void:
	var a := Vector3.BACK
	var step := Basis(Vector3.UP,TAU/sides)
	var top := base + Vector3.UP*h
	for j in sides:
		var b := step*a
		_quad(base+r0*a,base+r0*b,top+r1*b,top+r1*a,mat)
		if _photo and mat in [POST,SILK] and sides>=6:
			var slope := Vector3.UP*(r0-r1)
			var n0 := _rot*(a*h+slope).normalized()
			var n1 := _rot*(b*h+slope).normalized()
			_normal[-4] = n0
			_normal[-3] = n1
			_normal[-2] = n1
			_normal[-1] = n0
		a = b

func _rib(mat: int,a: Vector3,b: Vector3,width: float,height: float,exposed := false) -> void:
	var side := Vector3.UP.cross(b-a).normalized()*width*0.5
	var up := Vector3.UP*height
	_quad(a-side,b-side,b-side+up,a-side+up,mat)
	_quad(b+side,a+side,a+side+up,b+side+up,mat)
	_quad(a-side+up,b-side+up,b+side+up,a+side+up,mat)
	if exposed:
		_quad(a+side,b+side,b-side,a-side,mat)
		_quad(b-side,b+side,b+side+up,b-side+up,mat)

# t runs out from ridge to drip edge, u runs across the slope. All four
# charts have identical heights at their shared hip even on a very wide roof.
func _slope(eave: float,rise: float,lift: float,span: float,ridge: float,inset: float,run: float,t: float,u: float) -> Vector3:
	var sag := (1.0-t)*(1.0-0.76*t)
	return Vector3(lerpf(ridge,span,t)*u,eave+rise*sag+lift*t*t*u*u*u*u,inset+run*t)

# Visible tile ends follow the exact drip edge rather than an analytical curve.
# Their lateral spacing must match the cover tiles in the roof shader.
func _drip(a: Vector3,b: Vector3,close: bool) -> void:
	for i in range(ceili(a.x*4.7),ceili(b.x*4.7)):
		var t := (i/4.7-a.x)/(b.x-a.x)
		var p := a.lerp(b,t)
		if close:
			# Last cover tile projects beyond the pan. Normals follow a cylinder
			# across the half-round ceramic crown, not the flat underlying roof.
			var seed := p.z*16.41+i*5.176+_style*2.41+p.y*8.66
			var roll := Basis(Vector3.BACK,.084*sin(seed*3.05))
			var slip := sin(seed*.437)*.019+cos(seed*3.44)*.007
			var ctr := p+Vector3(.005*cos(seed),-.025+.006*sin(seed*2.19),.105+slip)
			var back := Vector3(p.x-ctr.x,.053,-.41-slip)
			var r := .069+.003*cos(seed*.73)
			# Use the same rim points for the stamped face, long cover and
			# short return. The clay can lose a chip without opening a gap.
			var sides := 16 if p.y<8.1 else 12
			var half := sides>>1
			var ring := PackedVector3Array()
			var stamp := PackedVector2Array()
			var chip := .21 if sin(seed*4.18)>.986 else 0.
			for j in sides:
				var rim_angle := TAU*j/sides
				var cut := chip if j==sides-2 else 0.
				var q := Vector2(cos(rim_angle),sin(rim_angle))*(1.+.026*sin(3.*rim_angle+seed)-cut)
				stamp.append(q)
				ring.append(ctr+roll*Vector3(q.x,q.y,0)*r)
			var heel := Vector3(0,.012,-.139-slip)
			for j in sides:
				var k := (j+1)%sides
				var d0 := back if j<=half else heel
				var d1 := back if k<=half else heel
				_quad(ring[k],ring[j],ring[j]+d0,ring[k]+d1,RIDGE)
				var n0 := _rot*(ring[j]-ctr).normalized()
				var n1 := _rot*(ring[k]-ctr).normalized()
				_normal[-4] = n1
				_normal[-3] = n0
				_normal[-2] = n0
				_normal[-1] = n1
			# Parallel strips across the face avoid a fan of thin triangles.
			# One mould per run of tiles. Encode it before instancing so
			# every strip, including the chipped edge, uses the same stamp.
			var mould := Vector2(4.*posmod(floori((i+3.)/7.)+_style,3),0.)
			for j in range(half):
				var lo := (j+half+(half>>1))%sides
				var hi := (lo+1)%sides
				var left := posmod(half-lo,sides)
				var top := posmod(half-hi,sides)
				_quad(ring[left],ring[lo],ring[hi],ring[top],EAVES)
				_uv[-4] = stamp[left]+mould
				_uv[-3] = stamp[lo]+mould
				_uv[-2] = stamp[hi]+mould
				_uv[-1] = stamp[top]+mould
			continue
		var lip := p + Vector3(0,-.064,.052)
		var low := Vector3(.073,0,0)
		var high := Vector3(.085,0,0)
		var edge := p + Vector3(0,.018,-.016)
		_quad(lip-low,lip+low,edge+high,edge-high,RIDGE)

func _roof(eave: float,w: float,d: float,rise: float,lift: float,grand := false,gable := false) -> void:
	if _style == 1:
		lift *= 0.79
	elif _style == 2:
		lift *= 1.2
		rise *= 1.12
	if _photo: lift *= .75 if grand else .54
	var old := _rot
	var ridge := w*0.5 if gable else maxf(0.0,(w-d)*0.5)
	var nx := [8,4,2][_lod] as int
	var ny := [5,2,1][_lod] as int
	var thick := clampf(d*0.032,0.16,0.38)
	var drop := Vector3.DOWN*thick
	var lip := drop*0.25
	for side in 4:
		_rot = old*ROT[side]
		var front := (side % 2 == 0)
		if gable and not front:
			continue
		var half := (w if front else d)*0.5
		var top := ridge if front else 0.0
		var inset := 0.0 if front else ridge
		var reach := d*0.5
		for j in ny:
			var t := float(j)/ny
			var t1 := float(j+1)/ny
			var a := _slope(eave,rise,lift,half,top,inset,reach,t,-1.0)
			var b := _slope(eave,rise,lift,half,top,inset,reach,t1,-1.0)
			if _lod == 0:
				_rib(RIDGE,a+lip,b+lip,thick*1.1,thick)
			for k in nx:
				var u := 2.0*(k+1)/nx-1.0
				var c := _slope(eave,rise,lift,half,top,inset,reach,t1,u)
				var f := _slope(eave,rise,lift,half,top,inset,reach,t,u)
				_quad(b,c,f,a,TILE)
				if j == ny-1:
					if _lod == 0:
						if _photo: _drip(b,c,side==0 and (eave<8.1 or _kind in ["gate","arch"]))
						_quad(b+lip,c+lip,c,b,RIDGE)
						_quad(b+drop,c+drop,c+lip,b+lip,FASCIA)
					elif _lod == 1:
						_quad(b+drop,c+drop,c,b,TIMBER)
					# Timber soffits taper toward the central ceiling.
					var depth := minf(reach*0.92,3.22)
					var inner := Vector3(top*u,eave-thick-0.1,inset)
					var last := Vector3(top*(2.0*k/nx-1.0),inner.y,inset)
					var rim := drop if _lod < 2 else Vector3.ZERO
					var end := inner.lerp(c+rim,1.0-depth/reach)
					var start := last.lerp(b+rim,1.0-depth/reach)
					end.y = inner.y
					start.y = inner.y
					_quad(c+rim,b+rim,start,end,SOFFIT)
				a = f
				b = c
		if _lod == 0 and not gable:
			var tip := Vector3(-half,eave+lift,inset+reach)
			var hook := Vector3(-0.36,0.44,0.36) * (1.5 if grand else 1.0)
			_rib(RIDGE,tip+lip,tip+hook,thick*1.04,thick*0.75,true)
			_rib(GILT,tip+hook*0.82,tip+hook*1.17+Vector3.UP*0.1,thick*0.6,thick*0.55,true)
			if grand:
				# A line of ceramic ornaments runs up each corner ridge.
				for i in 3:
					var crest := _slope(eave,rise,lift,half,top,inset,reach,0.94-0.085*i,-1.0)
					_ring(GILT,crest+Vector3.UP*(thick*0.52),0.36-i*0.036,0.14,0.026,5)
				_ring(GILT,tip+Vector3.DOWN*(thick+0.42),0.26,0.14,0.06)
				_ring(TIMBER,tip+Vector3.DOWN*(thick+0.16),0.21,0.032,0.032,4)
				_ring(POST,tip+Vector3.DOWN*(thick+0.78),0.38,0.036,0.02,4)
		if _photo and _lod == 0 and side == 0 and (eave<9. or _kind=="gate"):
			Detail.rafters(self,half,eave-thick,lift,inset+reach)
	_rot = old
	if _lod == 2:
		return
	if gable:
		_box(RIDGE,0,eave+rise+0.02,0,w,0.26,0.31)
	elif ridge > 0.0:
		_box(RIDGE,0,eave+rise+0.08,0,2*ridge+0.25,thick*1.7,thick*1.35)
		if _lod == 0:
			_box(GILT,0,eave+rise+thick,0,2*ridge+0.07,0.068,thick*1.5)
			for sign_x in [-1.0,1.0]:
				var toe := Vector3(sign_x*(ridge-0.43),eave+rise,0)
				var fin := toe + Vector3(sign_x*0.63,thick*1.5,0)
				_rib(RIDGE,toe,fin,thick*1.6,thick*1.3)
				_rib(GILT,fin,fin+Vector3(sign_x*0.17,thick*1.9,0),thick,thick,true)
		if _photo and grand and ridge > 2.:
			Detail.ridge_terminals(self,ridge,eave+rise,thick)
	else:
		_ring(GILT,Vector3(0,eave+rise-0.25,0),0.68,0.33,0.06,8 if _lod == 0 else 4)

func _lantern(x: float,y: float,z: float,s: float) -> void:
	var top := Vector3(x,y,z)
	var drop := Vector3.DOWN*s
	if _lod == 1:
		if _photo:
			_ring(SILK,top+drop*.82,s*.44,s*.29,s*.285,6)
			_ring(TIMBER,top+drop*.39,s*.39,s*.041,s*.022,4)
		else: _box(SILK,x,y-0.55*s,z,0.54*s,0.62*s,0.54*s,false)
		return
	if _photo:
		var phase := x*6.71+y*2.19+z*3.7+_form
		# The upper gate gallery carries two long rows. Keep the curved
		# profile there but group the much smaller threads into thicker tufts.
		var high := y>7.
		var rim := 10 if high else 16
		var shade := 15 if high else 20
		var knot := 6 if high else 9
		_ring(TIMBER,top+drop*.268,s*.418,s*.017,s*.012,6)
		_lamp_turn(top,s,GILT,rim,phase,[
			Vector2(-.318,.18),Vector2(-.299,.181),Vector2(-.274,.161),Vector2(-.253,.027),Vector2(-.23,.015)])
		_lamp_turn(top,s,SILK,shade,phase,[
			Vector2(-.9,.154),Vector2(-.851,.232),Vector2(-.785,.289),Vector2(-.702,.326),
			Vector2(-.605,.339),Vector2(-.51,.327),Vector2(-.43,.292),Vector2(-.36,.232),Vector2(-.31,.154)])
		_lamp_turn(top,s,GILT,rim,phase,[
			Vector2(-.986,.016),Vector2(-.963,.077),Vector2(-.947,.157),Vector2(-.913,.176),Vector2(-.891,.178)])
		_lamp_turn(top,s,POST,knot,phase,[
			Vector2(-1.085,0),Vector2(-1.082,.031),Vector2(-1.056,.023),Vector2(-1.032,.047),
			Vector2(-1.005,.04),Vector2(-.991,.016),Vector2(-.972,.016)])
		_lamp_turn(top,s,GILT,knot,phase,[Vector2(-1.079,.034),Vector2(-1.056,.031)])
		_fringe(top,s,phase,9 if high else 18)
		return
	_ring(TIMBER,top+drop*0.31,s*0.46,s*0.021,s*0.021,4)
	_ring(GILT,top+drop*0.32,s*0.11,s*0.17,s*0.14)
	_ring(SILK,top+drop*0.45,s*0.14,s*0.34,s*0.16,10)
	_ring(SILK,top+drop*0.76,s*0.31,s*0.34,s*0.34,10)
	_ring(SILK,top+drop*0.90,s*0.14,s*0.16,s*0.34,10)
	_ring(GILT,top+drop*0.99,s*0.10,s*0.14,s*0.17)
	_ring(POST,top+drop*1.29,s*0.31,s*0.082,s*0.021,7)
	_ring(GILT,top+drop*1.07,s*0.11,s*0.046,s*0.14)

# Profile samples are (height from hanger, radius). Share the slope on
# both sides of a hoop so the canvas reads as a continuous stretched skin.
func _lamp_turn(top: Vector3,s: float,mat: int,n: int,phase: float,profile: Array[Vector2]) -> void:
	var last := PackedVector3Array()
	var normals := PackedVector3Array()
	var bottom := 0.
	# An offset outside [0,1] identifies the entire shade, including its
	# hidden seam. Pairs alternate and the gate galleries cycle all 3 prints.
	var motif := floori(top.x/3.14) if top.y>7. else (1 if top.x>0. else 0)
	var strip := 2.*posmod(motif+floori(top.z)+_form,3)
	for j in profile.size():
		var point := profile[j]
		var tangent := profile[mini(profile.size()-1,j+1)]-profile[maxi(0,j-1)]
		var v := clampf((point.x+.9)/.59,0.,1.)
		var centre := top+Vector3(.009*sin(phase)*sin(PI*v),point.x,.006*cos(phase)*sin(PI*v))*s
		var row := PackedVector3Array()
		var shading := PackedVector3Array()
		for i in n+1:
			var a := ((i%n)/float(n)-.5)*TAU
			var d := Vector3(sin(a),0.,cos(a))
			var bend := 1.+.012*cos(2.*a+phase)+.006*sin(3.*a+phase+v)
			row.append(centre+d*(point.y*bend*s))
			shading.append(_rot*(d*tangent.x-Vector3.UP*tangent.y).normalized())
			if j==0 or i==0: continue
			_quad(last[i-1],last[i],row[i],row[i-1],mat)
			_normal[-4] = normals[i-1]
			_normal[-3] = normals[i]
			_normal[-2] = shading[i]
			_normal[-1] = shading[i-1]
			if mat==SILK:
				# Centre front is U=.5. The seam is behind the shade.
				_uv[-4] = Vector2(strip+(i-1.)/n,bottom)
				_uv[-3] = Vector2(strip+float(i)/n,bottom)
				_uv[-2] = Vector2(strip+float(i)/n,v)
				_uv[-1] = Vector2(strip+(i-1.)/n,v)
		last = row
		normals = shading
		bottom = v

# Small clumps of dyed threads separate below the brass binding. Each
# strip has a return face, visible through the gaps when seen from below.
func _fringe(top: Vector3,s: float,phase: float,count: int) -> void:
	var tie := top-Vector3.UP*(1.063*s)
	var drift := Vector3(.031*sin(phase),0.,.016*cos(phase))*s
	for i in count:
		var a := TAU*i/count
		var seed := phase+i*11.78
		var radial := Vector3(sin(a),0.,cos(a))
		var side := Vector3(cos(a),0.,-sin(a))*(s*18./count)
		var tint := .87+.13*cos(seed*3.27)
		var silk := Color(.65*tint,.157*tint,.081*tint,_palette[POST].a)
		var start := tie+radial*(.021*s)
		var mid := tie+(radial*(.039+.006*cos(seed))+Vector3.DOWN*.086)*s+drift*.26
		var end := tie+drift+(radial*(.052+.024*sin(seed*2.21))+Vector3.DOWN*(.246+.031*sin(seed)))*s
		var width := .006+.0032*sin(seed*2.9)
		for j in 2:
			var a0 := start if j==0 else mid
			var a1 := mid if j==0 else end
			var b0 := side*(.006 if j==0 else .008)
			var b1 := side*(.008 if j==0 else width)
			_quad(a1-b1,a1+b1,a0+b0,a0-b0,POST)
			_quad(a1+b1,a1-b1,a0-b0,a0+b0,POST)
			for idx in range(-8,0): _color[idx] = silk

func _seal(y: float,z: float,s: float) -> void:
	_box(GILT,0,y,z,4.46*s,1.73*s,0.26)
	_box(TIMBER,0,y,z+0.04,4.36*s,1.63*s,0.24)
	_panel(TIMBER if _kind=="shop" else SEAL,0,y,z+0.17,4.28*s,1.55*s)
	if _photo and _lod==0 and _kind=="shop":
		for sign_x: float in [-1.,1.]:
			Detail.rail(self,TIMBER,Vector3(0,y+sign_x*.723*s,z+.17),Vector3(4.28*s,.053,.042),.008)
			Detail.rail(self,TIMBER,Vector3(sign_x*2.088*s,y,z+.17),Vector3(.057,1.532*s,.046),.007,true)
			for sign_y: float in [-1.,1.]:
				Detail.stud(self,Vector3(sign_x*2.088*s,y+sign_y*.609*s,z+.192),.013,GILT)
				# Bent brass corner keys stay clear of the calligraphy. Nail
				# bosses and a stepped return pick up the light of the lamp.
				var corner := Vector3(sign_x*1.97*s,y+sign_y*.626*s,z+.178)
				Detail.rail(self,GILT,corner-Vector3.RIGHT*sign_x*.067,Vector3(.18,.029,.015),.005)
				Detail.rail(self,GILT,corner-Vector3.UP*sign_y*.052,Vector3(.033,.129,.015),.005,true)
				Detail.stud(self,corner+Vector3.BACK*.008,.022,GILT)
				Detail.stud(self,corner+Vector3(-sign_x*.135,0,.008),.009,IRON)
			Detail.rail(self,IRON,Vector3(sign_x*.701,y+.424,z+.083),Vector3(.053,.169,.051),.006,true)

func _bracket(x: float,y: float,z: float,s: float) -> void:
	if _photo and _lod == 0 and (_kind != "pagoda" or y<7.):
		Detail.bracket(self,Vector3(x,y,z),s)
		return
	# The crossed arms widen in steps as they carry the flying eave.
	_box(PAINT,x,y-0.53*s,z,0.52*s,0.23*s,0.50*s)
	_box(POST,x,y-0.35*s,z+0.17*s,0.25*s,0.2*s,0.92*s)
	_box(PAINT,x,y-0.19*s,z+0.48*s,1.08*s,0.18*s,0.26*s)
	for dx in [-0.38,0.38]:
		_box(GILT,x+dx*s,y-0.055*s,z+0.48*s,0.20*s,0.16*s,0.34*s)

func _column(x: float,z: float,y: float,h: float,r: float) -> void:
	if _lod != 0:
		_box(POST,x,y+h*0.5,z,r*2,h,r*2,false)
		return
	_ring(POST,Vector3(x,y,z),h,r,r*0.88,16 if _photo else 12)
	if _photo:
		_ring(ASHLAR,Vector3(x,y+.28,z),.13,r*1.51,r*1.28,12)
		_ring(ASHLAR,Vector3(x,y+.41,z),.11,r*1.28,r*.99,12)
		_ring(CARVED,Vector3(x,y+.52,z),.054,r*1.07,r*1.01,12)
	if _photo:
		Detail.rail(self,COPING,Vector3(x,y+.15,z),Vector3(2.9*r,.32,2.9*r),r*.22,true)
		Detail.rail(self,ASHLAR,Vector3(x,y+.265,z),Vector3(3.05*r,.083,3.05*r),.018)
	else:
		_box(COPING,x,y+0.15,z,2.9*r,0.32,2.9*r)
	_ring(GILT,Vector3(x,y+0.31,z),0.15,r*1.3,r)
	_ring(GILT,Vector3(x,y+h-0.76,z),0.11,r,r)

func _floor(y: float,w: float,d: float,h: float,bays: int,entry: bool,grand := false) -> void:
	_box(PLASTER,0,y+h*0.5,0,w,h,d,false)
	if _lod == 2:
		return
	# The heads of the 290 mm posts used to share the beam's outer plane
	# on every elevation. Let the tie beam project 9 mm past the tenons.
	_box(TIMBER,0,y+h-0.34,0,w+.308,.53,d+.308)
	if _lod == 0:
		_box(TIMBER,0,y+0.2,0,w+0.19,0.4,d+0.19)
		_box(PAINT,0,y+h-0.23,0,w+0.42,0.24,d+0.42)
		_box(GILT,0,y+h-0.53,0,w+0.32,0.05,d+0.32)
	for side in 4:
		_rot = ROT[side]
		var count := bays if side % 2 == 0 else maxi(2,roundi(d/3.1))
		var span := w if side % 2 == 0 else d
		var z := (d if side % 2 == 0 else w)*0.5
		var bay := span/count
		for i in count:
			var x := (i+0.5)*bay-0.5*span
			var post_x := x-bay*0.5
			var door := entry and side == 0 and absf(x) < 0.1
			var bottom := y+(0.0 if door else h*0.31)
			var height := y+0.78*h-bottom
			var width := minf(bay*0.71,3.5)
			var center := bottom+height*0.5
			if not (_photo and door and _lod==0):
				_panel(DOOR if door else PAPER,x,center,z+(.012 if _photo else .054),width,height)
			if _photo and side == 0:
				if _lod == 0 and door:
					Detail.threshold(self,x,bottom,z,width,height)
				elif _lod == 0 and entry and _kind in ["house","shop"]:
					Detail.shutters(self,x,bottom,z,width,height)
				if _lod==0 and not door and _form>0 and (not entry or x<0.):
					Detail.blind(self,x,bottom,z,width,height)
				if _lod == 0 and not door:
					# Deep window reveals, a rain ledge and a separate transom.
					if entry or _kind=="gate":
						Detail.rail(self,TIMBER,Vector3(x,bottom-.052,z+.136),Vector3(width+.38,.088,.34),.012,false,.009)
					else:
						_box(TIMBER,x,bottom-.052,z+.136,width+.38,.088,.34)
					_box(TIMBER,x,bottom+height*.78,z+.085,width,.074,.155,false)
					for dx in [-.265,.265]:
						_box(TIMBER,x+dx*width,center,z+.077,.063,height,.086,false)
				elif _lod == 1:
					_panel(TIMBER,x,bottom,z+.045,width+.28,.15)
					_panel(TIMBER,x,center,z+.055,.112,height)
			if _lod == 0:
				if _photo and side==0 and (entry or _kind=="gate"):
					Detail.rail(self,POST,Vector3(post_x,y+h*.5,z),Vector3(.29,h,.29),.02,true,.005*sin(post_x))
				else:
					_box(POST,post_x,y+0.5*h,z,0.29,h,0.29,false)
				for dx in [-1.0,1.0]:
					_box(TIMBER,x+dx*width*0.5,center,z+0.07,0.11,height+0.12,0.13,false)
				for py in [bottom,bottom+height]:
					_box(TIMBER,x,py,z+0.09,width+0.3,0.12,0.2)
				if door:
					_box(TIMBER,x,center,z+0.066,0.04,height,0.048,false)
					if not _photo:
						for dx in [-0.15,0.15]:
							_box(GILT,x+dx,bottom+1.22,z+0.1,0.15,0.24,0.055)
				else:
					_box(TIMBER,x,center,z+0.09,0.074,height,0.092,false)
				if grand or side == 0:
					_bracket(post_x,y+h,z,1.0 if grand else 0.76)
			elif i == 0 or side == 0:
				_panel(POST,post_x,y+h*0.5,z+0.043,0.26,h)
		if side == 0 or (grand and side == 2):
			if _lod == 0:
				_bracket(span*0.5,y+h,z,1.0 if grand else 0.76)
			if entry:
				var spacing := bay*0.5 if bays <= 3 else bay
				for dx in [-spacing,spacing]:
					_lantern(dx,y+h-0.22,z+0.82,1.25 if grand else 0.9)
	_rot = Basis.IDENTITY

func _plinth(w: float,d: float,h: float) -> void:
	_box(RUBBLE if _photo else STONE,0,(h-0.32)*0.5,0,w+0.32,h+0.32,d+0.32)
	if _lod == 0:
		_box(COPING,0,h-0.07,0,w+0.56,0.16,d+0.56)
		var steps := maxi(2,ceili(h/0.2))
		for i in range(1,steps):
			if _photo:
				Detail.tread(self,minf(w*.46,6.8),h*(steps-i)/steps,d*.5+.12+i*.35)
			else:
				_box(COPING,0,h*(steps-i)*0.5/steps,d*0.5+0.12+i*0.35,minf(w*0.46,6.8),h*(steps-i)/steps,0.36)

func _house(shop: bool) -> void:
	var w := 11.0 if shop else 9.0
	var d := 8.0 if shop else 7.0
	_plinth(w,d,0.4)
	_floor(0.4,w,d,3.72,3,true)
	var eave := 4.12
	if shop:
		if _form!=1:
			_roof(eave,w+2.72,d+2.72,1.08,0.52)
		else:
			_box(TIMBER,0,eave,0,w+.24,.38,d+.26)
			_box(TIMBER,0,eave+.082,4.68,w,.25,1.1)
		_floor(eave,w-(2.6 if _form==2 else .4),d-.4,3.68,5 if _form==1 else 3,false)
		eave += 3.68
		if _lod == 0:
			# Projecting gallery on the shop front.
			_box(TIMBER,0,4.4,d*0.5+0.44,w,0.22,1.44)
			_box(POST,0,5.25,d*0.5+1.09,w,0.095,0.12)
			for i in 19:
				_box(TIMBER,-w*0.5+0.14+i*(w-0.28)/18,4.88,d*0.5+1.09,0.09,0.78,0.09,false)
			for dx in [-1.0,1.0]:
				_column((w*0.5-0.14)*dx,d*0.5+1.09,0.0,7.84,0.13)
				_box(TIMBER,(w*0.5-0.14)*dx,7.72,d*0.5+1.09,0.41,0.29,0.48)
	if _form == 1:
		# A straight ridge with enclosed gables, rising above the hipped roofs.
		_roof(eave,w+.96,d+3.16,3.04,.18,false,true)
		Detail.gable_ends(self,w,d,eave)
	elif _form == 2:
		# Narrow upper storey and pitched hip over a much broader lower skirt.
		_roof(eave,w+(.74 if shop else 2.55),d+2.91,1.97,.42)
	elif _style == 1:
		_roof(eave,w+0.16,d+3.2,2.72,0.43,false,true)
	else:
		_roof(eave,w+3.2,d+3.2,2.38,0.78)
	if _style == 1 and _form == 0 and _lod < 2:
		# Stepped fire gables give the waterside wards a white and slate outline.
		for dx in [-1.0,1.0]:
			var x: float = dx*(w*0.5+0.13)
			_box(PLASTER,x,eave*0.5+0.58,0,0.32,eave+0.9,d+0.55)
			_box(RIDGE,x,eave+1.09,0,0.56,0.2,d+0.96)
			for i in 2:
				var depth := d*(0.77-0.39*i)
				# End each plaster course inside the slate cap above it.
				_box(PLASTER,x,eave+1.53+i*.98,0,.35,.98,depth)
				_box(RIDGE,x,eave+2.05+i*0.98,0,0.64,0.18,depth+0.47)
			if _lod == 0:
				_box(STONE,x,0.45,0,0.44,0.92,d+0.61)
	elif _style == 1 and _form == 0:
		for dx in [-1.0,1.0]:
			_box(PLASTER,w*0.5*dx,eave+0.85,0,0.28,1.7,d,false)
	if shop and _lod == 0:
		_seal(3.39,d*0.5+0.3,0.49)

func _hall() -> void:
	_plinth(22,14,1.2)
	_floor(1.2,22,14,5.6,7,true,true)
	_roof(6.8,27.4,19.4,2.6,1.23,true)
	_floor(6.8,18,10,3.4,5,false)
	_roof(10.2,24,16,4.7,1.48,true)
	if _lod < 2:
		for side in [0,2]:
			_rot = ROT[side]
			_box(PAINT,0,6.16,8.66,22.72,0.35,0.38)
			for i in 8:
				var x := (i-3.5)*22.0/7.0
				_column(x,8.66,0,6.12,0.26)
				if _lod == 0:
					_bracket(x,6.54,8.66,1.16)
					if i == 0 or i == 7:
						_box(TIMBER,x,6.59,8.37,0.4,0.57,1.63)
			_seal(5.64,8.95,0.88)
		_rot = Basis.IDENTITY

func _pavilion() -> void:
	_box(COPING,0,-0.12,0,6.12,0.4,6.12)
	for sx in [-2.75,2.75]:
		for sz in [-2.75,2.75]:
			_column(sx,sz,0.08,4.3,0.21)
	_box(TIMBER,0,4.13,0,6.4,0.48,6.4)
	if _lod == 0:
		for side in 4:
			_rot = ROT[side]
			_bracket(-2.75,4.16,2.75,1.2)
			_bracket(2.75,4.16,2.75,1.2)
			_box(PAINT,0,3.95,3.21,5.84,0.32,0.15)
			_lantern(2.05,3.86,3.25,0.86)
		_rot = Basis.IDENTITY
	_roof(4.42,9.6,9.6,3.55,1.18,true)

func _pagoda() -> void:
	_plinth(10,10,1.0)
	for i in 7:
		var w := 10.0-0.76*i
		var base := 1.0+i*4.48
		if _lod == 0 or i == 0:
			_floor(base,w,w,4.48,3,i == 0,true)
		else:
			_box(PLASTER,0,base+2.24,0,w,4.48,w,false)
			if _lod == 1:
				_box(PAPER,0,base+2.58,0,w+0.08,1.25,w+0.08,false)
		_roof(base+4.48,w+4.72,w+4.72,3.1 if i == 6 else 2.3,1.12,true)
	_ring(GILT,Vector3(0,35.6,0),4.4,0.32,0.01,8)
	if _lod < 2:
		for i in 6:
			_ring(GILT,Vector3(0,35.9+0.48*i,0),0.35,0.85-0.09*i,0.20)

func _wall() -> void:
	# The parapet coping occupies the top 450 mm of the stone core.
	var top := 7.8 if _lod==2 else 7.35
	_box(STONE,0,(top-.88)*.5,0,12,top+.88,5)
	if _photo and _lod<2:
		# Return both courses into the end piers, leaving only the solid
		# core at the 12 m module seam and at exposed wall ends.
		_box(RUBBLE,0,.75,0,11.52,1.85,5.26)
		_box(ASHLAR,0,1.68,0,11.64,.19,5.37)
		for x in [-5.35,5.35]:
			_box(STONE,x,3.85,0,1.05,7.75,5.48)
			_box(ASHLAR,x,7.62,0,1.21,.52,5.78)
	if _lod == 2:
		_box(COPING,0,8.13,0,12,0.66,5.3,false)
		return
	_box(COPING,0,7.58,0,12,0.46,5.5)
	for z in [-2.25,2.25]:
		_box(STONE,0,8.11,z,12,.60,.56)
		for i in 6:
			var x := i*2.0-5.0
			_box(STONE,x,8.76,z,1.14,0.7,0.54)
			if _lod == 0:
				_box(COPING,x,9.14,z,1.24,0.13,0.61)
		if _lod == 0:
			# Stop the kick course in the pier instead of skinning the
			# stone uprights with a second face at z = +/-2.74.
			if _photo:
				_box(COPING,0,.36,z,9.65,.78,.98)
			else:
				_box(COPING,0,.36,signf(z)*2.62,12,.78,.24)

func _tower(gate: bool) -> void:
	var w := 24.0 if gate else 10.0
	if gate:
		for x in [-8.5,8.5]:
			_box(STONE,x,3.46,0,7,8.68,10)
			if _photo and _lod < 2: _box(RUBBLE,x,.77,0,6.95,1.92,10.12)
			if _lod == 0:
				_box(COPING,x,0.38,0,7.25,0.78,10.46)
		_box(STONE,0,6.9,0,10,1.8,10)
		for side in [0,2]:
			_rot = ROT[side]
			if _photo: Detail.portal(self,side==0)
			if _lod < 2:
				_box(TIMBER,0,6.17,5.18,12,0.45,0.45)
				_box(PAINT,0,6.53,5.19,12.4,0.28,0.48)
				_seal(6.88,5.56,0.88)
				for x in [-5.45,5.45]:
					_column(x,5.14,0.0,6.17,0.34)
					_lantern(x,5.95,5.84,1.6)
		_rot = Basis.IDENTITY
	else:
		_box(STONE,0,3.46,0,10,8.68,10)
	_box(COPING,0,7.58,0,w+0.52,0.46,10.52)
	var upper := w-2.0
	_floor(7.8,upper,8,4.46,7 if gate else 3,false,true)
	if gate:
		if _photo: Detail.gatehouse(self)
		_roof(12.26,26.5,12.5,2.0,1.12,true)
		_floor(12.26,18,6,3.88,5,false)
		if _photo and _style == 1:
			_roof(16.14,19.,11.5,3.52,.66,true,true)
			Detail.fire_gable(self)
		elif _photo and _style == 2:
			_roof(16.14,22.8,10.7,2.9,.7,true)
			Detail.signal_turret(self)
		else:
			_roof(16.14,23.5,11.5,3.62,1.2,true)
	else:
		_roof(12.26,12.84,12.84,4.2,1.22,true)

func _arch() -> void:
	for dx in [-1.0,1.0]:
		_column(6.35*dx,0,0,8.72,0.35)
		_column(10.45*dx,0,0,5.9,0.275)
		_box(PAINT,8.4*dx,5.36,0,4.62,0.96,0.72)
		_box(TIMBER,8.4*dx,4.68,0,4.64,0.26,0.64)
		if _lod == 0:
			for x in [6.35,10.45]:
				_box(STONE,x*dx,0.47,0,1.1,0.94,1.4)
				_box(COPING,x*dx,0.98,0,1.15,0.18,1.46)
			_box(GILT,8.4*dx,5.04,0,4.68,0.08,0.78)
		_offset.x = 8.4*dx
		_roof(5.98,6.44,3.48,1.34,0.62)
		_offset.x = 0
	_box(POST,0,7.1,0,14.3,0.48,0.75)
	_box(PAINT,0,8.11,0,14.8,1.18,0.85)
	if _lod < 2:
		_box(GILT,0,7.54,0,15,0.11,0.94)
		_box(GILT,0,8.63,0,15,0.11,0.94)
		_box(TIMBER,0,8.77,0,14.84,0.26,1.08)
		_lantern(-4.26,6.97,0,1.43)
		_lantern(4.26,6.97,0,1.43)
		for side in [0,2]:
			_rot = ROT[side]
			_seal(7.94,0.55,1.0)
			for dx in [-1.0,1.0]:
				if _lod == 0:
					_bracket(dx*6.35,8.72,0.31,1.5)
					_bracket(dx*3.91,8.72,0.31,1.34)
					_bracket(dx*10.45,5.96,0.3,0.94)
		_rot = Basis.IDENTITY
	_roof(8.88,16.6,4.96,2.05,1.06,true)
