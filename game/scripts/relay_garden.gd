extends RefCounted
## The residential terrace: a park with homes round it and the far side of the wheel for a sky. Everything the
## market is not: timber, water, leaves, lamps low enough to read by, nobody selling anything but bread.
## Metres from the lift along the ring, station z, like relay_district.gd; the floor here is RingCity.LF.
## Kept open: the three walks, the lift doors, the cafe counter, the telescope and Ines's cart.
const Forge = preload("res://scripts/relay_forge.gd")
const Works = preload("res://scripts/relay_works.gd")
const Crowd = preload("res://scripts/relay_crowd.gd")
const Service = preload("res://scripts/relay_service.gd")
const BRIDGES := [-210.,-88.,-18.,52.,128.,196.,290.,-300.,-435.,435.,-583.,583.]
const FACET := 93.46
const M_DEG := 62.31
const WARM := Color(1.,.72,.42)
const TIMBER := Color(.44,.29,.17)
const DARKWOOD := Color(.25,.16,.10)
const STONE := Color(.42,.40,.36)
const IRON := Color(.15,.15,.15)
const CAFE_X := 74.8                      # RingCity's anchors: 1.2, -2 and 3.5 degrees
const SCOPE_X := -124.6
const INES_X := 218.
var root: Node3D
var arch
var detail := 1.

static func spot(x: float, z: float, yaw := 0., up := 0.) -> Transform3D:
	var j := roundf(x/FACET)
	return RingCity.Tf(j*RingCity.STEP,RingCity.LF,z)*Transform3D(Basis(Vector3.UP,yaw),Vector3(x-j*FACET,up,0))

static func stream_z(x: float) -> float: return 462.+14.*sin(x*.017)+5.*sin(x*.043)
static func stream_half(x: float) -> float: return 2.4+.9*sin(x*.031+1.)+.5*sin(x*.083)

func build(architecture, terrace: Node3D, detail_ := 1., loading = null):
	arch = architecture
	detail = detail_
	root = Node3D.new()
	root.name = "Garden"
	terrace.add_child(root)
	_stream()
	if loading: await loading.step()
	_trees()
	if loading: await loading.step()
	_beds()
	if loading: await loading.step()
	_grass()
	_understory()
	if loading: await loading.step()
	_seats()
	if loading: await loading.step()
	_cafe()
	_lookout()

static func art_mat(lamps: Array, more := {}) -> ShaderMaterial:
	return Works.lit(lamps,{"art":load("res://assets/ui/signs/sheet_works.png"),"wear":.25,"grime":.45}.merged(more))

## Free ground? Keeps planting off the walks, the water and the places people have business.
static func open(x: float, z: float, room := 1.) -> bool:
	# Leave the Moonwell flights, their landings and both outer courts clear.
	if absf(x)<28.+room and absf(z-407.5)<19.5+room:return false
	if Vector2(absf(x)-203.,z-404.).length()<12.+room:return false
	if z<368.+room or z>491.-room: return false
	if absf(z-430.)<5.4+room: return false
	if absf(z-stream_z(x))<stream_half(x)+1.+room: return false
	if Vector2(x-CAFE_X,z-382.).length()<13.+room: return false
	if Vector2(x-SCOPE_X,z-473.).length()<9.+room: return false
	if Vector2(x-INES_X,z-441.).length()<8.+room: return false
	return absf(x)>7.+room or z>380.

# ------------------------------------------------------------------ water
# Bake just the exposed part of the pebble meshes into one static surface.
# Shared triangles avoid thousands of separate physics bodies at the stream.
func _stone_surface(mesh: ArrayMesh, stones: Array):
	var faces:=mesh.get_faces()
	var cap:=PackedVector3Array()
	for i in range(0,faces.size(),3):
		var a:=faces[i]
		var b:=faces[i+1]
		var c:=faces[i+2]
		if maxf(a.y,maxf(b.y,c.y)) < -.01 or (b-a).cross(c-a).length_squared() < .00001:continue
		cap.append(a)
		cap.append(b)
		cap.append(c)
	var bank:=PackedVector3Array()
	for tr:Transform3D in stones:
		if absf(tr.origin.x) < FACET * (RingCity.WALK_L / RingCity.STEP + .5):
			bank.append_array(tr * cap)
	var shell:=ConcavePolygonShape3D.new()
	shell.set_faces(bank)
	Kit.add_shape(Kit.collision_body(root),shell,Vector3.ZERO)

# Flattened river stones. The clipped surfaces and the collision bank
# share the same triangles, even at the lip of the water.
func _shingle(index:int)->ArrayMesh:
	var rock:=Forge.new()
	rock.paint([Color("625d54"),Color("7c7569"),Color("555759")][index],.74)
	rock.ball(Vector3.ZERO,Vector3.ONE,10,6)
	var faces:=[Vector3(.19,.93,.05),Vector3(-.58,.67,.37),Vector3(.77,.21,-.45),Vector3(.23,.31,.89)]
	for j in rock._pos.size():
		var pt:=rock._pos[j]
		var n:=rock._nor[j]
		pt*=.946+.043*sin(pt.x*5.+float(index)*2.8)*cos(pt.z*4.+pt.y)
		for cut in faces:
			var axis:Vector3=cut.rotated(Vector3.UP,index*1.415).normalized()
			var excess:float=pt.dot(axis)-(.78-.068*index)
			if excess>0.:
				pt-=axis*excess
				n=n.lerp(axis,.73)
		rock._pos[j]=pt
		rock._nor[j]=n.normalized()
	return rock.mesh()

