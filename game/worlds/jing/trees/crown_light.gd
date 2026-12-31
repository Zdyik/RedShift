extends Resource
## One rest-pose visibility sample per vertex. The baked meshes have shared
## materials and secondary index sets. Keep both and address the same table
## from every instance, including when the lower index set is selected.
const WIDTH:=1024
@export var ranges:Dictionary
@export var visibility:Image
var _texture:ImageTexture

# Share the mesh's texture binding and pack the row in the tree's existing
# INSTANCE_CUSTOM.z. A per-draw shader uniform exhausts the scene buffer in
# dense forest. Zero leaves the material in its normal unbaked state.
func bind(mesh:ArrayMesh,kind:String,style:int,lod:int,surface:=0)->int:
	var key:="%s_%d_%d"%[kind,style,lod]
	if not ranges.has(key): return 0
	var entry:Vector3i=ranges[key]
	if mesh.surface_get_array_len(surface)!=entry.y or mesh.surface_get_array_index_len(surface)!=entry.z:
		push_warning("Rebuild crown light for "+key)
		return 0
	if not _texture: _texture=ImageTexture.create_from_image(visibility)
	var finish:=mesh.surface_get_material(surface) as ShaderMaterial
	if finish.get_shader_parameter("crown_light")!=_texture:
		finish.set_shader_parameter("crown_light",_texture)
	return entry.x
