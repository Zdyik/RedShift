extends SceneTree
## Run after water_gi_jing and water_gi_brumere. Compare matched, frozen
## water patches, not the sky or the buildings whose lighting changed.
var archive:=preload("water_gi_compare.gd").archive()
const REGIONS:={
	"quay":Rect2(.017,.706,.28,.18),
	"river":Rect2(.30,.754,.37,.224),
	"pier":Rect2(.33,.59,.27,.36),
	"posts":Rect2(.08,.46,.7,.37),
	"prow":Rect2(.30,.425,.38,.25),
	"foot":Rect2(.25,.41,.5,.54),
}
var faults:=0

func frame(folder:String,key:String)->Image:
	var shot:=Image.load_from_file(ProjectSettings.globalize_path(archive+folder+"/"+key+".png"))
	if not shot or shot.is_empty():faults+=1
	return shot

func _initialize()->void:
	for key:String in REGIONS:
		var baseline:=frame("before",key)
		var broken:=frame("regression",key)
		var open:=frame("open",key)
		var current:=frame("after",key)
		var again:=frame("repeat",key)
		if not baseline or not broken or not open or not current or not again:continue
		var size:=current.get_size()
		if size!=baseline.get_size() or size!=broken.get_size() or size!=open.get_size() or size!=again.get_size():
			faults+=1
			continue
		var patch:Rect2=REGIONS[key]
		var box:=Rect2i(Vector2i(patch.position*Vector2(size)),Vector2i(patch.size*Vector2(size)))
		var raw:=0.
		var fixed:=0.
		var contact:=0.
		var drift:=0.
		var visible:=0
		var peak:=0.
		for y in range(box.position.y,box.end.y):
			for x in range(box.position.x,box.end.x):
				var ref:=baseline.get_pixel(x,y).get_luminance()*255.
				var sample:=current.get_pixel(x,y).get_luminance()*255.
				raw+=absf(ref-broken.get_pixel(x,y).get_luminance()*255.)
				fixed+=absf(ref-sample)
				var off:=open.get_pixel(x,y).get_luminance()*255.
				var retest:=again.get_pixel(x,y).get_luminance()*255.
				drift+=absf(off-retest)
				var delta:=(off+retest)*.5-sample
				contact+=delta
				peak=maxf(peak,delta)
				if delta>2.+absf(off-retest):visible+=1
		var count:=box.get_area()
		print("WATER ",key," error ",snappedf(raw/count,.01)," -> ",snappedf(fixed/count,.01)," contact ",snappedf(contact/count,.001)," drift ",snappedf(drift/count,.001)," peak ",snappedf(peak,.01)," above 2 ",visible," of ",count)
		if key in ["quay","river","pier"] and (raw/count<2. or fixed>.65*raw):
			printerr("FAIL opaque GI contaminating reflection ",key)
			faults+=1
		if key in ["prow","foot","posts"] and (visible<10 or contact<=drift):
			printerr("FAIL no near-field visibility response ",key)
			faults+=1
		if drift/count>.5 or (key=="river" and absf(contact)/count>.25):
			printerr("FAIL unstable control or open water darkened ",key)
			faults+=1
	print("WATER PATCHES ",faults," failures")
	quit(faults)