func _stream():
	# One long rill down the park, laid on the lawn between stone lips and planted hard on both sides.
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 420
	var lip := Forge.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in n+1:
		var x := lerpf(-715.,715.,float(i)/n)
		var z := stream_z(x)
		var h := stream_half(x)
		var f := spot(x,z)
		for j in 5:
			var s := j/4.*2.-1.
			pos.append(f*Vector3(0,.16,s*h))
			nor.append(f.basis.y)
			uv.append(Vector2(j/4.,x))
		if i<n:
			for j in 4:
				var k := i*5+j
				idx.append_array(PackedInt32Array([k,k+5,k+1,k+1,k+5,k+6]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Stream"
	mi.mesh = m
	var mat := Mats.sm("relay_water",{"flow":.55,"lit":.6})
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# Bank stones: a dozen shapes, laid by the thousand.
	var stones := []
	var step := .62
	var x := -708.
	while x<708.:
		for s in [-1.,1.]:
			var near := absf(x)<300.
			if not near and rng.randf()<.5: continue
			var r := rng.randf_range(.30,.62)
			var zz: float = stream_z(x)+s*(stream_half(x)+rng.randf_range(-.1,.35))
			var stone:=spot(x+rng.randf_range(-.2,.2),zz,rng.randf()*TAU)*Transform3D(Basis.from_scale(Vector3(r*1.25,r*rng.randf_range(.55,.95),r)),Vector3(0,.10,0))
			var entrance:=false
			for bx in BRIDGES:
				if absf(x-bx)<1.43+r*1.25:
					entrance=true
					break
			if not entrance:stones.append(stone)
		x += step*rng.randf_range(.8,1.5)
	var sets:=[[],[],[]]
	for j in stones.size():sets[posmod(j*23+j/5,3)].append(stones[j])
	var shale:=Mats.sm("bank_stone")
	for j in sets.size():
		var b:=_shingle(j)
		_stone_surface(b,sets[j])
		Forge.many(root,"BankStones%d"%j,b,shale,sets[j],[],212.,true,0.,54.)
	# Footbridges: two boards wide and a handrail, where the paths want to cross.
	var g := Forge.new()
	g.paint(TIMBER,.62)
	for i in 21:
		var a := (i-10)*.40
		g.box(Vector3(0,.62-.0042*a*a*4.,a),Vector3(2.6,.07,.36),Basis(Vector3.RIGHT,a*.034))
	g.paint(DARKWOOD,.6)
	for s in [-1.25,1.25]:
		g.pipe([Vector3(s,.10,-4.4),Vector3(s,.48,-2.),Vector3(s,.56,0),Vector3(s,.48,2.),Vector3(s,.10,4.4)],.09,6)
		g.pipe([Vector3(s,1.0,-4.2),Vector3(s,1.42,-2.),Vector3(s,1.52,0),Vector3(s,1.42,2.),Vector3(s,1.0,4.2)],.045,6)
		for i in 7: g.rod(Vector3(s,.4,-3.9+i*1.3),Vector3(s,1.44-.02*absf(i-3.)*absf(i-3.),-3.9+i*1.3),.03,.03,5,false)
	g.paint(WARM,.4,0.,2.4,Forge.LAMP)
	for s in [-1.25,1.25]:
		for z in [-4.2,4.2]: g.ball(Vector3(s,1.10,z),Vector3.ONE*.07,8,5)
	var spots := []
	for bx in BRIDGES: spots.append(spot(bx,stream_z(bx)))
	# Use the same curved deck frame as the visible boards. Four tangent
	# slabs span the gaps between planks without catching the capsule.
	for tr:Transform3D in spots:
		var bridge:=Kit.collision_body(root,tr.origin,tr.basis)
		for j in 4:
			var z:float=(j-1.5)*2.1
			Kit.box_part(bridge,Vector3(0,.56-.0168*z*z,z),Vector3(2.6,.16,2.15),Basis(Vector3.RIGHT,z*.034))
		for s in [-1.25,1.25]:
			var rail:=[Vector3(s,1.,-4.2),Vector3(s,1.42,-2.),Vector3(s,1.52,0),Vector3(s,1.42,2.),Vector3(s,1.,4.2)]
			for j in 4:
				Kit.rail_part(bridge,rail[j],rail[j+1],.053)
				Kit.rail_part(bridge,rail[j]-Vector3.UP*.58,rail[j+1]-Vector3.UP*.58,.05)
	Forge.many(root,"Footbridges",g.mesh(),art_mat([[Vector3(0,1.6,-3.4),6.,WARM,1.2],[Vector3(0,1.6,3.4),6.,WARM,1.2]]),spots,[],380.,true)

# ------------------------------------------------------------------ trees
## kind: 0 broad oak, 1 birch, 2 cherry in flower, 3 small orange. Returns the wood and the leaves.
static func tree(kind: int, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed*31+kind
	var f := Forge.new()
	var bark: Color = [Color(.24,.18,.13),Color(.66,.64,.58),Color(.27,.17,.15),Color(.30,.22,.15)][kind]
	var tall: float = [9.5,12.,5.4,3.8][kind]
	var fork: float = [.30,.38,.28,.34][kind]*tall
	var wide: float = [4.6,2.1,3.4,1.7][kind]
	var thick: float = [.42,.17,.24,.11][kind]
	f.paint(bark,.9)
	var lean := Vector3(rng.randf_range(-.3,.3),0,rng.randf_range(-.3,.3))
	var top := lean+Vector3(0,fork,0)
	f.rod(Vector3(0,-.1,0),lean*.5+Vector3(0,fork*.5,0),thick*1.25,thick*.92,10,false)
	f.rod(lean*.5+Vector3(0,fork*.5,0),top,thick*.92,thick*.80,10,false)
	for i in 5:
		var a := TAU*i/5.+rng.randf()
		f.rod(Vector3(cos(a),0,sin(a))*thick*2.1+Vector3(0,-.06,0),Vector3(0,thick*1.8,0),thick*.22,thick*.55,6,false)
	var blobs := []
	var limbs: int = [7,9,6,5][kind]
	for i in limbs:
		var a := 2.4*i+rng.randf()*.7
		var u := (i+.5)/limbs
		var out := wide*(sin(PI*lerpf(.28,.92,u)))*rng.randf_range(.75,1.05) if kind!=1 else wide*lerpf(1.,.35,u)*rng.randf_range(.8,1.1)
		var y := lerpf(fork*1.25,tall*.92,u)
		var base := top+Vector3(0,(tall-fork)*.42*u*(1. if kind!=1 else 1.9),0)
		var tip := lean+Vector3(cos(a)*out,y,sin(a)*out)
		var mid := base.lerp(tip,.5)+Vector3(0,-.10*out+.2,0)
		if i==limbs-1:f.rod(top,base,thick*.74,thick*.19,9,false)
		f.rod(base,mid,thick*.42,thick*.28,7,false)
		f.rod(mid,tip,thick*.28,thick*.10,6,false)
		blobs.append([tip,wide*rng.randf_range(.36,.50) if kind!=1 else wide*.55])
		for k in 2:
			var tw := tip.lerp(mid,.35)+Vector3(rng.randf_range(-1,1),rng.randf_range(.1,.8),rng.randf_range(-1,1))*wide*.34
			f.rod(mid.lerp(tip,.4),tw,thick*.16,thick*.05,5,false)
			for side in [-1.,1.]:
				var off:=Vector3(-sin(a)*side,.42,cos(a)*side)*wide*.168
				f.rod(tw.lerp(mid,.12),tw+off,thick*.076,.006,4,false)
			blobs.append([tw,wide*rng.randf_range(.28,.40)])
	blobs.append([lean+Vector3(0,tall*.94,0),wide*.42])
	if kind==3:
		f.paint(Color(.90,.42,.06),.5)
		for i in 16:
			var q: Array = blobs[rng.randi()%blobs.size()]
			f.ball(q[0]+Vector3(rng.randf_range(-1,1),rng.randf_range(-1,.1),rng.randf_range(-1,1)).normalized()*q[1]*.95,Vector3.ONE*.075,7,5)
	# leaves
	var count: int = [733,496,686,267][kind]
	var size: float = [.84,.55,.65,.44][kind]
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var middle := lean+Vector3(0,lerpf(fork,tall,.45),0)
	var hue: Array = [[.288,.53,.42],[.226,.57,.49],[.28,.42,.34],[.30,.62,.36]][kind]
	for i in count:
		var q: Array = blobs[i%blobs.size()]
		var d := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		var c: Vector3 = q[0]+d*float(q[1])*Vector3(1.,.72,1.)*rng.randf_range(.55,1.08)
		var n := ((c-middle).normalized()*.75+d*.45+Vector3(0,.25,0)).normalized()
		var t := Vector3(rng.randfn(),rng.randfn()*.5,rng.randfn()).normalized()
		var u := n.cross(t).normalized()
		var v := (u.cross(n)*.8+n*rng.randf_range(-.5,.5)).normalized()
		var s := size*rng.randf_range(.7,1.25)
		var depth := clampf((c-middle).length()/wide,.35,1.15)
		var tone := Color.from_hsv(hue[0]+rng.randf_range(-.03,.03),hue[1]*rng.randf_range(.85,1.1),hue[2]*(.45+.62*depth)*rng.randf_range(.8,1.15))
		var seed_ := rng.randf()
		var k := pos.size()
		for e in [[-.5,-.5],[.5,-.5],[-.5,.5],[.5,.5]]:
			pos.append(c+(u*e[0]+v*e[1])*s)
			nor.append(n)
			uv.append(Vector2(e[0]+.5,e[1]+.5))
			uv2.append(Vector2(seed_,1.))
			col.append(tone)
		idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	return [f.mesh(),_leafy(pos,nor,uv,uv2,col,idx),top,thick]

static func _leafy(pos, nor, uv, uv2, col, idx) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return m

static func bark_material()->ShaderMaterial:
	return Mats.sm("relay_bark",{"bark":load("res://assets/botanical/bark_willow_diff_1k.jpg")})

func _trees():
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var sorts := []
	for k in 4:
		for v in 2: sorts.append([])
	# groves: a few of one kind together, then a clearing
	for g in 64:
		var x := rng.randf_range(-420.,420.) if g>26 else rng.randf_range(-190.,190.)
		var z := rng.randf_range(372.,488.)
		var kind: int = [0,1,0,2,1,3][g%6]
		for i in rng.randi_range(2,5):
			var tx := x+rng.randf_range(-13.,13.)
			var tz := clampf(z+rng.randf_range(-9.,9.),371.,489.)
			if not open(tx,tz,1.6 if kind!=3 else .6): continue
			var s := rng.randf_range(.78,1.2)
			sorts[kind*2+i%2].append(spot(tx,tz,rng.randf()*TAU)*Transform3D(Basis.from_scale(Vector3(s,s*rng.randf_range(.9,1.12),s)),Vector3(0,.04,0)))
	# an avenue of cherries down the middle walk, both sides, broken at the lift and where paths cross
	for i in range(-22,23):
		var x := i*13.+3.
		if absf(x)<10. or absf(x-CAFE_X)<9.: continue
		for s in [-1.,1.]:
			var tz: float = 430.+s*8.2
			if not open(x,tz,.4): continue
			sorts[4+posmod(i,2)].append(spot(x,tz,i*1.7)*Transform3D(Basis.from_scale(Vector3.ONE*(.86+.10*sin(i*2.3))),Vector3(0,.04,0)))
	# and further round, enough to carry the green up the curve
	for i in 150:
		var x := rng.randf_range(420.,2100.)*(1. if i%2 else -1.)
		sorts[(i%3)*2].append(spot(x,rng.randf_range(372.,488.),rng.randf()*TAU)*Transform3D(Basis.from_scale(Vector3.ONE*rng.randf_range(.9,1.4)),Vector3(0,.04,0)))
	var bark := bark_material()
	for k in 4:
		var leaf := Mats.sm("relay_leaf",{"petals":.79 if k==2 else 0.,"petal":Color("ffc5d6")})
		for v in 2:
			if sorts[k*2+v].is_empty(): continue
			var t := tree(k,v+1)
			# The first fork and lean come from the generated trunk itself.
			# Bake the uneven tree scale into the endpoints, never into a body.
			for tr:Transform3D in sorts[k*2+v]:
				if absf(tr.origin.x)>RingCity.LF*deg_to_rad(RingCity.WALK_L)+5.:continue
				var rad:float=t[3]*tr.basis.x.length()
				Kit.rail_part(arch.supports,tr.origin+tr.basis.y.normalized()*rad,tr*t[2],rad)
			var title: String = ["Oak","Birch","Cherry","Orange"][k]+str(v)
			if k==2:petal_drift(root,sorts[k*2+v],v)
			Forge.many(root,title+"Wood",t[0],bark,sorts[k*2+v],[],600.,true)
			Forge.many(root,title+"Leaves",t[1],leaf,sorts[k*2+v],[],0.,true,2.,260.)

# ------------------------------------------------------------------ planting
static func bed(style: int) -> Array:
	# A raised bed 7 m by 2: 0 flowers, 1 herbs and kale, 2 grasses.
	var f := Forge.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40+style
	f.paint([DARKWOOD,Color(.36,.20,.13),STONE][style],.75,.1)
	for s in [-1.,1.]:
		f.box(Vector3(0,.26,s*1.),Vector3(7.1,.52,.10))
		f.box(Vector3(s*3.5,.26,0),Vector3(.10,.52,2.))
	f.paint(Color(.085,.060,.042),.95)
	f.box(Vector3(0,.22,0),Vector3(6.9,.40,1.9))
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in 230:
		var at := Vector3(rng.randf_range(-3.3,3.3),.42,rng.randf_range(-.85,.85))
		var high := [.42,.34,.85][style]*rng.randf_range(.6,1.3) as float
		var a := rng.randf()*TAU
		var side := Vector3(cos(a),0,sin(a))
		var bend := Vector3(-sin(a),0,cos(a))*rng.randf_range(.05,.40)*high
		var w := [.10,.17,.035][style]*rng.randf_range(.7,1.3) as float
		var tone := Color.from_hsv([.27,.33,.19][style]+rng.randf_range(-.03,.03),[.55,.42,.48][style],rng.randf_range(.24,.44))
		var s := rng.randf()
		var k := pos.size()
		for e in [[-1.,0.],[1.,0.],[-.8,.5],[.8,.5],[0.,1.]]:
			pos.append(at+side*w*e[0]+Vector3(0,high*e[1],0)+bend*e[1]*e[1])
			nor.append((Vector3(0,.8,0)+Vector3(-sin(a),0,cos(a))*.5).normalized())
			uv.append(Vector2(e[0]*.5+.5,e[1]))
			uv2.append(Vector2(s,e[1]))
			col.append(tone)
		idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3,k+2,k+4,k+3]))
		if style==0 and i%3==0:
			f.paint([Color(.86,.72,.24),Color(.82,.34,.30),Color(.76,.72,.80),Color(.52,.34,.66)][int(absf(at.x)*1.2)%4],.6)
			f.ball(at+Vector3(0,high,0)+bend,Vector3(.055,.045,.055)*rng.randf_range(.8,1.5),6,4)
	return [f.mesh(),_leafy(pos,nor,uv,uv2,col,idx)]

