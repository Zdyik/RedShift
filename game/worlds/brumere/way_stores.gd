extends RefCounted
## Small permanent-way stores. X follows the line, Y=0 is the yard surface.
## Keep all stock on its bearer and all fittings in the district batch.
const Batch = preload("batch.gd")
const Way = preload("permanent_way.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const IRON := Color("383a38")
const SCALE := Color("73503d")
const OAK := Color("71513c")
const ASH := Color("937452")
const MOSS := Color("51513d")
const LEAD := Color("8a8a80")
const PAINT := Color("344a42")
const BRONZE := Color("926b41")

static func build(b:Batch, origin:Vector3, variant:int, lod:int) -> void:
	if lod>=2: return
	if lod==0 and variant in [0,1] and not b.palette.has("rail_section"):
		Way.new().install(b.palette)
	match variant:
		0: _sleepers(b,origin,lod)
		1: _offcuts(b,origin,lod)
		2: _handcart(b,origin,lod)

static func _bearers(b:Batch,p:Vector3,reach:float,depth:float,lod:int) -> void:
	for s:float in BOTH:
		var foot:=p+X*s*reach
		b.part("formed" if lod==0 else "box",foot+Y*.056,Vector3(.174,.112,depth),MOSS if s<0. else OAK,"wood")
		if lod==0:
			b.footprint(foot,.423,depth+.31,.81,.05,0.,Vector2(.174,depth))

static func _sleepers(b:Batch,p:Vector3,lod:int) -> void:
	# The actual track model includes weathered end grain, the chair
	# imprint and a 25 mm bed offset. Rest its underside on the skids.
	_bearers(b,p,.79,1.379,lod)
	var address:=hash(p)&65535
	var count:=7+(address%2)
	var top:=.112+count*.106+.059
	if lod==0:
		var across:=Basis(Y,PI*.5)
		for row in count:
			var foot:=.112+row*.106+(.059 if row>=4 else .0)
			for j in 5:
				var code:=hash(Vector3i(address,row,j))
				var along:=float(code%23-11)*.0047
				var tie:=p+Vector3(along,foot-.025,(j-2)*.239)
				var tint:=Color("4a3a31").lerp(ASH,float((code>>7)%17)*.05)
				if row==0: tint=tint.lerp(MOSS,.41)
				b.part("rail_tie",tie,Vector3.ONE,Color(tint,.5),"rail_tie",across)
		b.footprint(p,3.26,1.84,.62,.17)
	else:
		b.box(p+Y*.324,Vector3(2.76,.424,1.184),OAK,"wood")
		b.box(p+Y*(top+.595)*.5,Vector3(2.763,top-.595,1.184),Color("654d39"),"wood")
	for s:float in BOTH:
		b.box(p+X*s*.802+Y*.5655,Vector3(.128,.059,1.237),ASH,"wood")
		var band:=p+X*s*1.034
		var tint:=IRON if s<0. else SCALE
		b.box(band+Y*(top+.005),Vector3(.081,.013,1.217),tint,"iron")
		b.box(band+Y*.106,Vector3(.081,.013,1.217),tint,"iron")
		for side:float in BOTH:
			var seam:=band+Z*side*.602
			b.box(seam+Y*(top+.112)*.5,Vector3(.081,top-.11,.014),tint,"iron")
			if lod!=0: continue
			# Folded buckle, crimp and a dull lead tally on the return.
			var lock:=seam+Y*(top-.189+s*.031)+Z*side*.016
			b.part("formed",lock,Vector3(.103,.131,.024),LEAD,"iron")
			for j:float in BOTH:
				b.box(lock+Y*j*.046+Z*side*.014,Vector3(.1,.012,.016),IRON,"iron")
			b.rod(lock,lock+Z*side*.033,.029,Color("666864"),"iron")
	if lod==0: b.solid(p+Y*top*.5,Vector3(2.73,top,1.184))

static func _offcuts(b:Batch,p:Vector3,lod:int) -> void:
	_bearers(b,p,1.128,.877,lod)
	for s:float in BOTH:
		b.box(p+X*s*1.128+Y*.243,Vector3(.132,.066,.78),OAK,"wood")
	for layer in 2:
		var n:=4-layer
		var floor_y:=.112+layer*.164
		for j in n:
			var at:=p+Z*(j-(n-1)*.5)*.19
			var length:=3.89-.135*j-.306*layer
			if lod==0:
				# Match the 142 mm rail-foot datum. A salvaged fishplate
				# still joins one short pair of cut sections across a gap.
				var rail:=at+Y*(floor_y-.142)
				if layer==1 and j==0:
					for s:float in BOTH:
						b.part("rail_section",rail+X*s*(length*.25+.002),Vector3(length*.5-.004,1.,1.),Color.WHITE,"rail_section")
					b.part("rail_joint",rail,Vector3.ONE,Color.WHITE,"rail_joint")
				else:
					b.part("rail_section",rail,Vector3(length,1.,1.),Color.WHITE,"rail_section")
			else:
				b.box(at+Y*(floor_y+.049),Vector3(length,.098,.109),SCALE,"iron")
	var tray:=p+X*.86-Z*.741
	_toolbox(b,tray,lod)
	if lod==0:
		b.footprint(p,4.45,1.347,.62,.22)
		b.solid(p+Y*.187,Vector3(3.61,.374,.702))
		b.solid(tray+Y*.133,Vector3(1.108,.266,.454))

static func _toolbox(b:Batch,p:Vector3,lod:int) -> void:
	if lod>0:
		b.box(p+Y*.119,Vector3(1.122,.238,.466),PAINT,"wood")
		return
	b.footprint(p,1.45,.777,.85,.047,0.,Vector2(1.122,.466))
	b.part("formed",p+Y*.024,Vector3(1.122,.048,.466),OAK,"wood")
	for s:float in BOTH:
		var end:=p+X*s*.539
		b.part("formed",end+Y*.218,Vector3(.044,.368,.463),OAK,"wood")
		b.part("formed",p+Y*.136+Z*s*.213,Vector3(1.073,.192,.041),PAINT,"wood")
		for side:float in BOTH:
			var tab:=end+Z*side*.236+Y*.13
			b.box(tab-X*s*.038,Vector3(.112,.207,.018),SCALE,"iron")
			b.rod(tab,tab+Z*side*.021,.019,BRONZE,"brass")
	var grip:=p+Y*.353
	b.rod(grip-X*.583,grip+X*.583,.034,ASH,"wood",Batch.Wear.HAND)
	# A spike maul, its wooden handle on the tray, and a row of dog spikes.
	var head:=p+Vector3(-.392,.123,-.069)
	b.part("formed",head,Vector3(.124,.15,.218),IRON,"iron")
	b.rod(head-Z*.102,head-Z*.135,.066,LEAD,"iron")
	b.rod(head,head+X*.854-Y*.044,.034,ASH,"wood",Batch.Wear.HAND)
	for j in 4:
		var spike:=p+Vector3(.189+j*.071,.081,.092)
		b.rod(spike,spike+Y*.195,.02,IRON,"iron")
		b.box(spike+Y*.174-X*.013,Vector3(.064,.036,.046),SCALE,"iron")
	b.part("formed",p+Vector3(.294,.086,.107),Vector3(.293,.076,.126),OAK,"wood")

static func _handcart(b:Batch,p:Vector3,lod:int) -> void:
	var deck:=p+Y*.555
	if lod==0:
		b.footprint(p,2.883,1.772,.46,.21)
		for j in 6:
			b.part("formed",deck-Y*.036+Z*(j-2.5)*.153,Vector3(2.1,.072,.149),
				OAK.lerp(ASH,.16*(j%4)),"wood")
		b.solid(p+Y*.2775,Vector3(2.106,.555,1.174))
		b.solid(deck+Y*.332,Vector3(1.742,.664,.718))
	else:
		b.box(deck-Y*.036,Vector3(2.1,.072,.918),OAK,"wood")
	for s:float in BOTH:
		var beam:=deck+Z*s*.43-Y*.097
		b.box(beam,Vector3(2.119,.116,.093),PAINT,"iron")
		var grip:=deck-X*1.292+Y*.628+Z*s*.387
		var heel:=deck-X*1.038+Z*s*.387
		b.rod(heel-Y*.093,grip,.029,PAINT,"iron")
		var axle:=p+X*s*.683+Y*.238
		b.rod(axle-Z*.61,axle+Z*.61,.042,IRON,"iron")
		for side:float in BOTH:
			var hub:=axle+Z*side*.558
			var post:=axle+Z*side*.427
			b.box(post+Y*.091,Vector3(.139,.272,.091),IRON,"iron")
			if lod>0:
				b.part("shaft",hub,Vector3(.476,.095,.476),IRON,"iron",Basis(X,PI*.5))
				continue
			b.footprint(hub-Y*.238,.467,.232,.86,.59,0.,Vector2(.063,.045))
			b.part("torus",hub,Vector3(.476,.747,.476),IRON,"iron",Basis(X,PI*.5))
			for j in 5:
				var spoke:=X.rotated(Z,PI*(j+s*.19)/5.)*.208
				b.rod(hub-spoke,hub+spoke,.016,PAINT,"iron")
			b.rod(hub-Z*.073,hub+Z*.073,.072,SCALE,"iron",Batch.Wear.GREASE)
			b.part("shaft",hub+Z*side*.084,Vector3(.084,.042,.084),BRONZE,"brass",Basis(X,PI*.5))
			for x:float in BOTH:
				var pin:=post+X*x*.183+Y*.221
				b.beam(post,pin,.047,.047,IRON,"iron")
				b.rod(pin,pin+Z*side*.064,.024,LEAD,"iron")
	var bar:=deck-X*1.292+Y*.628
	b.rod(bar-Z*.445,bar+Z*.445,.041,ASH,"wood",Batch.Wear.HAND)
	_crate(b,deck-X*.449,lod)
	_keg(b,deck+X*.476,lod)

static func _crate(b:Batch,p:Vector3,lod:int) -> void:
	if lod==0:
		for j in 4:
			b.part("formed",p+Y*(.077+j*.154),Vector3(.878,.154,.677),
				ASH.lerp(OAK,.228*j),"wood")
		for s:float in BOTH:
			var face:=p+Z*s*.36
			b.beam(face-X*.327+Y*.065,face+X*.327+Y*.55,.045,.081,OAK,"wood")
			for x:float in BOTH:
				var post:=face+X*x*.385
				b.part("formed",post+Y*.314,Vector3(.109,.629,.049),OAK,"wood")
				for y:float in [.05,.56]:
					var nail:=post+Y*y
					b.rod(nail,nail+Z*s*.034,.013,IRON,"iron")
			b.box(p+Y*.637+X*s*.385,Vector3(.109,.046,.767),OAK,"wood")
	else:
		b.box(p+Y*.308,Vector3(.878,.616,.677),ASH,"wood")

static func _keg(b:Batch,p:Vector3,lod:int) -> void:
	# Staved grease keg. The hoop diameters follow the coopered belly.
	if lod==0:
		if not b.palette.meshes.has("way_keg"):
			var f:=Forge.new()
			f.turned(Vector3.ZERO,[Vector2(.001,0.),Vector2(.273,0.),
				Vector2(.287,.045),Vector2(.315,.221),Vector2(.324,.384),
				Vector2(.315,.544),Vector2(.287,.723),Vector2(.274,.764),
				Vector2(.248,.764),Vector2(.239,.746),Vector2(.001,.746)],16)
			b.palette.meshes.way_keg=f.mesh()
		b.part("way_keg",p,Vector3.ONE,Color("755440"),"wood")
		for y:float in [.218,.546]:
			b.part("turned",p+Y*y,Vector3(.649,.049,.649),SCALE,"iron")
		var bung:=p+Y*.75+X*.105
		b.part("rolled",bung,Vector3(.115,.036,.115),BRONZE,"brass")
		b.part("shaft",bung+Y*.019,Vector3(.073,.026,.073),IRON,"iron")
	else: b.part("shaft",p+Y*.38,Vector3(.575,.76,.575),OAK,"wood")
	for y:float in [.068,.696]:
		b.part("turned" if lod==0 else "shaft",p+Y*y,Vector3(.603,.071,.603),IRON,"iron")
