extends RefCounted
## Geometry shared between the three pagodas and both astronomical instruments.
## The court and the grove use the same inlaid stone at different elevations.
const Tablet = preload("materials/lettering/tablet.gd")
const GATE = preload("materials/taixu_gate.res")
const SPIRE = preload("materials/taixu_spire.res")
const DIAL = preload("materials/taixu_dial.res")
const ARMILLARY = preload("materials/taixu_instrument.res")
var mat := ShaderMaterial.new()
var cloud := ShaderMaterial.new()

func _init(glyphs: Texture2D) -> void:
	mat.shader=preload("taixu.gdshader")
	cloud.shader=preload("mountain_sea.gdshader")
	cloud.set_shader_parameter("vapour",ImageTexture.create_from_image(preload("materials/mountain_vapour.res")))
	cloud.set_shader_parameter("billows",preload("cloud_banks.gd").billows())
	mat.set_shader_parameter("letter",glyphs)
	mat.set_shader_parameter("characters",Tablet.new().indices(Tablet.TEMPLE))
	mat.set_shader_parameter("silk",preload("materials/artisan/silk.png"))
	mat.set_shader_parameter("oak",preload("materials/weathered_planks_diff_2k.jpg"))
	mat.set_shader_parameter("oxide",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	mat.set_shader_parameter("rock",preload("materials/mossy_rock_diff_1k.jpg"))
	mat.set_shader_parameter("rock_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))

func set_period(period: int) -> void:
	var illumination:float=[.0,.65,1.,.17][period]
	mat.set_shader_parameter("night",illumination)
	cloud.set_shader_parameter("night",illumination)
	cloud.set_shader_parameter("period",period)
	cloud.set_shader_parameter("sun_dir",preload("daylight.gd").sun_vector(period))

func high_valleys(parent: Node3D) -> void:
	# Beyond the near hills. The sky and the ground share the same rebase.
	_bank(parent,Vector3(0,113,0),Vector3(2920,107,2920),-1.)

func mists(parent: Node3D) -> void:
	# The valley below the bridge and the hanging bank behind the hall
	# are one optical volume, even while the player flies between them.
	_bank(parent,Vector3(0,-14,-78),Vector3(418,166,333),1.)

func _bank(parent: Node3D, offset: Vector3, half_size: Vector3, strength: float) -> void:
	var obj:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=2.*half_size
	box.material=cloud
	obj.mesh=box
	obj.set_instance_shader_parameter("bounds",Vector4(half_size.x,half_size.y,half_size.z,strength))
	obj.set_instance_shader_parameter("shelf",offset)
	obj.position=offset
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	if strength>0.:
		obj.visibility_range_end=1470.
		obj.visibility_range_end_margin=150.
		obj.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		obj.sorting_offset=50.
	else:
		obj.material_override=cloud
		obj.sorting_offset=2048.
	parent.add_child(obj)

func mount(group: Node3D, mesh: ArrayMesh, p:=Vector3.ZERO, size:=1.) -> void:
	var obj:=MeshInstance3D.new()
	obj.mesh=mesh
	obj.material_override=mat
	obj.position=p
	obj.scale=Vector3.ONE*size
	if mesh==GATE:
		obj.name="LotusGate"
		obj.extra_cull_margin=.56
	elif mesh==ARMILLARY:
		obj.name="Armillary"
		# The supporting bands project no repeating line shadows on the
		# already shaded tower facade below them.
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif mesh==SPIRE: obj.name="Chimes"
	else: obj.name="Compass"
	group.add_child(obj)
