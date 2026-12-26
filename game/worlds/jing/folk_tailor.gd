extends RefCounted
## Single-surface skinned clothing and faces. The meshes, materials and bind
## pose are shared across inhabitants. Each gets an independent skeleton.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const GOLD := Color("e6b363")
const INK := Color("251e23")
const JADE := Color("56c2af")
const PARCHMENT := Color("e7d7b0")
const CINNABAR := Color("af3025")
const BRASS := Color("ba7033")
const BOOT := Color("362826")
const WHITE := Color("f1e8d2")
const PAL := {
	"hero": ["1b4562","d5ece6","ca3935"],
	"master": ["ece0c3","447d76","7e392a"],
	"guard": ["763328","232c35","dcb657"],
	"merchant": ["a24f27","353842","e5ad52"],
	"tea": ["964453","ede0bf","396757"],
	"healer": ["4a958c","ecedce","9c3240"],
	"angler": ["65503e","8ea5a6","515842"],
	"farmer": ["a3885e","5d6652","674335"],
	"child": ["d75836","f3cc6b","286467"],
	"musician": ["645691","e7c6c1","b8364d"],
	"swordsman": ["24354d","715449","a22e2c"],
	"cultivator": ["cee4ec","577d9f","354765"],
	"traveler": ["527373","d8baa0","7f3d37"]
}
enum Joint { WAIST, CHEST, HEAD, HAIR, L_ARM, L_ELBOW, L_HAND, R_ARM, R_ELBOW, R_HAND,
	L_LEG, L_KNEE, L_FOOT, R_LEG, R_KNEE, R_FOOT, SASH }
const PARENTS := [-1,0,1,2, 1,4,5,1,7,8, 0,10,11,0,13,14, 0]
const CENTRES := [
	Vector3(0,.939,0), Vector3(0,1.08,0), Vector3(0,1.488,0),Vector3(0,1.673,.106),
	Vector3(-.187,1.395,0), Vector3(-.187,1.093,0), Vector3(-.187,.842,0),
	Vector3(.187,1.395,0), Vector3(.187,1.093,0), Vector3(.187,.842,0),
	Vector3(-.096,.939,0), Vector3(-.096,.51,0), Vector3(-.096,.082,0),
	Vector3(.096,.939,0), Vector3(.096,.51,0), Vector3(.096,.082,0),
	Vector3(0,1.047,.135)
]
var material := ShaderMaterial.new()
var cache := {}
var props := {}
var _f: Forge
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()
var _coat: Color
var _lining: Color
var _sash: Color
var _hair: Color
var _skin: Color
var _role := ""
var _fine := false
var _long := false
var _female := false

func _init() -> void:
	material.shader = preload("folk.gdshader")

func mesh(role: String, variant: int) -> ArrayMesh:
	var key := role + str(variant)
	if cache.has(key): return cache[key]
	_role = role
	_fine = role == "hero" or role == "master"
	_female = role in ["hero","healer","tea","musician","cultivator"] or (role == "traveler" and variant == 1)
	_long = _female or role in ["master","merchant","traveler"]
	var palette: Array = PAL.get(role,PAL.traveler)
	_coat = Color(palette[0])
	_lining = Color(palette[1])
	_sash = Color(palette[2])
	if variant > 0:
		_coat = Color.from_hsv(fposmod(_coat.h + .127 * variant,1.), _coat.s * .91, _coat.v)
		_lining = _lining.lerp(_sash, .14 * variant)
	_hair = Color("dddacc") if role == "master" else (Color("7f7263") if role == "angler" else Color("221d26"))
	_skin = Color("efb68d") if _female else Color("cb8e68")
	if role == "child": _skin = Color("e9a47b")
	_f = Forge.new()
	_bones.clear()
	_weights.clear()
	_body()
	_face()
	_clothes()
	_tools()
	_bind(Joint.CHEST)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _f._pos
	data[Mesh.ARRAY_NORMAL] = _f._nor
	data[Mesh.ARRAY_INDEX] = _f._idx
	data[Mesh.ARRAY_COLOR] = _f._col
	data[Mesh.ARRAY_TEX_UV] = _f._uv
	data[Mesh.ARRAY_CUSTOM0] = _f._pay
	data[Mesh.ARRAY_BONES] = _bones
	data[Mesh.ARRAY_WEIGHTS] = _weights
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {},
			Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	result.surface_set_material(0, material)
	result.resource_name = key
	cache[key] = result
	_f = null
	return result

