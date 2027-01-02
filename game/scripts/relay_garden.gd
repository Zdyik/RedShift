extends RefCounted
## The residential terrace: a park with homes round it and the far side of the wheel for a sky. Everything the
## market is not: timber, water, leaves, lamps low enough to read by, nobody selling anything but bread.
## Metres from the lift along the ring, station z, like relay_district.gd; the floor here is RingCity.LF.
## Kept open: the three walks, the lift doors, the cafe counter, the telescope and Ines's cart.
const DetailGrid = preload("res://scripts/relay_detail_grid.gd")
const Air = preload("res://scripts/local_air.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Bank = preload("res://scripts/station_bank.gd")
const Canopy = preload("res://scripts/relay_canopy.gd")
const Nursery = preload("res://scripts/relay_nursery.gd")
const Bakery = preload("res://scripts/meridian_bakery.gd")
const Furniture = preload("res://scripts/relay_furniture.gd")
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
const WaveField = preload("res://scripts/water_field.gd")
var waves: WaveField
var detail := 1.
var _shade: Image

static func spot(x: float, z: float, yaw := 0., up := 0.) -> Transform3D:
	var j := roundf(x/FACET)
	return RingCity.Tf(j*RingCity.STEP,RingCity.LF,z)*Transform3D(Basis(Vector3.UP,yaw),Vector3(x-j*FACET,up,0))

static func stream_z(x: float) -> float: return 462.+14.*sin(x*.017)+5.*sin(x*.043)
static func stream_half(x: float) -> float: return 2.4+.9*sin(x*.031+1.)+.5*sin(x*.083)

func build(architecture, terrace: Node3D, detail_ := 1., lawn: ShaderMaterial = null, loading = null):
	arch = architecture
	detail = detail_
	root = Node3D.new()
	root.name = "Garden"
	terrace.add_child(root)
	_stream()
	if loading: await loading.step()
	_trees(lawn)
	if loading: await loading.step()
	_beds()
	if loading: await loading.step()
	await _grass(lawn,loading)
	if loading: await loading.step()
	_seats()
	if loading: await loading.step()
	_glasshouses()
	if loading: await loading.step()
	_flowering_banks()
	if loading: await loading.step()
	_cafe()
	if loading: await loading.step()
	_lookout()
	if detail>.8:_rill_air()

func _rill_air():
	# Long axis follows each bend of the stream. Sunlit crowns and bridge
	# arches cut the direct light, leaving the neighbouring walks clear.
	for i in range(-4,5):
		var x:=i*81.
		var yaw:=-atan2(stream_z(x+20.)-stream_z(x-20.),40.)
		var v:=Air.pocket(root,Vector3.ZERO,Vector3(68.,10.8,22.),
			.00155 if absi(i)%2==0 else .00116,Color("cee0e6"),2.,float(i)*.84)
		v.add_to_group(&"relay_high_fog")
		v.name="RillAir%d"%i
		v.transform=spot(x,stream_z(x)-1.3,yaw,4.25)
	# Moisture stays close to the spillway. No emissive fill is needed
	# beneath the tree shadows.
	for x:float in [-28.,47.]:
		var low:=Air.pocket(root,Vector3.ZERO,Vector3(19.,2.6,8.2),.0031,Color("cddedf"),2.,x*.13)
		low.add_to_group(&"relay_high_fog")
		low.transform=spot(x,stream_z(x),0.,1.04)

static func art_mat(lamps: Array, more := {}) -> ShaderMaterial:
	return Works.lit(lamps,{"art":load("res://assets/ui/signs/sheet_works.png"),"wear":.25,"grime":.45}.merged(more))

# The two conservatories stand on existing frames. At Moonwell the ribs
# spring from the arches over the upper walks. Across the stream they fork
# from the timber pergola, leaving the seats and the bank unobstructed.
const CALYX_FRAME:=Color("e6d9b8")
const CALYX_DARK:=Color("164446")
const CALYX_BRASS:=Color("ba7843")
const CALYX_LIGHT:=Color("a2f0de")
const UP:=Vector3.UP

func _glasshouses():
	var glaze:=StandardMaterial3D.new()
	glaze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glaze.cull_mode=BaseMaterial3D.CULL_DISABLED
	glaze.albedo_color=Color(.48,.83,.81,.38)
	glaze.roughness=.17
	glaze.metallic=.27
	glaze.metallic_specular=.69
	var metal:=Mats.sm("relay_prop",{"wear":.12,"grime":.19})
	for large:bool in [true,false]:
		var frame:=Forge.new()
		var glass:=Forge.new()
		var transform:=spot(0.,407.5) if large else spot(-76.,481.,0.,.03)
		var centre:=UP*10.31 if large else Vector3(0,6.85,-4.63)
		var span:=Vector3(28.9,10.08,13.72) if large else Vector3(14.2,6.85,10.21)
		var count:=48 if large else 36
		var gauge:=.16 if large else .114
		var rows:=[]
		for i in count:
			var a:=TAU*i/count
			var lobe:=.5-.5*cos(a*(8. if large else 6.))
			var ray:=Vector3(cos(a),0.,sin(a))
			var profile:=[]
			# A high scalloped eave gathers into a raised open lantern.
			for q:Vector3 in [Vector3(1.,0.,1.),Vector3(.932,.209,.72),Vector3(.773,.55,.43),
				Vector3(.549,.824,.21),Vector3(.329,.945,.03),Vector3(.202,.968,0.),Vector3(.177,1.066,0.)]:
				var radius:=q.x+.065*q.z*lobe
				profile.append(centre+span*(ray*radius+UP*(q.y+.21*lobe*q.z)))
			rows.append(profile)
		for i in count:
			var row:Array=rows[i]
			var next:Array=rows[(i+1)%count]
			var main:=i%3==0
			for j in 6:
				var a:Vector3=row[j]
				var b:Vector3=next[j]
				var c:Vector3=row[j+1]
				var d:Vector3=next[j+1]
				# Translucent clerestory with ceramic sun fins at the eaves.
				var fin:=j==5 or (j==0 and i%6 in [1,2,3,4])
				var layer:Forge=frame if fin else glass
				var normal:Vector3=(b-a).cross(c-a).normalized()
				var k:=layer._pos.size()
				layer.paint(CALYX_DARK if j==5 else CALYX_FRAME,.36,.32)
				for point:Vector3 in [a,b,c,d]:
					layer._v(point,normal,Vector2(point.x,point.z),Vector2.ONE*1000.)
				layer._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
				if fin:
					# The soffit faces the park, not the sky.
					for point:Vector3 in [a,b,c,d]:
						layer._v(point,-normal,Vector2(point.x,point.z),Vector2.ONE*1000.)
					layer._idx.append_array(PackedInt32Array([k+4,k+5,k+6,k+5,k+7,k+6]))
				frame.paint(CALYX_FRAME if main else CALYX_DARK,.38,.48)
				frame.rod(a,c,gauge*(1.05 if main else .37),-1.,6,false)
				if j in [0,2,4,5]:
					frame.paint(CALYX_BRASS if j in [0,5] else CALYX_DARK,.35,.68)
					frame.rod(a,b,gauge*(1.12 if j==0 else .49),-1.,6,false)
				if j in [0,5]:
					frame.paint(CALYX_LIGHT,.23,.21,1.41,Forge.LAMP)
					frame.rod(a-UP*gauge,b-UP*gauge,gauge*.32,-1.,5,false)
				if j==5:
					frame.paint(CALYX_FRAME,.46,.38)
					frame.rod(c,d,gauge*.71,-1.,6,false)
			if main:
				var bearing:Vector3=row[1]
				var sign_z:=1. if bearing.z>centre.z else -1.
				var foot:=Vector3(clampf(roundf(bearing.x/4.)*4.,-20.,20.),9.41,sign_z*6.5)
				if not large:foot=Vector3(roundf(bearing.x/11.)*4.4,3.135,sign_z*1.9)
				var fork:=foot.lerp(bearing,.57)-UP*.48
				frame.paint(CALYX_DARK,.37,.43)
				frame.rod(foot,fork,gauge*1.66,gauge,8)
				frame.paint(CALYX_FRAME,.37,.42)
				frame.rod(fork,bearing,gauge,gauge*.64,7,false)
				frame.rod(fork,row[2],gauge*.73,gauge*.44,6,false)
				frame.paint(CALYX_BRASS,.37,.65)
				frame.rod(fork,row[0],gauge*.53,gauge*.39,6,false)
				_pendant_garden(frame,row[0],i)
		var title:="Moonwell" if large else "Rill"
		frame.place(root,title+"Conservatory",metal,324.,true).transform=transform
		glass.place(root,title+"Skylights",glaze,324.,false).transform=transform

func _pendant_garden(frame:Forge,point:Vector3,index:int):
	var basket:=point-UP*(1.15+.56*sin(index*1.78))
	frame.paint(CALYX_BRASS,.45,.47)
	frame.rod(basket,point,.039,.022,5,false)
	frame.rod(basket-UP*.4,basket,.31,.684,12)
	frame.paint(WARM,.33,.12,1.28,Forge.LAMP)
	frame.rod(basket-UP*.453,basket-UP*.39,.246,.312,12)
	for j in 14:
		var direction:=Vector3(cos(j*2.4),0,sin(j*2.4))
		var tip:=basket+direction*(.865+.198*sin(j*4.37))-UP*(.6+.537*sin(index+j*5.11))
		var colour:=Color("689442") if j%3==0 else Color("236348")
		Botany.blade(frame,colour,basket+direction*.486,tip,direction.cross(UP)*.188,UP*.61)
		if j%4==0:
			frame.paint(Color("cf78a9"),.74)
			frame.rod(tip-UP*.44,tip,.023,.099,6)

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
	# Extra rings resolve chipped rims where the hard and worn strata meet.
	rock.ball(Vector3.ZERO,Vector3.ONE,18,11)
	var faces:=[Vector3(.19,.93,.05),Vector3(-.58,.67,.37),Vector3(.77,.21,-.45),Vector3(.23,.31,.89)]
	for j in rock._pos.size():
		var pt:=rock._pos[j]
		var n:=rock._nor[j]
		var bedding:=pt.y+.128*pt.x-.212*pt.z+.105*sin(4.*pt.x+index)
		var split:=1.-smoothstep(.02,.17,absf(bedding-.08*index))
		var eroded:=split*(.036+.039*cos(3.21*pt.z+index))
		pt*=.943+.057*sin(pt.x*5.+float(index)*2.8)*cos(pt.z*4.+pt.y)-eroded
		n=(n+UP*.24*split*signf(bedding-.08*index)).normalized()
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var m := PlaneMesh.new()
	m.subdivide_width = 1023
	m.subdivide_depth = 79 if detail>=.9 else 39
	var mi := MeshInstance3D.new()
	mi.name = "Stream"
	mi.mesh = m
	mi.custom_aabb = AABB(Vector3(-720.,189.,438.),Vector3(1440.,80.,48.))
	var mat := preload("res://scripts/relay_finish.gd").material("relay_water",3,{"flow":.84,"lit":.6})
	if waves: waves.bind(mat,.04)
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
			var scallop:=sin(.67*x+s*2.4)*.5+.5
			var r := rng.randf_range(.21,.47)+.24*scallop
			var zz: float = stream_z(x)+s*(stream_half(x)+rng.randf_range(-.18,.44)+.22*sin(.58*x))
			var stone:=spot(x+rng.randf_range(-.2,.2),zz,rng.randf()*TAU)*Transform3D(Basis.from_scale(Vector3(r*1.25,r*rng.randf_range(.43,.96),r)),Vector3(0,.10,0))
			var entrance:=false
			for bx in BRIDGES:
				if absf(x-bx)<1.43+r*1.25:
					entrance=true
					break
			if not entrance:stones.append(stone)
		x += step*rng.randf_range(.8,1.5)
	var sets:=[[],[],[]]
	for j in stones.size():sets[posmod(j*23+j/5,3)].append(stones[j])
	var profile:=Bank.new(false)
	var shale:=Bank.shingle(false,waves)
	var reflection:=Mats.sm("station_edge_echo",{"line":.06})
	for j in sets.size():
		var b:=_shingle(j)
		_stone_surface(b,sets[j])
		var frames: Array=[]
		var vertices:PackedVector3Array=b.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for tr:Transform3D in sets[j]:
			var frame:=Bank.coordinates(tr,3760.)
			frames.append(frame)
			profile.stone(vertices,0,18,11,tr,frame,tr.basis.y.length())
		DetailGrid.many(root,"BankStones%d"%j,b,shale,sets[j],frames,212.,true,0.,54.)
		if detail>=.65:
			DetailGrid.many(root,"BankEcho%d"%j,b,reflection,sets[j],[],16.,false,.6,20.)
	mat.set_shader_parameter("bank_profile",ImageTexture.create_from_image(profile.data))
	# Footbridges: two boards wide and a handrail, where the paths want to cross.
	var g := Forge.new()
	g.paint(TIMBER,.62,0.,0.,Forge.TIMBER)
	for i in 21:
		var a := (i-10)*.40
		g.box(Vector3(0,.62-.0042*a*a*4.,a),Vector3(2.6,.07,.36),Basis(Vector3.RIGHT,a*.034))
	g.paint(DARKWOOD,.6,0.,0.,Forge.TIMBER)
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
	DetailGrid.many(root,"Footbridges",g.mesh(),art_mat([[Vector3(0,1.6,-3.4),6.,WARM,1.2],[Vector3(0,1.6,3.4),6.,WARM,1.2]]),spots,[],380.,true)

# ------------------------------------------------------------------ trees
# A fluted collar and tapering buttresses. Keep the same fork, collision
# envelope and placement sequence as the original trunks.
static func _collar(f:Forge,lean:Vector3,fork:float,r:float,seed_:int,rng:RandomNumberGenerator):
	var segments:=26
	var first:=f._pos.size()
	for level in 5:
		var y:float=[-.105,.035,r*.86,r*1.87,fork*.53][level]
		var flare:float=[1.31,1.24,1.09,1.,.94][level]
		for i in segments:
			var a:=TAU*i/segments
			var arm:=pow(maxf(0.,cos(a*5.+seed_)),2.)
			var fluting:=.019*sin(9.*a+seed_+2.1*y)+.014*cos(5.*a+seed_*.72-.54*y)
			var reach:=r*(flare+.047*sin(a*3.+seed_+y)+arm*.39*(1.-smoothstep(.01,r*2.,y))+fluting)
			var ray:=Vector3(cos(a),0,sin(a))
			var v:=lean*(y/fork)+ray*reach+UP*y
			var n:Vector3=(ray+UP*(flare-.92)+ray.cross(UP)*.18*cos(a*5.+seed_)).normalized()
			f._v(v,n,Vector2(a*r,y),Vector2.ONE)
			if level==0:continue
			var k:=first+level*segments+i
			var q:=first+level*segments+(i+1)%segments
			f._idx.append_array(PackedInt32Array([k-segments,q-segments,k,q-segments,q,k]))
	for i in 5:
		var a:float=(TAU*i-seed_)/5.+rng.randf_range(-.087,.087)
		var ray:=Vector3(cos(a),0,sin(a))
		var heel:=r*(ray*1.23+UP*.33)
		var knuckle:=r*(ray*2.08+ray.cross(UP)*(.42*sin(i*2.36))+.055*UP)
		f.rod(ray*r*.38+UP*r*1.45,heel,r*.48,r*.355,9,false)
		f.rod(heel.lerp(knuckle,-.11),knuckle,r*.352,r*.177,8,false)
		f.rod(knuckle.lerp(heel,.13),knuckle+ray*r*(.57+.29*cos(i))-.119*UP,r*.182,r*.036,6,false)
		var side:=ray.cross(UP)
		var kink:=heel.lerp(knuckle,.59)+side*r*.54
		var point:=kink+side*r*(.84+.37*cos(seed_+i))+ray*r*.21
		point.y=-.056
		f.rod(heel,kink,r*.183,r*.123,7,false)
		f.rod(kink.lerp(heel,.09),point,r*.131,r*.032,6,false)

## Stock 0–5: oak, birch, cherry, orange, weeping willow, ginkgo.
static func tree(stock: int, seed: int) -> Array:
	var kind := stock
	if stock==Nursery.WILLOW:kind=0
	if stock==Nursery.GINKGO:kind=1
	var rng := RandomNumberGenerator.new()
	rng.seed = seed*31+kind
	var f := Forge.new()
	var bark: Color = [Color(.24,.18,.13),Color(.66,.64,.58),Color(.27,.17,.15),Color(.30,.22,.15)][kind]
	# Keep the first branch at the exact support but vary crown profile
	# and the bark tint driving the species-specific white birch shader.
	if stock==Nursery.GINKGO:bark=Color("605443")
	elif stock==Nursery.WILLOW:bark=Color("514939")
	var tall: float = [9.5,12.,5.4,3.8][kind]
	var fork: float = [.30,.38,.28,.34][kind]*tall
	var wide: float = [4.6,2.1,3.4,1.7][kind]
	if stock==Nursery.GINKGO:wide*=1.24
	if stock==Nursery.WILLOW:wide*=1.07
	var thick: float = [.42,.17,.24,.11][kind]
	f.paint(bark,.9)
	var lean := Vector3(rng.randf_range(-.3,.3),0,rng.randf_range(-.3,.3))
	var top := lean+Vector3(0,fork,0)
	_collar(f,lean,fork,thick,seed,rng)
	f.rod(lean*.5+Vector3(0,fork*.5,0),top,thick*.92,thick*.80,19,true)
	# Old cut branch stubs meet the existing collar just above the buttresses.
	for j in 3:
		var a:=2.4*j+seed*.49
		var ray:=Vector3(cos(a),0,sin(a))
		var u:=.29+.17*j+.046*sin(seed*2.+j)
		var base:=top*u+ray*thick*.74
		var end:=base+(ray+UP*.48)*thick*(.52+.31*sin(seed+a))
		f.rod(base,end,thick*.29,thick*.21,10,true)
		f.paint(bark.lightened(.19),.86)
		f.rod(end,end+(end-base)*.049,thick*.169,thick*.159,10,true)
		f.paint(bark,.9)
	var blobs := []
	var limbs: int = [7,9,6,5][kind]
	for i in limbs:
		var a := 2.4*i+rng.randf()*.7
		var u := (i+.5)/limbs
		var out := wide*(sin(PI*lerpf(.28,.92,u)))*rng.randf_range(.75,1.05) if kind!=1 else wide*lerpf(1.,.35,u)*rng.randf_range(.8,1.1)
		var y := lerpf(fork*1.25,tall*.92,u)
		var base := top+Vector3(0,(tall-fork)*.78*u,0)
		var tip := lean+Vector3(cos(a)*out,y,sin(a)*out)
		var mid := base.lerp(tip,.46)+Vector3(sin(a)*.11,.23*cos(a*2.3)-.117,-cos(a)*.11)*out
		if i==limbs-1:
			f.rod(top-UP*thick*.36,base+UP*thick*.16,thick*.812,thick*.19,13,true)
			f.rod(base,lean+UP*tall*.94,thick*.22,.022,6,true)
		f.rod(base,mid.lerp(tip,.036),thick*.42,thick*.28,7,true)
		f.rod(mid.lerp(base,.042),tip,thick*.28,thick*.10,6,true)
		blobs.append([tip,wide*rng.randf_range(.36,.50) if kind!=1 else wide*.55])
		for k in 2:
			var tw := tip.lerp(mid,.35)+Vector3(rng.randf_range(-1,1),rng.randf_range(.1,.8),rng.randf_range(-1,1))*wide*.34
			f.rod(mid.lerp(tip,.4),tw,thick*.16,thick*.05,5,false)
			for side in [-1.,1.]:
				var off:=Vector3(-sin(a)*side,.42,cos(a)*side)*wide*.168
				f.rod(tw.lerp(mid.lerp(tip,.4),.12),tw+off,thick*.076,.006,4,false)
			blobs.append([tw,wide*rng.randf_range(.28,.40)])
	blobs.append([lean+Vector3(0,tall*.94,0),wide*.42])
	if kind==3:
		f.paint(Color(.90,.42,.06),.5)
		for i in 16:
			var q: Array = blobs[rng.randi()%blobs.size()]
			f.ball(q[0]+Vector3(rng.randf_range(-1,1),rng.randf_range(-1,.1),rng.randf_range(-1,1)).normalized()*q[1]*.95,Vector3.ONE*.075,7,5)
	# leaves
	var count: int = [920,570,920,294][kind]
	var size: float = [.81,.61,.546,.41][kind]
	var canopy:=Nursery.new()
	if stock==Nursery.WILLOW:
		count=496
		for i in blobs.size():canopy.pendants(blobs[i][0],blobs[i][1],i+seed*74)
	elif stock==Nursery.GINKGO:
		count=294
		for i in blobs.size():canopy.spurs(blobs[i][0],blobs[i][1],i+seed*74)
	# Each parent divides into a handful of short, staggered shoots.
	# Neighbouring sprays share the nearest fork, not a single radial hub.
	var forks:=[]
	for q in blobs:
		var parent:Vector3=q[0]
		var sockets:=[parent]
		for j in 8:
			var angle:=2.4*j+.66*parent.y
			var offset:=Vector3(cos(angle),.54*sin(j*1.44+parent.x),sin(angle))
			var node:Vector3=parent+offset*q[1]*(.46+.13*cos(j*2.6))
			var branch:Vector3=parent.lerp(node,.52)+UP*.034
			canopy.twig(parent,branch,size*.018,bark,j*.11)
			canopy.twig(branch,node,size*.013,bark,j*.11)
			sockets.append(node)
		forks.append(sockets)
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
		if v.dot(c-q[0])<0.:v=-v
		var s := size*rng.randf_range(.68,1.27)
		var depth := clampf((c-middle).length()/wide,.35,1.15)
		var tone := Color.from_hsv(hue[0]+rng.randf_range(-.03,.03),hue[1]*rng.randf_range(.85,1.1),hue[2]*(.45+.62*depth)*rng.randf_range(.8,1.15))
		if stock==Nursery.GINKGO:tone=tone.lerp(Color("aba340"),.72)
		if stock==Nursery.WILLOW:tone=tone.lerp(Color("718939"),.47)
		var seed_ := rng.randf()
		# Connect each scan to its parent instead of hanging an unattached
		# square in the canopy. A winding stem, bent shoot and translucent
		# individual leaves share the same endpoint and wind phase.
		var root:=c-v*s*.39
		var axis:Vector3=q[0]
		if (root-axis).dot(v)<0.:
			v=(v+(c-axis).normalized()*.54).normalized()
			root=c-v*s*.31
		for candidate:Vector3 in forks[i%blobs.size()]:
			if candidate.distance_squared_to(root)<axis.distance_squared_to(root):axis=candidate
		canopy.twig(axis,root,s*.0056,bark,seed_)
		canopy.spray(root,v*s,u*s*.49,n,tone,kind,seed_)
		if i%2==0 and stock!=Nursery.GINKGO:
			var start:=axis.lerp(root,.69)
			var tip:=start+(d*.19+v*.085)*s
			var shade:=tone.lerp(Color("91a343"),.28+seed_*.25)
			canopy.blade(start,tip-start,u*(.065*s),shade,seed_,Canopy.LEAF,i%6==0)
			canopy.blade(start,(v*.14-u*.24)*s,d*(.072*s),shade.darkened(.19),1.-seed_,Canopy.LEAF)
			if kind==2 and i%8==0:
				canopy.flower(root+v*s*.39,n,seed_,.026+.016*seed_)
	return [f.mesh(),canopy.mesh(),top,thick]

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

# A single density field for the walkable kilometre. Stamp each root in
# the same unrolled coordinates the turf uses, including at facet joints.
func _root_map(sorts:Array,lawn:ShaderMaterial):
	var field:=Image.create(2048,256,false,Image.FORMAT_RGB8)
	for group in sorts.size():
		var batch:Array=sorts[group]
		for tr:Transform3D in batch:
			var x:=atan2(tr.origin.x,3760.-tr.origin.y)*RingCity.LF
			if absf(x)>508.:continue
			var at:=Vector2(x+512.,tr.origin.z-366.)*2.
			var r:=tr.basis.x.length()*5.6
			var spread:float=r*[1.87,1.04,1.29,.85][group/2]
			var reach:=maxf(r,spread)
			for j in range(maxi(0,floori(at.y-reach)),mini(256,ceili(at.y+reach))):
				for i in range(maxi(0,floori(at.x-reach)),mini(2048,ceili(at.x+reach))):
					var d:=at.distance_to(Vector2(i+.5,j+.5))
					var fall:=1.-smoothstep(.08,r,d)
					var shadow:=1.-smoothstep(.0,spread,d)
					var contact:=1.-smoothstep(.08,r*.41,d)
					var prev:=field.get_pixel(i,j)
					field.set_pixel(i,j,Color(maxf(fall,prev.r),maxf(shadow,prev.g),maxf(contact,prev.b)))
	_shade=field
	field.generate_mipmaps()
	lawn.set_shader_parameter("root_map",ImageTexture.create_from_image(field))

func _trees(lawn:ShaderMaterial):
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
	if lawn:_root_map(sorts,lawn)
	_understory(sorts)
	_litter(sorts)
	# Reassign above the collar, keeping the original root field, supports,
	# litter placement and variation index for every individual tree.
	var groups:=[[],[],[],[],[],[],[],[],[],[],[],[]]
	for i in sorts.size():
		for pose:Transform3D in sorts[i]:
			var x:=atan2(pose.origin.x,3760.-pose.origin.y)*RingCity.LF
			var z:=pose.origin.z
			var kind:=Nursery.stock(i/2,x,z,absf(z-stream_z(x))-stream_half(x))
			groups[kind*2+i%2].append(pose)
	sorts=groups
	var bark := bark_material()
	for k in 6:
		var leaf := Canopy.material({"petals":.71 if k==2 else 0.,"petal":Color("ffdee7")})
		if k==Nursery.GINKGO:leaf.set_shader_parameter("tint",Color("ffe050"))
		if k==Nursery.WILLOW:leaf.set_shader_parameter("tint",Color("d3e9af"))
		for v in 2:
			if sorts[k*2+v].is_empty(): continue
			var t := tree(k,v+1)
			# The first fork and lean come from the generated trunk itself.
			# Bake the uneven tree scale into the endpoints, never into a body.
			for tr:Transform3D in sorts[k*2+v]:
				if absf(tr.origin.x)>RingCity.LF*deg_to_rad(RingCity.WALK_L)+5.:continue
				var rad:float=t[3]*tr.basis.x.length()
				Kit.rail_part(arch.supports,tr.origin+tr.basis.y.normalized()*rad,tr*t[2],rad)
			var title: String = ["Oak","Birch","Cherry","Orange","Willow","Ginkgo"][k]+str(v)
			if k==2:petal_drift(root,sorts[k*2+v],v)
			Forge.many(root,title+"Wood",t[0],bark,sorts[k*2+v],[],600.,true)
			Forge.many(root,title+"Leaves",t[1],leaf,sorts[k*2+v],[],0.,true,2.,260.)

# ------------------------------------------------------------------ planting
static func bed(style: int) -> Array:
	# A raised bed 7 m by 2: 0 flowers, 1 herbs and kale, 2 grasses.
	var f := Forge.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40+style
	f.paint([DARKWOOD,Color(.36,.20,.13),STONE][style],.75,0.,0.,Forge.PLAIN if style==2 else Forge.TIMBER)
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
		DetailGrid.many(root,"Bed%d" % k,got[0],wood,at[k],[],260.)
		DetailGrid.many(root,"BedLeaves%d" % k,got[1],leaf,at[k],[],190.)

# Use one folded blade profile for the leaf fans, petals and narrow sepals.
# Each colony has its own lean, palette and growing habit.
const Botany=preload("res://scripts/relay_botany.gd")
static func flower(g:Forge,tip:Vector3,r:float,tint:Color,angle:float):
	var plane:=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,.45*sin(angle*4.))
	for i in 8:
		var a:=angle+i*TAU/8.
		var ray:=plane*Vector3(cos(a),0.,sin(a))
		Botany.blade(g,tint,tip,tip+(ray+plane.y*(.17+.23*cos(5.*a)))*r,plane.y.cross(ray)*r*.30,plane.y*r*.22)
	g.paint(Color("de8c22"),.55)
	g.ball(tip+plane.y*r*.14,Vector3(.32,.24,.32)*r,6,3,plane)

