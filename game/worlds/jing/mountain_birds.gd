extends RefCounted
## Offline meshes from tests/bake_mountain_birds.gd. Skins are shared by
## flock, with independent pose and colour variation in INSTANCE_CUSTOM.
const SKINS:={
	"eagle":[preload("materials/mountain_eagle.res"),preload("materials/mountain_eagle_fine.res")],
	"bluebird":[preload("materials/mountain_bluebird.res"),preload("materials/mountain_bluebird_fine.res")],
}

static func build(kind:String,photo:bool)->ArrayMesh:
	var mesh:ArrayMesh=SKINS[kind][int(photo)]
	if not mesh.surface_get_material(0):
		var plumage:=ShaderMaterial.new()
		plumage.shader=preload("mountain_birds.gdshader")
		plumage.set_shader_parameter("bluebird",kind=="bluebird")
		plumage.set_shader_parameter("fine",photo)
		mesh.surface_set_material(0,plumage)
	return mesh
