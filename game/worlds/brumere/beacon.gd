extends RefCounted
## Saltwater Bay. Pier chainage runs south from the end of the coast road.
## Deck heights are independent of the triangulated beach and moving surf.
const Batch = preload("batch.gd")
const Forgings = preload("quay_forgings.gd")
const Burner = preload("burner_light.gd")
const Type = preload("rail_type.gd")
const Instruments = preload("instruments.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const DECK := 4.18
const FOOT := Vector3(0,DECK,112)
const IRON := Color("273238")
const INK := Color("18252c")
const VERDIGRIS := Color("315b56")
const GILT := Color("c18f54")
const OXIDE := Color("84442e")
const PALE := Color("cabca1")
const STONE := Color("897b68")
const RED := Color("883729")
const WOOD := Color("70503b")
const LAMP := Color("ffc174")
const HEMP := Color("aa8763")

class Sweep extends Node3D:
	func _process(dt: float) -> void:
		rotation.y = fposmod(rotation.y+.258*dt,TAU)

var batch: Batch
var detail: int

func build(b: Batch, lod: int) -> void:
	batch = b
	detail = lod
	_deck()
	if detail<2: Forgings.bind(batch,detail==0)
	_tower()
	if lod < 2:
		for s: float in BOTH:
			_rail(Vector3(5.31*s,DECK,-8),Z,102.)
			_rail(Vector3(5.31*s,DECK,94.21),X*s,10.5)
			_rail(Vector3(15.8*s,DECK,94.2),Z,35.6)
			for z: float in [1.,21.,41.,61.,81.]: _lantern(Vector3(4.88*s,DECK,z),s)
			for z: float in [96.,128.]: _lantern(Vector3(14.8*s,DECK,z),s)
			for z: float in [99.,106.,114.,122.]: _bollard(Vector3(s*14.8,DECK,z))
		_rail(Vector3(-15.8,DECK,129.8),X,31.6)
		_derrick(Vector3(11.51,DECK,102.4))
		if lod == 0:
			_cargo(Vector3(-3.79,DECK,29.))
			_cargo(Vector3(3.72,DECK,69.))
			_cargo(Vector3(-10.66,DECK,99.))
			_cargo(Vector3(11.7,DECK,117.9))
	batch = null

func _drum(p: Vector3, dia: float, h: float, color: Color, finish := "iron") -> void:
	batch.part("cylinder",p,Vector3(dia,h,dia),color,finish)

func _lamp(p: Vector3, power: float, radius: float) -> void:
	if detail > 0: return
	var light := OmniLight3D.new()
	light.position = p+batch.shift
	light.omni_range = radius
	light.light_color = Color("ffbd76")
	light.light_energy = power
	light.light_volumetric_fog_energy = .66
	light.distance_fade_enabled = true
	light.distance_fade_begin = 35. if radius<11. else 170.
	light.distance_fade_length = 24.
	batch.root.add_child(light)

func _deck() -> void:
	var middle := Vector3(0,DECK-.235,43.)
	var quay := FOOT-Y*.46
	batch.box(middle-Y*.04,Vector3(11.,.39,102.),INK)
	batch.box(quay,Vector3(32.,.92,36.),STONE,"stone")
	if detail == 0:
		batch.solid(middle,Vector3(11.,.47,102.))
		batch.solid(quay,Vector3(32.,.92,36.))
	if detail < 2:
		if not batch.palette.has("quay"):
			var boards := ShaderMaterial.new()
			boards.shader = preload("quay.gdshader")
			boards.set_shader_parameter("jetty",preload("atlas.gd").PIER)
			boards.set_shader_parameter("worn",preload("res://worlds/jing/materials/weathered_planks_diff_2k.jpg"))
			boards.set_shader_parameter("slope",preload("res://worlds/jing/materials/weathered_planks_nor_gl_2k.jpg"))
			boards.set_shader_parameter("gloss",preload("res://worlds/jing/materials/weathered_planks_rough_2k.jpg"))
			batch.palette.quay = boards
		# Stagger the plank ends over the stringers. Only the underlying
		# continuous slab collides so a shoe never snags on an expansion joint.
		for i in 300:
			var z := -8.+(i+.5)*.34
			var cut := 1.36 if i%2 else -1.36
			var tone := WOOD.lerp(STONE,(hash(i)%27)*.018)
			for s: float in BOTH:
				batch.box(Vector3((s*5.5+cut)*.5,DECK-.055,z),Vector3(5.492-s*cut,.11,.332),tone,"quay")
		for s: float in BOTH:
			batch.box(Vector3(s*5.41,3.907,43.),Vector3(.25,.48,102.),IRON,"iron")
			batch.box(Vector3(s*.73,DECK+.014,43.),Vector3(.076,.047,101.9),GILT,"brass")
			batch.box(Vector3(s*15.8,DECK-.37,112.),Vector3(.49,.85,36.),IRON,"iron")
			for z: float in [94.2,129.8]:
				batch.box(Vector3(s*10.51,DECK-.31,z),Vector3(10.88,.74,.49),IRON,"iron")
	else:
		batch.box(middle+Y*.178,Vector3(11.,.11,102.),WOOD,"wood")
	if detail > 2: return
	if detail==0 and not batch.palette.has("tide_iron"):
		var material := ShaderMaterial.new()
		material.shader = preload("tide_iron.gdshader")
		material.set_shader_parameter("scale_map",preload("wear/rusty_metal_06_diff_1k.jpg"))
		material.set_shader_parameter("pits",preload("wear/rusty_metal_06_nor_gl_1k.jpg"))
		material.set_shader_parameter("salt_map",preload("wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
		batch.palette.tide_iron = material
		batch.palette.meshes.trestle_shoes = _pile_shoes()
		batch.palette.meshes.trestle_bolt = _tie_bolt()
		batch.palette.lip_drops = _lip_drops()
		var lamp := MultiMesh.new()
		lamp.mesh = batch.palette.lip_drops.mesh
		lamp.transform_format = MultiMesh.TRANSFORM_3D
		lamp.instance_count = 1
		lamp.custom_aabb = AABB(Vector3(-.01,-3.41,-.01),Vector3(.02,3.42,.02))
		lamp.set_instance_transform(0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0037),Vector3.ZERO))
		batch.palette.lamp_drop = lamp
	for i in 17:
		var z := i*8.
		var half := 4.64 if z < 94. else 14.8
		batch.box(Vector3(0,3.48,z),Vector3(2.*half+.91,.49,.49),IRON,"iron")
		for s: float in BOTH:
			var post := Vector3(half*s,0,z)
			if detail==0:
				batch.part("pipe",post-Y*8.2,Vector3(.85,23.78,.85),Color("485151"),"tide_iron")
				if z>=24.:
					# All wet piers share a single stream. No per-drop nodes,
					# physics or processing when the player leaves the collar.
					var drops := MultiMeshInstance3D.new()
					drops.multimesh = batch.palette.lip_drops
					drops.position = post+batch.shift
					drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					drops.visibility_range_end = 7.
					batch.root.add_child(drops)
			else:
				_drum(post-Y*8.2,.85,23.78,INK)
			if detail == 0: batch.solid(post-Y*8.2,Vector3(.81,23.78,.81))
			if detail >= 2: continue
			_drum(post+Y*3.,1.19,.59,IRON)
			_drum(post+Y*.43,1.04,.22,OXIDE,"tide_iron" if detail==0 else "iron")
			var joints: Batch
			if detail==0:
				joints = batch.detail(post+Y*1.71-Z*2.3,34.)
				joints.part("trestle_shoes",post,Vector3.ONE,Color.WHITE,"tide_iron",Basis(Y,PI if s<0 else 0.))
			if i == 0 or i == 12: continue
			# Opposite cheeks of the same pin. Two 190 mm webs leave
			# room for the spacer between them instead of intersecting.
			var mid := post-Z*4.+Y*1.715
			for a: float in BOTH:
				var dir := Z*3.555+Y*1.285*a
				var axis := dir.normalized()
				var frame := Basis(X,axis,X.cross(axis))
				var centre := mid+X*(.106*a*s)
				batch.part("box",centre,Vector3(.19,2.*dir.length(),.173),
					Color("96543b"),"tide_iron" if detail==0 else "iron",frame)
				if detail==0:
					# Strap two spliced sections of each folded member.
					for end: float in BOTH:
						var strap := centre+dir*end*.541
						joints.part("formed",strap,Vector3(.211,.345,.197),Color("5e5447"),"iron",frame)
						for d: float in BOTH:
							joints.part("shaft",strap+axis*.103*d,Vector3(.062,.249,.062),PALE,"iron",Basis(Z,PI*.5))
			var root := post+Y*.43-X*s*.43
			var head := post-X*3.4*s+Y*3.37
			var v := (head-root).normalized()
			var rail := Basis(Z,v,Z.cross(v))
			batch.part("box",(root+head)*.5,Vector3(.33,root.distance_to(head),.26),
				Color("525851"),"tide_iron" if detail==0 else "iron",rail)
			if detail==0:
				joints.part("trestle_bolt",mid,Vector3.ONE,Color.WHITE,"iron")
				var clamp := (root+head)*.5
				joints.part("formed",clamp,Vector3(.372,.472,.294),Color("6c4935"),"iron",rail)
				for d: float in BOTH:
					joints.part("shaft",clamp+v*d*.141,Vector3(.085,.433,.085),PALE,"iron",Basis(X,PI*.5))
				joints.part("formed",head-Y*.098,Vector3(.612,.133,.574),Color("68554a"),"iron")

func _lip_drops() -> MultiMesh:
	var material := ShaderMaterial.new()
	material.shader = preload("lip_drop.gdshader")
	material.set_shader_parameter("jetty",preload("atlas.gd").PIER)
	material.set_shader_parameter("tide",preload("terrain.gd").TIDE)
	material.render_priority = -12
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = material
	var drops := MultiMesh.new()
	drops.mesh = ball
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	drops.instance_count = 56
	drops.custom_aabb = AABB(Vector3(-.56,-.57,-.56),Vector3(1.12,.9,1.12))
	var rng := RandomNumberGenerator.new()
	rng.seed = 352749
	for i in drops.instance_count:
		var angle := (i+rng.randf_range(-.33,.33))*TAU/drops.instance_count
		var size := rng.randf_range(.0017,.0046)
		var pos := X.rotated(Y,angle)*rng.randf_range(.532,.534)+Y*.285
		drops.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),pos))
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	return drops