func _bind(bone: int, other := 0, influence := 0.) -> void:
	var first := _bones.size() >> 2
	var total := _f._pos.size()
	_bones.resize(total * 4)
	_weights.resize(total * 4)
	for i in range(first,total):
		var k := i * 4
		_bones[k] = bone
		_bones[k+1] = other
		_weights[k] = 1. - influence
		_weights[k+1] = influence

func _silk(c: Color, embroidered := false) -> void:
	_f.paint(c,.59,.0,0.,2 if embroidered else 1)

func _gold() -> void:
	_f.paint(GOLD, .29, .62)

func _flesh() -> void:
	_f.paint(_skin, .71, 0., 0., 4)

# Bell-shaped sleeves, pleated lower robes and fitted bodices share this loft.
# A row describes height, half-width, half-depth and an optional forward offset.
func _loft(at: Vector3, rows: Array, n: int, pleats := 0., turns := 8) -> void:
	var k := _f._pos.size()
	for i in rows.size():
		var row: Array = rows[i]
		var a: Array = rows[maxi(0,i-1)]
		var b: Array = rows[mini(i+1,rows.size()-1)]
		var dy: float = b[0] - a[0]
		for j in n+1:
			var t := TAU*j/n
			var q := Vector3(cos(t),0,sin(t))
			var fold := cos(t*turns + row[0]*1.57)*pleats
			var shape := Vector3(row[1],0,row[2])
			var p := Vector3(0,row[0],row[3] if row.size()>3 else 0.) + q * shape * (1.+fold)
			var d := Vector3(-sin(t)*shape.x,0,cos(t)*shape.z)
			d -= q * shape * sin(t * turns + row[0]*1.57) * pleats * turns
			var rise := Vector3(q.x*(b[1]-a[1]),dy,q.z*(b[2]-a[2]))
			var normal := rise.cross(d).normalized()
			_f._v(at+p, normal, Vector2(t*.5*(row[1]+row[2]),row[0]), Vector2.ONE)
	for i in rows.size()-1:
		for j in n:
			var q := k+i*(n+1)+j
			_f._idx.append_array(PackedInt32Array([q,q+1,q+n+1,q+1,q+n+2,q+n+1]))

func _body() -> void:
	var slim := .93 if _female else 1.
	_silk(_coat,true)
	_loft(O,[[.95,.161,.109],[1.08,.149,.107],[1.18,.16,.114],
			[1.32,.188*slim,.13,-.01],[1.40,.213*slim,.111],[1.447,.153,.086],
			[1.475,.068,.064]],24,.026)
	_flesh()
	_f.rod(Y*1.435, Y*1.574, .059,.047,12)
	_bind(Joint.CHEST)
	for side in 2:
		var s := side*2-1
		var sh := Joint.L_ARM + 3 * side
		var leg := Joint.L_LEG + 3 * side
		var shoulder: Vector3 = CENTRES[sh]
		var hip: Vector3 = CENTRES[leg]
		_silk(_coat)
		_loft(shoulder,[[-.341,.085,.085],[-.243,.095,.105],[-.08,.089,.102],[.016,.078,.079],[.048,.028,.054],[.05,.003,.003]],14,.036,6)
		if _role == "guard":
			_f.paint(INK, .46, .38)
			_f.ball(shoulder + X*s*.03,Vector3(.1,.092,.113),10,5)
			_gold()
			_f.ring(shoulder + X*s*.03,Y,.103,.01,12,4)
		_bind(sh)
		var sleeve := .109 if _long else .079
		var elbow: Vector3 = CENTRES[sh+1]
		_silk(_lining if _long else _coat)
		_loft(elbow,[[-.25,sleeve,sleeve*1.13],[-.217,sleeve*.98,sleeve*1.08],[-.131,.099,.101],
				[-.014,.085,.087],[.046,.073,.079]],16,.042,6)
		_silk(_coat.darkened(.13),true)
		_f.rod(elbow-Y*.245,elbow-Y*.205,sleeve*1.15,sleeve*1.126,14,false)
		_gold()
		_f.rod(elbow-Y*.25,elbow-Y*.242,sleeve*1.164,sleeve*1.164,14,false)
		_f.paint(_coat.darkened(.54),.68)
		_f.rod(elbow-Y*.247,elbow-Y*.212,sleeve*1.14,.054,14,false)
		_bind(sh+1)
		_flesh()
		var palm: Vector3 = CENTRES[sh+2] - Y*.047
		_f.ball(palm,Vector3(.032,.066,.047),8,5)
		_f.ball(palm + Vector3(-s*.023,0,-.032),Vector3(.015,.038,.017),6,4)
		for j in 4:
			var finger := palm + Vector3(-s*.005,-.038,j*.018-.028)
			_f.rod(finger, finger+Vector3(-s*.009,-.056+absf(j-1)*.008,0),.011,.008,5)
		_bind(sh+2)
		_silk(_coat.darkened(.38))
		_loft(hip,[[-.466,.079,.078],[-.394,.092,.082],[-.21,.107,.107],[.028,.103,.13]],12,.051,6)
		_bind(leg)
		var knee: Vector3 = CENTRES[leg+1]
		_f.paint(BOOT,.69)
		_loft(knee,[[-.451,.057,.057],[-.34,.058,.063],[-.17,.075,.078],[.033,.076,.077]],12)
		_silk(_sash)
		for j in 3:
			_f.rod(knee-Y*(.177+j*.033),knee-Y*(.158+j*.033),.079-j*.002,.079-j*.002,12,false)
		_bind(leg+1)
		var shoe: Vector3 = CENTRES[leg+2] - Z*.054
		_f.paint(BOOT,.6)
		_f.ball(shoe-Y*.013,Vector3(.067,.064,.143),10,5)
		_f.paint(PARCHMENT.darkened(.41),.71)
		_f.ball(shoe-Y*.06,Vector3(.069,.023,.148),10,4)
		_bind(leg+2)

