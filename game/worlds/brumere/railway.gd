extends RefCounted
## Track panels are laid in the plane of the actual grade. A single unbroken
## collision deck carries walkers over trestles and across switch throats.
const Batch = preload("batch.gd")
const Atlas = preload("atlas.gd")
const Foundry = preload("foundry_stock.gd")
const Line = preload("line_instruments.gd")
const ASH := Color("4a4541")
const STEEL := Color("968c79")
const IRON := Color("303235")
const GOLD := Color("ce934b")
const BRICK := Color("865443")
const STONE := Color("998371")
const BEAM := Color("354449")
var atlas: Atlas
var track := preload("permanent_way.gd").new()
var verge := preload("rail_verge.gd").new()

func build(b: Batch, key: Vector2i, lod: int) -> void:
	track.install(b.palette)
	var pts := atlas.routes[key.x]
	var base: Vector2 = atlas.blocks[key]
	for j in range(key.y,mini(key.y+Atlas.SEGMENTS,pts.size()-1)):
		var a := pts[j]
		var d := pts[j+1]
		var at := (a+d)*.5
		var delta := d-a
		var tangent := Vector3(delta.x,atlas.grade(d.y)-atlas.grade(a.y),delta.y)
		var width := tangent.length()
		tangent = tangent.normalized()
		var side := tangent.cross(Vector3.UP).normalized()
		var axes := Basis(tangent,side.cross(tangent),side)
		var y := atlas.grade(at.y)
		var p := Vector3(at.x-base.x,y,at.y-base.y)
		if key.x>2:
			# Only omit panels covered by another track. The outer belt meets
			# the ends of the city lines head-on, with no overlap at all.
			if absf(at.y) < .055 or (absf(at.x) < 3200. and 21600.-absf(at.y) < .055): continue
			p.y += .009
		var city := atlas.nearest(at)
		var local: Vector2 = at-Atlas.CITIES[city]
		var station := local.length()<75.
		if key.x<=2 and atlas.urban_distance(local,city)<Atlas.RADIUS[city]+22.:
			verge.build(b,p,roundi(local.x),city,lod)
		var height := y-atlas.sample(at).x
		var raised := height>.52
		var span := width+.14
		# The ballast colour alpha carries the first sleeper-table address.
		var first := hash(Vector2i(key.x,j)) & 255
		b.part("box",p-axes.y*.217,Vector3(span,.49,8.52),Color(ASH,first/255.),"ballast",axes)
		b.solid_basis(p-axes.y*.24,Vector3(span,.63,11.62 if raised else 8.51),axes)
		if raised:
			_bridge(b,p,axes,width,height,lod,j,base)
		# Cull small ballast, bolt heads and chairs by panel. The running
		# rail and sleepers keep their full range in the 128 m batch.
		var chips: Batch
		if lod==0 and RenderingServer.get_rendering_device():
			chips = b.detail(p,29.+width*.5)
		var fixings: Batch = chips if chips else b
		for lane: float in [-2.4,2.4]:
			var middle := p+side*lane
			for z: float in [-.77,.77]:
				var rail := middle + side*z
				if lod==0:
					# A joint straddles the expansion gap and its bolts bear
					# on the web. Keep the running face at the original 240 mm.
					b.part("rail_section",rail,Vector3(width-.003,1.,1.),Color.WHITE,"rail_section",axes)
					fixings.part("rail_joint",rail-tangent*(width*.5),Vector3.ONE,Color.WHITE,"rail_joint",axes)
				else:
					b.part("box",rail+axes.y*.183,Vector3(span,.11,.086),STEEL,"iron",axes)
			if lod>1: continue
			var count := roundi(width/.76)
			for i in count:
				var tie: Vector4 = track.layout[(first+i+(149 if lane>0. else 0))%256]
				var c := middle+tangent*(width*((i+.5)/count-.5)+tie.x)
				var shade := Color("49362b").lerp(Color("806751"),tie.w)
				var wood := c+side*tie.y
				if lod==0:
					# The rail seats stay in gauge when the timber shifts under them.
					shade.a = .5+tie.y/.072
					b.part("rail_tie",wood,Vector3(tie.z/track.TIE_WIDTH,1.,1.),shade,"rail_tie",axes)
					if chips: chips.part("rail_grit",wood,Vector3.ONE,Color.WHITE,"rail_grit",axes)
					for z: float in [-.77,.77]:
						fixings.part("rail_chair",c+side*z,Vector3.ONE,Color.WHITE,"rail_chair",axes)
				else:
					b.part("box",wood+axes.y*.078,Vector3(tie.z,.106,2.76),shade,"wood",axes)
		Line.span(b,atlas,pts,j,base,lod)
		if key.x==0 and is_equal_approx(a.x,Atlas.SWITCH.x-16.) and lod<2:
			Line.point_lever(b,p-Vector3.RIGHT*width*.5,lod)
		var interval := 5 if key.x<=2 else 3
		if not station and j%interval==0 and not _junction(at):
			_signal(b,p,axes,j,lod)

