extends SceneTree
## Offline sprite import. From game/ run --headless --script ../art/visor/pack.gd -- <source folder>.
## Generated plates have unequal spacing. Measure their gutters, never cut through a silhouette.
const TILE = 512
const PARTS = ["vesper","gale","stack","rook","tube","meteor","cartridge","plasma","shell","slug","link","phial"]
const NAMES = ["heart","armor","security","kestrel","kiri","talon","eclipse","axe","anvil","wisp",
	"kite","sable","iris","tempest","perihelion","helion"] + PARTS
const FILE = "res://assets/ui/visor.webp"
var source_dir: String
var output := Image.create_empty(TILE * 6, TILE * 4, false, Image.FORMAT_RGBA8)
var slot := 0

func _rect(i: int) -> Rect2i:
	if i < 22:
		return Rect2i(Vector2i(i%6,i/6)*TILE,Vector2i.ONE*TILE)
	var pos := Vector2i(4*TILE,3*TILE) + Vector2i((i-22)%4,(i-22)/4)*(TILE/2)
	return Rect2i(pos,Vector2i.ONE*(TILE/2))

func _put(item: Image) -> void:
	var cell := _rect(slot)
	item.convert(Image.FORMAT_RGBA8)
	item.fix_alpha_edges()
	item.resize(cell.size.x,cell.size.y,Image.INTERPOLATE_LANCZOS)
	output.blit_rect(item,Rect2i(Vector2i.ZERO,item.get_size()),cell.position)
	slot += 1

# Rebuild on an ordinary checkout, even without the original painting sheets.
func _layers(folder: String, mode: String) -> int:
	var unpack := mode=="--unpack"
	if unpack:
		if DirAccess.make_dir_recursive_absolute(folder)!=OK: return 1
		if output.load(ProjectSettings.globalize_path(FILE))!=OK: return 1
	for i in NAMES.size():
		var cell := _rect(i)
		var path := folder.path_join(NAMES[i]+".png")
		if unpack:
			if output.get_region(cell).save_png(path)!=OK: return 1
		else:
			var layer := Image.load_from_file(path)
			if not layer or layer.get_size()!=cell.size or layer.detect_alpha()==Image.ALPHA_NONE:
				printerr("Expected a transparent ",cell.size," layer at ",path)
				return 1
			layer.convert(Image.FORMAT_RGBA8)
			output.blit_rect(layer,Rect2i(Vector2i.ZERO,cell.size),cell.position)
	print("Verified ",NAMES.size()," visor layers")
	if mode=="--verify":
		var original := Image.load_from_file(ProjectSettings.globalize_path(FILE))
		if not original or original.get_data()!=output.get_data():
			printerr("Repacked pixel data differs from the shipped atlas")
			return 1
		print("Identical RGBA pixels")
		return 0
	if not unpack and output.save_webp(FILE,false)!=OK: return 1
	return 0

func _sheet(name: String, columns: Array, rows: Array) -> void:
	var plate := Image.load_from_file(source_dir.path_join(name+".png"))
	for y in rows.size()-1:
		for x in columns.size()-1:
			var region := Rect2i(columns[x],rows[y],columns[x+1]-columns[x],rows[y+1]-rows[y])
			var image := plate.get_region(region)
			# Ignore almost transparent dust outside of a painted contour.
			var lo := image.get_size()
			var hi := Vector2i.ZERO
			for j in image.get_height():
				for i in image.get_width():
					var p := image.get_pixel(i,j)
					if p.a < .041:
						image.set_pixel(i,j,Color.TRANSPARENT)
					elif p.a > .22:
						lo = lo.min(Vector2i(i,j))
						hi = hi.max(Vector2i(i,j))
			var extent := hi-lo+Vector2i.ONE
			var scale := ceili(maxi(extent.x,extent.y)/.923)
			var canvas := Image.create_empty(scale,scale,false,Image.FORMAT_RGBA8)
			var offset := (Vector2i(scale,scale) - extent)/2-lo
			canvas.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),offset)
			print(name, " ", slot, " bounds ", extent, " from ", region.position+lo)
			_put(canvas)

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()==2 and args[0] in ["--unpack","--layers","--verify"]:
		quit(_layers(args[1],args[0]))
		return
	if args.size()!=1:
		printerr("Supply the source folder or --unpack / --layers / --verify and the layer folder.")
		quit(1)
		return
	source_dir=args[0]
	for key in ["life","edge","mech"] + PARTS:
		if not FileAccess.file_exists(source_dir.path_join(key+".png")):
			printerr("Missing source ", key)
			quit(1)
			return
	_sheet("life", [0,610,1254], [0,617,1254])
	_sheet("edge", [0,520,1044,1536], [0,502,1024])
	_sheet("mech", [0,540,1010,1536], [0,472,1024])
	for key in PARTS:
		_put(Image.load_from_file(source_dir.path_join(key+".png")))
	if slot != NAMES.size() or output.save_webp(FILE,false)!=OK:
		quit(1)
		return
	print("Packed ",slot," illustrated visor sprites")
	quit()
