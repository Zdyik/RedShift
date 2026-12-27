extends SceneTree
## --script res://tests/ch01_cache.gd
## Isolated fixtures, never remove or edit the player's engine caches.
const Cache = preload("res://scripts/chapter_cache.gd")
const Store = preload("res://scripts/chapter_mesh_cache.gd")
const Forge = preload("res://scripts/relay_forge.gd")
var errors := 0
var directory := "user://ch01_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]

func expect(ok: bool, message: String) -> void:
	if ok: return
	errors += 1
	push_error(message)

func _initialize() -> void:
	if DirAccess.make_dir_absolute(directory) != OK:
		quit(1)
		return
	_meshes()
	_markers()
	for path in ["part.bin", "warm_2.txt", "pipeline.cache", "shaders/version/test.test.cache",
			"shaders/version", "shaders", ""]:
		DirAccess.remove_absolute(directory.path_join(path))
	print("CACHE checks failed=", errors)
	quit(0 if errors == 0 else 1)

func _meshes() -> void:
	var store := Store.new()
	store.configure(directory, "first")
	var f := Forge.new()
	f.paint(Color.CORAL, 0.3, 0.5)
	f.ball(Vector3.ZERO, Vector3.ONE, 48, 32)
	var mesh := f.mesh()
	var shadow := ArrayMesh.new()
	shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
	var original: Array = mesh.get("_surfaces")
	expect(original.size() == 1 and original[0].has("lods"), "Expected generated LODs")
	mesh.surface_set_material(0, StandardMaterial3D.new())
	store.save("part", mesh, ["steel"], shadow)
	var restored := store.read("part")
	expect(not restored.is_empty(), "Expected a mesh cache hit")
	if restored.is_empty(): return
	expect(restored.mesh.get("_surfaces") == original, "Mesh buffers, bounds or LODs changed")
	expect(restored.shade.get("_surfaces") == shadow.get("_surfaces"), "Shadow geometry changed")
	expect(restored.finishes == ["steel"] and not restored.mesh.surface_get_material(0), "Persist only finish keys")
	store.configure(directory, "second")
	expect(store.read("part").is_empty(), "Changed generator should invalidate the mesh")
	store.save("part", mesh)
	expect(not store.read("part").is_empty(), "Failed to replace outdated entry")
	var file := FileAccess.open(directory.path_join("part.bin"), FileAccess.READ_WRITE)
	file.seek_end(-1)
	var last := file.get_8()
	file.seek_end(-1)
	file.store_8(last ^ 1)
	file.close()
	expect(store.read("part").is_empty(), "Bad checksum should invalidate the mesh")
	store.save("part", mesh)
	expect(not store.read("part").is_empty(), "Failed to repair corrupt entry")

func _markers() -> void:
	var cache := Cache.new()
	cache._dir = directory
	cache._driver = "test"
	cache._forward = directory.path_join("shaders")
	cache._pipeline = directory.path_join("pipeline.cache")
	cache._shader_inputs = "first"
	DirAccess.make_dir_recursive_absolute(cache._forward.path_join("version"))
	var variant := cache._forward.path_join("version/test.test.cache")
	Store.write_file(variant, "fixture".to_utf8_buffer())
	cache.select_preset(2)
	expect(not cache.shader_hit, "No warmup completed")
	cache.complete()
	Cache.warmed.erase(cache._session_key)
	cache.select_preset(2)
	expect(not cache.shader_hit, "Missing pipeline cache must trigger warmup")
	Store.write_file(cache._pipeline, "fixture".repeat(10).to_utf8_buffer())
	cache.select_preset(2)
	expect(cache.shader_hit, "Expected persistent warmup marker")
	cache.select_preset(1)
	expect(not cache.shader_hit, "Preset must have its own marker")
	cache._shader_inputs = "second"
	cache.select_preset(2)
	expect(not cache.shader_hit, "Changed shader should trigger warmup")
	cache._shader_inputs = "first"
	DirAccess.remove_absolute(variant)
	cache.select_preset(2)
	expect(not cache.shader_hit, "Cleared shader cache must trigger warmup")
