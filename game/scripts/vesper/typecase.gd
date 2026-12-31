extends RefCounted
## Raised channel letters use their actual metal returns. The rear of each
## letter seats into the substrate by half a millimetre, regardless of font.
const SurfaceType = preload("res://scripts/surface_type.gd")
const Fonts=preload("res://scripts/sign_fonts.gd")
const CIVIC = preload("res://assets/fonts/world/Rajdhani.ttf")
const ROMAN = preload("res://assets/fonts/world/MarcellusSC.ttf")
const SERIAL = SurfaceType.DATA
const ADDRESS = SurfaceType.ADDRESS
const NICKEL = SurfaceType.NICKEL
const BRASS = SurfaceType.BRASS
const PORCELAIN = SurfaceType.PORCELAIN
const BOLD = preload("res://assets/fonts/barlowc_600.woff2")
static var _finish: ShaderMaterial
static var _seat: ShaderMaterial
const Die=preload("res://scripts/sign_die.gd")
static var _runs := {}
static var _paints := {}
static var _sorts: ImageTexture

# The LED and projection inserts share a small set of transfer masks.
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
	return [Fonts.BLOCK,Fonts.STENCIL,Fonts.WIDE,Fonts.SPEED,Fonts.ITALIC,ROMAN][district]

static func nameplate(parent:Node3D,title:String,district:int,support:Vector3,yaw:float,
		bounds:Vector2,depth:float,tint:Color,backlight:float,exposed:=false,reach:=82.)->MeshInstance3D:
	var font:=Fonts.building(title,district)
	return raised(parent,Fonts.wordmark(title,font),font,support,yaw,bounds,depth,tint,backlight,exposed,reach)

static func raised(parent: Node3D, words: String, stock: Font, support: Vector3, yaw: float,
		bounds: Vector2, depth: float, tint: Color, backlight: float, exposed := false, reach := 82.) -> MeshInstance3D:
	if not _finish:
		_seat = ShaderMaterial.new()
		_seat.shader = preload("res://shaders/sign_seat.gdshader")
		_finish = ShaderMaterial.new()
		_finish.shader = preload("res://shaders/vesper/channel_type.gdshader")
		_finish.set_shader_parameter("brush",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_finish.set_shader_parameter("micro",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		_finish.set_shader_parameter("hairlines",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	# TextMesh tessellation is shared at the four plaza bearings and on
	# both sides of a gate. Unique streets are evicted as the city streams.
	var key := words+stock.resource_path
	var mesh: ArrayMesh = _runs.get(key)
	if not mesh:
		var die:=TextMesh.new()
		die.font = stock
		die.text = words
		die.font_size = 72
		die.pixel_size = 1./72.
		die.depth = .12
		die.curve_step = 2.
		mesh = Die.build(die,_finish,_seat)
		if _runs.size() >= 112: _runs.erase(_runs.keys()[0])
		_runs[key] = mesh
	var rect := mesh.get_aabb()
	var factor := minf(bounds.x/maxf(.01,rect.size.x),bounds.y/maxf(.01,rect.size.y))
	var frame := Basis(Vector3.UP,yaw)
	var basis := frame.scaled_local(Vector3(factor,factor,depth/maxf(rect.size.z,.001)))
	var foot := rect.get_center()
	foot.z = rect.position.z
	var letters := MeshInstance3D.new()
	letters.name = "Raised type"
	letters.mesh = mesh
	letters.transform = Transform3D(basis,support-frame.z*.0005-basis*foot)
	tint=SurfaceType.pigment(tint,"glass" if backlight>0. else "brass")
	var paint:=Vector4(tint.r,tint.g,tint.b,-1.-backlight if exposed else backlight)
	if not _paints.has(paint):
		var pair:Array[ShaderMaterial]=[_finish.duplicate(),_seat.duplicate()]
		for mat in pair:
			mat.set_shader_parameter("lacquer",Vector4(tint.r,tint.g,tint.b,backlight))
			mat.set_shader_parameter("exposure",float(exposed))
		if _paints.size()>=96:_paints.erase(_paints.keys()[0])
		_paints[paint]=pair
	for surface in mesh.get_surface_count():
		letters.set_surface_override_material(surface,_paints[paint][surface])
	letters.visibility_range_end = reach
	parent.add_child(letters)
	return letters

static func transfer(parent: Node3D, words: String, stock: Font, support: Vector3, yaw: float,
		width: float, em: float, tint: Color, process: String, reach := 65., left_aligned := false) -> void:
	# Moulded lettering on rigid illuminated boards. The live directory,
	# small transfers and flush paint keep their original glyph layout.
	if process=="glass" and em>=.22 and not left_aligned and not words.contains("\n"):
		var thick:=clampf(.118*em,.017,.19)
		raised(parent,words,stock,support,yaw,Vector2(width,em*.72),thick,tint,.49,reach>95.,reach)
		return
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
