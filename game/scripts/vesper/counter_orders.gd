extends RefCounted
## One reusable roll of thermal paper for the market's three queue copies.
## Typeset at load once. No Label3Ds, viewports or coplanar ink geometry.
const Batch=preload("res://scripts/vesper/batch.gd")
const F=preload("res://scripts/relay_forge.gd")
const FONT=preload("res://assets/fonts/barlowc_500.woff2")
const WIDTH:=.137
const STOCK:=[Color("f4e7c9"),Color("cfdfd7"),Color("f2d7b5")]
const LENGTHS:=[.228,.145,.193]
const NOTES:=[
	["TABLE  6","2  SET  A","1  EXTRA","   NO ICE","3  WATER","SERVICE"],
	["PICK UP","1  SET  C","   TO GO"],
	["TABLE 12","2  SET  B","1  SIDE","   HOLD"]]
static var _paper:ArrayMesh
static var _print:StandardMaterial3D

static func hang(till:MeshInstance3D) -> void:
	if not _paper:
		var f:=F.new()
		f.paint(Color.WHITE)
		var sheet:=Image.create_empty(768,512,false,Image.FORMAT_RGBA8)
		for j in 3:
			_stamp(sheet,j)
			_strip(f,j)
		sheet.generate_mipmaps()
		_print=StandardMaterial3D.new()
		_print.albedo_texture=ImageTexture.create_from_image(sheet)
		_print.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_print.cull_mode=BaseMaterial3D.CULL_DISABLED
		_print.roughness=.81
		_paper=Batch.near_mesh(f)
	var slips:=MeshInstance3D.new()
	slips.mesh=_paper
	slips.material_override=_print
	slips.visibility_range_end=13.
	slips.visibility_range_end_margin=2.
	till.add_child(slips)

static func _stamp(sheet:Image,j:int) -> void:
	var left:=256*j
	var ink:=Color("33322f")
	var red:=Color("994233")
	var stock:Color=STOCK[j]
	sheet.fill_rect(Rect2i(left,0,256,512),stock)
	# The roll has a low-stock warning stripe on the last copy.
	if j==2: sheet.fill_rect(Rect2i(left+217,0,11,512),stock.lerp(red,.37))
	var start:=int(512.*.031/LENGTHS[j])
	var row:=int(512.*.019/LENGTHS[j])
	_line(sheet,Vector2i(left+22,start+row/2),"#%d"%(37+j),64,ink)
	_line(sheet,Vector2i(left+144,start+row/2),"18:%02d"%(42+j),27,red)
	for i in NOTES[j].size():
		var center:=Vector2i(left+24,start+row*(i+2))
		_line(sheet,center,NOTES[j][i],33,red if i==0 else ink)
	var bottom:int=start+row*(NOTES[j].size()+1)+row/2
	for k in 18:
		sheet.fill_rect(Rect2i(left+22+k*11,bottom,6,2),ink)
	if j!=1:
		for k in 53:
			sheet.fill_rect(Rect2i(left+31+k*3,bottom+11,1+((k*k+j)%3),row-8),ink)
		_line(sheet,Vector2i(left+28,bottom+row+17),"GLASS MARKET",22,ink)

static func _line(sheet:Image,at:Vector2i,words:String,size:int,tint:Color) -> void:
	var server:=TextServerManager.get_primary_interface()
	var rid:RID=FONT.get_rids()[0]
	var scale:=Vector2i(size,0)
	for i in words.length():
		if words[i]==" ":continue
		var glyph:=server.font_get_glyph_index(rid,size,words.unicode_at(i),0)
		FONT.render_glyph(0,scale,glyph)
		var page:=FONT.get_glyph_texture_idx(0,scale,glyph)
		var rect:=Rect2i(FONT.get_glyph_uv_rect(0,scale,glyph))
		var mask:=FONT.get_texture_image(0,scale,page).get_region(rect)
		var dest:=at+Vector2i(int((i+.5)*size*.56),0)-rect.size/2
		var ink:=Image.create_empty(rect.size.x,rect.size.y,false,Image.FORMAT_RGBA8)
		ink.fill(tint)
		sheet.blit_rect_mask(ink,mask,Rect2i(Vector2i.ZERO,rect.size),dest)

static func _strip(f:F,j:int) -> void:
	var origin:=Vector3(.339+j*.172,-.069,.585)
	var turn:=Basis(Vector3.BACK,[.063,-.032,.024][j])
	var h:float=LENGTHS[j]
	var start:=f._pos.size()
	for y in 11:
		var t:=y*.1
		for x in 9:
			var u:=x*.125
			var w:=u-.5
			var curl:=t*t*(.036-.011*j+.021*w)+.008*sin(t*PI*2.4+j)*t
			var tear:=.002*cos(x*2.3+j)+.003*w if y==10 else 0.
			var p:=origin+turn*Vector3(w*WIDTH,-h*t+tear,curl+.011*w*w*t)
			var slope:=t*(.072-.022*j+.042*w)+.008*sin(t*PI*2.4+j)+.0603*t*cos(t*PI*2.4+j)
			var n:=turn*Vector3(-(.021*t+.022*w)*t/WIDTH,slope/h,1.).normalized()
			f._v(p,n,Vector2((j+.018+.964*u)/3.,t*.99+.005),Vector2.ONE)
			if x>0 and y>0:
				var i:=start+y*9+x
				f._idx.append_array(PackedInt32Array([i-10,i-9,i-1,i-1,i-9,i]))
