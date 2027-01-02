extends "res://tests/jing_azure.gd"
## Fixed zoom survey. All sites share the same continuous atlas and lighting.
const AGAIN:="arch pine long summits city up roof quay water veil stream cliff cradle window heart bow spire dusk moon sword_sun sword_court sword_approach sword_valley swordpass herb_sun herb_court herb_side herb_valley garden aroma stars_mounts stars_light stars_court midnight"
const DETAIL:=[
	["nave",0,Vector3(-138,350,344),Vector3(-112,348,296),21.,0],
	["south",0,Vector3(-12,5.3,494),Vector3(-28,4,446),29.,0],
	["pillar",0,Vector3(-63,347.1,324),Vector3(-44,352,306),46.,0],
	["gables",0,Vector3(-197,349.1,329),Vector3(-180,352,305),45.,0],
	["twin",0,Vector3(42,38,642),Vector3(0,23,468),35.,0],
	["lantern",0,Vector3(38.7,24.03,456.13),Vector3(29.2,23.48,450.5),42.,0],
	["under",0,Vector3(-127,303,349),Vector3(-112,315,308),49.,0],
	["cave",0,Vector3(-64,270,390),Vector3(-112,312,308),43.,0],
	["keel",0,Vector3(-108,236,401),Vector3(-112,307,307),46.,0],
	["fang",0,Vector3(-165,285,353),Vector3(-180,314,307),56.,0],
	["buttress",0,Vector3(-62,308,341),Vector3(-103,325,320),46.,0],
	["talus",0,Vector3(-99,273,270),Vector3(-104,399,163),53.,0],
	["shear",0,Vector3(-282,316,422),Vector3(-118,339,285),39.,0],
	["sleeve",0,Vector3(151,301,371),Vector3(-94,330,300),28.,0],
	["ledge",0,Vector3(-75,333,341),Vector3(-103,340,323),36.,0],
	["apse",0,Vector3(-145,369,370),Vector3(-112,365,296),37.,0],
	["tiers",0,Vector3(-232,334,432),Vector3(-112,367,296),18.,0],
	["rafters",0,Vector3(-98,358,311),Vector3(-112,361,296),40.,0],
	["cornice",0,Vector3(-31,349,329),Vector3(-44,353,305),42.,0],
	["courtgate",0,Vector3(-116,347,324),Vector3(-112,351,317),62.,0],
	["array",0,Vector3(222,130,494),Vector3(-68,33,30),26.,0],
	["blacktile",0,Vector3(135,78,185),Vector3(-33,18,35),29.,0],
	["rooftops",1,Vector3(-185,85,389),Vector3(16,24,55),24.,0],
	["garrison",2,Vector3(206,65,386),Vector3(44,35,17),25.,0],
	["drum",0,Vector3(34,29,110),Vector3(61,27,-23),20.,0],
	["flight",1,Vector3(187,59,664),Vector3(103,23,548),25.,0],
	["forests",3,Vector3(-310,205,334),Vector3(0,148,-60),32.,0],
	["range",3,Vector3(122,296,430),Vector3(516,213,-745),37.,0],
	["basin",3,Vector3(684,405,-128),Vector3(-159,218,-517),29.,0],
	["scarp",3,Vector3(481,238,68),Vector3(-246,181,-504),34.,0],
	["crop",4,Vector3(-10,200,459),Vector3(275,163,-428),43.,0],
]
const MONASTERY:=[
	["swordbase",0,Vector3(675,-203,775),Vector3(0,-165,0),26.,0],
	["herbbase",1,Vector3(-575,-114,710),Vector3(0,-95,0),26.,0],
	["starbase",2,Vector3(483,-168,810),Vector3(0,-142,0),26.,0],
	["beds",1,Vector3(12.95,1.66,19),Vector3(20,1.52,13),61.,0],
	["forecourt",0,Vector3(8,1.74,34),Vector3(2,.45,27),57.,0],
	["baluster",1,Vector3(1.15,-6,71),Vector3(-2.8,-1,48),64.,0],
	["ramp",0,Vector3(62,8,112),Vector3(0,-6,68),41.,0],
	["sill",1,Vector3(-46,-11,110),Vector3(0,-8,76),45.,0],
	["rockery",2,Vector3(88,-18,170),Vector3(0,-8,18),42.,0],
	["low",0,Vector3(137,-92,223),Vector3(0,-57,-5),43.,0],
	["gateporch",0,Vector3(2,-11.4,111),Vector3(0,-6,76),59.,0],
	["stair",2,Vector3(2,-3.5,65),Vector3(0,3,12),56.,0],
	["shelf",1,Vector3(26,2.41,28),Vector3(10,2.12,7),55.,0],
	["copper",2,Vector3(15,2.2,19),Vector3(-2,2.1,-4),56.,0],
]
func plates()->Array:
	var rows:=DETAIL.duplicate()
	for spec:Array in MONASTERY:
		var r:=spec.duplicate()
		var center:Vector3=Summits.THRONES[r[1]]
		r[2]+=center
		r[3]+=center
		rows.append(r)
	if not "unique" in OS.get_cmdline_user_args():
		for row in super.plates():
			if row[0] in AGAIN.split(" "):rows.append(row)
	return rows

func run()->void:
	_stage()
	var args:=OS.get_cmdline_user_args()
	var benchmark:="bench" in args
	var folder:="before" if "before" in args else ("after" if world.photo else "base")
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_relief/"+folder+"/")
	DirAccess.make_dir_recursive_absolute(d)
	var saved:=0
	for row in plates():
		if "pick" in args and row[0] not in args:continue
		var prev:=faults
		await shoot(folder,row)
		if prev!=faults:continue
		if benchmark:
			var times:=PackedFloat64Array()
			for i in 150:
				await RenderingServer.frame_post_draw
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			times.sort()
			print("GPU 150 frames ",row[0]," median/p90/p99 ms ",snappedf(times[74],.01)," / ",snappedf(times[134],.01)," / ",snappedf(times[148],.01))
			if not camera.current or times[74]<=0.:faults+=1
			saved+=1
			continue
		for i in 10:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+row[0]+".png")!=OK:faults+=1
		saved+=1
	world.queue_free()
	for i in 28:await process_frame
	print("RELIEF ",saved,(" measured, " if benchmark else " captured, "),faults," failures")
	quit(int(faults>0 or saved==0))
