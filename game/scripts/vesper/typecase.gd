extends RefCounted
## Raised channel letters use their actual metal returns. The rear of each
## letter seats into the substrate by half a millimetre, regardless of font.
const SurfaceType = preload("res://scripts/surface_type.gd")
const CIVIC = preload("res://assets/fonts/world/Rajdhani.ttf")
const ROMAN = preload("res://assets/fonts/world/MarcellusSC.ttf")
const SERIAL = preload("res://assets/fonts/world/ShareTechMono.ttf")
const BOLD = preload("res://assets/fonts/barlowc_600.woff2")
static var _finish: ShaderMaterial
static var _runs := {}
static var _sorts: ImageTexture

# House numbers and OPEN share a small, fixed-width set of transfer masks.
# The sign shader samples them in its own surface coordinates. There are no
# new viewports, material duplicates, coplanar layers or per-address images.
static func sorts() -> ImageTexture:
	if _sorts: return _sorts
	var server := TextServerManager.get_primary_interface()
	var page := Image.create_empty(640,640,false,Image.FORMAT_LA8)
	const CHARS := "0123456789ABCD-OPEN"
	const SIZE := Vector2i(127,0)
	var rid: RID = SERIAL.get_rids()[0]
	for i in CHARS.length():
		var glyph := server.font_get_glyph_index(rid,SIZE.x,CHARS.unicode_at(i),0)
		SERIAL.render_glyph(0,SIZE,glyph)
		var index := SERIAL.get_glyph_texture_idx(0,SIZE,glyph)
		var rect := Rect2i(SERIAL.get_glyph_uv_rect(0,SIZE,glyph))
		var image := SERIAL.get_texture_image(0,SIZE,index).get_region(rect)
		image.convert(Image.FORMAT_LA8)
		var cell := Vector2i(i%5,i/5)*Vector2i(128,160)
		var centre := cell+Vector2i(64,80)
		page.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),centre-image.get_size()/2)
	page.generate_mipmaps()
	_sorts = ImageTexture.create_from_image(page)
	return _sorts

static func house(district: int) -> Font:
	if district in [4,5]: return ROMAN
	if district==1: return BOLD
	return CIVIC

static func raised(parent: Node3D, words: String, stock: Font, support: Vector3, yaw: float,
		bounds: Vector2, depth: float, tint: Color, backlight: float, exposed := false, reach := 82.) -> void:
	if not _finish:
		_finish = ShaderMaterial.new()
		_finish.shader = preload("res://shaders/vesper/channel_type.gdshader")
		_finish.set_shader_parameter("brush",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_finish.set_shader_parameter("micro",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		_finish.set_shader_parameter("hairlines",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	# TextMesh tessellation is shared at the four plaza bearings and on
	# both sides of a gate. Unique streets are evicted as the city streams.
	var key := words+stock.resource_path
	var mesh: TextMesh = _runs.get(key)
	if not mesh:
		mesh = TextMesh.new()
		mesh.font = stock
		mesh.text = words
		mesh.font_size = 72
		mesh.pixel_size = 1./72.
		mesh.depth = .12
		mesh.curve_step = .85
		if _runs.size() >= 64: _runs.erase(_runs.keys()[0])
		_runs[key] = mesh
	var rect := mesh.get_aabb()
	var factor := minf(bounds.x/maxf(.01,rect.size.x),bounds.y/maxf(.01,rect.size.y))
	var frame := Basis(Vector3.UP,yaw)
	var basis := frame.scaled_local(Vector3(factor,factor,depth/rect.size.z))
	var foot := rect.get_center()
	foot.z = rect.position.z
	var letters := MeshInstance3D.new()
	letters.name = "Raised type"
	letters.mesh = mesh
	letters.material_override = _finish
	letters.transform = Transform3D(basis,support-frame.z*.0005-basis*foot)
	letters.set_instance_shader_parameter("lacquer",Vector4(tint.r,tint.g,tint.b,backlight))
	letters.set_instance_shader_parameter("exposure",float(exposed))
	letters.visibility_range_end = reach
	parent.add_child(letters)

static func transfer(parent: Node3D, words: String, stock: Font, support: Vector3, yaw: float,
		width: float, em: float, tint: Color, process: String, reach := 65., left_aligned := false) -> void:
	var glyphs := Label3D.new()
	glyphs.text = words
	glyphs.font = stock
	glyphs.font_size = 96
	if left_aligned: glyphs.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var run := stock.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,96)
	glyphs.pixel_size = minf(em/96.,width/maxf(1.,run.x))
	glyphs.modulate = tint
	glyphs.rotation.y = yaw
	glyphs.position = support+glyphs.basis.z*.001
	glyphs.double_sided = false
	glyphs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glyphs.visibility_range_end = reach
	SurfaceType.apply(glyphs,process)
	parent.add_child(glyphs)
