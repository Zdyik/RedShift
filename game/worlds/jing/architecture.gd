extends RefCounted
## Jing's timber buildings. A single indexed surface per prototype lets a whole
## street share one draw call. Coordinates are metres, doors face local +Z.

const Finish = preload("res://worlds/jing/architecture.gdshader")
enum { TILE, RIDGE, TIMBER, POST, PLASTER, GILT, STONE, COPING, PAPER, DOOR, SILK, PAINT, SOFFIT, FASCIA, SEAL,
	EAVES, IRON, RUBBLE, ASHLAR, CARVED, REED, KNOCKER, BAIL }
const TRIM := ["454542","3c3934","75756d","969387","8a5b39","947249","aa884f","957045"]
const Detail = preload("architecture_detail.gd")
const Galleries = preload("high_galleries.gd")
const Profiles = preload("timber_profiles.gd")
const Roof = preload("roof_tiles.gd")
const Casements = preload("casements.gd")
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
var _screen: Dictionary[String, WeakRef] = {}
var _arches := {}
var _material := ShaderMaterial.new()
var _pos := PackedVector3Array()
var _normal := PackedVector3Array()
var _color := PackedColorArray()
var _uv := PackedVector2Array()
var _beds := PackedVector2Array()
var _windows := []
var _lamp_seats := PackedVector4Array()
var _index := PackedInt32Array()
# Index ranges in the near and intermediate streams, both local to the
# current prototype. No geometry duplication when just one trade changes.
var _covers: Array[Vector2i] = []
var _roofs: Array[Vector2i] = []
var _trim: Array[Vector2i] = []
var _street := false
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
	_material.set_shader_parameter("town_fronts",preload("res://assets/town_facades/jing_fronts.png"))
	_material.set_shader_parameter("town_relief",preload("res://assets/town_facades/jing_relief.png"))
	_material.set_shader_parameter("town_masonry",preload("res://assets/town_facades/jing_masonry.png"))
	_material.set_shader_parameter("town_rooms",preload("res://assets/town_facades/jing_rooms.png"))
	_material.set_shader_parameter("weathering",preload("res://assets/surfaces/concrete_diff_1k.jpg"))

# Select the look before the first prototype is built. Each prototype still
# gets a single material and one draw per MultiMesh.
func set_photo(enable: bool) -> void:
	if _photo == enable: return
	_photo = enable
	_cache.clear()
	_screen.clear()
	_material.set_shader_parameter("photo",enable)
	if not enable: return
	preload("res://scripts/finish_detail.gd").bind(_material)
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
	var power:float=[.0,.73,1.,.18][index]
	_material.set_shader_parameter("lamplight",power)
	Casements.set_light(power)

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
	var data := _emit(kind,style,lod)
	return _finish(key,data,{})

