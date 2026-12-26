extends RefCounted
## How every weapon looks, sits in the hands, cycles, kicks and sounds.
## Weapon space: +X along the bore, +Y up, +Z to the shooter's right, metres.
const C=preload("res://scripts/cargo_list.gd")
const Sheets=preload("res://assets/arsenal/sheets.res")

# Effect families. Each has its own muzzle shape, tracer and impact.
enum {EMBER,SOLAR,ION,GLITCH,IRIS,GALE,MAGMA,METEOR,VOID,RAIL,ARC,BEAM,CRIMSON,FROST,DUSK,GRAVITY,WISP,HOSTILE}

# hip: where the grip sits in front of the eye. eye: distance from the eye to the sight when aiming.
# left: [palm contact, finger direction, back of the hand, grip]. kick: [metres back, pitch, roll, view shake].
# climb: how the view walks under sustained fire, in degrees per shot [x, y] and the shots it takes to settle.
const SPEC:={
	C.PISTOL:{"file":"pistol","chart":Vector3(-.09,.02,.32),"accent":"d8482a","energy":"ffb046","core":"fff3d8","deep":"ff5a1a","fx":EMBER,
		"hip":Vector3(.105,-.255,-.425),"turn":Vector3(1.,2.5,-2.),"eye":.44,"zoom":46.,
		"left":[Vector3(.012,.098,-.030),Vector3(.88,-.30,.36),Vector3(-.30,-.28,-.91),"cup"],
		"kick":[.034,7.5,2.2,.32],"climb":[.18,.62,5],"cycle":.095,"travel":.030,"style":"pistol","case":[.0052,.019,"c9a45a"],
		"mag":[Vector3(-.036,.046,-.010),Vector3(.10,.62,.78),Vector3(-.20,-.78,.58),Vector3(-.052,-.165,-.012)],"shot":"pistol","weight":.6},
	C.REVOLVER:{"file":"revolver","chart":Vector3(-.08,.03,.44),"accent":"d8a13a","energy":"ff8a2a","core":"ffe9b4","deep":"e0301a","fx":SOLAR,
		"hip":Vector3(.110,-.262,-.420),"turn":Vector3(1.5,2.5,-3.),"eye":.44,"zoom":44.,
		"left":[Vector3(.004,.096,-.031),Vector3(.88,-.30,.36),Vector3(-.30,-.28,-.91),"cup"],
		"kick":[.062,17.,4.,.85],"climb":[.5,1.9,2],"cycle":.26,"travel":0.,"style":"revolver","case":[.0074,.044,"c9a45a"],
		"mag":[Vector3(.02,.16,-.075),Vector3(.55,.10,.83),Vector3(-.30,-.62,-.72),Vector3.ZERO],"shot":"revolver","weight":.9},
	C.RIFLE:{"file":"rifle","chart":Vector3(-.3,.02,.9),"accent":"e2562c","energy":"43dcff","core":"e6fdff","deep":"1668e0","fx":ION,
		"hip":Vector3(.128,-.298,-.375),"turn":Vector3(.6,2.2,-3.),"eye":.285,"zoom":43.,
		"left":[Vector3(.352,.1590,-.008),Vector3(.40,.16,.90),Vector3(.12,-.98,.10),"cradle"],
		"kick":[.022,1.9,1.5,.20],"climb":[.20,.42,9],"cycle":.072,"travel":.038,"style":"mag","case":[.0048,.036,"c9a45a"],
		"mag":[Vector3(.112,.058,-.014),Vector3(.22,.42,.88),Vector3(-.12,-.88,.44),Vector3(.030,-.215,-.030)],"handle":[Vector3(.112,.2197,-.040),.046],"shot":"rifle","weight":1.},
	C.LMG:{"file":"lmg","chart":Vector3(-.3,0.,.98),"accent":"d8782a","energy":"a6ecff","core":"ffffff","deep":"4aa0ff","fx":GALE,
		"hip":Vector3(.150,-.345,-.360),"turn":Vector3(.4,2.4,-2.),"eye":.33,"zoom":47.,
		"left":[Vector3(.236,.118,-.0180),Vector3(.95,-.06,.24),Vector3(-.16,-.10,-.98),"post"],
		"kick":[.013,.9,1.2,.24],"climb":[.16,.17,26],"cycle":.05,"travel":0.,"style":"drum","case":[.0052,.040,"c9a45a"],
		"mag":[Vector3(.112,.030,-.020),Vector3(.20,.34,.92),Vector3(-.10,-.90,.42),Vector3(-.020,-.27,-.060)],"shot":"lmg","weight":1.7},
	C.SMG:{"file":"smg","chart":Vector3(-.24,0.,.58),"accent":"e0508c","energy":"46ffc4","core":"f2fff9","deep":"ff4fb4","fx":GLITCH,
		"hip":Vector3(.118,-.292,-.385),"turn":Vector3(.6,2.6,-3.),"eye":.285,"zoom":46.,
		"left":[Vector3(.196,.146,-.0150),Vector3(.94,-.22,.24),Vector3(-.16,-.10,-.98),"post"],
		"kick":[.014,1.35,1.9,.15],"climb":[.30,.24,12],"cycle":.048,"travel":.030,"style":"mag","case":[.0044,.022,"c9a45a"],
		"mag":[Vector3(.106,.026,-.012),Vector3(.22,.42,.88),Vector3(-.12,-.88,.44),Vector3(.006,-.235,-.030)],"handle":[Vector3(.104,.252,0.),.052],"shot":"smg","weight":.8},
	C.ARC:{"file":"arc","chart":Vector3(-.25,.04,.8),"accent":"b98a3a","energy":"b05cff","core":"f6e6ff","deep":"5b22ff","fx":ARC,
		"hip":Vector3(.130,-.302,-.380),"turn":Vector3(.6,2.2,-3.),"eye":.30,"zoom":47.,
		"left":[Vector3(.250,.1500,-.008),Vector3(.40,.16,.90),Vector3(.12,-.98,.10),"cradle"],
		"kick":[.026,3.2,2.6,.34],"climb":[.4,.5,4],"cycle":.20,"travel":0.,"style":"mag","case":[],
		"mag":[Vector3(.104,.076,-.012),Vector3(.22,.42,.88),Vector3(-.12,-.88,.44),Vector3(0.,-.20,-.030)],"shot":"arc","weight":1.1},
	C.SHOTGUN:{"file":"shotgun","chart":Vector3(-.34,.02,1.02),"accent":"c9954a","energy":"ff7a1f","core":"fff0c0","deep":"b81a06","fx":MAGMA,
		"hip":Vector3(.128,-.300,-.365),"turn":Vector3(.5,2.,-3.),"eye":.31,"zoom":48.,
		"left":[Vector3(.325,.1390,-.008),Vector3(.36,.16,.92),Vector3(.12,-.98,.10),"cradle"],
		"kick":[.078,9.5,3.4,1.],"climb":[.7,1.9,1],"cycle":.62,"travel":.030,"style":"shells","case":[.0094,.046,"b5371c"],
		"mag":[Vector3(.060,.128,-.012),Vector3(.55,.42,.72),Vector3(.10,-.88,.46),Vector3(-.05,-.18,-.06)],"shot":"shotgun","weight":1.3},
	C.LAUNCHER:{"file":"launcher","chart":Vector3(-.26,.02,.82),"accent":"e8dccb","energy":"ffb928","core":"fff6d2","deep":"ff5a08","fx":METEOR,
		"hip":Vector3(.140,-.318,-.370),"turn":Vector3(.6,2.4,-3.),"eye":.32,"zoom":49.,
		"left":[Vector3(.384,.128,-.0180),Vector3(.95,-.06,.24),Vector3(-.16,-.10,-.98),"post"],
		"kick":[.085,10.,3.,.9],"climb":[.4,1.5,1],"cycle":.38,"travel":0.,"style":"barrel","case":[.0165,.060,"c89a45"],
		"mag":[Vector3(.10,.128,-.085),Vector3(.62,.16,.76),Vector3(-.20,-.70,-.68),Vector3.ZERO],"shot":"launcher","weight":1.5},
	C.MARKSMAN:{"file":"marksman","chart":Vector3(-.34,.02,1.14),"accent":"8d62d8","energy":"9a4bff","core":"f3e4ff","deep":"2a0a5e","fx":VOID,
		"hip":Vector3(.130,-.302,-.345),"turn":Vector3(.6,2.,-3.),"eye":.215,"zoom":19.,
		"left":[Vector3(.350,.1690,-.008),Vector3(.36,.16,.92),Vector3(.12,-.98,.10),"cradle"],
		"kick":[.082,8.5,2.6,.95],"climb":[.5,2.1,1],"cycle":.86,"travel":.072,"style":"mag","case":[.0066,.058,"7c6a9a"],
		"mag":[Vector3(.116,.092,-.014),Vector3(.22,.42,.88),Vector3(-.12,-.88,.44),Vector3(.010,-.20,-.030)],"shot":"marksman","weight":1.4},
	C.RAIL:{"file":"rail","chart":Vector3(-.31,.06,1.26),"accent":"e8edf0","energy":"6fb0ff","core":"ffffff","deep":"2436ff","fx":RAIL,
		"hip":Vector3(.140,-.306,-.340),"turn":Vector3(.6,2.,-3.),"eye":.30,"zoom":34.,
		"left":[Vector3(.346,.1420,-.008),Vector3(.36,.16,.92),Vector3(.12,-.98,.10),"cradle"],
		"kick":[.115,13.,4.2,1.35],"climb":[.6,2.6,1],"cycle":.70,"travel":0.,"style":"mag","case":[],
		"mag":[Vector3(.110,.074,-.014),Vector3(.22,.42,.88),Vector3(-.12,-.88,.44),Vector3(0.,-.19,-.030)],"shot":"rail","weight":1.6},
	C.BURST:{"file":"burst","chart":Vector3(-.3,.02,.82),"accent":"e0a13a","energy":"54d8ff","core":"ffffff","deep":"ff5fa8","fx":IRIS,
		"hip":Vector3(.124,-.312,-.360),"turn":Vector3(.6,2.2,-3.),"eye":.275,"zoom":43.,
		"left":[Vector3(.172,.1570,-.008),Vector3(.40,.16,.90),Vector3(.12,-.98,.10),"cradle"],
		"kick":[.020,1.9,1.4,.20],"climb":[.16,.48,3],"cycle":.066,"travel":0.,"style":"mag","case":[.0048,.030,"c9a45a"],
		"mag":[Vector3(-.112,.052,-.014),Vector3(.22,.42,.88),Vector3(-.12,-.88,.44),Vector3(.006,-.22,-.040)],"handle":[Vector3(.196,.236,-.024),.050],"shot":"burst","weight":1.},
	C.BEAM:{"file":"beam","chart":Vector3(-.29,.06,.9),"accent":"d9b13c","energy":"3cff92","core":"edfff2","deep":"08a35a","fx":BEAM,
		"hip":Vector3(.132,-.300,-.375),"turn":Vector3(.6,2.2,-3.),"eye":.29,"zoom":44.,
		"left":[Vector3(.258,.1520,-.008),Vector3(.40,.16,.90),Vector3(.12,-.98,.10),"cradle"],
		"kick":[.006,.35,.5,.10],"climb":[.0,.0,1],"cycle":.05,"travel":0.,"style":"mag","case":[],
		"mag":[Vector3(.122,.114,-.014),Vector3(.22,.42,.88),Vector3(-.12,-.88,.44),Vector3(0.,-.19,-.030)],"shot":"beam","weight":1.2},
	C.KATANA:{"file":"tachi","chart":Vector3(0.,-9.,1.),"accent":"a3202c","energy":"ff3d4c","core":"fff0ea","deep":"8e0716","fx":CRIMSON,"weight":.9},
	C.KNIFE:{"file":"dagger","chart":Vector3(0.,-9.,1.),"accent":"2f7f80","energy":"7deaff","core":"f2feff","deep":"2a6cff","fx":FROST,"weight":.4},
	C.ECLIPSE:{"file":"eclipse","chart":Vector3(-.24,0.,1.46),"accent":"d29a34","energy":"ffc04a","core":"fffbe8","deep":"2f6bff","fx":DUSK,"weight":1.5},
	C.HAMMER:{"file":"hammer","chart":Vector3(-.5,-.14,1.52),"accent":"d2602c","energy":"58e6ff","core":"f4ffff","deep":"1f4bd8","fx":GRAVITY,"weight":2.},
	C.GLAIVE:{"file":"glaive","chart":Vector3(0.,-9.,1.),"accent":"2f7f80","energy":"8dffb0","core":"f6fff2","deep":"1a9a76","fx":WISP,"weight":1.1}}