# Three bent sprays, each rooted at its lower edge. A curved strip gives
# the plants a different profile from above and lets the stem stay fixed.
static func _spray(kind:int,wild:=false)->ArrayMesh:
	var f:=Forge.new()
	var count:=3 if kind!=0 else 2
	var height:float=[.31,.27,.34][kind] if wild else [1.12,.78,.55,.30][kind]
	var width:float=[.43,.36,.39][kind] if wild else [.84,.73,.84,.31][kind]
	var bottom:=.915 if wild and kind<2 else (.965 if wild else 1.)
	f.paint(Color.WHITE,.75)
	for i in count:
		var a:=PI*i/count+.32*sin(i*3.67)
		var side:=Vector3(cos(a),0.,sin(a))
		var out:=side.cross(UP)
		var scale:=1.-.12*i
		var start:=f._pos.size()
		for x in 5:
			var u:=x*.25
			for j in 4:
				var v:=j/3.
				var bend:float=(.11+.08*i)*v*v+(.52 if kind==2 else .31)*pow(u-.5,2.)
				var pt:=side*((u-.5)*width*scale)+out*height*(bend-.04*i)
				pt.y=height*scale*v*(1.-.057*i)-.037
				var axis:Vector3=(UP*.78+out*.48+side*(u-.5)).normalized()
				f._v(pt,axis,Vector2(1.-u if i==1 else u,(1.-v)*bottom),Vector2(kind,i))
				if j and x:
					var k:=start+4*x+j
					f._idx.append_array(PackedInt32Array([k-5,k-4,k-1,k-4,k,k-1]))
	return f.mesh()

