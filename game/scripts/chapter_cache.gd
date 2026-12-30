extends RefCounted
## Only the synthetic warmup is optional. Real models and live gameplay state
## are always instantiated. The engine owns its shader and driver caches.
const MeshStore = preload("res://scripts/chapter_mesh_cache.gd")
const ROOT := "user://ch01_cache"
const VERSION := "chapter1-v1"
# Only static geometry builders invalidate the station and cabin mesh slots.
const BUILDERS := [
	"crew_kit", "kestrel_living", "kestrel_hold", "geo", "bay_dressing",
	"station", "ring_city", "kit", "mats", "boarding_details", "cargo_list",
	"kessari_pavilion", "market_fittings", "berth_works",
	"exchange_stalls", "prop_print", "task_lighting", "traffic_hull", "service_hardware"
]
static var warmed := {}
var meshes := MeshStore.new()
var shader_hit := false
var preset := -1
var _shader_key := ""
var _marker := ""
var _session_key := ""
var _dir := ROOT
var _engine := ""
var _shader_inputs := ""
var _driver := ""
var _pipeline := ""
var _forward := "user://shader_cache/SceneForwardClusteredShaderRD"

# In an export the source can be replaced by a compiled resource. Resolve the
# remap before hashing, and fail closed if an input is missing.
static func _digest(path: String) -> String:
	if FileAccess.file_exists(path + ".remap"):
		var remap := ConfigFile.new()
		if remap.load(path + ".remap") != OK: return ""
		path = remap.get_value("remap", "path", "")
	if path.is_empty() or not FileAccess.file_exists(path): return ""
	return FileAccess.get_sha256(path)

static func _fingerprint(paths: PackedStringArray) -> String:
	paths.sort()
	var parts := PackedStringArray()
	for path in paths:
		var digest := _digest(path)
		if digest.is_empty(): return ""
		parts.append(path + "=" + digest)
	return "\n".join(parts).sha256_text()

func configure(kits: Array, directory := ROOT) -> void:
	_dir = directory
	_engine = VERSION + str(Engine.get_version_info()) + str(OS.has_feature("double"))
	# Cover both the samples and the shaders used by the real cameras.
	var shaders := PackedStringArray()
	for name in ResourceLoader.list_directory("res://shaders"):
		if name.ends_with(".gdshader") or name.ends_with(".gdshaderinc"):
			shaders.append("res://shaders/" + name)
	if not shaders.is_empty():
		shaders.append("res://project.godot" if FileAccess.file_exists("res://project.godot") else "res://project.binary")
		for script in ["chapter_loading", "game", "render_fx", "mats"]:
			shaders.append("res://scripts/%s.gd" % script)
		_shader_inputs = _fingerprint(shaders)
	_driver = RenderingServer.get_current_rendering_driver_name()
	var method := RenderingServer.get_current_rendering_method()
	var adapter := RenderingServer.get_video_adapter_name()
	var rd := RenderingServer.get_rendering_device()
	var uuid := rd.get_device_pipeline_cache_uuid() if rd else ""
	var device := [method, _driver, adapter, RenderingServer.get_video_adapter_api_version(), uuid]
	if OS.get_name() == "Windows": device.append(OS.get_video_adapter_driver_info())
	if not _shader_inputs.is_empty(): _shader_inputs += str(device)
	_pipeline = "user://%s/pipelines.%s.%s.cache" % [_driver, method, adapter.to_lower().replace(" ", "_")]
	var builders := PackedStringArray()
	for name in ResourceLoader.list_directory("res://scripts"):
		if name.ends_with(".gd") and (name.begins_with("relay_") or name.get_basename() in BUILDERS):
			builders.append("res://scripts/" + name)
	if builders.is_empty(): return
	# The imported scene digest covers both the GLB contents and import options.
	for path in kits:
		var config := ConfigFile.new()
		if config.load(path + ".import") != OK: return
		var scene: String = config.get_value("remap", "path", "")
		if scene.is_empty(): return
		var checksum := scene.get_basename() + ".md5"
		builders.append(checksum if FileAccess.file_exists(checksum) else scene)
	var stamp := _fingerprint(builders)
	if not stamp.is_empty(): meshes.configure(_dir, _engine + stamp)

func select_preset(quality: int) -> void:
	preset = quality
	_shader_key = (_engine + _shader_inputs + str(quality)).sha256_text()
	_session_key = _dir + _shader_key
	_marker = _dir.path_join("warm_%d.txt" % quality)
	shader_hit = warmed.has(_session_key) or _disk_hit()

func _variants() -> int:
	if not DirAccess.dir_exists_absolute(_forward): return 0
	var count := 0
	for folder in DirAccess.get_directories_at(_forward):
		for file in DirAccess.get_files_at(_forward.path_join(folder)):
			if file.ends_with("." + _driver + ".cache"): count += 1
	return count

func _disk_hit() -> bool:
	if _shader_inputs.is_empty() or not FileAccess.file_exists(_marker): return false
	if not ProjectSettings.get_setting("rendering/shader_compiler/shader_cache/enabled", true): return false
	if not ProjectSettings.get_setting("rendering/rendering_device/pipeline_cache/enable", true): return false
	var record := FileAccess.open(_marker, FileAccess.READ)
	if not record or record.get_length() > 128 or record.get_line() != _shader_key: return false
	var previous := record.get_line()
	if not previous.is_valid_int() or previous.to_int() <= 0: return false
	var pipeline := FileAccess.open(_pipeline, FileAccess.READ)
	return pipeline != null and pipeline.get_length() > 32 and _variants() >= previous.to_int()

# Only record a successful warmup once the actual chapter has rendered.
func complete() -> void:
	if shader_hit or _shader_inputs.is_empty(): return
	warmed[_session_key] = true
	var count := _variants()
	if count > 0 and DirAccess.make_dir_recursive_absolute(_dir) == OK:
		MeshStore.write_file(_marker, ("%s\n%d\n" % [_shader_key, count]).to_utf8_buffer())