func _beds():
	var at := [[],[],[]]
	for i in range(-30,31):
		var x := i*11.5+4.
		for e in [[369.6,0.],[490.4,0.]]:
			if (i+int(e[0]))%4==0: continue
			if absf(x)<11. and e[0]<400.: continue
			if absf(x-CAFE_X)<12. and e[0]<400.: continue
			at[posmod(i*2+int(e[0]),3)].append(spot(x,e[0]+(1. if e[0]<400. else -1.),e[1]))
	var wood := Mats.sm("relay_prop",{"wear":.1,"grime":.8})
	var leaf := Mats.sm("relay_leaf",{"mode":1})
	for k in 3:
		var got := bed(k)
		for tr:Transform3D in at[k]:
			Kit.box_part(arch.supports,tr*Vector3(0,.26,0),Vector3(7.1,.52,2.1),tr.basis)
		Forge.many(root,"Bed%d" % k,got[0],wood,at[k],[],260.)
		Forge.many(root,"BedLeaves%d" % k,got[1],leaf,at[k],[],190.)

func _understory():
	# Low, soft planting only. Leave a dry approach to each bridge and keep
	# the foreground off the paths. Two cuttings share meshes across the park.
	var rng:=RandomNumberGenerator.new()
	rng.seed=6904
	var patches:=[[],[]]
	for i in int(370*detail):
		var x:=rng.randf_range(-327.,327.)
		var side:=1. if rng.randf()>.5 else -1.
		var bank:=i%3!=0
		var z:=stream_z(x)+side*(stream_half(x)+1.84) if bank else rng.randf_range(371.,489.)
		if bank:
			var skip:=false
			for foot in [-210.,-88.,-18.,52.,128.,196.,290.,-300.]:
				if absf(x-foot)<3.2:skip=true
			if skip:continue
		for j in rng.randi_range(3,8):
			var u:=x+rng.randf_range(-1.65,1.65)
			var v:=z+rng.randf_range(-1.,1.)
			if not open(u,v,.22):continue
			var s:=rng.randf_range(.53,1.28) if bank else rng.randf_range(.47,1.)
			var tr:=spot(u,v,rng.randf()*TAU,.035)
			tr.basis=tr.basis.scaled(Vector3(s,s*rng.randf_range(.73,1.16),s))
			patches[int(j==0 or j==2)].append(tr)
	for variety in 2:
		var g:=Forge.new()
		for i in 27:
			var angle:=i*2.39996
			var shape:=Vector3(cos(angle),0,sin(angle))
			var reach:=rng.randf_range(.18,.62)
			var high:=.16+.35*(1.-reach)
			var tip:=shape*reach+Vector3.UP*high
			var center:=tip*.48+Vector3.UP*.043
			g.paint(Color("1c4935").lerp(Color("88a946"),rng.randf()),.73)
			g.rod(Vector3.ZERO,center,.017,.011,5,false)
			g.ball(center.lerp(tip,.34),Vector3(reach*.48,.032,.09),7,4,Basis(Vector3.UP,-angle)*Basis(Vector3.BACK,.74-reach))
		if variety:
			for i in 7:
				var tip:=Vector3(rng.randf_range(-.25,.25),rng.randf_range(.32,.59),rng.randf_range(-.23,.23))
				g.paint(Color("67804b"),.74)
				g.rod(Vector3.ZERO,tip,.008,-1.,5,false)
				g.paint(Color("ffc16d") if i%3==0 else Color("fff0d9"),.63)
				g.ball(tip,Vector3(.049,.034,.049),6,4)
		Forge.many(root,"CreekBorder%d"%variety,g.mesh(),Mats.sm("relay_prop",{"grime":.07,"wear":0.}),patches[variety],[],92.,true,.08,32.)

