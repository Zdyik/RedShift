extends RefCounted
## Shared iron patterns retain the ordinary patina material and its wear zones.
const METAL:={
	"rook_bow":preload("foundry/rook_bow.res"),
	"rook_post":preload("foundry/rook_post.res"),
	"rook_cap":preload("foundry/rook_cap.res"),
	"rook_side":preload("foundry/rook_side.res"),
	"rook_kerb":preload("foundry/rook_kerb.res"),
	"rook_ashlar":preload("foundry/rook_ashlar.res"),
	"lamp_foot":preload("foundry/lamp_foot.res"),
	"gas_socket":preload("foundry/gas_socket.res"),
	"gas_shade":preload("foundry/gas_shade.res"),
	"gas_copper":preload("foundry/gas_copper.res"),
	"gas_cage":preload("foundry/gas_cage.res")
}
static func install(stock:Dictionary)->void:
	if not stock.meshes.has("rook_bow"): stock.meshes.merge(METAL)