# Projected edge lengths in metres. The renderer evaluates them against
# the main camera projection, viewport pixel budget and the actual batch
# bounds, including on zooms that don't cross a terrain streaming cell.
# Joinery, curved hips, pan tiles and projecting trim retire separately.
# In particular a distant shop no longer keeps its close-up door knockers,
# nail heads and carved kneebraces just to preserve the shape of the roof.
func projected(kind: String, style: int, district_lod := 0) -> Mesh:
	if not _photo: return mesh(kind,style,district_lod)
	var key := "%s:%d:screen" % [kind,style]
	if _screen.has(key):
		var resident: Mesh = _screen[key].get_ref()
		if resident: return resident
	var data := _emit(kind,style,0)
	var detail := {}
	var span := 1.
	match kind:
		"pagoda": span = 1.23
		"gate", "hall", "arch", "tower": span = 1.16
		"house", "shop": span = .83
	var full_roofs := _select(data[Mesh.ARRAY_INDEX],_roofs,true)
	var covers := _select(data[Mesh.ARRAY_INDEX],_covers,true)
	var frame := PackedInt32Array()
	_roofs.clear()
	for level in [1,2]:
		_street = level==1 and not full_roofs.is_empty()
		var next := _emit(kind,style,level)
		var offset: int = data[Mesh.ARRAY_VERTEX].size()
		var vertices: int = next[Mesh.ARRAY_VERTEX].size()
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
			data[channel].append_array(next[channel])
		if data[Mesh.ARRAY_TEX_UV2] != null:
			if next[Mesh.ARRAY_TEX_UV2] == null:
				data[Mesh.ARRAY_TEX_UV2].resize(offset + vertices)
			else:
				data[Mesh.ARRAY_TEX_UV2].append_array(next[Mesh.ARRAY_TEX_UV2])
		# Inactive wear channels are neutral on the two simplified sets.
		var cuts := PackedFloat32Array()
		cuts.resize(4*vertices)
		cuts.fill(1.)
		data[Mesh.ARRAY_CUSTOM0].append_array(cuts)
		var indices: PackedInt32Array = next[Mesh.ARRAY_INDEX]
		for j in indices.size(): indices[j] += offset
		if _street:
			# Match the original bed exactly while the separate cover
			# courses still project. No second copy of the rafters, roof
			# slabs or pan geometry can be drawn at any intermediate level.
			var shell := _select(indices,_roofs,false)
			detail[.028*span] = shell + full_roofs
			detail[.045*span] = indices + covers
			detail[.074*span] = indices
			detail[.136*span] = _select(indices,_trim,false)
			# Keep projecting balconies, lanterns and window posts for
			# longer than the tessellation of the curved roof above them.
			var retire := _roofs + _trim
			retire.sort_custom(func(a:Vector2i,b:Vector2i): return a.x < b.x)
			frame = _select(indices,retire,false)
			_roofs.clear()
		else:
			if not frame.is_empty():
				var skyline := frame + _select(indices,_roofs,true)
				if skyline.size()<detail[.136*span].size() and skyline.size()>indices.size():
					detail[.23*span] = skyline
			detail[(.116 if level==1 else .381)*span] = indices
	return _finish(key,data,detail)

static func _select(indices: PackedInt32Array, spans: Array[Vector2i], keep: bool) -> PackedInt32Array:
	var output := PackedInt32Array()
	var start := 0
	for run in spans:
		if keep: output.append_array(indices.slice(run.x,run.y))
		elif start<run.x: output.append_array(indices.slice(start,run.x))
		# An eave moulding can be wholly inside a roof span.
		start = maxi(start,run.y)
	if not keep: output.append_array(indices.slice(start))
	return output

func _emit(kind: String, style: int, lod: int) -> Array:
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
			return []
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
	if _photo and _lod==0:
		data[Mesh.ARRAY_CUSTOM0] = preload("wear.gd").cuts(_pos,_normal,_color)
	_pos = PackedVector3Array()
	_normal = PackedVector3Array()
	_color = PackedColorArray()
	_uv = PackedVector2Array()
	_beds = PackedVector2Array()
	_index = PackedInt32Array()
	return data

func _finish(key: String, data: Array, lods: Dictionary) -> Mesh:
	if data.is_empty(): return null
	var flags := 0
	if data[Mesh.ARRAY_CUSTOM0] != null:
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods,flags)
	result.surface_set_material(0,_material)
	if not _lamp_seats.is_empty():
		result.set_meta(&"jing_shades",_lamp_seats)
		_lamp_seats = PackedVector4Array()
	if not _windows.is_empty():
		result.set_meta(&"jing_windows",_windows)
		_windows = []
	result.resource_name = key
	# Visible MultiMeshes own the residency of their shared profiles. A
	# visit to one architectural style mustn't pin it on later continents.
	if lods.is_empty(): _cache[key] = result
	else: _screen[key] = weakref(result)
	_covers.clear()
	_roofs.clear()
	_trim.clear()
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