func _pile_shoes() -> ArrayMesh:
	# One indexed casting shared by every iron pile. The lower knee faces
	# the centre of the pier. Corroded straps sit proud of the column.
	var f := preload("res://scripts/relay_forge.gd").new()
	for h: float in [.43,3.]:
		var collar := Y*h
		var r := .52 if h<1. else .595
		var height := .126 if h<1. else .252
		f.paint(Color("69523f").srgb_to_linear())
		for d: float in BOTH:
			f.rod(collar+Y*(height-.022)*d,collar+Y*(height+.019)*d,r+.019,r+.019,24)
		for i in 10:
			var n := X.rotated(Y,i*TAU/10.)
			if absf(n.z)>.9: continue
			f.paint(Color("aa9780").srgb_to_linear())
			f.rod(collar+n*(r-.013),collar+n*(r+.042),.041,.037,6)
		for d: float in BOTH:
			# Side clevis plates grip the incoming diagonal above the water.
			var pivot := collar+Z*.566*d
			for t: float in BOTH:
				f.paint(Color("67594a").srgb_to_linear())
				f.bevel(pivot+X*.238*t-Z*.047*d,Vector3(.069,.323,.372),Basis.IDENTITY,.02)
				f.paint(Color("b09365").srgb_to_linear())
				f.rod(pivot+X*.268*t,pivot+X*.303*t,.091,.091,12)
				f.paint(Color("8e8674").srgb_to_linear())
				f.rod(pivot+X*.299*t,pivot+X*.36*t,.062,.06,6)
			f.paint(Color("333736").srgb_to_linear())
			f.rod(pivot-X*.343,pivot+X*.343,.046,.046,10)
	f.paint(Color("5e5045").srgb_to_linear())
	for d: float in BOTH:
		var pivot := Vector3(-.572,.558,d*.201)
		f.bevel(pivot,Vector3(.428,.354,.068),Basis(Z,-.71),.024)
	f.paint(Color("9b8765").srgb_to_linear())
	f.rod(Vector3(-.572,.558,-.276),Vector3(-.572,.558,.276),.068,.068,6)
	return f.mesh()

