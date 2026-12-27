extends RefCounted
## Fixed slots for deterministic, material-independent geometry only.
## The engine version and generator inputs key the native ArrayMesh layout.
## Never load scenes, scripts or object variants from the writable cache.
const MAX_ENTRY := 128 * 1024 * 1024
const HEADER := 64
var hits := 0
var misses := 0
var writes := 0
var _dir := ""
var _recipe := ""

func configure(directory: String, recipe: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK: return
	_dir = directory
	_recipe = recipe

static func write_file(path: String, data: PackedByteArray) -> bool:
	var temp := path + ".%d.tmp" % OS.get_process_id()
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if not f: return false
	var ok := f.store_buffer(data)
	f.flush()
	ok = ok and f.get_error() == OK and f.get_length() == data.size()
	f.close()
	if ok and DirAccess.rename_absolute(temp, path) == OK: return true
	DirAccess.remove_absolute(temp)
	return false

static func _digest(data: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish()

func _key(slot: String) -> PackedByteArray:
	return (_recipe + "/" + slot).sha256_buffer()

# Godot's packed surface data retains custom vertex channels, bounds, index
# buffers and the generated LODs. Rebind all materials in the live scene.
static func _surfaces(mesh: ArrayMesh) -> Array:
	if mesh == null: return []
	var data: Array = mesh.get("_surfaces")
	for surface in data: surface.erase("material")
	return data

static func _mesh(surfaces: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.set("_surfaces", surfaces)
	return m if m.get_surface_count() == surfaces.size() else null

func read(slot: String) -> Dictionary:
	if _dir.is_empty() or slot.is_empty(): return {}
	misses += 1
	var file := FileAccess.open(_dir.path_join(slot + ".bin"), FileAccess.READ)
	if not file: return {}
	var size := file.get_length() - HEADER
	if size <= 0 or size > MAX_ENTRY or file.get_buffer(32) != _key(slot): return {}
	var checksum := file.get_buffer(32)
	var data := file.get_buffer(size)
	if data.size() != size or _digest(data) != checksum: return {}
	var entry = bytes_to_var(data)
	if not entry is Array or entry.size() != 3: return {}
	if not entry[0] is Array or entry[0].is_empty() or not entry[1] is Array or not entry[2] is Array: return {}
	if not entry[1].is_empty() and entry[1].size() != entry[0].size(): return {}
	for finish in entry[1]:
		if not finish is String: return {}
	for surface in entry[0] + entry[2]:
		if not surface is Dictionary or not surface.has_all(["format", "primitive", "vertex_data", "vertex_count", "aabb"]):
			return {}
	var mesh := _mesh(entry[0])
	var shade := _mesh(entry[2]) if not entry[2].is_empty() else null
	if not mesh or (not entry[2].is_empty() and not shade): return {}
	misses -= 1
	hits += 1
	return {"mesh": mesh, "finishes": entry[1], "shade": shade}

func save(slot: String, mesh: ArrayMesh, finishes := [], shade: ArrayMesh = null) -> void:
	if _dir.is_empty() or slot.is_empty() or not mesh or not mesh.get_surface_count(): return
	var data := var_to_bytes([_surfaces(mesh), finishes, _surfaces(shade)])
	if data.size() > MAX_ENTRY: return
	var buffer := _key(slot)
	buffer.append_array(_digest(data))
	buffer.append_array(data)
	if write_file(_dir.path_join(slot + ".bin"), buffer): writes += 1
