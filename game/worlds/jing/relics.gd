extends RefCounted
## Objects for the sacred terraces, hanging gardens and lantern festival.
const Forge = preload("res://scripts/relay_forge.gd")
const Outcrop = preload("outcrop_mesh.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const GOLD := Color("e1ae58")
const BRONZE := Color("537770")
const INK := Color("243442")
const JADE := Color("54f9dd")
const FIRE := Color("ff993a")
const VIOLET := Color("b06aff")
const COURT_ROWS := [7.,13.,17.,21.]
const COURT_SIDE := 3.84
const COURT_WICK := 1.49
var mat := ShaderMaterial.new()
var cache := {}
var walls := {}
var wall_material: ShaderMaterial
var f: Forge

func _init() -> void:
	mat.shader = preload("relics.gdshader")
	mat.set_shader_parameter("rock",preload("materials/mossy_rock_diff_1k.jpg"))
	mat.set_shader_parameter("rock_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	mat.set_shader_parameter("glyphs",ImageTexture.create_from_image(preload("materials/lettering/marks.res")))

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
			"bench0","bench1","bench2": _outcrop(int(kind.right(1)))
			"court": _court()
			"wish": _lantern()
		var mesh := f.mesh()
		mesh.surface_set_material(0,mat)
		cache[kind] = mesh
	var obj := MeshInstance3D.new()
	obj.mesh = cache[kind]
	if walls.has(kind):
		var wall := MeshInstance3D.new()
		wall.name = "IslandStrata"
		wall.mesh = walls[kind]
		wall.lod_bias = .48
		wall.extra_cull_margin = 1.
		obj.add_child(wall)
	if kind in ["aura","sigil","halo"]: obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind=="wish": obj.extra_cull_margin = 5.
	return obj

func _herb(bloom: bool) -> void:
	if bloom and mat.get_shader_parameter("photo")==true:
		_orchid()
		return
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

func _orchid() -> void:
	for j in 5:
		var d := Basis(U,j*2.4).z
		var foot := d*(.09 if j else 0.)-U*.07
		var bend := foot+U*(.34-.026*j)+d*.053
		var tip := bend+U*(.26-.029*j)+d*(.093+.044*sin(j*4.))
		f.paint(Color("4d633a"),.75)
		f.rod(foot,bend,.009,.006,5,false)
		f.rod(bend,tip,.006,.004,5,false)
		for k in 4:
			var ray := Basis(U,j*2.4+k*2.16).z
			var length_m := .21+.054*cos(j+k)
			var stem := foot.lerp(bend,.41+.17*k)
			_lamina(stem,ray*length_m+U*(.067+.059*sin(k*3.4+j)),.035+.009*cos(k),false)
		for k in 7:
			var ray := Basis(U,j*1.79+k*TAU/7.).z
			var rise := .035+.026*cos(k*2.68+j)
			_lamina(tip,ray*(.091+.016*sin(k*2.17)) + U*rise,.032+.008*cos(j*2.+k),true)
		f.paint(Color("d9bc72"),.55,.0,.33)
		f.ball(tip+U*.017,Vector3(.019,.022,.019),7,4)

# Creased leaves and cupped petals share a central rib. Preserve longitudinal
# coordinates in UV to shade the thin edges separately from the throat.
func _lamina(base: Vector3, axis: Vector3, width: float, petal: bool) -> void:
	var side := U.cross(axis).normalized()
	var normal := axis.cross(side).normalized()
	var shade := Color("376883") if petal else Color("394629")
	var light := Color("a4cfbe") if petal else Color("85904a")
	for j in 5:
		var t := j*.25
		var arc := sin(t*PI)
		var centre := base+axis*t+U*(.024 if petal else .064)*arc
		var span := width*(.029+arc*(.65+.93*t if petal else 1.))
		f.paint(shade.lerp(light,t*t),.52 if petal else .69,0.,.188 if petal else 0.,21 if petal else 20)
		for k in 3:
			var x := k-1.
			var pos := centre+span*(side*x+U*x*x*(.44 if petal else .22))
			var n := normal-side*x*.48+axis.normalized()*(t-.5)
			var v := f._pos.size()
			if j<4 and k<2:
				f._idx.append_array(PackedInt32Array([v,v+3,v+1,v+1,v+3,v+4]))
			f._v(pos,n,Vector2(x,t),Vector2.ZERO)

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
	var photo: bool = mat.get_shader_parameter("photo")==true
	f.paint(FIRE,.38,.31,4.3,19 if photo else 0)
	f.rod(U*.99,U*1.11,.523,.527,32)
	for i in 11:
		var t := Basis(U,i*2.4)
		if photo:
			_flame(i,t)
			continue
		f.paint(FIRE.lerp(Color("fff191"),i*.065),.4,.2,3)
		f.rod(t.z*.32+U*1.08,t.z*.23+U*(1.26+.23*absf(sin(i))),.11,0.,6)

func _flame(i: int, b: Basis) -> void:
	# Rooted in the coal bed. UV.y measures lift and UV2.x separates the
	# motion of neighbouring tongues without breaking their shared seams.
	f.paint(FIRE,.64,.0,3.,18)
	var height := .18+.23*absf(sin(i))
	var profile := PackedFloat32Array([.064,.098,.072,.044,.021,.0])
	for j in 6:
		var t := j*.2
		var axis := b.z*(.32-.09*t)+U*(1.08+height*t)+b.x*(.041*sin(t*3.1+i*2.)*t)
		for k in 8:
			var u := k/7.
			var n := b*Vector3(cos(u*TAU),0.,sin(u*TAU))
			var v := f._pos.size()
			if j<5 and k<7:
				f._idx.append_array(PackedInt32Array([v,v+1,v+8]))
				if j<4: f._idx.append_array(PackedInt32Array([v+1,v+9,v+8]))
			f._v(axis+n*profile[j],n,Vector2(u,t),Vector2(i,0))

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
	f.paint(INK,.57,.08,0.,13)
	f.bevel(U*.13,Vector3(1.53,.26,.95),Basis.IDENTITY,.12)
	f.bevel(U*1.31,Vector3(1.05,2.22,.51),Basis.IDENTITY,.135)
	f.paint(GOLD,.36,.68,0.,14)
	f.bevel(U*2.44,Vector3(1.26,.12,.7))
	f.bevel(U*.32,Vector3(1.23,.16,.66))
	f.paint(BRONZE,.46,.58,0.,14)
	f.bevel(U*2.375,Vector3(1.13,.04,.58),Basis.IDENTITY,.012)
	f.bevel(U*.414,Vector3(1.11,.035,.57),Basis.IDENTITY,.012)
	f.paint(JADE,.25,.46,1.7)
	f.rod(U*2.5,U*3.1,.21,0.,6)
	# Both bronze keys are bedded into the flat face, inside the chamfer.
	f.paint(GOLD,.43,.48,0.,14)
	for i: int in [-1,1]:
		var v := X*.358*i+Z*.253
		f.rod(v+U*.43,v+U*2.36,.006,.006,8)
		for h in [.56,2.23]:
			f.ball(v+U*h,Vector3(.013,.022,.009),8,4)

func _face(a: Vector3,b: Vector3,c: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var k := f._pos.size()
	for v: Vector3 in [a,b,c]:
		f._v(v,normal,Vector2(v.x,v.z),Vector2.ONE)
	f._idx.append_array(PackedInt32Array([k,k+1,k+2]))

# Successive ledges retreat along a dipping fault. Only the horizontal
# crown has to coincide with the walkable radius of the landing cylinder.
func _outcrop(form: int) -> void:
	const N := 56
	var ledges := [Vector2(23.92,0),Vector2(24.16,.39),Vector2(24.,2.4),
		Vector2(20.7,4.8),Vector2(21.4,5.4),Vector2(19.6,9.1),Vector2(15.7,10.7),
		Vector2(15.1,13.8),Vector2(11.,16.9),Vector2(11.8,17.4),
		Vector2(9.1,21.),Vector2(6.2,22.3),Vector2(5.1,25.)]
	var seed_angle := 1.27+form*2.45
	var drift := Basis(U,seed_angle).x
	var rows: Array[PackedVector3Array] = []
	var height: float = [1.05,.69,1.21][form]
	for j in ledges.size():
		var ring: Array[Vector3] = []
		var level: Vector2 = ledges[j]
		var depth := level.y*height
		var exposed := smoothstep(.0,3.,depth)
		for i in N:
			var phi := i*TAU/N
			var d := Vector3(cos(phi),0.,sin(phi))
			var cleft := sin(phi*3.+seed_angle)+.57*cos(phi*7.-form)+.34*sin(phi*16.+form)
			var fracture := .62*sin(phi*23.+j*1.24)+.61*cos(phi*11.+depth*.25)
			var lip := level.x+exposed*(2.23*cleft+fracture)
			if j==1: lip += maxf(.0,cleft+.37)*1.14
			var dip := .163*d.dot(drift)+.064*cos(phi*4.+form)
			var y := -depth*(1.+dip)-exposed*.18*fracture
			ring.append(d*lip+U*y+drift*depth*.292)
		rows.append(PackedVector3Array(ring))
		if j==0:
			f.paint(Color("687149"),.91,0.,0.,8)
			for i in N: _face(Vector3.ZERO,ring[i],ring[(i+1)%N])
	# Share one side mesh per form. Its two end loops coincide with the
	# undisplaced cap and tip, including after the island is rotated/scaled.
	var side := Outcrop.new()
	side.loft(rows,4,.94,true)
	if not wall_material: wall_material = Outcrop.finish()
	walls["bench%d"%form] = side.mesh(wall_material)
	var centre := drift*8.*height-U*25.9*height
	f.paint(Color("65615a"),.91,0.,0.,12)
	for i in N: _face(centre,rows[-1][(i+1)%N],rows[-1][i])
	# Roots emerge on the windward side of each joint in the cap.
	var rng := RandomNumberGenerator.new()
	rng.seed = 482+form
	for i in 22:
		var b := Basis(U,rng.randf_range(0.,TAU))
		var root := b.z*22.94-U*.14
		var steps := rng.randi_range(4,10)
		for n in steps:
			var v := root+b.z*(1.58 if n==0 else .074)+b.x*rng.randf_range(-.38,.38)-U*rng.randf_range(.51,1.18)
			var gauge := .17*(1.-float(n)/steps)
			f.paint(Color("413324"),.94)
			f.rod(root,v,gauge,gauge*.81,5,false)
			if n<steps-2 and rng.randf()<.68:
				f.paint(Color("42502a").lightened(.083*rng.randf()),.94,0.,0.,8)
				f.ball(v,Vector3(.38,.85,.34)*(.56+rng.randf()*.91),6,4,b)
			root = v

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
			f.paint(Color("91a79f").darkened(.15*absf(sin(i*9+j*4))),.63,0.,0.,25)
			f.box(Vector3(i*1.21,-.07,j),Vector3(1.194,.18,.987))
		for side in [-1,1]:
			f.paint(INK,.64,.12)
			f.box(Vector3(3.19*side,-.05,j),Vector3(.32,.19,.975))
			f.paint(GOLD,.31,.66,.42)
			f.box(Vector3(3.19*side,.05,j),Vector3(.043,.015,.95))
	for z:float in COURT_ROWS:
		for side:float in [-1.,1.]:
			_court_lamp(Vector3(COURT_SIDE*side,0,z))

# The porch lamps share one indexed surface with the paving. Kinds 22–25
# keep the stone, cast metal, translucent screen and flagstones separate.
func _court_lamp(p:Vector3) -> void:
	f.paint(Color("7d817a"),.82,0.,0.,22)
	f.turned(p,[Vector2(.52,-.06),Vector2(.52,.115),Vector2(.49,.143),
		Vector2(.37,.155),Vector2(.358,.208),Vector2(.292,.238),
		Vector2(.257,.282),Vector2(.213,.33),Vector2(.166,1.038),
		Vector2(.186,1.093),Vector2(.323,1.135),Vector2(.345,1.17)],8)
	f.paint(BRONZE,.42,.64,0.,23)
	f.turned(p,[Vector2(.29,1.155),Vector2(.41,1.18),Vector2(.455,1.228),
		Vector2(.45,1.258),Vector2(.346,1.27),Vector2(.336,1.309),Vector2(.001,1.31)],8)
	f.paint(Color("324943"),.4,.65,0.,23)
	f.turned(p,[Vector2(.001,1.726),Vector2(.32,1.726),Vector2(.581,1.765),
		Vector2(.59,1.79),Vector2(.41,1.818),Vector2(.236,1.897),
		Vector2(.128,1.978),Vector2(.082,2.045)],8)
	f.paint(Color("bd9052"),.36,.73,0.,23)
	for h:float in [.299,1.087,1.242,1.781]:
		var r:=.448 if h>1.2 else (.239 if h<1. else .185)
		f.ring(p+U*h,U,.586 if h>1.7 else r,.011,8,5)
	f.turned(p,[Vector2(.096,2.03),Vector2(.096,2.067),Vector2(.06,2.096),
		Vector2(.082,2.145),Vector2(.054,2.194),Vector2(.001,2.256)],12)
	for i in 8:
		var angle:=TAU*i/8.
		var v:=Basis(U,angle).z
		var side:=Basis(U,angle+PI/8.)
		# A recessed diffuser is held in the rebate behind each pair of ribs.
		f.paint(JADE,.64,0.,0.,24)
		f.box(p+U*1.518+side.z*.275,Vector3(.231,.428,.009),side)
		f.paint(Color("845937"),.43,.69,0.,23)
		f.rod(p+U*1.261+v*.303,p+U*1.765+v*.303,.021,.018,8)
		for h:float in [1.338,1.689]:
			f.box(p+U*h+side.z*.286,Vector3(.235,.012,.014),side)
		# Folded seams shed water beyond the lamp's lip.
		f.rod(p+U*1.788+v*.581,p+U*1.825+v*.41,.013,.012,5)
		f.rod(p+U*1.825+v*.41,p+U*1.902+v*.236,.012,.009,5)
		f.rod(p+U*1.902+v*.236,p+U*2.046+v*.081,.009,.008,5)

func _lantern() -> void:
	f.paint(Color("ff9d4a"),.47,.15,2.55,16)
	f.turned(Vector3.ZERO,[Vector2(.23,0),Vector2(.38,.45),Vector2(.36,.77),Vector2(.29,.88),Vector2(.04,.89)],12)
	f.paint(GOLD,.43,.62,0.,16)
	for h in [0.,.79]: f.ring(U*h,U,.23 if h==0 else .36,.014,16)
	f.paint(FIRE,.31,.1,4.,16)
	f.ball(U*.08,Vector3(.08,.19,.08),7,5)