static func tuft(blades: int, high: float, spread: float, hue: float, seed: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in blades:
		var a := rng.randf()*TAU
		var r := spread*sqrt(rng.randf())
		var at := Vector3(cos(a*3.)*r,-.048,sin(a*3.)*r)
		var side := Vector3(cos(a),0,sin(a))
		var out := Vector3(-sin(a),0,cos(a))
		var h := high*rng.randf_range(.55,1.2)
		var bend := out*h*rng.randf_range(.23,.92)
		var w := .004+.004*rng.randf()+high*.008
		var tone := Color.from_hsv(hue+rng.randf_range(-.028,.028),.57,rng.randf_range(.32,.51))
		var s := rng.randf()
		var k := pos.size()
		for e in [[-1.,0.],[1.,0.],[-.75,.5],[.75,.5],[0.,1.]]:
			pos.append(at+side*w*e[0]+Vector3(0,h*e[1]*(1.-.2*e[1]),0)+bend*e[1]*e[1])
			nor.append((Vector3(0,1.,0)+out*.35).normalized())
			uv.append(Vector2(e[0]*.5+.5,e[1]))
			uv2.append(Vector2(s,e[1]*e[1]))
			col.append(tone)
		idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3,k+2,k+4,k+3]))
	return _leafy(pos,nor,uv,uv2,col,idx)

func _grass():
	# Long grass where the mower does not go and reeds in the wet edge. In blocks, so only the near ones draw.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var leaf := Mats.sm("relay_leaf",{"mode":1})
	var short := tuft(38,.142,.724,.256,1)
	var long := tuft(25,.29,.628,.259,2)
	var reed := tuft(16,.87,.49,.243,3)
	for b in range(-9,10):
		var lo := []
		var hi := []
		var wet := []
		for i in int((3400 if absi(b)<6 else 900)*detail):
			var x := b*38.+rng.randf_range(-19.,19.)
			var z := rng.randf_range(368.6,491.4)
			if not open(x,z,-.8): continue
			var t := spot(x,z,rng.randf()*TAU)*Transform3D(Basis.from_scale(Vector3.ONE*rng.randf_range(.8,1.5)),Vector3(0,.04,0))
			if vnoise(x*.045,z*.045)>.56: hi.append(t)
			else: lo.append(t)
		for i in int(150*maxf(detail,.5)):
			var x := b*38.+rng.randf_range(-19.,19.)
			var s := 1. if rng.randf()<.5 else -1.
			wet.append(spot(x,stream_z(x)+s*(stream_half(x)+rng.randf_range(-.4,.8)),rng.randf()*TAU)*Transform3D(Basis.from_scale(Vector3.ONE*rng.randf_range(.55,1.2)),Vector3(0,.05,0)))
		Forge.many(root,"Grass%d" % b,short,leaf,lo,[],35.,false,.09,13.)
		if not hi.is_empty(): Forge.many(root,"LongGrass%d" % b,long,leaf,hi,[],53.,false,.13,18.)
		Forge.many(root,"Reeds%d" % b,reed,leaf,wet,[],130.)