func _tie_bolt() -> ArrayMesh:
	var f := preload("res://scripts/relay_forge.gd").new()
	f.paint(Color("654333").srgb_to_linear())
	f.rod(-X*.018,X*.018,.116,.116,16)
	for t: float in BOTH:
		f.paint(Color("6c6252").srgb_to_linear())
		f.bevel(X*.219*t,Vector3(.048,.293,.328),Basis(X,PI*.25),.015)
		f.paint(Color("ad8c5a").srgb_to_linear())
		f.rod(X*.24*t,X*.266*t,.12,.12,16)
		f.paint(Color("9d9584").srgb_to_linear())
		f.rod(X*.264*t,X*.333*t,.079,.072,6)
	f.paint(Color("353938").srgb_to_linear())
	f.rod(-X*.357,X*.357,.038,.038,10)
	return f.mesh()

func _rail(p: Vector3, axis: Vector3, length: float) -> void:
	var q := p+axis*length
	var bays := ceili(length/2.87)
	var pitch := length/bays
	var step := axis*pitch
	if detail == 0:
		batch.solid((p+q)*.5+Y*.607,axis.abs()*length+Vector3(.147,1.215,.147))
	var fittings: Batch
	for i in bays+1:
		var a := p+step*i
		if detail==0 and i<bays and i%5==0:
			fittings=batch.detail(a+step*(.5*mini(5,bays-i))+Y*.68,24.)
		# The end returns share the uprights of the two lengthwise
		# rails. Take up the extra 210 mm only at the landing.
		var neck := p.z<0. and i==bays
		if neck: a+=axis*.21
		if axis.z>.5 or (i>0 and i<bays):
			Forgings.post(batch,fittings,a,axis)
		if i == bays: continue
		var span:=step+axis*.21 if p.z<0. and i==bays-1 else step
		Forgings.span(batch,fittings,a,span)
		if detail>0: continue
		if axis.z > .5 and i%6 == 3:
			var ring := a+step*.5+Y*.828-X*signf(p.x)*.142
			var face:=-X*signf(p.x)
			batch.part("quay_throw_ring",ring,Vector3.ONE,Color.WHITE,"salt_iron",Basis(Y.cross(face),Y,face))

func _lantern(p: Vector3, s: float) -> void:
	if detail==0: batch.footprint(p,.99,.99,.64,1.,0.,Vector2(.42,.42))
	_drum(p+Y*.43,.42,.86,INK)
	_drum(p+Y*2.27,.166,4.46,IRON)
	if detail == 0: batch.solid(p+Y*2.25,Vector3(.36,4.5,.36))
	var light := p-X*s*.778+Y*3.847
	batch.rod(p+Y*4.48,light+Y*.635-X*s*.147,.063,IRON,"iron")
	batch.rod(p+Y*3.84,light+Y*.64+X*s*.27,.035,GILT)
	_drum(light,.437,.716,LAMP,"glow")
	_drum(light-Y*.39,.531,.122,GILT,"brass")
	batch.part("cone",light+Y*.5,Vector3(.689,.29,.689),VERDIGRIS,"brass")
	if detail > 0: return
	if p.z<94.:
		var drip := MultiMeshInstance3D.new()
		drip.multimesh = batch.palette.lamp_drop
		drip.position = light+Vector3(-s*.20,-.451,.08)+batch.shift
		drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drip.visibility_range_end = 8.
		batch.root.add_child(drip)
	for j in 6:
		var offset := X.rotated(Y,j*PI/3.)*.226
		batch.rod(light+offset-Y*.371,light+offset+Y*.368,.024,INK,"iron")
	for h: float in [.148,.744,.87,3.73,4.46]: _drum(p+Y*h,.465 if h<1. else .264,.09,GILT,"brass")
	batch.part("sphere",p+Y*4.613,Vector3.ONE*.276,GILT,"brass")
	_lamp(light-Y*.31,5.6,10.)