static func _spray_material()->ShaderMaterial:
	return Mats.sm("relay_waterplants",{"sprays":preload("res://assets/botanical/rill.png")})

func _flowering_banks():
	var rng:=RandomNumberGenerator.new()
	rng.seed=78318
	var clusters:=[[],[]]
	# Anchor colonies on both sides of the actual meander, rather than
	# placing a constant-width decorative stripe along the water.
	for j in 42:
		var mid:float=-100.+j*2.09+rng.randf_range(-.64,.64)
		var side:float=1. if j%3 else -1.
		var kind:=int(sin(mid*.27+side)>0.)
		for i in int(rng.randf_range(4.,11.)*detail):
			var x:=mid+rng.randf_range(-1.81,1.81)
			if _crossing(x,3.87):continue
			var z:=stream_z(x)+side*(stream_half(x)+rng.randf_range(.41,2.18))
			if absf(z-430.)<7.:continue
			var s:=rng.randf_range(.54,1.31)
			if side<0.:s*=.77
			clusters[kind].append(spot(x,z,rng.randf()*TAU,.024).scaled_local(Vector3(s,s*rng.randf_range(.74,1.23),s)))
	# Leave the four stair landings, the central axis and the benches
	# clear. A lower crescent of flowers leads the eye towards the canopy.
	for j in 12:
		var angle:=j*TAU/12.
		for i in int(8*detail):
			var x:=14.+5.69*cos(angle)+rng.randf_range(-1.39,1.39)
			var z:=388.+3.26*sin(angle)+rng.randf_range(-1.29,1.29)
			var s:=rng.randf_range(.39,.87)
			clusters[(j/2)%2].append(spot(x,z,rng.randf()*TAU,.03).scaled_local(Vector3.ONE*s))
	var plants:=_spray_material()
	for k in 2:
		if not clusters[k].is_empty():
			DetailGrid.many(root,"Pickerel%d"%k,_spray(k),plants,clusters[k],[],62.,true,.18,23.,0.,false,&"relay_density")