func _roof(eave: float,w: float,d: float,rise: float,lift: float,grand := false,gable := false) -> void:
	var start_roof := _index.size()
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
	if _photo and (_lod==0 or _street):
		nx=16 if grand else 12
		ny=8 if grand else 6
	elif _photo and _lod==1:
		nx=10 if grand else 6
		ny=5 if grand else 3
	# These roofs span several storeys on screen, even outside the last
	# shadow cascade. Keep the curved profile and the dark fascia, while
	# still dropping ornaments, individual tiles and interior brackets.
	var skyline := _lod==2 and (_photo or grand)
	if skyline and grand:
		nx=6
		ny=3
	elif skyline:
		nx=4
		ny=2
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
		var close := _photo and _lod==0 and side==0 and (eave<8.1 or _kind in ["gate","arch"])
		if _photo and _lod==0:
			# A pagoda's next storey hides the centre of each lower roof.
			var hidden := maxf(.0,1.-2.79/reach) if _kind=="pagoda" and eave<31. else .0
			if _kind=="shop" and eave<5.:
				hidden = 1.-(2.73 if _form==2 else 1.64)/reach
			elif _kind=="hall" and eave<8.:
				hidden = 1.-4.76/reach
			var start_cover := _index.size()
			Roof.covers(self,eave,rise,lift,half,top,inset,reach,nx,ny,close,hidden)
			_covers.append(Vector2i(start_cover,_index.size()))
		for j in ny:
			var t := float(j)/ny
			var t1 := float(j+1)/ny
			var a := _slope(eave,rise,lift,half,top,inset,reach,t,-1.0)
			var b := _slope(eave,rise,lift,half,top,inset,reach,t1,-1.0)
			if _photo and _lod==0:
				Roof.ridge(self,a+lip,b+lip,thick*1.1,thick)
				if gable:
					var mirror := Vector3(-1.,1.,1.)
					Roof.ridge(self,a*mirror+lip,b*mirror+lip,thick*1.1,thick)
			elif _street and gable:
				_rib(RIDGE,a+lip,b+lip,thick*1.1,thick)
				var mirror := Vector3(-1.,1.,1.)
				_rib(RIDGE,a*mirror+lip,b*mirror+lip,thick*1.1,thick)
			elif _lod == 0 or (_photo and not gable and (_lod==1 or grand)):
				_rib(RIDGE,a+lip,b+lip,thick*1.1,thick)
			for k in nx:
				var u := 2.0*(k+1)/nx-1.0
				var c := _slope(eave,rise,lift,half,top,inset,reach,t1,u)
				var f := _slope(eave,rise,lift,half,top,inset,reach,t,u)
				_quad(b,c,f,a,TILE)
				if j == ny-1:
					if _lod == 0:
						if _photo:
							Roof.hem(self,b,c,a,f,half,close)
						_quad(b+lip,c+lip,c,b,RIDGE)
						if _photo and (close or eave<9. or grand):
							Roof.fascia(self,b,c,drop,lip)
						else:
							_quad(b+drop,c+drop,c+lip,b+lip,FASCIA)
					elif _street:
						var first := _index.size()
						Roof.hem(self,b,c,a,f,half,false)
						if first<_index.size(): _trim.append(Vector2i(first,_index.size()))
						_quad(b+lip,c+lip,c,b,RIDGE)
						_quad(b+drop,c+drop,c+lip,b+lip,FASCIA)
					elif _lod == 1 or skyline:
						_quad(b+drop,c+drop,c,b,TIMBER)
					# Timber soffits taper toward the central ceiling.
					var depth := minf(reach*0.92,3.22)
					var inner := Vector3(top*u,eave-thick-0.1,inset)
					var last := Vector3(top*(2.0*k/nx-1.0),inner.y,inset)
					var rim := drop if _lod < 2 or skyline else Vector3.ZERO
					var end := inner.lerp(c+rim,1.0-depth/reach)
					var start := last.lerp(b+rim,1.0-depth/reach)
					end.y = inner.y
					start.y = inner.y
					_quad(c+rim,b+rim,start,end,SOFFIT)
				a = f
				b = c
		if (_lod == 0 or _kind=="pagoda" or _photo) and not gable:
			var tip := Vector3(-half,eave+lift,inset+reach)
			var hook := Vector3(-0.36,0.44,0.36) * (1.5 if grand else 1.0)
			if _photo and _lod==0:
				Roof.scroll(self,tip+lip,Vector3(-1,0,1).normalized(),thick,1.42 if grand else .94,grand)
			elif _street:
				Roof.scroll(self,tip+lip,Vector3(-1,0,1).normalized(),thick,1.42 if grand else .94,grand,true)
			elif _photo:
				# Same toe and curled-up tip as the swept near scroll. A
				# simple diagonal used to shorten the ridge on side views.
				var direction := Vector3(-1.,0.,1.).normalized()
				var size := 1.42 if grand else .94
				var bend := tip+lip+size*(direction*.49+Vector3.UP*.203)
				var end := tip+lip+size*(direction*.56+Vector3.UP*.673)
				_rib(RIDGE,tip+lip,bend,thick,thick*.8,true)
				_rib(GILT,bend,end,thick*.45,thick*.26,true)
			else:
				_rib(RIDGE,tip+lip,tip+hook,thick*1.04,thick*0.75,true)
				_rib(GILT,tip+hook*0.82,tip+hook*1.17+Vector3.UP*0.1,thick*0.6,thick*0.55,true)
			if grand and _lod==0:
				# A line of ceramic ornaments runs up each corner ridge.
				for i in 3:
					var crest := _slope(eave,rise,lift,half,top,inset,reach,0.94-0.085*i,-1.0)
					if _photo:Roof.ornament(self,crest+Vector3.UP*(thick*.737),1.-.1*i)
					else:_ring(GILT,crest+Vector3.UP*(thick*0.52),0.36-i*0.036,0.14,0.026,5)
				if _photo:Roof.ornament(self,tip+Vector3.DOWN*(thick+.42),1.,true)
				else:_ring(GILT,tip+Vector3.DOWN*(thick+0.42),0.26,0.14,0.06)
				_ring(TIMBER,tip+Vector3.DOWN*(thick+0.16),0.21,0.032,0.032,4)
				_ring(POST,tip+Vector3.DOWN*(thick+0.78),0.38,0.036,0.02,4)
			elif grand and _street:
				var first := _index.size()
				for i in 3:
					var crest := _slope(eave,rise,lift,half,top,inset,reach,0.94-0.085*i,-1.0)
					Roof.ornament(self,crest+Vector3.UP*(thick*.737),1.-.1*i,false,true)
				Roof.ornament(self,tip+Vector3.DOWN*(thick+.42),1.,true,true)
				_ring(TIMBER,tip+Vector3.DOWN*(thick+.16),.21,.032,.032,4)
				_ring(POST,tip+Vector3.DOWN*(thick+.78),.38,.036,.02,4)
				_trim.append(Vector2i(first,_index.size()))
		if _photo and _lod == 0 and ((side == 0 and (eave<9. or _kind=="gate")) or (_kind in ["hall","pagoda","pavilion"] and grand)):
			Detail.rafters(self,half,eave-thick,lift,inset+reach)
	_rot = old
	if _lod == 2 and not skyline:
		return
	if gable:
		if _photo and _lod==0:
			Roof.ridge(self,Vector3(-ridge,eave+rise-.11,0),Vector3(ridge,eave+rise-.11,0),.31,.26,true)
		else:
			_box(RIDGE,0,eave+rise+0.02,0,w,0.26,0.31)
	elif ridge > 0.0:
		if _photo and _lod==0:
			var foot := Vector3(-ridge-.125,eave+rise+.08-thick*.85,0.)
			Roof.ridge(self,foot,foot+Vector3.RIGHT*(2*ridge+.25),thick*1.35,thick*1.7,true)
		else:
			_box(RIDGE,0,eave+rise+0.08,0,2*ridge+0.25,thick*1.7,thick*1.35)
		if _lod == 0 or _photo:
			if _lod==0: _box(GILT,0,eave+rise+thick,0,2*ridge+0.07,0.068,thick*1.5)
			for sign_x in [-1.0,1.0]:
				var toe := Vector3(sign_x*(ridge-0.43),eave+rise,0)
				var fin := toe + Vector3(sign_x*0.63,thick*1.5,0)
				if _photo and _lod==0:
					Roof.ridge(self,toe,fin,thick*1.6,thick*1.3,true)
				else:
					_rib(RIDGE,toe,fin,thick*1.6,thick*1.3,_photo)
				_rib(GILT,fin,fin+Vector3(sign_x*0.17,thick*1.9,0),thick,thick,true)
		if _photo and grand and ridge > 2.:
			Detail.ridge_terminals(self,ridge,eave+rise,thick)
	else:
		_ring(GILT,Vector3(0,eave+rise-0.25,0),0.68,0.33,0.06,8 if _lod == 0 else 4)
	if _photo: _roofs.append(Vector2i(start_roof,_index.size()))