func _bollard(p: Vector3) -> void:
	_drum(p+Y*.089,.83,.178,IRON)
	_drum(p+Y*.398,.415,.634,INK)
	_drum(p+Y*.756,.635,.192,OXIDE,"brass")
	if detail == 0:
		batch.solid(p+Y*.428,Vector3(.633,.856,.633))
		for j in 3:
			batch.part("torus",p+Y*(.238+j*.099),Vector3(.624,.945,.624),HEMP,"rope")
		if p.z == 106. or p.z == 122.:
			var b: Batch = batch.detail(p,23.)
			var out := X*signf(p.x)
			var end := p-out*1.397+Z*.775
			_coil(b,end,signi(int(p.x)))

func _coil(b: Batch, p: Vector3, hand:=0) -> void:
	var key:="hawser_"+str(hand)
	if not b.palette.meshes.has(key):
		b.palette.meshes[key]=_hawser(hand)
	b.part(key,p,Vector3.ONE,HEMP,"rope")
	b.footprint(p,.97,.91,.68,.86)

# One swept length, including the hanging lead from the bollard. The
# inner turn climbs onto the bottom flake; the free end drops to the deck.
static func _hawser(hand:int) -> ArrayMesh:
	var path:=PackedVector3Array()
	var mirror:=-1. if hand<0 else 1.
	if hand!=0:
		for j in 16:
			path.append(Vector3(1.121*mirror,.426,-.775).bezier_interpolate(
				Vector3(1.11*mirror,.297,-.387),Vector3(.55*mirror,.03,-.391),
				Vector3(.0,.03,-.391),j/16.))
	for j in 317:
		var t:=j/40.
		var a:=t*TAU
		var r:=.391-.066*minf(4.,minf(t,9.-t))
		# Contract the rising turn so both neighbouring turns can pass.
		r-=.041*sin(PI*clampf(t-4.,0.,1.))
		var rise:=smoothstep(4.,5.,t)
		var y:=.03+.061*rise+.002*sin(3.2*a)*rise
		path.append(Vector3(-mirror*r*sin(a)*(1.+.042*sin(3.*a)),y,-r*cos(a)))
	var end:=path[-1]
	for i in range(1,19):
		path.append(end.bezier_interpolate(Vector3(-.07*mirror,.137,-.49),
			Vector3(-.18*mirror,.151,-.26),Vector3(-.296*mirror,.146,.019),i/18.))
	end=path[-1]
	for i in range(1,19):
		path.append(end.bezier_interpolate(Vector3(-.342*mirror,.15,.174),
			Vector3(-.315*mirror,.028,.455),Vector3(-.13*mirror,.03,.593),i/18.))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length:=.0
	var stride:=13
	for i in path.size():
		var tangent:=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var side:=tangent.cross(Y).normalized()
		var up:=side.cross(tangent)
		if i>0:length+=path[i].distance_to(path[i-1])
		for j in stride:
			var a:=TAU*j/(stride-1)
			var n:=cos(a)*up+sin(a)*side
			var radius:=.032+.0016*sin(3.*a+length*77.)
			var point:=path[i]+n*radius*Vector3(1.,.885,1.)
			st.set_normal(n)
			st.set_uv(Vector2(length,a))
			st.set_uv2(Vector2(2.,0.))
			st.add_vertex(point)
			if i>0 and j>0:
				var k:=i*stride+j
				for index in [k-stride-1,k-1,k-stride,k-stride,k-1,k]:st.add_index(index)
	# Close the two cut ends with a fan, without crossing the UV seams.
	for i in range(1,stride-2):
		var k:=(path.size()-1)*stride
		for index in [0,i,i+1,k,k+i+1,k+i]:st.add_index(index)
	return st.commit()

func _cargo(p: Vector3) -> void:
	var b: Batch = batch.detail(p+Y,31.)
	var inward := -X*signf(p.x)
	for j in 3:
		var q := p+Y*.591+Z*(j-1)*1.465
		batch.box(q,Vector3(1.381,1.178,1.311),WOOD,"wood")
		batch.solid(q,Vector3(1.381,1.178,1.311))
		for s: float in BOTH:
			batch.box(q+Z*.528*s,Vector3(1.42,1.224,.081),IRON,"iron")
			var a := q+X*.721*s
			batch.beam(a-Y*.55-Z*.51,a+Y*.55+Z*.51,.044,.11,STONE,"wood")
			for h: float in [-.52,.52]:
				batch.box(a+Y*h,Vector3(.067,.087,1.283),STONE,"wood")
		var face := q+inward*.694
		for k in range(-3,4):
			b.box(face+Z*k*.169,Vector3(.018,1.128,.162),WOOD.lightened(.026*posmod(k+2*j,5)),"wood")
		var tag := face+Y*.238-Z*.212+inward*.019
		b.box(tag,Vector3(.011,.262,.409),Color("b9a177"),"paper")
		b.box(tag+Y*.104+inward*.007,Vector3(.003,.007,.392),RED,"enamel")
		var shipment: String = ["CAPEHAVEN", "BELFORD", "VERDANT"][j]
		var docket := "%s\nLOT %03d  •  IX\n%d LB" % [shipment,421+absi(roundi(p.z))+j,72+19*j]
		Instruments.print_mark(b,tag+inward*.0058,inward,Y,docket,.367,.068,INK,false)
		for side: float in BOTH:
			var stud := tag+Z*side*.183-Y*.112
			b.rod(stud,stud+inward*.018,.011,IRON,"iron")
		for s: float in BOTH:
			for h: float in [-.513,.513]:
				var pin := face+Vector3(0.,h,s*.523)
				b.rod(pin,pin+inward*.077,.025,IRON,"iron")
			var hinge := face+Y*.133+Z*s*.533
			b.box(hinge+inward*.031,Vector3(.038,.196,.164),INK,"iron")
			b.rod(hinge-Z*.086+inward*.07,hinge+Z*.086+inward*.07,.032,GILT,"brass")
			b.part("torus",hinge-Y*.079+inward*.08,Vector3(.159,.218,.154),GILT,"brass",Basis(Z,PI*.5))
		for k in range(-3,4):
			b.box(q+Y*.596+X*k*.193,Vector3(.188,.019,1.298),WOOD.lightened(.024*(j+k+3)),"wood")
	for j: float in [-.53,.53]:
		var q := p+Y*1.776+Z*j
		batch.solid(q,Vector3(.89,1.16,.89))
		_cask(b,q)
	var top := p+Y*1.197
	var desk := top-Z*1.465
	var chest := top+Z*1.465
	if p.x>0.:
		desk = top+Z*1.465
		chest = top-Z*1.465
	_coil(b,p+inward*1.253+Z*.185)
	_manifest(b,desk,inward)
	if p.x>0.:
		var lid := preload("goods.gd").place(b,"chest",chest,1.04,-PI*.5)
		preload("goods.gd").parcels(b,lid,-1.42)
	else:
		_trunk(b,chest,inward)

