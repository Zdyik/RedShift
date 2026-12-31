extends RefCounted
## Loose cobbles. Each one has its own point of support, length, face
## direction, thickness and mineral. No physics bodies. Only the page
## residency and per-sector draw ranges change when the camera zooms.
const CELL := 4.
const EDGE := 96.
const STRIDE := 25
var shape: SphereMesh
var material: ShaderMaterial
var footprints := Texture2DArray.new()
var _pages: Dictionary={}
var _resident: Dictionary={}
var _sectors: Dictionary={}
var _blank: Image
var _reach:=1.
const SIDE:=64
const CELLS:=48
const FIRST:=CELLS*CELLS/4
const LIMIT:=SIDE*SIDE-1

func _init() -> void:
	shape=SphereMesh.new()
	shape.radius=1.
	shape.height=2.
	shape.radial_segments=18
	shape.rings=9
	material=ShaderMaterial.new()
	material.shader=preload("shingle.gdshader")
	material.set_shader_parameter("quartz",preload("../jing/materials/forest/marble_cliff_03_diff_2k.jpg"))
	material.set_shader_parameter("mineral",preload("../jing/materials/rock_face_diff_2k.jpg"))
	material.set_shader_parameter("pits",preload("../jing/materials/rock_face_nor_gl_2k.jpg"))
	material.set_shader_parameter("river",preload("res://assets/water/bed/ganges_river_pebbles_diff_2k.jpg"))
	shape.material=material

func bind(terrain: ShaderMaterial) -> void:
	var empty:=Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBAF)
	_blank=empty
	var pages: Array[Image]=[]
	pages.resize(64)
	pages.fill(empty)
	if footprints.create_from_images(pages)==OK:
		terrain.set_shader_parameter("footprints",footprints)
		terrain.set_shader_parameter("has_shingle",true)

static func slot(key:Vector3i)->int:
	return posmod(key.x/96,8)+8*posmod(key.y/96,8)

func retire(key:Vector3i)->void:
	_sectors.erase(key)
	_pages.erase(key)
	var layer:=slot(key)
	if _resident.get(layer)==key:
		_resident.erase(layer)
		footprints.update_layer(_blank,layer)

# Keys and eye are absolute survey coordinates. A rebase alone cannot
# invalidate or migrate a page. The 8 x 8 ring and RGBAF layout are fixed.
func stream(eye:Vector3,magnification:float)->void:
	var scale:=minf(magnification,3.5)
	if not is_equal_approx(scale,_reach):
		_reach=scale
		material.set_shader_parameter("pebble_zoom",scale)
		for draws:Array in _sectors.values():
			for draw:MultiMeshInstance3D in draws:draw.visibility_range_end=24.*scale+13.
	if _pages.is_empty():return
	# Prefetch ahead of the 13 m contact band and upload no more than
	# two 64 KiB pages in one frame. Never synchronously read GPU data.
	var radius:=13.*scale+12.
	var requests:=0
	while requests<2:
		var best:=radius*radius
		var key:=Vector3i.ZERO
		for k:Vector3i in _pages:
			if _resident.get(slot(k))==k:continue
			var delta:=(eye-Vector3(k.x+48.,-1.,k.y+48.)).abs()-Vector3(48.,1.6,48.)
			var ds:=delta.max(Vector3.ZERO).length_squared()
			if ds<best:
				best=ds
				key=k
		if key.z==0:break
		var layer:=slot(key)
		footprints.update_layer(_pages[key],layer)
		_resident[layer]=key
		requests+=1

# Sparse contact lookup. One 64² page per close terrain tile. Four cell
# pointers share a texel. Each stone takes one more texel per touched cell.
# A survey key prevents a stale contact when the toroidal page is reused.
static func page(key: Vector3i,bins: Dictionary) -> Image:
	var data:=Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBAF)
	var cells:={}
	for bin: Array in bins.values():
		for stone: Array in bin:
			var pose: Transform3D=stone[0]
			var c:=Vector2(pose.origin.x,pose.origin.z)
			var axis:=Vector2(pose.basis.x.x,pose.basis.x.z)
			var r:=axis.length()
			var w: float=Vector2(pose.basis.z.x,pose.basis.z.z).length()*stone[1].r
			# Unit direction quantized to 512 steps. The fractional part
			# carries the short radius in metres at submillimetre precision.
			var code:=roundf(axis.angle()*(512./TAU))+w
			var lo:=Vector2i(((c-Vector2.ONE*.249)*.5).floor()).max(Vector2i.ZERO)
			var hi:=Vector2i(((c+Vector2.ONE*.249)*.5).floor()).min(Vector2i.ONE*(CELLS-1))
			for z in range(lo.y,hi.y+1):
				for x in range(lo.x,hi.x+1):
					var slot:=x+z*CELLS
					if not cells.has(slot): cells[slot]=[]
					cells[slot].append(Color(c.x,c.y,r,code))
	var ptr:=FIRST
	for k: int in cells:
		var x: int=(k>>2)%SIDE
		var y: int=(k>>2)/SIDE
		var header:=data.get_pixel(x,y)
		var size:=mini(mini(cells[k].size(),31),LIMIT-ptr)
		header[k%4]=ptr*32+size
		data.set_pixel(x,y,header)
		for i in size:
			data.set_pixel(ptr%SIDE,ptr/SIDE,cells[k][i])
			ptr+=1
		if ptr>=LIMIT: break
	data.set_pixel(SIDE-1,SIDE-1,Color(key.x,key.y,1.,ptr))
	return data