static func vnoise(x: float, y: float) -> float:
	var h := func(a: float, b: float) -> float: return fposmod(sin(a*127.1+b*311.7)*43758.5453,1.)
	var i := floorf(x)
	var j := floorf(y)
	var u := smoothstep(0.,1.,x-i)
	var v := smoothstep(0.,1.,y-j)
	return lerpf(lerpf(h.call(i,j),h.call(i+1.,j),u),lerpf(h.call(i,j+1.),h.call(i+1.,j+1.),u),v)

# ------------------------------------------------------------------ homes
# ------------------------------------------------------------------ places to stop
func _seats():
	# Pergola: a bay of shade with a bench down each side and something climbing over it.
	var f := Forge.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	f.paint(TIMBER,.62)
	for x in [-4.4,0.,4.4]:
		for z in [-1.9,1.9]: f.box(Vector3(x,1.45,z),Vector3(.18,2.9,.18))
	for z in [-1.9,1.9]: f.box(Vector3(0,2.95,z),Vector3(10.2,.20,.12))
	for i in 21: f.box(Vector3(-4.9+i*.49,3.12,0),Vector3(.07,.16,4.9))
	f.paint(DARKWOOD,.6)
	for z in [-1.35,1.35]:
		for x in [-2.2,2.2]:
			f.box(Vector3(x,.46,z),Vector3(3.6,.07,.50))
			f.box(Vector3(x,.86,z+signf(z)*.24),Vector3(3.6,.44,.06))
			for s in [-1.6,1.6]: f.box(Vector3(x+s,.23,z),Vector3(.08,.44,.44))
	for i in 90:
		f.paint(Color.from_hsv(rng.randf_range(.24,.34),.55,rng.randf_range(.16,.34)),.8,0.,0.,Forge.SWAY)
		var z := rng.randf_range(-2.4,2.4)
		f.ball(Vector3(rng.randf_range(-5.,5.),3.22+rng.randf_range(-.10,.18)-(.5*rng.randf() if absf(z)>2. else 0.),z),Vector3(.34,.16,.30)*rng.randf_range(.7,1.4),7,5)
	for i in 34:
		f.paint([Color(.62,.46,.80),Color(.74,.62,.86)][i%2],.7,0.,0.,Forge.SWAY)
		f.ball(Vector3(rng.randf_range(-4.8,4.8),2.86-rng.randf()*.3,rng.randf_range(-2.1,2.1)),Vector3(.09,.20,.09),7,5)
	f.paint(WARM,.4,0.,3.2,Forge.LAMP)
	for x in [-3.,0.,3.]: f.ball(Vector3(x,2.55,0),Vector3(.13,.16,.13),12,8)
	f.paint(IRON,.5,.5)
	for x in [-3.,0.,3.]: f.rod(Vector3(x,2.70,0),Vector3(x,3.1,0),.012,.012,4,false)
	Crowd.still(f,Vector3(-2.7,-.04,-1.3),PI,0,Color(.52,.44,.34),1)
	Crowd.still(f,Vector3(-1.6,-.04,-1.3),PI,2,Color(.34,.40,.42),1)
	Crowd.still(f,Vector3(2.4,-.04,1.3),0.,1,Color(.44,.32,.26),1)
	f.paint(Color(.50,.48,.43),.85)
	f.box(Vector3(0,.03,0),Vector3(10.4,.10,5.4))
	Service.sign_(f,Service.QUIET,Vector3(5.3,1.5,-1.9),Vector2(1.6,.8),Basis(Vector3.UP,PI*.5),.55)
	var lamps := [[Vector3(-3,2.4,0),6.5,WARM,1.9],[Vector3(0,2.4,0),6.5,WARM,1.9],[Vector3(3,2.4,0),6.5,WARM,1.9]]
	var at := []
	for e in [[-46.,384.,.0],[-172.,402.,.4],[142.,392.,-.2],[34.,476.5,.1],[-76.,481.,0.],[262.,470.,.2],[-262.,384.,0.]]: at.append(spot(e[0],e[1],e[2],.03))
	Forge.many(root,"Pergolas",f.mesh(),art_mat(lamps),at,[],360.,true)
	for tr:Transform3D in at:
		var shelter:=Kit.collision_body(root,tr.origin,tr.basis)
		Kit.box_part(shelter,Vector3(0,.03,0),Vector3(10.4,.1,5.4))
		Kit.box_part(shelter,Vector3(0,3.1,0),Vector3(10.2,.18,4.89))
		for s in [-1.,1.]:
			for x in [-4.4,0.,4.4]:Kit.box_part(shelter,Vector3(x,1.45,s*1.9),Vector3(.18,2.9,.18))
			for x in [-2.2,2.2]:
				Kit.box_part(shelter,Vector3(x,.46,s*1.35),Vector3(3.6,.08,.5))
				Kit.box_part(shelter,Vector3(x,.85,s*1.59),Vector3(3.6,.46,.06))
	# Lamps along the walks: low bollards at the edges, taller posts with a hood at the crossings.
	var b := Forge.new()
	b.paint(IRON,.5,.5)
	b.rod(Vector3(0,0,0),Vector3(0,.62,0),.06,.05,10)
	b.rod(Vector3(0,.78,0),Vector3(0,.82,0),.14,.12,14)
	b.paint(WARM,.3,0.,4.,Forge.LAMP)
	b.rod(Vector3(0,.64,0),Vector3(0,.77,0),.05,.05,10)
	var posts := []
	for i in range(-64,65):
		var x := i*7.+2.
		for z in [424.5,435.5]:
			if z<430. and absf(absf(x)-24.)<2.4:continue
			if (i+int(z))%2==0: posts.append(spot(x,z))
	for i in range(-40,41):
		if absf(i*11.)>6.: posts.append(spot(i*11.,367.4))
		posts.append(spot(i*11.+5.,492.6))
	Forge.many(root,"Bollards",b.mesh(),art_mat([[Vector3(0,.70,0),2.6,WARM,1.2]]),posts,[],240.)
	for tr:Transform3D in posts:
		Kit.cylinder_part(arch.supports,tr*Vector3(0,.41,0),.089,.82,tr.basis)
	# the ground they light: one soft disc each, laid on the paving
	var disc := QuadMesh.new()
	disc.size = Vector2(6.4,6.4)
	disc.orientation = PlaneMesh.FACE_Y
	Forge.many(root,"BollardGlow",disc,Mats.sm("relay_glowdisc",{"tint":Color(1.,.66,.34),"power":.16}),posts.map(func(t): return t*Transform3D(Basis.IDENTITY,Vector3(0,.115,0))),[],170.)
	# Picnics, readers, a game of something on the grass.
	var p := Forge.new()
	p.paint(Color(.58,.26,.20),.9)
	p.box(Vector3(0,.06,0),Vector3(2.4,.03,1.8),Basis(Vector3.UP,.3))
	p.paint(Color(.72,.66,.52),.9)
	for i in 4: p.box(Vector3(-.9+i*.6,.078,0),Vector3(.12,.01,1.7),Basis(Vector3.UP,.3))
	p.paint(TIMBER,.7)
	p.box(Vector3(.5,.2,.3),Vector3(.42,.26,.30))
	Crowd.still(p,Vector3(-.5,-.42,.5),.4,0,Color(.62,.52,.36),1)
	Crowd.still(p,Vector3(.6,-.42,-.6),2.6,2,Color(.32,.42,.48),1)
	Crowd.still(p,Vector3(-1.6,.04,-1.3),-2.2,1,Color(.50,.30,.26))
	var lawn := []
	var r2 := RandomNumberGenerator.new()
	r2.seed = 71
	while lawn.size()<16:
		var x := r2.randf_range(-220.,240.)
		var z := r2.randf_range(374.,486.)
		if open(x,z,1.5): lawn.append(spot(x,z,r2.randf()*TAU))
	Forge.many(root,"Picnics",p.mesh(),art_mat([]),lawn,[],240.,true)

