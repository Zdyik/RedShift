extends RefCounted
## Shared stateless helpers. The caller owns every RID returned by this file.


static func kernel(rd: RenderingDevice, code: String, label: String) -> Array[RID]:
	var source := RDShaderSource.new()
	source.source_compute = code
	var spv := rd.shader_compile_spirv_from_source(source)
	if not spv.compile_error_compute.is_empty():
		push_error(label + ": " + spv.compile_error_compute)
		return []
	var shader := rd.shader_create_from_spirv(spv, label)
	if not shader.is_valid():
		return []
	var pipeline := rd.compute_pipeline_create(shader)
	if not pipeline.is_valid():
		rd.free_rid(shader)
		return []
	return [shader, pipeline]


static func bind(index: int, kind: int, handle: RID, sampler := RID()) -> RDUniform:
	var u := RDUniform.new()
	u.binding = index
	u.uniform_type = kind
	if sampler.is_valid():
		u.add_id(sampler)
	u.add_id(handle)
	return u


static func sample_at(i: int, texture: RID, sampler: RID) -> RDUniform:
	return bind(i, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, texture, sampler)


static func storage(i: int, buffer: RID) -> RDUniform:
	return bind(i, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, buffer)


static func image(i: int, texture: RID) -> RDUniform:
	return bind(i, RenderingDevice.UNIFORM_TYPE_IMAGE, texture)


static func surface(rd: RenderingDevice, size: Vector2i, format: int) -> RID:
	var f := RDTextureFormat.new()
	f.format = format
	f.width = size.x
	f.height = size.y
	f.usage_bits = (
		RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
		| RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	)
	var t := rd.texture_create(f, RDTextureView.new())
	if t.is_valid():
		rd.texture_clear(t, Color(0, 0, 0, 0), 0, 1, 0, 1)
	return t


static func launch(
	rd: RenderingDevice,
	kernel_pair: Array,
	uniforms: Array[RDUniform],
	groups: Vector3i,
	params := PackedFloat32Array()
) -> bool:
	if kernel_pair.size() != 2:
		return false
	var set_rid := UniformSetCacheRD.get_cache(kernel_pair[0], 0, uniforms)
	if not set_rid.is_valid():
		return false
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, kernel_pair[1])
	rd.compute_list_bind_uniform_set(cl, set_rid, 0)
	if not params.is_empty():
		rd.compute_list_set_push_constant(cl, params.to_byte_array(), params.size() * 4)
	rd.compute_list_dispatch(cl, groups.x, groups.y, groups.z)
	rd.compute_list_end()
	return true


static func release(rd: RenderingDevice, owned: Array) -> void:
	for index in range(owned.size() - 1, -1, -1):
		var handle: RID = owned[index]
		if handle.is_valid():
			rd.free_rid(handle)
	owned.clear()
