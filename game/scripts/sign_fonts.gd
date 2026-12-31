extends RefCounted
## Type drawers for physical storefronts. A tenant keeps the same lettering
## on the projecting sign, over the door and on the counter across all decks.
## Navigation, cockpit readouts and changing prices use their own fonts.
const WIDE = preload("res://assets/fonts/world/Audiowide-Regular.ttf")
const BLOCK = preload("res://assets/fonts/world/Bungee-Regular.ttf")
const ITALIC = preload("res://assets/fonts/world/DMSerifDisplay-Italic.ttf")
const BRUSH = preload("res://assets/fonts/world/Lobster-Regular.ttf")
const SPEED = preload("res://assets/fonts/world/ChakraPetch-BoldItalic.ttf")
const STENCIL = preload("res://assets/fonts/world/BlackOpsOne-Regular.ttf")
const SCRIPT = preload("res://assets/fonts/world/KaushanScript.ttf")
const ROMAN = preload("res://assets/fonts/world/MarcellusSC.ttf")
const POSTER = preload("res://assets/fonts/world/Rye.ttf")
const BOOK = preload("res://assets/fonts/world/FellSC.ttf")
const GROTESK = preload("res://assets/fonts/barlowc_600.woff2")
const DIN = preload("res://assets/fonts/world/Rajdhani.ttf")
# Purpose, not the lot number, determines the foundry and case.
static func shop(tenant:String)->Font:
	match tenant.to_upper():
		"ORBIT NOODLES","PIXEL CLUB","PANTRY","FRUIT MARKET","NOODLES · 24H","COPPER ARCADE":
			return BLOCK
		"DRONE DEPOT","DRONE GARAGE","PARTS & SPARES","KILN WORKS":
			return STENCIL
		"GYRO REPAIR","RADIO WORKSHOP","RINSE CYCLE","PRECISION","NORTHSTAR","SUNWHEEL","WIND RUN":
			return SPEED
		"PHOTON LAB","PRISM OPTICS","STAR CHARTS","NORTH OPTICS","STAR STUDIO","BLUE LAB","ION EXCHANGE","ICE CHIMES":
			return WIDE
		"USED BOOKS","READING ROOM","BOOKS","ATLAS","TYPESET","DAILY PRESS","POLAR LODGE","POTTERY LOFT":
			return BOOK
		"CANAL GOODS","GIDO'S CURIOS","MILL HOUSE","RYE & SALT","BRASS ARCADE":
			return POSTER
		"CORAL NURSERY","TEA ROOM","FLOWERS","PASTRY","RIVERSIDE","CORAL PIER":
			return SCRIPT
		"KILN COFFEE","THE BAKERY","COCOA","WHEAT","LUCID HOUSE","PEARL LOCKS","LIGHT ATELIER":
			return BRUSH
		"VELVET TAILOR","ORCHARD TEA","BEAN & LEAF","SEED EXCHANGE","CERAMIC WORKS","IRIS COURT","REEF ROOM","THE APIARY","KELP GARDENS":
			return ITALIC
		"DAY CLINIC","CAMERA","BOTANIC LAB","DUNE STEPS":return DIN
		"NIGHT LOFT","ORGANICS","GLASS PINES":return ROMAN
	return GROTESK

static func building(tenant:String,district:int)->Font:
	var face:=shop(tenant)
	if face!=GROTESK:return face
	match tenant.get_slice(" ",1):
		"Place","Court","House","Hall": return ITALIC if district in [3,4] else ROMAN
		"Loft","Studio","Lodge": return BRUSH
		"Works","Yard":return STENCIL
		"Exchange","Point","Tower":
			# The Z in Chakra Petch Bold Italic crosses its own outline
			# in TextMesh. Cast the full wordmark in a compatible face.
			return WIDE if district in [0,2] or tenant.to_upper().contains("Z") else SPEED
	return [GROTESK,STENCIL,DIN,BRUSH,ITALIC,BOOK][district]

static func wordmark(tenant:String,face:Font)->String:
	# Keep connected strokes joined and preserve acronyms on industrial signs.
	if face in [BRUSH,SCRIPT,ITALIC]:
		return tenant.to_lower().capitalize()
	return tenant.to_upper()