func _lantern(x: float,y: float,z: float,s: float) -> void:
	var top := Vector3(x,y,z)
	var drop := Vector3.DOWN*s
	if _lod == 1:
		if _street:
			# The body, collar and knot keep the near profile's height.
			_ring(TIMBER,top+drop*.268,s*.418,s*.017,s*.012,4)
			_ring(GILT,top+drop*.318,s*.088,s*.18,s*.015,6)
			_ring(SILK,top+drop*.605,s*.295,s*.339,s*.154,8)
			_ring(SILK,top+drop*.9,s*.295,s*.154,s*.339,8)
			_ring(GILT,top+drop*.986,s*.095,s*.016,s*.178,6)
			_ring(POST,top+drop*1.311,s*.334,s*.056,s*.022,4)
		elif _photo:
			_ring(SILK,top+drop*.82,s*.44,s*.29,s*.285,6)
			_ring(TIMBER,top+drop*.39,s*.39,s*.041,s*.022,4)
		else: _box(SILK,x,y-0.55*s,z,0.54*s,0.62*s,0.54*s,false)
		return
	if _photo:
		var phase := x*6.71+y*2.19+z*3.7+_form
		var source := _rot*(top+drop*.638)+_offset
		_lamp_seats.append(Vector4(source.x,source.y,source.z,.34*s))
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
		if _photo and _lod==1:
			_ring(POST,Vector3(x,y,z),h,r,r*.88,8)
			_box(COPING,x,y+.15,z,2.9*r,.32,2.9*r)
			_box(TIMBER,x,y+h-.19,z,2.49*r,.38,2.49*r)
		else:
			_box(POST,x,y+h*0.5,z,r*2,h,r*2,false)
		return
	_ring(POST,Vector3(x,y,z),h,r,r*0.88,16 if _photo else 12)
	if _photo:
		Profiles.bearing(self,Vector3(x,y+h,z),r)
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