func _cask(b: Batch, p: Vector3) -> void:
	# One shared, bowed oak shell with a ring of staves and a recessed lid.
	if not b.palette.meshes.has("cask"):
		var shell := SurfaceTool.new()
		shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 24:
			for j in 9:
				var h := (j-4)*.145
				for k in 2:
					var f := Z.rotated(Y,(i+k)*TAU/24.)
					shell.set_normal((f+Y*h*.34).normalized())
					shell.set_uv(Vector2((i+k)/24.,j*.125))
					shell.add_vertex(f*(.476-h*h*.17)+Y*h)
				if j==0: continue
				var t := i*18+(j-1)*2
				for v in [0,2,1,1,2,3]: shell.add_index(t+v)
		b.palette.meshes["cask"] = shell.commit()
	batch.part("cask",p,Vector3.ONE,OXIDE,"wood")
	_drum(p+Y*.559,.835,.034,WOOD,"wood")
	for h: float in [-.522,-.229,.229,.522]:
		var r := .491-h*h*.17
		_drum(p+Y*h,r*2.,.082,IRON)
		for j in 8:
			var dir := Z.rotated(Y,j*PI*.25)
			var holder := p+Y*h+dir*(r-.015)
			b.rod(holder,holder+dir*.029,.018,GILT,"brass")
	for j in 24:
		var dir := Z.rotated(Y,j*PI/12.)
		for h: float in [-1.,1.]:
			b.beam(p+dir*.477,p+Y*.29*h+dir*.462,.006,.008,INK,"wood")
			b.beam(p+Y*.29*h+dir*.462,p+Y*.58*h+dir*.418,.006,.008,INK,"wood")
	b.part("cylinder",p+Y*.584+X*.17,Vector3(.093,.031,.093),GILT,"brass")

func _manifest(b: Batch, p: Vector3, toward: Vector3) -> void:
	# A hurricane lantern over a leather-bound register, pen, stamp and
	# dark glass ink bottle. Keep the source just clear of the brass cage.
	var foot := p-toward*.417-Z*.239
	for y: float in [.041,.116,.389,.431]:
		b.part("cylinder",foot+Y*y,Vector3(.275,.064,.275),GILT if y<.41 else IRON,"brass")
	var centre := foot+Y*.252
	b.part("sphere",centre,Vector3(.21,.308,.21),Color.WHITE,Burner.glass(b.palette))
	for j in 6:
		var dir := X.rotated(Y,PI*j/3.)*.127
		b.rod(centre+dir-Y*.139,centre+dir+Y*.139,.012,INK,"iron")
	b.part("cone",foot+Y*.49,Vector3(.315,.105,.315),VERDIGRIS,"brass")
	b.part("torus",foot+Y*.618,Vector3(.22,.173,.21),GILT,"brass",Basis(Y,1.09)*Basis(X,PI*.5))
	var book := p+toward*.209-Z*.084
	Burner.sync_spill(b.task(centre+toward*.145+Z*.045,book,Color("ffd497"),.96,1.87,64.,.065,WOOD,.648),centre)
	b.box(book+Y*.013,Vector3(.515,.026,.737),RED,"leather")
	b.rod(book-X*.246+Y*.031,book+X*.246+Y*.031,.031,RED,"leather")
	for s: float in BOTH:
		var page := book+Z*s*.175
		b.box(page+Y*.051,Vector3(.472,.051,.329),PALE,"paper")
		b.box(page+Y*.079,Vector3(.475,.007,.334),Color("e0cb9e"),"paper")
		for j in 3:
			b.box(page+Y*(.036+j*.013),Vector3(.474,.002,.331),STONE,"paper")
		var left := s*toward.x>0.
		var heading := "SALTWATER  IX" if left else "CUSTOMS  •  07"
		var lines := "SHIP       BERTH\nKESTREL      04\nWREN         07\nHALCYON      02\nPETREL       12\nMERIDIAN     06\nSABLE        09\nMAUDE        01\nVALIANT      10\nREDWING      08"
		if not left: lines = "CARGO        LB\nTOOL STEEL   72\nLAMP OIL     91\nBRASS WIRE  110\nSPICE        22\nOAK BEAMS   310\nPINE TAR     50\nFLAX         28\nCOTTON       41\nINDIGO       17"
		Instruments.print_mark(b,page+Y*.08272-toward*.196,Y,-toward,heading,.29,.04,RED)
		Instruments.print_mark(b,page+Y*.08272+toward*.022,Y,-toward,lines,.293,.035,INK,false)
		for j in range(1,6):
			b.box(page+Y*.0836+toward*(j*.07-.153),Vector3(.001,.001,.295),Color("bd9f82"),"paper")
		b.box(page+Y*.084-toward*.165,Vector3(.004,.002,.31),RED,"paper")
	var pen := book-Z*.161+Y*.095-toward*.184
	var tip := book+Z*.013+Y*.095+toward*.196
	var axis := (tip-pen).normalized()
	b.rod(pen,tip,.011,VERDIGRIS,"enamel")
	b.rod(tip-axis*.041,tip,.012,GILT,"brass")
	b.rod(tip,tip+axis*.034,.005,INK,"iron")
	b.rod(pen,pen+axis*.027,.012,GILT,"brass")
	var ink := p+Z*.274-toward*.293
	b.part("cylinder",ink+Y*.056,Vector3(.147,.112,.147),INK,"bottle")
	b.part("cylinder",ink+Y*.123,Vector3(.094,.04,.094),VERDIGRIS,"bottle")
	b.part("cylinder",ink+Y*.156,Vector3(.076,.032,.076),WOOD,"wood")
	var seal := ink+toward*.218
	b.part("cylinder",seal+Y*.026,Vector3(.116,.047,.116),GILT,"brass")
	b.part("sphere",seal+Y*.113,Vector3(.077,.174,.077),RED,"wood")
	b.part("cylinder",book+Z*.227+Y*.089,Vector3(.066,.012,.066),RED,"wax")
	b.part("torus",book+Z*.227+Y*.096,Vector3(.062,.037,.062),RED,"wax")