static func _crossing(x:float,margin:float)->bool:
	for bx in BRIDGES:
		if absf(x-bx)<margin:return true
	return false

# Individual leaves, twigs and upright ground cover share the same patch.
# The cluster fits inside a half-metre radius. Keep paved edges clear.
func _litter(sorts:Array):
	var patches:=[[],[]]
	var rng:=RandomNumberGenerator.new()
	rng.seed=413950
	for grove in sorts:
		for pose:Transform3D in grove:
			if absf(pose.origin.x)>345.:continue
			var base:=Vector2(atan2(pose.origin.x,3760.-pose.origin.y)*RingCity.LF,pose.origin.z)
			var angle:=rng.randf()*TAU
			for i in 11:
				var turn:=angle+i*2.4
				var p:=base+Vector2.from_angle(turn)*rng.randf_range(.63,1.91)
				if not open(p.x,p.y,.42):continue
				patches[i%2].append(spot(p.x,p.y,turn,.045))
	for i in 2:
		var plant:=Canopy.new()
		for j in 18:
			var a:=j*2.4+.23*i
			var root:=Vector3(sin(a),0,cos(a))*rng.randf_range(.008,.26)
			var ray:=Vector3(sin(j*1.732),0,cos(j*1.732))
			var w:=UP.cross(ray)
			var phase:=rng.randf()
			var scatter:=j>=10
			var stem:=root if scatter else root*.25
			var blade:=ray*rng.randf_range(.104,.161)+UP*(.009 if scatter else .074+phase*.156)
			var tone:=Color("987040").lerp(Color("5c3b23"),phase) if scatter else Color("527031").lerp(Color("8ca445"),phase)
			plant.blade(stem,blade,w*(.044+.019*phase),tone,phase,Canopy.LEAF,j%2==0)
			if j%5==0:plant.twig(root,root+ray*.224+w*.063,.007,Color("5c4834"),phase)
		var mat:=Canopy.material({"wind":.23})
		mat.set_shader_parameter("understory",true)
		Forge.many(root,"RootLeaflets"+str(i),plant.mesh(),mat,patches[i],[],31.,false,.36,14.)

func _understory(sorts:Array):
	var rng:=RandomNumberGenerator.new()
	rng.seed=6904
	var patches:=[[],[],[],[]]
	# A loose crescent round the root flare. The paths cut into some of these.
	for grove in sorts:
		for tree_at:Transform3D in grove:
			if absf(tree_at.origin.x)>345.:continue
			var x:=atan2(tree_at.origin.x,3760.-tree_at.origin.y)*RingCity.LF
			var z:=tree_at.origin.z
			var angle:=rng.randf()*TAU
			var kind:=rng.randi_range(1,3)
			for i in rng.randi_range(6,14):
				var a:=angle+i*.37
				var r:=rng.randf_range(.51,1.69)
				var u:=x+r*cos(a)
				var v:=z+r*sin(a)
				if not open(u,v,.12):continue
				var size:=rng.randf_range(.53,1.46)*(1.16-.21*r)
				patches[kind if i%4==1 else 0].append(spot(u,v,a,.031).scaled_local(Vector3.ONE*size))
	for i in int(564*detail):
		var x:=rng.randf_range(-327.,327.)
		var side:=1. if rng.randf()>.5 else -1.
		var bank:=i%2==0
		var z:=stream_z(x)+side*(stream_half(x)+1.24) if bank else rng.randf_range(371.,489.)
		if bank and _crossing(x,4.):continue
		var kind:=rng.randi_range(1,3)
		for j in rng.randi_range(3,9):
			var u:=x+rng.randf_range(-1.65,1.65)
			var v:=z+rng.randf_range(-1.,1.)
			if not open(u,v,-.58 if bank else .22):continue
			var s:=rng.randf_range(.58,1.38) if bank else rng.randf_range(.34,.79)
			var tr:=spot(u,v,rng.randf()*TAU,.035)
			patches[kind if j%3==0 else 0].append(tr.scaled_local(Vector3(s,s*rng.randf_range(.73,1.16),s)))
	var herbs:=Mats.sm("relay_waterplants",{"sprays":preload("res://assets/botanical/verge.png")})
	DetailGrid.many(root,"CreekFerns",_spray(2),_spray_material(),patches[0],[],55.,true,.09,19.,0.,false,&"relay_density")
	for variety in range(1,4):
		DetailGrid.many(root,"CreekBorder%d"%variety,_spray(variety-1,true),herbs,patches[variety],[],67.,true,.08,27.,0.,false,&"relay_density")
	_waterlilies(rng)

