extends RefCounted
## Eight independent rain feeds shared by the city's repeated drain fittings.
## Their distances are physical: 32 mm per segment, 1.536 m per channel.
## Preserve the downstream flux, the longer-lived pore water and loose silt
## between frames. A second profile follows the water from the road crown
## to a storm inlet. The two textures together are 3 KiB at 24 Hz.
const STREAMS := 8
const CELLS := 48
const TICK := 1./24.
const TRACE_LIFE := 5.2
const PRINTS := 8
var front := PackedFloat32Array()
var retained := PackedFloat32Array()
var solids := PackedFloat32Array()
var image := Image.create(CELLS,STREAMS,false,Image.FORMAT_RGBA8)
var sheet: ImageTexture
var gutter_depth := PackedFloat32Array()
var gutter_lip := PackedFloat32Array()
var sediment := PackedFloat32Array()
var travel := PackedFloat32Array()
var speed := PackedFloat32Array()
var deck: ShaderMaterial
var gutter_image := Image.create(CELLS,STREAMS,false,Image.FORMAT_RGBA8)
var gutter: ImageTexture
var clock := .0
var accumulator := .0
var _feed := 1.
var _flux := 1.
var _pond := 1.
var _trapped := 1.
var _wetness := 1.
var soles := Vector2.ZERO
var directions := PackedVector4Array()
var splashes: MultiMeshInstance3D
var droplets: ShaderMaterial
var spray_points := PackedVector4Array()
var spray_velocity := PackedVector4Array()

func setup(city,quality:int,runoff:Vector4=Vector4.ONE) -> void:
	directions.resize(PRINTS)
	if quality==0: return
	front.resize(STREAMS*CELLS)
	retained.resize(STREAMS*CELLS)
	solids.resize(STREAMS*CELLS)
	gutter_depth.resize(STREAMS*CELLS)
	gutter_lip.resize(STREAMS*CELLS)
	sediment.resize(STREAMS*CELLS)
	travel.resize(STREAMS)
	speed.resize(STREAMS)
	# A landing can be in a dry spell or part way through a storm.
	# Seed the existing inventory from the same clock as the asphalt.
	_pond=runoff.x
	_flux=runoff.y
	_trapped=maxf(_pond,runoff.w)
	_feed=_flux
	for i in front.size():
		front[i]=.14*_flux
		retained[i]=.41*_trapped
		solids[i]=.65
		# 125 mm per station. Each side of the 12 m spacing between
		# grates drains independently into the nearest metre of slots.
		gutter_lip[i]=.065+.038*sin(i*.38)+.019*cos(i*.73)
		gutter_depth[i]=gutter_lip[i]*_trapped+.28*sqrt(float(i%CELLS)/CELLS*_flux)
		sediment[i]=.28*gutter_depth[i]
	_advect()
	sheet=ImageTexture.create_from_image(image)
	gutter=ImageTexture.create_from_image(gutter_image)
	deck=city.street.deck
	deck.set_shader_parameter("gutter_field",gutter)
	deck.set_shader_parameter("stream_distance",travel)
	for material:ShaderMaterial in [city.street.deck,city.street.kerb.concrete,
			preload("res://scripts/vesper/avenue.gd").finish]:
		material.set_shader_parameter("flow_field",sheet)
	if quality<2: return
	spray_points.resize(2)
	spray_velocity.resize(2)
	splashes=MultiMeshInstance3D.new()
	splashes.name="Rain spray"
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=QuadMesh.new()
	mm.instance_count=40
	for i in mm.instance_count: mm.set_instance_transform(i,Transform3D.IDENTITY)
	mm.custom_aabb=AABB(Vector3(-4.,-.5,-4.),Vector3(8.,1.7,8.))
	splashes.multimesh=mm
	splashes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	droplets=Mats.sm("vesper/spray",{})
	splashes.material_override=droplets
	splashes.visible=false
	city.add_child(splashes)

func release() -> void:
	# The avenue finish is shared across visits. A later low-detail
	# landing has no wetness texture of its own to replace this one.
	var finish: ShaderMaterial = preload("res://scripts/vesper/avenue.gd").finish
	if sheet and finish and finish.get_shader_parameter("flow_field") == sheet:
		finish.set_shader_parameter("flow_field", null)

func update(dt:float,rainfall:float=1.,wetness:float=1.,runoff:Vector4=Vector4(-1.,0.,0.,0.)) -> void:
	if not sheet: return
	# Stop feeding the gutters, not the simulation. Water already on
	# the paving can keep draining after the sky clears.
	# The visual drop density scales with sqrt(mm/hour), while a
	# collector receives actual rain volume and delayed surface runoff.
	var supply:=rainfall*rainfall
	_flux=runoff.y if runoff.x>=0. else supply
	_pond=runoff.x if runoff.x>=0. else supply
	_trapped=maxf(_pond,runoff.w)
	_feed=.44*supply+.56*_flux
	_wetness=wetness
	accumulator+=minf(dt,TICK*3.)
	if accumulator>=TICK:
		while accumulator>=TICK:
			accumulator-=TICK
			_advect()
		sheet.update(image)
		gutter.update(gutter_image)
	# Extrapolate travel in metres within a tick, keeping fine bubbles
	# moving smoothly even on displays faster than the channel solver.
	var distance := travel.duplicate()
	for row in STREAMS: distance[row]+=speed[row]*accumulator
	deck.set_shader_parameter("stream_distance",distance)