func _trunk(b: Batch, p: Vector3, toward: Vector3) -> void:
	b.box(p+Y*.215,Vector3(.643,.43,.906),Color("543226"),"leather")
	b.box(p+Y*.436,Vector3(.671,.026,.919),INK,"iron")
	b.box(p+Y*.511,Vector3(.656,.126,.919),Color("75432d"),"leather")
	for s: float in BOTH:
		var strap := p+Z*.294*s
		b.box(strap+Y*.292,Vector3(.679,.584,.074),RED,"leather")
		var catch := strap+Y*.391+toward*.348
		b.box(catch,Vector3(.023,.158,.104),GILT,"brass")
		b.box(catch+toward*.013,Vector3(.013,.101,.067),INK,"iron")
		b.rod(catch-Z*.056+toward*.035,catch+Z*.056+toward*.035,.018,GILT,"brass")
		for h: float in [.049,.526]:
			var corner := p+Y*h+Z*.419*s+toward*.313
			b.box(corner,Vector3(.057,.081,.093),GILT,"brass")
			b.rod(corner,corner+toward*.043,.013,IRON,"iron")
		b.rod(p+Y*.576+Z*.114*s,p+Y*.655+Z*.087*s,.019,GILT,"brass")
	b.rod(p+Y*.655-Z*.087,p+Y*.655+Z*.087,.022,INK,"leather")
	var packet := p-toward*.499+Z*.084
	b.box(packet+Y*.119,Vector3(.283,.238,.729),PALE,"paper")
	for z in [-.206,.206]:
		b.box(packet+Y*.12+Z*z,Vector3(.289,.247,.014),WOOD,"rope")

func _derrick(p: Vector3) -> void:
	_drum(p+Y*.18,3.14,.36,IRON)
	_drum(p+Y*1.3,1.64,2.36,OXIDE,"iron")
	_drum(p+Y*2.55,2.643,.35,IRON)
	var heel := p+Y*3.
	var tip := heel+Vector3(8.23,5.,0)
	var crown := p+Vector3(-1.45,9.6,0)
	var hook := tip-Y*4.71
	if detail == 0: batch.solid(p+Y*1.478,Vector3(2.48,2.956,2.32))
	for s: float in BOTH:
		var side := Z*.63*s
		batch.beam(heel+side-X*.66,crown+side,.36,.36,IRON,"iron")
		batch.beam(heel+side+X*1.31,crown+side,.24,.24,OXIDE,"iron")
		batch.beam(heel+side,tip+side,.27,.28,OXIDE,"iron")
		batch.beam(heel+side+Y,tip+side+Y,.24,.24,IRON,"iron")
		batch.rod(crown+side,tip+side+Y,.071,GILT)
		batch.rod(tip+side*.31,hook+side*.31,.046,IRON,"iron")
		for i in 12:
			var u := heel.lerp(tip,i/12.)+side
			var v := heel.lerp(tip,(i+1)/12.)+side
			batch.beam(u+(Y if i%2 else Vector3.ZERO),v+(Vector3.ZERO if i%2 else Y),.14,.136,OXIDE,"iron")
	batch.rod(tip-Z*.823,tip+Z*.823,.546,IRON,"iron")
	batch.rod(hook-Z*.379,hook+Z*.379,.33,GILT)
	batch.part("torus",hook-Y*.595,Vector3.ONE*.951,GILT,"brass",Basis(X,PI*.5))
	batch.box(heel-X*1.746+Y*1.03,Vector3(2.319,2.18,2.342),VERDIGRIS,"iron")
	for s: float in BOTH:
		batch.box(heel-X*1.75+Y*1.31+Z*s*1.173,Vector3(1.75,.763,.066),LAMP,"glow")
		for j in 5: batch.box(heel-X*(1.+j*.376)+Y*1.31+Z*s*1.226,Vector3(.062,.774,.062),INK,"iron")
	batch.box(heel-X*1.74+Y*2.214,Vector3(2.728,.199,2.667),IRON,"iron")