# Negative UV2.y identifies only the four walls of a closed floor. Preserve
# the true pitch even on the narrow upper stages of the pagoda. Positive
# UV2.y is reserved for bearing joints, and untagged plaster stays blank.
func _envelope(y: float,w: float,d: float,h: float,bays: int,entry: bool) -> void:
	var start := _pos.size()
	_box(PLASTER,0,y+h*0.5,0,w,h,d,false)
	for i in range(_beds.size(),start): _beds.append(Vector2.ZERO)
	var storey := roundi((y-1.)/4.48) if _kind=="pagoda" else roundi(y/4.)
	for side in 4:
		var count := bays if side % 2 == 0 else maxi(2,roundi(d/3.1))
		var tag := Vector2(-count if entry and side==0 else count,-1-storey)
		for i in 4: _beds.append(tag)

func _floor(y: float,w: float,d: float,h: float,bays: int,entry: bool,grand := false) -> void:
	_envelope(y,w,d,h,bays,entry)
	if _lod == 2:
		if _photo and grand:
			_box(TIMBER,0,y+h-.34,0,w+.308,.53,d+.308,false)
		return
	# The heads of the 290 mm posts used to share the beam's outer plane
	# on every elevation. Let the tie beam project 9 mm past the tenons.
	_box(TIMBER,0,y+h-0.34,0,w+.308,.53,d+.308)
	if _lod == 0:
		_box(TIMBER,0,y+0.2,0,w+0.19,0.4,d+0.19)
		_box(PAINT,0,y+h-0.23,0,w+0.42,0.24,d+0.42)
		_box(GILT,0,y+h-0.53,0,w+0.32,0.05,d+0.32)
	elif _street:
		_box(TIMBER,0,y+.2,0,w+.19,.4,d+.19,false)
		_box(PAINT,0,y+h-.23,0,w+.42,.24,d+.42,false)
	var dressed := _photo and _lod==0 and (y<8. or _kind=="gate")
	for side in 4:
		_rot = ROT[side]
		var count := bays if side % 2 == 0 else maxi(2,roundi(d/3.1))
		var span := w if side % 2 == 0 else d
		var z := (d if side % 2 == 0 else w)*0.5
		var bay := span/count
		if dressed and side==0:
			# The old corner was half a post from each adjacent face.
			# Terminate both runs on a single complete octagonal shaft.
			for j in count+1:
				var axis := -span*.5+j*bay
				Profiles.jamb(self,Vector3(axis,y,z+.024),h,entry)
				for s: float in [-1.,1.]:
					if (j==0 and s<0.) or (j==count and s>0.): continue
					Profiles.knee(self,Vector3(axis,y+h-.6,z+.061),s,minf(1.18,bay*.315))
			Detail.rail(self,TIMBER,Vector3(0.,y+h-.608,z+.155),Vector3(span+.42,.117,.188),.032,false,.012)
			Detail.rail(self,POST,Vector3(0.,y+h-.475,z+.137),Vector3(span+.55,.105,.167),.018,false,.01)
		for i in count:
			var x := (i+0.5)*bay-0.5*span
			var post_x := x-bay*0.5
			var door := entry and side == 0 and absf(x) < 0.1
			var bottom := y+(0.0 if door else h*0.31)
			var height := y+0.78*h-bottom
			var width := minf(bay*0.71,3.5)
			var center := bottom+height*0.5
			# Fire gables enclose both flanks. Never project a sill or a
			# hinged leaf through their uninterrupted coat of lime.
			var fire_wall := side%2==1 and _style==1 and _form==0 and _kind in ["house","shop"]
			if not door and not fire_wall and _lod==0:
				var storey := roundi((y-1.)/4.48) if _kind=="pagoda" else roundi(y/4.)
				var blind := _photo and side==0 and _form>0 and (not entry or x<0.)
				var at := Transform3D(_rot,_rot*Vector3(x,bottom,z)+_offset)
				_windows.append([at,Color(x,z,roundi(width*1000.)*4096+roundi(height*1000.),
						side*64+storey*8+i+(256 if blind else 0))])
			if door and not (_photo and _lod==0):
				_panel(DOOR,x,center,z+(.012 if _photo else .054),width,height)
			if _photo and side == 0:
				if _lod == 0 and door:
					Detail.threshold(self,x,bottom,z,width,height)
				elif _lod == 0 and entry and _kind in ["house","shop"]:
					Detail.shutters(self,x,bottom,z,width,height)
				if _lod==0 and not door and _form>0 and (not entry or x<0.):
					Detail.blind(self,x,bottom,z,width,height)
				if _lod == 0 and not door:
					# Keep the projecting ledge. Open shutters and lattice
					# patterns are different for each bay in the elevation.
					if entry or _kind in ["gate","pagoda"]:
						Detail.rail(self,TIMBER,Vector3(x,bottom-.052,z+.136),Vector3(width+.38,.088,.34),.012,false,.009)
					else:
						_box(TIMBER,x,bottom-.052,z+.136,width+.38,.088,.34)
				elif _lod == 1 and not door:
					_box(TIMBER,x,bottom-.052,z+.136,width+.38,.088,.34)
			if _lod == 0:
				var front_corner := side==1 and i==0
				if _photo and _kind=="pagoda" and not dressed and i==0:
					Profiles.high_post(self,Vector3(post_x,y,z),h)
					Profiles.knee(self,Vector3(post_x,y+h-.6,z+.067),1.,.86)
					Profiles.knee(self,Vector3(-post_x,y+h-.6,z+.067),-1.,.86)
				elif not dressed or (side!=0 and not front_corner):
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
				if grand or side == 0:
					_bracket(post_x,y+h,z,1.0 if grand else 0.76)
			elif _photo:
				_box(POST,post_x,y+h*.5,z,.29,h,.29,false)
				if not fire_wall:
					for dx in [-1.,1.]:
						_box(TIMBER,x+dx*width*.5,center,z+.07,.11,height+.12,.13,false)
				if _street:
					var trim := _index.size()
					if not fire_wall:
						for py in [bottom,bottom+height]:
							_box(TIMBER,x,py,z+.09,width+.3,.12,.2)
						if entry and side==0 and not door and _kind in ["house","shop"]:
							Detail.shutters(self,x,bottom,z,width,height)
					if side==0 or grand: _bearing(post_x,y+h,z,1. if grand else .76)
					if trim<_index.size(): _trim.append(Vector2i(trim,_index.size()))
			elif i == 0 or side == 0:
				_panel(POST,post_x,y+h*0.5,z+0.043,0.26,h)
		if side == 0 or (grand and side == 2):
			if _lod == 0:
				_bracket(span*0.5,y+h,z,1.0 if grand else 0.76)
			elif _street:
				var trim := _index.size()
				_bearing(span*.5,y+h,z,1. if grand else .76)
				_trim.append(Vector2i(trim,_index.size()))
			if entry:
				var spacing := bay*0.5 if bays <= 3 else bay
				for dx in [-spacing,spacing]:
					_lantern(dx,y+h-0.22,z+0.82,1.25 if grand else 0.9)
	_rot = Basis.IDENTITY

