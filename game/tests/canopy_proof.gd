extends SceneTree
## The evidence directory is local. Validate original captures, then make
## a separate ungraded index for the review. No camera writes to this file.
const Survey=preload("monsoon_review.gd")
const ROOT := "res://../qa/evidence/canopy/"
const VIEWS := ["grove","trunk","calathea","paddle"]
var faults := 0

func inspect(version: String,id: String) -> Image:
	var folder := ("res://../qa/evidence/monsoon/after" if version=="before" else ROOT+version)
	var file := ProjectSettings.globalize_path(folder+"/"+id+".jpg")
	var tex := Image.new()
	if tex.load(file)!=OK or tex.get_size()!=Vector2i(1920,1080):
		faults+=1
		printerr("Invalid frame ",file)
		return null
	return tex

func _initialize() -> void:
	var index := Image.create_empty(1444,814,false,Image.FORMAT_RGB8)
	index.fill(Color("101917"))
	var used := {}
	var found := 0
	for i in 6: inspect("reference","trail%d"%i)
	for row in Survey.MONSOON+Survey.LAMINA+Survey.STAND:
		var id: String=row[0]
		if used.has(id): faults+=1
		used[id]=true
		var img := inspect("after",id)
		if not img: continue
		if row not in Survey.STAND:
			var previous := inspect("before",id)
			if not previous or previous.get_data()==img.get_data():
				faults+=1
				printerr("Invalid comparison ",id)
		var slot := VIEWS.find(id)
		if slot<0: continue
		img.convert(Image.FORMAT_RGB8)
		img.resize(720,405,Image.INTERPOLATE_LANCZOS)
		index.blit_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),Vector2i((slot%2)*724,(slot>>1)*409))
		found+=1
	if found!=VIEWS.size(): faults+=1
	if faults==0 and index.save_jpg(ProjectSettings.globalize_path(ROOT+"preview.jpg"),.962)!=OK: faults+=1
	print(Survey.MONSOON.size()+Survey.LAMINA.size()," pairs, ",Survey.STAND.size()," close views, 6 photo views, ",faults," failures")
	quit(1 if faults else 0)