func _waterlilies(rng:RandomNumberGenerator):
	# Pad edges ride the same facet as the nearest water vertex. Leave
	# the middle of the stream, facet seams and bridge clearances open.
	var pads:=[[],[]]
	for i in int(172*detail):
		var x:=rng.randf_range(-340.,340.)
		if _crossing(x,3.9) or absf(wrapf(x,-FACET*.5,FACET*.5))>FACET*.5-4.:continue
		var side:=1. if rng.randf()>.5 else -1.
		var n:=rng.randi_range(3,10)
		for k in n:
			var u:=x+.26*sqrt(k)*cos(k*2.4)
			var v:=stream_z(u)+side*(stream_half(u)-.95+.26*sqrt(k)*sin(k*2.4))
			if absf(v-stream_z(u))>stream_half(u)-.42:continue
			var r:=rng.randf_range(.46,1.05)
			pads[int(k==0 and n>6)].append(spot(u,v,rng.randf()*TAU,.171+.001*k).scaled_local(Vector3(r,1.,r)))
	var floating:=Mats.sm("station_lotus")
	if waves: waves.bind(floating,.04)
	for kind in 2:
		var g:=Forge.new()
		var center:=Vector3(0,.001,0)
		g.paint(Color("4b752c"),.34)
		g._v(center,Vector3.UP,Vector2.ZERO,Vector2.ONE)
		for i in 16:
			var a:=.17+(TAU-.34)*i/15.
			var ray:=Vector3(cos(a),0,sin(a))
			g.paint(Color("78a94d") if i%3==0 else Color("547f40"),.39)
			g._v(ray*.17+Vector3.UP*(.008+.005*cos(a*3.)),(Vector3.UP-ray*.13).normalized(),Vector2.ZERO,Vector2.ONE)
			if i>0:g._idx.append_array(PackedInt32Array([0,i,i+1]))
		if kind:
			flower(g,center+Vector3.UP*.018,.11,Color("ffe8ea"),0.)
			flower(g,center+Vector3.UP*.042,.069,Color("fffbdb"),.78)
		var frames: Array=[]
		for tr:Transform3D in pads[kind]: frames.append(Bank.coordinates(tr,3760.))
		DetailGrid.many(root,"Lotus%d"%kind,g.mesh(),floating,pads[kind],frames,66.,false,.1,27.,0.,false,&"relay_density")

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
		var at := Vector3(cos(a*3.)*r,-.014,sin(a*3.)*r)
		if high<.11:at=Vector3(rng.randf_range(-spread,spread),-.014,rng.randf_range(-spread,spread))
		var side := Vector3(cos(a),0,sin(a))
		var out := Vector3(-sin(a),0,cos(a))
		var h := high*rng.randf_range(.55,1.2)
		var bend := out*h*rng.randf_range(.23,.92)
		var w := (.0020+.0026*rng.randf()+high*.010)*(.74 if high<.11 else 1.)
		var tone := Color.from_hsv(hue+rng.randf_range(-.028,.028),.57,rng.randf_range(.32,.51))
		tone.a=clampf(high,0.,1.)
		var s := rng.randf()
		var k := pos.size()
		# Use a curved profile for close blades and reeds. Thin fillers
		# keep the cost of the surrounding meadow bounded.
		if high>.55:
			for j in 5:
				var t:=j*.25
				var wave:=side.rotated(UP,t*(s-.5)*1.9)
				var axis:=(UP*h*(1.-.42*t)+2.*bend*t).normalized()
				var face:=axis.cross(wave).normalized()
				var spine:=at+UP*h*t*(1.-.21*t)+bend*t*t
				var width:=w*(.082 if j==4 else .83+.17*sin(PI*t))
				for hand:float in [-1.,0.,1.]:
					pos.append(spine+wave*width*hand+face*width*.29*(1.-absf(hand)))
					nor.append((face+UP*.45+wave*hand*.47).normalized())
					uv.append(Vector2(.5+.5*hand,t))
					uv2.append(Vector2(s,t*t))
					col.append(tone)
				if j:
					Canopy._quad(idx,k+3*(j-1),3)
					Canopy._quad(idx,k+3*(j-1)+1,3)
			continue
		var simple:=i%3==0
		for e in ([[-1.,0.],[1.,0.],[0.,1.]] if simple else [[-1.,0.],[1.,0.],[-.75,.5],[.75,.5],[0.,1.]]):
			pos.append(at+side*w*e[0]+Vector3(0,h*e[1]*(1.-.2*e[1]),0)+bend*e[1]*e[1])
			nor.append((UP+out*(.19+e[1]*.8)+side*e[0]*.25).normalized())
			uv.append(Vector2(e[0]*.5+.5,e[1]))
			uv2.append(Vector2(s,e[1]*e[1]))
			col.append(tone)
		if simple:idx.append_array(PackedInt32Array([k,k+2,k+1]))
		else:idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3,k+2,k+4,k+3]))
	return _leafy(pos,nor,uv,uv2,col,idx)

# Short bunches share a rotated 2 m cell with the individual blades.
static func _thatch()->ArrayMesh:
	var f:=Forge.new()
	f.paint(Color.WHITE,.75)
	var rng:=RandomNumberGenerator.new()
	rng.seed=538416
	for i in 100:
		# Jitter one root per 20 cm patch. The shortest tier hides
		# the seams where the tall tufts meet bare ground.
		var center:=Vector3((i%10+rng.randf())*.2-1.,0.,(floorf(i*.1)+rng.randf())*.2-1.)
		var angle:=rng.randf()*TAU
		var width:=rng.randf_range(.32,.49)
		var height:=rng.randf_range(.093,.161)*(1.27 if i%4==0 else 1.)
		for j in 2:
			var a:=angle+j*1.27
			var side:=Vector3(cos(a),0.,sin(a))
			var out:=side.cross(UP)
			var start:=f._pos.size()
			for x in 3:
				var u:=x*.5
				for y in 3:
					var v:=y*.5
					var pt:=center+side*(u-.5)*width+out*((u-.5)*(u-.5)*.075+height*.23*v*v)
					pt.y=height*v*(1.+.32*sin(i*5.12+x*2.64+j*1.85))-.021
					var n:Vector3=(UP*.87+out*.39+side*(u-.5)).normalized()
					f._v(pt,n,Vector2(1.-u if j else u,.56-v*.555),Vector2(3.,i))
					if x and y:
						var k:=start+3*x+y
						f._idx.append_array(PackedInt32Array([k-4,k-3,k-1,k-3,k,k-1]))
	return f.mesh()

# Project a blade onto the same unrolled strip as the meadow. Custom data
# survives buffering and world origin shifts, including rotated 2 m cells.
static func _turf_coords(cells:Array)->Array:
	var coords:=[]
	for t:Transform3D in cells:
		var x:=atan2(t.origin.x,RingCity.AY-t.origin.y)*RingCity.LF
		coords.append(Color(x,t.origin.z,t.basis.x.normalized().z,t.basis.z.normalized().z))
	return coords