## Meridian. A roof, a counter, an oven, and eleven tables that have never matched.
func _cafe():
	var f := Forge.new()
	var at:=spot(CAFE_X,375.2)
	var furniture:=Kit.collision_body(root,at.origin,at.basis)
	Kit.box_part(furniture,Vector3(0,.05,3.),Vector3(22.,.12,20.))
	for x in [-6.4,-2.2,2.2,6.4]:
		for z in [-5.4,-.4]:Kit.box_part(furniture,Vector3(x,1.7,z),Vector3(.24,3.4,.24))
	Kit.box_part(furniture,Vector3(0,3.67,-2.7),Vector3(15.4,.18,8.),Basis(Vector3.RIGHT,-.10))
	f.paint(Color(.46,.44,.39),.85)
	f.box(Vector3(0,.05,3.),Vector3(22.,.12,20.))
	f.paint(TIMBER,.6)
	for x in [-6.4,-2.2,2.2,6.4]:
		for z in [-5.4,-.4]: f.box(Vector3(x,1.7,z),Vector3(.24,3.4,.24))
	# roof in two leaves, with the planks showing underneath
	for s in [0.,1.]:
		f.paint(Color(.30,.17,.11) if s==0. else TIMBER,.7)
		for i in 24: f.box(Vector3(-7.4+i*.645,3.72-.10*s,-2.7),Vector3(.62,.08,8.),Basis(Vector3.RIGHT,-.10))
	f.paint(DARKWOOD,.6)
	for z in [-5.4,-.4]: f.box(Vector3(0,3.42,z),Vector3(15.,.24,.16))
	# back wall, shelves, oven
	f.paint(Color(.56,.50,.40),.85)
	f.box(Vector3(0,1.6,-6.),Vector3(13.6,3.2,.24))
	f.paint(Color(1.,.86,.66),.4,0.,1.2,Forge.GOODS)
	f.panel(Vector3(-2.8,1.95,-5.85),Vector2(7.2,1.7))
	f.paint(Color(.42,.24,.16),.8)
	f.turned(Vector3(4.6,0,-4.7),[Vector2(1.3,0),Vector2(1.3,1.1),Vector2(1.1,1.7),Vector2(.6,2.1),Vector2(.2,2.3),Vector2(.2,3.5)],20)
	f.paint(Color(1.,.44,.12),.4,0.,3.4,Forge.PULSE)
	f.ball(Vector3(4.6,1.10,-3.62),Vector3(.44,.30,.26),14,8)
	# counter
	f.paint(DARKWOOD,.6)
	f.box(Vector3(-1.2,.55,-1.7),Vector3(8.6,1.1,.7))
	for i in 28: f.box(Vector3(-5.3+i*.305,.55,-1.32),Vector3(.20,1.,.05))
	f.paint(Color(.62,.45,.28),.35)
	f.box(Vector3(-1.2,1.13,-1.62),Vector3(8.9,.07,.95))
	for i in 12:
		f.paint([Color(.62,.38,.18),Color(.72,.50,.26),Color(.50,.28,.14)][i%3],.75)
		f.ball(Vector3(-4.6+(i%6)*.34,1.25+.10*(i/6),-1.7),Vector3(.17,.10,.12),9,6)
	f.paint(Color(.62,.60,.56),.25,.9)
	f.box(Vector3(1.6,1.42,-1.8),Vector3(.9,.52,.5))
	Crowd.still(f,Vector3(-2.6,.10,-2.6),PI,0,Color(.62,.58,.48),2)
	Crowd.still(f,Vector3(3.4,.10,-3.2),.6,1,Color(.36,.42,.36),2)
	# tables under a string of lamps
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for e in [[-7.6,4.6],[-3.9,7.2],[-7.2,10.4],[4.2,5.],[7.8,7.6],[4.4,10.6],[8.6,2.6]]:
		var c := Vector3(e[0],.10,e[1])
		Kit.cylinder_part(furniture,c+Vector3.UP*.74,.46,.055)
		Kit.cylinder_part(furniture,c+Vector3.UP*.36,.049,.72)
		f.paint(IRON,.5,.5)
		f.rod(c,c+Vector3(0,.72,0),.035,.035,8)
		f.rod(c,c+Vector3(0,.03,0),.28,.24,14)
		f.paint([TIMBER,Color(.60,.56,.48),Color(.30,.38,.34)][rng.randi()%3],.45)
		f.rod(c+Vector3(0,.72,0),c+Vector3(0,.76,0),.46,.46,20)
		f.paint(Color(.80,.78,.74),.3)
		f.turned(c+Vector3(.16,.76,.1),[Vector2(.03,0),Vector2(.05,.07),Vector2(.05,.08)],10)
		f.paint(WARM,.3,0.,3.4,Forge.LAMP)
		f.ball(c+Vector3(-.12,.84,-.05),Vector3(.035,.06,.035),8,5)
		for s in 3:
			var a := TAU*s/3.+rng.randf()
			var q := c+Vector3(cos(a)*.86,0,sin(a)*.86)
			var turn:=Basis(Vector3.UP,-a)
			Kit.box_part(furniture,q+Vector3.UP*.23,Vector3(.42,.46,.42),turn)
			Kit.box_part(furniture,q+turn.x*.19+Vector3.UP*.7,Vector3(.056,.46,.4),turn)
			f.paint(TIMBER if s%2 else IRON,.6)
			f.box(q+Vector3(0,.44,0),Vector3(.42,.05,.42),Basis(Vector3.UP,-a))
			f.box(q+Vector3(cos(a),0,sin(a))*.19+Vector3(0,.70,0),Vector3(.05,.46,.40),Basis(Vector3.UP,-a))
			for l in [[-.17,-.17],[.17,-.17],[-.17,.17],[.17,.17]]: f.rod(q+Vector3(l[0],0,l[1]),q+Vector3(l[0],.44,l[1]),.018,.018,5,false)
			if rng.randf()<.58: Crowd.still(f,q+Vector3(0,-.04,0),atan2(cos(a),sin(a)),rng.randi()%3,Color.from_hsv(rng.randf(),.28,rng.randf_range(.32,.52)),1)
	f.paint(DARKWOOD,.6)
	for p in [[-10.,1.],[10.,1.],[-10.,12.4],[10.,12.4]]: f.rod(Vector3(p[0],0,p[1]),Vector3(p[0],3.8,p[1]),.08,.06,8)
	for row in 4:
		var z := 1.4+row*3.6
		for i in 17:
			f.paint(WARM,.4,0.,3.6,Forge.LAMP)
			f.ball(Vector3(-10.+i*1.25,3.7-.75*sin(PI*i/16.),z),Vector3.ONE*.055,8,5)
		f.paint(IRON,.6)
		for i in 16: f.rod(Vector3(-10.+i*1.25,3.76-.75*sin(PI*i/16.),z),Vector3(-10.+(i+1)*1.25,3.76-.75*sin(PI*(i+1)/16.),z),.010,.010,4,false)
	Service.sign_(f,Service.CAFE,Vector3(-3.6,4.5,1.05),Vector2(4.,2.),Basis.IDENTITY,.75)
	Service.sign_(f,Service.BREAD,Vector3(4.4,4.3,1.05),Vector2(2.6,1.3),Basis.IDENTITY,.65)
	f.paint(DARKWOOD,.6)
	for x in [-5.2,-2.,3.4,5.4]: f.rod(Vector3(x,3.3,.9),Vector3(x,4.9,.95),.05,.05,6)
	var lamps := [[Vector3(-4,3.,-2.4),8.,WARM,2.6],[Vector3(2,3.,-2.4),8.,WARM,2.6],[Vector3(4.6,1.4,-2.8),5.,Color(1.,.5,.2),1.8],[Vector3(-6,3.2,6.),9.,WARM,1.6],[Vector3(6,3.2,6.),9.,WARM,1.6],[Vector3(0,3.2,9.),10.,WARM,1.4]]
	f.place(root,"CafeMeridian",art_mat(lamps),0.,true).transform = at
	arch.frame = at
	arch.block(Vector3(-1.2,.6,-2.),Vector3(9.,1.3,1.6))
	arch.block(Vector3(0,1.6,-6.),Vector3(13.6,3.2,.5))
	arch.frame = Transform3D.IDENTITY
	_lamp(at*Vector3(0,3.,-.2),16.,1.9)
	_lamp(at*Vector3(0,3.2,7.),15.,1.3)