# Terrain diagonals run from +X to +Z. Use the same plane on either side
# as the visible terrain, including where a group straddles two triangles.
static func seat(points: PackedVector3Array, p: Vector2) -> Plane:
	var grid:=p/CELL
	var i:=int(grid.x)+STRIDE*int(grid.y)
	var f:=grid-grid.floor()
	var base:=points[i if f.x+f.y<=1. else i+STRIDE+1]
	var n:=(points[i+STRIDE]-base).cross(points[i+1]-base).normalized()
	if n.y<0.: n=-n
	return Plane(n,base)

func _place(points: PackedVector3Array, rng: RandomNumberGenerator, bins: Dictionary,
		used: Dictionary, p: Vector2, radius: float) -> void:
	if p.x<.18 or p.y<.18 or p.x>EDGE-.18 or p.y>EDGE-.18: return
	var support:=seat(points,p)
	var n:=support.normal
	if n.y<.77: return
	var h:=(support.d-n.x*p.x-n.z*p.y)/n.y
	if h>.27 or h< -2.3: return
	# Avoid stones growing out of one another. Test only neighbouring
	# buckets and retain some contact between irregular edges.
	var cell:=Vector2i((p/.32).floor())
	for z in range(cell.y-1,cell.y+2):
		for x in range(cell.x-1,cell.x+2):
			var near: Array=used.get(Vector2i(x,z),[])
			for b: Vector3 in near:
				if p.distance_squared_to(Vector2(b.x,b.y))<.86*(radius+b.z)*(radius+b.z): return
	if not used.has(cell): used[cell]=[]
	used[cell].append(Vector3(p.x,p.y,radius))
	var thickness:=rng.randf_range(.32,.66)
	var width:=rng.randf_range(maxf(.56,thickness),.93)
	var pose:=Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,rng.randf()*TAU)
	var centre:=Vector3(p.x,h,p.y)+n*(radius*thickness*rng.randf_range(-.34,.18))
	var key:=Vector2i((p/16.).floor())
	if not bins.has(key): bins[key]=[]
	bins[key].append([Transform3D(pose.scaled(Vector3.ONE*radius),centre),
		Color(width,thickness,rng.randf(),rng.randf())])

func layout(points: PackedVector3Array, batches: Dictionary) -> Dictionary:
	var bins:={}
	var used:={}
	var rng:=RandomNumberGenerator.new()
	# Replace only intertidal chip groups. Inland scree keeps the authored
	# mesh, contact atlas and original random-number sequence.
	for style: int in batches.chips.keys():
		var dry:=[]
		for t: Transform3D in batches.chips[style]:
			if t.origin.y>.19:
				dry.append(t)
				continue
			var p:=Vector2(t.origin.x,t.origin.z)
			rng.seed=hash(p)+1303*style
			var radius:=clampf(t.basis.x.length()*rng.randf_range(.042,.093),.036,.144)
			_place(points,rng,bins,used,p,radius)
			for j in 4:
				var q:=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(radius*1.32,.41)
				_place(points,rng,bins,used,q,radius*rng.randf_range(.29,.85))
		if dry.is_empty(): batches.chips.erase(style)
		else: batches.chips[style]=dry
	return bins

func scatter(root: Node3D, key: Vector3i, points: PackedVector3Array, batches: Dictionary) -> void:
	if not batches.has("chips"): return
	var bins:=layout(points,batches)
	if footprints.get_layers()>0 and not bins.is_empty():
		_pages[key]=page(key,bins)
	if bins.is_empty():return
	_sectors[key]=[]
	for sector: Vector2i in bins:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=shape
		batch.instance_count=bins[sector].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,bins[sector][i][0])
			batch.set_instance_custom_data(i,bins[sector][i][1])
		var draw:=MultiMeshInstance3D.new()
		draw.name="Shingle_%d_%d"%[sector.x,sector.y]
		draw.multimesh=batch
		# A 16 m sector can extend 11.3 m towards the camera.
		draw.visibility_range_end=24.*_reach+13.
		draw.visibility_range_end_margin=1.
		_sectors[key].append(draw)
		root.add_child(draw)