# At intermediate range the eave is still visibly supported. Both stepped
# arms keep the depth of the carved joint, without subpixel end grain.
func _bearing(x:float,y:float,z:float,s:float)->void:
	_box(POST,x,y-.52*s,z+.158*s,.52*s,.42*s,.51*s)
	_box(POST,x,y-.34*s,z+.378*s,.203*s,.203*s,1.194*s)
	_box(PAINT,x,y-.143*s,z+.565*s,1.48*s,.218*s,.32*s)

func _plinth(w: float,d: float,h: float) -> void:
	_box(RUBBLE if _photo else STONE,0,(h-0.32)*0.5,0,w+0.32,h+0.32,d+0.32)
	if h>=1.:
		Galleries.foot(self,w,d,h)
	if _lod == 0:
		if _photo:
			_box(COPING,0,h-.081,0,w+.301,.16,d+.301)
			Profiles.coping(self,w,d,h)
		else:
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
			if _photo:
				Detail.gallery(self,w,d)
			else:
				_box(POST,0,5.25,d*0.5+1.09,w,0.095,0.12)
				for i in 19:
					_box(TIMBER,-w*0.5+0.14+i*(w-0.28)/18,4.88,d*0.5+1.09,0.09,0.78,0.09,false)
			for dx in [-1.0,1.0]:
				_column((w*0.5-0.14)*dx,d*0.5+1.09,0.0,7.84,0.13)
				_box(TIMBER,(w*0.5-0.14)*dx,7.72,d*0.5+1.09,0.41,0.29,0.48)
				if _photo:
					var at := Vector3((w*.5-.14)*dx,7.59,d*.5+1.09)
					Profiles.knee(self,at,-dx,1.31)
					Profiles.knee(self,at-Vector3.UP*3.29,-dx,1.04)
			if _photo:
				Detail.rail(self,TIMBER,Vector3(0.,7.667,d*.5+1.09),Vector3(w,.181,.244),.033,false,.019)
				for j in 3:
					var pitch := (w-.36)/3.
					Profiles.apron(self,Vector3(pitch*(j-1),7.588,d*.5+1.1),pitch,.399)
		elif _photo:
			# Keep the balcony cantilever, rail and load-bearing posts in
			# front of the windows all the way out to the last profile.
			_box(TIMBER,0,4.4,d*.5+.44,w,.22,1.44)
			if _street: Detail.gallery(self,w,d)
			else: _box(POST,0,5.25,d*.5+1.09,w,.116,.136)
			for sign_x in [-1.,1.]:
				_column((w*.5-.14)*sign_x,d*.5+1.09,0.,7.84,.13)
			if _lod==1 and not _street:
				for j in 17:
					_box(TIMBER,(j-8)*(w-.28)/18.,4.88,d*.5+1.09,.09,.78,.09,false)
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
	if _style == 1 and _form == 0 and (_lod < 2 or _photo):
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
	if shop and (_lod == 0 or _street):
		_seal(3.39,d*0.5+0.3,0.49)