func _grass(lawn:ShaderMaterial,loading = null):
	# Long grass where the mower does not go and reeds in the wet edge. In blocks, so only the near ones draw.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var leaf := Mats.sm("relay_leaf",{"mode":2})
	leaf.set_shader_parameter("blade_d",preload("res://worlds/jing/materials/botany/grass_medium_01_dry_diff_1k.jpg"))
	leaf.set_shader_parameter("blade_n",preload("res://worlds/jing/materials/botany/grass_medium_01_nor_gl_1k.jpg"))
	if lawn:leaf.set_shader_parameter("roots",lawn.get_shader_parameter("root_map"))
	var short := tuft(130,.164,.89,.264,1)
	var long := tuft(99,.244,.87,.276,2)
	var reed := tuft(35,.87,.54,.272,3)
	var echo:=Mats.sm("station_edge_echo",{"line":.11,"vegetation":true})
	var colonies:=[[],[],[],[]]
	var flowers:=[]
	var samples:=RandomNumberGenerator.new()
	samples.seed=70189
	# 2 m turf squares. The close carpet fades under the scattered long
	# grass. Cardinal rotations maintain coverage across tile seams.
	if detail>.5:
		var mat:=tuft(731 if detail>.8 else 530,.103,1.,.277,445)
		var blades:=[]
		var sod:=RandomNumberGenerator.new()
		sod.seed=413
		for xi in range(-342,342,2):
			if loading and xi % 32 == 0: await loading.step()
			var x:=xi+1.
			for zi in range(368,492,2):
				var z:=zi+1.
				if absf(z-430.)<6. or absf(z-stream_z(x))<stream_half(x)+.39:continue
				if absf(x)<4. and z<372.:continue
				if not open(x,z,-.55) and not (absf(x)<28. and z<399.):continue
				var h:=sod.randf_range(.94,1.12)
				var turf:=spot(x,z,PI*.5*(sod.randi()%4),.044).scaled_local(Vector3(1.,h,1.))
				if absf(x-CAFE_X)<12.1 and absf(z-378.2)<11.1:continue
				blades.append(turf)
		var coords:=_turf_coords(blades)
		if loading: await loading.step()
		DetailGrid.many(root,"Sward",mat,leaf,blades,coords,14.,false,.12,6.,0.,false,&"relay_turf")
		if detail>.8 and lawn:
			var tips:=Mats.sm("relay_waterplants",{"sprays":preload("res://assets/botanical/verge.png"),
				"turf":true,"roots":lawn.get_shader_parameter("root_map")})
			DetailGrid.many(root,"LawnTips",_thatch(),tips,blades,coords,9.,false,.13,6.,0.,false,&"relay_turf")
	for b in range(-9,10):
		if loading: await loading.step()
		var lo := []
		var hi := []
		var wet := []
		for i in int((3400 if absi(b)<6 else 900)*detail):
			var x := b*38.+rng.randf_range(-19.,19.)
			var z := rng.randf_range(368.6,491.4)
			# Keep the paved approach clear, but allow the mown verge
			# between the Moonwell and the first trees.
			if z<368.6 or z>491.4 or absf(z-430.)<5.65:continue
			if not open(x,z,-.8) and not (absf(x)<27. and z>376. and z<396.): continue
			var t := spot(x,z,rng.randf()*TAU)*Transform3D(Basis.from_scale(Vector3.ONE*rng.randf_range(.8,1.5)),Vector3(0,.04,0))
			if absf(x-CAFE_X)<12.6 and absf(z-378.2)<11.6:continue
			var patch:=vnoise(x*.092,z*.092)
			if patch>.58:hi.append(t)
			else:lo.append(t)
			# Sample the same root occlusion field as the ground texture,
			# before it goes out of scope. Only thin existing turf locations.
			if detail>.5 and i%2==0 and open(x,z,.24):
				var shade:=_shade.get_pixel(int((x+512.)*2.),int((z-366.)*2.)).g if _shade else .0
				var shore:=absf(z-stream_z(x))-stream_half(x)
				var kind:=Nursery.habitat(shore,shade,patch)
				if shade>.84 or (kind==Nursery.SHORE and _crossing(x,3.7)):continue
				if kind==Nursery.TUSSOCK and patch<.68:continue
				var scale_m:=samples.randf_range(.59,1.22)
				var pose:=spot(x,z,samples.randf()*TAU,.04).scaled_local(Vector3.ONE*scale_m)
				if kind==Nursery.SUN and patch>.29 and (i+b)%5==0:
					flowers.append(pose)
				else:colonies[kind].append(pose)
		for i in int(150*maxf(detail,.5)):
			var x := b*38.+rng.randf_range(-19.,19.)
			var s := 1. if rng.randf()<.5 else -1.
			if _crossing(x,2.1):continue
			wet.append(spot(x,stream_z(x)+s*(stream_half(x)+rng.randf_range(-.4,.8)),rng.randf()*TAU)*Transform3D(Basis.from_scale(Vector3.ONE*rng.randf_range(.55,1.2)),Vector3(0,.05,0)))
			if detail>.5 and i%2==0 and not _crossing(x,3.7):
				var z:=stream_z(x)+s*(stream_half(x)+samples.randf_range(.19,1.11))
				var scale_m:=samples.randf_range(.72,1.27)
				colonies[Nursery.SHORE].append(spot(x,z,samples.randf()*TAU,.04).scaled_local(Vector3.ONE*scale_m))
		DetailGrid.many(root,"Grass%d" % b,short,leaf,lo,_turf_coords(lo),26.,false,.09,11.,0.,false,&"relay_density")
		if not hi.is_empty():
			DetailGrid.many(root,"LongGrass%d" % b,long,leaf,hi,_turf_coords(hi),35.,false,.13,13.,0.,false,&"relay_density")
		DetailGrid.many(root,"Reeds%d" % b,reed,leaf,wet,_turf_coords(wet),96.,false,.12,36.,0.,false,&"relay_density")
		if detail>=.65:
			DetailGrid.many(root,"ReedEcho%d" % b,reed,echo,wet,[],14.,false,1.,18.,0.,false,&"relay_density")
	_shade=null
	if not flowers.is_empty():
		const BOTANY:="res://worlds/jing/materials/botany/"
		var petals:=Canopy.material({"understory":true,"herb_range":17.})
		petals.set_shader_parameter("blade_d",preload(BOTANY+"dandelion_01_diff_1k.jpg"))
		petals.set_shader_parameter("blade_n",preload(BOTANY+"dandelion_01_nor_gl_1k.jpg"))
		petals.set_shader_parameter("blade_a",preload(BOTANY+"dandelion_01_alpha_1k.jpg"))
		Forge.many(root,"VergeDandelions",Nursery.new().bed(Nursery.DANDELION),petals,flowers,[],19.,false,.23,10.,&"relay_density")
	for kind in colonies.size():
		if colonies[kind].is_empty():continue
		var radius:float=[12.,22.,33.,17.][kind]
		var label:String=["Clover","HairGrass","CreekSedges","ShadeHosta"][kind]
		var leaves:=Canopy.material({"understory":true,"herb_range":radius})
		Forge.many(root,label,Nursery.new().bed(kind),leaves,colonies[kind],[],radius+1.,false,.21,10.,&"relay_density")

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
	f.paint(TIMBER,.62,0.,0.,Forge.TIMBER)
	for x in [-4.4,0.,4.4]:
		for z in [-1.9,1.9]: f.box(Vector3(x,1.45,z),Vector3(.18,2.9,.18))
	for z in [-1.9,1.9]: f.box(Vector3(0,2.95,z),Vector3(10.2,.20,.12))
	for i in 21: f.box(Vector3(-4.9+i*.49,3.12,0),Vector3(.07,.16,4.9))
	for z in [-1.35,1.35]:
		for x in [-2.2,2.2]:
			var seat:=Vector3(x,.46,z)
			for i in 5:
				f.paint(TIMBER.lerp(DARKWOOD,(i*3%5)*.162),.59,0.,0.,Forge.TIMBER)
				f.bevel(seat+Vector3(0,0,(i-2)*.102),Vector3(3.6,.067,.094),Basis.IDENTITY,.009)
				if i<4:
					f.bevel(seat+Vector3(0,.232+i*.11,signf(z)*(.22+i*.012)),
						Vector3(3.6,.101,.046),Basis(Vector3.RIGHT,.104*signf(z)),.008)
			for s in [-1.558,0.,1.558]:
				var leg:=Vector3(x+s,.102,z)
				f.paint(IRON,.46,.56)
				f.bevel(leg,Vector3(.191,.047,.428))
				f.rod(leg,leg+Vector3(0,.3,signf(z)*.069),.059,.042,8,false)
				f.rod(leg+Vector3(0,.29,-signf(z)*.236),leg+Vector3(0,.29,signf(z)*.275),.041,-1.,8)
				f.rod(leg+Vector3(0,.292,signf(z)*.25),leg+Vector3(0,.9,signf(z)*.303),.03,-1.,8)
				f.paint(Furniture.BRONZE,.36,.57)
				for i in 5:
					var pin:=seat+Vector3(s,.032,(i-2)*.102)
					f.rod(pin,pin+Vector3.UP*.006,.01,.008,6)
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
	DetailGrid.many(root,"Pergolas",f.mesh(),art_mat(lamps),at,[],360.,true)
	for tr:Transform3D in at:
		var shelter:=Kit.collision_body(root,tr.origin,tr.basis)
		Kit.box_part(shelter,Vector3(0,.03,0),Vector3(10.4,.1,5.4))
		Kit.box_part(shelter,Vector3(0,3.1,0),Vector3(10.2,.18,4.89))
		for s in [-1.,1.]:
			for x in [-4.4,0.,4.4]:Kit.box_part(shelter,Vector3(x,1.45,s*1.9),Vector3(.18,2.9,.18)).set_meta(&"impact_surface","metal")
			for x in [-2.2,2.2]:
				Kit.box_part(shelter,Vector3(x,.46,s*1.35),Vector3(3.6,.08,.5))
				Kit.box_part(shelter,Vector3(x,.85,s*1.59),Vector3(3.6,.46,.06))
	# Lamps along the walks: low bollards at the edges, taller posts with a hood at the crossings.
	var b := Forge.new()
	b.paint(IRON,.5,.5)
	b.turned(Vector3.ZERO,[Vector2(.112,0),Vector2(.112,.043),Vector2(.064,.083),
		Vector2(.052,.584),Vector2(.068,.615),Vector2(.068,.647)],12)
	b.turned(Vector3.ZERO,[Vector2(.059,.767),Vector2(.139,.778),Vector2(.141,.791),
		Vector2(.087,.815),Vector2(.001,.82)],16)
	for j in 4:
		var post:=Basis(Vector3.UP,j*PI*.5).z*.061
		b.rod(post+Vector3.UP*.641,post+Vector3.UP*.775,.006,-1.,5,false)
	b.paint(Furniture.BRONZE,.39,.62)
	b.rod(Vector3(0,.615,0),Vector3(0,.629,0),.07,.07,12,false)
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
	DetailGrid.many(root,"Bollards",b.mesh(),art_mat([[Vector3(0,.70,0),2.6,WARM,1.2]]),posts,[],240.)
	for tr:Transform3D in posts:
		Kit.cylinder_part(arch.supports,tr*Vector3(0,.41,0),.089,.82,tr.basis)
	# the ground they light: one soft disc each, laid on the paving
	var disc := QuadMesh.new()
	disc.size = Vector2(6.4,6.4)
	disc.orientation = PlaneMesh.FACE_Y
	DetailGrid.many(root,"BollardGlow",disc,Mats.sm("relay_glowdisc",{"tint":Color(1.,.66,.34),"power":.16}),posts.map(func(t): return t*Transform3D(Basis.IDENTITY,Vector3(0,.115,0))),[],170.)
	# Picnics, readers, a game of something on the grass.
	var p := Forge.new()
	p.paint(Color(.58,.26,.20),.9)
	p.box(Vector3(0,.06,0),Vector3(2.4,.03,1.8),Basis(Vector3.UP,.3))
	p.paint(Color(.72,.66,.52),.9)
	for i in 4: p.box(Vector3(-.9+i*.6,.078,0),Vector3(.12,.01,1.7),Basis(Vector3.UP,.3))
	p.paint(TIMBER,.7,0.,0.,Forge.TIMBER)
	p.bevel(Vector3(.5,.204,.3),Vector3(.42,.25,.30))
	p.bevel(Vector3(.5,.347,.3),Vector3(.432,.031,.31))
	for i in 6:
		p.paint(DARKWOOD.lerp(TIMBER,.48),.68,0.,0.,Forge.TIMBER)
		p.box(Vector3(.5,.113+.035*i,.3),Vector3(.423,.013,.303))
	for x in [.378,.622]:
		p.paint(Furniture.LEATHER,.64)
		p.bevel(Vector3(x,.225,.3),Vector3(.035,.292,.321))
		p.paint(Furniture.BRONZE,.36,.59)
		p.box(Vector3(x,.282,.463),Vector3(.046,.034,.009))
	p.paint(DARKWOOD,.62,0.,0.,Forge.TIMBER)
	p.ring(Vector3(.5,.342,.3),Vector3.BACK,.129,.014,18,6,PI,TAU)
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
	DetailGrid.many(root,"Picnics",p.mesh(),art_mat([]),lawn,[],240.,true)

