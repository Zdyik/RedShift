extends RefCounted
## Local industries extend right up to the public square. The common central
## strip, twelve metres wide, is always kept free all the way to the platforms.
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("283135")
const BRASS := Color("b48c55")
const RUST := Color("864936")
const STONE := Color("87786c")
const WOOD := Color("755035")
const LIGHT := Color("feb468")
var trees := preload("woodland.gd").new()
var fittings := preload("station_fittings.gd").new()

func build(b: Batch, city: int, lod: int) -> void:
	if lod>1 or city==0: return
	for s: float in [-1.,1.]:
		match city:
			1: _foundry(b,s,lod)
			2: _arboretum(b,s,lod)
			3: _meridian(b,s,lod)
			4: _mooring(b,s,lod)

func _foot(b: Batch, p: Vector3, width: float, depth: float, h: float) -> void:
	var size := Vector3(width,h,depth)
	b.box(p+Y*h*.5,size,STONE,"stone")
	b.box(p+Y*h,Vector3(width+.22,.16,depth+.22),IRON,"iron")
	b.solid(p+Y*h*.5,size)

func _foundry(b: Batch, s: float, lod: int) -> void:
	if not b.palette.has("vapour"):
		var steam := ShaderMaterial.new()
		steam.shader = preload("chimney.gdshader")
		b.palette.vapour = steam
		b.palette.meshes.vent = QuadMesh.new()
	# Riveted boilers feed a pair of high-pressure mains towards the foundry.
	for z in [53.,69.,89.,105.]:
		var p := Vector3(s*8.6,.12,z)
		_foot(b,p,3.6,4.2,1.)
		var h: float = 6.9 if z==69. else 5.5
		b.rod(p+Y,p+Y*h,1.57,RUST,"iron")
		b.solid(p+Y*h*.5,Vector3(3.,h,3.))
		b.part("sphere",p+Y*h,Vector3(3.14,1.6,3.14),RUST,"iron")
		b.rod(p+Y*h,p+Y*(h+2.),.4,IRON,"iron")
		b.part("box",p+Y*2.18-X*1.55*s,Vector3(.24,1.27,1.31),Color("80250e"),"glow")
		for j in 6:
			var band := p+Y*(1.+j*(h-1.)/5.)
			b.part("cylinder",band,Vector3(3.32,.19,3.32),BRASS if j%2 else IRON,"brass")
			if lod>0: continue
			for k in 16:
				if cos(k*PI/8.)*s<-.9 and j<=2: continue
				var q := band+Vector3(cos(k*PI/8.),0,sin(k*PI/8.))*1.66
				b.part("sphere",q,Vector3.ONE*.094,IRON,"iron")
		if lod>0: continue
		for j in 6:
			var start := p+Y*1.46-X*1.69*s+Z*(j-2.5)*.22
			b.rod(start,start+Y*1.45,.056,IRON,"iron")
		for side: float in [-1.,1.]:
			b.box(p-X*1.52*s+Y*2.18+Z*side*.681,Vector3(.517,1.48,.113),IRON,"iron")
			b.box(p-X*1.52*s+Y*(2.18+.681*side),Vector3(.517,.127,1.37),IRON,"iron")
		fittings.boiler(b,p,s)
		b.part("vent",p+Y*(h+7.6),Vector3(8.,12.,1.),Color(.6,.6,.6,.83),"vapour")
		_lamp(b,p-X*s*2.42+Y*1.94,Color("ff792d"),3.8)
	for h in [7.56,8.31]:
		var root := Vector3(8.6*s,h,48.)
		b.rod(root,root+Z*62.,.34,IRON,"iron")
		for j in 20:
			var p := root+Z*3.23*j
			b.rod(p,p+Z*.21,.43,BRASS,"brass")
		for z in [48.,110.]:
			var elbow := Vector3(s*8.6,h,z)
			b.rod(elbow,elbow+X*s*16.,.33,RUST,"iron")
			b.part("sphere",elbow,Vector3.ONE*.81,IRON,"iron")
			var down := elbow+X*s*16.
			b.part("sphere",down,Vector3.ONE*.76,RUST,"iron")
			if h<8.:
				b.rod(down,down-Y*(h-.12),.45,IRON,"iron")
				b.solid(down-Y*h*.5,Vector3(.98,h,.98))
				for y in [1.,1.6,6.74]:
					b.part("cylinder",down-Y*y,Vector3(1.12,.21,1.12),BRASS,"brass")