func _hall() -> void:
	_plinth(22,14,1.2)
	_floor(1.2,22,14,5.6,7,true,true)
	_roof(6.8,27.4,19.4,2.6,1.23,true)
	_floor(6.8,18,10,3.4,5,false)
	Galleries.gallery(self,6.8,18.,10.,false)
	Galleries.bracket_set(self,10.2,18.,10.,5,1.54)
	_roof(10.2,24,16,4.7,1.48,true)
	if _lod < 2 or _photo:
		for side in [0,2]:
			_rot = ROT[side]
			_box(PAINT,0,6.16,8.66,22.72,0.35,0.38)
			for i in 8:
				var x := (i-3.5)*22.0/7.0
				_column(x,8.66,0,6.12,0.26)
				if _street:
					_bearing(x,6.54,8.66,1.16)
				elif _lod == 0:
					_bracket(x,6.54,8.66,1.16)
					if i == 0 or i == 7:
						_box(TIMBER,x,6.59,8.37,0.4,0.57,1.63)
			if _lod < 2: _seal(5.64,8.95,0.88)
		_rot = Basis.IDENTITY

func _pavilion() -> void:
	_box(COPING,0,-0.12,0,6.12,0.4,6.12)
	for sx in [-2.75,2.75]:
		for sz in [-2.75,2.75]:
			_column(sx,sz,0.08,4.3,0.21)
	_box(TIMBER,0,4.13,0,6.4,0.48,6.4)
	if _lod == 0 or _street:
		for side in 4:
			_rot = ROT[side]
			for x:float in [-2.75,2.75]:
				if _street: _bearing(x,4.16,2.75,1.2)
				else: _bracket(x,4.16,2.75,1.2)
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
			_envelope(base,w,w,4.48,3,false)
			# A dark band under each projecting eave keeps the same depth
			# cue when the carved brackets and tile ends are no longer drawn.
			_box(TIMBER,0,base+4.14,0,w+.29,.53,w+.29,false)
			if _photo:
				for corner in 4:
					_rot = ROT[corner]
					_box(POST,-w*.5,base+2.24,w*.5,.29,4.48,.29,false)
					if _lod==1:
						for sx: float in [-1.,1.]:
							_box(POST,sx*w/6.,base+2.24,w*.5,.29,4.48,.29,false)
							_rib(PAINT,Vector3(sx*w*.5,base+3.37,w*.5),Vector3(sx*(w*.5+.67),base+4.27,w*.5+.67),.235,.26,true)
				_rot = Basis.IDENTITY
		if i>0:
			Galleries.gallery(self,base,w,w,true)
		Galleries.bracket_set(self,base+4.48,w,w,3,1.19)
		_roof(base+4.48,w+4.72,w+4.72,3.1 if i == 6 else 2.3,1.12,true)
	Galleries.finial(self)