## The lookout: a boarded deck by the telescope, with steps to sit on and the whole wheel overhead.
func _lookout():
	var f := Forge.new()
	f.paint(TIMBER,.64)
	for i in 34: f.box(Vector3(-5.2+i*.315,.05,0),Vector3(.29,.10,12.))
	f.paint(DARKWOOD,.6)
	for s in [-1.,1.]: f.box(Vector3(s*5.4,.09,0),Vector3(.18,.18,12.2))
	# tiered seats at the back
	for k in 3:
		f.paint(TIMBER,.62)
		f.box(Vector3(0,.42+k*.42,5.+k*.9),Vector3(9.4,.08,.9))
		f.paint(DARKWOOD,.7)
		f.box(Vector3(0,.21+k*.42,4.6+k*.9),Vector3(9.4,.42,.08))
		f.paint(WARM,.3,0.,1.6,Forge.LAMP)
		f.box(Vector3(0,.10+k*.42,4.54+k*.9),Vector3(9.2,.025,.02))
	for e in [[-3.4,5.0,.0,0],[-2.4,5.9,.42,2],[2.8,5.9,.42,1],[3.7,5.9,.42,0],[.8,6.8,.84,2]]:
		Crowd.still(f,Vector3(e[0],e[2]-.04,e[1]),.12*e[0],e[3],Color.from_hsv(fposmod(e[0]*.13,1.),.28,.44),1)
	# rail toward the water, and the instrument itself
	f.paint(IRON,.5,.5)
	# The path approaches from the right of the telescope. Leave the
	# same opening in the rendered fence and its two contact rails.
	var spans:=[[-5.2,.08],[2.68,5.2]]
	for span in spans:
		Works.railing(f,Vector3(span[0],.1,-6.),Vector3(span[1],.1,-6.),1.05,1.7)
	f.paint(WARM,.4,0.,1.6,Forge.LAMP)
	for x in [.08,2.68]:f.ball(Vector3(x,1.17,-6.),Vector3.ONE*.072,8,5)
	f.paint(IRON,.5,.5)
	f.paint(Color(.30,.32,.34),.4,.6)
	f.turned(Vector3(0,.1,-3.),[Vector2(.46,0),Vector2(.34,.10),Vector2(.13,.2),Vector2(.11,1.1),Vector2(.17,1.2),Vector2(.17,1.32)],18)
	f.paint(Color(.62,.47,.22),.25,.9)
	var tilt := Basis(Vector3.RIGHT,.62)
	f.rod(Vector3(0,1.58,-3.)+tilt*Vector3(0,0,.75),Vector3(0,1.58,-3.)+tilt*Vector3(0,0,-.95),.12,.17,18)
	f.rod(Vector3(0,1.58,-3.)+tilt*Vector3(0,0,1.),Vector3(0,1.58,-3.)+tilt*Vector3(0,0,.75),.055,.055,12)
	f.paint(Color(.02,.04,.07),.05,.2)
	f.rod(Vector3(0,1.58,-3.)+tilt*Vector3(0,0,-.95),Vector3(0,1.58,-3.)+tilt*Vector3(0,0,-.97),.155,.155,16)
	Service.sign_(f,Service.SCOPE,Vector3(-3.8,1.15,-5.7),Vector2(1.8,.9),Basis(Vector3.RIGHT,-.35),.6)
	f.paint(IRON,.5,.5)
	f.rod(Vector3(-3.8,.1,-5.85),Vector3(-3.8,1.,-5.75),.05,.05,6)
	# z -3 is the telescope, so the deck's middle sits 3 m past RingCity's anchor at 471.5
	var at := spot(SCOPE_X,473.,0.)
	var deck:=Kit.collision_body(root,at.origin,at.basis)
	Kit.box_part(deck,Vector3(0,.05,0),Vector3(10.65,.1,12.))
	for k in 3:
		var height:=.46+k*.42
		Kit.box_part(deck,Vector3(0,height*.5,5.+k*.9),Vector3(9.4,height,.9))
	Kit.cylinder_part(deck,Vector3(0,.77,-3.),.15,1.34)
	Kit.rail_part(deck,Vector3(0,1.58,-3.)+tilt.z,Vector3(0,1.58,-3.)-tilt.z*.96,.14)
	for span in spans:
		for h in [.68,1.15]:Kit.rail_part(deck,Vector3(span[0],h,-6.),Vector3(span[1],h,-6.),.05)
	f.place(root,"Lookout",art_mat([[Vector3(-3,1.,4.),6.,WARM,1.2],[Vector3(3,1.,4.),6.,WARM,1.2]]),0.,true).transform = at
	# notice boards at the path ends
	var g := Forge.new()
	g.paint(DARKWOOD,.6)
	for x in [-.9,.9]: g.box(Vector3(x,.95,0),Vector3(.10,1.9,.10))
	g.box(Vector3(0,1.96,0),Vector3(2.3,.08,.5))
	Service.sign_(g,Service.ORCHARD,Vector3(0,1.42,.05),Vector2(1.7,.85),Basis.IDENTITY,.6)
	Service.sign_(g,Service.POND,Vector3(0,1.42,-.05),Vector2(1.7,.85),Basis(Vector3.UP,PI),.6)
	Forge.many(root,"Notices",g.mesh(),art_mat([[Vector3(0,1.9,1.),3.,WARM,.9],[Vector3(0,1.9,-1.),3.,WARM,.9]]),[spot(-13.,424.,0.),spot(58.,436.6,0.),spot(-96.,436.6,0.),spot(168.,424.,.0)],[],160.,true)

