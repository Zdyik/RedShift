extends RefCounted
## A toroidal set of 96 m tiles in survey coordinates, independent of the
## floating origin. Only the close ring publishes a lookup. Each page
## keeps 2 m cells, a 4 m apron for cross-tile contacts and object frames.
const Shapes = preload("contact_shapes.gd")
const HORIZONS: Image = preload("nature/outcrop/horizons.res")
const SIDE := 64
const FIRST_ROW := 52
const MAX_MODELS := 150
const HEIGHT_ROW := 60
var pages := Texture2DArray.new()
var data: Image
var count := 0
var priority := PackedByteArray()
var enabled := false

func bind(mat: ShaderMaterial, detailed: bool) -> void:
	enabled = detailed
	mat.set_shader_parameter("fine_contacts",enabled)
	if not enabled: return
	var empty := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBAF)
	var blank: Array[Image] = []
	blank.resize(64)
	blank.fill(empty)
	var err := pages.create_from_images(blank)
	if err!=OK:
		enabled = false
		mat.set_shader_parameter("fine_contacts",false)
		push_error("Cannot allocate contact pages: "+error_string(err))
		return
	mat.set_shader_parameter("contact_index",pages)
	mat.set_shader_parameter("horizons",ImageTexture.create_from_image(HORIZONS))

static func slot(k: Vector3i) -> int:
	return posmod(k.x/96,8)+8*posmod(k.y/96,8)

func begin(k: Vector3i, grid: PackedVector3Array) -> void:
	count = 0
	priority.resize(MAX_MODELS+1)
	data = Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBAF)
	data.set_pixel(63,0,Color(k.x,k.y,1.,1.))
	# Exact 25 by 25 height samples for vertices of low, rigid debris.
	for i in range(0,625,4):
		data.set_pixel((i>>2)%64,HEIGHT_ROW+(i>>8),
			Color(grid[i].y,grid[mini(i+1,624)].y,grid[mini(i+2,624)].y,grid[mini(i+3,624)].y))

func insert(kind: String, style: int, pose: Transform3D, depth_m: float, tree_variant := -1) -> void:
	if count>=MAX_MODELS: return
	var basis := pose.basis
	var size := basis.x.length()
	var id := Shapes.layer(kind,style,depth_m/size)
	var info := Shapes.shape(id)
	var half_x := basis.x*info.x
	var half_z := basis.z*info.y
	var half_span := Vector2(absf(half_x.x)+absf(half_z.x),absf(half_x.z)+absf(half_z.z))
	var c := pose.origin
	var centre := Vector2(c.x,c.z)+Vector2(basis.y.x,basis.y.z)*info.z
	var lo := Vector2i(((centre-half_span)*.5).floor())+Vector2i(2,2)
	var hi := Vector2i(((centre+half_span)*.5).floor())+Vector2i(2,2)
	var tx := basis.x/(2.*info.x*size*size)
	var tz := basis.z/(2.*info.y*size*size)
	var x := (count%20)*3
	var row := FIRST_ROW+count/20
	# The two scanned root aprons and the three live root fans vary
	# independently. Preserve the integer horizon layer for all readers.
	var fan := (1+tree_variant%3)*.125 if id>=13 and id<=15 and tree_variant>=0 else 0.
	data.set_pixel(x,row,Color(c.x,c.y,c.z,id+fan))
	data.set_pixel(x+1,row,Color(tx.x,tx.y,tx.z,info.z*size))
	data.set_pixel(x+2,row,Color(tz.x,tz.y,tz.z,size))
	count += 1
	# Do not evict an entire root or boulder for a single gravel chip
	# at a crowded cell. Use stable placement order between peers.
	priority[count] = 1 if kind=="chips" else 2
	for j in range(maxi(0,lo.y),mini(52,hi.y+1)):
		for i in range(maxi(0,lo.x),mini(52,hi.x+1)):
			var list := data.get_pixel(i,j)
			var selected := -1
			for lane in 4:
				if list[lane]==0.:
					selected = lane
					break
				if priority[int(list[lane])]<priority[count]: selected = lane
			if selected>=0:
				list[selected] = count
				data.set_pixel(i,j,list)

func publish(k: Vector3i) -> void:
	pages.update_layer(data,slot(k))
	data = null
