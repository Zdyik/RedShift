extends RefCounted
## Railway sign shop. Text has a physical return to the backing plate and a
## separate finish on the face. Repeated platforms share the same mould.
const Batch = preload("batch.gd")
const ROMAN = preload("res://assets/fonts/world/MarcellusSC.ttf")
const TITLE = preload("res://assets/fonts/world/Rye.ttf")
const BOOK = preload("res://assets/fonts/world/FellSC.ttf")
const ITALIC = preload("res://assets/fonts/world/DMSerifDisplay-Italic.ttf")
# Special Elite's distressed 2 has overlapping contours. Keep it on
# shaped atlas text. The condensed print fits the existing price,
# time and baggage tag fields without stretching the digits.
const TYPEWRITER = preload("res://assets/fonts/world/SpecialElite.ttf")
const STAMP = preload("res://assets/fonts/barlowc_600.woff2")
const OLD_GOLD := Color("e0b274")
const IVORY := Color("f6e4bb")

# One foundry per concession, including the small counter plate inside.
static func concession(title: String) -> Font:
	match title:
		"TEA   ROOM": return ITALIC
		"NEWS   AGENT": return BOOK
		"ROYAL   MAIL": return TITLE
		_: return ROMAN

static func mould(caption: String, face: Font, raised: bool) -> TextMesh:
	var type := TextMesh.new()
	type.font = face
	type.text = caption
	type.font_size = 52
	type.curve_step = 1.05 if face==ITALIC else (1.36 if raised else 1.85)
	type.depth = .028 if raised else 0.
	return type

# Roll the front arris of the casting. Cap and return vertices are split
# by TextMesh for the hard normal, so match coincident points before
# cutting the face back. The new strip follows the inside of counters too.
static func rolled(text: TextMesh) -> Array:
	var a := text.get_mesh_arrays()
	if text.depth<=0. or a[Mesh.ARRAY_INDEX]==null: return a
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var triangles: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bounds := text.get_aabb()
	var top := bounds.end.z
	var lip := bounds.size.z*.15
	var cut := bounds.size.y*.0038
	var outward := {}
	var rim := {}
	for i in points.size():
		if absf(normals[i].z)>.05: continue
		var p := points[i]
		var key := Vector2(p.x,p.y)
		outward[key]=outward.get(key,Vector3.ZERO)+normals[i]
		# Copy each side vertex only once. The side triangles have the
		# correct winding even on the inner surface of an O or an R.
		rim[i]=points.size()
		points.append(Vector3(p.x,p.y,top if p.z>top-lip else top-lip))
		normals.append((normals[i]+Vector3.BACK*(cut/lip)).normalized())
		if p.z>top-lip: points[i].z=top-lip
	if rim.is_empty(): return a
	for i in points.size():
		var p := points[i]
		if p.z<top-lip*.5: continue
		var direction: Vector3 = outward.get(Vector2(p.x,p.y),Vector3.ZERO)
		points[i] -= direction.normalized()*cut
	for i in range(0,triangles.size(),3):
		var u := triangles[i]
		var v := triangles[i+1]
		var w := triangles[i+2]
		if rim.has(u) and rim.has(v) and rim.has(w):
			triangles.append(rim[u])
			triangles.append(rim[v])
			triangles.append(rim[w])
	# The ironwork finish is projected in casting space, including the lip.
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX]=points
	result[Mesh.ARRAY_NORMAL]=normals
	result[Mesh.ARRAY_INDEX]=triangles
	return result

# 'surface' is the finished face of the board, before letters are attached.
static func cast(b: Batch, surface: Vector3, rot: Basis, caption: String, face: Font,
		span: float, high: float, thick: float, colour := IVORY) -> void:
	var key := "mould_%s" % hash([caption,face.resource_path])
	if not b.palette.meshes.has(key):
		var cast_run := ArrayMesh.new()
		cast_run.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rolled(mould(caption,face,true)))
		b.palette.meshes[key] = cast_run
	var mesh: Mesh = b.palette.meshes[key]
	var bounds := mesh.get_aabb()
	var scale := minf(span/maxf(.001,bounds.size.x),high/maxf(.001,bounds.size.y))
	var size := Vector3(scale,scale,1.04*thick/maxf(.001,bounds.size.z))
	var seat := surface+rot.z*(thick*.48)-rot*(bounds.get_center()*size)
	b.part(key,seat,size,colour,"raised_type",rot)

