extends RefCounted
## One inset per board face. The same solid blank and shader are shared throughout
## a district. Cell coordinates are instance data, never driven by the camera.
const Paint = preload("inscription.gdshader")
const SHOP_NAMES := [
	["听松茶社","拂云斋","绣春坊","金桂酒家","翰墨居","云锦庄","杏林堂","长乐糕坊"],
	["云帆客栈","沧浪亭","澄泥窑","白鹭茶坊","青瓷行","清溪酒肆","漱玉斋","汀兰轩"],
	["松风驿","踏雪鞍坊","塞上春","雁来客栈","朔风酒肆","铸锋堂","北辰铺","松雪堂"]]
const WHARF_NAMES := ["青瓷","茶行","江鲜","玉壶","南货","白釉","盐栈","渔具"]
const LARGE_NAMES := ["绛京","澄江府","雁回关","松风茶舍","清心"]
const WHARF := 3
const LARGE := 4
const SHEETS := ["capital","river","pass","wharf","seats"]
const GRIDS := [Vector2i(2,4),Vector2i(2,4),Vector2i(2,4),Vector2i(4,2),Vector2i(1,5)]
const REBATE := .014
var _blanks := {}

# Pick the old shop name when possible. Prefer the most distant matching
# inscription in a radius of 36 m. Site-local state spans stream boundaries.
static func choose(blocks: Dictionary, position: Vector3, old_slot: int) -> int:
	var p := Vector2(position.x,position.z)
	var block := Vector2i((p/36.).floor())
	var distances := PackedFloat32Array()
	distances.resize(8)
	distances.fill(36.*36.)
	for i in range(-1,2):
		for j in range(-1,2):
			for other in blocks.get(block+Vector2i(i,j),[]):
				var slot: int = other[1]
				distances[slot] = minf(distances[slot],p.distance_squared_to(other[0]))
	var best := posmod(old_slot,8)
	for i in range(1,8):
		var slot := posmod(old_slot + i*5,8)
		if distances[slot]>distances[best]: best = slot
	if not blocks.has(block): blocks[block] = []
	blocks[block].append([p,best])
	return best

func fit(parent: Node3D,t: Transform3D,size: Vector2,sheet: int,slot: int,distance: float) -> MeshInstance3D:
	var grid: Vector2i = GRIDS[sheet]
	assert(slot >= 0 and slot < grid.x*grid.y)
	if not _blanks.has(sheet):
		var blank := BoxMesh.new()
		blank.size = Vector3(1.,1.,REBATE)
		var mat := ShaderMaterial.new()
		mat.shader = Paint
		preload("res://scripts/finish_detail.gd").bind(mat)
		mat.set_shader_parameter("sheet",load("res://worlds/jing/materials/artisan/"+SHEETS[sheet]+".png"))
		mat.set_shader_parameter("grain",preload("materials/weathered_planks_diff_2k.jpg"))
		mat.set_shader_parameter("fibre",preload("materials/weathered_planks_nor_gl_2k.jpg"))
		mat.set_shader_parameter("polish",preload("materials/weathered_planks_rough_2k.jpg"))
		blank.material = mat
		_blanks[sheet] = blank
	var face := MeshInstance3D.new()
	face.mesh = _blanks[sheet]
	# t lies on the painted face. The blank extends behind the frame.
	face.transform = t.translated_local(Vector3(0,0,-REBATE*.5)).scaled_local(Vector3(size.x,size.y,1.))
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.visibility_range_end = distance
	var names: Array = WHARF_NAMES if sheet==WHARF else (LARGE_NAMES if sheet==LARGE else SHOP_NAMES[sheet])
	face.name = names[slot]
	face.set_instance_shader_parameter("cell",Vector4(float(slot%grid.x)/grid.x,
			floorf(float(slot)/grid.x)/grid.y,1./grid.x,1./grid.y))
	parent.add_child(face)
	return face