## Meridian. A roof, a counter, an oven, and eleven tables that have never matched.
func _cafe():
	var f := Forge.new()
	var at:=spot(CAFE_X,375.2)
	var furniture:=Kit.collision_body(root,at.origin,at.basis)
	Kit.box_part(furniture,Vector3(0,.05,3.),Vector3(22.,.12,20.))
	for x in [-6.4,-2.2,2.2,6.4]:
		for z in [-5.4,-.4]:Kit.box_part(furniture,Vector3(x,1.7,z),Vector3(.24,3.4,.24)).set_meta(&"impact_surface","metal")
	Kit.box_part(furniture,Vector3(0,3.67,-2.7),Vector3(15.4,.18,8.),Basis(Vector3.RIGHT,-.10))
	f.paint(Color(.46,.44,.39),.85)
	f.pivot=Vector2(999,990)
	f.box(Vector3(0,.05,3.),Vector3(22.,.12,20.))
	f.pivot=Vector2.INF
	f.paint(TIMBER,.6,0.,0.,Forge.TIMBER)
	for x in [-6.4,-2.2,2.2,6.4]:
		for z in [-5.4,-.4]: f.box(Vector3(x,1.7,z),Vector3(.24,3.4,.24))
	# roof in two leaves, with the planks showing underneath
	for s in [0.,1.]:
		f.paint(Color(.30,.17,.11) if s==0. else TIMBER,.7,0.,0.,Forge.TIMBER)
		for i in 24: f.box(Vector3(-7.4+i*.645,3.72-.10*s,-2.7),Vector3(.62,.08,8.),Basis(Vector3.RIGHT,-.10))
	f.paint(DARKWOOD,.6,0.,0.,Forge.TIMBER)
	for z in [-5.4,-.4]: f.box(Vector3(0,3.42,z),Vector3(15.,.24,.16))
	# back wall, shelves, oven
	f.paint(Color(.56,.50,.40),.85)
	f.box(Vector3(0,1.6,-6.),Vector3(13.6,3.2,.24))
	# Three deep shelves. The rear wall used to carry one flat print.
	f.paint(DARKWOOD,.51,0.,0.,Forge.TIMBER)
	f.bevel(Vector3(-2.8,1.946,-5.851),Vector3(7.22,1.86,.051))
	for u in [-6.34,-4.,-1.66,.71]:
		f.box(Vector3(u,1.947,-5.68),Vector3(.089,1.864,.34))
	for row in 4:
		var y:=1.072+.586*row
		f.paint(TIMBER,.48,0.,0.,Forge.TIMBER)
		f.bevel(Vector3(-2.8,y,-5.681),Vector3(7.18,.054,.354))
		f.paint(Furniture.BRONZE,.32,.74)
		f.box(Vector3(-2.8,y,-5.5),Vector3(7.18,.023,.012))
		if row==3:break
		for slot in 21:
			var pos:=Vector3(-6.16+slot*.333,y+.027,-5.661+.021*cos(slot*3.14))
			var flavour:=(row*3+slot/3)%8
			if (slot/7+row)%2==0:
				preload("res://scripts/prop_cellar.gd").bottle(f,pos,flavour,.083,.309+.069*cos(slot*.57),true,sin(slot)*.13)
			else:
				var h:float=.263+.086*sin(slot*.65)
				f.paint(TIMBER.darkened(.35),.63)
				f.bevel(pos+Vector3.UP*h*.5,Vector3(.192,h,.171),Basis.IDENTITY,.009)
				f.paint(Furniture.BRONZE,.36,.62)
				f.bevel(pos+Vector3.UP*h,Vector3(.201,.024,.178),Basis.IDENTITY,.003)
				preload("res://scripts/prop_print.gd").face(f,15+flavour%6,pos+Vector3(0,h*.486,.086),.152,h*.732)
	Bakery.oven(f)
	Bakery.counter(f)
	_espresso(f,Vector3(1.6,1.165,-1.8))
	Crowd.still(f,Vector3(-2.6,.10,-2.6),PI,0,Color(.62,.58,.48),2)
	Crowd.still(f,Vector3(3.4,.10,-3.2),.6,1,Color(.36,.42,.36),2)
	# tables under a string of lamps
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var chairs:=[[],[]]
	var tables:=Forge.new()
	var tea:=[]
	for e in [[-7.6,4.6],[-3.9,7.2],[-7.2,10.4],[4.2,5.],[7.8,7.6],[4.4,10.6],[8.6,2.6]]:
		var c := Vector3(e[0],.10,e[1])
		Kit.cylinder_part(furniture,c+Vector3.UP*.74,.46,.055)
		Kit.cylinder_part(furniture,c+Vector3.UP*.36,.049,.72)
		Furniture.pedestal(tables,c,.718,.28,Furniture.BRONZE)
		var finish:=rng.randi()%3
		tables.paint([Color("b17b54"),Color("aa967a"),Color("65897f")][finish],.46,.02,0.,23 if finish==0 else 27)
		tables.rod(c+Vector3.UP*.716,c+Vector3.UP*.76,.442,-1.,36)
		tables.turned(c,[Vector2(.442,.716),Vector2(.456,.72),Vector2(.46,.727),
			Vector2(.46,.751),Vector2(.455,.757),Vector2(.442,.76)],36)
		tables.paint(Furniture.BRONZE,.36,.71,0.,32)
		tables.rod(c+Vector3.UP*.726,c+Vector3.UP*.736,.461,-1.,36,false)
		tea.append(at*Transform3D(Basis(Vector3.UP,.65*sin(c.z)),c+Vector3.UP*.76))
		for s in 3:
			var a := TAU*s/3.+rng.randf()
			var q := c+Vector3(cos(a)*.86,0,sin(a)*.86)
			var turn:=Basis(Vector3.UP,-a)
			Kit.box_part(furniture,q+Vector3.UP*.23,Vector3(.42,.46,.42),turn)
			Kit.box_part(furniture,q+turn.x*.19+Vector3.UP*.7,Vector3(.056,.46,.4),turn)
			chairs[s%2].append(at*Transform3D(turn*Basis(Vector3.UP,-PI*.5),q+Vector3.UP*.01))
			if rng.randf()<.58: Crowd.still(f,q+Vector3(0,-.04,0),atan2(cos(a),sin(a)),rng.randi()%3,Color.from_hsv(rng.randf(),.28,rng.randf_range(.32,.52)),1)
	var skin:=preload("res://scripts/relay_finish.gd").material("relay_clad",3)
	tables.place(root,"BistroTables",skin,124.,true).transform=at
	for i in 2:
		var chair:=Forge.new()
		var fabric:=Color("935239") if i else Color("3e6a5b")
		Furniture.chair(chair,Vector3.ZERO,Basis.IDENTITY,fabric,fabric.lightened(.105),Color("c28d61"),true)
		DetailGrid.many(root,"BistroChairs%d"%i,chair.mesh(),skin,chairs[i],[],102.,true,0.,124.)
	DetailGrid.many(root,"CafeService",_cup_and_light(),art_mat([[Vector3(-.12,.14,-.05),.8,WARM,.48]]),tea,[],47.,true)
	f.paint(DARKWOOD,.6,0.,0.,Forge.TIMBER)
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
	f.paint(DARKWOOD,.6,0.,0.,Forge.TIMBER)
	for x in [-5.2,-2.,3.4,5.4]: f.rod(Vector3(x,3.3,.9),Vector3(x,4.9,.95),.05,.05,6)
	# Persistent radiant heat from the oven lining stays close to the mouth.
	# The moving flame provides its own key light.
	var lamps := [[Vector3(-4,3.,-2.4),8.,WARM,2.6],[Vector3(2,3.,-2.4),8.,WARM,2.6],
		[Bakery.OVEN_FACE+Vector3(0,.048,.237),1.74,Color(1.,.39,.102),.84],
		[Vector3(-6,3.2,6.),9.,WARM,1.6],[Vector3(6,3.2,6.),9.,WARM,1.6],[Vector3(0,3.2,9.),10.,WARM,1.4]]
	var mat:=art_mat(lamps,{"shop_print":preload("res://assets/ui/prints/counter.png")})
	var cafe:=f.place(root,"CafeMeridian",mat,0.,true)
	cafe.transform=at
	preload("res://scripts/hearth_fire.gd").attach(cafe,Bakery.OVEN_FACE+Vector3(0,-.098,.175),
		Vector3(.872,.618,.238),24.65,true)
	for x:float in [-3.91,1.61]:
		preload("res://scripts/task_lighting.gd").mount(cafe,mat,Vector3(x-.91,2.925,-1.19),
			Vector3(x,1.165,-1.67),Color("ffddaf"),.87,4.37,49.,.064,Color("b36432"),1.96)
	arch.frame = at
	arch.block(Vector3(-1.2,.6,-2.),Vector3(9.,1.3,1.6))
	arch.block(Vector3(0,1.6,-6.),Vector3(13.6,3.2,.5))
	arch.frame = Transform3D.IDENTITY
	_lamp(at*Vector3(0,3.,-.2),16.,1.9)
	_lamp(at*Vector3(0,3.2,7.),15.,1.3)