func _junction(at: Vector2) -> bool:
	for z in [0.,21600.]:
		if absf(absf(at.y)-z)>25.: continue
		if absf(absf(at.x)-2176.)<450. or absf(absf(at.x)-(21600. if z==0 else 3200.))<520.:
			return true
	return false

func _signal(b: Batch, p: Vector3, ax: Basis, index: int, lod: int) -> void:
	var s := 1. if index%2==0 else -1.
	var foot := p+ax.z*5.48*s
	var up := Vector3.UP
	Line.semaphore(b,foot,ax,s,index%4==0,lod)
	if lod==0:
		_counterweight(b,foot,ax,s)
	b.solid(foot+up*2.95,Vector3(.25,6.1,.25))

func _counterweight(b: Batch, pole: Vector3, ax: Basis, sign_z: float) -> void:
	# The semaphore's bell crank, wire guide, counterweight and bolted
	# access panel use the same box/rod streams as their host track panel.
	var up := Vector3.UP
	var face := -ax.z*sign_z
	var pivot := pole+up*1.22+face*.204
	b.part("box",pole+up*.091,Vector3(.476,.147,.476),IRON,"iron",ax)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var bolt := pole+ax.x*s*.182+ax.z*t*.182+up*.151
			b.rod(bolt,bolt+up*.056,.029,STEEL,"iron")
		b.rod(pivot+up*s*.156-face*.226,pivot+up*s*.156,.033,STEEL,"iron")
	b.part("box",pivot-face*.033,Vector3(.497,.484,.118),BEAM,"iron",ax)
	b.part("box",pivot+face*.041,Vector3(.452,.437,.041),Color("2b5051"),"enamel",ax)
	b.rod(pivot+face*.065,pivot+face*.123,.132,GOLD,"brass")
	b.rod(pivot+face*.122,pivot+face*.149,.095,IRON,"iron")
	var pin := pivot+face*.171
	var arm := pin-ax.x*.29-up*.094
	var link := pin+ax.x*.214+up*.054
	b.beam(arm,link,.041,.05,STEEL,"iron")
	b.rod(pin-face*.078,pin+face*.038,.041,GOLD,"brass")
	b.rod(arm-up*.143,arm+up*.089,.073,Color("8f3b25"),"enamel")
	b.rod(link,link+up*3.926,.012,STEEL,"iron")
	b.rod(link+up*3.926,pole+up*5.55,.025,IRON,"iron")
	for k in 3:
		var clip := link+up*(.512+k*1.312)
		b.rod(clip,pole+up*(1.786+k*1.312),.023,IRON,"iron")
		b.rod(clip-up*.046,clip+up*.046,.037,GOLD,"brass")