func _face() -> void:
	var c := Y * 1.619
	_flesh()
	_loft(c,[[-.125,.016,.036,-.035],[-.116,.039,.055,-.027],
			[-.096,.059,.077,-.015],[-.067,.078,.092,-.003],[-.025,.093,.104],
			[.023,.094,.104],[.076,.082,.087],[.111,.058,.061],[.126,.005,.005]],24)
	_f.ball(c + Vector3(0,-.027,-.103),Vector3(.012,.034,.012),9,6,Basis(X,.19))
	_f.ball(c + Vector3(0,-.05,-.11),Vector3(.015,.011,.013),9,4)
	_f.paint(Color("a04d45") if _female else Color("854938"),.58)
	_f.ball(c + Vector3(0,-.078,-.096),Vector3(.024,.005,.005),10,4)
	_f.paint(_hair,.41,0.,0.,3)
	_loft(c,[[-.098,.069,.043,.056],[-.052,.1,.064,.052],
			[.025,.105,.088,.027],[.055,.101,.109,.006],[.1,.084,.101,.003],
			[.129,.044,.058,.012],[.14,.003,.003,.015]],24,.03,10)
	for s: int in [-1,1]:
		_flesh()
		_f.ball(c+Vector3(s*.09,-.029,.009),Vector3(.016,.035,.021),8,5)
		var eye := c + Vector3(s*.037,-.012,-.096)
		var tilt := Basis(Y,-s*.39)*Basis(Z,.12*s)
		_f.paint(Color("f3debb"),.56,0.,0.,4)
		_f.ball(eye,Vector3(.022,.009,.006),10,5,tilt)
		_f.paint(Color("311d1c"),.36)
		_f.ball(eye+tilt*(-Z*.005),Vector3(.009,.0092,.004),9,5,tilt)
		_f.paint(WHITE,.41,0.,0.,5)
		_f.ball(eye+tilt*Vector3(-.003,.003,-.009),Vector3.ONE*.0026,5,3)
		_f.paint(INK,.55)
		_f.rod(eye+tilt*Vector3(-s*.021,.003,-.004), eye+tilt*Vector3(s*.027,.009,-.004),.003,.002,5)
		_f.rod(eye+tilt*Vector3(-s*.022,.026,-.004),eye+tilt*Vector3(s*.011,.029,-.005),.002,.0037,5)
		_f.rod(eye+tilt*Vector3(s*.011,.029,-.005),eye+tilt*Vector3(s*.028,.025,.001),.0037,.001,5)
		_f.paint(_hair,.44,0.,0.,3)
		_f.ball(c+Vector3(s*.063,.06,-.058),Vector3(.027,.073,.033),10,6,Basis(Z,.76*s))
		_f.ball(c+Vector3(s*.088,.019,-.028),Vector3(.014,.073,.032),9,6,Basis(X,-.37))
		if _female:
			_gold()
			_f.rod(c+Vector3(s*.094,-.046,-.002),c+Vector3(s*.097,-.097,-.006),.003,.002,5)
			_f.paint(JADE,.25,.18)
			_f.ball(c+Vector3(s*.097,-.097,-.006),Vector3(.007,.016,.007),7,4)
		if _role in ["master","merchant","angler"]:
			_f.rod(c+Vector3(0,-.065,-.102), c+Vector3(.059*s,-.085,-.086),.008,.003,7)
	if _role in ["farmer","angler","traveler"] and not _female:
		_f.paint(Color("bf8c4a"),.71)
		_f.turned(c,[Vector2(.296,.035), Vector2(.28,.052),Vector2(.123,.125),Vector2(.029,.186),Vector2(.001,.19)],20)
		_f.paint(BOOT,.63)
		_f.ring(c+Y*.04,Y,.292,.007,20,4)
		for s: int in [-1,1]:
			_f.rod(c+Vector3(s*.14,.065,0),c+Vector3(0,-.136,-.064),.003,.002,5)
	elif _role == "guard":
		_f.paint(Color("363239"),.41,.46)
		_f.turned(c,[Vector2(.126,.025),Vector2(.116,.082),Vector2(.101,.123),Vector2(.036,.17)],16)
		_gold()
		_f.ring(c+Y*.025,Y,.125,.01,16,4)
		_f.ball(c+Y*.174,Vector3(.035,.032,.035),8,5)
		_f.paint(CINNABAR)
		_f.rod(c+Y*.19,c+Vector3(0,.31,.089),.033,.004,8)
	else:
		var knot := c+Vector3(0,.148,.055)
		_f.paint(_hair,.46,0.,0.,3)
		_f.ball(knot,Vector3(.061,.066,.063),12,7)
		_silk(_sash)
		_f.ring(knot-Y*.019,Y,.056,.012,14,5)
		_gold()
		_f.rod(knot-X*.108,knot+X*.118,.003,.006,7)
		_f.ball(knot+X*.116,Vector3.ONE*.014,8,5)
		if _fine:
			for s: int in [-1,1]:
				_f.rod(knot+X*.038*s,knot+Vector3(.082*s,.079,.011),.013,.002,6)
			_f.paint(JADE,.31,.16,0.,5)
			_f.ball(knot-Z*.066,Vector3(.012,.024,.011),8,5)
	if _role in ["master","angler"]:
		_f.paint(_hair,.57,0.,0.,3)
		_f.rod(c-Vector3(0,.103,.071),c-Vector3(0,.282,.143),.043,.003,10)
	_bind(Joint.HEAD)
	if _female or _role in ["master","swordsman"]:
		_f.paint(_hair,.43,0.,0.,3)
		var end := -.38 if _female else -.22
		_loft(c,[[end,.021,.011,.187],[end+.07,.055,.029,.174],
				[-.151,.074,.059,.136],[.031,.083,.067,.086],[.145,.044,.043,.053]],20,.048)
		for s: int in [-1,1]:
			_silk(_sash)
			_f.rod(c+Vector3(s*.043,.127,.083), c+Vector3(s*.091,end+.023,.195),.012,.007,5)
		_bind(Joint.HAIR)