static func _espresso(f:Forge,p:Vector3):
	# The working face is recessed. A drain tray and two portafilters
	# project towards the customer; the hot-water wand lives to the side.
	var dark:=Color("223033")
	var bright:=Color("bbc1bb")
	f.paint(dark,.4,.39)
	f.bevel(p+Vector3(0,.033,0),Vector3(.91,.066,.528))
	f.bevel(p+Vector3(0,.255,-.174),Vector3(.906,.45,.156))
	for s in [-1.,1.]:
		f.paint(Color("245349"),.31,.46)
		f.bevel(p+Vector3(s*.42,.266,-.008),Vector3(.067,.482,.449))
	f.paint(bright,.27,.76)
	f.bevel(p+Vector3(0,.451,0),Vector3(.921,.142,.505))
	for j in 11:
		f.box(p+Vector3(0,.068,-.052+j*.028),Vector3(.805,.009,.012))
	for s in [-1.,1.]:
		var brew:=p+Vector3(s*.159,.38,.114)
		f.paint(bright,.25,.83)
		f.rod(brew,brew-Vector3.UP*.068,.063,.054,18)
		f.rod(brew-Vector3.UP*.065,brew-Vector3.UP*.104,.021,.013,12)
		f.rod(brew-Vector3.UP*.051,brew+Vector3(.034*s,-.057,.105),.011,-1.,9)
		f.paint(dark,.42,.27)
		f.rod(brew+Vector3(.033*s,-.057,.099),brew+Vector3(.079*s,-.062,.213),.019,.022,12)
		for j in 3:
			var key:=brew+Vector3((j-1)*.052,.065,.139)
			f.paint(dark,.43,.21)
			f.rod(key,key+Vector3.BACK*.01,.019,-1.,10)
			f.paint(WARM if j==1 else bright,.34,.14,.83 if j==1 else .0)
			f.rod(key+Vector3.BACK*.01,key+Vector3.BACK*.014,.012,-1.,10)
	var dial:=p+Vector3(0,.45,.251)
	f.paint(dark,.37,.45)
	f.rod(dial,dial+Vector3.BACK*.012,.055,-1.,20)
	f.paint(Color("e4d6b9"),.44)
	f.rod(dial+Vector3.BACK*.012,dial+Vector3.BACK*.014,.045,-1.,20)
	f.paint(Color("bd3523"),.5)
	f.rod(dial+Vector3.BACK*.016,dial+Vector3(.021,.028,.016),.003,-1.,6)
	f.paint(bright,.29,.74)
	f.pipe([p+Vector3(.321,.39,.14),p+Vector3(.321,.31,.14),
		p+Vector3(.352,.243,.256),p+Vector3(.352,.175,.26)],.008)

static func _cup_and_light()->Mesh:
	var f:=Forge.new()
	var saucer:=Vector3(.16,0,.1)
	var cup:=saucer+Vector3.UP*.008
	f.paint(Color("eddfc0"),.24,.04)
	f.pivot=Bakery.GLAZE
	f.rod(saucer,saucer+Vector3.UP*.008,.073,.079,24)
	f.turned(saucer,[Vector2(.07,.004),Vector2(.092,.011),Vector2(.105,.019),
		Vector2(.106,.023),Vector2(.096,.021),Vector2(.077,.008)],28)
	f.turned(cup,[Vector2(.032,0),Vector2(.033,.008),Vector2(.043,.018),
		Vector2(.052,.046),Vector2(.056,.085),Vector2(.055,.089)],28)
	f.turned(cup,[Vector2(.051,.07),Vector2(.052,.089)],28,Basis.IDENTITY,true)
	f.ring(cup+Vector3(.054,.051,0),Vector3.BACK,.026,.006,16,6,PI*.39,PI*1.61)
	f.pivot=Vector2.INF
	f.paint(Furniture.BRONZE,.34,.53)
	f.ring(cup+Vector3.UP*.089,Vector3.UP,.0535,.002,28,5)
	f.paint(Color("723315"),.22)
	f.drink(cup+Vector3.UP*.077,.052,28,Forge.Drink.LATTE)
	var light:=Vector3(-.12,0,-.05)
	f.paint(Furniture.BRONZE,.37,.69)
	f.turned(light,[Vector2(.067,0),Vector2(.067,.012),Vector2(.054,.018),
		Vector2(.013,.028),Vector2(.01,.123),Vector2(.031,.13)],22)
	f.rod(light+Vector3.UP*.191,light+Vector3.UP*.205,.028,.015,16)
	f.ring(light+Vector3.UP*.105,Vector3.UP,.085,.003,24,5)
	f.paint(Color("dca15d"),.54,.08,.39)
	f.turned(light,[Vector2(.085,.105),Vector2(.084,.119),Vector2(.068,.154),
		Vector2(.051,.182),Vector2(.024,.193)],24)
	f.rod(light+Vector3.UP*.106,light+Vector3.UP*.111,.084,-1.,24)
	Bakery.place_setting(f)
	return f.mesh()

# Diamond wire infill between the existing end posts of the lookout.
# The two planes of wire touch at each crossing. Clip at the actual
# handrail and kick plate so no strand ends in the entrance.
static func _lookout_wire(f: Forge, left: float, right: float) -> void:
	var width := right-left
	var height := 1.15-.237
	var pitch := .112
	for sign_x: float in [-1.,1.]:
		var first := left if sign_x>0. else right
		var here := Vector3(first,.237,-6.+sign_x*.0038)
		var across := Vector3.RIGHT*sign_x
		for i in range(-floori(height/pitch),ceili(width/pitch)):
			var offset := pitch*i
			var start := maxf(-offset,0.)
			var finish := minf(width-offset,height)
			if finish-start<.014: continue
			var a := here+across*(offset+start)+Vector3.UP*start
			var b := here+across*(offset+finish)+Vector3.UP*finish
			f.rod(a,b,.0041,.0041,5,false)

## The lookout: a boarded deck by the telescope, with steps to sit on and the whole wheel overhead.
func _lookout():
	var f := Forge.new()
	f.paint(TIMBER,.64,0.,0.,Forge.TIMBER)
	for i in 34: f.box(Vector3(-5.2+i*.315,.05,0),Vector3(.29,.10,12.))
	f.paint(DARKWOOD,.6,0.,0.,Forge.TIMBER)
	for s in [-1.,1.]: f.box(Vector3(s*5.4,.09,0),Vector3(.18,.18,12.2))
	# tiered seats at the back
	for k in 3:
		f.paint(TIMBER,.62,0.,0.,Forge.TIMBER)
		f.box(Vector3(0,.42+k*.42,5.+k*.9),Vector3(9.4,.08,.9))
		f.paint(DARKWOOD,.7,0.,0.,Forge.TIMBER)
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
		_lookout_wire(f,span[0]+.1,span[1]-.1)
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
	g.paint(DARKWOOD,.6,0.,0.,Forge.TIMBER)
	for x in [-.9,.9]: g.box(Vector3(x,.95,0),Vector3(.10,1.9,.10))
	g.box(Vector3(0,1.96,0),Vector3(2.3,.08,.5))
	Service.sign_(g,Service.ORCHARD,Vector3(0,1.42,.05),Vector2(1.7,.85),Basis.IDENTITY,.6)
	Service.sign_(g,Service.POND,Vector3(0,1.42,-.05),Vector2(1.7,.85),Basis(Vector3.UP,PI),.6)
	DetailGrid.many(root,"Notices",g.mesh(),art_mat([[Vector3(0,1.9,1.),3.,WARM,.9],[Vector3(0,1.9,-1.),3.,WARM,.9]]),[spot(-13.,424.,0.),spot(58.,436.6,0.),spot(-96.,436.6,0.),spot(168.,424.,.0)],[],160.,true)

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
		DetailGrid.many(host,"PetalFall" if airborne else "Windrows",f.mesh(),Mats.sm("relay_blossom",{"drift":airborne}),trees,[],48.,false,6.,32.)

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
	DetailGrid.many(host,"TreeGardens",grass.mesh(),Mats.sm("relay_prop"),beds,[],82.,true)
	DetailGrid.many(host,"VergeGrass",tuft(35,.163,.46,.242,748),Mats.sm("relay_leaf",{"mode":1}),blades,[],52.,false,.35,34.)
	for v in 2:
		var m:=tree(2,86+v)
		var leaf:=Canopy.material({"petals":.80-.11*v,"petal":Color("ffc1d4") if v else Color("ffdee3")})
		for t:Transform3D in crowns[v]:
			Kit.rail_part(body,t.origin+t.basis.y.normalized()*.24,t*m[2],.25)
		Forge.many(host,"YoshinoWood%d"%v,m[0],bark_material(),crowns[v],[],260.,true,0.,62.)
		Forge.many(host,"YoshinoFlowers%d"%v,m[1],leaf,crowns[v],[],266.,true,1.,62.)
		petal_drift(host,crowns[v],v)

