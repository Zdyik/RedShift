extends Resource
## Static, indirect light only. One entry per rest vertex, shared by all
## instances. Reject old data if a branch or the index topology changes.
@export var probes: PackedVector3Array
@export var index_count: int
@export var illumination: PackedByteArray

static func sample_tree(points:PackedVector3Array) -> PackedVector3Array:
	var samples:=PackedVector3Array()
	for i in 61:
		samples.append(points[(i*(points.size()-1))/60])
	return samples

func matches(points:PackedVector3Array,indices:int) -> bool:
	if indices!=index_count or illumination.size()!=points.size()*4:return false
	var now:=sample_tree(points)
	if probes.size()!=now.size():return false
	for i in probes.size():
		if now[i].distance_squared_to(probes[i])>.000001:return false
	return true

static func attach(data:Array,key:String) -> bool:
	var path:="res://worlds/brumere/nature/skylight/"+key+".res"
	if not ResourceLoader.exists(path):return false
	var baked=load(path)
	if not baked or not baked.matches(data[Mesh.ARRAY_VERTEX],data[Mesh.ARRAY_INDEX].size()):
		push_warning("Regenerate crown light for "+key)
		return false
	data[Mesh.ARRAY_CUSTOM0]=baked.illumination # RGBA8_UNORM, default CUSTOM0 format
	return true