func _tower() -> void:
	# A battered stone drum, cast iron galleries, and a copper-capped
	# lantern. The submerged rock leg continues below the timber deck.
	_drum(FOOT-Y*11.,15.48,22.,INK,"stone")
	_drum(FOOT+Y*.547,15.32,1.094,STONE,"stone")
	_drum(FOOT+Y*2.969,13.99,4.129,RED,"brick")
	_drum(FOOT+Y*5.21,14.49,.626,STONE,"stone")
	if detail == 0:
		for i in 8: batch.solid(FOOT+Y*2.61,Vector3(13.88,5.22,2.71),PI*i/8.)
		for i in 8: batch.solid(FOOT+Y*.54,Vector3(15.03,1.08,2.991),PI*i/8.)
	# The diminishing radius is continuous through each change of paint.
	for i in 5:
		var bottom := 6.41-.538*i
		var color := PALE if i%2==0 else RED
		var kind := "sea_tower_%d" % i
		if not batch.palette.meshes.has(kind):
			var shell := CylinderMesh.new()
			shell.radial_segments = 48
			shell.rings = 0
			shell.height = 1.
			shell.top_radius = .5*(bottom-.538)/bottom
			batch.palette.meshes[kind] = shell
		var p := FOOT+Y*(8.16+i*5.28)
		batch.part(kind,p,Vector3(bottom*2.,5.28,bottom*2.),color,"stone" if i%2==0 else "brick")
		if detail > 1: continue
		_drum(p+Y*2.58,bottom*2.-.862,.182,STONE,"stone")
		for j in 4:
			var yaw := (j+.5*(i%2))*PI*.5
			var f := Z.rotated(Y,yaw)
			var pane := p+f*(bottom-.249)
			batch.box(pane,Vector3(1.356,2.831,.417),IRON,"iron",yaw)
			batch.box(pane+f*.231,Vector3(.966,2.429,.066),LAMP if (i+j)%3 else INK,"glow" if (i+j)%3 else "glass",yaw)
			batch.box(pane+f*.283-Y*1.423,Vector3(1.81,.228,.621),STONE,"stone",yaw)
			batch.box(pane+f*.296,Vector3(.07,2.551,.071),IRON,"iron",yaw)
			for h: float in [-.64,0.,.66]:
				batch.box(pane+f*.294+Y*h,Vector3(.99,.074,.082),IRON,"iron",yaw)
	var platform := FOOT+Y*32.68
	_drum(platform-Y*.826,8.97,1.573,INK)
	_drum(platform,12.14,.593,VERDIGRIS,"brass")
	_drum(platform+Y*.293,12.36,.145,GILT,"brass")
	_drum(platform+Y*.917,7.36,1.238,IRON)
	var lens := platform+Y*3.889
	_drum(lens,2.85,4.659,LAMP,"glow")
	_drum(lens+Y*2.531,8.56,.416,IRON)
	batch.part("cone",lens+Y*4.431,Vector3(8.674,3.702,8.674),VERDIGRIS,"brass")
	_drum(lens+Y*6.615,.861,1.437,IRON)
	_drum(lens+Y*7.906,.138,3.821,GILT,"brass")
	batch.part("sphere",lens+Y*8.91,Vector3.ONE*.523,GILT,"brass")
	if detail > 2: return
	if not batch.palette.has("lantern_pane"):
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(.58,.69,.72,.23)
		glass.roughness = .15
		glass.metallic = .42
		batch.palette.lantern_pane = glass
	var balcony: Batch
	if detail==0: balcony=batch.detail(platform+Y*1.23,27.)
	for i in 16:
		var t := i*PI*.125
		var f := Z.rotated(Y,t)
		var m := Z.rotated(Y,t+PI/16.)
		var q := Z.rotated(Y,t+PI*.125)
		batch.rod(lens+f*3.563-Y*2.405,lens+f*3.563+Y*2.41,.102,IRON,"iron")
		batch.box(lens+m*3.479,Vector3(1.382,4.869,.04),Color.WHITE,"lantern_pane",t+PI/16.)
		batch.beam(platform+f*3.87-Y*2.54,platform+f*5.81-Y*.261,.46,.38,IRON,"iron")
		var rail := platform+f*5.731
		if detail==2:
			batch.rod(rail+Y*.247,rail+Y*1.891,.072,INK,"iron")
			for h:float in [1.27,1.777]:
				batch.rod(rail+Y*h,platform+q*5.731+Y*h,.071,GILT)
			continue
		var shoe:=rail+Y*.365
		Forgings.post(batch,balcony,shoe,Y.cross(f),1.222)
		Forgings.span(batch,balcony,shoe,(q-f)*5.731,1.222)
		batch.rod(lens+Y*2.571+f*4.317,lens+Y*6.266,.071,GILT)
		batch.rod(lens+f*3.563-Y*2.15,lens+q*3.563+Y*2.15,.041,OXIDE)
		batch.rod(lens+f*3.563,lens+q*3.563,.05,GILT)
	for j in range(-7,8):
		_drum(lens+Y*j*.298,3.572-absf(j)*.062,.216,Color("ffe7b8"),"glow")
	_sweep(lens)
	if detail < 2: _entry()