func _wall() -> void:
	# The parapet coping occupies the top 450 mm of the stone core.
	var top := 7.8 if _lod==2 and not _photo else 7.35
	_box(STONE,0,(top-.88)*.5,0,12,top+.88,5)
	if _photo and _lod<2:
		# Return both courses into the end piers, leaving only the solid
		# core at the 12 m module seam and at exposed wall ends.
		_box(RUBBLE,0,.75,0,11.52,1.85,5.26)
		_box(ASHLAR,0,1.68,0,11.64,.19,5.37)
		for x in [-5.35,5.35]:
			_box(STONE,x,3.85,0,1.05,7.75,5.48)
			_box(ASHLAR,x,7.62,0,1.21,.52,5.78)
	if _lod == 2 and not _photo:
		_box(COPING,0,8.13,0,12,0.66,5.3,false)
		return
	_box(COPING,0,7.58,0,12,0.46,5.5)
	for z in [-2.25,2.25]:
		_box(STONE,0,8.11,z,12,.60,.56)
		for i in 6:
			var x := i*2.0-5.0
			if _photo and _lod!=0:
				_box(STONE,x,8.8075,z,1.16,.795,.56)
			else:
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

func _bastion(x: float,w: float) -> void:
	var start := _pos.size()
	_box(STONE,x,3.46,0,w,8.68,10)
	for i in range(_beds.size(),start): _beds.append(Vector2.ZERO)
	# Only the outer faces receive arrow loops. Leave the ground-level
	# gate passage and the horizontal caps in the regular stone material.
	for side in 4:
		var inside := (x<0. and side==1) or (x>0. and side==3)
		for i in 4: _beds.append(Vector2.ZERO if inside else Vector2(1.,-1.))

func _tower(gate: bool) -> void:
	var w := 24.0 if gate else 10.0
	if gate:
		for x in [-8.5,8.5]:
			_bastion(x,7.)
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
		_bastion(0.,10.)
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
