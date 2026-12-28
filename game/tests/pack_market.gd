extends SceneTree
## Offline only. Run with --path game --headless --script res://tests/pack_market.gd
## Keep the existing 8 × 8 StreetGoods layout and the original file untouched.
const ORIGINAL := "res://assets/ui/street_goods.png"
const OUTPUT := "res://assets/ui/prints/market.png"
const SOURCE := "res://../tools/print_sources/market_"
const MASTERS := ["seeds", "herbs", "blooms", "spices"]
const SLOTS := [
	0, 1, 2, 3, 4, 5,          # Moonbean through Roselle
	6, 7, 8, 9, 10, 11,        # Rye, Sage and the first four florist labels
	12, 13, 14, 15, 24, 25,    # Rose through Orchid, Citrus and Tamari
	26, 27, 28, 29, 30, 31,    # Sesame through Pepper
]

func read_image(path:String, expected:Vector2i) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null or image.get_size() != expected:
		push_error("Missing or incorrectly sized market print " + path)
		return null
	return image

func place(sheet:Image, dest:Vector2i, src:Image, height:int):
	src.resize(256, height, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), dest)

func _initialize():
	var sheet := read_image(ORIGINAL, Vector2i(2048, 2048))
	if sheet == null:
		quit(1)
		return
	for i in MASTERS.size():
		var source := read_image(SOURCE + MASTERS[i] + ".png", Vector2i(1536, 1024))
		if source == null:
			quit(1)
			return
		source.convert(sheet.get_format())
		for j in 6:
			var cell:int = SLOTS[i * 6 + j]
			var dest := Vector2i(cell % 8, cell / 8) * 256
			# Crop each image independently before filtering to isolate neighbouring ink.
			var start := Vector2i(j % 3, j / 3) * 512
			if cell < 8:
				# Pell's drawer cards reuse y = 175..247 of the seed packet.
				# Align the name band just above this window on both masters.
				var line := 377 if i == 0 else 378
				var photo := Rect2i(start + Vector2i(3, 3), Vector2i(506, line - 3))
				var name_band := Rect2i(start + Vector2i(3, line), Vector2i(506, 509 - line))
				place(sheet, dest, source.get_region(photo), 171)
				place(sheet, dest + Vector2i(0, 171), source.get_region(name_band), 85)
			else:
				place(sheet, dest, source.get_region(Rect2i(start, Vector2i(512, 512)).grow(-3)), 256)
	var error := sheet.save_png(ProjectSettings.globalize_path(OUTPUT))
	if error != OK:
		push_error("Cannot write market print " + error_string(error))
		quit(1)
		return
	print("market ", sheet.get_size(), " · 24 photographic labels · 40 original tiles")
	quit()
