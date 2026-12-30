extends SceneTree
## Check the live review captures and build a downsampled index in the QA folder.
## Original frames are never resaved, graded or cropped.
const ROOT := "res://../qa/evidence/maps/"
const COUNTS := {"park":10,"brumere":7,"vesper":5,"jing":11}
const INDEX := ["park_after/orchard.jpg","brumere_after/shale.jpg",
	"vesper_after/market_bed.jpg","jing_after/wish.jpg"]
var failures := 0

func inspect(file: String, height: int) -> Image:
	var path := ProjectSettings.globalize_path(ROOT+file)
	var result := Image.new()
	if result.load(path)!=OK or result.get_size()!=Vector2i(1600,height):
		printerr("Invalid frame ",file)
		failures+=1
		return null
	result.convert(Image.FORMAT_RGB8)
	return result

func _initialize() -> void:
	var sheet := Image.create_empty(1284,748,false,Image.FORMAT_RGB8)
	sheet.fill(Color("101917"))
	var pairs := 0
	for map in COUNTS:
		var height := 960 if map in ["park","brumere"] else 900
		var dir := ProjectSettings.globalize_path(ROOT+map)
		var old := DirAccess.get_files_at(dir+"_before")
		var current := DirAccess.get_files_at(dir+"_after")
		if old!=current or current.size()!=COUNTS[map]:
			failures+=1
			printerr("Unexpected set ",map," ",old," ",current)
		for f in current:
			var key: String = map+"_after/"+f
			var a := inspect(map+"_before/"+f,height)
			var b := inspect(key,height)
			if not a or not b: continue
			if a.get_data()==b.get_data():
				printerr("Duplicate frame ",key)
				failures+=1
			var n := INDEX.find(key)
			if n>=0:
				b.resize(640,roundi(height*.4),Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(b,Rect2i(Vector2i.ZERO,b.get_size()),Vector2i((n%2)*644,(n>>1)*388))
			pairs+=1
	for f in ["shore","reedbed","willows"]: inspect("coast/"+f+".png",960)
	for f in ["catwalk","terrace"]: inspect("roof/"+f+".jpg",900)
	if not failures and sheet.save_jpg(ProjectSettings.globalize_path(ROOT+"preview.jpg"),.96)!=OK: failures+=1
	print(pairs," pairs, 5 additional views, ",failures," failures")
	quit(1 if failures else 0)