func _clothes() -> void:
	var bottom := .201 if _long else .543
	var width := .289 if _long else .244
	_silk(_coat)
	_loft(O,[[bottom,width,.264],[bottom+.086,width-.007,.246],
				[.726,.226,.193],[.9,.195,.159],[1.056,.166,.124]],32,.059,11)
	_silk(_lining,true)
	_loft(O,[[bottom-.011,width+.005,.269],[bottom+.076,width,.253]],32,.059,11)
	_gold()
	_loft(O,[[bottom+.07,width+.004,.255],[bottom+.081,width+.003,.255]],32,.059,11)
	# Lower robe follows the nearer leg. Blend across the centreline and
	# into the pelvis, allowing the fabric to billow between both knees.
	var first := _bones.size() >> 2
	_bind(Joint.WAIST)
	for i in range(first,_f._pos.size()):
		var v := _f._pos[i]
		var leg := smoothstep(.02,.32,1.02-v.y)
		var right := smoothstep(-.125,.125,v.x)
		var knee := smoothstep(0.,.47,.59-v.y)
		var k := i*4
		_bones[k+1] = Joint.L_LEG
		_bones[k+2] = Joint.R_LEG
		_bones[k+3] = Joint.L_KNEE if v.x < 0. else Joint.R_KNEE
		_weights[k] = 1.-leg
		_weights[k+1] = (1.-knee)*leg*(1.-right)
		_weights[k+2] = (1.-knee)*leg*right
		_weights[k+3] = leg*knee
	# A crossed collar, alternating silk facings, brocade and edge piping.
	for s: int in [1,-1]:
		var a := Vector3(s*.083,1.459,-.075)
		var b := Vector3(s*.056,1.373,-.146)
		var middle := Vector3(-s*.006,1.284,-.155)
		var d := Vector3(-s*.126,1.124,-.099)
		if s < 0:
			middle.z -= .019
			d.z -= .011
		else:
			d = middle.lerp(d,.19)
		_silk(_lining,true)
		_ribbon(a,b,.052)
		_ribbon(b,middle,.056)
		_ribbon(middle,d,.056)
		_gold()
		var edge := Vector3(-s*.021,.013,-.011)
		_f.rod(b+edge,middle+edge,.003,.004,5)
		_f.rod(middle+edge,d+edge,.004,.004,5)
		if _role in ["guard","swordsman"]:
			_f.paint(INK,.44,.34)
			for j in 5:
				var panel := Vector3(.102*s,1.181+j*.043,-.105)
				_f.box(panel,Vector3(.154,.042,.022),Basis(Y,-s*.26))
	_bind(Joint.CHEST)
	_silk(_sash,true)
	_loft(O,[[1.014,.179,.145],[1.068,.173,.14],[1.119,.172,.134]],24)
	_gold()
	for y: float in [1.013,1.108]:
		_loft(O,[[y,.181,.148],[y+.01,.181,.148]],24)
	_f.box(Vector3(0,1.068,-.143),Vector3(.087,.064,.017))
	_f.paint(JADE,.29,.17,0.,5)
	_f.ball(Vector3(0,1.068,-.154),Vector3(.03,.022,.013),9,5)
	_bind(Joint.WAIST)
	if _long:
		_silk(_sash,true)
		_f.ball(Vector3(0,1.066,.136),Vector3(.092,.046,.046),10,4)
		for s: int in [-1,1]:
			_silk(_sash,true)
			var a := Vector3(s*.032,1.06,.149)
			var b := Vector3(s*.074,.769,.235)
			var d := Vector3(s*.127,.439+s*.056,.309)
			_ribbon(a,b,.066)
			_ribbon(b,d,.062)
			_gold()
			_f.box(d,Vector3(.064,.017,.008))
		_bind(Joint.SASH)

