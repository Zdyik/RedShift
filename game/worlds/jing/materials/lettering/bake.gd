extends SceneTree
## Offline font rasterizer. The input TTF stays outside the shipped project.
const Book = preload("tablet.gd")
const SOURCE := "res://../qa/evidence/type/jing/MaShanZheng-Regular.ttf"
const SIZE := Vector2i(208,0)
const FILE := "res://worlds/jing/materials/lettering/marks.res"

func _initialize() -> void:
	var book := Book.new()
	var font := FontFile.new()
	if font.load_dynamic_font(ProjectSettings.globalize_path(SOURCE))!=OK:
		printerr("Missing source font ",SOURCE)
		quit(1)
		return
	var dims := Book.GRID*Book.CELL
	var data := PackedByteArray()
	data.resize(dims.x*dims.y)
	var server := TextServerManager.get_primary_interface()
	var rid: RID = font.get_rids()[0]
	for i in book.alphabet.length():
		var character := book.alphabet.unicode_at(i)
		var glyph := server.font_get_glyph_index(rid,SIZE.x,character,0)
		font.render_glyph(0,SIZE,glyph)
		var page := font.get_glyph_texture_idx(0,SIZE,glyph)
		var rect := Rect2i(font.get_glyph_uv_rect(0,SIZE,glyph))
		if glyph<=0 or page<0 or not rect.has_area() or rect.size.x>Book.CELL-24 or rect.size.y>Book.CELL-24:
			printerr("Invalid tablet glyph ",book.alphabet[i]," ",glyph," ",rect)
			quit(1)
			return
		var map := font.get_texture_image(0,SIZE,page).get_region(rect)
		map.convert(Image.FORMAT_LA8)
		var bytes := map.get_data()
		var p := Vector2i(i%Book.GRID.x,i/Book.GRID.x)*Book.CELL+(Vector2i.ONE*Book.CELL-rect.size)/2
		for y in rect.size.y:
			var dest := (p.y+y)*dims.x+p.x
			for x in rect.size.x:
				data[dest+x] = bytes[(y*rect.size.x+x)*2+1]
	var layer := Image.create_from_data(dims.x,dims.y,false,Image.FORMAT_R8,data)
	layer.generate_mipmaps()
	var error := ResourceSaver.save(layer,FILE,ResourceSaver.FLAG_COMPRESS)
	print("Tablet marks ",book.alphabet.length()," ",error_string(error))
	quit(0 if error==OK else 1)
