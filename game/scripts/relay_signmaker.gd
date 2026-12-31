extends RefCounted
## The original sign shop in Dock 3 bent each gas run by hand. Modern
## replacement fronts use routed letters, retaining the old hardware.
const F = preload("res://scripts/relay_forge.gd")
const W = preload("res://scripts/relay_works.gd")
const Type = preload("res://scripts/vesper/typecase.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("39424b")
const PRIMER := Color("84482d")
const RUBBER := Color("161b20")
const NICKEL := Color("9b998a")
const ROSE := Color("ff567d")
const Bender=preload("res://scripts/sign_bender.gd")

# Centre lines, in metres, in the plane of the lettering. Separate runs
# terminate in opaque rubber boots and share the same rear cable tray.
const BENDS := {
	"T":[[Vector2(-.36,.55),Vector2(.36,.55)],[Vector2(0,.47),Vector2(0,-.55)]],
	"H":[[Vector2(-.33,.55),Vector2(-.33,-.55)],[Vector2(.33,.55),Vector2(.33,-.55)],[Vector2(-.25,0),Vector2(.25,0)]],
	"E":[[Vector2(.32,-.55),Vector2(-.32,-.55),Vector2(-.32,.55),Vector2(.32,.55)],[Vector2(-.24,0),Vector2(.21,0)]],
	"L":[[Vector2(-.27,.55),Vector2(-.27,-.55),Vector2(.34,-.55)]],
	"A":[[Vector2(-.37,-.55),Vector2(-.04,.55),Vector2(.04,.55),Vector2(.37,-.55)],[Vector2(-.166,-.145),Vector2(.166,-.145)]],
	"S":[[Vector2(.33,.54),Vector2(-.18,.54),Vector2(-.33,.41),Vector2(-.33,.225),Vector2(-.24,.105),Vector2(.236,-.088),Vector2(.33,-.19),Vector2(.33,-.4),Vector2(.18,-.55),Vector2(-.34,-.55)]],
	"I":[[Vector2(0,.55),Vector2(0,-.55)]],
	"G":[[Vector2(.32,.41),Vector2(.18,.55),Vector2(-.16,.55),Vector2(-.34,.37),Vector2(-.34,-.36),Vector2(-.17,-.55),Vector2(.33,-.55),Vector2(.33,-.028),Vector2(.036,-.028)]],
}

static func last_light(parent: Node3D, centre: Vector3) -> void:
	var base := Node3D.new()
	base.name="LastLightMarquee"
	base.transform=Transform3D(Basis(Y,PI*.5),centre)
	parent.add_child(base)
	var f := F.new()
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Open backed, including the rear feet and triangular roof braces.
	f.paint(IRON,.47,.62)
	for y: float in [-.742,.742]:
		f.box(Vector3(0,y,-.112),Vector3(13.38,.096,.091))
		f.box(Vector3(0,y+.039,-.157),Vector3(13.38,.022,.192))
	for i in 27:
		f.box(Vector3((i-13)*.51,0,-.136),Vector3(.032,1.44,.042))
	for i in 7:
		f.rod(Vector3(-6.61,(i-3)*.178,-.088),Vector3(6.61,(i-3)*.178,-.088),.015,-1.,5,false)
	for x: float in [-6.58,-3.25,0.,3.25,6.58]:
		f.paint(IRON,.51,.57)
		f.box(Vector3(x,-.09,-.218),Vector3(.107,1.68,.112))
		f.rod(Vector3(x,.53,-.251),Vector3(x,-.86,-1.27),.047,-1.,6)
		f.paint(PRIMER,.54,.44)
		f.box(Vector3(x,-.872,-.748),Vector3(.224,.064,1.29))
		f.paint(NICKEL,.38,.63)
		for y: float in [-.74,.74]:
			f.rod(Vector3(x,y,-.089),Vector3(x,y,-.041),.034,-1.,6)
	var cursor := -6.27
	var order := 0
	for ch in "THE LAST LIGHT":
		if ch==" ":
			cursor+=.57
			continue
		for line: Array in BENDS[ch]:
			Bender.bend(glass,f,cursor+.475,line,float(order))
			order+=1
		cursor+=.95
	for side: float in [-1.,1.]:
		transformer(f,Vector3(side*6.34,-.53,-.135),side)
		f.paint(RUBBER,.69)
		f.pipe([Vector3(side*6.22,-.59,.014),Vector3(side*6.05,-.741,.016),
			Vector3(side*5.82,-.77,.026),Vector3(side*5.53,-.614,.038),
			Vector3(side*5.48,-.44,-.14)],.024,5)
	var contacts := []
	for x:float in [-4.,0.,4.]:
		contacts.append([Vector3(x-1.96,.046,.107),Vector3(x+1.96,.046,.107),.28,1.98,ROSE,2.46])
	f.place(base,"PorcelainSockets",Mats.tubes(W.lit([]),contacts),166.,true)
	var gas := ShaderMaterial.new()
	gas.shader=preload("res://shaders/relay_bent_glass.gdshader")
	var sleeve := StandardMaterial3D.new()
	sleeve.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	sleeve.albedo_color=Color(.84,.65,.71,.16)
	sleeve.grow=true
	sleeve.grow_amount=.014
	sleeve.roughness=.14
	sleeve.clearcoat_enabled=true
	sleeve.clearcoat=.83
	sleeve.clearcoat_roughness=.12
	sleeve.rim_enabled=true
	sleeve.rim=.44
	gas.next_pass=sleeve
	glass.index()
	var tubes := Kit.mi(base,glass.commit(),gas)
	tubes.name="RoseGlass"
	tubes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tubes.visibility_range_end=166.
	preload("res://scripts/sign_ballast.gd").mount(base,Vector3(3.37,-.46,.06),1754,tubes)

static func customs(parent: Node3D, origin: Vector3) -> void:
	# The counter is 6.2 m wide. Use its two ends as the mast footings.
	var f:=F.new()
	f.paint(IRON,.44,.57)
	f.bevel(Vector3(0,0,-.19),Vector3(10.26,1.27,.38),Basis.IDENTITY,.043)
	for s:float in [-1.,1.]:
		var mast:=Vector3(s*2.82,-4.,-.41)
		f.paint(NICKEL,.38,.65)
		f.box(mast+Y*1.99,Vector3(.136,4.,.158))
		f.box(mast+Y*.026,Vector3(.33,.069,.37))
		f.box(Vector3(0,s*.586,.006),Vector3(10.17,.036,.04))
		f.rod(mast+Y*3.01,mast+Y*3.71+X*(s*1.672),.05,-1.,7)
		f.paint(RUBBER,.62)
		f.rod(mast+X*s*.106,mast+X*s*.106+Y*3.69,.029,-1.,6)
		f.paint(NICKEL,.43,.56)
		for h in 4:
			f.box(mast+Y*(h*.75+.56)+X*s*.051,Vector3(.224,.049,.183))
		f.paint(IRON,.47,.61)
		f.box(Vector3(s*4.83,0,.017),Vector3(.16,1.08,.057))
		f.paint(NICKEL,.38,.64)
		for y:float in [-.429,.429]:
			f.rod(Vector3(s*4.83,y,.041),Vector3(s*4.83,y,.068),.039,-1.,6)
	f.place(parent,"CustomsHeader",W.lit([]),151.,true).position=origin
	Type.raised(parent,"CUSTOMS · DECLARATIONS",Kit.Type.DIN,origin,0.,Vector2(9.02,.687),.071,
		Color(.85,.92,1.),.93,false,151.)

static func transformer(f: F, at: Vector3, side: float) -> void:
	f.paint(IRON,.55,.49)
	f.box(at,Vector3(.355,.328,.186))
	f.paint(PRIMER,.51,.54)
	f.box(at+Z*.094,Vector3(.327,.308,.024))
	f.paint(RUBBER,.71)
	for i in 5:
		f.box(at+Vector3(0,.099-i*.034,.11),Vector3(.236,.012,.013))
	f.rod(at+Vector3(-side*.099,-.142,.038),at+Vector3(-side*.099,-.206,.038),.036,.031,6)

# All four cases share the same mesh draw. Fire protection leaves exposed
# wiring on the cable tray above the canvas, never in the clearance below.
static func stall(f: F, parent: Node3D, at: Vector3, words: String, tint: Color, variant: int) -> void:
	f.at=Transform3D(Basis(Y,-PI*.5),at)
	var cover := [Color("513b2a"),Color("482b2a"),Color("253948"),Color("243d39")]
	f.paint(IRON,.49,.64)
	for s: float in [-1.,1.]:
		f.box(Vector3(s*2.35,-.17,-.24),Vector3(.091,1.11,.102))
		f.box(Vector3(s*2.35,-.476,-.43),Vector3(.176,.055,.51),Basis(X,-.21))
		f.rod(Vector3(s*2.35,.238,-.238),Vector3(s*2.35,-.529,-.70),.023,-1.,6)
		f.box(Vector3(0,s*.409,-.049),Vector3(6.22,.042,.201))
		f.box(Vector3(s*3.093,0,-.049),Vector3(.043,.804,.201))
	f.paint(cover[variant],.57,.40)
	f.bevel(Vector3(0,0,-.089),Vector3(6.163,.779,.178),Basis.IDENTITY,.017)
	f.paint(NICKEL,.36,.68)
	for s: float in [-1.,1.]:
		for y: float in [-.313,.313]:
			f.rod(Vector3(s*2.968,y,-.013),Vector3(s*2.968,y,.026),.028,-1.,6)
	var side:=1. if variant%2==0 else -1.
	transformer(f,Vector3(3.376*side,-.17,-.135),side)
	f.paint(IRON,.43,.58)
	f.box(Vector3(side*3.21,-.31,-.201),Vector3(.54,.069,.075))
	f.paint(RUBBER,.68)
	f.pipe([Vector3(side*3.277,-.37,-.1),Vector3(side*3.16,-.523,-.05),Vector3(side*3.037,-.49,.045),
		Vector3(side*2.886,-.329,.072),Vector3(side*2.856,-.233,-.031)],.019,5)
	var font:=Type.Fonts.shop(words)
	Type.raised(parent,Type.Fonts.wordmark(words,font),font,at,-PI*.5,Vector2(5.47,.491),.079,tint,1.31 if variant==2 else 1.09,false,118.)
