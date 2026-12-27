extends RefCounted
## Physical legends only. Keep Godot's shaping, fallbacks, alignment and atlas
## packing. Different pages can contribute glyphs to one line (e.g. ▼ and EXIT).
const FILM = preload("res://shaders/surface_type.gdshader")
const WEAR = preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg")
const GRAIN = preload("res://assets/surfaces/rusty_metal_sheet_rough_1k.jpg")
const FINISH := {"paint":0,"ink":1,"brass":2,"glass":3,"led":4}
const DIN = preload("res://assets/fonts/world/Rajdhani.ttf")
const DATA = preload("res://assets/fonts/world/ShareTechMono.ttf")
const ROMAN = preload("res://assets/fonts/world/MarcellusSC.ttf")
const SCRIPT = preload("res://assets/fonts/world/KaushanScript.ttf")
# Weak references allow a font atlas to leave memory with its last user.
static var pages:Dictionary={}

static func apply(label:Label3D,finish:String="paint")->Label3D:
	label.outline_size=0
	label.shaded=true
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.set_meta(&"type_finish",FINISH.get(finish,0))
	if label.is_inside_tree():
		refresh(label)
	elif not label.has_meta(&"type_wait"):
		label.set_meta(&"type_wait",true)
		label.ready.connect(refresh.bind(label),CONNECT_ONE_SHOT)
	return label

static func update(label:Label3D,value:String)->void:
	if label.text==value:return
	label.text=value
	refresh(label)

static func refresh(label:Label3D)->void:
	if not label.is_inside_tree() or label.has_meta(&"type_queued"):return
	if DisplayServer.get_name()=="headless":return
	label.set_meta(&"type_queued",true)
	# Label3D queues its glyph mesh after text or font changes.
	_bind.call_deferred(weakref(label))

static func _bind(ref:WeakRef)->void:
	var label:Label3D=ref.get_ref()
	if not label:return
	label.remove_meta(&"type_queued")
	if label.billboard!=BaseMaterial3D.BILLBOARD_DISABLED:
		label.shaded=false
		return
	if label.text.is_empty() or not label.is_inside_tree():return
	var mesh:=label.get_base()
	var count:=RenderingServer.mesh_get_surface_count(mesh)
	var finish:int=label.get_meta(&"type_finish",0)
	var materials:Array[ShaderMaterial]=[]
	for surface in count:
		var source:=RenderingServer.mesh_surface_get_material(mesh,surface)
		var atlas=RenderingServer.material_get_param(source,&"texture_albedo")
		# Engine changes or an unsupported font must leave the native
		# shaded text legible, never substitute an opaque rectangle.
		if not atlas is RID or not atlas.is_valid():return
		var id:=Vector2i(atlas.get_id() & 0x7fffffff,finish)
		var ink:ShaderMaterial
		if pages.has(id):ink=pages[id].get_ref()
		if not ink or ink.get_meta(&"page")!=atlas:
			ink=ShaderMaterial.new()
			ink.shader=FILM
			ink.set_shader_parameter(&"finish",finish)
			ink.set_shader_parameter(&"abrasion",WEAR)
			ink.set_shader_parameter(&"tooth",GRAIN)
			# The text server owns the atlas. Share its RID without a GPU
			# readback, a viewport per sign or a texture per string.
			RenderingServer.material_set_param(ink.get_rid(),&"glyphs",atlas)
			ink.set_meta(&"page",atlas)
			pages[id]=weakref(ink)
		materials.append(ink)
	if count==1:
		label.material_override=materials[0]
	else:
		label.material_override=null
		for i in count:
			RenderingServer.instance_set_surface_override_material(label.get_instance(),i,materials[i].get_rid())
	label.set_meta(&"type_pages",materials)
