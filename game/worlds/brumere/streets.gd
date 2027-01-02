extends RefCounted
## Four corners or pairs of long sheds, with narrow service lanes behind
## the street elevations. All decisions use the lot address, independent of LOD.
const Batch = preload("batch.gd")
const BayRelief := preload("bay_relief.gd")
const Elevations := preload("street_elevations.gd")
const Gothic := preload("gothic_fronts.gd")
const ShopArcade := preload("shop_arcade.gd")
const Gas := preload("gas_pool.gd")
const RoofWorks := preload("roof_works.gd")
const TallRoofs := preload("tall_roofs.gd")
const Terraces := preload("terraces.gd")
const StreetBays := preload("street_bays.gd")
const Foundation := preload("foundation.gd")
const Register := preload("street_register.gd")
const FrontRoom := preload("front_room.gd")
var atlas:Register.Atlas
var register:=Register.new()
# The reserve extends to the inside kerb. Keep the public frontage on
# the opposite, street-facing edge of the block in every streaming tier.
const RESERVE := 18.
const RAIL_FRONT := 20.
const SIDEWALK := 34.-RESERVE
const SLAB_AXIS := RESERVE+SIDEWALK*.5
const FACADES := [
	[Color("814e3d"),Color("673d34"),Color("725849"),Color("907e69")],
	[Color("623d33"),Color("72453b"),Color("4e3733"),Color("814c36")],
	[Color("978971"),Color("9b886e"),Color("777666"),Color("906d5a")],
	[Color("675e57"),Color("7a756d"),Color("55504f"),Color("736254")],
	[Color("784737"),Color("6b4339"),Color("967f61"),Color("735e51")]]
const ROOF := [Color("2f373c"),Color("382f30"),Color("345750"),Color("272936"),Color("334653")]
const PAINT := [Color("1f3530"),Color("441e1a"),Color("253e3c"),Color("342538"),Color("213137")]
const SHOPS := ["HART & VANE","THE IVORY KEY","GAS & COKE","LARK'S TEAS","FENN & SONS",
	"IRONMONGER","APOTHECARY","BELL & DIAL","THE EMPORIUM","PENDULUM","MOSS & VALE",
	"TELEGRAPH","THE LAMPLIGHT","EASTERN POST","BEYOND DAWN","COPPER FINCH"]
const IRON := Color("282c2e")
const BRASS := Color("a27744")
const STONE := Color("9f9078")
const AMBER := Color("ffb25e")
const CAP := Color("74685d")
const WARM := Color("81462e")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
# Ground shops always use the original frontage. The upper storeys are on
# their own module, sent to the wall material in the low bits of COLOR.a.
const BAY := [3.25,2.73,3.68,4.15,2.96,3.42,4.61,3.93]
const PITCHES := [[1,4,5,2],[2,3,6,7],[3,7,2,5],[1,4,1,0],[5,3,0,7]]
const ROOFLINES := [[8,11,9,8,12],[13,13,10,8,11],[14,8,14,9,11],[11,9,11,12,9],[10,11,10,8,12]]
var gardens := preload("woodland.gd").new()
var _fronts := ShaderMaterial.new()
var _masonry := ShaderMaterial.new()
var _slabs := {}
var _signwriting := ShaderMaterial.new()
var _fumes := ShaderMaterial.new()
var _card := QuadMesh.new()
var shops := preload("shopfronts.gd").new()

