extends RefCounted
## Eight independent rain feeds shared by the city's repeated drain fittings.
## Their distances are physical: 32 mm per segment, 1.536 m per channel.
## Preserve the downstream flux, the longer-lived pore water and loose silt
## between frames. Upload a single 1.5 KiB profile at 24 Hz.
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
var clock := .0
var accumulator := .0
var soles := Vector2.ZERO
var directions := PackedVector4Array()
var splashes: MultiMeshInstance3D
var droplets: ShaderMaterial
var spray_points := PackedVector4Array()
var spray_velocity := PackedVector4Array()

func setup(city,quality:int) -> void:
	directions.resize(PRINTS)
	if quality==0: return
	front.resize(STREAMS*CELLS)
	retained.resize(STREAMS*CELLS)
	solids.resize(STREAMS*CELLS)
	# A shower is already under way when the street streams into view.
	for i in front.size():
		front[i]=.14
		retained[i]=.41
		solids[i]=.65
	_advect()
	sheet=ImageTexture.create_from_image(image)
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

func update(dt:float) -> void:
	if not sheet: return
	accumulator+=minf(dt,TICK*3.)
	if accumulator<TICK: return
	while accumulator>=TICK:
		accumulator-=TICK
		_advect()
	sheet.update(image)

func _advect() -> void:
	clock+=TICK
	for row in STREAMS:
		# Intermittent overflow from a collector, followed by slower seepage.
		var time := clock*(.79+.039*row)+2.16*row
		var pulse := sin(time*2.61)+.64*sin(time*5.73+.79*row)
		var input := .017+.59*smoothstep(.27,1.47,pulse)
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
	film*=1.-shelter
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
