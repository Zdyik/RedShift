extends RefCounted
## Objects for the sacred terraces, hanging gardens and lantern festival.
const Forge = preload("res://scripts/relay_forge.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const GOLD := Color("e1ae58")
const BRONZE := Color("537770")
const INK := Color("243442")
const JADE := Color("54f9dd")
const FIRE := Color("ff993a")
const VIOLET := Color("b06aff")
var mat := ShaderMaterial.new()
var cache := {}
var f: Forge

func _init() -> void:
	mat.shader = preload("relics.gdshader")
	mat.set_shader_parameter("rock",preload("materials/mossy_rock_diff_1k.jpg"))
	mat.set_shader_parameter("rock_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))

func make(kind: String) -> MeshInstance3D:
	if not cache.has(kind):
		f = Forge.new()
		match kind:
			"herb","tea": _herb(kind=="herb")
			"ore": _crystals()
			"bed","grown": _bed(kind=="grown")
			"censer": _censer()
			"circle","aura","halo","sigil": _disc(kind)
			"chest": _chest()
			"tablet": _tablet()
			"island": _isle()
			"court": _court()
			"wish": _lantern()
		var mesh := f.mesh()
		mesh.surface_set_material(0,mat)
		cache[kind] = mesh
	var obj := MeshInstance3D.new()
	obj.mesh = cache[kind]
	if kind in ["aura","sigil","halo"]: obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj

func _herb(bloom: bool) -> void:
	for j in 5:
		var b := Basis(U,j*2.4)
		var base := b.z*(.16 if j else .0)
		var tip := base + U*(.58-.05*j) + b.z*.147
		f.paint(Color("317853"),.7)
		f.rod(base-U*.13,tip,.018,.007,6)
		for i in 4:
			var t := b*Basis(U, i*2.31)*Basis(X,-.43-.13*i)
			f.paint(Color("5eac6d").lightened(.08*i),.65,.05)
			f.ball(base.lerp(tip,.18+i*.17)+t.z*.11,Vector3(.065,.014,.14),7,3,t)
		if bloom:
			for i in 6:
				var leaf := Basis(U,TAU*i/6.)*Basis(X,-.66)
				f.paint(Color("5ceaba"),.34,.18,1.22)
				f.ball(tip+leaf.z*.066,Vector3(.037,.021,.089),6,3,leaf)
			f.paint(Color("fff3a0"),.31,.3,2.7)
			f.ball(tip+U*.054,Vector3.ONE*.044,8,4)
		else:
			f.paint(Color("efc17a"),.49,.19,.61)
			f.ball(tip,Vector3(.05,.055,.05),6,4)

func _crystals() -> void:
	for i in 8:
		var t := Basis(U,i*2.4)*Basis(X,.12+i*.105)
		var p := t.z*.23
		var y := .72-i*.055
		f.paint(Color("318898").lightened(i*.025),.25,.48,.38)
		f.rod(p-U*.15,p+t.y*y,.151,.092,6)
		f.paint(JADE,.30,.21,1.55)
		f.rod(p+t.y*y,p+t.y*(y+.18),.092,.0,6)
		f.paint(Color("495667"),.83,0,0,12)
		f.ball(p+t.z*.18,Vector3(.22,.17,.20),6,3,t)

func _bed(grown: bool) -> void:
	f.paint(Color("5f4331"),.87)
	f.bevel(U*.04,Vector3(2.35,.16,1.4))
	f.paint(Color("a46d3e"),.65)
	for side in [-1,1]:
		f.box(X*side*1.17+U*.14,Vector3(.08,.18,1.54))
		f.box(Z*side*.72+U*.14,Vector3(2.36,.18,.08))
	for i in 4:
		for j in 2:
			var base := Vector3((i-1.5)*.53,.13,(j-.5)*.6)
			for a in 5:
				var b := Basis(U,a*2.4+i)*Basis(X,-.85)
				f.paint(Color("70ab4c"),.74)
				f.ball(base+b.z*.105,Vector3(.065,.027,.151),6,3,b)
			if grown:
				f.paint(JADE,.41,.23,1.15)
				f.rod(base,base+U*.43,.018,.009,6)
				f.ball(base+U*.45,Vector3(.097,.132,.097),7,4)

func _censer() -> void:
	f.paint(BRONZE,.36,.74)
	f.turned(Vector3.ZERO,[Vector2(.24,.33),Vector2(.6,.46),Vector2(.74,.7),Vector2(.62,.96),Vector2(.54,1.01),Vector2(.6,1.16)],32)
	for i in 3:
		var t := Basis(U,i*TAU/3.)
		f.rod(t.z*.54,t.z*.39+U*.65,.077,.146,10)
		f.paint(GOLD,.38,.71)
		f.ball(t.z*.54+U*.065,Vector3(.114,.07,.154),12,6,t)
		f.paint(BRONZE,.36,.74)
	f.paint(GOLD,.32,.77)
	for h in [.45,.82,1.03,1.16]:
		f.ring(U*h,U,.69 if h==.82 else .59,.046,36)
	for i in 16:
		var a := Basis(U,i*TAU/16.)
		f.bevel(a.z*.732+U*.7,Vector3(.097,.12,.038),a*Basis(Z,PI/4))
	for side in [-1,1]:
		f.ring(X*side*.75+U*.99,Z,.215,.059)
		f.ring(X*side*.9+U*.76,X,.103,.025)
	f.paint(FIRE,.38,.31,4.3)
	f.rod(U*.99,U*1.11,.523,.527,32)
	for i in 11:
		var t := Basis(U,i*2.4)
		f.paint(FIRE.lerp(Color("fff191"),i*.065),.4,.2,3)
		f.rod(t.z*.32+U*1.08,t.z*.23+U*(1.26+.23*absf(sin(i))),.11,0.,6)

func _disc(kind: String) -> void:
	var aura := kind!="circle"
	if not aura:
		f.paint(INK,.62,.38)
		f.rod(-U*.07,U*.051,2.54,2.49,64)
		f.paint(BRONZE,.36,.45)
		f.rod(U*.05,U*.071,2.34,2.34,64)
	var u := U*.084
	var ink := JADE if kind not in ["halo","sigil"] else GOLD
	f.paint(ink,.3,.48,2.1 if aura else .86)
	for r in [1.35,1.46,2.25,2.42]: f.ring(u,U,r,.019,64,5)
	for j in 8:
		var t := Basis(U,j*PI*.25)
		f.paint(GOLD,.31,.63,1.4)
		for i in 3:
			var p := u + t.z*(1.67+i*.162)
			if j & (1<<i):
				f.box(p,Vector3(.66,.022,.078),t)
			else:
				for s in [-1,1]: f.box(p+t.x*.21*s,Vector3(.255,.022,.078),t)
		f.paint(ink,.41,.24,1.36)
		f.box(u+t.z*1.21,Vector3(1.03,.023,.039),t)
		var d := t*Basis(U,PI/8.)
		f.box(u+d.z*1.91,Vector3(.13,.028,.13),d*Basis(U,PI*.25))
		f.ring(u+t.z*.59,U,.51,.017,24,5)
	f.ring(u,U,.22,.019,24,5)

func _chest() -> void:
	f.paint(Color("743727"),.39,.28)
	f.bevel(U*.32,Vector3(1.22,.62,.77),Basis.IDENTITY,.052)
	f.rod(-X*.6+U*.64,X*.6+U*.64,.375,.375,14)
	f.paint(GOLD,.36,.65)
	for side in [-1,1]:
		f.ring(X*side*.43+U*.64,X,.382,.036,16)
		f.box(X*side*.43+U*.34,Vector3(.091,.62,.81))
	for y in [.1,.58]: f.box(U*y,Vector3(1.27,.046,.82))
	f.bevel(U*.52+Z*.43,Vector3(.21,.26,.085))
	f.paint(JADE,.25,.6,2.2)
	f.ball(U*.52+Z*.49,Vector3(.052,.062,.032))

func _tablet() -> void:
	f.paint(INK,.57,.28,0.,12)
	f.bevel(U*.13,Vector3(1.53,.26,.95),Basis.IDENTITY,.12)
	f.bevel(U*1.31,Vector3(1.05,2.22,.51),Basis.IDENTITY,.135)
	f.paint(GOLD,.36,.68)
	f.bevel(U*2.44,Vector3(1.26,.12,.7))
	f.bevel(U*.32,Vector3(1.23,.16,.66))
	f.paint(JADE,.25,.46,1.7)
	f.rod(U*2.5,U*3.1,.21,0.,6)
	for i in [-1,1]: f.rod(X*.44*i+U*.41+Z*.26,X*.44*i+U*2.29+Z*.26,.014,.014,6)

func _isle() -> void:
	f.paint(Color("596563"),.85,.06,0.,12)
	f.turned(Vector3.ZERO,[Vector2(0,-30),Vector2(6,-24),Vector2(15,-14),Vector2(19,-10),Vector2(23,-3.5),Vector2(24,-.3),Vector2(0,-.3)],28)
	for i in 39:
		var d := Basis(U,i*2.4)
		var r := 1.8+2.3*absf(sin(i*31.2))
		var deep := 8.+18.*pow(absf(cos(i*1.145)),2)
		var tip := d.z*(20.-r-.24*deep)-U*deep
		var lip := d.z*(21.3+sin(i*3.1))-U*2.9
		f.paint(Color("3e5258").lightened(.22*absf(cos(i))),.9,0,0.,12)
		f.rod(tip,lip,r*.35,r,7)
		f.paint(Color("35484a").lightened(.09*absf(sin(i))),.86,0,0.,12)
		f.rod(tip-U*r*1.8,tip+U*.6,.07,r*.46,6)
		f.paint(Color("344831").lightened(.085*absf(cos(i))),.76)
		f.ball(lip+U*1.69,Vector3(r,1.,r*.83),8,4)
		if i%3: continue
		var root := d.z*23.65-U*1.65
		for j in 6:
			var edge := root-U*(1.1+.23*sin(i*j))+d.x*.24*sin(i+j)
			f.paint(Color("466934").lightened(.105*sin(i+j)),.76)
			f.rod(root,edge,.073,.045,4)
			f.ball(root,Vector3(.39,.66,.41)*(1.-j*.1),5,3)
			root = edge
	f.paint(Color("658042"),.89,.0,.0,8)
	f.rod(-U*.39,U*.0,24.,23.9,56)
	f.paint(GOLD,.39,.71,.45)
	f.ring(-U*4.3,U,23.64,.12,72,6)
	f.ring(-U*5.1,U,23.58,.053,72,6)

func _court() -> void:
	for j in range(-7,23):
		for i in range(-2,3):
			f.paint(Color("91a79f").darkened(.15*absf(sin(i*9+j*4))),.63)
			f.box(Vector3(i*1.21,-.07,j),Vector3(1.194,.18,.987))
		for side in [-1,1]:
			f.paint(INK,.64,.12)
			f.box(Vector3(3.19*side,-.05,j),Vector3(.32,.19,.975))
			f.paint(GOLD,.31,.66,.42)
			f.box(Vector3(3.19*side,.05,j),Vector3(.043,.015,.95))
	for z in [7,13,17,21]:
		for side in [-1,1]:
			var p := Vector3(3.84*side,0,z)
			f.paint(BRONZE,.41,.58)
			f.turned(p,[Vector2(.54,0),Vector2(.53,.18),Vector2(.27,.25),Vector2(.16,1.1),Vector2(.46,1.19),Vector2(.46,1.29)],8)
			f.paint(JADE,.32,.14,2.3)
			f.rod(p+U*1.29,p+U*1.76,.31,.31,8)
			f.paint(INK,.35,.4)
			f.turned(p,[Vector2(.62,1.74),Vector2(.58,1.81),Vector2(.24,1.94),Vector2(.01,2.22)],8)
			f.paint(GOLD,.32,.67,.49)
			f.ring(p+U*1.782,U,.602,.025,16,4)
			for i in 8:
				var off := p+Basis(U,TAU*i/8.).z*.316
				f.rod(off+U*1.25,off+U*1.77,.021,.021,5)

func _lantern() -> void:
	f.paint(Color("ff9d4a"),.47,.15,2.55,16)
	f.turned(Vector3.ZERO,[Vector2(.23,0),Vector2(.38,.45),Vector2(.36,.77),Vector2(.29,.88),Vector2(.04,.89)],12)
	f.paint(GOLD,.43,.62,0.,16)
	for h in [0.,.79]: f.ring(U*h,U,.23 if h==0 else .36,.014,16)
	f.paint(FIRE,.31,.1,4.,16)
	f.ball(U*.08,Vector3(.08,.19,.08),7,5)
