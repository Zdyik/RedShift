extends RefCounted
## Thin printed stock. Each sheet is one solid, with its image on local +Z.
## Order follows the four quadrants of each plate, left to right, top down.
const Batch = preload("batch.gd")
enum {
	BELFORD, CINDERWICK, CAPEHAVEN, VERDANT,
	STARMINSTER, EXPRESS, FRAGILE, ROYAL_MAIL,
	MAIN_LINE, POSTAL_ORDERS, JOURNAL, PACKET_MAIL,
	STAR_ATLAS, SEED_LIST, INVOICE, TIDE_TABLES,
	FORGE, GARDEN_LIFE, AETHER, MARINER,
	GAZETTE, EVENING_MAIL, DISPATCH, HERALD,
	COAL, SENTINEL, COURIER, FARMER,
	NORTH_STAR, LENS, PILOT, REVIEW
}
# In the same order as Atlas.CITIES. Each counter has two regional titles
# and a third title distributed on the main line.
const TICKETS := [BELFORD,CINDERWICK,VERDANT,STARMINSTER,CAPEHAVEN]
const COVERS := [PACKET_MAIL,FORGE,GARDEN_LIFE,AETHER,MARINER]
const DOCUMENTS := [JOURNAL,INVOICE,SEED_LIST,STAR_ATLAS,TIDE_TABLES]
const BUNDLES := [
	[GAZETTE,EVENING_MAIL,HERALD],
	[COAL,SENTINEL,REVIEW],
	[COURIER,FARMER,GAZETTE],
	[NORTH_STAR,LENS,REVIEW],
	[DISPATCH,PILOT,EVENING_MAIL]
]

static func place(b: Batch, centre: Vector3, size: Vector3, basis: Basis, edition: int) -> void:
	if not b.palette.has("station_press"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("ticket_prints.gdshader")
		mat.set_shader_parameter("cards",preload("prints/ticket_cards.png"))
		mat.set_shader_parameter("mail",preload("prints/ticket_mail.png"))
		mat.set_shader_parameter("forms",preload("prints/ticket_forms.png"))
		mat.set_shader_parameter("plates",preload("prints/ticket_plates.png"))
		mat.set_shader_parameter("covers",preload("prints/ticket_covers.png"))
		mat.set_shader_parameter("news",preload("prints/ticket_news.png"))
		mat.set_shader_parameter("papers",preload("prints/ticket_papers.png"))
		mat.set_shader_parameter("reviews",preload("prints/ticket_reviews.png"))
		mat.set_shader_parameter("fibres",preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
		b.palette.station_press = mat
	# Alpha is linear and travels with the batch. There is no alpha blend.
	b.part("box",centre,size,Color(1.,1.,1.,edition/32.),"station_press",basis)