const RIGHT:=[Vector3(-.006,.109,.0180),Vector3(.945,-.285,.16),Vector3(-.15,.05,.985),"trigger"]
const PALM:=Vector3(.064,-.0215,0.)

static var materials:={}
static var rigs:={}

static func gun(id:int)->bool:return C.ARMS.has(id) and C.ARMS[id][2]>0
static func hue(id:int,key:="energy")->Color:return Color(SPEC[id][key]) if SPEC.has(id) else Color("ff5a48")

## The finish shared by every copy of a weapon that is not in somebody's hands.
static func material(id:int,studio:=false)->ShaderMaterial:
	var key:=id*2+int(studio)
	if not materials.has(key):materials[key]=fresh(id,studio)
	return materials[key]

static func fresh(id:int,studio:=false)->ShaderMaterial:
	var s:Dictionary=SPEC[id]
	var m:=ShaderMaterial.new()
	m.shader=load("res://shaders/arsenal.gdshader")
	m.set_shader_parameter("digits",sheet("digits"))
	var marks:=sheet(s.file+"_marks")
	if marks:m.set_shader_parameter("marks",marks)
	var c:Vector3=s.chart
	m.set_shader_parameter("chart",Vector4(c.x,c.y,c.z,c.z*.25))
	for k in ["accent","energy","core"]:m.set_shader_parameter(k,Color(s[k]))
	m.set_shader_parameter("ammo",C.ARMS[id][2])
	m.set_shader_parameter("studio",studio)
	return m

## Stencils, numerals and icons, by the name of the picture they came from.
static func sheet(key:String)->Texture2D:return Sheets.get_meta("sheets").get(key)

static func mesh(id:int)->Mesh:return load("res://assets/arsenal/%s_whole.res"%SPEC[id].file)
static func scene(id:int)->PackedScene:return load("res://assets/arsenal/%s.scn"%SPEC[id].file)

## Wrist transform for a palm resting at a point.
static func grasp(g:Array)->Transform3D:
	var x:Vector3=g[1].normalized()
	var y:Vector3=(g[2]-x*x.dot(g[2])).normalized()
	var b:=Basis(x,y,x.cross(y))
	return Transform3D(b,g[0]-b*PALM)
