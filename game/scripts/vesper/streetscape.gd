extends RefCounted
const Plan = preload("res://scripts/vesper/plan.gd")
const Air = preload("res://scripts/local_air.gd")
const Horizon = preload("res://scripts/city_horizon.gd")
const Ramp = preload("res://scripts/vesper/motor_link.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Access = preload("res://scripts/vesper/access.gd")
const Portal = preload("res://scripts/vesper/portal.gd")
const INK := Color("1f2934")
const IRON := Color("697887")
const BOARD_COLORS := [
	Color("ff584c"),Color("56bfff"),Color("ffc683"),
	Color("ffa747"),Color("ff894e"),Color("7fb4d0"),
	Color("f8bd73"),Color("cbe0ff"),Color("ff6140"),
	Color("ff7639"),Color("48e3e1"),Color("fa4089"),
	Color("ff9478"),Color("ade9cb"),Color("ffd89a"),
	Color("ed993e"),Color("ff9975"),Color("ffbf57"),
	Color("a7dcff"),Color("80b4ed"),Color("f7d043"),
	Color("eb8c56"),Color("50dce7"),Color("ffc23a"),
]
# Pages in each row belong to one parity of the persistent block address.
# The first two district posters are reserved on the west and northwest
# approaches to each Plan.STOPS entry. No row shares a page with another.
const BOARD_PAGES := [
	[3,6,9,12,2,18],
	[0,15,5,11,19,20],
	[4,7,10,13,17,21],
	[1,16,8,14,22,23],
]
var towers := preload("res://scripts/vesper/architecture.gd").new()
var shops := preload("res://scripts/vesper/street.gd").new()
var squares := preload("res://scripts/vesper/squares.gd").new()
var sky_media := preload("res://scripts/vesper/sky_media.gd").new()
var avenue := Avenue.new()
var drainage := preload("res://scripts/vesper/gutter.gd").new()
var kerb := preload("res://scripts/vesper/kerb.gd").new()
var returns := preload("res://scripts/vesper/alley_return.gd").new()
var deck := ShaderMaterial.new()
var poster := ShaderMaterial.new()
var palette := {}
var quality := 2
var pending: Batch
var frontage := 0
var sign_map := Image.create(384,72,false,Image.FORMAT_RGBAH)
# Keep gameplay's three-by-three lamp neighbourhood separate from the
# reflectors. Each visible shop supplies a half-metre emission/height card.
var reflection_map := Image.create(384,200,false,Image.FORMAT_RGBAH)
var sign_texture := ImageTexture.create_from_image(reflection_map)
var sign_center := Vector2i.MAX
var sign_origin := Vector2i.MAX
const BIN_SIZE := Batch.GroundContacts.SIZE
var receivers := Image.create(BIN_SIZE.x,BIN_SIZE.y*9,false,Image.FORMAT_RGBAH)
var receiver_texture := ImageTexture.create_from_image(receivers)
# One 17 by 3 patch per nearby city block. The last column describes
# the district gate straddling the block boundary and the street lamps.
var yard_lights:=Image.create(17,27,false,Image.FORMAT_RGBAH)
var yard_texture:=ImageTexture.create_from_image(yard_lights)
var last_eye := Vector3.INF
var last_focus := -1.

# A two-ring near zone holds up to 25 blocks. Only the four closest can
# resolve a 2 cm rounding. Swapping the shared mesh leaves the instance
# transforms, wear seed and collisions untouched.
func update_profiles(blocks: Dictionary, center: Vector2i, eye: Vector3, lens:Camera3D=null) -> void:
	var focus:=Horizon.focal(lens)
	if last_eye.distance_squared_to(eye)<36. and absf(last_focus-focus)<maxf(1.,focus*.01): return
	last_focus=focus
	last_eye = eye
	# The closest point of the block bounds the projected error for every
	# attached part. Include projecting masts, bridges and cantilevers.
	for block:Node3D in blocks.values():
		if not block.has_meta(&"horizon"):continue
		var page:Horizon=block.get_meta(&"horizon")
		var offset:=(eye-block.position-Plan.CENTRE).abs()
		var distance:=maxf(1.,maxf(offset.x,offset.z)-Plan.MID-26.)
		page.project(focus/distance if focus>0. else INF)
	for z in range(-2,3):
		for x in range(-2,3):
			var block: Node3D = blocks.get(center+Vector2i(x,z))
			if not block or not block.has_meta("casework"): continue
			var fittings: MultiMesh = block.get_meta("casework")
			var at := (eye-block.position-Plan.CENTRE).abs()
			var close := maxf(at.x,at.z)<Plan.MID+(77. if fittings.mesh==Batch.profile() else 64.)
			var stock: Mesh = Batch.profile() if close else palette.cube
			if fittings.mesh!=stock: fittings.mesh=stock

func reflect_signs(blocks: Dictionary, center: Vector2i, origin: Vector2i) -> void:
	if sign_center == center and sign_origin == origin: return
	sign_center = center
	sign_origin = origin
	# All 25 cells already have complete storefronts at LOD 0. Missing
	# coastal cells and public plazas must erase the old occupant's image.
	reflection_map.fill(Color(0,0,0,0))
	for z in 5:
		for x in 5:
			var neighbour:Node3D=blocks.get(center+Vector2i(x-2,z-2))
			if neighbour and neighbour.has_meta("frontages"):
				reflection_map.blit_rect(neighbour.get_meta("frontages"),Rect2i(0,0,384,8),Vector2i(0,(z*5+x)*8))
	sign_map.fill(Color(0,0,0,0))
	receivers.fill(Color(0,0,0,0))
	yard_lights.fill(Color.TRANSPARENT)
	var berths := PackedVector4Array()
	berths.resize(9)
	for y in 3:
		for x in 3:
			var node: Node3D = blocks.get(center+Vector2i(x-1,y-1))
			if node and node.has_meta("berths"):
				berths[y*3+x] = node.get_meta("berths")
			sign_map.blit_rect(reflection_map,Rect2i(0,((y+1)*5+x+1)*8,384,8),Vector2i(0,(y*3+x)*8))
			if node and node.has_meta("supports"):
				receivers.blit_rect(node.get_meta("supports"),Rect2i(Vector2i.ZERO,BIN_SIZE),Vector2i(0,(y*3+x)*BIN_SIZE.y))
			var row:=(y*3+x)*3
			if node and node.has_meta("yard_lights"):
				yard_lights.blit_rect(node.get_meta("yard_lights"),Rect2i(0,0,17,3),Vector2i(0,row))
			if node:
				var gate:=node.get_node_or_null("Market viaduct") as Node3D
				if gate:
					var district:=Plan.district(center+Vector2i(x-1,y-1))
					yard_lights.set_pixel(16,row,Color(Avenue.LANTERN[district].srgb_to_linear(),gate.position.z))
					yard_lights.set_pixel(16,row+1,Plan.INK[district].srgb_to_linear())
	yard_texture.update(yard_lights)
	sign_texture.update(reflection_map)
	receiver_texture.update(receivers)
	deck.set_shader_parameter("berths",berths)
	deck.set_shader_parameter("map_cell",Vector2(center-origin))
	shops._window.set_shader_parameter("map_cell",Vector2(center-origin))

func _init() -> void:
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://shaders/vesper/luminous.gdshader")
	glow.set_shader_parameter("diffuser",preload("res://assets/finishes/luminaire.png"))
	glow.set_shader_parameter("abrasion",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	glow.set_shader_parameter("deposits",preload("res://worlds/brumere/wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
	var shell := ShaderMaterial.new()
	shell.shader = preload("res://shaders/vesper/hardscape.gdshader")
	shell.set_shader_parameter("baked_paint",preload("res://assets/finishes/vesper_0.png"))
	shell.set_shader_parameter("grain",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	shell.set_shader_parameter("coat",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	Avenue.bind_wear(shell)
	Avenue.bind_plinth(shell)
	shell.set_shader_parameter("timber",preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))
	palette = {"glow":glow, "shell":shell, "cube":BoxMesh.new(), "shapes":{}}
	deck.shader = preload("res://shaders/vesper/pavement.gdshader")
	preload("res://scripts/vesper/motor_bridge.gd").bind_pavement(deck)
	deck.set_shader_parameter("sign_map",sign_texture)
	shops._window.set_shader_parameter("sign_map",sign_texture)
	deck.set_shader_parameter("supports",receiver_texture)
	deck.set_shader_parameter("yard_lights",yard_texture)
	deck.set_shader_parameter("asphalt_ao",preload("res://assets/vesper/paving/asphalt_04_ao_2k.jpg"))
	deck.set_shader_parameter("paving_ao",preload("res://assets/vesper/paving/concrete_pavement_02_ao_2k.jpg"))
	deck.set_shader_parameter("signs",preload("res://assets/vesper/adverts/shops.png"))
	deck.set_shader_parameter("tar",preload("res://assets/vesper/paving/asphalt_04_diff_2k.jpg"))
	deck.set_shader_parameter("grit",preload("res://assets/vesper/paving/asphalt_04_nor_gl_2k.jpg"))
	deck.set_shader_parameter("binder",preload("res://assets/vesper/paving/asphalt_04_rough_2k.jpg"))
	deck.set_shader_parameter("road_level",preload("res://assets/vesper/paving/asphalt_04_disp_2k.jpg"))
	deck.set_shader_parameter("cement",preload("res://assets/vesper/paving/concrete_pavement_02_diff_2k.jpg"))
	deck.set_shader_parameter("inclusions",preload("res://assets/finishes/ceramic.png"))
	deck.set_shader_parameter("stone",preload("res://assets/vesper/paving/concrete_pavement_02_nor_gl_2k.jpg"))
	deck.set_shader_parameter("cast_rough",preload("res://assets/vesper/paving/concrete_pavement_02_rough_2k.jpg"))
	deck.set_shader_parameter("paver_level",preload("res://assets/vesper/paving/concrete_pavement_02_disp_2k.jpg"))
	deck.set_shader_parameter("worn",preload("res://assets/surfaces/worn_asphalt_diff_1k.jpg"))
	deck.set_shader_parameter("aggregate_level",preload("res://assets/surfaces/worn_asphalt_disp_1k.jpg"))
	deck.set_shader_parameter("alloy",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	poster.shader = preload("res://shaders/vesper/skyboard.gdshader")
	poster.set_shader_parameter("atlas",preload("res://assets/vesper/adverts/wall.png"))
	poster.set_shader_parameter("tidal",preload("res://assets/vesper/adverts/tide_undertow.png"))
	poster.set_shader_parameter("culture",preload("res://assets/vesper/adverts/tide_nocturne.png"))
	poster.set_shader_parameter("residue",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	poster.set_shader_parameter("scratches",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))

func discard_pending() -> void:
	if pending:
		pending.root.free()
		pending = null

# A new near block is several hundred metres away. Keep the old LOD
# visible while assembling the next one off-tree, one frontage at a time.
func stream(cell: Vector2i, lod: int, transit: Node3D) -> Node3D:
	if lod != 0 or Plan.square(cell): return build(cell,lod,transit)
	var district := Plan.district(cell)
	if not pending:
		pending = _base(cell,district,lod)
		frontage = 0
		return null
	if frontage < 4:
		shops.build(pending,cell,district,lod,frontage,1)
		frontage += 1
		return null
	var b := pending
	pending = null
	return _finish(b,cell,district,lod,transit)

func build(cell: Vector2i, lod: int, transit: Node3D) -> Node3D:
	var district := Plan.district(cell)
	var b := _base(cell,district,lod)
	if not Plan.square(cell): shops.build(b,cell,district,lod)
	return _finish(b,cell,district,lod,transit)

func _base(cell: Vector2i, district: int, lod: int) -> Batch:
	var b := Batch.new(palette)
	b.fabrication_key = float(hash(cell)%65521)/65521.
	b.root.name = "Block_%d_%d_%d" % [cell.x,cell.y,lod]
	var slab := Plan.BLOCK-16.
	var pigment := Color(Plan.INK[district],.5 if Plan.square(cell) else 1.)
	# The four awnings alternate sides according to the same low bits in
	# Concourse.build. Preserve that layout in the ground material at any LOD.
	if cell == Plan.STOPS[district]+Vector2i.UP:
		pigment.a = (32.+float(hash(cell)&15))/255.
	b.box(Plan.CENTRE-Vector3.UP*.25,Vector3(Plan.BLOCK,.5,Plan.BLOCK),pigment,deck)
	# Recess the support below the chipped edge. The original collider
	# stays continuous, including at joints between neighbouring moulds.
	var paving := slab
	if lod == 0:
		paving -= kerb.WIDTH*2.
		b.box(Plan.CENTRE+Vector3.UP*.04,Vector3(slab-.034,.137,slab-.034),pigment,deck)
		kerb.build(b.root,cell)
		b.solid(Plan.CENTRE+Vector3.UP*.01,Vector3(slab,.22,slab))
	b.box(Plan.CENTRE+Vector3.UP*.05,Vector3(paving,.14,paving),pigment,deck)
	if lod==0: b.ground = Batch.GroundContacts.new()
	if Plan.exchange(cell):
		pass # The terminal and its stacked links are built by Transit.
	elif Plan.square(cell):
		squares.build(b,cell,district,lod)
		sky_media.plaza(b.root,cell,district)
	else:
		var open := Access.public_corner(cell)
		var upper := Batch.new(palette) if open >= 0 and lod == 0 else null
		# The outer ring keeps the full structural envelope. Only the
		# fittings in its existing opaque batch may be subpixel-culled.
		if lod>0:b.horizon_material=towers._surface
		towers.build(b,cell,district,mini(lod,1),upper,lod,quality>0)
		_screens(b,cell,district,lod,upper,open)
		if upper:
			upper.root.name = "Crown"
			b.root.add_child(upper.finish(true))
			var door := Portal.new()
			door.build(palette,cell,open)
			b.root.add_child(door)
	return b

func _finish(b: Batch, cell: Vector2i, district: int, lod: int, transit: Node3D) -> Node3D:
	if lod == 0 and not Plan.square(cell):
		returns.install(b,cell)
		var open := Access.public_corner(cell)
		for i in 4:
			b.ground.walls(cell,i,i==open)
			if i != open:
				b.solid(Access.centre(i)+Vector3.UP*4.5,Vector3(Plan.LOT,9.,Plan.LOT))
	transit.build(b,cell,district,lod)
	if b.ground:
		b.root.set_meta("supports",b.ground.data)
		b.ground = null
	avenue.build(b,cell,district,lod)
	if lod==0:
		drainage.build(b.root,cell)
		if quality>0:
			if Plan.exchange(cell):_interchange_glow(b.root,district,Ramp.variant(cell))
			# A patch of spray at the open junction, below the railway.
			var mist:=Air.pocket(b.root,Vector3(0.,1.64,0.),Vector3(29.,6.4,29.),
				.0114 if Plan.exchange(cell) else .0082,Color("b7c1cd"),3.,float(posmod(hash(cell),97))*.25)
			mist.name = "Crossing spray"
			if Plan.STOPS.has(cell):
				for side: float in [-1.,1.]:
					_bounce(b.root,Vector3(side*7.56,7.16,34.),Avenue.LANTERN[district],2.12,8.4,.091)
	if lod < 2: _edge(b,cell)
	return b.finish(lod == 0)

# Cross-light a few transfer structures. Cold light from the rail line
# separates the deck from the work lights under the cable anchor rooms.
func _interchange_glow(parent:Node3D,district:int,transfer:int)->void:
	var warm:=Color("ff9e57")
	var arc:=Color("8cd9ff").lerp(Plan.INK[district],.34)
	for i in 2:
		var spin:=Basis(Vector3.UP,i*PI*.5)
		var foot:=Vector3(49.,53.4,172.) if i==0 else Vector3(145.,53.4,19.)
		if i==0 or quality==2:
			_flood(parent,foot,foot+spin*Vector3(13.,-49.,-9.),arc,145.,24.)
		var p:=Vector3(35.,18.76,2.84) if i==0 else Vector3(2.84,32.27,84.)
		_flood(parent,p,p+Vector3(5.,-p.y,6.),warm if i==0 else arc,90.,31.)
		if quality>=2:
			# Keep the pool beneath the flood, below the rail deck.
			Air.pocket(parent,p*Vector3(1.,.46,1.)+Vector3(2.7,0.,3.24),
				Vector3(19.,p.y*.97,17.),.0074,Color("c4d1da"),3.,float(i)*2.3)
	if transfer==1:return
	var core:=Vector3(55.,0.,55.)
	for d:Vector3 in [Vector3(-1.,0.,-1.),Vector3(1.,0.,1.)]:
		_flood(parent,core+d*9.1+Vector3.UP*37.,core+d*16.+Vector3.UP*4.,warm,167.,35.)
		if quality==2:
			_flood(parent,core+d*7.7+Vector3.UP*52.,core+d*1.4+Vector3.UP*87.,arc,152.,25.)

func _flood(parent:Node3D,p:Vector3,target:Vector3,tint:Color,power:float,spread:float):
	var light:=SpotLight3D.new()
	light.transform=Transform3D(Basis.looking_at(target-p),p)
	light.light_color=tint
	light.light_energy=power
	light.light_volumetric_fog_energy=.35 if p.y>50. and target.y<1. else 1.39
	light.light_specular=.42
	light.light_size=.88
	light.spot_range=p.distance_to(target)*1.42
	light.spot_angle=spread
	light.spot_angle_attenuation=1.45
	light.distance_fade_enabled=true
	light.distance_fade_begin=119.
	light.distance_fade_length=80.
	# One warm overhead at the lower ramp casts through the bridgework.
	# The shadow fades independently, before the small local volume ends.
	if quality>=2 and p.y<21.:
		light.shadow_enabled=true
		light.shadow_bias=.021
		light.shadow_normal_bias=.39
		light.distance_fade_shadow=31.
		light.distance_fade_begin=65.
		light.distance_fade_length=26.
	parent.add_child(light)

static func board_page(c: Vector2i, district: int, side: int) -> int:
	# A 2x2 neighbourhood uses four disjoint pools, including across
	# district boundaries. Rotate the entire block to reserve a hero panel,
	# never override just one side and accidentally duplicate another.
	var pages: Array = BOARD_PAGES[posmod(c.x,2)+2*posmod(c.y,2)]
	var offset := c-Vector2i(Plan.STOPS[district])
	var key := hash(Vector3i(c.x,743,c.y))
	var step := -1 if key&128 else 1
	var phase := posmod(key,6)
	if offset==Vector2i.LEFT:
		phase = pages.find(district*3)-step
	elif offset==Vector2i(-1,-1):
		phase = pages.find(district*3+1)
	return pages[posmod(phase+side*step,6)]

func _screens(b, c: Vector2i, district: int, lod: int, upper, open: int) -> void:
	var anchor: Vector2i = Plan.STOPS[district]
	var id := hash(c)
	for side in 4:
		var key := hash(Vector2i(id,side))
		var yaw := side * PI * .5
		var axes := Basis(Vector3.UP,yaw)
		var x := -43.5 if (key & 8) else 43.5
		var at := Plan.CENTRE + axes * Vector3(x,0.,Plan.MID-11.7)
		if c == anchor + Vector2i(-1,0) and side == 1:
			_board(upper if upper and open==1 else b,Vector3(Plan.BLOCK-11.,21.3,24.),yaw-.27,12.,board_page(c,district,side),lod)
		elif c == anchor + Vector2i(-1,-1) and side == 0:
			_board(upper if upper and open==3 else b,Vector3(Plan.BLOCK-12.3,27.,Plan.BLOCK-12.3),PI*.25,16.,board_page(c,district,side),lod)
		elif c == anchor + Vector2i(-1,-1) and side == 1:
			continue
		elif key % 10 < (5 if district in [0,3] else 2):
			var w := 11. + float((key>>6)%9)
			# The final approach of 19 and its point reflection on 20
			# run beside these street faces. Keep the campaign and 1:2
			# aspect, but seat the housing below the lowest flange.
			if (side==2 and Plan.braid(c+Vector2i.LEFT)) or (
					side==0 and Plan.braid(c+Vector2i(2,1))):
				w=7.8
			elif (side==1 and (Plan.refuge(c+Vector2i.RIGHT) or (
					at.z<Plan.MID and Plan.braid(c+Vector2i.ONE)))) or (side==3 and Plan.refuge(c)):
				# Both emergency bays and the high approach to 19 leave
				# room for a 30 m campaign below the setback.
				w=minf(w,15.)
			var corner := int(at.x>Plan.MID)+2*int(at.z>Plan.MID)
			_board(upper if upper and open==corner else b,at+Vector3.UP*(w+10.),yaw,w,board_page(c,district,side),lod)

func _board(b, at: Vector3, yaw: float, w: float, index: int, lod: int) -> void:
	var axes := Basis(Vector3.UP,yaw)
	var tint: Color = BOARD_COLORS[index]
	b.box(at,Vector3(w+.67,w*2.+.7,.74),INK,null,yaw)
	b.box(at+axes.z*.39,Vector3(w,w*2.,.1),Color(tint,(index+.5)/32.),poster,yaw)
	if lod != 0: return
	# This lamp stands in for light *from* the screen. A specular image of
	# the bulb on the screen itself would burn through the printed title.
	if quality>0: _bounce(b.root,at+axes.z*2.4-axes.y*w*.49,tint,42.,minf(w*1.33,at.y-.49*w+3.4),0.)
	# Folded rain hood, a return at the sill and the bottom driver housing.
	var sill := at-axes.y*w
	b.box(at+axes.y*(w+.17)+axes.z*.21,Vector3(w+.83,.17,1.23),IRON,null,yaw)
	b.box(sill-axes.y*.084+axes.z*.379,Vector3(w+.46,.19,.42),IRON,null,yaw)
	b.box(sill-axes.y*.43+axes.x*w*.28,Vector3(2.43,.46,.65),INK,null,yaw)
	# Only the podium is guaranteed to exist behind the screen. Seat the
	# steel ties on its real wall planes below the minimum 29 m roofline.
	var wall := Plan.MID-Access.centre(0).x+preload("res://scripts/vesper/architecture.gd").PODIUM*.5
	for side: float in [-1.,1.]:
		var spine := at+axes.x*(w*.287*side)-axes.z*.49
		b.box(spine,Vector3(.37,2.*w-.18,.32),IRON,null,yaw)
		var gap := (spine-Plan.CENTRE).abs()-Vector3.ONE*wall
		var dx := gap.x/maxf(.001,absf(axes.z.x))
		var dz := gap.z/maxf(.001,absf(axes.z.z))
		var plate := Vector3(.23,.93,.69) if dx>dz else Vector3(.69,.93,.23)
		for y: float in [13.4,19.8,26.1]:
			if y+2.35>at.y+w:continue
			var joint := Vector3(spine.x,y,spine.z)
			var foot := joint-axes.z*maxf(dx,dz)
			b.box(foot,plate,IRON)
			b.beam(foot,joint,.34,.38,IRON)
			b.beam(foot,joint+axes.y*2.35,.19,.22,INK)
		# Individual service clips pinch the edge seal. Short active
		# sections replace the continuous neon outline of the old hoarding.
		var edge := at+axes.x*(w*.5+.067)*side+axes.z*.401
		b.box(edge,Vector3(.176,w*2.,.145),Color("151c23"),null,yaw)
		for i in 5:
			var clasp := edge+axes.y*((i-2)*w*.447)
			b.box(clasp+axes.x*.065*side,Vector3(.372,.232,.258),IRON,null,yaw)
			if (i+index+int(side>0.))%3==0:
				var lift := -.84 if i==4 else .84
				b.box(clasp+axes.x*.154*side+axes.y*lift,Vector3(.069,1.466,.113),tint,b.glow,yaw)
	for i in 3:
		b.box(at+axes.y*(i-1)*w*.83-axes.z*.424,Vector3(w*.96,.21,.19),IRON,null,yaw)

func _bounce(parent: Node3D, at: Vector3, tint: Color, energy: float, reach: float, specular:=.21) -> void:
	var lamp := Kit.omni(parent,at,tint,energy,reach)
	lamp.light_specular = specular
	lamp.light_size = 1.4
	lamp.light_volumetric_fog_energy = 1.45
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 43.
	lamp.distance_fade_length = 24.

func _edge(b, c: Vector2i) -> void:
	# The last avenue faces the breakwater. Leave the central routes open.
	for side in 4:
		var outward := Vector2i(0,1)
		match side:
			1: outward = Vector2i(1,0)
			2: outward = Vector2i(0,-1)
			3: outward = Vector2i(-1,0)
		if Plan.valid(c+outward): continue
		var yaw := side*PI*.5
		var axis := Basis(Vector3.UP,yaw)
		var at := Plan.CENTRE+axis.z*(Plan.MID-.5)
		b.solid(at+Vector3.UP*3.,Vector3(Plan.BLOCK,6.,1.) if side%2==0 else Vector3(1.,6.,Plan.BLOCK))
		preload("res://scripts/vesper/breakwater.gd").build(b,at,yaw,c)
