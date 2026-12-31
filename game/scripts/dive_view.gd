extends MeshInstance3D
## Attach one water column to the actual surface. Camera changes, a tilted
## lens, a moving origin and waves all affect the cut, even with a dry player.

var _skin: ShaderMaterial
var _volume: ShaderMaterial
var _inputs: Array[StringName] = []
var _phase_key: StringName
var _light: DirectionalLight3D
var _silt := MultiMeshInstance3D.new()
var _grains := ShaderMaterial.new()

static func attach(surface: MeshInstance3D, skin: ShaderMaterial, shader: Shader, profile: float) -> ShaderMaterial:
	var column := new()
	column.name = &"WaterColumn"
	column._skin = skin
	skin.set_shader_parameter(&"dive_profile", profile)
	column._volume = ShaderMaterial.new()
	column._volume.shader = shader
	if RenderingServer.get_rendering_device():
		preload("res://scripts/ripple_spectrum.gd").bind(skin)
		column._volume.set_shader_parameter(&"dive_flux",load("res://assets/water/ripple_focus.res"))
	# Apply to opaque scenery. The real displaced surface draws over this
	# pass on rays which leave the water or enter it from above.
	column._volume.render_priority = -110
	column.material_override = column._volume
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	column.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	column.ignore_occlusion_culling = true
	column.layers = surface.layers
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.,2.)
	sheet.subdivide_width = 23
	sheet.subdivide_depth = 15
	column.mesh = sheet
	column.custom_aabb = AABB(-Vector3.ONE*16000.,Vector3.ONE*32000.)
	column.hide()
	column._suspended_matter()
	surface.add_child(column)
	return column._volume

func _suspended_matter() -> void:
	var motes := MultiMesh.new()
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.mesh = QuadMesh.new()
	motes.instance_count = 3072
	# INSTANCE_ID, the local water table and the current origin determine
	# positions in the shader. Never rebuild or upload the cloud per frame.
	var data := PackedFloat32Array()
	data.resize(motes.instance_count*12)
	for i in motes.instance_count:
		data[i*12]=1.
		data[i*12+5]=1.
		data[i*12+10]=1.
	motes.buffer = data
	_silt.name = &"SuspendedMatter"
	_silt.multimesh = motes
	_silt.gi_mode = GI_MODE_DISABLED
	_silt.cast_shadow = SHADOW_CASTING_SETTING_OFF
	_silt.custom_aabb = custom_aabb
	_silt.ignore_occlusion_culling = true
	_silt.layers = layers
	_grains.shader = preload("res://shaders/dive_drift.gdshader")
	_grains.render_priority = 8
	_silt.material_override = _grains
	add_child(_silt)

func _enter_tree() -> void:
	_inputs.clear()
	var shared := {}
	for info in _skin.shader.get_shader_uniform_list():
		shared[info.name] = true
	for info in _volume.shader.get_shader_uniform_list():
		var key := StringName(info.name)
		if shared.has(key) and key not in [&"dive_light", &"dive_offset", &"dive_scene", &"dive_z"]:
			_inputs.append(key)
	_phase_key = &"origin_m" if shared.has("origin_m") else &"origin"
	RenderingServer.frame_pre_draw.connect(_prepare)

func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_prepare)

func _prepare() -> void:
	var lens := get_viewport().get_camera_3d()
	var close := lens != null and lens.global_position.y - global_position.y < 1.65
	visible = close
	if not close or not is_visible_in_tree(): return
	for key in _inputs:
		var value: Variant = _skin.get_shader_parameter(key)
		if value != null: _volume.set_shader_parameter(key, value)
	var offset: Variant = _skin.get_shader_parameter(_phase_key)
	if offset == null: offset = Vector2.ZERO
	if not is_instance_valid(_light):
		for candidate in get_tree().get_nodes_in_group(&"dive_light"):
			if candidate is DirectionalLight3D and candidate.get_world_3d() == get_world_3d():
				_light = candidate
				break
	var light := Vector4(.24,.8,.55,1.)
	if is_instance_valid(_light):
		var sun := _light.global_basis.z.normalized()
		light = Vector4(sun.x,sun.y,sun.z,_light.light_energy if _light.is_visible_in_tree() else 0.)
	_silt.visible = lens.global_position.y < global_position.y
	_grains.set_shader_parameter(&"dive_profile",_skin.get_shader_parameter(&"dive_profile"))
	for material: ShaderMaterial in [_skin,_volume,_grains]:
		material.set_shader_parameter(&"dive_light", light)
		material.set_shader_parameter(&"dive_offset", offset)
