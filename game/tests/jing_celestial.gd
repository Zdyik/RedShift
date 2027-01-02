extends "res://tests/jing_sanctums.gd"
# Fixed wildlife study positions in the real atlas, using the active batch,
# shader and LOD. Landscape exposures keep the free-running resident paths.
const FAUNA := [
	["crane_side",4,Vector3(3.35,-.22,-.84),Vector3.ZERO,40.,0,5.45],
	["phoenix_side",0,Vector3(-4.45,.13,-.89),Vector3(0,.14,1.),41.,0,.51],
	["cloud_ray",1,Vector3(.98,-.52,-3.62),Vector3(0,.10,-.01),34.,1,2.76],
	["gill",1,Vector3(1.15,-.58,-2.4),Vector3(0,0,-.47),36.,0,2.11],
	["crane",4,Vector3(2.87,1.35,-1.74),Vector3(0,0,.02),39.,0,1.04],
	["crane_below",4,Vector3(-2.06,-1.21,-2.47),Vector3(0,-.04,0),37.,0,3.32],
	["phoenix",0,Vector3(4.23,1.77,-1.59),Vector3(0,.0,1.51),40.,0,1.49],
	["phoenix_sun",0,Vector3(-3.57,-.81,-2.42),Vector3(0,.0,1.13),49.,1,3.26],
	["ray",1,Vector3(2.4,-1.37,-3.1),Vector3(0,0,-.09),38.,0,2.76],
	["mantle",1,Vector3(-1.94,2.78,2.49),Vector3(0,0,.38),39.,0,1.21],
]
const EXTRA := [
	["river",0,Vector3(-104,SKY_DECK+7,352),Vector3(-105,SKY_DECK+44,293),71.,2],
	["halo",0,Vector3(-74,SKY_DECK+17,346),Vector3(-111,SKY_DECK+29,293),72.,1],
	["passes",0,Vector3(-143,SKY_DECK+17,390),Vector3(-119,SKY_DECK+23,284),55.,0],
	["firmament",3,Vector3(-46,141,300),Vector3(324,590,-491),64.,2],
	["moon",0,Vector3(-74,SKY_DECK+37,437),Vector3(-113,SKY_DECK+31,273),53.,2],
	["sunrise",0,Vector3(-35,SKY_DECK+42,430),Vector3(-111,SKY_DECK+24,277),52.,3],
	["far",0,Vector3(-121,SKY_DECK+28,512),Vector3(-116,SKY_DECK+47,302),53.,0],
	["south",0,Vector3(-9,2.06,552),Vector3(0,29,436),56.,0],
	["reach",1,Vector3(192,11,683),Vector3(148,34,502),62.,1],
	["dawn",1,Vector3(28,12,662),Vector3(144,31,501),59.,3],
	["tide",1,Vector3(92,1.84,650),Vector3(126,3,609),60.,0],
	["stars",2,Vector3(705,127,326),Vector3(714,141,227),53.,2],
	["starlit",5,Vector3(-134,1.68,155.9),Vector3(-134,4.1,138),55.,2],
	["peaks",3,Vector3(-310,154,334),Vector3(0,59,-60),63.,0],
	["valley",3,Vector3(-310,154,334),Vector3(0,59,-60),63.,2],
]
const LAND := ["gate","islands","sunset","span","high","wind","night","falls","sword_gate","jian","path","seal","sword_night","wishes","blossom","grove","rope","crown"]

func landscapes()->Array:
	return SHOTS_ART.filter(func(row):return row[0] in LAND)+EXTRA

func wildlife(row:Array,phase:float)->void:
	var sky=world.skylife
	var index:int=row[1]
	var size:=.86 if index==4 else (2.1 if index==0 else 6.)
	var point:Vector2=world.atlas.sites[SITES[0]].pos+Vector2(-78.,377.)
	var y:float=world.atlas.site_y(world.atlas.sites[SITES[0]])+SKY_DECK+45.
	var forward:=Vector3(.84,.06,-.54).normalized()
	sky._pose(index,point,y,forward,.086,size,phase)
	# Hold the same stroke effort when comparing a specific wing pose.
	sky._birds[index].set_instance_custom_data(sky._slots[index],Color(phase,.94,fposmod(.618*index+.392,1.),1.))
	var relative:Vector2=point-world.offset
	var center:=Vector3(relative.x,y,relative.y)
	var orient:=Basis.looking_at(forward,Vector3.UP).scaled(Vector3.ONE*size)
	camera.position=center+orient*row[2]
	camera.look_at(center+orient*row[3])
	camera.fov=row[4]

func prepare_wildlife(row:Array)->void:
	world.skylife.set_process(false)
	await shoot("setup",["studio",0,Vector3(-78,SKY_DECK+45,377),Vector3(-112,SKY_DECK+24,308),48.,row[5]])
	for i in world.skylife._birds.size():world.skylife._fold(i)
	wildlife(row,row[6])
	camera.reset_physics_interpolation()
	for i in 14:await RenderingServer.frame_post_draw

func run()->void:
	_stage()
	var args:=OS.get_cmdline_user_args()
	var label:="before" if "before" in args else "after"
	if not world.photo:label+="_base"
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_celestial/"+label+"/")
	DirAccess.make_dir_recursive_absolute(d)
	for row in landscapes()+FAUNA:
		if "pick" in args and row[0] not in args:continue
		if row in FAUNA:await prepare_wildlife(row)
		else:await shoot("land",row)
		for i in 16:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+row[0]+".png")!=OK:faults+=1
		print("Captured ",row[0])
	world.queue_free()
	for i in 8:await process_frame
	print("CELESTIAL ",faults," failures")
	quit(int(faults>0))
