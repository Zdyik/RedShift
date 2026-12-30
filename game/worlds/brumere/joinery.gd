extends RefCounted
## Shared casting templates and sawn boards. Dimensions and damage are in metres.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const RING := 16

static func distant_bench() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color("805139").srgb_to_linear())
	for j in 4:
		f.box(Y*.51+Z*(j-1.5)*.174,Vector3(3.24,.074,.15))
		f.box(Y*(.67+j*.142)-Z*(.31+j*.026),Vector3(3.24,.125,.065),Basis(X,-.178))
	f.paint(Color("313935").srgb_to_linear())
	for s: float in [-1.,1.]:
		var p := X*s*1.34
		for d: float in [-1.,1.]: f.rod(p+Z*.29*d,p+Z*.2*d+Y*.45,.054,.035,6)
		f.box(p+Y*.429,Vector3(.093,.09,.688))
		f.rod(p+Y*.405-Z*.323,p+Y*1.19-Z*.467,.046,.036,6)
		f.rod(p+Y*.73-Z*.36,p+Y*.73+Z*.231,.047,.047,8)
		f.rod(p+Y*.73+Z*.21,p+Y*.52+Z*.31,.03,.03,6)
	return f.mesh()

static func trestle() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	# Splayed sockets, a cast arch under the slats, and a raked back.
	for s: float in [-1.,1.]:
		var pad := Z*s*.29
		f.soft_box(pad+Y*.021,Vector3(.132,.042,.143),.012)
		f.rod(pad+Y*.033,pad+Y*.088,.057,.045,12)
		f.rod(pad+Y*.072,Z*s*.199+Y*.449,.046,.031,12)
		f.rod(Z*s*.219+Y*.378,Z*s*.279+Y*.447,.022,.032)
	f.ring(Y*.14,X,.231,.021,18,8,PI,TAU)
	f.ring(Y*.394,X,.049,.014,16)
	f.soft_box(Y*.429,Vector3(.093,.09,.688),.015)
	f.rod(Y*.405-Z*.323,Y*1.163-Z*.467,.047,.034,14)
	f.rod(Y*1.118-Z*.457,Y*1.162-Z*.467,.046,.046,16)
	f.ball(Y*1.165-Z*.467,Vector3(.04,.049,.04))
	# Front return of the armrest, with a smaller counter-scroll.
	f.ring(Y*.585+Z*.181,X,.145,.025,16,9,-1.57,1.57)
	f.ring(Y*.641+Z*.186,X,.082,.014,14,7,.09,TAU)
	f.rod(Y*.73-Z*.389,Y*.73+Z*.191,.031,.031,16)
	return f.mesh()

static func grip() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	f.turned(Vector3.ZERO,[Vector2(.02,-.239),Vector2(.048,-.239),Vector2(.054,-.234),
		Vector2(.056,-.221),Vector2(.047,-.212),Vector2(.046,-.177),Vector2(.053,-.04),
		Vector2(.05,.108),Vector2(.042,.197),Vector2(.043,.224),Vector2(.051,.232),
		Vector2(.052,.244),Vector2(.047,.25),Vector2(.027,.25)],24)
	return f.mesh()

static func ferrule() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	f.turned(Vector3.ZERO,[Vector2(.027,-.012),Vector2(.051,-.012),Vector2(.054,-.01),
		Vector2(.055,-.007),Vector2(.054,-.005),Vector2(.052,-.003),Vector2(.052,.004),
		Vector2(.054,.006),Vector2(.054,.009),Vector2(.052,.011),Vector2(.042,.012),
		Vector2(.037,.015),Vector2(.033,.018),Vector2(.027,.018)],40)
	return f.mesh()

static func seat_badge() -> ArrayMesh:
	# The open spaces between the spokes reveal the timber underneath.
	var f := Forge.new()
	f.paint(Color.WHITE)
	f.ring(Z*.009,Z,.038,.005,28,7)
	f.rod(Vector3.ZERO,Z*.017,.013,.009,16)
	for i in 8:
		f.rod(Z*.009,Z*.009+Y.rotated(Z,i*PI*.25)*.037,.0026,.0031,6)
	for s: float in [-1.,1.]:
		for i in 4:
			var root := X*s*.035+Y*(.015-i*.011)
			var end := X*s*(.153-i*.023)+Y*(.04-i*.018)
			f.rod(root+Z*.005,end+Z*.005,.007,.003,8)
		f.rod(X*s*.101+Y*.026-Z*.003,X*s*.101+Y*.026+Z*.013,.005,.005,9)
	return f.mesh()

static func corbel() -> ArrayMesh:
	# Quarter-round cast support between the projecting writing ledge and mullion.
	var f := Forge.new()
	f.paint(Color.WHITE)
	f.soft_box(Vector3(0,-.012,.117),Vector3(.079,.025,.24),.006)
	f.soft_box(Vector3(0,-.153,.014),Vector3(.067,.303,.035),.007)
	f.ring(Vector3(0,-.211,.213),X,.189,.015,17,8,PI,1.5*PI)
	f.ring(Vector3(0,-.066,.078),X,.043,.009,16,7)
	f.rod(Vector3(0,-.274,.026),Vector3(0,-.274,.048),.019,.013,10)
	return f.mesh()

static func pull() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	f.turned(Vector3.ZERO,[Vector2(0,-.001),Vector2(.033,-.001),Vector2(.034,.002),
		Vector2(.033,.005),Vector2(.026,.006),Vector2(.021,.011),Vector2(.013,.013),
		Vector2(.011,.026),Vector2(.017,.032),Vector2(.025,.034),Vector2(.028,.042),
		Vector2(.027,.047),Vector2(.022,.051),Vector2(.016,.052),Vector2(.014,.05),
		Vector2(.01,.053),Vector2(0,.055)],20,Basis(X,PI*.5))
	return f.mesh()

