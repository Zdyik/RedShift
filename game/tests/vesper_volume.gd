extends "res://tests/vesper_breakup.gd"
## --resolution 1600x900 --fixed-fps 60 --disable-vsync -s res://tests/vesper_volume.gd -- review before|after|probe|base|cost
## --headless -s res://tests/vesper_volume.gd -- verify
const VIEWS := {
	"wall":[335,Vector3(195.1,-.57,12.15),Vector3(192.42,-1.85,9.44),50.],
	"crest":[625,Vector3(198.13,-1.91,4.3),Vector3(200.36,-3.04,11.8),44.]
}

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args==PackedStringArray(["verify"]):
		_verify()
		return
	if args.size()!=2 or args[0]!="review" or args[1] not in ["before","after","probe","base","cost"]:
		lens.free()
		quit(2)
		return
	slot=args[1]
	output=ProjectSettings.globalize_path("res://../qa/liquids13/vesper/"+slot+"/")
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
	for id:String in VIEWS:
		await _record(id,VIEWS[id])
		if failed:break
	city.queue_free()
	for i in 12:await process_frame
	quit(int(failed))

func _check(condition:bool,message:String) -> void:
	if condition:
		print("PASS ",message)
	else:
		printerr("FAIL ",message)
		failed=true

func _verify() -> void:
	lens.free()
	var eye:=Vector3(195.,-.64,12.)
	var edge:=Vector2i(Plan.LIMIT-1,4)
	for quality in [1,2]:
		var sea:=preload("res://scripts/vesper/weather.gd").new()
		sea.quality=quality
		root.add_child(sea)
		sea._follow_breakers(eye,edge,false)
		var strip:=sea.breakers[0]
		_check(strip.get_child_count()==6,"Original coastal batch budget at preset "+str(quality))
		for name in ["Sheets","Roll"]:
			var patch:=strip.get_node(name) as MultiMeshInstance3D
			var profile:=patch.multimesh.mesh as PlaneMesh
			var body:=patch.material_override as ShaderMaterial
			var is_wall:bool=name=="Sheets"
			var columns:=int(body.get_shader_parameter("columns"))
			_check(body.shader==preload("res://shaders/vesper/breaker_body.gdshader") and body.get_shader_parameter("at_wall")==is_wall,name+" selects its volume trajectory")
			_check(profile.subdivide_depth>=11 and profile.subdivide_depth%2==1,name+" has two half sections with a shared apex")
			_check(patch.multimesh.instance_count==columns*(2 if is_wall else 6),name+" fills each coast column")
			_check(sea.water.material_override.render_priority<body.render_priority and body.render_priority<strip.get_node("Whitewater").material_override.render_priority,name+" draws after the sea and before loose foam")
		sea.free()
	quit(int(failed))
