extends "res://tests/jinglan_photo.gd"

func _stage()->void:
	seed(80641)
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.headless=true
	world.photo="base" not in OS.get_cmdline_user_args()
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.overlay.hide()
	world.set_process(false)
	root.add_child(camera)
	camera.far=5100.
	camera.near=.06
	camera.current=true
	timing=true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)

func run()->void:
	_stage()
	var label:="before" if "before" in OS.get_cmdline_user_args() else "after"
	if not world.photo:label+="_base"

	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_sanctums/"+label+"/")
	DirAccess.make_dir_recursive_absolute(d)
	for item in SHOTS_ART:
		var args:=OS.get_cmdline_user_args()
		if "pick" in args and not item[0] in args:continue
		await shoot("art",item)
		for i in 18:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+item[0]+".png")!=OK:faults+=1
	world.queue_free()
	for i in 10:await process_frame
	print("SANCTUMS ",faults," failures")
	quit(int(faults>0))

const SHOTS_ART:=[
	["gate",0,Vector3(-111.4,SKY_DECK+1.7,329.7),Vector3(-112,SKY_DECK+5.24,312),59.,0],
	["tower",0,Vector3(-91,SKY_DECK+14,336),Vector3(-112,SKY_DECK+13,302),59.,1],
	["axis",0,Vector3(-112,SKY_DECK+1.67,326.6),Vector3(-112,SKY_DECK+4,309),55.,1],
	["court",0,Vector3(-109.2,SKY_DECK+2.1,313.1),Vector3(-112,SKY_DECK+0.8,307),53.,0],
	["lamp",0,Vector3(-106.84,SKY_DECK+1.5,323),Vector3(-108.3,SKY_DECK+1.45,320.8),47.,1],
	["altar",0,Vector3(-110.56,SKY_DECK+3.3,311),Vector3(-112,SKY_DECK+0.1,308),58.,1],
	["night",0,Vector3(-112,SKY_DECK+1.7,327),Vector3(-112,SKY_DECK+5.9,308),61.,2],
	["islands",0,Vector3(-35,SKY_DECK+42,430),Vector3(-111,SKY_DECK+24,277),52.,0],
	["falls",0,Vector3(-156,SKY_DECK,373),Vector3(-110,SKY_DECK+5,303),56.,1],
	["span",0,Vector3(-91,SKY_DECK+2.6,309.4),Vector3(-46,SKY_DECK+3.9,307),59.,0],
	["wing",0,Vector3(-58,SKY_DECK+2.1,319),Vector3(-44,SKY_DECK+5,305),61.,0],
	["sword",2,Vector3(687,102,302),Vector3(714,122,228),65.,0],
	["path",2,Vector3(714,73.7,440),Vector3(714,92,292),46.,0],
	["seal",2,Vector3(715,85.7,262),Vector3(714,91,226),60.,1],
	["lock",2,Vector3(728,141,247),Vector3(714,138,227),48.,1],
	["edge",2,Vector3(711,86.2,239),Vector3(714,87.8,227),55.,0],
	["ravine",2,Vector3(592,150,493),Vector3(724,115,226),56.,0],
	["sword_night",2,Vector3(743,107,301),Vector3(714,121,228),61.,2],
	["grove",5,Vector3(-132,2.12,158.3),Vector3(-134,7.4,138),63.,0],
	["vows",5,Vector3(-141,2.3,151),Vector3(-134,5.9,138),61.,2],
	["bark",5,Vector3(-139.2,1.7,142.5),Vector3(-134,2.6,138),56.,0],
	["roots",5,Vector3(-132,1.7,146.4),Vector3(-134,1.94,138),60.,1],
	["wishes",5,Vector3(-134,1.68,155.9),Vector3(-134,4.1,138),55.,1],
	["crown",5,Vector3(-109,13,161),Vector3(-134,12,138),58.,0],
	["sunset",0,Vector3(-74,SKY_DECK+37,437),Vector3(-113,SKY_DECK+31,273),53.,1],
	["high",0,Vector3(-90,SKY_DECK+56,390),Vector3(-108,SKY_DECK+27,268),62.,0],
	["wind",0,Vector3(-126,SKY_DECK+20,341),Vector3(-112,SKY_DECK+20,295),59.,0],
	["sword_gate",2,Vector3(705,127,326),Vector3(714,141,227),53.,0],
	["blossom",5,Vector3(-137,1.87,154.6),Vector3(-134,4.54,138),53.,0],
	["eave",0,Vector3(-110.6,SKY_DECK+5.45,324.3),Vector3(-112,SKY_DECK+7.89,318),50.,0],
	["wing_front",0,Vector3(-44,SKY_DECK+1.72,321.8),Vector3(-44,SKY_DECK+5.5,306.5),56.,0],
	["bridge",0,Vector3(-77,SKY_DECK-2,322),Vector3(-75,SKY_DECK-1,308),58.,0],
	["jian",2,Vector3(714,98,370),Vector3(714,139,227),57.,0],
	["guard",2,Vector3(720,173,273),Vector3(714,174,227),45.,0],
	["plinth",2,Vector3(709,85.7,246),Vector3(714,88,227),58.,0],
	["rope",5,Vector3(-127.75,2.1,147.95),Vector3(-126.6,2.74,145.5),53.,1],
]