static func card_slot() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	for s: float in [-1.,1.]:
		# Folded brass slips over the card. Two ears are riveted to the face.
		f.bevel(Y*s*.027,Vector3(.122,.008,.011),Basis.IDENTITY,.002)
		f.bevel(X*s*.059,Vector3(.009,.059,.011),Basis.IDENTITY,.002)
		f.rod(X*s*.068-Z*.006,X*s*.068+Z*.002,.012,.011,10)
		f.rod(X*s*.069+Z*.001,X*s*.069+Z*.005,.005,.004,9)
	return f.mesh()

static func casting() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	# patina expands the unit fillet back to a physical radius per instance.
	f.soft_box(Vector3.ZERO,Vector3.ONE,.1)
	return f.mesh()

static func collar() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	f.turned(Vector3.ZERO,[Vector2(0,-.5),Vector2(.4,-.5),Vector2(.47071,-.47071),
		Vector2(.5,-.4),Vector2(.5,.4),Vector2(.47071,.47071),Vector2(.4,.5),Vector2(0,.5)],20)
	return f.mesh()

static func board(batch, key: String, p: Vector3, size: Vector3, basis: Basis, tint: Color, variant: int, wear: int) -> void:
	var name := "hewn_%s_%d" % [key,variant]
	if not batch.palette.meshes.has(name):
		batch.palette.meshes[name] = _mill(size,variant,key=="oak",key=="crest")
	batch.part(name,p,size,tint,"wood",basis,wear)

static func _mill(size: Vector3, variant: int, counter: bool, crest := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8279441 + variant*367 + int(size.z*1000)
	var h := size*.5
	var radius := .014 if counter else .008
	var cuts: Array[float] = [-h.x,-h.x+.004,h.x-.004,h.x]
	var strikes: Array[Vector4] = []
	# A torn fibre runs out gradually on one side of a blow. Split the profile
	# there, preserving long smooth flats between the damaged sections.
	for i in 21: cuts.append(lerpf(-h.x+.015,h.x-.015,i*.05))
	if crest:
		for s: float in [-1.,1.]:
			for i in 14: cuts.append(s*(1.474+.136*sin(i*.116)))
			for i in 8: cuts.append(s*(.181+.031*i))
	for j in (12 if counter else 7):
		var x := rng.randf_range(-h.x+.14,h.x-.14)
		if j==0: x = -1.502 + variant*.037
		if counter and j<7: x = rng.randf_range(-1.47,1.47)
		var length := rng.randf_range(.022,.105)
		strikes.append(Vector4(x,length,rng.randf_range(.002,.011),0 if j%3 else 1))
		for offset: float in [-.42,-.11,0.,.22,1.]: cuts.append(x+length*offset)
	cuts.sort()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var wear := PackedVector2Array()
	var indices := PackedInt32Array()
	var phase := rng.randf()*TAU
	for k in cuts.size():
		var x := cuts[k]
		var end := minf(1.,(h.x-absf(x))/.004)
		var lean := sin(x*2.74+phase)*.0015 + sin(x*7.1+phase)*.0006
		var sag := 0. if counter else .0031*(x*x*.55-1.)+.0015*sin(x*4.3+phase)
		for q in 4:
			var dent := 0.
			for d: Vector4 in strikes:
				if q!=int(d.w): continue
				var dx := (x-d.x)/d.y
				dent = maxf(dent,d.z*maxf(0.,1.-maxf(dx,-dx*2.38)))
			var r := radius*(1.+.19*sin(phase+x*8.12+q)+.09*sin(x*26.3+q))
			var sy := 1. if q==0 or q==3 else -1.
			var sz := 1. if q<2 else -1.
			var crown := 0.
			if crest and sy>0.:
				# Raised centre for the foundry mark and a rolled return at
				# each end. Keep the straight lower joint against the next slat.
				crown = .034*(1.-smoothstep(.176,.395,absf(x)))+.016*cos(x*1.7)
				crown -= .056*pow(smoothstep(1.474,1.619,absf(x)),2.)
			for j in 4:
				var a := (q+j/3.)*PI*.5
				var bite: float = dent*[.08,.74,1.,.16][j]
				var y := sy*(h.y-r-.003*(1.-end)) + cos(a)*(r-bite*.8)
				var z := sz*(h.z-r-.003*(1.-end)) + sin(a)*(r-bite)
				verts.append(Vector3(x,y+crown+sag+lean*sz*(0. if counter else .58),z+lean))
				wear.append(Vector2(clampf(bite*113.,0.,1.),1.-end))
	for i in verts.size():
		var j := i%RING
		var next := i-j+(j+1)%RING
		var prev := i-j+(j+RING-1)%RING
		var a := i if i<RING else i-RING
		var b := i if i>=verts.size()-RING else i+RING
		var section := (verts[next]-verts[i]).normalized()+(verts[i]-verts[prev]).normalized()
		var tangent := (verts[b]-verts[a]).normalized()
		normals.append(section.cross(tangent).normalized())
		if i!=b: indices.append_array(PackedInt32Array([i,b,next,next,b,next+RING]))
	# Duplicate end grain vertices for a clean shoulder normal.
	var last := verts.size()-RING
	for first: int in [0,last]:
		var base := verts.size()
		for j in RING:
			verts.append(verts[first+j])
			normals.append(-X if first==0 else X)
			wear.append(wear[first+j])
		for j in range(1,RING-1):
			if first==0: indices.append_array(PackedInt32Array([base,base+j,base+j+1]))
			else: indices.append_array(PackedInt32Array([base,base+j+1,base+j]))
	for i in verts.size(): verts[i] /= size
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = wear
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