func _advect() -> void:
	clock+=TICK
	for row in STREAMS:
		# Intermittent overflow from a collector, followed by slower seepage.
		var time := clock*(.79+.039*row)+2.16*row
		var pulse := sin(time*2.61)+.64*sin(time*5.73+.79*row)
		var input := _feed*(.017+.59*smoothstep(.27,1.47,pulse))
		for i in CELLS:
			var k := row*CELLS+i
			var water := front[k]
			var sponge := retained[k]
			var soil := solids[k]
			var outlet := water*minf(.88,.52+.48*water)
			var soak := minf(water-outlet,.025*water*(1.-sponge))
			var erosion := .041*soil*smoothstep(.14,.57,outlet)
			var deposit := .011*(1.-soil)*(1.-smoothstep(.04,.19,water))
			front[k]=clampf(water+input-outlet-soak,0.,1.)
			retained[k]=clampf(sponge*.986+soak*3.3,0.,1.)
			solids[k]=clampf(soil+deposit-erosion,0.,1.)
			image.set_pixel(i,row,Color(front[k],retained[k],solids[k],clampf(.5+input-outlet,0.,1.)))
			input=outlet
		_collect(row,input)

# Finite-volume sheet flow along the kerb. Hold water behind local lips,
# move only the excess, then drain through the last metre of open slots.
# The terminal outflow from the short fitting above enters at the divide.
func _collect(row:int,overflow:float) -> void:
	var input := overflow*.073
	var carried := input*.84
	var flux := .0
	var volume := .0
	travel[row]+=speed[row]*TICK
	for i in CELLS:
		var k := row*CELLS+i
		var water := gutter_depth[k]
		var mobile := maxf(0.,water-gutter_lip[k])
		# sqrt(depth) speeds the crests. Limit travel to one cell per tick.
		var discharge := mobile*minf(.88,.32*sqrt(mobile))
		var drain := .0025+.36*smoothstep(39.,46.,i)
		var runoff := .00077*_flux+.00162*front[k]
		var next := (water-discharge)*(1.-drain)+runoff+input
		# Route suspended grains with the same donor flux as the film.
		# Deposit in slack water, resuspend material during a surge.
		var load_fraction := sediment[k]/maxf(water,.00001)
		var outgoing := discharge*load_fraction
		var scour := smoothstep(.014,.076,discharge)
		var remaining := (sediment[k]-outgoing)*(1.-drain)
		sediment[k]=clampf(remaining*(.971+.025*scour)+carried+runoff*(.12+.77*scour),0.,next)
		if i>=24 and i<40:
			flux+=discharge
			volume+=mobile
		gutter_depth[k]=next
		gutter_image.set_pixel(i,row,Color(next,discharge*8.,sediment[k]/maxf(next,.00001),scour))
		input=discharge
		carried=outgoing
	speed[row]=.125/TICK*flux/maxf(volume,.00001)

func clear() -> void:
	soles=Vector2.ZERO
	directions.fill(Vector4.ZERO)
	if splashes: splashes.visible=false

func stamp(at:Vector3,direction:Vector2,index:int,shelter:float) -> void:
	# The open gutter supplies more water than the sheltered pavement.
	# Retain moisture separately on the two soles when crossing under cover.
	var lane := Vector2(absf(wrapf(at.x,-96.,96.)),absf(wrapf(at.z,-96.,96.)))
	var margin := minf(lane.x,lane.y)
	var drain := 1.-smoothstep(.14,.78,absf(margin-7.79))
	var film := .62+.38*drain if at.y<.075 else .45+.41*(1.-smoothstep(8.27,9.37,margin))
	# Damp shoes still print. A splash needs appreciable free water.
	film*=lerpf(.38,1.,smoothstep(.0,.52,lerpf(_pond,_trapped,drain)))
	film*=(1.-shelter)*_wetness
	var foot := index&1
	soles[foot]=maxf(film,soles[foot]*.47)
	directions[index]=Vector4(direction.x,direction.y,soles[foot],.12 if at.y>.075 else 0.)

func spray(prints:PackedVector4Array,origin:Vector2,player:Vector3) -> void:
	if not splashes: return
	var count := 0
	var centre := Vector2(player.x,player.z)
	for i in prints.size():
		var mark := prints[i]
		var age := TRACE_LIFE-mark.z
		var info := directions[i]
		if age>.46 or info.z<.41: continue
		var offset := Vector2(mark.x,mark.y)-origin-centre
		if offset.length_squared()>9.: continue
		spray_points[count]=Vector4(offset.x,info.w,offset.y,age)
		spray_velocity[count]=Vector4(info.x,info.y,info.z,mark.w)
		count+=1
		if count==2: break
	splashes.visible=count>0
	if not count: return
	if count<2: spray_points[1]=Vector4(0.,0.,0.,1.)
	splashes.position=Vector3(player.x,0.,player.z)
	droplets.set_shader_parameter("hits",spray_points)
	droplets.set_shader_parameter("motion",spray_velocity)
