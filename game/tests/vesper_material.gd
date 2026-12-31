extends "res://tests/vesper_breakup.gd"
## --resolution 1600x900 --fixed-fps 60 --disable-vsync -s res://tests/vesper_material.gd -- review before|after|probe|base|cost
const WATER_VIEWS := {
	"harbor":[173,Vector3(201.46,0.24,12.19),Vector3(191.9,-1.89,-6.5),57.],
	"swell":[389,Vector3(198.11,-1.58,3.39),Vector3(195.1,-3.0,9.47),47.]
}

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="review" or args[1] not in ["before","after","probe","base","cost"]:
		lens.free()
		quit(2)
		return
	slot=args[1]
	output=ProjectSettings.globalize_path("res://../qa/liquids12/vesper/"+slot+"/")
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	city.arrive(Vector2i(Plan.LIMIT-1,4))
	await _settle()
	_key(KEY_H)
	_look(Vector3(189.2,.01,9.),90.,-18.)
	await _settle()
	city.add_child(lens)
	lens.far=1500.
	lens.near=.032
	lens.current=true
	for id:String in WATER_VIEWS:
		await _record(id,WATER_VIEWS[id])
		if failed:break
	city.queue_free()
	for i in 12:await process_frame
	quit(int(failed))