func _ribbon(a: Vector3,b: Vector3,w: float) -> void:
	var down := (a-b).normalized()
	var right := down.cross(Z).normalized()
	_f.box((a+b)*.5,Vector3(w,a.distance_to(b)+.008,.017),Basis(right,down,right.cross(down)))

func _tools() -> void:
	if _role in ["hero","cultivator","swordsman","guard","master"]:
		var hilt := Vector3(.236,1.438,.21)
		var direction := Vector3(.639,.77,0)
		var foot := hilt - direction * .982
		_f.paint(Color("183331"), .41, .17)
		_f.rod(foot,hilt,.027,.034,9)
		_gold()
		for k in [0.,.06,.71,.93,.98]:
			_f.rod(foot+direction*k, foot+direction*(k+.029),.036,.036,9)
		_f.box(hilt,Vector3(.223,.032,.052),Basis(Z,-.693))
		_silk(_sash)
		_f.rod(hilt+direction*.02,hilt+direction*.248,.021,.021,9)
		_gold()
		for j in 6: _f.rod(hilt+direction*(.058+j*.034),hilt+direction*(.064+j*.034),.022,.022,9)
		_f.ball(hilt+direction*.254,Vector3.ONE*.035,8,5)
		_silk(CINNABAR)
		_f.rod(hilt+direction*.254,hilt+direction*.254-Y*.29,.007,.031,7)
	elif _role in ["healer","merchant","farmer"]:
		_f.paint(Color("95622e"), .76)
		_f.turned(Vector3(0,0,.24),[Vector2(.116,.969),Vector2(.158,1.36),Vector2(.16,1.386)],12)
		for j in 9:
			_f.ring(Vector3(0,.982+.048*j,.24),Y,.116+.005*j,.008,12,4)
		_f.paint(BOOT)
		_f.rod(Vector3(0,1.35,.24),Vector3(0,1.36,.24),.157,.157,12)
		for j in 8:
			var a := j * 2.4
			var p := Vector3(cos(a)*.112,1.37,sin(a)*.112+.24)
			if _role == "healer":
				_f.paint(Color("668747").lightened((j%3)*.12))
				_f.ball(p,Vector3(.032,.139,.029),6,4,Basis(Z,cos(a)))
			else:
				_f.paint(Color("f0b346").darkened((j%3)*.17))
				_f.ball(p,Vector3.ONE*.06,6,4)
	elif _role == "tea":
		_f.paint(Color("744539"))
		_f.rod(Vector3(0,1.131,-.38),Vector3(0,1.154,-.38),.225,.225,14)
		for j in 3:
			_f.paint(Color("8db2a0"),.26)
			var c := Vector3((j-1)*.126,1.154,-.38)
			_f.rod(c,c+Y*.104,.041,.054,9)
	elif _role == "musician":
		_f.paint(Color("8d4627"))
		_f.rod(Vector3(-.154,1.537,-.149),Vector3(.523,1.446,-.337),.012,.012,10)
		_gold()
		_f.rod(Vector3(.505,1.448,-.332),Vector3(.523,1.446,-.337),.014,.014,10)
		_silk(CINNABAR)
		_f.rod(Vector3(.45,1.458,-.32),Vector3(.453,1.23,-.32),.004,.016,6)