func _bridge(b: Batch, p: Vector3, ax: Basis, w: float, h: float, lod: int, j: int, base: Vector2) -> void:
	const Trestle = preload("trestle_works.gd")
	var up := Vector3.UP
	var forged := lod==0
	if forged: Foundry.install(b.palette)
	Trestle.install(b.palette,lod)
	var seat := "formed" if forged else "box"
	var gauge := Vector3(w/16.,1.,1.)
	var left := p-ax.x*w*.5
	# Only the straight, level main line crosses the Rook gorge. The
	# double spans start and end at even survey pins, so neither end
	# depends on a neighbouring sector or its current viewing tier.
	var survey := base+Vector2(p.x,p.z)
	var gorge := absf(survey.y)<.1 and absf(survey.x-Atlas.VIADUCT)<208.
	b.part("box",p-ax.y*.65,Vector3(w+.16,1.32,11.72),BEAM,"iron",ax)
	if h>=2. and not forged and not b.palette.meshes.has("distance_rib"):
		b.palette.meshes.distance_rib=preload("rook_iron.gd").new().distance_rib()
	if not gorge or j%2==0:
		Trestle.pier(b,left,ax,h,gorge,lod)
	if gorge and j%2==0:
		Trestle.arch(b,left+ax.x*16.,ax,lod)
	for s: float in [-1.,1.]:
		var outside := p+ax.z*5.67*s
		# A branch can peel away on a shared viaduct. Keep the structure
		# below both decks, but never fence across the neighbouring line.
		var edge := base + Vector2(outside.x,outside.z)
		var guard := not _junction(edge) or atlas.track_distance(edge) > 5.18
		Trestle.girder(b,outside,Basis(ax.x*s,ax.y,ax.z*s),w,lod,guard)
		var toe := outside-ax.x*w*.5
		# At Rook the southern handrail turns around the service landing.
		var landing := gorge and s>0. and absf(survey.x-Atlas.VIADUCT-8.)<.01
		if landing: Trestle.landing(b,toe,lod)
		elif guard: Trestle.barrier(b,outside,ax,w,lod)
		if h>=2. and not gorge:
			var profile:="rook_bow" if forged else "distance_rib"
			b.part(profile,outside-ax.z*1.27*s,gauge,BEAM.lightened(.068),"iron",ax,Batch.Wear.FOUNDRY)
		for n in 8:
			var a := toe+ax.x*(w*n/8.)
			var d := a+ax.x*w*.125
			var fenced := guard and not (landing and n in [2,3])
			if forged:
				var frame := Basis(ax.x*s,ax.y,ax.z*s)
				var tint := .018*(1.+sin(j*3.71+n*2.48+s))
				var mid := (a+d)*.5
				b.part("rook_side",mid+ax.z*s*.192,gauge*Vector3(1.,1.67,1.),BEAM.darkened(tint),"iron",frame)
				if fenced:
					b.part("rook_post",a,gauge,IRON.lightened(.034-tint),"iron",ax)
					b.part("rook_cap",a,gauge,Trestle.CAST.darkened(tint*1.5),"iron",ax,Batch.Wear.RAIL)
					var bed:=Color("4d4d45").darkened(tint*2.)
					b.part("rook_kerb",mid,gauge,bed,"stone",ax if n%2==0 else Basis(-ax.x,ax.y,-ax.z))
			elif fenced:
				b.part("box",a+ax.y*.53,Vector3(.089,1.16,.089),IRON,"iron",ax)
				if lod<3: b.beam(a+ax.y*.18,d+ax.y*.96,.041,.041,IRON,"iron")
			if h<2. or gorge: continue
			# Twin bowed steel chords, with radial lattice spandrels.
			var q := a-ax.z*1.27*s-ax.y*(1.28+5.2*pow((n-4.)/4.,2.))
			_strut(b,q,a-ax.z*1.27*s-ax.y*.81,.2,.16,IRON,"iron",seat)
			_strut(b,q,d-ax.z*1.27*s-ax.y*.81,.126,.13,Trestle.CAST,"iron",seat)
		if guard and j%2==0:
			b.rod(toe,toe+up*3.4,.083,IRON,"iron")
			b.part("cylinder",toe+up*3.07,Vector3(.29,.51,.29),Color("ffb450"),"glow")
			if forged:
				var lamp:=toe+up*3.07
				var fit:=Vector3(.539,.545,.539)
				b.part("gas_shade",lamp+up*.012,fit,BEAM,"iron",ax)
				b.part("gas_copper",lamp+up*.012,fit,GOLD,"brass",ax)
				b.part("gas_cage",lamp,fit,IRON,"iron",ax*Basis(up,PI/6.))
				b.part("lamp_foot",toe,Vector3.ONE,IRON,"iron",ax)
				b.part("sphere",lamp+up*.533,Vector3(.096,.118,.096),GOLD,"brass")
				for y:float in [1.168,1.323,2.608,2.731]:
					b.part("cylinder",toe+up*y,Vector3(.207,.055,.207),GOLD,"brass",ax,Batch.Wear.FOUNDRY)
			else:
				b.part("cone",toe+up*3.49,Vector3(.58,.37,.58),BEAM,"iron")

func _strut(b:Batch,a:Vector3,d:Vector3,width:float,depth:float,tint:Color,mat:String,kind:String)->void:
	var t:=(d-a).normalized()
	var u:=t.cross(Vector3.UP if absf(t.y)<.99 else Vector3.BACK).normalized()
	b.part(kind,(a+d)*.5,Vector3(width,a.distance_to(d),depth),tint,mat,Basis(u,t,u.cross(t)))