func _entry() -> void:
	var door := FOOT-Z*7.466
	batch.box(door+Y*2.32,Vector3(4.14,4.632,2.),STONE,"stone")
	batch.box(door+Y*2.42-Z*1.061,Vector3(3.,4.086,.187),INK,"iron")
	if detail == 0: batch.solid(door+Y*2.28,Vector3(4.14,4.56,2.22))
	for s: float in BOTH:
		var leaf := door+Vector3(s*.69,2.17,-1.168)
		batch.box(leaf,Vector3(1.32,3.592,.092),VERDIGRIS,"wood")
		for y: float in [-.839,.167,1.072]:
			batch.box(leaf+Y*y-Z*.053,Vector3(.99,.767,.047),IRON,"iron")
		batch.part("torus",leaf-X*s*.473-Z*.131,Vector3.ONE*.28,GILT,"brass",Basis(X,PI*.5))
		var post := door+Vector3(s*1.744,0,-1.242)
		_drum(post+Y*2.23,.389,4.451,IRON)
		_drum(post+Y*.591,.634,1.171,INK)
		for y: float in [.156,1.11,3.81,4.214]: _drum(post+Y*y,.553,.151,GILT,"brass")
		_drum(post+Y*3.328-Z*.327,.451,.841,LAMP,"glow")
		_lamp(post+Y*2.95-Z*.611,4.8,7.8)
	for j in 3:
		var size := Vector3(4.2-j*.31,.166,1.746-j*.473)
		var p := door+Vector3(0,.083+j*.166,-1.715+j*.236)
		batch.box(p,size,STONE,"stone")
		if detail == 0: batch.solid(p,size)
	batch.box(door+Vector3(0,4.52,-.319),Vector3(4.98,.437,3.52),VERDIGRIS,"brass")
	if detail == 0:
		_fogbell()
		var board := door+Vector3(0,4.536,-2.109)
		batch.box(board,Vector3(4.362,.622,.139),INK,"iron")
		for h: float in [-.29,.29]:
			batch.box(board+Y*h-Z*.084,Vector3(4.413,.036,.041),GILT,"brass")
		var face := Basis(Y,PI)
		Type.border(batch,board-Z*.0695,face,4.362,.622)
		Type.cast(batch,board-Z*.0695,face,"SALTWATER   •   IX",Type.ROMAN,3.77,.296,.027)
	for i in 13:
		var q := Z.rotated(Y,i*PI/7.)
		var p := FOOT+q*6.917
		batch.rod(p+Y,p+Y*5.,.19,IRON,"iron")
		for h: float in [1.18,4.777]: _drum(p+Y*h,.568,.289,GILT,"brass")

func _fogbell() -> void:
	# Boiler house fog signal, suspended from a cantilever with twin
	# counterbraces. The bell hangs clear of the lower stone course.
	var out := Vector3(-.79,0,-.613).normalized()
	var axis := out.cross(Y)
	var head := FOOT+out*9.03+Y*11.5
	for s: float in BOTH:
		var p := head+axis*.716*s
		batch.beam(p+out*.732,p-out*3.851,.28,.291,IRON,"iron")
		batch.beam(p,p-out*3.213-Y*3.89,.205,.267,VERDIGRIS,"iron")
		batch.rod(p+out*.55,p-out*3.936+Y*3.29,.057,GILT)
		batch.rod(p,p-out*1.52+Y*1.52,.045,IRON,"iron")
	batch.rod(head-axis*1.17,head+axis*1.17,.171,OXIDE,"brass")
	batch.rod(head,head-Y*.671,.175,IRON,"iron")
	batch.part("sphere",head-Y*.927,Vector3(1.427,.859,1.427),GILT,"brass")
	_drum(head-Y*1.28,1.425,.77,OXIDE,"brass")
	batch.part("cone",head-Y*1.258,Vector3(2.14,1.619,2.14),GILT,"brass")
	_drum(head-Y*2.067,2.23,.167,GILT,"brass")
	_drum(head-Y*2.162,1.967,.054,INK)
	batch.rod(head-Y*2.,head-Y*2.499,.072,IRON,"iron")
	batch.part("sphere",head-Y*2.5,Vector3.ONE*.263,OXIDE,"brass")

# The lens focuses into two opposing cones. The local spotlights scatter
# through volumetric fog. A soft additive shell lets a sweep remain visible
# from the shore beyond the high-resolution fog volume.
func _sweep(lens: Vector3) -> void:
	var rotor := Sweep.new()
	rotor.name = "Fresnel"
	rotor.position = lens+batch.shift
	rotor.rotation.y = .81
	batch.root.add_child(rotor)
	_lamp(lens,14.,13.)
	var shaft := CylinderMesh.new()
	shaft.radial_segments = 28
	shaft.top_radius = 1.42
	shaft.bottom_radius = 12.63
	shaft.height = 238.
	shaft.cap_bottom = false
	shaft.cap_top = false
	var mist := ShaderMaterial.new()
	mist.shader = Shader.new()
	mist.shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
varying float range_t;
void vertex() {
	range_t = clamp(.5-VERTEX.y/238.,0.,1.);
}
void fragment() {
	float edge = max(.0,dot(VIEW,NORMAL));
	float beam = pow(edge,2.5)*exp(-4.3*range_t);
	ALBEDO = vec3(1.,.76,.414);
	ALPHA = .39*beam*(1.-smoothstep(270.,820.,-VERTEX.z));
}
"""
	shaft.material = mist
	for s: float in BOTH:
		var axes := Basis(Y,(0. if s>0. else PI))*Basis(X,-.069)
		var glow := MeshInstance3D.new()
		glow.mesh = shaft
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.basis = axes*Basis(X,PI*.5)
		glow.position = -axes.z*119.
		rotor.add_child(glow)
		if detail == 0:
			var ray := SpotLight3D.new()
			ray.basis = axes
			ray.position = -axes.z*2.16
			ray.spot_angle = 6.5
			ray.spot_range = 224.
			ray.spot_attenuation = 1.48
			ray.spot_angle_attenuation = 2.8
			ray.light_color = Color("ffdc95")
			ray.light_energy = 35.
			ray.light_volumetric_fog_energy = 3.64
			rotor.add_child(ray)
