extends RefCounted
## The radio call sign stays with the crew. Hull class, propulsion and trim
## follow the selected vessel. Speed and body rates are in metres and degrees.
const SHIPS := [
	{"name":"Kestrel","number":"07","role":"Courier","tag":"Balanced response. Twin vector drives.",
	"skin":"e4e3df","mark":"da9445","rim":"a7e4ff","accent":"ffc477",
	"speed":Vector2(650,500),"rates":Vector3(38,30,70),"attack":Vector3(54,46,105),"response":.8,
	"pivot":Vector3(23.32,5.04,29.1),"pitch":7.,"change":1.72},
	{"name":"Shrike","number":"12","role":"Interceptor","tag":"Fast roll. Swept thermal blades.",
	"skin":"474e5b","mark":"fc4423","rim":"ff7447","accent":"ff734a",
	"speed":Vector2(820,610),"rates":Vector3(48,41,96),"attack":Vector3(67,59,146),"response":1.2,
	"pivot":Vector3(21.4,7.25,27.45),"pitch":-5.,"change":1.31},
	{"name":"Mastiff","number":"34","role":"Heavy transport","tag":"Twin grapples. Six external freight bays.",
	"skin":"d08329","mark":"ffc532","rim":"ffbe65","accent":"ffbc53",
	"speed":Vector2(485,385),"rates":Vector3(27,24,48),"attack":Vector3(39,35,72),"response":.56,
	"pivot":Vector3(22.55,4.4,28.36),"pitch":7.,"change":2.24},
	{"name":"Lumen","number":"09","role":"Survey vessel","tag":"Wide sensor arms. Rotary aperture.",
	"skin":"287e83","mark":"5beaca","rim":"79fff1","accent":"75e9df",
	"speed":Vector2(585,440),"rates":Vector3(42,49,62),"attack":Vector3(53,66,91),"response":.91,
	"pivot":Vector3(22.98,9.95,26.15),"pitch":1.,"change":1.86},
	{"name":"Zhaoshui","number":"16","role":"Jinglan  /  Pleasure boat","tag":"Red lanterns. Carved cedar galleries.",
	"kit":"zhaoshui","skin":"771d1a","mark":"dfad50","rim":"ffac50","accent":"ffbe66",
	"speed":Vector2(548,548),"rates":Vector3(31,38,56),"response":.73},
	{"name":"Nightbell","number":"05","role":"Brumere  /  Express","tag":"Steam locomotive. Brass and oak.",
	"axles":true,"kit":"nightbell","skin":"163d34","mark":"c93423","rim":"ff9139","accent":"ef9654",
	"speed":Vector2(728,728),"rates":Vector3(25,23,51),"response":.61},
	{"name":"Nacre","number":"21","role":"Vesper  /  Planetarium","tag":"Pearl canopy. Celestial observatory.",
	"kit":"nacre","skin":"b7b9db","mark":"7565b1","rim":"efaaff","accent":"ebb5ff",
	"speed":Vector2(684,684),"rates":Vector3(44,40,86),"response":1.02}
]
const ARRAY_PIVOT := Vector3(0,30.4,-6.3)
const ARRAY_HINGE := Vector3(0,19.4,-6.3)

static func scan_path(index: int) -> String:
	if index == 0: return "res://assets/ui/kestrel_scan.png"
	return "res://assets/fleet/" + String(SHIPS[index].name).to_lower() + "_scan.png"

static func title(index: int) -> String:
	return SHIPS[index].name.to_upper() + " " + SHIPS[index].number

static var parts := {}
static func meshes(index: int) -> Dictionary:
	var key: String = SHIPS[index].get("kit","fleet_hulls")
	if parts.has(key): return parts[key]
	var source := (load("res://assets/models/"+key+".glb") as PackedScene).instantiate()
	var library := {}
	for child: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		library[String(child.name)] = child.mesh
	source.free()
	parts[key] = library
	return library