func _lamp(at: Vector3, reach: float, power: float):
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = WARM
	l.light_energy = power
	l.omni_range = reach
	l.omni_attenuation = 1.
	l.light_specular = .2
	l.light_cull_mask = RingCity.MASK
	l.distance_fade_enabled = true
	l.distance_fade_begin = 80.
	l.distance_fade_length = 30.
	root.add_child(l)

static func petal_drift(host:Node3D,trees:Array,variant:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=751+variant
	for airborne in [false,true]:
		var f:=Forge.new()
		for j in (33 if airborne else 120):
			var v:=Vector3(cos(2.4*j),0,sin(2.4*j))
			var p:=v*rng.randf_range(.34,3.88)
			p.y=.051+rng.randf_range(0.,.009)
			f.paint(Color(1.,rng.randf(),rng.randf()))
			var rot:=Basis(Vector3.UP,j*2.4)*Basis(Vector3.RIGHT,-1.57 if not airborne else -.33)
			f.panel(p,Vector2(.039,.061)*rng.randf_range(.56,1.32),rot)
		Forge.many(host,"PetalFall" if airborne else "Windrows",f.mesh(),Mats.sm("relay_blossom",{"drift":airborne}),trees,[],48.,false,6.,32.)

static func spring_walk(host:Node3D,body:StaticBody3D,runs:Array,w:float,beds:Array):
	# The arcades, cab bays, crossings and the axial cycle lane stay paved.
	var lawn:=Forge.new()
	var verge:=Forge.new()
	var grass:=Forge.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=8127
	var crowns:=[[],[]]
	var blades:=[]
	for tr:Transform3D in runs:
		lawn.at=tr
		verge.at=tr
		for sign_ in [-1.,1.]:
			var z:float=sign_*6.74
			for cut in [Vector2(-w*.5+1.,-2.9),Vector2(10.3,w*.5-1.)]:
				var x:float=(cut.x+cut.y)*.5
				lawn.paint(Color.WHITE)
				lawn.box(Vector3(x,.043,z),Vector3(cut.y-cut.x,.044,3.04))
				verge.paint(Color("8c9082"),.52,.29)
				for edge in [-1.,1.]:
					verge.box(Vector3(x,.055,z+edge*1.54),Vector3(cut.y-cut.x,.047,.071))
					verge.box(Vector3(x+(cut.y-cut.x)*edge*.5,.055,z),Vector3(.086,.047,3.11))
				for j in int((cut.y-cut.x)*6.):
					var a:=rng.randf_range(cut.x+.25,cut.y-.25)
					blades.append(tr.translated_local(Vector3(a,.057,z+rng.randf_range(-1.24,1.24))).rotated_local(Vector3.UP,j*2.4))
			for x in [-34.,-8.4,12.6,34.]:
				var tree:=tr.translated_local(Vector3(x,.064,z)).rotated_local(Vector3.UP,rng.randf()*TAU)
				var h:=rng.randf_range(.93,1.19)
				crowns[rng.randi()%2].append(tree.scaled_local(Vector3(1.,h,1.)))
	lawn.place(host,"OrchardLawns",Mats.sm("relay_meadow",{"floor_r":RingCity.LF}))
	verge.place(host,"FlushEdging",Mats.sm("relay_prop"))
	grass.paint(Color("4e6536"))
	grass.rod(Vector3.UP*.883,Vector3.UP*.918,2.55,2.56,24)
	var plants:=preload("res://scripts/relay_botany.gd")
	for j in 24:plants.tuft(grass,Vector3(sin(j*2.4)*1.97,.91,cos(j*2.4)*1.97),.29+.19*cos(j)*cos(j),j%3,7)
	Forge.many(host,"TreeGardens",grass.mesh(),Mats.sm("relay_prop"),beds,[],82.,true)
	Forge.many(host,"VergeGrass",tuft(35,.163,.46,.242,748),Mats.sm("relay_leaf",{"mode":1}),blades,[],52.,false,.35,34.)
	for v in 2:
		var m:=tree(2,86+v)
		var leaf:=Mats.sm("relay_leaf",{"petals":.80-.11*v,"petal":Color("ffc1d4") if v else Color("ffdee3")})
		for t:Transform3D in crowns[v]:
			Kit.rail_part(body,t.origin+t.basis.y.normalized()*.24,t*m[2],.25)
		Forge.many(host,"YoshinoWood%d"%v,m[0],bark_material(),crowns[v],[],260.,true,0.,62.)
		Forge.many(host,"YoshinoFlowers%d"%v,m[1],leaf,crowns[v],[],266.,true,1.,62.)
		petal_drift(host,crowns[v],v)

