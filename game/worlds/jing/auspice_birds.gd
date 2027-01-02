extends RefCounted
## Hermetic geometry. Each of the two quality profiles is baked once
## with tests/bake_auspice.gd. Crowd clocks come from the MultiMesh.
const HERALDS:={
	"crane":[preload("materials/auspice_crane.res"),preload("materials/auspice_crane_fine.res")],
	"phoenix":[preload("materials/auspice_phoenix.res"),preload("materials/auspice_phoenix_fine.res")],
}

static func build(kind:String,photo:bool)->ArrayMesh:
	var mesh:ArrayMesh=HERALDS[kind][int(photo)]
	if not mesh.surface_get_material(0):
		var plumage:=ShaderMaterial.new()
		plumage.shader=preload("auspice_birds.gdshader")
		plumage.set_shader_parameter("phoenix",kind=="phoenix")
		plumage.set_shader_parameter("fine",photo)
		mesh.surface_set_material(0,plumage)
	return mesh