# Pinstripe and turned corner rivets. Both sit directly in the board, below
# the face of the letters. All pieces batch with existing hardware.
static func border(b: Batch, p: Vector3, rot: Basis, span: float, high: float) -> void:
	var unit := high*.014
	var ink := Color("ab834c")
	for side: float in [-1.,1.]:
		var row := p+rot.y*side*high*.394
		b.part("box",row,Vector3(span-high*.42,unit,unit*.72),ink,"brass",rot)
		var edge := p+rot.x*side*(span*.5-high*.12)
		b.part("box",edge,Vector3(unit,high*.57,unit*.72),ink,"brass",rot)
		for end: float in [-1.,1.]:
			var centre := edge+rot.y*end*high*.336
			b.part("stud",centre,Vector3(4.2,4.2,2.75)*unit,OLD_GOLD,"brass",rot)
			b.part("box",centre+rot.z*unit*1.31,Vector3(3.,.58,.22)*unit,
				Color("483827"),"iron",rot*Basis(Vector3.BACK,.31*end+.7*side))
			b.beam(centre-rot.x*side*unit*1.82,row+rot.x*side*(span*.5-high*.21),unit,unit*.64,ink,"brass")

# Retrofitted gas rail on the larger plain boards. The feed runs across
# the head of the plate. At one end a union and stopcock clamp the line
# over the original stripe. The lamp and its beam are one assembly.
static func gas_rail(b: Batch, p: Vector3, rot: Basis, span: float, high: float, feed: float) -> void:
	var iron := Color("302e2c")
	var copper := Color("975936")
	var x := rot.x
	var y := rot.y
	var z := rot.z
	var head := p+y*(high*.46)
	var elbow := head+x*feed*(span*.5-.089)+z*.064
	var stem := head-x*feed*(span*.116)+z*.064
	b.rod(elbow,stem,.018,copper,"brass")
	b.rod(elbow,elbow-y*high*.348,.018,copper,"brass")
	b.rod(elbow-y*high*.348,elbow-y*high*.348-z*.071,.024,iron,"iron")
	for end: Vector3 in [elbow,stem]:
		b.part("stud",end,Vector3.ONE*.057,copper,"brass",rot)
		b.part("formed",end-z*.054,Vector3(.151,.074,.032),iron,"iron",rot)
		b.rod(end-z*.039,end-z*.012,.024,OLD_GOLD,"brass")
		for dx: float in [-.053,.053]:
			b.part("stud",end-z*.032+x*dx,Vector3.ONE*.023,OLD_GOLD,"brass",rot)
	var cock := elbow-y*high*.213
	b.rod(cock-y*.039,cock+y*.031,.036,OLD_GOLD,"brass")
	b.rod(cock,cock+z*.058,.012,copper,"brass")
	b.rod(cock+z*.058-x*.047,cock+z*.058+x*.047,.009,iron,"iron")
	# S-bend out over the face. Even on the narrowest board the burner
	# clears the flange and throws light across the raised type.
	var burner := stem+z*.508-y*.064
	b.rod(stem,stem+z*.416,.021,iron,"iron")
	b.rod(stem+z*.416,burner,.022,iron,"iron")
	b.rod(stem+z*.168,stem+z*.215,.032,OLD_GOLD,"brass")
	b.part("lamp_hood",burner,Vector3(.303,.132,.303),iron,"iron",rot)
	b.part("turned",burner-y*.062,Vector3(.312,.019,.312),copper,"brass",rot)
	b.part("sphere",burner-y*.082,Vector3(.162,.101,.162),Color("ffc27d"),"glow",rot)
	b.task(burner-y*.133-z*.059,p+x*.054*feed-y*.05,Color("ffc07a"),.92,2.31,
		70.,.079,Color("7d4e31"),1.43,z)
