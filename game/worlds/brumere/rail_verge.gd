extends RefCounted
## Municipal maintenance ground. Every verge belongs to one 16 m tangent,
## so it streams with the running line on either side of a district seam.
const Atlas = preload("atlas.gd")
const Batch = preload("batch.gd")
const Line = preload("line_instruments.gd")
const Stores = preload("way_stores.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const DRAIN := 6.68
const IRON := Color("343739")
const BRICK := Color("704c3d")
var scrub := preload("woodland.gd").new()

# A shallow apron of loose stone laps over the cut vertical face of the
# track bed. Use the ballast texture's own world chart and panel scale.
func _shoulder() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 931871
	var spans := [4.01,4.19,4.32,4.48,4.68,4.97,5.19]
	var heights := [.013,.043,.056,.043,.031,.012,-.021]
	var last := PackedVector3Array()
	for k in 121:
		var row := PackedVector3Array()
		var seam := k==0 or k==120
		var reach := .0 if seam else sin(k*.17)*.13+rng.randf_range(-.07,.07)
		for i in spans.size():
			var x := (k-60)/7.5+(.0 if seam else rng.randf_range(-.032,.032))
			var y := float(heights[i])+(.0 if seam else rng.randf_range(-.014,.019))
			y=lerpf(-.006,y,smoothstep(.0,.64,8.-absf(x)))
			var z := float(spans[i])+reach*float(i)/6.
			# Calculate all fracture normals in metres. A nonuniform
			# instance scale would turn tiny height changes into dark fins.
			row.append(Vector3(x,y,z))
			if k==0 or i==0: continue
			for pt: Vector3 in [last[i-1],row[i-1],last[i],last[i],row[i-1],row[i]]:
				mesh.add_vertex(pt)
		last=row
	mesh.generate_normals()
	mesh.index()
	return mesh.commit()

func _root(p: Vector3, centre: Vector3, along: int) -> Vector3:
	return p+Y*Atlas.apron_rise(Vector2(along+p.x-centre.x,p.z))

func _plant(b: Batch, kind: String, p: Vector3, scale: Vector3, yaw: float, lod: int, style: int) -> void:
	var key := "verge_%s_%s_%s"%[kind,lod,style]
	if not b.palette.meshes.has(key):
		b.palette.meshes[key] = scrub.mesh(kind,style,lod)
		b.palette.verge = scrub.materials
	b.part(key,p,scale,Color.WHITE,"verge",Basis(Y,yaw))

func build(b: Batch, p: Vector3, along: int, city: int, lod: int) -> void:
	if lod>1 or absi(along)<48: return
	var apron := absi(along)<200
	var crossing := posmod(along,80)==40
	var rng := RandomNumberGenerator.new()
	for hand: int in [-1,1]:
		var out := Z*hand
		var key := hash(Vector3i(along,city,hand))
		rng.seed=key
		if crossing:
			# Crown of an existing cross street. Keep a flat way through.
			if lod==0: _culvert(b,p+out*DRAIN)
			continue
		if not b.palette.meshes.has("ash_shoulder"):
			b.palette.meshes.ash_shoulder=_shoulder()
		b.part("ash_shoulder",p,Vector3.ONE,Color.WHITE,"ballast",Basis(Y,PI if hand<0 else 0.))
		# Grass is clumped around the wet bank and the far edge. The worn
		# walking strip between them stays clear of both storage and plants.
		for i in (17 if apron else 7):
			var flank := i>=3
			var z := (rng.randf_range(16.75 if apron else 11.8,31.1 if apron else 16.05)
				if flank else (5.78 if i==0 else 7.47)+rng.randf_range(-.24,.16))
			var seed_at := p+X*rng.randf_range(-6.9,6.9)+out*z
			var mass := rng.randf_range(.63,1.49 if flank else 1.13)
			for j in 7:
				var centre := seed_at+X*rng.randf_range(-2.46,2.46)+out*rng.randf_range(-.44,.44)
				var scale := mass*rng.randf_range(.63,1.58)
				_plant(b,"grass",_root(centre,p,along),Vector3(1.53,.88,1.32)*scale,rng.randf()*TAU,lod,1)
			seed_at=_root(seed_at,p,along)
			if lod==0:
				_plant(b,"tuft",seed_at,Vector3(.97,.89,.52)*mass,rng.randf_range(-.12,.12),0,0)
				if not flank: b.footprint(seed_at,4.5*mass,1.32*mass,.26)
			if flank and i%3==0:
				_plant(b,"shrub",seed_at,Vector3.ONE*mass*.78,rng.randf()*TAU,lod,1)
		if lod==0:
			for i in 59:
				var centre := p+X*rng.randf_range(-8.,8.)+out*(4.36+pow(rng.randf(),2.)*1.57)
				var scale := rng.randf_range(.026,.141)
				centre.y+=maxf(.0,.048-.079*(absf(centre.z)-4.35))
				_plant(b,"rock",centre,Vector3(scale,scale*.52,scale*.81),rng.randf()*TAU,2,1)
		# Stagger the trees between banks, leave breaks for the skyline.
		if (apron and key%4!=0) or key%8==0:
			var grove := p+out*(rng.randf_range(22.6,27.2) if apron else 14.4)+X*rng.randf_range(-3.,3.)
			for j in (1+key%3 if apron else 1):
				var root := grove+X*(j-1)*4.28+out*rng.randf_range(-1.45,1.45)
				var scale := rng.randf_range(.59,.94) if apron else .39
				var foot := _root(root,p,along)
				_plant(b,"alder" if key%3 else "birch",foot-Y*.064,Vector3.ONE*scale,rng.randf()*TAU,lod+1,1)
				b.solid(foot+Y*1.32,Vector3(.22,2.7,.22))
				if lod==0 and not apron: b.footprint(root,2.56,2.56,.64)
				for n in 3:
					var bush := _root(root+X*(n-1)*.76-out*.85,p,along)
					_plant(b,"shrub",bush,Vector3.ONE*rng.randf_range(.88,1.42),rng.randf()*TAU,lod,1)
		if apron and posmod(along+16*city,80)==(24 if hand>0 else 56):
			_lamp(b,p+out*16.,lod)
		if apron and ((hand==signi(along) and absi(along) in [72,168]) or (hand!=signi(along) and absi(along)==136)):
			var variant := (city+int(along<0)+int(absi(along)>100)+int(absi(along)>150))%3
			var yard := p+out*13.81
			Stores.build(b,yard,variant,lod)
			if lod==0:
				b.footprint(yard,5.6,3.85,.43,.38)
				for n in 5:
					var weed := yard+out*rng.randf_range(1.03,1.77)+X*rng.randf_range(-2.26,2.26)
					_plant(b,"grass",weed,Vector3.ONE*rng.randf_range(.51,.92),rng.randf()*TAU,0,1)

func _lamp(b: Batch, p: Vector3, lod: int) -> void:
	b.rod(p-Y*.08,p+Y*4.22,.075,IRON,"iron")
	b.rod(p,p+Y*1.04,.148,IRON,"iron")
	b.solid(p+Y*1.97,Vector3(.24,4.,.24))
	for h: float in [.12,.94,3.89]:
		b.rod(p+Y*h,p+Y*(h+.088),.183,Line.COPPER,"brass")
	Line.lantern(b,p+Y*4.47,1.37)
	if lod==0:
		b.footprint(p,1.36,1.36,.7)
		var glow := OmniLight3D.new()
		glow.position=p+Y*4.46+b.shift
		glow.light_color=Color("ffc580")
		glow.light_energy=4.9
		glow.omni_range=8.7
		glow.distance_fade_enabled=true
		glow.distance_fade_begin=49.
		glow.distance_fade_length=21.
		b.root.add_child(glow)

func _culvert(b: Batch, p: Vector3) -> void:
	for sign_x: float in [-1.,1.]:
		var centre := p+X*(sign_x*4.17)
		b.footprint(centre,1.73,1.86,.66)
		b.box(centre+Y*.021,Vector3(.88,.059,.85),Color("171b1b"),"iron")
		for s: float in [-1.,1.]:
			b.box(centre+X*(s*.49)+Y*.051,Vector3(.131,.11,1.12),BRICK,"stone")
			b.box(centre+Z*(s*.472)+Y*.051,Vector3(.854,.112,.153),BRICK,"stone")
			for t: float in [-1.,1.]:
				b.part("shaft",centre+X*(s*.363)+Z*(t*.36)+Y*.083,Vector3(.052,.046,.052),Line.COPPER,"iron")
		for i in 10:
			b.box(centre+X*((i-4.5)*.081)+Y*.068,Vector3(.034,.052,.86),IRON,"iron")
