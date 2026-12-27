extends RefCounted
## Railway sign shop. Text has a physical return to the backing plate and a
## separate finish on the face. Repeated platforms share the same mould.
const Batch = preload("batch.gd")
const ROMAN = preload("res://assets/fonts/world/MarcellusSC.ttf")
const TITLE = preload("res://assets/fonts/world/Rye.ttf")
const BOOK = preload("res://assets/fonts/world/FellSC.ttf")
# Special Elite's distressed 2 has overlapping contours. Keep it on
# shaped atlas text. Use clear monospaced punches for solid mesh numerals.
const TYPEWRITER = preload("res://assets/fonts/world/SpecialElite.ttf")
const STAMP = preload("res://assets/fonts/world/ShareTechMono.ttf")
const OLD_GOLD := Color("e0b274")
const IVORY := Color("f6e4bb")

static func mould(caption: String, face: Font, raised: bool) -> TextMesh:
	var type := TextMesh.new()
	type.font = face
	type.text = caption
	type.font_size = 52
	type.curve_step = 1.36 if raised else 1.85
	type.depth = .028 if raised else 0.
	return type

# 'surface' is the finished face of the board, before letters are attached.
static func cast(b: Batch, surface: Vector3, rot: Basis, caption: String, face: Font,
		span: float, high: float, thick: float, colour := IVORY) -> void:
	var key := "mould_%s" % hash([caption,face.resource_path])
	if not b.palette.meshes.has(key):
		b.palette.meshes[key] = mould(caption,face,true)
	var mesh: TextMesh = b.palette.meshes[key]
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