func _init() -> void:
	_fronts.shader = preload("facade.gdshader")
	preload("res://scripts/finish_detail.gd").bind(_fronts)
	_fronts.set_shader_parameter("town_fronts",preload("res://assets/town_facades/brume_fronts.png"))
	_fronts.set_shader_parameter("town_relief",preload("res://assets/town_facades/brume_relief.png"))
	_fronts.set_shader_parameter("town_rooms",preload("res://assets/town_facades/brume_rooms.png"))
	_fronts.set_shader_parameter("parlours",preload("res://assets/patina/brume_0.png"))
	_fronts.set_shader_parameter("limewash",preload("res://assets/finishes/brume_0.png"))
	_fronts.set_shader_parameter("freestone",preload("res://assets/finishes/brume_1.png"))
	_fumes.shader = preload("chimney.gdshader")
	_fronts.set_shader_parameter("grime",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	_fronts.set_shader_parameter("glass_deposits",preload("wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
	_fronts.set_shader_parameter("brick",preload("res://assets/botanical/red_brick_03_diff_1k.jpg"))
	_fronts.set_shader_parameter("brick_n",preload("res://assets/surfaces/red_brick_03_nor_gl_1k.jpg"))
	_fronts.set_shader_parameter("brick_r",preload("res://assets/surfaces/red_brick_03_rough_1k.jpg"))
	_fronts.set_shader_parameter("ashlar",preload("res://assets/botanical/sandstone_blocks_05_diff_1k.jpg"))
	_fronts.set_shader_parameter("ashlar_n",preload("res://assets/surfaces/sandstone_blocks_05_nor_gl_1k.jpg"))
	_fronts.set_shader_parameter("ashlar_r",preload("res://assets/surfaces/sandstone_blocks_05_rough_1k.jpg"))
	_masonry.shader = preload("masonry.gdshader")
	for texture_name in ["ashlar","ashlar_n","ashlar_r","grime","freestone"]:
		_masonry.set_shader_parameter(texture_name,_fronts.get_shader_parameter(texture_name))
	_masonry.set_shader_parameter("silt",preload("wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
	_masonry.set_shader_parameter("worn_n",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	_signwriting.shader = preload("signwriting.gdshader")
	_signwriting.set_shader_parameter("sign_a",preload("prints/sign_a.png"))
	_signwriting.set_shader_parameter("sign_b",preload("prints/sign_b.png"))
	_signwriting.set_shader_parameter("sign_c",preload("prints/sign_c.png"))
	_signwriting.set_shader_parameter("sign_d",preload("prints/sign_d.png"))
	_signwriting.set_shader_parameter("fibres",preload("res://assets/surfaces/wood_cabinet_worn_long_nor_gl_1k.jpg"))
	_signwriting.set_shader_parameter("varnish",preload("res://assets/surfaces/wood_cabinet_worn_long_rough_1k.jpg"))

func build(b: Batch, city: int, cell: Vector2i, lod: int) -> void:
	if lod<2: RoofWorks.install(b,_fronts)
	b.palette["facade"] = _fronts
	if lod<2: Elevations.install(b)
	b.palette["masonry"] = _masonry
	b.palette["smoke"] = _fumes
	b.palette.meshes["plume"] = _card
	b.palette["signwriting"] = _signwriting
	b.palette.meshes["fascia"] = _card
	if cell==Vector2i(0,2):
		preload("minster.gd").new().build(b,city,lod,self)
		return
	var key := hash(Vector3i(cell.x,city+361,cell.y))
	var rail := cell.y == 0
	var fringe := cell.length() > 12.
	var style:=Register.style_at(city,cell,key)
	var layout:=Register.rows(cell,key,style)
	var yard:=layout.y==0
	var lane := 1.5 + float((key>>4)%6)*.46
	var terrace:=Terraces.new()
	var rows:=not rail and layout.y==2
	# Widths here are half-spans. Keep access for walkers and the
	# existing rail and works yards at their original clearances.
	if rows:lane=1.82+float((key>>4)%6)*.119
	var shift := float((key>>8)%9) - 4.
	var lots := PackedVector4Array()
	var outlets := PackedVector4Array()
	for row in 2:
		var south := 1. if row else -1.
		var count:=layout[row]
		var wide:=count==1
		for col in count:
			var east := 1. if col else -1.
			var lot := hash(Vector2i(key,row*2+col+1))
			var edge := 30.6-float(lot%5)*.39
			var inner := (RAIL_FRONT+float(lot%3)*.61) if rail else (lane+float((lot>>4)%7))
			var back := 30.7 - float((lot>>7)%6)*.32
			if rows:
				inner=1.85+float((lot>>4)%7)*.134
				edge=29.01+float((key>>7)%5)*.108+float(lot%5)*.246
				back=29.17+float((key>>5)%5)*.108+float((lot>>7)%5)*.218
			var w := edge - lane - shift*east if not wide else edge*2.
			var depth := back-inner
			var at := Vector3((edge-w*.5)*east,0,south*(back-depth*.5))
			var floors := 3 + (lot>>13)%4 + (2 if cell.length() < 4. else 0)
			if fringe: floors -= 1
			if wide: floors = 3 + (lot>>17)%3
			var accent := -1
			if col == (key>>22)%count and row == (key>>14)%2:
				var variety := (key>>21)%12
				if variety < 4: accent = style
				elif variety < 8: accent = [1,3,4,6][variety-4]
				elif variety == 8 and not fringe: accent = 5
				if rail and accent in [4,5,6]: accent = -1
				if not rail and cell in [Vector2i(3,-2),Vector2i(-4,2),Vector2i(1,5)]:
					accent = 5
			# The exchange overlooks the station square. Lavish corners are
			# rare elsewhere, especially among the mills and the quays.
			var rank:=0
			if not rail and not wide and floors>=4:
				var approach:=absi(cell.x)==1 and cell.x*east<0. and cell.y==1
				var chance: int=[28,6,19,48,11][style]
				if approach or (lot>>12)%100<chance: rank=Gothic.STREET
				if approach and south>0. and cell.x==(1 if city!=2 else -1):
					rank=Gothic.CORNER
				elif not fringe and style in [0,3] and accent<0 and (lot>>10)%79==0:
					rank=Gothic.CORNER
			var plot:=Terraces.Plot.new()
			plot.at=at
			plot.w=w
			plot.d=depth
			plot.east=east
			plot.south=south
			plot.h=floors*4.
			plot.seed=lot
			plot.accent=accent
			plot.wide=wide
			plot.rank=rank
			plot.tint=FACADES[style][(lot>>17)%4]
			plot.pitch=PITCHES[style][(lot>>9)%4]
			terrace.plots[row*2+col]=plot
	if rows:terrace.build(self,b,city,cell,key,style,lod)
	var open_lot:=Vector2i(-1,0)
	if lod==0:
		if not atlas:atlas=Register.Atlas.new()
		register.survey(city,atlas)
		open_lot=register.address(city,cell)
	for index in terrace.plots.size():
		var plot:=terrace.plots[index]
		if not plot:continue
		var corners:=_house(b,plot,style,city,lod,open_lot.y if index==open_lot.x else 0)
		if lod==0:
			var foot:=plot.at-plot.recess*.5
			lots.append(Vector4(foot.x,foot.z,(plot.w-absf(plot.recess.x))*.5,(plot.d-absf(plot.recess.z))*.5))
			outlets.append(Vector4(plot.recess.x,plot.recess.z,corners,0.))
	if lod == 0: BayRelief.new().install(b,BAY)
	if lod<2: Elevations.windows(b,BAY)
	if lod < 2: _pavement(b,rail,lod,lots,false,terrace.lamps,outlets)
	if yard: _court(b,style,lod)
	if cell.y != 0 and cell.length()<8.:
		if cell!=Vector2i(-1,2): _crossing(b,city,cell,key,lod)
		if lod==0 and hash(cell)%2 and cell not in [Vector2i(-1,1),Vector2i(0,1),Vector2i(-1,2)]:
			_insulators(b)
	if lod >= 2: return
	if not rail: _street_walls(b,cell,key,lod,yard)
	if not yard and not rail and (style == 1 or key%7 == 3): _mains(b,lod,terrace)
	if lod == 0:
		shops.kerb(b,key,cell)
		_wagon(b,Vector3(8.+float(key%15),.12,32.62),PAINT[city])
		if (key>>9)%3:
			_wagon(b,Vector3(-11.-float(key%12),.12,-32.62),PAINT[style])
	for x: float in [-32.85,32.85]:
		for z: float in [-32.85,32.85]:
			_lamp(b,Vector3(x,0,z),lod)
		var side:=0 if x<0. else 1
		if not rail: _lamp(b,Vector3(x,0,terrace.lamps[side+2]),lod)
		_lamp(b,Vector3(terrace.lamps[side],0,x),lod)

func _street_walls(b:Batch,cell:Vector2i,key:int,lod:int,yard:bool) -> void:
	# The western kerb can carry a noticeboard, the northern ends
	# have letter boxes and the southern ends have benches and drays.
	# Keep open passages into the service lane and around the posts.
	var central:=absi(cell.x)==1 and cell.y in [1,2]
	if not central and not yard and key%7>1:return
	var side:=float(-cell.x) if central else (-1. if key&32 else 1.)
	var start:=Vector3(side*33.069,.12,-21.66)
	var end:=start+Z*(16.7+float((key>>4)%3))
	preload("road_iron.gd").run(b,start,end,lod,key)
	# The central pier carries a small outward-facing cantilever. A light
	# in the plane of the fence cannot cast its scrolls onto the walk.
	if central or (not yard and (key>>8)%3==0):
		var spans:=preload("road_iron.gd").span_count(end.distance_to(start),key)
		if spans==2:StreetBays.pier_lamp(self,b,(start+end)*.5,X*side,lod)
	if yard:
		# Extend along the opposite, unoccupied north kerb. Keep the
		# long side of the garden open between the stone beds and carts.
		var base:=Vector3(-side*33.069,.12,-21.66)
		preload("road_iron.gd").run(b,base,base+Z*17.94,lod,key+1)

func _pavement(b: Batch, rail: bool, lod: int, lots: PackedVector4Array, close_plan:=false,lamps:=Vector4.ZERO,outlets:=PackedVector4Array()) -> void:
	# The two possible slab layouts share their buffers across all blocks.
	# Per-block shader parameters use the actual lots, including long sheds,
	# empty yards and the service lanes. No screen-projected dark overlays.
	if lod==0:
		if not _slabs.has(rail):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = b.palette.meshes.box
			mm.instance_count = 2 if rail else 1
			_slabs[rail] = mm
			for row in mm.instance_count:
				var offset := Vector3(0,-.04,(2.*row-1.)*SLAB_AXIS if rail else 0.)
				var scale := Vector3(68.,.32,SIDEWALK if rail else 68.)
				mm.set_instance_transform(row,Transform3D(Basis.from_scale(scale),offset))
				mm.set_instance_color(row,Color("81776b").srgb_to_linear())
				mm.set_instance_custom_data(row,Color(offset.z,0.,0.,0.))
		var slab := MultiMeshInstance3D.new()
		slab.multimesh = _slabs[rail]
		slab.position = b.shift
		slab.material_override = b.palette.flags
		if lamps!=Vector4.ZERO:slab.set_instance_shader_parameter("lamp_offsets",lamps)
		for i in lots.size(): slab.set_instance_shader_parameter("lot_%d"%i,lots[i])
		for i in outlets.size(): slab.set_instance_shader_parameter("outlets_%d"%i,outlets[i])
		if close_plan:slab.set_instance_shader_parameter("close_plan",true)
		b.root.add_child(slab)
	for lane in (2 if rail else 1):
		var at := Vector3(0,-.04,(2.*lane-1.)*SLAB_AXIS if rail else 0.)
		var length := SIDEWALK if rail else 68.
		var size := Vector3(68.,.32,length)
		if lod!=0: b.box(at,size,Color("81776b"),"flags")
		b.solid(at,size)
		for s: float in [-1.,1.]:
			# The kerb must cover the vertical end of the footway slab.
			# Its return is proud by 6 mm so the faces never coincide.
			_mason(b,at+Vector3(s*33.808,.065,0),Vector3(.396,.22,length-.8),CAP)
			_mason(b,at+Vector3(0,.065,s*(length*.5-.197)),Vector3(68.012,.22,.406),CAP)
			if lod == 0:
				for x: float in [-32.,32.]:
					var p := at+Vector3(x,0,s*(length*.5-.46))
					b.part("cylinder",p+Vector3.UP*.62,Vector3(.22,.98,.22),IRON,"iron")
					# Seat the post on an iron socket, not on the raised lip.
					# The socket intersects the kerb as on a drilled joint.
					b.part("rolled",p+Y*.187,Vector3(.308,.071,.308),IRON,"iron")
					b.part("rolled",p+Y*.243,Vector3(.252,.057,.252),IRON,"iron")
					b.part("cylinder",p+Vector3.UP*1.04,Vector3(.25,.09,.25),BRASS,"brass")
					b.part("sphere",p+Vector3.UP*1.14,Vector3(.24,.22,.24),IRON,"iron")
					b.solid(p+Vector3.UP*.62,Vector3(.22,1.,.22))

# The opaque colour's spare channel carries the centre height above the
# road. It is a local datum, independent of rail grade or world rebasing.
func _mason(b: Batch, at: Vector3, size: Vector3, tint: Color, yaw := 0.) -> void:
	b.part("formed",at,size,Color(tint,at.y),"masonry",Basis(Y,yaw))

# Return only the corners that received a real rainwater shoe. The
# pavement uses the same mask, including all party-wall exceptions.
func _house(b:Batch,plot:Terraces.Plot,style:int,city:int,lod:int,tenant:=0)->int:
	var at:=plot.at
	var w:=plot.w
	var d:=plot.d
	var h:=plot.h
	var east:=plot.east
	var south:=plot.south
	var seed:=plot.seed
	var rank:=plot.rank
	var wide:=plot.wide
	var accent:=plot.accent
	var tint:=plot.tint
	var roof: Color = ROOF[city if seed%2 else style]
	var dye: Color = PAINT[city if seed%3 else (seed>>6)%5]
	var pitch:=plot.pitch
	var form: int = ROOFLINES[style][(seed>>5)%5]
	if wide: form = 13 if style==1 else (14 if style==2 else 11)
	var ridge := 2.9+float((seed>>11)%7)*.76
	if form==13: ridge = 2.45+float((seed>>16)%4)*.3
	elif form>=11: ridge = minf(ridge,5.)+(1.7 if style==3 else 0.)
	ridge=TallRoofs.pitch(w,d,form,style,seed,rank,ridge)
	var peak := at+Vector3.UP*h
	var size := Vector3(w,h,d)
	var recessed:=plot.recess!=Vector3.ZERO
	var lower:=at-plot.recess*.5
	var footprint:=size-plot.recess.abs()
	var alley:=0 if wide or d<12. or plot.linked!=Vector3.ZERO else ((8 if east>0. else 2)|(4 if south>0. else 1))
	var mask:=Batch.OVERHANG if recessed else plot.mask
	# Use the unobstructed frontage. Never aim the entrance into a
	# portico column, even where the shop wall has a large setback.
	var entrance:=X*east if not plot.recess.x else Z*south
	b.elevation(at+Y*h*.5,size,Color(tint,(style*16+pitch)/256.),plot.address,mask,alley)
	if recessed:
		# Registered upper walls retain their complete window grid. Below
		# them the shops and their collision follow a separate building line.
		var base_size:=Vector3(footprint.x,4.,footprint.z)
		b.elevation(lower+Y*2.,base_size,Color(tint,(style*16+pitch+8)/256.),plot.address,Batch.STOREFRONT,alley)
		if tenant:FrontRoom.carve(b,lower,base_size,entrance,CAP)
		else:b.solid(lower+Y*2.,base_size)
		b.solid(at+Y*(h+4.)*.5,size-Y*4.)
	elif tenant:
		FrontRoom.carve(b,lower,size,entrance,CAP)
	else:
		b.solid(at+Y*h*.5,size)
	var top:=plot.top
	var roof_centre:=peak
	var roof_span:=size
	if plot.party!=Vector3.ZERO:
		roof_centre=plot.roof_centre
		roof_span=plot.roof_span
		ridge=plot.rise
		form=plot.form
	else:
		top=_roof(b,peak,w,d,south,ridge,form,roof,seed,lod,rank)
	if rank==Gothic.CORNER:
		var socket:=at+Vector3((w*.5-1.17)*east,0.,(d*.5-1.17)*south)
		Gothic.turret(b,socket,Vector3(east,0.,south).normalized(),h,lod,seed)
	elif not wide and (seed>>7)%5<2:
		_corner(b,peak+Vector3((w*.5-2.24)*east,0,(d*.5-2.24)*south),style,seed,lerpf(ridge,top,.482),lod,d>12.)
	if accent >= 0: _skyline(b,peak,accent,seed,lod,top if d>12. else 0.)
	if accent==6 and form<11 and d>12. and lod==0:
		TallRoofs.stays(b,peak,w,d,form,ridge,top,seed)
	# Chimneys, cornices and flues break the skyline even when the street
	# itself is too small for its shop windows. Keep the same footprints.
	if lod==0:
		_mason(b,peak,Vector3(w+.68,.39,d+.68),STONE)
		_mason(b,at+Y*4.,Vector3(w+.45,.41,d+.45),CAP)
	else:
		b.box(peak,Vector3(w+.68,.39,d+.68),STONE,"stone")
		b.box(at+Y*4.,Vector3(w+.45,.41,d+.45),CAP,"stone")
	for side: float in [-1.,1.]:
		var stack := peak+Vector3(w*.36*side,0,-d*.26*south)
		var ht := lerpf(ridge,top,.39)+(5.2 if style == 1 else 1.35)+float((seed>>12)%5)*.66
		if d>12. and side<0.: ht+=.356*((seed>>8)%5)
		if lod==0 and not b.palette.meshes.has("flue"):
			b.palette.meshes.flue = _clay_pot()
		if d>12. and form<11 and (side==east or rank>0 or form==9 or (seed>>6)%3==1):
			var bank_height:=maxf(ht,top+1.16+float((seed>>17)%4)*.547)+(.427 if side==east else 0.)
			if plot.mask:
				# Keep outer stacks seated further up the slope. The inner
				# ones break the ridge while the outer ones clear the eaves.
				if plot.party==Z:stack-=X*side*1.26
				var near_eave:=absf((stack-roof_centre).dot(plot.party.cross(Y)))
				var allowance:=maxf(0.,near_eave-4.)*.52
				bank_height=maxf(top+.26,bank_height-allowance) if near_eave<6. else maxf(ridge+2.63,bank_height-allowance)
			var pots:=7 if rank>0 and side==east else (5 if side==east else 4)
			var axis:=Z if side==east and form!=9 else X
			var span:=TallRoofs.bank(b,stack,bank_height,axis,pots,tint,seed,lod)
			if lod==0:TallRoofs.seal(b,roof_centre,stack,roof_span.x,roof_span.z,form,ridge,top,axis,span)
			if lod<2 and seed%4==0 and side>0.:
				_smoke(b,stack+Y*(bank_height+1.97),seed,10.)
			continue
		b.box(stack+Vector3.UP*ht*.5,Vector3(1.52,ht,1.34),tint,"roof_skin" if lod==0 else "brick")
		if lod<2 and (form in [13,14] or (form>=11 and lod==0)):
			_roof_apron(b,peak,stack,(d if form==12 else w)+.44,ridge,form,seed,d>12. and form in [11,12])
		elif lod==0 and d>12. and form<11:
			TallRoofs.seal(b,roof_centre,stack,roof_span.x,roof_span.z,form,ridge,top,X,1.52)
		b.box(stack+Vector3.UP*ht,Vector3(1.76,.35,1.53),CAP,"stone")
		if lod <= 2:
			if lod<2 and seed%4 == 0 and side > 0.: _smoke(b,stack+Vector3.UP*(ht+1.),seed,10.)
			# Adjacent flues were relined at different dates. A new pot
			# stands proud of the older pair, with a short common crown.
			var flange := stack+Y*ht
			if lod==0:
				b.box(flange-Y*.28,Vector3(1.63,.18,1.44),tint,"brick")
				b.box(flange+Y*.174,Vector3(1.46,.13,1.14),Color("534b43"),"stone")
				RoofWorks.tie(b,flange,seed,side)
			for j in 3:
				var remade := j==(seed>>8)%5
				var pot := flange+X*(j-1)*.443+Y*.213
				var height := .99 if remade else .74
				var clay := Color("98634c") if remade else Color("613a2c")
				if lod==0:
					b.part("flue",pot,Vector3(1,height,1),clay,"base")
				else:
					b.part("shaft",pot+Y*(height*.46),Vector3(.34,height,.34),clay,"brick")
	# Keep the dark fascia and outer lip aligned with the cornice even
	# from above. A continuous strip across a whole block is visible long
	# after its thickness has become sub-pixel.
	b.box(peak-Vector3.UP*.41,Vector3(w+.34,.18,d+.34),CAP,"stone")
	b.box(peak+Vector3.UP*.18,Vector3(w+.8,.11,d+.8),IRON,"iron")
	if lod<2 and not tenant:_mason(b,lower+Y*.27,Vector3(footprint.x+.26,.46,footprint.z+.26),CAP)
	if lod==0:
		# Run the rolled gutter under the eaves and carry the rainwater
		# to the hoppers on both corners. Keep the street footprint clear.
		for s: float in [-1.,1.]:
			var lip := peak+Z*(.41+d*.5)*s+Y*.063
			b.rod(lip-X*(w*.5+.41),lip+X*(w*.5+.41),.108,IRON,"iron")
			lip = peak+X*(.41+w*.5)*s+Y*.063
			b.rod(lip-Z*(d*.5+.41),lip+Z*(d*.5+.41),.108,IRON,"iron")
	var address:=plot.address if plot.address>=0. else float(hash(at+Y*h*.5)&65535)/65536.
	var edition:=BayRelief.edition_for(style,address)
	for side: float in [-1.,1.]:
		var f := Vector3.BACK*south if side > 0. else Vector3.RIGHT*east
		var length := w if side > 0. else d
		var run := d if side > 0. else w
		var focus:=rank if rank==Gothic.CORNER or side<0. or (seed>>9)%3==0 else 0
		var corner_sign:=east*south*side
		_front(b,at+f*run*.5,f,length,h,dye,seed+(0 if side > 0. else 7),lod,pitch,form,edition,focus,corner_sign,d>12.,plot.recess,tenant if f==entrance else 0)
		if plot.party==f.abs():continue
		if d>12. and form<13:
			TallRoofs.row(b,peak-f*run*.5,-f,length,form,seed,lod)
			if form>=11:
				TallRoofs.row(b,peak+f*run*.5,f,length,form,seed,lod,focus>0)
		if wide:
			_front(b,at-f*run*.5,-f,length,h,dye,seed+(4 if side > 0. else 9),lod,pitch,form,edition)
		elif lod<2:
			Elevations.service(b,at-f*run*.5,-f,length,h,BAY[pitch],seed,lod)
			if alley and lod==0:
				var axis:=Y.cross(-f)
				var wall:=lower-f*footprint.dot(f.abs())*.5
				StreetBays.service(self,b,wall,Basis(axis,Y,-f),footprint.dot(axis.abs()),seed,corner_sign)
	if lod>=2: return 0
	var outlets:=0
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			var post := at+Vector3((w*.5-.11)*sx,0,(d*.5-.11)*sz)
			if (sx==east and plot.recess.x) or (sz==south and plot.recess.z):
				StreetBays.quoin(b,post,lod)
			else:
				_mason(b,post+Y*2.05,Vector3(.56,3.88,.56),STONE)
				if lod==0:StreetBays.shoe(b,"corner_shoe",post,Basis.IDENTITY,Vector2(.646,.646),.369)
			if (sx!=east and sz==south and plot.linked.z) or (sz!=south and sx==east and plot.linked.x):continue
			if rank==Gothic.CORNER and sx==east and sz==south: continue
			if lod == 0:
				var out := Vector3(sx,0,sz)
				var pipe := post+out*.354
				var hopper := peak+Vector3((w*.5+.41)*sx,0,(d*.5+.41)*sz)
				var knee := pipe+Y*(h-.68)
				b.rod(pipe+Y*.423,knee,.089,IRON,"iron")
				b.rod(knee-Y*.043,hopper-Y*.219,.093,IRON,"iron")
				b.part("cone",hopper-Y*.199,Vector3(.452,.56,.452),WARM,"brass",Basis(X,PI))
				b.part("shaft",hopper+Y*.058,Vector3(.492,.081,.492),IRON,"iron")
				Foundation.shoe(b,pipe,out.normalized())
				outlets|=1<<((1 if sx>0. else 0)+(2 if sz>0. else 0))
				for y in range(1,int(h),4):
					b.part("shaft",pipe+Y*y,Vector3(.231,.13,.231),WARM,"brass")
					b.beam(pipe+Y*y,pipe+Y*y-out*.32,.066,.112,IRON,"iron")
	return outlets

# Fold flashing at both ridge and valley. A stack can straddle two
# unequal glass bays. Match the 2.6% wide ridge left by facade.gdshader.
func _roof_apron(b:Batch,peak:Vector3,stack:Vector3,width:float,rise:float,form:int,seed:int,civic:=false) -> void:
	var bays:=maxi(2,roundi(width/float(7+(seed>>11)%5)))
	var bay:=width/bays
	var lead:=Color("585958")
	var axis:=-Z if form==12 else X
	var cross_axis:=X if form==12 else Z
	var centre:=axis.dot(stack-peak)
	var half:=.726 if form==12 else .815
	var span:=.82 if form==12 else .725
	for i in bays:
		var cut:=TallRoofs.section(width,rise,bays,i,seed,civic,form)
		var left:=cut.x
		bay=cut.y
		if left>centre+1.08 or left+bay<centre-1.08:continue
		var high:=cut.z
		var apex:=left+bay*(.82 if form==13 else .5)
		var xs:=[left,apex-bay*.013,apex+bay*.013,left+bay]
		for k in 3:
			var low:float=xs[k]
			var far_x:float=xs[k+1]
			var x0:=maxf(low,centre-1.08)
			var x1:=minf(far_x,centre+1.08)
			if x1-x0<.01:continue
			var bottom:=0. if k==0 else high
			var top:=0. if k==2 else high
			var grade:=(top-bottom)/(far_x-low)
			var a:=stack+axis*(x0-centre)+Y*(bottom+grade*(x0-low))
			var slope:=axis+Y*grade
			var end:=a+slope*(x1-x0)
			b.beam(a+Y*.062,end+Y*.062,2.*span+.46,.106,lead,"iron")
			# The vertical return tucks into the mortar above the apron.
			var start_x:=maxf(x0,centre-half)
			var stop_x:=minf(x1,centre+half)
			if stop_x-start_x>.01:
				var u:=a+slope*(start_x-x0)+Y*.149
				var v:=a+slope*(stop_x-x0)+Y*.149
				b.beam(u,v,2.*span,.251,IRON,"iron")
				for s:float in [-1.,1.]:
					var fold:=cross_axis*s*(span+.006)+Y*.124
					b.beam(u+fold,v+fold,.055,.061,lead,"iron")

# The roof bays are part of the same multimesh as the walls. A steep roof
# therefore survives the street LOD transitions without a mesh per gable.
func _roof(b: Batch,p: Vector3,w: float,d: float,south: float,rise: float,
		form: int,roof: Color,seed: int,lod: int,rank:=0,step:=Vector2.ZERO) -> float:
	if form<11:
		b.box(p+Y*rise*.5,Vector3(w+.44,rise,d+.44),Color(roof,form/16.),"facade")
		var slope := 1.14 if form==9 else .63
		var dx := .14 if form==10 else minf((w+.44)*.42,rise*slope)
		var dz := (d+.44)*.48 if form==10 else minf((d+.44)*.42,rise*slope)
		var span:=w+.44-2.*dx
		var depth:=d+.44-2.*dz
		var upper:=0.
		if d>12. and form!=10:
			upper=TallRoofs.crown(b,p+Y*rise,span,depth,roof,seed,lod,south,form==9 or rank>0,step)
		elif d>12. and form==10 and lod<2:
			for side:float in [-1.,1.]:
				TallRoofs.pinnacle(b,p+Y*rise+X*side*(span*.5-.117),1.16,lod)
			if lod==0: RoofWorks.crest(b,p+Y*rise,X,span-.92,seed)
		# Fold lead over each hip where the two cut slate fields meet.
		# Use the exact ridge inset from the facade vertex shader.
		if lod==0:
			for sx: float in [-1.,1.]:
				for sz: float in [-1.,1.]:
					var eave := p+Vector3((w*.5+.22)*sx,0.,(d*.5+.22)*sz)
					b.beam(eave,eave+Vector3(-sx*dx,rise,-sz*dz),.173,.119,Color("515456"),"iron")
				var lip:=p+Y*rise+Z*(depth*.5)*sx
				b.box(lip,Vector3(span+.078,.138,.16),RoofWorks.LEAD,"iron")
				if (d<=12. and (form==9 or (seed>>6)%3==0)) or (d>12. and rank==0 and (seed>>6)%4==0):
					RoofWorks.pans(b,p+Z*(d*.5+.22)*sx,lip,span,seed,dx)
				if form!=10:
					b.box(p+Y*rise+X*(span*.5)*sx,Vector3(.167,.127,depth),IRON,"iron")
			if upper==0. and form!=10 and (seed>>9)%4!=1:
				var front:=p+Y*(rise+.062)+Z*(depth*.5)*south
				RoofWorks.crest(b,front,X,span-.53,seed)
		return rise+upper
	var turned := form==12
	var width := (d if turned else w)+.44
	var depth := (w if turned else d)+.44
	var x := -Z if turned else X
	var f := X if turned else Z
	var yaw := PI*.5 if turned else 0.
	var bays := maxi(2,roundi(width/float(7+(seed>>11)%5)))
	var bay := width/bays
	var civic:=d>12. and form in [11,12]
	for i in bays:
		var cut:=TallRoofs.section(width,rise,bays,i,seed,civic,form)
		bay=cut.y
		var base := p+x*(cut.x+bay*.5)
		var height := cut.z
		var ridge := base+Y*height
		var cap := ridge+x*(bay*.32 if form==13 else 0.)
		b.box(base+Y*height*.5,Vector3(bay,height,depth),Color(roof,form/16.),"facade",yaw)
		b.box(cap,Vector3(.28,.16,depth+.28),IRON,"iron",yaw)
		var primary:=i==(seed>>8)%bays
		# Leave room for the tall, two-window projecting gable on
		# principal facades. The reverse gables finish the service lane.
		var clear:=rank==0 or absf(cut.x+bay*.5)>bay*.5+3.31
		var ventilated:=civic and bays>=3 and i==(1+(seed>>14)%(bays-2))
		if ventilated:TallRoofs.monitor(b,cap,x,f,depth,south,lod)
		var dressed:=civic and clear and (primary or (i+(seed>>6))%2==0)
		if dressed:
			var stepped:=primary and (seed>>13)%3!=1
			for s:float in [-1.,1.]:
				TallRoofs.gable_end(b,base+f*s*(depth*.5+.026),f*s,bay,height,stepped,lod)
			if lod<2 and primary and depth>9.:
				TallRoofs.pinnacle(b,cap-f*(depth*.5-1.261)*south,.863,lod)
		if lod>1: continue
		if lod==0 and form in [11,12]:
			# One re-covered bay among the older slate roofs. Match the
			# narrow shoulder on either side of the weathering roll.
			if i==(seed>>12)%bays and (not civic or (seed>>9)%3==1):
				for s:float in [-1.,1.]:
					RoofWorks.pans(b,base+x*bay*.5*s,cap+x*bay*.013*s,depth-.226,seed)
			if not ventilated and (i==(seed>>17)%bays or ((seed+i)%4==0)):
				var length:=minf(depth*.319,7.6)
				var pos:=cap+f*(depth*.5-length*.5-.318)*south
				RoofWorks.crest(b,pos+Y*.08,f,length,seed+i)
		if form in [13,14]:
			b.box(cap+Y*.115,Vector3(.116,.107,depth+.32),Color("897861"),"brass",yaw)
			if i>0:
				b.box(base-x*bay*.5+Y*.142,Vector3(.59,.17,depth+.26),IRON,"iron",yaw)
			for s:float in [-1.,1.]:
				if form==13 and s<0.:continue
				var eave:=base+x*bay*.5*s
				var shoulder:=cap+x*bay*.013*s
				if lod==0:TallRoofs.glazing(b,eave,shoulder,depth)
				for line:float in [.25,.75]:
					var rib:=eave.lerp(shoulder,line)+Y*.036
					b.box(rib,Vector3(.092,.113,depth+.06),IRON,"iron",yaw)
		for s: float in [-1.,1.]:
			var edge := f*s*(depth*.5+.048)
			var apex := cap+edge
			if dressed: continue
			# Lead bargeboards, the valley gutter and roof ventilation.
			b.beam(base+edge-x*bay*.5,apex,.19,.26,CAP,"stone")
			b.beam(base+edge+x*bay*.5,apex,.19,.26,CAP,"stone")
			if lod>0 or form==13: continue
			var vent := base+edge+Y*height*.35
			b.rod(vent-f*.102,vent+f*.102,.658,CAP,"stone")
			b.rod(vent-f*.128,vent+f*.128,.504,IRON,"iron")
			for k in range(-2,3):
				var louvre := vent+f*.152*s+Y*k*.17
				b.part("formed",louvre,Vector3(.92-.074*k*k,.06,.085),CAP,"wood",Basis(Y,yaw)*Basis(X,-.27*s))
		if form==14 and lod==0:
			for j in 5:
				var line := f*(j-2)*depth*.19
				for s: float in [-1.,1.]:
					b.beam(base+line+x*(bay*.5*s),cap+line,.091,.117,BRASS,"brass")
		if form==11 and (seed+i)%3==0 and not civic:
			var spar := cap+f*south*depth*.48
			b.rod(spar,spar+Y*2.4,.042,BRASS,"brass")
			b.rod(spar+Y*1.72-x*.53,spar+Y*1.72+x*.53,.041,BRASS,"brass")
			b.part("stud",spar+Y*2.31,Vector3.ONE*.177,AMBER,"brass")
	return rise*1.29 if civic and bays>2 else rise

# Recessed corner pavilions; their consoles are above the shops. The crowning
# structures are local to a lot, never free-standing obstacles in the lane.
func _corner(b: Batch,p: Vector3,style: int,seed: int,ridge: float,lod: int,full_lot:bool) -> void:
	var high := ridge+float(2+(seed>>4)%6)
	var rise := 2.9+float((seed>>13)%4)*.72
	var top := p+Y*high
	var ink: Color = FACADES[style][seed%4]
	b.box(p+Y*(high*.5-1.92),Vector3(5.92,high+3.84,5.92),Color(ink,(style*16+9)/256.),"facade")
	b.box(top,Vector3(6.46,.55,6.46),CAP,"stone")
	if style in [1,4]:
		b.box(top+Y*rise*.35,Vector3(6.4,rise*.7,6.4),Color(ROOF[style],11./16.),"facade")
		if lod<2:
			var girder := top+Y*.14
			b.box(girder,Vector3(6.7,.21,6.7),IRON,"iron")
			for s: float in [-1.,1.]:
				b.box(girder+Z*3.14*s-Y*2.,Vector3(6.2,.22,.35),IRON,"iron")
				b.box(girder+X*3.14*s-Y*2.,Vector3(.35,.22,6.2),IRON,"iron")
		return
	if style==3: rise *= 2.54
	var glazed:=full_lot and style==0 and seed%3==2
	if glazed:
		TallRoofs.lookout(b,top,lod)
	elif style==2:
		b.part("sphere",top,Vector3(6.2,rise*2.,6.2),ROOF[style],"brass")
	elif lod<2 and full_lot:
		Gothic.pavilion(b,top,rise,lod)
	else:
		b.part("cone",top+Y*rise*.5,Vector3(8.15,rise,8.15),ROOF[style],"slate")
	var finial := top+Y*rise
	if not glazed:
		b.rod(finial,finial+Y*2.52,.059,BRASS,"brass")
		if lod<=2:b.part("stud",finial+Y*.52,Vector3.ONE*.53,BRASS,"brass")
	if lod>1:
		if style==3:
			for j in 4:
				var tip:=Vector3(2.94,0.,2.94).rotated(Y,j*PI*.5)
				b.part("cone",top+tip+Y*1.76,Vector3(.92,3.52,.92),ROOF[style],"slate")
		return
	b.box(p-Y*3.84,Vector3(6.34,.41,6.34),STONE,"stone")
	for j in 4:
		var v := Vector3(2.94,0.,2.94).rotated(Y,j*PI*.5)
		b.box(top+v-Y*(high*.5+1.9),Vector3(.36,high+3.84,.36),STONE,"stone")
		if style==3:
			b.part("cone",top+v+Y*1.76,Vector3(.92,3.52,.92),ROOF[style],"slate")
		elif style==0 and not glazed:
			b.rod(top+v*.962,finial,.062,BRASS,"brass")

# Mount the north-side pair from notices.gd on the two adjoining walls.
func _insulators(b: Batch) -> void:
	for s: float in [-1.,1.]:
		var foot := Vector3(40.+8.*s,9.08,-24.)
		b.box(foot,Vector3(.14,.15,1.39),IRON,"iron")
		b.beam(foot,foot+X*s*3.74-Y*1.14,.103,.124,IRON,"iron")
		for w: float in [-.46,.46]:
			var neck := foot+Z*w+Y*.119
			b.part("cylinder",neck,Vector3(.136,.28,.136),STONE,"ceramic")
			for h: float in [-.052,.074]:
				b.part("cylinder",neck+Y*h,Vector3(.195,.043,.195),STONE,"ceramic")

# Each overpass belongs to its western block. Both north lots always have a
# street-facing building within the inner eight rings. Avoid the rail row.
func _crossing(b: Batch,city: int,cell: Vector2i,key: int,lod: int) -> void:
	var central := cell==Vector2i(0,-1) or cell==Vector2i(-1,-1)
	if not central and key%13!=2: return
	if cell in [Vector2i(-1,1),Vector2i(0,1)]: return
	var high := 8.06+float((key>>8)%4)*.64
	var deck := Vector3(40.,high,-20.)
	var roof := deck+Y*3.43
	var works := city==1 or city==4
	var strut: Color = PAINT[city]
	b.box(deck,Vector3(24.,.42,3.63),IRON,"iron")
	if not works:
		b.box(deck+Y*1.72,Vector3(23.9,3.5,3.),
			Color(FACADES[city][2],(16*city+9)/256.),"facade")
		if city==2:
			b.box(roof+Y*.92,Vector3(3.57,1.84,24.),Color(ROOF[city],14./16.),"facade",PI*.5)
		else:
			b.box(roof+Y*.92,Vector3(24.,1.84,3.57),Color(ROOF[city],10./16.),"facade")
	else:
		for s: float in [-1.,1.]:
			var line := deck+Z*s*.75+Y*.84
			b.rod(line-X*12.,line+X*12.,.48,WARM,"brass")
	# The deck and the covered passage cross the entire street. They
	# stay with the parent buildings even at the outermost stream ring.
	if lod>=2: return
	for s: float in [-1.,1.]:
		var foot := deck+Z*s*1.66
		var cap := roof+Z*s*1.66
		b.box(cap,Vector3(24.,.31,.28),strut,"iron")
		b.box(foot-Y*.27,Vector3(24.,.19,.29),BRASS,"brass")
		for i in range(-4,5):
			var v := foot+X*(i*2.46)
			b.box(v+Y*1.72,Vector3(.22,3.52,.21),strut,"iron")
			if i<4 and works:
				b.beam(v+Y*.18,v+Y*3.31+X*2.46,.159,.16,IRON,"iron")
			if lod!=0: continue
			b.box(v+Y*.34,Vector3(.38,.29,.28),BRASS,"brass")
			if i%2==1: _lantern(b,v-Y*.65,.79)
		for k: float in [-1.,1.]:
			b.beam(foot+X*11.56*k-Y*2.14,foot+X*6.59*k,.23,.29,strut,"iron")
			if not works or lod>0: continue
			for i in 4:
				var collar := deck+Z*s*.75+Y*.84+X*k*(1.52+i*3.)
				b.rod(collar-X*.091,collar+X*.091,.574,IRON,"iron")
	if works:
		for i in range(-4,5):
			b.box(roof+X*i*2.46,Vector3(.26,.23,3.4),strut,"iron")
		if city==4:
			# Open trolley rail, counterweight and a parked chain hoist.
			b.box(roof-Y*.26,Vector3(24.,.41,.257),IRON,"iron")
			var hoist := roof+X*5.14-Y*.59
			b.box(hoist,Vector3(1.88,.63,1.31),WARM,"iron")
			b.beam(hoist,hoist+Z*3.84,.168,.27,IRON,"iron")
			b.beam(hoist-X*2.53+Y*.56,hoist+Z*3.57,.129,.17,IRON,"iron")
			var pulley := hoist+Z*3.58
			b.rod(pulley-X*.11,pulley+X*.11,.306,BRASS,"brass")
			b.rod(pulley+Z*.28,pulley+Z*.28-Y*2.11,.031,IRON,"iron")
			b.part("torus",pulley+Z*.28-Y*2.23,Vector3.ONE*.396,BRASS,"brass",Basis(X,PI*.5))
	elif city==2:
		b.box(roof+Y*1.84,Vector3(24.,.157,.143),BRASS,"brass")
		for i in range(-4,5):
			for s: float in [-1.,1.]:
				b.beam(roof+X*i*2.46+Z*s*1.78,roof+X*i*2.46+Y*1.84,.072,.103,BRASS,"brass")
	elif city==3:
		for s: float in [-1.,1.]:
			b.part("cone",roof+X*s*8.4+Y*3.52,Vector3(4.25,7.03,4.25),ROOF[city],"slate")

# Paired oriel fronts use the separate round-headed opening() in the shader.
# Their width, radius and spring line are in metres, independent of the atlas.
func _oriel_trim(b: Batch, core: Vector3, x: Vector3, f: Vector3, span: float, h: float, yaw: float) -> void:
	var trim: Batch = b.detail(core+Y*(2.+h*.5),46.)
	var r := span*.5*.249
	# Share one die per 20 mm radius class. Horizontal scale puts the
	# reveal back on the exact shader aperture, regardless of plot width.
	var index := roundi(r*50.)
	var radius := index*.02
	var die := "hewn_oriel_"+str(index)
	if not b.palette.meshes.has(die):
		b.palette.meshes[die] = BayRelief.oriel(radius)
	for side: float in [-1.,1.]:
		var base := core+x*side*span*.25+f*.705
		for y in range(4,int(h),4):
			var o := base+Y*y
			trim.part(die,o,Vector3(r/radius,1.,1.),Color(STONE,o.y),"masonry",Basis(x,Y,f))
			for s: float in [-1.,1.]:
				trim.box(o+x*s*(r-.018)+Y*1.69+f*.026,Vector3(.065,1.8,.079),IRON,"iron",yaw)

func _front(b: Batch, p: Vector3, f: Vector3, length: float, h: float,
		paint: Color, seed: int, lod: int, pitch: int, form: int, edition:int, rank:=0, corner_sign:=0.,full_lot:=false,
		recess:=Vector3.ZERO,tenant:=0) -> void:
	var x := Vector3(f.z,0,-f.x)
	var yaw := atan2(f.x,f.z)
	var count := maxi(2,roundi(length/BAY[pitch]))
	var module := length/count
	var oriel := count >= 5 and seed%5 < 2 and h > 9.
	var centre := floori(count*.5)
	var oriel_offset := centre*module-length*.5
	var gable:=rank>0 and count>=5
	if gable:
		Gothic.frontage(b,p,Basis(x,Y,f),count,module,h,seed,lod,oriel,rank)
	if oriel:
		# Paired upper bays project over a carved first-floor bracket.
		var core := p+x*oriel_offset+f*.44
		var top := core+Vector3.UP*h
		var span := module*2.02
		var stone := Color("8e7c66") if seed%2 == 0 else Color("624c41")
		b.box(core+Vector3.UP*(2.+.5*h),Vector3(span,h-4.,1.41),Color(stone,(40.+pitch)/256.),"facade",yaw)
		b.box(top,Vector3(span+.41,.49,1.92),CAP,"stone",yaw)
		b.box(top+Vector3.UP*1.07,Vector3(span+.45,2.14,2.09),Color(IRON,8./16.),"facade",yaw)
		if lod<=2:
			for y in range(4,int(h),4):
				if lod==0:_mason(b,core+Y*y,Vector3(span+.24,.28,1.64),STONE,yaw)
				else:b.box(core+Y*y,Vector3(span+.24,.28,1.64),STONE,"stone",yaw)
		if lod == 0:
			_oriel_trim(b,core,x,f,span,h,yaw)
			for s: float in [-1.,1.]:
				var side := core+x*(s*span*.49)+f*.71
				_mason(b,side+Y*(2.+.5*h),Vector3(.22,h-4.,.22),CAP,yaw)
				var tip := core+x*(s*span*.49)+Vector3.UP*3.77
				b.box(tip,Vector3(.35,.33,1.49),CAP,"stone",yaw)
				b.beam(tip+f*.69,tip-f*.16-Vector3.UP*.7,.15,.15,BRASS,"brass")
	# Oriel boxes and projecting dormers change the silhouette by 1–2 m.
	# Reuse their existing facade/surface batches in every stream ring.
	# Their order, pitch and openings remain tied to the street address.
	var paired:=full_lot and rank>0 and count>=7
	var spacing:=1 if paired else (2 if full_lot else 2+(seed>>14)%2)
	for i in range(1 if paired else (seed>>8)%2,count,spacing):
		if form>=11 or ((oriel or gable) and i in [centre-1,centre]): continue
		if rank==Gothic.CORNER and i==(count-1 if corner_sign>0. else 0): continue
		var pos := p+x*((i+.5)*module-length*.5)
		if full_lot and (form!=10 or absf(f.z)>.5):
			# Drop the projecting window at the return of a pavilion.
			if i==(count-1 if corner_sign>0. else 0) or (paired and i==count-1): continue
			var clear:=minf(i+.5,count-i-.5)*module>5.8
			TallRoofs.lucarne(b,pos+Y*h,Basis(x,Y,f),seed,lod,minf(1.,module/3.119),form if clear else 0)
			continue
		b.box(pos+Vector3.UP*(h+.88),Vector3(1.96,1.62,1.87),CAP,"stone",yaw)
		b.box(pos+Vector3.UP*(h+.94)+f*.96,Vector3(1.37,1.25,.09),IRON,"glass",yaw)
		b.box(pos+Vector3.UP*(h+1.76),Vector3(2.21,.22,2.2),IRON,"slate",yaw)
		if lod == 0:
			if (seed>>11)%3!=0:
				RoofWorks.dormer(b,pos+Y*(h+1.771),f,yaw)
			b.box(pos+Vector3.UP*(h+.94)+f*1.02,Vector3(.091,1.26,.066),STONE,"stone",yaw)
			b.box(pos+Vector3.UP*(h+.95)+f*1.02,Vector3(1.37,.08,.067),STONE,"stone",yaw)
	var inset:=recess.dot(f)
	if inset>0.:StreetBays.portico(b,p,Basis(x,Y,f),length,inset,lod,seed)
	if lod>=2: return
	Elevations.frontage(b,p,Basis(x,Y,f),count,module,h,seed,lod,oriel,edition)
	var hook_origin:=p+x*(length*.5)+Y*5.67
	p-=f*inset+x*x.dot(recess)*.5
	length-=absf(x.dot(recess))
	var n:=roundi(length/3.25)
	var bay:=length/n
	var entry:=floori(n*.5)
	var door:=p+x*((entry+.5)*bay-length*.5)
	# A pair of high gas lamps marks each open entrance. Leave the
	# transom and their mounting brackets clear of the shop blinds.
	var canopy:=seed%3==0 and inset==0. and not tenant
	var arcade:=n>=5 and inset==0. and (rank>0 or ((seed>>13)%4==0 and form<13))
	var display_ends:=full_lot and n>=5 and inset==0.
	if display_ends:
		for end:int in [0,n-1]:
			var seat:=p+x*((end+.5)*bay-length*.5)
			StreetBays.display(b,seat,Basis(x,Y,f),bay,seed,end,lod)
	b.box(p+Vector3.UP*3.53+f*.14,Vector3(length-.46,.76,.32),paint,"sash",yaw)
	b.box(p+Vector3.UP*3.96+f*.28,Vector3(length,.15,.68),IRON,"iron",yaw)
	if not tenant:b.box(door+Vector3.UP*1.64+f*.12,Vector3(bay*.81,3.15,.25),paint,"sash",yaw)
	if arcade:
		ShopArcade.trim(b,p,Basis(x,Y,f),n,bay,seed,lod,display_ends)
		if canopy:
			# The shorter blind shelters the entrance and the fitted
			# displays, leaving the side arches open to the street.
			_awning(b,door,x,f,3.*bay+.9,paint,seed,3,lod,yaw)
	elif canopy:
		var open_bays:=n-2 if display_ends else n
		_awning(b,p,x,f,bay*open_bays,paint,seed,open_bays,lod,yaw)
	if lod != 0: return
	var board := Basis(x,Y,f)
	if tenant:
		FrontRoom.install(b,door,board,seed,tenant==Register.SHOP)
		for side:float in [-1.,1.]:
			_lantern(b,FrontRoom.sconce(b,door,board,side),.618)
	# Keep the clockmaker's canopy and glass cabinets consistent with
	# the instruments inside. A private parlour has no shop lettering.
	if tenant==Register.SHOP:seed=(seed&~15)+[0,1,7,9][(seed>>8)%4]
	if tenant!=Register.HOME:shops.install(b,door,x,f,bay,seed,n-entry>1,tenant!=0)
	for s: float in [-1.,1.]:
		b.box(p+Vector3.UP*(3.53+.307*s)+f*.31,Vector3(length-.59,.048,.053),BRASS,"brass",yaw)
		if tenant:continue
		var jamb:=door+x*(s*bay*.43)+f*.16
		_mason(b,jamb+Y*1.65,Vector3(.24,3.08,.36),STONE,yaw)
		StreetBays.shoe(b,"shop_jamb",jamb,board,Vector2(.306,.416),.342)
		var leaf := door+x*(s*bay*.183)
		b.box(leaf+Vector3.UP*2.08+f*.25,Vector3(bay*.314,1.64,.067),Color("473834"),"glass",yaw)
		b.box(leaf+Vector3.UP*2.08+f*.29,Vector3(.052,1.65,.045),BRASS,"brass",yaw)
		b.box(leaf+Vector3.UP*2.08+f*.294,Vector3(bay*.316,.052,.043),BRASS,"brass",yaw)
		for y: float in [.42,1.03]:
			b.part("formed",leaf+Y*y+f*.28,Vector3(bay*.316,.061,.061),CAP,"wood",board)
	if tenant!=Register.HOME:
		# A shallow timber fascia with an illustrated face, fitted between the
		# brass rails. Keep the same tenant as the stock and projecting sign.
		var fascia := (p+x*oriel_offset if oriel else door)+Y*3.53
		var width := minf(4.48,module*1.96-.42) if oriel else 4.48
		var height := width*.125
		var design := (seed%SHOPS.size()+.5)/16.
		var offset := float((seed>>5)&255)/255.
		b.box(fascia+f*.327,Vector3(width+.018,height+.012,.066),paint,"sash",yaw)
		b.part("fascia",fascia+f*.364,Vector3(width,height,1.),Color(offset,1.,1.,design),"signwriting",board)
		for sx: float in [-1.,1.]:
			for sy: float in [-1.,1.]:
				var bolt := fascia+x*sx*(width*.5-.049)+Y*sy*(height*.5-.048)+f*.364
				b.part("stud",bolt,Vector3(.036,.036,.014),BRASS,"brass",board)
		if (seed>>7)%4 != 0:
			# Enamel double-sided trade sign suspended from the first floor.
			var clearance := module+.32 if rank==Gothic.CORNER and corner_sign>0. else .71
			var hook := hook_origin-x*clearance
			b.rod(hook,hook+f*2.42,.06,IRON,"iron")
			b.rod(hook+Vector3.UP*.87,hook+f*1.86,.045,IRON,"iron")
			for off: float in [1.,2.]:
				b.rod(hook+f*off,hook+f*off-Vector3.UP*.81,.027,BRASS,"brass")
			_hanging_sign(b,hook+f*1.5-Y*1.05,x,f,seed,paint,yaw)
	for i in n:
		var pos := p+x*((i+.5)*bay-length*.5)
		var post := pos-x*bay*.5
		if display_ends and (i==0 or i==n-1):
			StreetBays.stock(b,shops,pos,board,bay,seed,i)
			continue
		# Raised sash, sill and staff beads, measured from the same datum as
		# the window shader. The entrance and fitted trade display are solid.
		if i!=entry and (i!=entry-1 or tenant==Register.HOME):
			var r := bay*.382
			var closed := arcade and ShopArcade.gated(i,n,seed) and ShopArcade.boarded(i,seed)
			if i!=entry+1 and not closed and tenant!=Register.HOME:
				shops.reserve_bay(b,pos,board,bay,seed,i)
			b.part("formed",pos+Y*.47+f*.1,Vector3(2.*r+.23,.126,.31),paint,"sash",board)
			b.box(pos+Vector3.UP*.538+f*.118,Vector3(2.*r+.276,.029,.29),BRASS,"brass",yaw)
			b.box(pos+Vector3.UP*2.48+f*.052,Vector3(2.*r,.102,.128),paint,"sash",yaw)
			b.box(pos+Vector3.UP*1.805+f*.036,Vector3(.073,2.58,.102),paint,"sash",yaw)
			for s: float in [-1.,1.]:
				b.box(pos+Vector3.UP*1.809+f*.057+x*s*r,Vector3(.13,2.67,.166),paint,"sash",yaw)
				b.box(pos+Vector3.UP*1.803+f*.042+x*s*r*.53,Vector3(.043,2.583,.061),paint,"sash",yaw)
		if i > 0:
			b.part("formed",post+Y*1.75+f*.09,Vector3(.23,3.,.32),paint,"sash",board)
			# A stone shoe fills the gap under the timber, including the
			# portion of each post that projects beyond the plinth.
			StreetBays.shoe(b,"sash_shoe",post+f*.157,board,Vector2(.306,.265),.341)
			for y: float in [.54,2.99]:
				b.box(post+Vector3.UP*y+f*.15,Vector3(.41,.17,.45),BRASS,"brass",yaw)
			if tenant and i in [entry,entry+1]:continue
			if canopy and i==entry:
				# A shallow, wall-mounted bell below the rolled blind.
				# Leave the outer pavement and the door swing clear.
				var cap := post+Y*2.735
				var drop := post+Y*2.382+f*.739
				b.part("formed",cap+f*.244,Vector3(.206,.223,.079),BRASS,"brass",board)
				b.rod(cap+f*.27,cap+f*.752,.034,IRON,"iron")
				b.rod(cap-Y*.085+f*.26,cap+f*.51,.016,BRASS,"brass")
				b.rod(drop+Y*.243,cap+f*.739,.023,IRON,"iron")
				_lantern(b,drop,.424)
				Gas.sconce(b,drop,seed)
			elif i%2 == 1 and not canopy:
				var top := post+Y*3.06
				var lamp := post+Y*2.55+f*.809
				b.part("formed",top+f*.259,Vector3(.173,.29,.086),IRON,"iron",board)
				b.rod(top+f*.26,top+f*.87,.036,IRON,"iron")
				b.rod(top+f*.29-Y*.128,top+f*.526,.021,BRASS,"brass")
				b.part("stud",top+f*.879,Vector3.ONE*.079,BRASS,"brass")
				_lantern(b,lamp,.66)
				Gas.sconce(b,lamp,hash(Vector2i(seed,i)))

func _hanging_sign(b: Batch,p: Vector3,x: Vector3,f: Vector3,seed: int,paint: Color,yaw: float) -> void:
	var trade: int = shops.TRADES[seed%SHOPS.size()]
	var gilding := Color("c4a064")
	var bone := Color("decaa2")
	match trade:
		shops.CLOCKS:
			b.rod(p-x*.071,p+x*.071,.687,BRASS,"brass")
			b.rod(p-x*.082,p+x*.082,.606,bone,"ceramic")
			for i in 12:
				var tick := (f*sin(i*PI/6.)+Y*cos(i*PI/6.))*.526
				b.rod(p+tick-x*.089,p+tick+x*.089,.032 if i%3 else .048,IRON,"enamel")
			for s: float in [-1.,1.]:
				var pin := p+x*s*.095
				b.rod(pin,pin+f*.29+Y*.324,.022,IRON,"iron")
				b.rod(pin,pin-f*.248+Y*.157,.034,IRON,"iron")
			b.rod(p-x*.115,p+x*.115,.071,BRASS,"brass")
		shops.IRONWARE:
			b.rod(p-x*.071,p+x*.071,.744,BRASS,"brass")
			b.rod(p-x*.082,p+x*.082,.68,paint,"enamel")
			b.rod(p-x*.112,p+x*.112,.13,BRASS,"brass")
			b.part("torus",p,Vector3(1.02,2.12,1.02),gilding,"brass",Basis(Y,yaw)*Basis(Z,PI*.5))
			for j in 8:
				var spoke := f*cos(j*PI*.25)+Y*sin(j*PI*.25)
				b.rod(p+spoke*.13,p+spoke*.578,.052,gilding,"brass")
		shops.CHINA:
			b.box(p,Vector3(.076,.94,1.56),BRASS,"brass",yaw)
			b.box(p,Vector3(.087,.85,1.47),paint,"enamel",yaw)
			b.part("torus",p+f*.339,Vector3(.29,1.24,.29),bone,"ceramic",Basis(Y,yaw)*Basis(Z,PI*.5))
			b.part("sphere",p-Y*.027,Vector3(.176,.42,.655),bone,"ceramic")
			b.box(p+Y*.157,Vector3(.17,.097,.676),bone,"ceramic",yaw)
			b.box(p-Y*.234,Vector3(.175,.051,.911),gilding,"brass",yaw)
		shops.DISPENSARY:
			b.box(p+Y*.31,Vector3(.112,.084,1.32),BRASS,"brass",yaw)
			b.box(p,Vector3(.191,1.32,.437),BRASS,"brass",yaw)
			b.box(p,Vector3(.191,.437,1.32),BRASS,"brass",yaw)
			b.box(p,Vector3(.217,1.21,.327),Color("235a4d"),"enamel",yaw)
			b.box(p,Vector3(.219,.327,1.21),Color("235a4d"),"enamel",yaw)
		shops.BOOKS:
			for s: float in [-1.,1.]:
				var cover := Basis(Y,yaw)*Basis(X,-.23*s)
				b.part("box",p+f*s*.367,Vector3(.159,.98,.766),Color("582f25"),"leather",cover)
				b.part("box",p+f*s*.348,Vector3(.193,.858,.683),bone,"paper",cover)
				for j in 4:
					b.part("box",p+f*s*.348+Y*(.224-.117*j),Vector3(.207,.03,.45),BRASS,"brass",cover)
		shops.POST:
			b.box(p,Vector3(.117,.96,1.63),BRASS,"brass",yaw)
			b.box(p,Vector3(.128,.83,1.51),bone,"paper",yaw)
			for s: float in [-1.,1.]:
				for end: float in [-1.,1.]:
					var face := p+x*.076*s
					b.rod(face+Y*.41+f*.75*end,face-Y*.11,.023,BRASS,"brass")
			b.rod(p-Y*.107-x*.099,p-Y*.107+x*.099,.111,Color("802627"),"wax")

# Build one reusable strip of sewn canvas, or a turned terracotta pot with
# a rolled lip and a soot-black bore. The two profiles share indexed quads.
func _profile_mesh(profile: PackedVector2Array, tint: PackedFloat32Array, clay: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var shades := PackedColorArray()
	var indices := PackedInt32Array()
	var cloth_uv := PackedVector2Array()
	# Measured along the fabric from the roller to the piping, reserving
	# the last 15 percent of the print for the vertical valance.
	var warp := [0.,.222,.481,.745,.84,.887,.984,1.]
	var segments := 10 if clay else 3
	var stride := segments+1
	var last := profile.size()-1
	for face in (1 if clay else 2):
		for i in profile.size():
			var point := profile[i]
			var slope := (profile[mini(i+1,last)]-profile[maxi(0,i-1)]).normalized()
			for j in stride:
				var u := float(j)/segments
				var a := u*TAU
				var radial := X*cos(a)+Z*sin(a)
				var shade := tint[i]
				if clay:
					verts.append(radial*point.x+Y*point.y)
					norms.append(radial*slope.y-Y*slope.x)
				else:
					# Seams are held in tension, with the centre of each
					# stripe dropping a little as it clears the roller.
					var fold := sin(u*PI)
					var drop := .017 if i<last-1 else .079
					cloth_uv.append(Vector2(u,warp[i]))
					verts.append(Vector3(u-.5,point.y-drop*fold,point.x))
					var normal := Vector3(.069*cos(u*PI),slope.x,-slope.y).normalized()
					norms.append(normal if face==0 else -normal)
					shade *= .89+.11*fold
				shades.append(Color(shade,shade,shade))
				if i==0 or j==0: continue
				var end := verts.size()-1
				var k := end-stride-1
				if face==0: indices.append_array([k,k+1,end,k,end,end-1])
				else: indices.append_array([k,end,k+1,k,end-1,end])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_COLOR] = shades
	data[Mesh.ARRAY_NORMAL] = norms
	data[Mesh.ARRAY_INDEX] = indices
	if not clay: data[Mesh.ARRAY_TEX_UV] = cloth_uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func _clay_pot() -> ArrayMesh:
	return _profile_mesh([Vector2(.2,0.),Vector2(.2,.14),Vector2(.154,.21),
		Vector2(.144,.781),Vector2(.19,.836),Vector2(.19,.945),Vector2(.174,1.),
		Vector2(.119,.986),Vector2(.113,.81),Vector2(.101,.018)],
		[.51,.85,.74,.69,.38,.36,.3,.13,.017,.013],true)

func _awning(b: Batch,p: Vector3,x: Vector3,f: Vector3,length: float,paint: Color,
		seed: int,n: int,lod: int,yaw: float) -> void:
	var y := Vector3.UP
	var span := length-.9
	var strips := n*4 if lod == 0 else 1
	var step := span/strips
	var bolt := seed&7
	var end := p+f*2.04+y*2.54
	if lod==0 and not b.palette.meshes.has("canvas"):
		var waxed := ShaderMaterial.new()
		waxed.shader = preload("awning.gdshader")
		waxed.set_shader_parameter("oilcloth",preload("res://assets/patina/brume_3.png"))
		waxed.set_shader_parameter("heavy",preload("prints/br_drapery.png"))
		waxed.set_shader_parameter("fine",preload("prints/br_canvas.png"))
		waxed.set_shader_parameter("thread",preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
		b.palette.oilcloth = waxed
		b.palette.meshes.canvas = _profile_mesh([Vector2(.117,3.164),Vector2(.584,2.893),
			Vector2(1.171,2.657),Vector2(1.806,2.563),Vector2(2.038,2.553),
			Vector2(2.09,2.502),Vector2(2.097,2.371),Vector2(2.089,2.347)],
			[.36,.87,1.,.97,.79,.63,.77,.41],false)
	var basis := Basis(y,yaw)
	for i in strips:
		var dx := (i+.5-strips*.5)*step
		var at := p+x*dx
		if lod == 0:
			b.part("canvas",at,Vector3(step,1.,1.),Color(1.,1.,1.,(bolt*8+i%8)/64.),"oilcloth",basis)
		else:
			b.part("box",at+f*1.096+y*2.844,Vector3(step,.07,2.),paint,"cloth",basis*Basis(Vector3.RIGHT,.311))
	if lod != 0: return
	b.rod(end-x*span*.5-y*.037,end+x*span*.5-y*.037,.031,IRON,"iron")
	for i in n+1:
		var at := p+x*(i*span/n-span*.5)
		b.rod(at+y*2.35,at+y*2.4+f*.22,.044,IRON,"iron")
		b.rod(at+y*2.4+f*.22,at+y*2.506+f*2.04,.022,IRON,"iron")
		b.rod(at+y*2.92+f*.14,at+y*2.44+f*.97,.017,BRASS,"brass")
		b.part("stud",at+y*2.506+f*2.04,Vector3.ONE*.112,BRASS,"brass")

func _lantern(b: Batch, p: Vector3, s: float) -> void:
	b.globe(p,Vector3(.55,.85,.55)*s,AMBER,b.gas_line(p))
	# A folded lower lip retains the shade. The upper vent lets the
	# products of combustion out below the rain cap.
	b.part("lamp_hood",p+Y*.48*s,Vector3(.82,.38,.82)*s,IRON,"iron")
	b.part("turned",p+Y*.294*s,Vector3(.827,.026,.827)*s,BRASS,"brass")
	b.part("turned",p+Y*.69*s,Vector3(.131,.076,.131)*s,IRON,"iron")
	b.part("turned",p+Y*.736*s,Vector3(.195,.025,.195)*s,BRASS,"brass")
	b.part("turned",p-Y*.39*s,Vector3(.58,.16,.58)*s,BRASS,"brass")
	b.part("turned",p-Y*.331*s,Vector3(.596,.026,.596)*s,IRON,"iron")
	b.part("turned",p-Y*.459*s,Vector3(.609,.022,.609)*s,BRASS,"brass")
	b.part("turned",p-Y*.436*s,Vector3(.6,.018,.6)*s,IRON,"iron")
	b.part("turned",p+Y*.265*s,Vector3(.59,.033,.59)*s,IRON,"iron")
	b.part("turned",p+Y*.249*s,Vector3(.581,.011,.581)*s,BRASS,"brass")
	for i in 4:
		var f := Vector3.BACK.rotated(Vector3.UP,i*PI*.5)
		b.rod(p+f*.2*s-Vector3.UP*.39*s,p+f*.33*s+Vector3.UP*.34*s,.025*s,IRON,"iron")
		var seat := p+f*.282*s-Y*.385*s
		b.part("box",seat,Vector3(.089,.137,.035)*s,IRON,"iron",Basis(Y,i*PI*.5))
		b.part("stud",seat+f*.021*s,Vector3.ONE*.039*s,BRASS,"brass")

func _lamp(b: Batch, at: Vector3, lod: int) -> void:
	b.part("cylinder",at+Vector3.UP*2.38,Vector3(.15,4.6,.15),IRON,"iron")
	b.part("cylinder",at+Vector3.UP*.81,Vector3(.39,1.45,.39),IRON,"iron")
	b.solid(at+Vector3.UP*2.,Vector3(.34,4.,.34))
	if lod == 0:
		shops.lamp(b,at)
		preload("lamp_seat.gd").mount(b,at+Y*.12)
		for y: float in [1.36,1.56,4.38,4.62]:
			var d := .44 if y < 1.6 else .28
			b.part("cylinder",at+Vector3.UP*y,Vector3(d,.125,d),BRASS,"brass")
		_lantern(b,at+Vector3.UP*5.14,1.12)
		var glow := Gas.Burner.new()
		glow.position = b.shift+at+Vector3.UP*5.08
		glow.omni_range = 22.
		glow.omni_attenuation = 1.27
		glow.light_size = .167
		glow.light_specular = .88
		var tone := float(hash(at+b.shift)%71)/71.
		glow.light_color = Color("ffb265").lerp(Color("ffcf95"),tone)
		glow.light_energy = (5.96+tone*2.16)*(.69 if b.palette.get("gas_shadows",false) else 1.)
		glow.light_volumetric_fog_energy = .35
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 62.
		glow.distance_fade_length = 39.
		# The lower brass ring is opaque. Put the source just past
		# its rim, clear of the shaft and on the pavement side.
		var out := Vector3(signf(at.x) if absf(at.x)>20. else 0.,0.,signf(at.z) if absf(at.z)>20. else 0.).normalized()
		var shade:=Gas.downlight(b,at+Y*4.614+out*.383,glow.light_color,13.44+tone*2.61)
		Gas.install(b,glow,b.gas_line(at+Y*5.14),shade)
	else:
		b.globe(at+Y*5.14,Vector3(.61,.96,.61),AMBER,b.gas_line(at+Y*5.14))
		b.part("lamp_hood",at+Y*5.68,Vector3(.91,.43,.91),IRON,"iron")
		b.part("shaft",at+Y*4.7,Vector3(.65,.174,.65),BRASS,"brass")

# Rooftop silhouettes specific to the different trades and institutions.
func _smoke(b: Batch, stack: Vector3, seed: int, height: float) -> void:
	var opacity := .58 if height > 14. else .39
	b.part("plume",stack+Vector3.UP*height*.48,Vector3(height*.81,height,1.),
		Color("637179",opacity+float(seed%27)*.004),"smoke")

func _skyline(b: Batch, p: Vector3, style: int, seed: int, lod: int,roof_top:=0.) -> void:
	var h := 9.+float((seed>>9)%6)*1.85
	if style in [0,2,3,4]: h=maxf(h,roof_top+3.7)
	if style == 5:
		_cistern(b,p,h+10.,lod)
		return
	if style == 6:
		# Lightning conductor and tensioned stays over the exchanges.
		b.part("cone",p+Vector3.UP*h,Vector3(.83,h*2.,.83),IRON,"iron")
		b.part("sphere",p+Vector3.UP*h*2.,Vector3.ONE*.58,AMBER,"glow")
		if lod <= 2:
			for j in 4:
				var f := Vector3.BACK.rotated(Vector3.UP,j*PI*.5)
				b.rod(p+f*6.,p+Vector3.UP*h*1.6,.061,IRON,"iron")
				b.rod(p+Vector3.UP*h*1.43,p+Vector3.UP*h*1.43+f*2.34,.13,BRASS,"brass")
		return
	if style == 1:
		for i in 2:
			var a := p+Vector3((i-.5)*6.,0,0)
			var size := h+float((seed>>15)%8)*2.1+9.-i*4.
			RoofWorks.mill(b,a,size,seed+i*8209,lod)
			if lod == 3: continue
			if i == 0 or lod < 2: _smoke(b,a+Vector3.UP*size,seed+i*107,25.+i*3.)
			if i==1 and lod<2 and size>17.:
				RoofWorks.brace(b,p+Y*(size-8.37),1.61)
		return
	var top := p+Vector3.UP*h
	if style == 4:
		# Freight lifts and an open, cable-stayed derrick.
		b.box(p+Vector3.UP*h*.5,Vector3(5.2,h,5.2),Color("774337"),"brick")
		preload("roof_derrick.gd").build(b,top,lod)
		return
	var gothic := style == 3
	var r := 3.67 if gothic else 4.1+float((seed>>19)%6)*.33
	var rise := 15.+float((seed>>16)%4)*4. if gothic else r*1.19
	var verdant := style == 2
	b.box(p+Vector3.UP*h*.5,Vector3(r*2.04,h,r*2.04),Color(STONE,style/16.),"facade")
	b.box(top,Vector3(r*2.23,.82,r*2.23),CAP,"stone")
	if gothic and roof_top>0.:
		TallRoofs.hall(b,top,r,rise,lod)
		return
	if gothic:
		b.part("cone",top+Vector3.UP*rise*.5,Vector3(r*2.6,rise,r*2.6),ROOF[style],"slate")
	else:
		b.part("sphere",top,Vector3(r*2.,rise*2.,r*2.),ROOF[style] if verdant else Color("745035"),"brass")
	var tip := top+Vector3.UP*rise
	b.part("cylinder",tip+Vector3.UP*1.7,Vector3(.22,4.,.22),BRASS,"brass")
	b.part("sphere",tip+Vector3.UP*2.5,Vector3.ONE*1.12,BRASS,"brass")
	if lod >= 2: return
	for j in 12:
		var f := Vector3.BACK.rotated(Vector3.UP,j*PI/6.)
		if gothic:
			b.rod(top+f*r*1.3,tip,.076,BRASS,"brass")
			continue
		var prev := top+f*r
		for k in range(1,7):
			var phi := k*PI/12.
			var next := top+f*r*cos(phi)+Vector3.UP*rise*sin(phi)
			b.rod(prev,next,.098,BRASS,"brass")
			prev = next

func _cistern(b: Batch, base: Vector3, height: float, lod: int) -> void:
	# Elevated hot-water reservoir. Two inspection walks and a row of
	# tension straps break up the large cylindrical shell.
	var deck := base+Vector3.UP*height
	var cap := deck+Vector3.UP*11.5
	b.part("cylinder",base+Vector3.UP*height*.5,Vector3(8.7,height,8.7),Color("573f35"),"brick")
	b.part("cylinder",deck+Vector3.UP*5.75,Vector3(14.,11.5,14.),Color("895e3c"),"roof_skin" if lod<2 else "brass")
	b.part("cone",cap+Vector3.UP*2.2,Vector3(15.3,4.4,15.3),Color("30514d"),"iron")
	for y: float in [0.,2.4,5.75,9.1,11.5]:
		var w := 16.2 if y==0. or y==11.5 else 14.42
		b.part("cylinder",deck+Vector3.UP*y,Vector3(w,.43,w),IRON,"iron")
	b.part("cylinder",cap+Vector3.UP*6.4,Vector3(1.24,5.4,1.24),IRON,"iron")
	if lod == 3: return
	_smoke(b,cap+Vector3.UP*9.,int(height*11),16.)
	if lod == 2: return
	RoofWorks.reservoir(b,base,deck,cap,lod)
	for j in 12:
		var f := Vector3.BACK.rotated(Vector3.UP,j*PI/6.)
		b.rod(base+f*4.05,deck+f*4.05,.41,IRON,"iron")
		b.rod(deck+f*7.,cap+f*7.,.17,BRASS,"brass")
		b.rod(cap+f*7.6,cap+Vector3.UP*4.4,.096,BRASS,"brass")

func _court(b: Batch, style: int, lod: int) -> void:
	var p := Vector3(0,0,19.)
	# In the garden squares the armillary stands between clipped hedges.
	if lod == 3: return
	b.part("cylinder",p+Vector3.UP*.42,Vector3(8.,.76,8.),CAP,"stone")
	for i in 4: b.solid(p+Vector3.UP*.42,Vector3(7.45,.76,3.05),i*PI*.25)
	b.part("cylinder",p+Vector3.UP*2.,Vector3(2.3,3.5,2.3),STONE,"stone")
	b.solid(p+Vector3.UP*2.,Vector3(2.4,4.,2.4))
	b.part("sphere",p+Vector3.UP*6.4,Vector3.ONE*2.62,ROOF[style],"brass")
	if lod > 1: return
	for i in 3:
		b.part("torus",p+Vector3.UP*6.4,Vector3.ONE*(6.4-i*.94),BRASS,"brass",
			Basis(Vector3.RIGHT,i*.91+.26)*Basis(Vector3.FORWARD,i*.81))
	for j in range(1,4):
		b.part("cylinder",p+Vector3.UP*j,Vector3(2.64,.28,2.64),BRASS,"brass")
	# Reuse the countryside's leaf silhouettes. Both LODs may be alive at
	# once, so keep distinct mesh keys even though they share one atlas.
	var crown := "willow" if style in [2,4] else ("pine" if style==3 else "maple")
	var tree_key := "garden_%s_%d"%[crown,lod]
	var bed_key := "hedge_%d"%lod
	b.palette.meshes[tree_key] = gardens.mesh(crown,style,lod+1)
	b.palette.meshes[bed_key] = gardens.mesh("shrub",1,lod)
	b.palette.garden = gardens.materials
	for s: float in [-1.,1.]:
		# The entrance lights stand just clear of the two inner piers.
		_lamp(b,p+Vector3(7.67*s,0,8.38),lod)
		for k: float in [-1.,1.]:
			var bed := p+Vector3(17.*s,0,k*6.4)
			b.box(bed+Y*.48,Vector3(16.,.8,3.7),CAP,"stone")
			b.box(bed+Y*.879,Vector3(15.72,.071,3.51),Color("3d3428"),"base")
			b.solid(bed+Y*.57,Vector3(16.,1.,3.7))
			if lod==0: preload("wrought.gd").bed(b,bed,k)
			for i in 3:
				var root := bed+X*(i-1)*6.
				var a := i*2.93+s*4.125+k*2.
				b.part(tree_key,root+Y*.91,Vector3.ONE*(.81+.126*cos(a)),Color.WHITE,"garden",Basis(Y,a))
				b.solid(root+Y*2.,Vector3(.43,4.,.43))
			for i in 25:
				var a := i*2.4+s*6.78+k
				var q := bed+Vector3((i-12)*.592,.923,sin(a)*.751)
				b.part(bed_key,q,Vector3.ONE*(1.19+.33*cos(a)),Color.WHITE,"garden",Basis(Y,a))

func _wagon(b: Batch, p: Vector3, tint: Color) -> void:
	# Station dray with iron wheels, open rails and coopered cargo.
	# Park along the kerb outside the full entrance bay, leaving both
	# leaves approachable on even the shallowest pavement. Move the
	# entire load and its collision together before fitting the wheels.
	var doors:=b.root.get_node_or_null("StreetDoors") as Node3D
	if doors and absf(doors.basis.z.z)>.5:
		var entrance:=doors.position-b.shift
		if p.z*entrance.z>0. and absf(entrance.x-p.x)<3.85:
			p.x=entrance.x+signf(entrance.x)*3.85
	shops.dray(b,p)
	b.box(p+Vector3.UP*.86,Vector3(3.74,.24,1.42),Color("633c26"),"wood")
	b.solid(p+Vector3.UP*.95,Vector3(3.74,1.9,1.82))
	for s: float in [-1.,1.]:
		var end := p+Vector3(1.17*s,.66,0)
		b.rod(end-Vector3.BACK*.98,end+Vector3.BACK*.98,.12,IRON,"iron")
		for z: float in [-1.,1.]:
			var hub := end+Vector3.BACK*z*.83
			b.footprint(hub-Y*.66,.92,.52,.98,.79,0.,Vector2(.168,.134))
			b.part("torus",hub,Vector3(1.32,1.65,1.32),IRON,"iron",Basis(Vector3.RIGHT,PI*.5))
			b.rod(hub,hub+Vector3.BACK*z*.18,.16,BRASS,"brass")
			for i in 6:
				var across := Vector3.RIGHT.rotated(Vector3.BACK,i*PI/6.)*.59
				b.rod(hub-across,hub+across,.034,BRASS,"brass")
		for y: float in [1.13,1.42]:
			b.box(p+Vector3(0,y,.68*s),Vector3(3.72,.19,.09),tint,"wood")
			b.box(p+Vector3(s*1.84,y,0),Vector3(.1,.19,1.36),tint,"wood")
		for u in 4:
			b.box(p+Vector3(u*1.14-1.71,1.25,.72*s),Vector3(.092,.82,.083),WARM,"brass")
	for u in 3:
		var barrel := p+Vector3((u-1)*1.05,1.58,0)
		b.part("cylinder",barrel,Vector3(.94,1.2,.94),Color("92542c"),"wood")
		for y: float in [.0,-.48,.48]:
			b.part("cylinder",barrel+Vector3.UP*y,Vector3(.99,.1,.99),IRON,"iron")

func _mains(b: Batch, lod: int, terrace:Terraces) -> void:
	# Paired steam supply and return mains across the service alley, with
	# flanged joints and a relief valve next to a scaffolded crossover.
	for side: float in [-1.,1.]:
		var plot:=terrace.plots[0 if side<0. else 1]
		if plot and plot.party==Z:continue
		var p := Vector3(side*16.,6.9,0)
		for j in 2:
			var pipe := p+Vector3.UP*j*1.26
			var radius := .38+.12*j
			b.rod(pipe-Vector3.BACK*12.,pipe+Vector3.BACK*12.,radius,WARM,"brass")
			for k in range(-8,9,4):
				var at := pipe+Vector3.BACK*k
				if lod==0 and absi(k)==4:
					RoofWorks.Instruments.flange(b,at,Z,radius*.893)
				else:
					b.rod(at-Vector3.BACK*.11,at+Vector3.BACK*.11,radius+.12,IRON,"iron")
		b.box(p-Vector3.UP*.64,Vector3(2.42,.19,24.),IRON,"iron")
		for k in range(-10,11,4):
			var at := p+Vector3.BACK*k
			b.box(at+Vector3.UP*.47,Vector3(1.74,.15,.2),IRON,"iron")
			if lod==0:
				b.box(at-Y*.464,Vector3(.64,.241,.26),RoofWorks.LEAD,"iron")
				b.box(at+Y*.658,Vector3(.74,.286,.26),RoofWorks.LEAD,"iron")
			for s: float in [-1.,1.]:
				b.box(at+Vector3(s*.8,.54,0),Vector3(.17,2.45,.16),IRON,"iron")
		if lod==0: RoofWorks.valve(b,p)
