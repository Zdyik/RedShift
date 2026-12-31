extends "res://tests/worthington.gd"
## 1600x900 --disable-vsync --fixed-fps 60 (road) or 600 (bead)
## -s res://tests/rain_material.gd -- road|bead before|after|preview|benchmark
const LENSES := {
	"road":[183,Vector3(6.53,1.26,23.38),Vector3(6.96,.08,20.52),54.],
	"bead":SHOTS["gutter"]
}

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in LENSES or args[1] not in ["before","after","preview","benchmark"]:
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
	city.arrive(Plan.STOPS[0])
	await _settle()
	_key(KEY_H)
	_look(Vector3(6.76,.01,23.55),-6.,-13.)
	await _settle()
	city.add_child(lens)
	lens.far=1500.
	lens.near=.032
	lens.current=true
	await _record(args[0],LENSES[args[0]])
	city.queue_free()
	for i in 12:await process_frame
	quit(int(failed))