func prop(kind: String) -> Mesh:
	if props.has(kind): return props[kind]
	_f = Forge.new()
	match kind:
		"rod":
			_f.paint(Color("84512c"),.47)
			var a := Vector3(0,.97,-3.56)
			_f.rod(Vector3(0,-.12,.44),a,.021,.008,8)
			for i in 8:
				_gold()
				_f.rod(a * (i*.12),a * (i*.12+.009),.024-.002*i,.024-.002*i,8)
			_f.paint(Color("eee5c8"),.52)
			_f.rod(a,a-Y*9.55,.003,.002,4,false)
		"kite":
			_f.paint(PARCHMENT,.72)
			var p := Vector3(2.7,5.7,-4.3)
			_f.rod(O,p,.006,.004,4,false)
			for s: int in [-1,1]:
				_f.paint(CINNABAR)
				_f.ball(p + X*s*.41,Vector3(.53,.227,.027),8,4,Basis(Z,.52*s))
				_gold()
				_f.ball(p+Vector3(s*.5,.08,0),Vector3(.174,.129,.043),8,4)
				_f.paint(JADE)
				_f.rod(p-Y*.2,p+Vector3(s*.59,-1.32,.23),.066,.023,5)
			_f.paint(INK)
			_f.ball(p,Vector3(.156,.462,.085),9,5)
		"stall":
			_f.paint(Color("6d442c"))
			for s: int in [-1,1]:
				for t: int in [-1,1]:
					_f.box(Vector3(s*.89,.41,.37*t),Vector3(.079,.82,.084))
				_f.box(Vector3(s*.93,1.42,.29),Vector3(.07,2.56,.07))
			_f.box(Y*.81,Vector3(2.18,.099,1.04))
			_f.paint(Color("7f3026"),.68)
			_f.box(Y*2.615,Vector3(2.4,.082,1.56),Basis(X,-.13))
			_f.box(Vector3(0,2.39,-.76),Vector3(2.4,.284,.049))
			_gold()
			_f.box(Vector3(0,2.305,-.76),Vector3(2.4,.029,.054))
			for i in 9:
				var c := Vector3(.214 * (i-4),.86,.058*cos(i*3))
				_f.paint(Color("8bb5a7").darkened((i%3)*.145),.31)
				_f.turned(c,[Vector2(.051,0),Vector2(.085,.129),Vector2(.042,.185),Vector2(.04,.242)],10)
				_f.paint(BOOT)
				_f.rod(c+Y*.24,c+Y*.271,.046,.043,8)
		"bench":
			_f.paint(Color("54362a"))
			for s: int in [-1,1]:
				_f.box(Vector3(s*.53,.2,0),Vector3(.106,.397,.325))
			_f.box(Y*.426, Vector3(1.37,.088,.435))
	var result := _f.mesh()
	result.surface_set_material(0,material)
	props[kind] = result
	_f = null
	return result