func _arboretum(b: Batch, s: float, lod: int) -> void:
	for j in 6:
		var p := Vector3(s*(9.8 if j%2==0 else 10.5),.12,49.+j*11.5)
		if j==1: p.x = s*15.
		_foot(b,p,4.2,5.91,.61)
		b.box(p+Y*.7,Vector3(3.93,.08,5.52),Color("302920"),"base")
		b.solid(p+Y*2.62,Vector3(.65,5.,.65))
		var tree := MeshInstance3D.new()
		tree.mesh = trees.mesh("willow" if j%2 else "pine",j%3,lod)
		tree.position = p+Y*.71
		tree.rotation.y = j*1.82
		tree.scale = Vector3.ONE*(1.03+j*.062)
		b.root.add_child(tree)
		if lod>0: continue
		_lamp(b,p-X*1.24*s+Y*1.31,Color("ffcc76"),4.7)
		# The same cut-leaf mesh as the wild understorey, planted in two rows.
		b.palette.meshes.understorey = trees.mesh("shrub",1,0)
		b.palette.greenhouse = trees.materials
		var edge: Batch = b.detail(p,78.)
		for k in 19:
			var radius := 1. if k<12 else .58
			var pos := p+Vector3(sin(k*2.399)*1.54*radius,.754,cos(k*2.399)*2.29*radius)
			edge.part("understorey",pos,Vector3.ONE*(.76+.16*cos(j+k*3.82)),Color.WHITE,"greenhouse",Basis(Y,k*1.81))
		fittings.planter(b,p,s,j)

func _meridian(b: Batch, s: float, lod: int) -> void:
	var p := Vector3(s*8.6,.12,64.5)
	_foot(b,p,2.55,3.,1.34)
	b.rod(p+Y,p+Y*6.95,.62,IRON,"iron")
	b.solid(p+Y*3.48,Vector3(1.24,6.95,1.24))
	for h in [1.51,1.93,5.92,6.7]:
		b.part("cylinder",p+Y*h,Vector3(1.64,.22,1.64),BRASS,"brass")
	if lod==0: fittings.meridian(b,p,s)
	var centre := Vector3(0,7.,p.z)
	for i in 24:
		var theta := i*PI/48.
		var u := Vector3(cos(theta)*s,sin(theta),0)
		var v := Vector3(cos(theta+PI/48.)*s,sin(theta+PI/48.),0)
		for r in [7.88,8.55,8.84]:
			b.rod(centre+u*r,centre+v*r,.099,BRASS,"brass")
		b.rod(centre+u*7.87,centre+v*8.55,.038,IRON,"iron")
		if i%4==0:
			var hub := centre+u*8.21
			b.part("sphere",hub,Vector3.ONE*.47,LIGHT,"glow")
			b.part("torus",hub,Vector3.ONE*.83,BRASS,"brass",Basis(X,.5*PI))
		if lod>0: continue
		b.rod(centre+u*8.81,centre+u*(9.4 if i%4==0 else 9.05),.04,BRASS,"brass")

func _mooring(b: Batch, s: float, lod: int) -> void:
	for z in [53.,71.,96.]:
		var p := Vector3(s*8.2,.12,z)
		_foot(b,p,2.,2.,1.)
		var height := 17. if z==53. else 14.
		b.rod(p,p+Y*height,.29,WOOD,"wood")
		b.solid(p+Y*height*.5,Vector3(.65,height,.65))
		var top := p+Y*height
		b.rod(top-X*2.8-Y*3.,top+X*2.8-Y*3.,.15,IRON,"iron")
		b.part("sphere",top,Vector3.ONE*.72,LIGHT,"glow")
		for k: float in [-1.,1.]:
			b.rod(top-Y*3.+X*k*2.7,top,.036,BRASS,"brass")
			b.rod(top-Y*1.4,p+Z*k*4.8+X*s*3.,.049,IRON,"iron")
			for x: float in [.68,2.08]:
				var cord := top-Y*3.+X*k*x
				b.rod(cord,cord-Y*5.84,.022,BRASS,"brass")
				b.rod(cord-Y*5.84,p+Y*1.38,.022,IRON,"iron")
			for i in 4:
				var q := top-Y*(3.7+i*1.41)+X*k*1.38
				b.box(q,Vector3(1.37,1.27,.08),Color("874137") if (i+int(k))%2 else Color("e0b771"),"base")
				b.box(q+Z*.06,Vector3(1.36,.35,.09),IRON,"base")
		if lod>0: continue
		fittings.mooring(b,p,s)
		for j in 6:
			var q := p+X*2.65*s+Z*((j%3)-1)*1.62+Y*(.71+floorf(j/3.)*1.45)
			b.box(q,Vector3(1.72,1.42,1.5),WOOD,"wood")
			b.solid(q,Vector3(1.72,1.42,1.5))
			for side in [-1.,1.]:
				b.box(q+Z*side*.6,Vector3(1.78,1.46,.114),IRON,"iron")
			b.beam(q-X*s*.9+Vector3(0,-.6,-.61),q-X*s*.9+Vector3(0,.6,.61),.08,.14,BRASS,"brass")

func _lamp(b: Batch, p: Vector3, tint: Color, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = p
	lamp.light_color = tint
	lamp.light_energy = power
	lamp.light_volumetric_fog_energy = .78
	lamp.omni_range = 7.
	b.root.add_child(lamp)
