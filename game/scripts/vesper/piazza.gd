extends RefCounted
## Activity on the approaches to the six main squares. Maintain the twelve
## metre axial walk, the inner and outer promenades, and the lily footings.
const F = preload("res://scripts/relay_forge.gd")
const Arbor = preload("rain_arbor.gd")
const Bed = preload("rain_bed.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Stock = preload("res://scripts/vesper/street_stock.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const FLOOR := Plan.CENTRE+Y*.12
const IRON := Color("29303b")
const RUBBER := Color("11141c")
const GOLD := Color("b47a44")
const STEEL := Color("788791")
const CREAM := Color("eddfc1")
const WARM := Color("ffc77d")
const VERMILION := Color("e34c27")
const PAINT := [Color("a43122"),Color("bd6524"),Color("cad9de"),Color("6e385a"),Color("2b6661"),Color("86432b")]

const TALL := [1.,.62,.86,.88,.91,1.28]
# The fourth approach or one of the two middle ones is left open.
const STAND_PRINTS := {0:[8,-1,9,20],3:[16,-1,15,27],5:[30,20,23,-1]}
const TERMINAL_PRINTS := [8,18,14,22,5,21,16,19,11]
var stock := {}
var nursery: ArrayMesh
var nursery_skin: ShaderMaterial
const TRAY := Vector3(.751,1.,.455)
const WORK_LIGHT := Vector3(-.787,1.118,.649)


static func fin(code: int, district: int, slot: int) -> int:
	# Twelve outer pylons and four inner flags share one rotation.
	return (code+district*7+slot*11) & 31

func build(b, id: int, signs: ShaderMaterial, beds: Array, code: int) -> void:
	if not stock.has(id): stock[id] = _equipment(id)
	var stands := []
	var pits := []
	var arches := []
	var foliage := []
	var side: float = [-1.,1.,1.,-1.,-1.,1.][id]
	var offset: float = [32.55,33.8,36.8,32.55,35.7,32.4][id]
	var tint: Color = Plan.INK[id]
	for i in 4:
		var turn := Basis(Y,PI*.5*i)
		var hand := side if i in [0,3] else -side
		var near := FLOOR+turn*Vector3(hand*(8.64+.32*(i%2)),0.,offset)
		var tree := FLOOR+turn*Vector3(-hand*8.24,0.,36.98+(i%2)*.92)
		var sign_at := FLOOR+turn*Vector3(hand*7.59,0.,44.5)
		# The station canopy is always on the opposite side of its open bed.
		var bed: Vector3 = beds[i]
		if i!=2 or id==4:
			foliage.append(Transform3D(turn*Basis(Y,1.49*i+.3).scaled(Vector3.ONE*float(TALL[id])*.91),bed+turn.x*2.49))
		if id==4 or i in [0,2]:
			pits.append(Transform3D(turn,tree))
			# Keep foliage clear of the collectors and the outer awning.
			var size := float(TALL[id])*(1.12 if i==0 else .84)
			var spread := minf(size,.53 if id==4 else .75)
			var crown := Basis(Y,1.07*i+1.2).scaled_local(Vector3(spread,size,spread))
			foliage.append(Transform3D(turn*crown,tree+Y*.64))
			b.solid(tree+Y*.32,Vector3(1.91,.64,1.91))
			b.solid(tree+Y*1.78,Vector3(.67,2.61,.67))
			if b.ground: b.ground.disc(tree,.99)
		# Leave one approach without retail or machinery. The other three
		# approaches face the arrivals and alternate sides of the axis.
		if i==(id%3+1): continue
		stands.append(Transform3D(turn,near))
		if id==2:
			for j in 3:
				var panel := near+turn*Vector3((j-1)*1.068,1.54,.529)
				# Portrait transfers, each kept at its native aspect on a dark return.
				b.box(panel,Vector3(.99,1.67,.041),IRON,null,PI*.5*i)
				var print_id: int = TERMINAL_PRINTS[j+3*i]
				b.box(panel+turn.z*.028,Vector3(.814,1.628,.024),Color(tint,(96.5+print_id)/128.),signs,PI*.5*i)
		if id in [0,3,5]:
			var page: float = STAND_PRINTS[id][i]+.5
			var fascia := .835 if id==3 else 1.054
			b.box(near+turn*Vector3(0,2.38,fascia),Vector3(2.19,.53,.064),Color(WARM if id!=3 else tint,page/128.),signs,PI*.5*i)
		var extent := Vector3(3.23,2.72 if id!=4 else .81,1.35)
		if i%2: extent = Vector3(extent.z,extent.y,extent.x)
		b.solid(near+Y*extent.y*.5,extent)
		if b.ground:
			var plate := Vector3(3.03,.3,1.21)
			if id==1: plate = Vector3(3.14,.456,1.32)
			elif id==2: plate = Vector3(3.25,.286,1.24)
			elif id==4: plate = Vector3(3.31,.784,1.396)
			b.ground.put(near,(turn*plate).abs())
			if id in [0,3,5]:
				b.ground.runoff(Transform3D(turn,near),Vector2(1.61,.68),Batch.GroundContacts.BOOTH)
		if i==0 or id in [0,3,5]:
			arches.append(Transform3D(turn,sign_at))
			b.solid(sign_at+Y*2.56,Vector3(.36,5.12,.36))
			if b.ground: b.ground.disc(sign_at,.236)
			var flag := sign_at+Y*3.4
			b.solid(flag,Vector3(.17,3.91,1.15) if i%2 else Vector3(1.15,3.91,.17))
			b.box(flag,Vector3(1.03,3.76,.151),Color(tint,(32.5+fin(code,id,12+i))/128.),signs,PI*.5*i)
		if i==0:
			# On the terminals the source is the low, recessed light bar.
			var lamp_at := Vector3(0.,.52,1.12) if id==2 else Vector3(.37,1.86,.92)
			# Align the serving light with the existing strip below the eave.
			if id in [0,5]: lamp_at=Vector3(.18,2.33,.663)
			if id==4: lamp_at=WORK_LIGHT
			var light := Kit.omni(b.root,near+turn*lamp_at,WARM if id in [0,1,4,5] else tint,
					.255 if id==4 else 3.35,3.4 if id==4 else 6.)
			light.light_specular = 0. if id==2 else (.115 if id in [0,5] else .24)
			light.light_size = .52
			light.light_volumetric_fog_energy = .18
			light.distance_fade_enabled = true
			light.distance_fade_begin = 38.
			light.distance_fade_length = 12.
	var pieces: Array = stock[id]
	if id in [0,5]:
		b.root.set_meta("kitchen_poses",stands)
		b.root.add_to_group("vesper_kitchens")
		var vapor := []
		var seeds := []
		for cart: Transform3D in stands:
			for j in (3 if id==0 else 1):
				var p := Vector3(-.24+(j-1)*.592,1.393,-.056) if id==0 else Vector3(.82,1.246,.224)
				vapor.append(cart*Transform3D(Basis.IDENTITY,p))
				seeds.append(Color(fposmod(cart.origin.x*.31+j*.337,1.),.66,0,0))
		var plume := QuadMesh.new()
		plume.size = Vector2(.59,1.23) if id==0 else Vector2(.36,.71)
		plume.center_offset = Y*plume.size.y*.5
		var heat := Mats.sm("relay_steam",{"tint":Color("ffead9"),"power":.26})
		F.many(b.root,"Simmering",plume,heat,vapor,seeds,36.,false,1.2,42.)
	F.many(b.root,"Market booths",pieces[0],Avenue.finish,stands,[],342.,true,0.,290.)
	if id==4:
		# The small demonstration trays have a different footprint from the
		# long beds. Keep the metal in the civic batch and plant in real metres.
		if not nursery:
			nursery=_plant_tray()
			nursery_skin=Bed.finish()
		var trays := []
		var climate := []
		for i in stands.size():
			var frame:Transform3D=stands[i]
			var height:float=[1.,.85,1.13][i]
			var planting:=Basis(Y,PI*(i%2)).scaled_local(Vector3(1.,height,1.))
			trays.append(frame*Transform3D(planting,Y*.798))
			climate.append(Color(.56+.12*i,.83-.09*i,.27*i,.5))
		F.many(b.root,"Nursery lilies",nursery,nursery_skin,trays,climate,86.,true,.17,38.)
	F.many(b.root,"Tree grates",pieces[1],Avenue.finish,pits,[],342.,true,0.,290.)
	F.many(b.root,"District blades",pieces[2],Avenue.finish,arches,[],342.,true,0.,290.)
	Arbor.stand(b.root,id,foliage,code)

func _equipment(id: int) -> Array:
	var f := F.new()
	var tint: Color = Plan.INK[id]
	match id:
		0,5: _stall(f,id)
		1: _pumps(f)
		2: _terminals(f,tint)
		3: _sound(f,tint)
		4: _nursery(f)
	var stand := Batch.near_mesh(f)
	f = F.new()
	f.paint(IRON,.49,.35)
	f.rod(Vector3.ZERO,Y*.57,.99,1.1,24)
	f.paint(GOLD,.34,.61)
	f.ring(Y*.55,Y,1.1,.044,24,5)
	f.paint(tint,.3,.11,1.14)
	f.ring(Y*.21,Y,1.04,.021,24,5)
	f.paint(Color("3a3127"),.91)
	f.rod(Y*.56,Y*.64,.95,-1.,20)
	for i in 26:
		var a := Basis(Y,i*TAU/26.)
		f.paint(Color("a76946").darkened(.063*(i%4)),.56,.08)
		f.box(a.z*1.084+Y*.619,Vector3(.235,.112,.42),a)
	var pit := Batch.near_mesh(f)
	f = F.new()
	f.paint(IRON,.35,.63)
	f.rod(Vector3.ZERO,Y*5.52,.165,.099,12)
	f.rod(Vector3.ZERO,Y*.47,.236,.198,12)
	f.bevel(Y*3.4,Vector3(1.15,3.91,.134),Basis.IDENTITY,.031)
	for h in [.41,1.35,5.35]:
		f.paint(GOLD,.3,.71)
		f.rod(Y*h,Y*(h+.11),.192,-1.,12)
	for s: float in [-1.,1.]:
		f.paint(tint,.36,.24,1.64)
		f.box(Y*3.4+X*(.558*s),Vector3(.021,3.78,.161))
	f.paint(WARM,.29,.27,1.42)
	f.rod(Y*.46,Y*.495,.205,-1.,12)
	return [stand,pit,Batch.near_mesh(f)]

func _base(f: F, id: int) -> void:
	# A broad plinth with a flush lower gasket, instead of a bevel
	# undercutting the load-bearing corners above the wet pavement.
	f.paint(Color("242529"),.71)
	f.bevel(Y*.015,Vector3(3.03,.032,1.21),Basis.IDENTITY,.005)
	f.paint(IRON,.5,.31,0.,31)
	f.bevel(Y*.103,Vector3(3.021,.15,1.202),Basis.IDENTITY,.011)
	f.paint(STEEL,.32,.59,0.,31)
	f.bevel(Y*.166,Vector3(3.091,.034,1.259),Basis.IDENTITY,.008)
	f.paint(PAINT[id],.47,.16,0.,31)
	f.bevel(Y*.59,Vector3(3.19,.83,1.31),Basis.IDENTITY,.058)
	for s: float in [-1.,1.]:
		for j in 19:
			f.paint(GOLD.darkened(.069*(j%3)),.52,.33,0.,31)
			f.bevel(Vector3((j-9)*.161,.575,s*.668),Vector3(.047,.704,.039),Basis.IDENTITY,.006)
		f.paint(WARM,.39,.22,1.26)
		f.box(Vector3(0,.96,.688*s),Vector3(3.09,.025,.027))
	# Foundry 26 and 27 correspond to the two fitted appliance layouts.
	f.paint(STEEL,.38,.61,0.,26 if id==0 else (27 if id==5 else 0))
	f.soft_box(Y*1.027,Vector3(3.42,.078,1.48),.015)
	for side: float in [-1.,1.]:
		# Seat the light strip in a channel. The kick rail and the corner
		# cover return into the base, including on the two short elevations.
		f.paint(IRON,.41,.37,0.,31)
		f.bevel(Vector3(0,.955,.677*side),Vector3(3.17,.066,.044),Basis.IDENTITY,.009)
		f.bevel(Vector3(0,.201,.654*side),Vector3(3.17,.044,.052),Basis.IDENTITY,.009)
		f.paint(STEEL,.35,.51)
		f.bevel(Vector3(1.577*side,.582,0),Vector3(.058,.761,1.357),Basis.IDENTITY,.016)
		for d: float in [-1.,1.]:
			f.paint(GOLD,.34,.57,0.,31)
			f.bevel(Vector3(1.561*side,.584,.655*d),Vector3(.094,.739,.063),Basis.IDENTITY,.015)
		# Vents, latch and captive mounting screws on the access cover.
		var turn := Basis(Y,side*PI*.5)
		var door := X*1.609*side+Y*.582
		f.paint(PAINT[id].darkened(.32),.47,.22)
		f.bevel(door,Vector3(1.14,.567,.029),turn,.009)
		for hand: float in [-1.,1.]:
			for edge: float in [-1.,1.]:
				var screw := door+turn*Vector3(.538*hand,.251*edge,.014)
				f.paint(IRON,.41,.41)
				f.rod(screw,screw+turn.z*.004,.017,-1.,10)
				f.paint(GOLD,.35,.59)
				f.rod(screw+turn.z*.004,screw+turn.z*.009,.011,-1.,6)
		for j in 6:
			var lip := door+turn*Vector3(-.201,.151-.056*j,.019)
			f.paint(RUBBER,.68)
			f.box(lip,Vector3(.522,.023,.012),turn)
			f.paint(STEEL,.42,.52)
			f.box(lip+Y*.011+turn.z*.008,Vector3(.549,.009,.026),turn*Basis(X,.39))
		var lock := door+turn*Vector3(.42,.061,.014)
		f.paint(IRON,.41,.53)
		f.rod(lock,lock+turn.z*.024,.046,-1.,12)
		f.paint(GOLD,.32,.61)
		f.rod(lock+turn.z*.024,lock+turn.z*.029,.027,-1.,12)
		f.paint(RUBBER,.53)
		f.box(lock+turn.z*.029,Vector3(.006,.033,.004),turn)

func _lantern(f: F, p: Vector3, color: Color) -> void:
	f.paint(GOLD,.37,.55)
	f.rod(p-Y*.27,p+Y*.4,.097,-1.,10)
	f.paint(color,.48,.02,2.29)
	f.ball(p,Vector3(.172,.251,.172),12,8)
	f.paint(IRON,.35,.43)
	for j in range(-2,3):
		f.ring(p+Y*(.075*j),Y,.173*sqrt(1.-.09*j*j),.008,12,4)

func _stall(f: F, id: int) -> void:
	_base(f,id)
	# Folded fly over the market cart and a brass ribbed cover over
	# the old city counter. The headers carry the backlit prints.
	for s: float in [-1.,1.]:
		for d: float in [-1.,1.]:
			f.paint(GOLD,.29,.63)
			var post := X*(s*1.46)+Z*(d*.575)
			f.rod(post+Y*1.036,post+Y*2.77,.052,-1.,9)
			f.rod(post+Y*1.91,post+Y*2.72-X*(s*.58),.029,-1.,7)
			var foot := post+Y*1.066
			f.paint(RUBBER,.52)
			f.rod(foot,foot+Y*.007,.113,-1.,18)
			f.paint(IRON,.36,.59)
			f.turned(foot,[Vector2(.112,.007),Vector2(.11,.024),Vector2(.068,.029),
				Vector2(.059,.081),Vector2(.053,.085)],18)
			for k in 4:
				var bolt := foot+Basis(Y,PI*.5*k).x*.089+Y*.024
				f.paint(GOLD,.32,.63)
				f.rod(bolt,bolt+Y*.013,.011,-1.,6)
		_lantern(f,Vector3(1.38*s,2.26,.815),VERMILION if id==0 else WARM)
		f.paint(IRON,.31,.43)
		f.box(Vector3(0,2.504,s*.757),Vector3(3.63,.177,.18))
		f.paint(WARM,.27,.23,1.84)
		f.box(Vector3(.0,2.407,s*.684),Vector3(2.92,.041,.129))
	for j in 13:
		var x := (j-6)*.295
		f.paint(PAINT[id] if j%3!=0 else (CREAM if id==0 else GOLD),.53,.27)
		for d: float in [-1.,1.]:
			f.box(Vector3(x,2.768,d*.475),Vector3(.299,.099,1.042),Basis(X,d*.345))
			f.box(Vector3(x,2.49,d*.941),Vector3(.30,.208,.043))
	f.paint(IRON,.39,.34)
	f.bevel(Vector3(0,2.38,.927),Vector3(2.29,.63,.21))
	f.at = Transform3D(Basis.IDENTITY,Y*1.066-X*.24)
	if id==0: Stock._pots(f,true)
	else: Stock._coffee(f)
	f.at = Transform3D.IDENTITY
	# Stay clear of the coffee station's stack of plates at (.971,.055).
	# The liquid is below the rolled lip and touches the inner wall.
	for j in 5:
		var p := Vector3(.788+.194*(j%3),1.066,.214)
		if j>=3: p+=Vector3(.097,0.,-.209)
		if id==5: p=Vector3(.789+.185*j,1.066,.363) if j<4 else Vector3(1.27,1.066,.057)
		var h := .132+.015*((j*2)%3)
		f.paint(Color("9eaa98") if j%3 else Color("c7b797"),.31,.0,0.,28)
		f.turned(p,[Vector2(.053,0.),Vector2(.054,.012),Vector2(.072,h-.006),
			Vector2(.074,h),Vector2(.069,h+.004),Vector2(.065,h),Vector2(.062,h-.023)],16)
		f.paint(PAINT[id].darkened(.26),.32,.04)
		f.rod(p+Y*(h-.037),p+Y*(h-.023),.069,.071,16,false)
		f.paint(Color("532d18"),.31)
		f.drink(p+Y*(h-.021),.0628,16)

func _pumps(f: F) -> void:
	f.paint(IRON,.53,.51)
	f.bevel(Y*.228,Vector3(3.14,.456,1.32))
	for j in 3:
		var root := X*((j-1)*.982)
		var h := 2.16+.28*((2*j)%3)
		f.paint(GOLD,.33,.74)
		f.rod(root+Y*.429,root+Y*h,.415,-1.,20)
		f.rod(root+Y*h,root+Y*(h+.256),.415,.132,20)
		f.paint(IRON,.29,.62)
		f.rod(root+Y*(h+.23),root+Y*3.19,.121,-1.,12)
		for y in [.55,.74,1.81,2.09]:
			f.ring(root+Y*y,Y,.418,.043,20,5)
		f.paint(VERMILION,.36,.12,2.6)
		f.rod(root+Y*1.28,root+Y*1.513,.43,-1.,20)
		f.paint(IRON,.41,.51)
		f.rod(root+Y,root+Y+Z*.59,.105,-1.,12)
		f.paint(VERMILION,.34,.53)
		f.ring(root+Y+Z*.59,Z,.178,.027,14,5)
		for i in 3:
			f.rod(root+Y+Z*.59,root+Y+Z*.59+Basis(Z,i*TAU/3.)*Y*.178,.013,-1.,6)
	f.paint(STEEL,.37,.61)
	f.rod(Y*3.22-X*1.37,Y*3.22+X*1.37,.156,-1.,12)

func _terminals(f: F,tint: Color) -> void:
	f.paint(IRON,.37,.44)
	f.bevel(Y*.143,Vector3(3.25,.286,1.24))
	for j in 3:
		var p := X*((j-1)*1.068)
		f.paint(STEEL,.31,.51)
		f.bevel(p+Y*1.472,Vector3(1.045,2.64,1.),Basis.IDENTITY,.112)
		f.paint(RUBBER,.43,.32)
		# Dispensing slot below the print and above the strip light.
		f.bevel(p+Y*.651+Z*.536,Vector3(.659,.102,.185))
		f.paint(tint,.3,.18,2.2)
		f.box(p+Y*.53+Z*.506,Vector3(.79,.064,.015))
		for i in 7:
			f.paint(IRON,.4,.2)
			f.box(p+Y*(2.46+i*.028)+Z*.503,Vector3(.812,.016,.031))
	f.paint(CREAM,.41,.28)
	f.bevel(Y*2.91,Vector3(3.47,.24,1.39))

func _sound(f: F, tint: Color) -> void:
	_base(f,3)
	for side: float in [-1.,1.]:
		var p := X*side*1.137
		f.paint(IRON,.43,.12)
		f.bevel(p+Y*1.836,Vector3(.815,1.543,1.01),Basis.IDENTITY,.071)
		for j in 2:
			var driver := p+Y*(1.47+.69*j)+Z*.507
			f.paint(RUBBER,.54,.13)
			f.rod(driver,driver+Z*.057,.314,.272,18)
			f.paint(tint,.34,.13,1.56)
			f.ring(driver+Z*.048,Z,.301,.021,18,6)
			f.paint(STEEL,.23,.41)
			f.ball(driver+Z*.049,Vector3(.139,.139,.08),12,6)
	f.paint(IRON,.48,.12)
	f.bevel(Vector3(0,2.637,.225),Vector3(3.18,.175,1.34))
	f.bevel(Vector3(0,2.387,.76),Vector3(2.35,.63,.089))
	f.bevel(Y*1.58,Vector3(1.44,.96,.45))
	for i in 13:
		var h := .29+.41*absf(cos(i*2.33))
		f.paint(tint.lerp(Color("59d5ed"),i/13.),.41,.12,2.36,F.PULSE)
		f.box(Vector3((i-6)*.093,1.23+.5*h,.24),Vector3(.057,h,.047))

func _nursery(f: F) -> void:
	f.paint(PAINT[4].darkened(.46),.41,.36)
	f.bevel(Y*.392,Vector3(3.31,.784,1.396),Basis.IDENTITY,.083)
	f.paint(IRON,.36,.51)
	f.bevel(Y*.769,Vector3(3.39,.071,1.436))
	for s:float in [-1.,1.]:
		f.paint(Color("574840"),.35,.61)
		f.bevel(Y*.805+Z*(s*.654),Vector3(3.41,.102,.144))
		f.bevel(Y*.805+X*(s*1.63),Vector3(.14,.102,1.165))
		f.paint(IRON,.4,.43)
		for i in 25:
			f.box(X*((i-12)*.123)+Y*.401+Z*(s*.693),Vector3(.026,.66,.026))
		# A steel irrigation line clamped to the ribbed outer jacket.
		var pipe:=Y*.527+Z*(s*.721)
		f.paint(RUBBER,.68)
		f.rod(pipe-X*1.53,pipe+X*1.53,.023,-1.,10)
		for i in 6:
			var seat:=pipe+X*((i-2.5)*.599)
			f.paint(STEEL,.32,.62)
			f.rod(seat-X*.025,seat+X*.025,.032,-1.,10)
			f.box(seat-Z*s*.021,Vector3(.047,.099,.027))
	# A caged inspection light fixed to the rim. The actual warm light
	# on the principal tray is at the same height as the glass envelope.
	var p:=WORK_LIGHT
	f.paint(IRON,.38,.57)
	f.rod(p-Y*.292,p-Y*.12,.034,-1.,12)
	f.paint(Color("ffaf57"),.29,.08,1.32)
	f.rod(p-Y*.105,p+Y*.105,.068,-1.,20)
	for s:float in [-1.,1.]:
		f.paint(IRON,.38,.57)
		f.rod(p+Y*(s*.102),p+Y*(s*.152),.098,.066,20)
		f.paint(GOLD,.32,.69)
		f.ring(p+Y*(s*.094),Y,.079,.009,20,5)
	for i in 8:
		var rib:=p+X.rotated(Y,TAU*i/8.)*.079
		f.rod(rib-Y*.112,rib+Y*.112,.004,-1.,5)

# Use the soil triangulation from the long rain garden. Compress only
# the root bed, leaving the size and cross-section of each plant intact.
func _plant_tray() -> ArrayMesh:
	var f:=F.new()
	var bed:=Bed.new()
	var rng:=bed.rng
	rng.seed=18476
	for i in 17:
		var x:=(i%9-4)*.337+rng.randf_range(-.085,.085)
		var z:=rng.randf_range(-.35,-.043) if i<9 else rng.randf_range(.027,.37)
		var soil:=Vector3(x/TRAY.x,0.,z/TRAY.z)
		soil.y=Bed._surface(soil.x,soil.z)
		bed.roots.append(soil)
		var root:=soil*TRAY
		var size:=rng.randf_range(.53,.87)
		var lily:=i in [1,3,4,7,9,12,15]
		var fern:=i in [0,2,6,10,14]
		for j in (12 if lily else 8):
			var angle:=i*1.831+j*Bed.STEP
			var ray:=X.rotated(Y,angle)
			var reach:=size*(ray*rng.randf_range(.24,.76)+Y*rng.randf_range(.18,.86))
			var twist:=rng.randf_range(-.97,.97)
			var colour:=Color("acdc84").lerp(Color("ecf8b7"),rng.randf())
			if lily and j%3:
				Bed._lamina(f,root-Y*.03,reach,size*.37,size*.039,Color("568532"),Bed.SEDGE,j,9,twist)
			else:
				Bed._lamina(f,root-Y*.03,reach,size*.28,size*.128,colour,
						Bed.FERN if fern else Bed.LEAF,i+j,7,twist)
		if fern:
			Bed.frond(f,root-Y*.018,i*2.31,size*.96,Color("58833c"))
		elif lily:
			for k in (2 if i%2 else 3):
				var ray:=X.rotated(Y,i*1.937+k*Bed.STEP)
				var head:=root+ray*(.071+.093*k)+Y*(size+rng.randf_range(.09,.46))
				_lily(f,root,head,ray,i+k)
		else:
			var head:=root+Y*size*.82+X.rotated(Y,i*2.53)*.11
			Bed._tube(f,root-Y*.025,head,.007,.004,.0,.76,Color(.47,.58,.19,.83))
			for j in 8:
				var reach:=X.rotated(Y,j*Bed.STEP)*(.073+.017*cos(j))+Y*(.025+.031*sin(j))
				var copper:=Color("af5e2d").lerp(Color("df9447"),.48+.46*cos(j*3.7))
				Bed._lamina(f,head,reach,.011,.022,copper,Bed.PETAL,j,5,sin(j*1.41)*.42)
			f.paint(Color("c99542"))
			f.pivot=Vector2(Bed.POLLEN,.76)
			f.rod(head-Y*.006,head+Y*.02,.022,.012,9)
			f.pivot=Vector2.INF
	for i in 42:
		var x:=rng.randf_range(-1.48,1.48)
		var z:=(.47 if i%2 else -.47)+rng.randf_range(-.053,.053)
		var root:=Vector3(x,Bed._surface(x/TRAY.x,z/TRAY.z),z)
		for j in 3:
			Bed.scallop(f,root,i+j*Bed.STEP,.079+.069*rng.randf(),i+j)
		bed._sedge(f,root,.13+.16*rng.randf(),true)
	var ground:=f._pos.size()
	bed._soil(f)
	for i in 17:
		bed._rock(f,bed._site(.12),rng.randf_range(.041,.109))
	for i in range(ground,f._pos.size()):
		f._pos[i]*=TRAY
		f._nor[i]=(f._nor[i]/TRAY).normalized()
	return Bed.intact(f)

# Curved culm and six cupped petals. Attach the stem to the same wind
# weight as the throat so the bud stays on the culm during a gust.
func _lily(f:F,root:Vector3,head:Vector3,ray:Vector3,index:int) -> void:
	var prior:=root-Y*.023
	for j in 4:
		var t:=(j+1)*.25
		var node:=root.lerp(head,t)-ray*(.066*sin(PI*t))
		Bed._tube(f,prior,node,.009-.001*j,.008-.001*j,.19*j,.19*(j+1),Color(.45,.58,.18,.81))
		prior=node
	var bud:=index%3==0
	for j in 6:
		var out:=ray.rotated(Y,TAU*j/6.)
		var side:=Y.cross(out)
		var spread:=.009 if bud else .043+.021*(j%2)
		var height:=.127+.023*(j%2)+.02*sin(index*2.13+j)
		var tip:=Color("fcf9e1") if j%2 else Color("e0e7ab")
		for k in 9:
			var t:=k*.125
			var curve:=sin(PI*t)
			var radius:=spread*t*t+(.017+.005*(j%2))*curve
			var width:=.0016+.025*pow(maxf(.0,curve),.63)
			var centre:=head+Y*(height*t)+out*radius+ray*(.023*t*t)
			var tangent:=(Y*height+out*(2.*spread*t+.055*cos(PI*t))+ray*(.046*t)).normalized()
			var n:=side.cross(tangent).normalized()
			for m in 5:
				var u:=(m-2)*.5
				var fold:=.42*u*u+.11*absf(u)
				var point:=centre+(side*u-n*fold)*width
				var vein:=(.24 if m==2 else .0)+.11*absf(u)
				var tone:=Color("627932").lerp(tip,smoothstep(.0,.81,t)*(1.-vein*(1.-t)))
				f._c=Color(tone,.39+.6*t)
				f._v(point,n+side*(.83*u),Vector2(m*.25,1.-t),Vector2(Bed.PETAL,.76+.12*t))
				if k and m: Bed._quad(f,f._pos.size()-7,5)
